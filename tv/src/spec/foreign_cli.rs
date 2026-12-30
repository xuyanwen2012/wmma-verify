//! `tv conv2d`, command line: a conv2d shader that ExecuTorch does not know, against the definition of conv2d.
//!
//!   tv conv2d --kernel FILE.spv --tile TILE --local X,Y,Z --sg SIZE --shared BYTES (--shapes FILE [--only NAME,..] | --layer "LINE")
//!     [--block W,H] [--pixels-on x|y] [--constant ID=VALUE ..] [--fp16-sums] [--json FILE] [--threads N]
//!     [--sgmap consecutive|interleaved|shuffled] [--dir DIR] (ExecuTorch's pack shaders) [--plan] (print, do not run)
//!
//! The interface is that of ExecuTorch's shaders, see `foreign.rs`: `conv2d_pw_tiled` for 1x1, `conv2d_tiled` for the
//! rest. The shader takes its work-group size from the constants 0 to 2.
//!
//! TILE says what one work group computes, and the number of work groups follows from it:
//!   P,C     P output pixels and C output channels. The pixels are counted row by row; with `--block W,H` in blocks of
//!           W x H pixels, row by row. They are on y of the dispatch, or on x with `--pixels-on x`; the channels are on the other
//!   W,H,C   width, height and channels of the output, on x, y and z
//!
//! A layer, in a file one per line, `#` for comments:
//!   name C_in C_out K_h K_w stride_h stride_w pad_h pad_w dil_h dil_w in_h in_w
//!        [bias] [act=relu|clamp:MIN:MAX|leaky:SLOPE] [res=add:ALPHA|sub:ALPHA|mul] [scale] [weight=buffer|texture2d]
//! Groups 1, batch 1, fp16 tensors in texture3d. `res` adds, subtracts or multiplies by a second tensor, `scale`
//! multiplies that by a number per channel, `act` comes last.
//!
//! `--fp16-sums`: as in `tv linear`. Exit code: 0 all ACCEPT, 1 a REJECT, 3 no REJECT but an UNKNOWN, 2 usage or input error.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::time::Instant;

use super::cli::{load_with, report};
use super::exec::SgMap;
use super::foreign::{self, Custom, Layer, Question, Tile, Weight};
use super::{Answer, Verdict};
use crate::check::repo_root;
use crate::kernel::{Epi, Shape};
use crate::linear::json::{document, list, object, quote, verdict};
use crate::spirv::{sha256, Module};

#[derive(Clone, Debug)]
pub struct Case {
    pub name: String,
    pub layer: Layer,
}

impl Case {
    pub fn parse(line: &str) -> Result<Case, String> {
        let bad = |t: &str| format!("{line}: {t}");
        let t: Vec<&str> = line.split_whitespace().collect();
        if t.len() < 13 {
            return Err(bad("name C_in C_out K_h K_w stride_h stride_w pad_h pad_w dil_h dil_w in_h in_w expected"));
        }
        let n = t[1..13].iter().map(|x| x.parse::<u32>().map_err(|e| bad(&format!("{x}: {e}")))).collect::<Result<Vec<_>, _>>()?;
        let [cin, cout, kh, kw, sh, sw, ph, pw, dh, dw, in_h, in_w] = n[..] else { unreachable!() };
        if [cin, cout, kh, kw, sh, sw, dh, dw, in_h, in_w].contains(&0) || n.iter().any(|x| *x > 1 << 15) {
            return Err(bad("a size of 0, or above 32768"));
        }
        // calc_out_size (impl/utils/KernelUtils.cpp:57)
        let size = |i: u32, k: u32, st: u32, p: u32, d: u32| {
            let last = i as u64 + 2 * p as u64;
            last.checked_sub(d as u64 * (k as u64 - 1) + 1).map(|x| (x / st as u64 + 1) as u32).ok_or(bad("the kernel is larger than the input"))
        };
        let (hout, wout) = (size(in_h, kh, sh, ph, dh)?, size(in_w, kw, sw, pw, dw)?);
        let shape = Shape { in_w, in_h, cin, wout, hout, cout, kh, kw, sw, sh, pw, ph, dw, dh };
        let epi = Epi { has_act: false, act_op: 0, has_res: false, has_scale: false, res_op: 0 };
        let mut l = Layer { shape, epi, bias: false, par: [0.0, 0.0, 1.0], weight: None };
        let mut given: Vec<&str> = vec![];
        for x in &t[13..] {
            let (key, value) = x.split_once('=').unwrap_or((x, ""));
            if given.contains(&key) {
                return Err(bad(&format!("{key} twice")));
            }
            given.push(key);
            let v: Vec<&str> = value.split(':').collect();
            let num = |s: &str| s.parse::<f32>().ok().filter(|f| f.is_finite()).ok_or(bad(&format!("{x}: {s}")));
            match (key, &v[..]) {
                ("bias", [""]) => l.bias = true,
                ("scale", [""]) => l.epi.has_scale = true,
                ("act", ["relu"]) => (l.epi.has_act, l.epi.act_op) = (true, 20),
                ("act", ["leaky", a]) => (l.epi.has_act, l.epi.act_op, l.par[0]) = (true, 15, num(a)?),
                ("act", ["clamp", a, b]) => (l.epi.has_act, l.epi.act_op, l.par[0], l.par[1]) = (true, 0, num(a)?, num(b)?),
                ("res", ["add", a]) => (l.epi.has_res, l.epi.res_op, l.par[2]) = (true, 0, num(a)?),
                ("res", ["sub", a]) => (l.epi.has_res, l.epi.res_op, l.par[2]) = (true, 1, num(a)?),
                ("res", ["mul"]) => (l.epi.has_res, l.epi.res_op) = (true, 2),
                ("weight", ["buffer"]) => l.weight = Some(Weight::Buffer),
                ("weight", ["texture2d"]) => l.weight = Some(Weight::Texture2d),
                _ => return Err(bad(x)),
            }
        }
        if l.epi.has_scale && !l.epi.has_res {
            return Err(bad("scale needs res="));
        }
        if l.epi.has_act && l.epi.act_op == 0 && l.par[0] > l.par[1] {
            return Err(bad("a clamp with its bounds the wrong way round"));
        }
        Ok(Case { name: t[0].into(), layer: l })
    }

    pub fn list(text: &str) -> Result<Vec<Case>, String> {
        text.lines().map(|l| l.split('#').next().unwrap()).filter(|l| !l.trim().is_empty()).map(Case::parse).collect()
    }

    fn activation(&self) -> String {
        let p = self.layer.par;
        match (self.layer.epi.has_act, self.layer.epi.act_op) {
            (false, _) => "none".into(),
            (_, 0) => format!("clamp:{}:{}", p[0], p[1]),
            (_, 15) => format!("leaky:{}", p[0]),
            _ => "relu".into(),
        }
    }
    fn residual(&self) -> String {
        match (self.layer.epi.has_res, self.layer.epi.res_op) {
            (false, _) => "none".into(),
            (_, 0) => format!("add:{}", self.layer.par[2]),
            (_, 1) => format!("sub:{}", self.layer.par[2]),
            _ => "mul".into(),
        }
    }
    fn head(&self) -> String {
        let s = &self.layer.shape;
        format!(
            "{} C {}->{} K {}x{} stride {},{} pad {},{} dil {},{} in {}x{} out {}x{} bias {} act {} res {} scale {} weight {}",
            self.name, s.cin, s.cout, s.kh, s.kw, s.sh, s.sw, s.ph, s.pw, s.dh, s.dw, s.in_h, s.in_w, s.hout, s.wout, self.layer.bias as u32,
            self.activation(), self.residual(), self.layer.epi.has_scale as u32, self.layer.weight().name()
        )
    }
}

/// The names of the subgroup numberings in `wmma_verify.check.v1`.
fn numbering(m: SgMap) -> &'static str {
    if m == SgMap::Linear { "consecutive" } else { m.name() }
}

/// The directory of ExecuTorch's shaders.
pub fn shipped() -> PathBuf {
    repo_root().join("ref/conv2d-66ce9d4fb1/build")
}

/// ExecuTorch's pack shaders, each read once.
pub struct Packs {
    dir: PathBuf,
    seen: HashMap<String, Result<Module, String>>,
}
impl Packs {
    pub fn new(dir: &Path) -> Packs {
        Packs { dir: dir.into(), seen: HashMap::new() }
    }
    fn get(&mut self, name: &str) -> Result<&Module, String> {
        let dir = &self.dir;
        self.seen.entry(name.into()).or_insert_with(|| load_with(&dir.join(format!("{name}.spv")), true)).as_ref().map_err(|e| format!("{name}: {e}"))
    }
}

pub fn run_case(packs: &mut Packs, conv: &Result<Module, String>, c: &Case, custom: &Custom, threads: usize, maps: &[SgMap], fp16_sums: bool) -> Answer {
    let own = c.layer.route().own_constants();
    let r = conv.as_ref().map_err(|e| e.clone()).and_then(|conv| {
        if let Some(i) = custom.more.keys().find(|i| **i < own) {
            return Err(format!("--constant {i}: the host sets the constants below {own} for this layer"));
        }
        let pack = packs.get(&foreign::pack(&c.layer).run.shader)?;
        Ok(foreign::check(&Question { layer: c.layer, custom, conv, pack, threads, maps, fp16_sums }))
    });
    r.unwrap_or_else(super::cli::unknown)
}

fn json(cs: &[Case], answers: &[(Answer, f64)], sha: Option<String>, maps: &[SgMap]) -> String {
    let pair = |a: u32, b: u32| list([a.to_string(), b.to_string()]);
    let layers = cs.iter().zip(answers).map(|(c, (a, seconds))| {
        let (l, s, st) = (&c.layer, &c.layer.shape, &a.stats);
        let (word, faults, reason) = verdict(&a.verdict, "conv2d");
        let o = object(&[
            ("name", quote(&c.name)),
            ("op", quote("conv2d")),
            ("interface", quote(l.route().name())),
            ("channels_in", s.cin.to_string()),
            ("channels_out", s.cout.to_string()),
            ("kernel", pair(s.kh, s.kw)),
            ("stride", pair(s.sh, s.sw)),
            ("padding", pair(s.ph, s.pw)),
            ("dilation", pair(s.dh, s.dw)),
            ("input", pair(s.in_h, s.in_w)),
            ("output", pair(s.hout, s.wout)),
            ("bias", l.bias.to_string()),
            ("activation", quote(&c.activation())),
            ("residual", quote(&c.residual())),
            ("scale", l.epi.has_scale.to_string()),
            ("weight_storage", quote(l.weight().name())),
            ("sha256", sha.as_ref().map_or("null".into(), |s| quote(s))),
            ("verdict", quote(word)),
            ("faults", faults),
            ("reason", reason),
            ("assumes", list([(st.halved, "fp16-sums"), (st.sampled, "zero-border")].into_iter().filter(|x| x.0).map(|x| quote(x.1)))),
            ("workgroups_run", st.groups_run.to_string()),
            ("workgroups", st.groups.to_string()),
            ("numberings_run", st.sg_maps.len().to_string()),
            ("outputs_compared", st.lanes.to_string()),
            ("seconds", format!("{seconds:.3}")),
            ("blocks", st.blocks.to_string()),
            ("blocks_never_run", list(st.never.iter().map(|(id, what)| object(&[("label", id.to_string()), ("holds", quote(what))])))),
        ]);
        (word, o)
    });
    document("tv conv2d", maps.iter().map(|m| numbering(*m)), layers)
}

pub fn main(a: &[String]) -> i32 {
    match run(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("tv conv2d: {e}");
            2
        }
    }
}

fn custom(get: &dyn Fn(&str) -> Option<String>, constants: Vec<&String>) -> Result<Custom, String> {
    let numbers = |k: &str| -> Result<Vec<u32>, String> {
        let t = get(k).ok_or(format!("{k} is missing"))?;
        let v = t.split(',').map(|x| x.trim().parse::<u32>().map_err(|e| format!("{k} {t}: {e}"))).collect::<Result<Vec<_>, _>>()?;
        if v.contains(&0) { Err(format!("{k} {t}: positive numbers expected")) } else { Ok(v) }
    };
    fn fixed<const N: usize>(k: &str, v: Vec<u32>) -> Result<[u32; N], String> {
        v.try_into().map_err(|_| format!("{k}: {N} numbers expected"))
    }
    let tile = match numbers("--tile")?[..] {
        [pixels, channels] => {
            let block = get("--block").map_or(Ok([1, 1]), |_| fixed("--block", numbers("--block")?))?;
            if pixels % (block[0] * block[1]) != 0 {
                return Err("--tile P,C: P has to be a multiple of the pixels of a --block".into());
            }
            let pixels_on_x = match get("--pixels-on").as_deref() {
                None | Some("y") => false,
                Some("x") => true,
                Some(x) => return Err(format!("--pixels-on {x}: x or y")),
            };
            Tile::Flat { pixels, channels, block, pixels_on_x }
        }
        [w, h, c] if get("--block").is_none() && get("--pixels-on").is_none() => Tile::Box([w, h, c]),
        [_, _, _] => return Err("--block and --pixels-on belong to --tile P,C".into()),
        _ => return Err("--tile P,C or W,H,C expected".into()),
    };
    let mut more = HashMap::new();
    for v in constants {
        let two = v.split_once('=').and_then(|(i, x)| Some((i.parse::<u32>().ok()?, x.parse::<u32>().ok()?)));
        if two.is_none_or(|(i, x)| more.insert(i, x).is_some()) {
            return Err(format!("--constant {v}: ID=VALUE, each once"));
        }
    }
    let [sg] = fixed("--sg", numbers("--sg")?)?;
    let [shared] = fixed("--shared", numbers("--shared")?)?;
    Ok(Custom { tile, local: fixed("--local", numbers("--local")?)?, sg, shared, more })
}

fn run(a: &[String]) -> Result<i32, String> {
    let (mut opt, mut flags): (Vec<(String, String)>, Vec<String>) = (vec![], vec![]);
    let mut it = a.iter();
    while let Some(k) = it.next() {
        match k.as_str() {
            "--plan" | "--fp16-sums" => flags.push(k.clone()),
            "--kernel" | "--tile" | "--block" | "--pixels-on" | "--local" | "--sg" | "--shared" | "--constant" | "--shapes" | "--only" | "--layer"
            | "--json" | "--threads" | "--sgmap" | "--dir" => {
                if k != "--constant" && opt.iter().any(|x| x.0 == *k) {
                    return Err(format!("{k} twice"));
                }
                opt.push((k.clone(), it.next().ok_or(format!("{k} needs a value"))?.clone()))
            }
            _ => return Err(format!("unknown argument {k} (see tv/src/spec/foreign_cli.rs)")),
        }
    }
    let get = |k: &str| opt.iter().find(|x| x.0 == k).map(|x| x.1.clone());
    let custom = custom(&get, opt.iter().filter(|x| x.0 == "--constant").map(|x| &x.1).collect())?;
    let file = get("--kernel").ok_or("--kernel is missing")?;
    let threads = get("--threads").map(|x| x.parse::<usize>().map_err(|e| format!("{x}: {e}"))).transpose()?.unwrap_or(4);
    let maps = match get("--sgmap") {
        None => SgMap::ALL.to_vec(),
        Some(x) => vec![SgMap::ALL.into_iter().find(|m| numbering(*m) == x).ok_or(format!("--sgmap {x}"))?],
    };
    let cs = match (get("--shapes"), get("--layer"), get("--only")) {
        (None, Some(l), None) => vec![Case::parse(&l)?],
        (Some(f), None, only) => {
            let mut cs = Case::list(&std::fs::read_to_string(&f).map_err(|e| format!("{f}: {e}"))?)?;
            if let Some(o) = only {
                if let Some(n) = o.split(',').find(|n| !cs.iter().any(|c| c.name == *n)) {
                    return Err(format!("no layer {n}"));
                }
                cs.retain(|c| o.split(',').any(|n| n == c.name));
            }
            cs
        }
        _ => return Err("either --shapes FILE [--only NAME,..] or --layer LINE".into()),
    };
    let on = |f: &str| flags.iter().any(|x| x == f);
    if on("--plan") {
        if get("--json").is_some() {
            return Err("--plan runs nothing, so it has no --json".into());
        }
        for c in &cs {
            let p = foreign::pack(&c.layer).run;
            let show = |s: &super::exec::Spec| {
                let mut v: Vec<_> = s.iter().collect();
                v.sort();
                v.iter().map(|(i, v)| format!("{i}={v}")).collect::<Vec<_>>().join(",")
            };
            println!("{}", c.head());
            println!("    {} constants {} work groups {:?}", p.shader, show(&p.spec), p.groups);
            println!("    kernel ({}) constants {} work groups {:?}", c.layer.route().name(), show(&foreign::constants(&c.layer, &custom)), custom.groups(&c.layer.shape)?);
        }
        return Ok(0);
    }
    let bytes = std::fs::read(&file).map_err(|e| format!("{file}: {e}"))?;
    let conv = load_with(Path::new(&file), true);
    let mut packs = Packs::new(&get("--dir").map(PathBuf::from).unwrap_or_else(shipped));
    let (mut n, mut answers) = ([0usize; 3], vec![]);
    for c in &cs {
        let t = Instant::now();
        let r = run_case(&mut packs, &conv, c, &custom, threads, &maps, on("--fp16-sums"));
        print!("{}: {}", c.head(), report(&r));
        if r.stats.halved {
            println!("    assumes that sums and products in fp16 are precise enough (--fp16-sums)");
        }
        if r.stats.sampled {
            println!("    assumes that the sampler of the input takes the nearest texel and gives zeros outside of the tensor, and that its image is as large as the tensor");
        }
        n[match r.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
        let seconds = t.elapsed().as_secs_f64();
        eprintln!("{}: {seconds:.2} s, {:.1} M instructions", c.name, r.stats.steps as f64 / 1e6);
        answers.push((r, seconds));
    }
    println!("total: {} ACCEPT, {} REJECT, {} UNKNOWN", n[0], n[1], n[2]);
    if let Some(o) = get("--json") {
        std::fs::write(&o, json(&cs, &answers, Some(sha256(&bytes)), &maps)).map_err(|e| format!("{o}: {e}"))?;
    }
    Ok(if n[1] > 0 { 1 } else if n[2] > 0 || cs.is_empty() { 3 } else { 0 })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn layers() {
        let c = Case::parse("a 64 128 3 3 2 2 1 1 1 1 56 57 bias act=clamp:-0.1:0.7 res=sub:0.3 scale").unwrap();
        let s = c.layer.shape;
        assert_eq!((s.hout, s.wout, c.layer.bias, c.layer.epi.res_op, c.layer.epi.has_scale), (28, 29, true, 1, true));
        for bad in ["a 1 1 1 1 1 1 0 0 1 1 5", "a 1 1 7 1 1 1 0 0 1 1 5 5", "a 1 1 1 1 1 1 0 0 1 1 5 5 scale", "a 1 1 1 1 1 1 0 0 1 1 5 5 act=clamp:1:0",
            "a 1 1 1 1 1 1 0 0 1 1 5 5 act=tanh", "a 1 1 1 1 0 1 0 0 1 1 5 5", "a 1 1 1 1 1 1 0 0 1 1 5 5 bias bias"] {
            assert!(Case::parse(bad).is_err(), "{bad}");
        }
    }
}

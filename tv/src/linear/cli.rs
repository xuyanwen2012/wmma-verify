//! `tv linear`, command line.
//!
//! One layer:
//!   tv linear --op 4w|8da4w --shape M,N,K,GROUP --io texture3d|buffer [--zp int8|inherit]
//!   tv linear --op fp16 --shape M,N,K --io texture3d|buffer [--weight LAYOUT]
//! A list of layers:
//!   tv linear [--shapes FILE] [--only NAME,..]        (default tv/linear/shapes.txt)
//!     one per line: name op M N K group io zp [row=KERNEL] [batch=B] [bias]
//!               or: name fp16 M N K - io - [weight=LAYOUT]
//!     LAYOUT of the packed weight: panel2, panel4, buffer or texture2d (`host::Weight`); the host's if not given
//! The host's choice of kernel, constants and dispatch is transcribed in `host.rs`. A layer the
//! host gives to no kernel of the family is listed and not run. `row=` / `--row` (such as
//! t128x128k32g24) runs a kernel although the host would not choose it.
//! A linear shader that the host does not know (`--row` and `row=` then have no meaning):
//!   tv linear --kernel FILE.spv --tile M,N --local X,Y,Z --sg SIZE --shared BYTES [--constant ID=VALUE ..] [--rows-on x|y]
//!     with one layer or a list. It needs the interface of the shipped shaders and takes its work-group size
//!     from the constants 0 to 2. BYTES is what the device allows. ID is above 6, the host sets the others.
//!     The work groups count the rows of the output on y (default) or on x.
//! `--fp16-sums` takes sums and products in fp16 as right where the definition has fp32. Without it they give
//! UNKNOWN, because rounding is not modelled. The JSON says `assumes: ["fp16-sums"]` if there were any.
//! `--no-values` finds out only whether the linear shader is harmless (docs/JSON.md), in a fraction of the time: accesses,
//! races and barriers are followed, numbers are not. The answer is never ACCEPT.
//! Common options: [--json FILE] (the answers as `wmma_verify.check.v1`, docs/JSON.md) [--dir DIR] (the shipped modules) [--replace SHADER=FILE.spv ..] [--threads N]
//!   [--sgmap consecutive|interleaved|shuffled] (only this numbering of the subgroups instead of all
//!   three: a wrong shader may pass) [--out FILE] [--plan] (print the dispatches, do not run)
//!
//! Exit code: 0 all ACCEPT, 1 a REJECT, 3 no REJECT but an UNKNOWN, 2 usage or input error.

use std::collections::HashMap;
use std::fmt::Write as _;
use std::path::{Path, PathBuf};

use super::def::{Kind, Shape};
use super::exec::Numbering;
use super::host::{self, Custom, Io, Layer, Plan, Row, Weight, Zp};
use super::{check, json, Answer, Job};
use crate::check::repo_root;
use crate::spec::cli::{load_with, peak_mib};
use crate::spec::Verdict;
use crate::spirv::Module;

#[derive(Clone, Debug)]
pub struct Case {
    pub name: String,
    pub layer: Layer,
    pub row: Option<String>,
}

impl Case {
    /// `name op M N K group io zp [row=..] [batch=..] [bias]`
    pub fn parse(l: &str) -> Result<Case, String> {
        let t: Vec<&str> = l.split_whitespace().collect();
        if t.len() < 8 {
            return Err(format!("{l}: name op M N K group io zp expected"));
        }
        let n = |i: usize| t[i].parse::<u32>().map_err(|e| format!("{l}: {}: {e}", t[i]));
        let kind = match t[1] {
            "4w" => Kind::W4,
            "8da4w" => Kind::Da8W4,
            "fp16" => Kind::Fp16,
            x => return Err(format!("{l}: operator {x}")),
        };
        let io = match t[6] {
            "texture3d" => Io::Texture3d,
            "buffer" => Io::Buffer,
            x => return Err(format!("{l}: storage {x}")),
        };
        let zp = match t[7] {
            "int8" | "-" => Zp::Int8,
            "inherit" => Zp::Inherit,
            x => return Err(format!("{l}: zero point {x}")),
        };
        let g = match (kind, t[5], t[7]) {
            (Kind::Fp16, "-", "-") => n(4)?,
            (Kind::Fp16, ..) => return Err(format!("{l}: fp16 has no group size and no zero point, write - for them")),
            _ => n(5)?,
        };
        let s = Shape { kind, m: n(2)?, n: n(3)?, k: n(4)?, g };
        let mut c = Case { name: t[0].into(), layer: Layer { s, batch: 1, bias: false, io, zp, weight: None }, row: None };
        if [s.m, s.n, s.k, s.g].contains(&0) {
            return Err(format!("{l}: a size of 0"));
        }
        for x in &t[8..] {
            match x.split_once('=') {
                Some(("row", v)) if kind != Kind::Fp16 => c.row = Some(v.into()),
                Some(("weight", v)) if kind == Kind::Fp16 => {
                    c.layer.weight = Some(*Weight::ALL.iter().find(|w| w.name() == v).ok_or(format!("{l}: {x}"))?)
                }
                Some(("batch", v)) => c.layer.batch = v.parse().map_err(|e| format!("{l}: {e}"))?,
                None if *x == "bias" => c.layer.bias = true,
                _ => return Err(format!("{l}: {x}")),
            }
        }
        Ok(c)
    }

    pub fn list(text: &str) -> Result<Vec<Case>, String> {
        text.lines().map(|l| l.split('#').next().unwrap()).filter(|l| !l.trim().is_empty()).map(Case::parse).collect()
    }

    /// The kernel row, or why there is none.
    pub fn row(&self) -> Result<&'static Row, String> {
        match &self.row {
            None => host::select(&self.layer),
            Some(r) => host::ROWS
                .iter()
                .find(|x| host::short(x.base) == r && x.kind == self.layer.s.kind && (x.buffer || self.layer.io == Io::Texture3d))
                .ok_or(format!("no kernel {r} for this operator and storage")),
        }
    }
}

/// Shader modules: a directory, single shaders from elsewhere, what was read so far.
pub struct Modules {
    pub dir: PathBuf,
    pub replace: HashMap<String, PathBuf>,
    /// see `Job`
    pub no_values: bool,
    cache: HashMap<String, Result<Module, String>>,
}
impl Modules {
    pub fn new(dir: &Path) -> Modules {
        Modules { dir: dir.into(), replace: HashMap::new(), no_values: false, cache: HashMap::new() }
    }
    pub fn path(&self, name: &str) -> PathBuf {
        let file = format!("{name}.spv");
        let dir = if self.dir == shipped() && !self.dir.join(&file).exists() { shipped_fp16() } else { self.dir.clone() };
        self.replace.get(name).cloned().unwrap_or_else(|| dir.join(file))
    }
    fn read(&mut self, name: &str) {
        if !self.cache.contains_key(name) {
            self.cache.insert(name.into(), load_with(&self.path(name), true));
        }
    }
}

pub fn shipped() -> PathBuf {
    repo_root().join("ref/linear-e21d1ed1c7/build")
}

/// The shaders of the fp16 layers, from another commit.
pub fn shipped_fp16() -> PathBuf {
    repo_root().join("ref/linear-fp16-66ce9d4fb1/build")
}

pub fn run_case(ms: &mut Modules, c: &Case, p: &Plan, threads: usize, numberings: &[Numbering]) -> Answer {
    run_with(ms, c, p, threads, numberings, false)
}
/// The same; `fp16_sums`: see `Job`.
pub fn run_with(ms: &mut Modules, c: &Case, p: &Plan, threads: usize, numberings: &[Numbering], fp16_sums: bool) -> Answer {
    let quant = p.quant.as_ref().map(|q| q.shader.clone());
    for n in [Some(&p.pack.shader), quant.as_ref(), Some(&p.linear.shader)].into_iter().flatten() {
        ms.read(n);
    }
    let get = |n: &str| ms.cache[n].as_ref().map_err(|e| format!("{n}: {e}"));
    let job = || -> Result<Answer, String> {
        Ok(check(&Job {
            layer: c.layer,
            plan: p,
            pack: get(&p.pack.shader)?,
            quant: quant.as_ref().map(|q| get(q)).transpose()?,
            linear: get(&p.linear.shader)?,
            threads,
            numberings,
            fp16_sums,
            no_values: ms.no_values,
        }))
    };
    job().unwrap_or_else(|e| Answer { verdict: Verdict::Unknown(e), rest: None, stats: Default::default() })
}

fn reasons(v: &Verdict, pad: &str) -> String {
    match v {
        Verdict::Accept => String::new(),
        Verdict::Reject(l) => l.iter().map(|x| format!("{pad}[{}] {}\n", x.kind.name(), x.text)).collect(),
        Verdict::Unknown(e) => format!("{pad}{e}\n"),
    }
}

/// The dispatches of a case and the name of its linear kernel, or why the host has none.
pub fn plan_of(c: &Case, custom: Option<&Custom>) -> Result<(Plan, String), String> {
    if c.layer.s.kind == Kind::Fp16 {
        return Ok(match custom {
            Some(k) => (host::fp_plan_custom(&c.layer, KERNEL.into(), k), KERNEL.into()),
            None => {
                let p = host::fp_plan(&c.layer)?;
                let name = p.linear.shader.clone();
                (p, name)
            }
        });
    }
    if let Some(k) = custom {
        return Ok((host::plan_custom(&c.layer, KERNEL.into(), k), KERNEL.into()));
    }
    let r = c.row()?;
    Ok((host::plan(&c.layer, r), format!("{}{}", host::short(r.base), if c.row.is_some() { " (forced)" } else { "" })))
}

/// Name of the shader that `--kernel` gives.
pub const KERNEL: &str = "kernel";

fn head(c: &Case, kernel: &str) -> String {
    let (l, s) = (&c.layer, &c.layer.s);
    let shape = format!("M={} N={} K={}", s.m, s.n, s.k);
    match s.kind {
        Kind::W4 => format!("{} 4w {} {shape} g={} {kernel}", c.name, l.io.name(), s.g),
        Kind::Da8W4 => format!("{} 8da4w {} {} {shape} g={} {kernel}", c.name, l.zp.name(), l.io.name(), s.g),
        Kind::Fp16 => format!("{} fp16 {} weight {} {shape} {kernel}", c.name, l.io.name(), host::fp_weight(l).name()),
    }
}

pub fn report(a: &Answer) -> String {
    let s = &a.stats;
    let q = if s.quant > 0 { format!("{} quantize, ", s.quant) } else { String::new() };
    let sums = if s.sums > 0 { format!(", {} group sums", s.sums) } else { String::new() };
    let mut t = format!(
        "{}  (work groups: {} pack, {q}{} of {} linear; subgroup numberings: {}; {} elements{sums})\n{}",
        a.verdict.word(), s.pack, s.linear, s.groups, s.numberings, s.elements, reasons(&a.verdict, "    ")
    );
    if s.halved {
        t += "    assumes that sums and products in fp16 are precise enough (--fp16-sums)\n";
    }
    if s.harmless {
        t += "    harmless: the kernel ran to its end without a fault, only the numbers in the output are open\n";
    }
    if let Some(r) = &a.rest {
        let _ = write!(t, "    apart from that: {}\n{}", r.word(), reasons(r, "        "));
    }
    t
}

fn plan_text(p: &Plan) -> String {
    let mut t = String::new();
    for r in [Some(&p.pack), p.quant.as_ref(), Some(&p.linear)].into_iter().flatten() {
        let mut c: Vec<_> = r.spec.iter().collect();
        c.sort();
        let c: Vec<String> = c.iter().map(|(i, v)| format!("{i}={v}")).collect();
        let _ = writeln!(t, "    {} constants {} work groups {:?}", r.shader, c.join(","), r.groups);
    }
    t
}

/// Runs the cases; the text, and the number of ACCEPT, REJECT, UNKNOWN and not selected ones.
#[allow(clippy::too_many_arguments)]
pub fn run_table(ms: &mut Modules, cs: &[Case], custom: Option<&Custom>, threads: usize, numberings: &[Numbering], fp16_sums: bool, print: bool, plan_only: bool) -> (String, [usize; 4], Vec<Result<Answer, String>>) {
    let (mut text, mut n, mut answers) = (String::new(), [0usize; 4], vec![]);
    for c in cs {
        let l = match plan_of(c, custom) {
            Err(e) => {
                n[3] += 1;
                let s = &c.layer.s;
                let l = format!("{} M={} N={} K={} g={}: not selected by the host: {e}\n", c.name, s.m, s.n, s.k, s.g);
                answers.push(Err(e));
                l
            }
            Ok((p, name)) => {
                if plan_only {
                    format!("{}\n{}", head(c, &name), plan_text(&p))
                } else {
                    let a = run_with(ms, c, &p, threads, numberings, fp16_sums);
                    if print {
                        eprintln!("{}: {:.2} s, {:.1} M instructions, peak {:.0} MiB", c.name, a.stats.seconds, a.stats.steps as f64 / 1e6, peak_mib());
                    }
                    n[match a.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
                    let l = format!("{}: {}", head(c, &name), report(&a));
                    answers.push(Ok(a));
                    l
                }
            }
        };
        if print {
            print!("{l}");
        }
        text += &l;
    }
    if !plan_only {
        let t = format!("total: {} ACCEPT, {} REJECT, {} UNKNOWN; {} not selected by the host\n", n[0], n[1], n[2], n[3]);
        if print {
            print!("{t}");
        }
        text += &t;
    }
    (text, n, answers)
}

/// `--kernel` and what belongs to it.
fn custom(opt: &[(String, String)]) -> Result<Option<(PathBuf, Custom)>, String> {
    let get = |k: &str| opt.iter().find(|x| x.0 == k).map(|x| x.1.clone());
    let own = ["--tile", "--local", "--sg", "--shared", "--constant", "--rows-on"];
    let Some(file) = get("--kernel") else {
        return match opt.iter().find(|x| own.contains(&x.0.as_str())) {
            Some(x) => Err(format!("{} needs --kernel", x.0)),
            None => Ok(None),
        };
    };
    if let Some(x) = opt.iter().find(|x| x.0 == "--row" || x.0 == "--replace") {
        return Err(format!("{} and --kernel exclude each other", x.0));
    }
    let list = |k: &str, n: usize| -> Result<Vec<u32>, String> {
        let t = get(k).ok_or(format!("--kernel needs {k}"))?;
        let v = t.split(',').map(|x| x.parse::<u32>().map_err(|e| format!("{k} {t}: {e}"))).collect::<Result<Vec<_>, _>>()?;
        if v.len() == n && !v.contains(&0) { Ok(v) } else { Err(format!("{k} {t}: {n} positive numbers expected")) }
    };
    let (t, l) = (list("--tile", 2)?, list("--local", 3)?);
    let mut more = Default::default();
    for (_, v) in opt.iter().filter(|x| x.0 == "--constant") {
        let bad = || format!("--constant {v}: ID=VALUE with an ID above 6, each once");
        let (i, x) = v.split_once('=').ok_or_else(bad)?;
        let (i, x) = (i.parse::<u32>().map_err(|_| bad())?, x.parse::<u32>().map_err(|_| bad())?);
        let more: &mut std::collections::HashMap<u32, u32> = &mut more;
        if i < 7 || more.insert(i, x).is_some() {
            return Err(bad());
        }
    }
    let rows_on_x = match get("--rows-on").as_deref() {
        None | Some("y") => false,
        Some("x") => true,
        Some(x) => return Err(format!("--rows-on {x}: x or y")),
    };
    Ok(Some((file.into(), Custom { tile: [t[0], t[1]], rows_on_x, local: [l[0], l[1], l[2]], sg: list("--sg", 1)?[0], shared: list("--shared", 1)?[0], more })))
}

pub fn main(a: &[String]) -> i32 {
    match run(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("tv linear: {e}");
            2
        }
    }
}

fn run(a: &[String]) -> Result<i32, String> {
    let (mut opt, mut flags): (Vec<(String, String)>, Vec<String>) = (vec![], vec![]);
    let mut it = a.iter();
    while let Some(k) = it.next() {
        match k.as_str() {
            "--plan" | "--fp16-sums" | "--no-values" => flags.push(k.clone()),
            "--op" | "--shape" | "--io" | "--zp" | "--row" | "--shapes" | "--only" | "--dir" | "--replace" | "--threads" | "--sgmap" | "--out" | "--json"
            | "--kernel" | "--tile" | "--local" | "--sg" | "--shared" | "--constant" | "--rows-on" | "--weight" => {
                opt.push((k.clone(), it.next().ok_or(format!("{k} needs a value"))?.clone()))
            }
            _ => return Err(format!("unknown argument {k} (see tv/src/linear/cli.rs)")),
        }
    }
    let get = |k: &str| opt.iter().find(|x| x.0 == k).map(|x| x.1.clone());
    let mut ms = Modules::new(&get("--dir").map(PathBuf::from).unwrap_or_else(shipped));
    for (_, v) in opt.iter().filter(|x| x.0 == "--replace") {
        let (n, f) = v.split_once('=').ok_or("--replace SHADER=FILE")?;
        ms.replace.insert(n.into(), f.into());
    }
    ms.no_values = flags.iter().any(|f| f == "--no-values");
    let custom = custom(&opt)?;
    if let Some((f, _)) = &custom {
        ms.replace.insert(KERNEL.into(), f.clone());
    }
    let threads = get("--threads").map(|x| x.parse::<usize>().map_err(|e| format!("{x}: {e}"))).transpose()?.unwrap_or(4);
    let numberings = match get("--sgmap") {
        None => Numbering::ALL.to_vec(),
        Some(x) => vec![*Numbering::ALL.iter().find(|n| n.name() == x).ok_or(format!("--sgmap {x}"))?],
    };
    let cs = if let Some(op) = get("--op") {
        let need = |k: &str| get(k).ok_or(format!("{k} is missing"));
        let row = get("--row").map(|r| format!("row={r}")).unwrap_or_default();
        let weight = get("--weight").map(|w| format!("weight={w}")).unwrap_or_default();
        let shape = need("--shape")?.replace(',', " ") + if op == "fp16" { " -" } else { "" };
        let l = format!("layer {op} {shape} {} {} {row} {weight}", need("--io")?, get("--zp").unwrap_or("-".into()));
        vec![Case::parse(&l)?]
    } else if get("--weight").is_some() {
        return Err("--weight belongs to --op fp16; in a list write weight=".into());
    } else {
        let f = get("--shapes").map(PathBuf::from).unwrap_or_else(|| repo_root().join("tv/linear/shapes.txt"));
        let mut cs = Case::list(&std::fs::read_to_string(&f).map_err(|e| format!("{}: {e}", f.display()))?)?;
        if let Some(o) = get("--only") {
            for n in o.split(',') {
                if !cs.iter().any(|c| c.name == n) {
                    return Err(format!("no case {n}"));
                }
            }
            cs.retain(|c| o.split(',').any(|n| n == c.name));
        }
        cs
    };
    if custom.is_some() && cs.iter().any(|c| c.row.is_some()) {
        return Err("a layer with row= and --kernel exclude each other".into());
    }
    let plan_only = flags.iter().any(|f| f == "--plan");
    if plan_only && get("--json").is_some() {
        return Err("--plan runs nothing, so it has no --json".into());
    }
    let (text, n, answers) = run_table(&mut ms, &cs, custom.as_ref().map(|c| &c.1), threads, &numberings, flags.iter().any(|f| f == "--fp16-sums"), true, plan_only);
    if let Some(o) = get("--out") {
        std::fs::write(&o, &text).map_err(|e| format!("{o}: {e}"))?;
    }
    if let Some(o) = get("--json") {
        let text = json::result(&ms, &cs, custom.as_ref(), &numberings, &answers)?;
        std::fs::write(&o, &text).map_err(|e| format!("{o}: {e}"))?;
    }
    Ok(if n[1] > 0 { 1 } else if n[2] > 0 { 3 } else { 0 })
}

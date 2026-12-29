//! `tv attn --kernel`: an attention shader that ExecuTorch does not know, against the definition of causal attention.
//!
//!   tv attn --kernel FILE.spv --tile ROWS,COLUMNS --local X,Y,Z --sg SIZE --shared BYTES (--shapes FILE [--only NAME,..] | --layer "LINE")
//!     [--constant ID=VALUE ..] [--json FILE] [--threads N] [--plan] (print, do not run)
//!
//! The interface is that of `sdpa_coopmat_prefill` in ExecuTorch commit cb889d560e (`ref/sdpa-cb889d560e`), the same as in
//! 8c3479b140. ExecuTorch's pack shader runs first and writes the packed K and V that the shader reads.
//!   bindings   0 output, 1 Q, 2 packed K, 3 packed V (fp16 buffers), 4 {D, H_q, S, 1}, 5 {D, H_kv, C_max, 1}, 6 input_pos
//!   constants  0 to 2 work-group size, 3 scale (fp32), 4 H_q * D, 5 C_max rounded up to a multiple of 64
//!   dispatch   1 work group on x, ceil(S / ROWS) on y, H_q on z: one for ROWS rows of one query head
//! COLUMNS: the columns of the context that the shader reads at a time, 16, 32 or 64. The pack shader fills the context up
//! to a multiple of it with zeros.
//!
//! A layer, in a file one per line, `#` for comments:
//!   name D S H_q H_kv input_pos C_max [alone]
//! D head dimension, S rows of Q, C_max rows of the caches. `alone`: also one order of the scores per row of a tile, in
//! which only that row rises after the first COLUMNS columns.
//!
//! Exit code: 0 all ACCEPT, 1 a REJECT, 3 no REJECT but an UNKNOWN, 2 usage or input error.

use std::collections::HashMap;
use std::path::Path;
use std::time::Instant;

use super::config::{Modules, Replace, SpecVal, Variant};
use super::iface::Rules;
use super::{check_all, iface, spec_ids, Case, Outcome, Verdict as Point, ORDERS, POINTS};
use crate::analysis::blocks;
use crate::check::repo_root;
use crate::interp::Prog;
use crate::linear::json::{document, list, object, quote, verdict};
use crate::spec::cli::load;
use crate::spec::exec::size_from_constants;
use crate::spec::{guarded, Kind, Verdict, Violation};
use crate::spirv::{op, sha256, Module};

/// The context capacity of the packed copies is a multiple of this (kContextAlign, SdpaCoopmat.cpp:41).
const ALIGN: usize = 64;
/// The constants that the host sets.
const HOST_CONSTANTS: u32 = 6;
/// Numbers of one cache, and scores of one step, above which a layer is not run.
const LARGEST: u64 = 1 << 26;

/// What the options say about the shader.
#[derive(Clone, Debug)]
pub struct Custom {
    pub tile: [usize; 2],
    pub local: [u32; 3],
    pub sg: u32,
    pub shared: u32,
    pub more: Vec<(u32, u32)>,
}

impl Custom {
    fn variant(&self, head_dim: usize) -> Variant {
        let mut spec = vec![
            (0, SpecVal::LocalX), (1, SpecVal::LocalY), (2, SpecVal::LocalZ), (3, SpecVal::Scale), (4, SpecVal::QRowStride), (5, SpecVal::Capacity),
        ];
        spec.extend(self.more.iter().map(|&(i, v)| (i, SpecVal::Raw(v))));
        Variant {
            name: "kernel".into(), head_dim, tile_m: self.tile[0], tile_n: self.tile[1],
            subgroup: self.sg, local: self.local, rules: Rules { shared: self.shared, relaxed: true, passes: false }, spec,
        }
    }
}

pub fn parse_layer(line: &str, custom: &Custom) -> Result<Case, String> {
    let bad = |t: &str| format!("{line}: {t}");
    let w: Vec<&str> = line.split_whitespace().collect();
    let alone = w.len() == 8 && w[7] == "alone";
    if w.len() != 7 && !alone {
        return Err(bad("name D S H_q H_kv input_pos C_max [alone] expected"));
    }
    let n = w[1..7].iter().map(|x| x.parse::<usize>().map_err(|e| bad(&format!("{x}: {e}")))).collect::<Result<Vec<_>, _>>()?;
    let [d, s, h, kvh, pos, cmax] = n[..] else { unreachable!() };
    if [d, s, h, kvh, cmax].contains(&0) || n.iter().any(|x| *x > 1 << 15) {
        return Err(bad("a size of 0, or above 32768"));
    }
    if d % 16 != 0 {
        return Err(bad("D has to be a multiple of 16, as for the pack shader"));
    }
    if h % kvh != 0 {
        return Err(bad("H_q has to be a multiple of H_kv"));
    }
    if pos + s > cmax {
        return Err(bad("input_pos + S is above C_max"));
    }
    Ok(Case { name: w[0].into(), v: custom.variant(d), s, h, kvh, pos, cmax, align: ALIGN, alone })
}

pub fn parse_layers(text: &str, custom: &Custom) -> Result<Vec<Case>, String> {
    text.lines().map(|l| l.split('#').next().unwrap()).filter(|l| !l.trim().is_empty()).map(|l| parse_layer(l, custom)).collect()
}

fn head(c: &Case) -> String {
    format!("{} D {} S {} H_q {} H_kv {} input_pos {} C_max {}", c.name, c.v.head_dim, c.s, c.h, c.kvh, c.pos, c.cmax)
}

/// Work groups of the shader: x, y, z.
fn groups(c: &Case) -> [usize; 3] {
    [1, c.s.div_ceil(c.v.tile_m), c.h]
}

pub struct Answer {
    pub verdict: Verdict,
    /// None if nothing ran.
    pub outcome: Option<Outcome>,
    pub seconds: f64,
}

/// What can be said without running it.
fn suitable(m: &Module, c: &Case) -> Result<(), String> {
    if !size_from_constants(m) {
        return Err("the work-group size does not come from the constants 0 to 2".into());
    }
    if let Some((i, _)) = c.v.spec.iter().find(|x| x.0 >= HOST_CONSTANTS && !m.insts.iter().any(|k| k.op == op::DECORATE && k.w[1..] == [1, x.0])) {
        return Err(format!("--constant {i}: the shader has no such constant"));
    }
    let numbers = [c.cap(), c.kvh, c.v.head_dim].iter().map(|x| *x as u64).product::<u64>();
    let scores = [c.s, c.h, c.ctx()].iter().map(|x| *x as u64).product::<u64>();
    if numbers.max(scores) > LARGEST {
        return Err(format!("too large to run: {numbers} numbers in a cache, {scores} scores, the most is {LARGEST}"));
    }
    let (spec, scale) = spec_ids(&c.v.spec, c, c.v.local);
    let p = Prog::new(m, &spec)?;
    let local = iface::check(&p, &scale, c.v.rules)?.local;
    if local != c.v.local {
        return Err(format!("the shader's work-group size is {local:?}, not that of --local {:?}", c.v.local));
    }
    if local[0] * local[1] * local[2] % c.v.subgroup != 0 {
        return Err(format!("work groups of {local:?} are not full subgroups of {}", c.v.subgroup));
    }
    Ok(())
}

/// The five points of `tv attn` as one verdict.
fn joined(points: &[Point]) -> Verdict {
    let kind = |k: usize, t: &str| match k {
        _ if t.contains("is not uniform in work group") || t.contains(" differs between invocations ") => Kind::Barrier,
        _ if t.contains(" must be aligned to ") => Kind::Align,
        0 => Kind::Race,
        1 => Kind::Bounds,
        2 => Kind::Ownership,
        _ => Kind::Value,
    };
    let faults: Vec<Violation> = points.iter().enumerate().filter_map(|(k, p)| match p {
        Point::Reject(t) => {
            // the name by which `linear::json` knows ExecuTorch's shader
            let pre = if t.contains(": pack: ") { "pack shader, " } else { "" };
            Some(Violation { kind: kind(k, t), text: format!("{pre}{t}") })
        }
        _ => None,
    }).collect();
    if !faults.is_empty() {
        return Verdict::Reject(faults);
    }
    let unknown = points.iter().zip(POINTS).find_map(|(p, name)| match p {
        Point::Unknown(t) => Some(format!("{name}: {t}")),
        _ => None,
    });
    unknown.map_or(Verdict::Accept, Verdict::Unknown)
}

pub fn run_case(ms: &Result<Modules, String>, c: &Case, threads: usize) -> Answer {
    let t = Instant::now();
    let r = ms.as_ref().map_err(|e| e.clone()).and_then(|ms| {
        guarded(|| {
            suitable(&ms.prefill["kernel"], c)?;
            check_all(ms, std::slice::from_ref(c), &ORDERS, 1, threads).pop().ok_or("nothing ran".to_string())
        })?
    });
    let seconds = t.elapsed().as_secs_f64();
    match r {
        Ok(o) => Answer { verdict: joined(&o.verdicts), outcome: Some(o), seconds },
        Err(e) => Answer { verdict: Verdict::Unknown(e), outcome: None, seconds },
    }
}

/// ExecuTorch's pack shader and the shader of the question.
pub fn modules(kernel: Module) -> Result<Modules, String> {
    let f = repo_root().join("tv/attn_variants.txt");
    let text = std::fs::read_to_string(&f).map_err(|e| format!("{}: {e}", f.display()))?;
    let mut ms = Modules::load(&text, &Replace::new(), Some(&[]))?;
    ms.prefill = HashMap::from([("kernel".to_string(), kernel)]);
    Ok(ms)
}

fn json(cs: &[Case], answers: &[Answer], ms: &Result<Modules, String>, sha: &str) -> String {
    let layers = cs.iter().zip(answers).map(|(c, a)| {
        let (word, faults, reason) = verdict(&a.verdict, "attn");
        let all: usize = groups(c).iter().product();
        // an execution that stopped leaves nothing to count
        let o = a.outcome.as_ref().filter(|o| !o.cov_prefill.is_empty());
        let blocks = match (o, ms) {
            (Some(o), Ok(ms)) => blocks(&ms.prefill["kernel"], &o.cov_prefill),
            _ => vec![],
        };
        let never = blocks.iter().filter(|b| !b.1).map(|(id, _, what)| object(&[("label", id.to_string()), ("holds", quote(what))]));
        let o = object(&[
            ("name", quote(&c.name)),
            ("op", quote("attention")),
            ("interface", quote("sdpa_coopmat_prefill")),
            ("head_dim", c.v.head_dim.to_string()),
            ("rows", c.s.to_string()),
            ("query_heads", c.h.to_string()),
            ("kv_heads", c.kvh.to_string()),
            ("input_pos", c.pos.to_string()),
            ("context_max", c.cmax.to_string()),
            ("sha256", quote(sha)),
            ("verdict", quote(word)),
            ("faults", faults),
            ("reason", reason),
            ("assumes", list([])),
            ("workgroups_run", if o.is_some() { all } else { 0 }.to_string()),
            ("workgroups", all.to_string()),
            ("numberings_run", (o.is_some() as u32).to_string()),
            ("orders_run", if o.is_some() { c.orders(&ORDERS).len() } else { 0 }.to_string()),
            ("outputs_compared", o.map_or(0, |o| o.compared).to_string()),
            ("seconds", format!("{:.3}", a.seconds)),
            ("blocks", blocks.len().to_string()),
            ("blocks_never_run", list(never)),
        ]);
        (word, o)
    });
    document("tv attn", ["shuffled"], layers)
}

fn show(c: &Case, a: &Answer) -> String {
    let mut t = format!("{}: {}\n", head(c), a.verdict.word());
    match &a.verdict {
        Verdict::Accept => {}
        Verdict::Reject(l) => l.iter().for_each(|x| t += &format!("    [{}] {}\n", x.kind.name(), x.text)),
        Verdict::Unknown(e) => t += &format!("    {e}\n"),
    }
    t
}

/// `a`: the arguments after "attn".
pub fn main(a: &[String]) -> i32 {
    match run(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("tv attn --kernel: {e}");
            2
        }
    }
}

fn custom(get: &dyn Fn(&str) -> Option<String>, constants: Vec<&String>) -> Result<Custom, String> {
    fn numbers<const N: usize>(get: &dyn Fn(&str) -> Option<String>, k: &str) -> Result<[u32; N], String> {
        let t = get(k).ok_or(format!("{k} is missing"))?;
        let v = t.split(',').map(|x| x.trim().parse::<u32>().map_err(|e| format!("{k} {t}: {e}"))).collect::<Result<Vec<_>, _>>()?;
        let v: [u32; N] = v.try_into().map_err(|_| format!("{k} {t}: {N} numbers expected"))?;
        if v.contains(&0) { Err(format!("{k} {t}: positive numbers expected")) } else { Ok(v) }
    }
    let [rows, columns] = numbers(get, "--tile")?;
    if ![16, 32, 64].contains(&columns) || rows > 1 << 15 {
        return Err("--tile ROWS,COLUMNS: COLUMNS is 16, 32 or 64, ROWS at most 32768".into());
    }
    let local: [u32; 3] = numbers(get, "--local")?;
    if local.iter().any(|x| *x > 1 << 10) {
        return Err("--local: at most 1024 invocations".into());
    }
    let mut more: Vec<(u32, u32)> = vec![];
    for v in constants {
        let two = v.split_once('=').and_then(|(i, x)| Some((i.parse::<u32>().ok()?, x.parse::<u32>().ok()?)));
        match two {
            Some((i, _)) if i < HOST_CONSTANTS => return Err(format!("--constant {v}: the host sets the constants 0 to 5")),
            Some((i, x)) if !more.iter().any(|m| m.0 == i) => more.push((i, x)),
            _ => return Err(format!("--constant {v}: ID=VALUE, each once")),
        }
    }
    let ([sg], [shared]) = (numbers(get, "--sg")?, numbers(get, "--shared")?);
    Ok(Custom { tile: [rows as usize, columns as usize], local, sg, shared, more })
}

fn run(a: &[String]) -> Result<i32, String> {
    let (mut opt, mut plan): (Vec<(String, String)>, bool) = (vec![], false);
    let mut it = a.iter();
    while let Some(k) = it.next() {
        match k.as_str() {
            "--plan" => plan = true,
            "--kernel" | "--tile" | "--local" | "--sg" | "--shared" | "--constant" | "--shapes" | "--only" | "--layer" | "--json" | "--threads" => {
                if k != "--constant" && opt.iter().any(|x| x.0 == *k) {
                    return Err(format!("{k} twice"));
                }
                opt.push((k.clone(), it.next().ok_or(format!("{k} needs a value"))?.clone()))
            }
            _ => return Err(format!("unknown argument {k} (see tv/src/attn/foreign.rs)")),
        }
    }
    let get = |k: &str| opt.iter().find(|x| x.0 == k).map(|x| x.1.clone());
    let custom = custom(&get, opt.iter().filter(|x| x.0 == "--constant").map(|x| &x.1).collect())?;
    let file = get("--kernel").ok_or("--kernel is missing")?;
    let threads = get("--threads").map_or(Ok(4), |x| x.parse::<usize>().map_err(|e| format!("--threads {x}: {e}")))?.clamp(1, 256);
    let cs = match (get("--shapes"), get("--layer"), get("--only")) {
        (None, Some(l), None) => vec![parse_layer(&l, &custom)?],
        (Some(f), None, only) => {
            let mut cs = parse_layers(&std::fs::read_to_string(&f).map_err(|e| format!("{f}: {e}"))?, &custom)?;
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
    if plan {
        if get("--json").is_some() {
            return Err("--plan runs nothing, so it has no --json".into());
        }
        for c in &cs {
            let mut k: Vec<_> = spec_ids(&c.v.spec, c, c.v.local).0.into_iter().collect();
            k.sort();
            println!("{}", head(c));
            println!("    kernel constants {},3=scale work groups {:?}", k.iter().map(|(i, v)| format!("{i}={v}")).collect::<Vec<_>>().join(","), groups(c));
        }
        return Ok(0);
    }
    let bytes = std::fs::read(&file).map_err(|e| format!("{file}: {e}"))?;
    let ms = load(Path::new(&file)).and_then(modules);
    let (mut n, mut answers) = ([0usize; 3], vec![]);
    for c in &cs {
        let r = run_case(&ms, c, threads);
        print!("{}", show(c, &r));
        eprintln!("{}: {:.2} s", c.name, r.seconds);
        n[match r.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
        answers.push(r);
    }
    println!("total: {} ACCEPT, {} REJECT, {} UNKNOWN", n[0], n[1], n[2]);
    if let Some(o) = get("--json") {
        std::fs::write(&o, json(&cs, &answers, &ms, &sha256(&bytes))).map_err(|e| format!("{o}: {e}"))?;
    }
    Ok(if n[1] > 0 { 1 } else if n[2] > 0 || cs.is_empty() { 3 } else { 0 })
}

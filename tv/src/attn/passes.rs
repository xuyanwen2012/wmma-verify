//! `tv attn --passes PLAN [--json FILE] [--shared BYTES]`: causal attention in several dispatches, one after the other, as
//! ExecuTorch does it without cooperative matrices: scores, softmax, output. Any shaders with any division of the work.
//!
//! The plan has one line for the layer and one for each dispatch. `#` begins a comment. Files are relative to the plan.
//!   layer NAME D S H_q H_kv input_pos C_max
//!   pass NAME FILE.spv SUBGROUP|- X,Y,Z RESOURCE,RESOURCE,..  the work groups, and what is bound at 0, 1, ..
//! Resources, all buffers of fp16 but the uniforms:
//!   output       [S][H_q][D]                     has to be written once, everywhere
//!   q            [S][H_q][D]
//!   k, v         [C_max][H_kv][D]                nothing is known about what lies behind the context, input_pos + S
//!   weights_a, weights_b  H_q * up4(S) * up4(input_pos + S) numbers  scratch: nothing is known about them before the first pass
//!   q_sizes {D, H_q, S, 1}, kv_sizes {D, H_kv, C_max, 1}, input_pos   uniforms
//! The specialization constants are filled in already, the scale 1 / sqrt(D) among them. A full barrier stands between two
//! dispatches.
//!
//! What is decided: races, accesses outside of a buffer or an array, an input that is written, an element that is written
//! twice, an output that is not written, a loop that does not end. All of it for the six inputs of `INPUTS` only: where a
//! branch or an index depends on the numbers in q, k or v, other numbers may take a path that nobody looked at. ACCEPT
//! says nothing about that path. The numbers are compared for the same inputs in fp32 and fp16 arithmetic: a value that
//! comes from scratch that nobody wrote, or from behind the context, is NaN and shows there; a branch or an index that
//! depends on one has no verdict. What Vulkan leaves to the device (`Way`) runs in two ways each. How precise a kernel is,
//! only a GPU can say.
//!
//! Exit code: as for `--kernel`.

use std::collections::HashMap;
use std::path::Path;
use std::time::Instant;

use super::config::Variant;
use super::dom::{round16, splitmix, Ieee};
use super::exec::{Buf, Elems, Exec, Findings, Off};
use super::inexact::{self, Use};
use super::iface::Rules;
use super::{never_written, reference_row, Case, Inputs, Order};
use crate::analysis::blocks;
use crate::interp::{Prog, Spec};
use crate::linear::json::{document, list, object, quote, verdict};
use crate::spec::cli::load_with;
use crate::spec::{guarded, Kind, Verdict, Violation};
use crate::spirv::{op, sha256, Module};

const UNIFORMS: [&str; 3] = ["q_sizes", "kv_sizes", "input_pos"];
const BUFFERS: [&str; 6] = ["output", "q", "k", "v", "weights_a", "weights_b"];
/// V is an integer in -8..8. A kernel in fp16 is off by less than 0.05.
const TOL: f64 = 0.15;
/// Rows that have an order of the scores of their own. Any number does that fits D.
const ROWS: usize = 8;
const COLUMNS: usize = 16;
/// Scores of a layer above which it is not run.
const LARGEST: usize = 1 << 22;

pub struct Pass {
    pub name: String,
    /// Or why this tool cannot run it.
    pub module: Result<Module, String>,
    pub sha: String,
    pub subgroup: Option<u32>,
    pub groups: [u32; 3],
    pub bound: Vec<String>,
}

#[derive(Clone, Copy)]
enum Input {
    /// Q is a unit row, so that each row has the scores of `Order`.
    Ordered(Order),
    /// Everything is dense.
    Dense,
}
const INPUTS: [Input; 6] = [
    Input::Dense, Input::Ordered(Order::Random), Input::Ordered(Order::Rising), Input::Ordered(Order::Falling),
    Input::Ordered(Order::Peaks), Input::Ordered(Order::Flat),
];

impl Input {
    fn name(self) -> String {
        match self {
            Input::Dense => "dense inputs".into(),
            Input::Ordered(o) => format!("scores in the order {}", o.name()),
        }
    }

    fn make(self, c: &Case) -> Inputs<f32> {
        let d = c.v.head_dim;
        let scale = 1.0 / (d as f64).sqrt();
        let small = |t: u64, i: usize| (splitmix(t << 40 ^ i as u64) % 17) as f32 - 8.0;
        let cache = |f: &dyn Fn(usize) -> f32| -> Vec<f32> { (0..c.cmax * c.kvh * d).map(|i| if i / (c.kvh * d) < c.ctx() { f(i) } else { f32::NAN }).collect() };
        let rows = ROWS.min(d);
        let (q, k): (Vec<f32>, _) = match self {
            Input::Dense => ((0..c.s * c.h * d).map(|i| small(1, i) / 8.0).collect(), cache(&|i| small(2, i))),
            Input::Ordered(o) => (
                (0..c.s * c.h * d).map(|i| if i % d == i / (c.h * d) % rows { 1.0 } else { 0.0 }).collect(),
                cache(&|i| {
                    let (row, col) = (i % d, i / (c.kvh * d));
                    if row < rows { round16((o.score(0, row, col, (ROWS, COLUMNS)) / scale) as f32) } else { 0.0 }
                }),
            ),
        };
        Inputs { q, k, v: cache(&|i| small(3, i)), scale: scale as f32 }
    }
}

fn up4(x: usize) -> usize {
    x.next_multiple_of(4)
}

/// What Vulkan leaves to the device. A shader that sees it runs with each.
#[derive(Clone, Copy)]
struct Way {
    elems: Elems,
    /// Bytes behind the end of the buffers that `.length()` counts.
    spare: u64,
    /// The error of functions and divisions (`Exec::off`).
    off: Off,
}
const SPARE: u64 = 1 << 16;
const fn off(off: Off) -> Way {
    Way { elems: Elems::Rows, spare: 0, off }
}
const WAYS: [Way; 3] = [off(Off::Not), Way { elems: Elems::Scattered, spare: 0, off: Off::Not }, Way { elems: Elems::Rows, spare: SPARE, off: Off::Not }];
/// Each input runs with one pair, to save time: a layer runs with all. Only the first two inputs do if nothing is decided.
const ERRORS: [[Off; 2]; 3] = [[Off::Up, Off::Down], [Off::Mixed(1), Off::Mixed(!1)], [Off::Mixed(2), Off::Mixed(!2)]];

/// Whether the first way showed that the others may differ.
#[derive(Default)]
struct Sees {
    /// Single elements of a cooperative matrix were read or written.
    apart: bool,
}

/// The output of all passes, and what was found on the way. `cov` gets the instructions that ran, for each pass, and `sees`
/// what else the ways of a device may change.
#[allow(clippy::too_many_arguments)]
fn run(passes: &[Pass], c: &Case, inputs: Inputs<f32>, shared: u32, way: Way, cov: &mut [Vec<bool>], found: &mut Vec<(String, Findings)>, sees: &mut Sees) -> Result<Buf<f32>, String> {
    let d = c.v.head_dim;
    let scratch = c.h * up4(c.s) * up4(c.ctx());
    let mut bufs = HashMap::from([
        ("output", Buf::output("output", c.s * c.h * d, f32::NAN)),
        ("q", Buf::input("q", inputs.q)),
        ("k", Buf::input("k", inputs.k)),
        ("v", Buf::input("v", inputs.v)),
        ("weights_a", Buf::output("weights_a", scratch, f32::NAN)),
        ("weights_b", Buf::output("weights_b", scratch, f32::NAN)),
    ]);
    for name in ["weights_a", "weights_b"] {
        bufs.get_mut(name).unwrap().init.fill(true); // reading them is no fault, only what they hold is nothing
    }
    let u = |x: usize| x as u32;
    let rules = Rules { shared, relaxed: true, passes: true };
    for (n, pass) in passes.iter().enumerate() {
        let p = pass.module.as_ref().map_err(String::clone).and_then(|m| Prog::with(m, &Spec::new(), true)).map_err(|e| format!("{}: {e}", pass.name))?;
        let mut dom = Ieee;
        let mut e = Exec::new(&p, &mut dom, &[], 0.0, pass.subgroup, rules).map_err(|e| format!("{}: {e}", pass.name))?;
        (e.groups, e.elems, e.spare) = (pass.groups, Some(way.elems), Some(way.spare));
        e.off = way.off;
        for (at, name) in pass.bound.iter().enumerate() {
            match name.as_str() {
                "q_sizes" => drop(e.ubos.insert(u(at), vec![u(d), u(c.h), u(c.s), 1])),
                "kv_sizes" => drop(e.ubos.insert(u(at), vec![u(d), u(c.kvh), u(c.cmax), 1])),
                "input_pos" => drop(e.ubos.insert(u(at), vec![u(c.pos)])),
                name => {
                    let mut b = bufs.remove(name).expect("bound once in a pass");
                    b.writes = 0;
                    if name != "output" {
                        b.by.fill(0); // the next pass may write it again
                    }
                    e.bufs.insert(u(at), b);
                }
            }
        }
        let mut end = Ok(());
        'all: for z in 0..pass.groups[2] {
            for y in 0..pass.groups[1] {
                for x in 0..pass.groups[0] {
                    end = e.run_wg([x, y, z]);
                    if end.is_err() {
                        break 'all;
                    }
                }
            }
        }
        for (at, name) in pass.bound.iter().enumerate() {
            if let Some(b) = e.bufs.remove(&u(at)) {
                bufs.insert(BUFFERS[BUFFERS.iter().position(|x| x == name).unwrap()], b);
            }
        }
        if cov[n].is_empty() {
            cov[n] = vec![false; e.cov.len()];
        }
        cov[n].iter_mut().zip(&e.cov).for_each(|(a, b)| *a |= b);
        sees.apart |= e.apart;
        found.push((pass.name.clone(), std::mem::take(&mut e.find)));
        end.map_err(|e| format!("{}: {e}", pass.name))?;
    }
    Ok(bufs.remove("output").unwrap())
}

pub struct Answer {
    pub verdict: Verdict,
    pub compared: usize,
    /// To the end, for all inputs.
    pub ran: bool,
    pub cov: Vec<Vec<bool>>,
    /// The largest difference to the definition.
    pub worst: f64,
}

pub fn check(passes: &[Pass], c: &Case, shared: u32) -> Answer {
    let (mut cov, mut worst) = (vec![vec![]; passes.len()], 0.0f64);
    let lengths = passes.iter().any(|p| p.module.iter().flat_map(|m| &m.insts).any(|i| i.op == op::ARRAY_LENGTH));
    let known: Vec<_> = passes.iter().filter_map(|p| Some((p.module.as_ref().ok()?, &p.bound[..]))).collect();
    let errors = inexact::of(&known);
    for (turn, input) in INPUTS.into_iter().enumerate() {
        let mut sees = Sees::default();
        for way in WAYS.into_iter().chain(ERRORS[turn % ERRORS.len()].map(off)) {
            if way.elems == Elems::Scattered && !sees.apart || way.spare > 0 && !lengths || way.off != Off::Not && match errors {
                Use::Not => true,
                Use::Smooth => turn > 1,
                Use::Decides => false,
            } {
                continue;
            }
            let Some(verdict) = one(passes, c, input, shared, way, &mut cov, &mut worst, &mut sees) else { continue };
            let who = if way.elems == Elems::Scattered {
                "it depends on which elements of a cooperative matrix each invocation holds, or how many, and Vulkan leaves that to the device (loop to .length() and treat every element alike). With another order: ".into()
            } else if way.spare > 0 {
                format!("buffers bound with {SPARE} bytes past their end, which .length() sees: ")
            } else if way.off != Off::Not {
                "the output hangs on the last bits of a function such as log2 or of a division, and with the error that Vulkan allows for these it comes out another way: ".into()
            } else if sees.apart {
                "with the elements of a cooperative matrix held row by row, which Vulkan does not promise: ".into()
            } else {
                String::new()
            };
            let verdict = match verdict {
                Verdict::Reject(l) => Verdict::Reject(l.into_iter().map(|v| Violation { text: who.clone() + &v.text, ..v }).collect()),
                Verdict::Unknown(t) => Verdict::Unknown(who + &t),
                v => v,
            };
            return Answer { verdict, compared: 0, ran: false, cov: vec![], worst };
        }
    }
    Answer { verdict: Verdict::Accept, compared: c.s * c.h * c.v.head_dim, ran: true, cov, worst }
}

/// One input. None: nothing is wrong. `worst` gets the largest difference to the definition.
#[allow(clippy::too_many_arguments)]
fn one(passes: &[Pass], c: &Case, input: Input, shared: u32, way: Way, cov: &mut [Vec<bool>], worst: &mut f64, sees: &mut Sees) -> Option<Verdict> {
    let (inputs, mut found) = (input.make(c), vec![]);
    let copy = Inputs { q: inputs.q.clone(), k: inputs.k.clone(), v: inputs.v.clone(), scale: inputs.scale };
    let out = guarded(|| run(passes, c, copy, shared, way, cov, &mut found, sees)).and_then(|r| r);
    let mut faults = vec![];
    for (pass, f) in &found {
        for (kind, x) in [(Kind::Race, &f.race), (Kind::Bounds, &f.bounds), (Kind::Ownership, &f.cover), (Kind::Value, &f.fault)] {
            if let Some(t) = &x.first {
                let kind = match kind {
                    Kind::Race if t.contains("is not uniform in work group") || t.contains(" differs between invocations ") => Kind::Barrier,
                    Kind::Bounds if t.contains(" must be aligned to ") => Kind::Align,
                    kind => kind,
                };
                let more = if x.n > 1 { format!(" (and {} more)", x.n - 1) } else { String::new() };
                faults.push(Violation { kind, text: format!("{pass}: {t}{more}") });
            }
        }
    }
    if !faults.is_empty() {
        return Some(Verdict::Reject(faults));
    }
    if let Some(t) = found.iter().find_map(|(p, f)| f.race_unknown.first.as_ref().map(|t| format!("{p}: ordered only by a barrier without memory semantics and separate memory barriers: {t}"))) {
        return Some(Verdict::Unknown(t));
    }
    let out = match out {
        Ok(out) => out,
        Err(e) => return Some(Verdict::Unknown(e)),
    };
    if let Some(t) = never_written(c, &out) {
        return Some(Verdict::Reject(vec![Violation { kind: Kind::Ownership, text: t }]));
    }
    let d = c.v.head_dim;
    let mut bad: Option<(f64, String)> = None;
    for s in 0..c.s {
        for h in 0..c.h {
            for (x, want) in reference_row(c, &inputs, s, h).into_iter().enumerate() {
                let got = out.data[(s * c.h + h) * d + x] as f64;
                let e = if got.is_finite() { (got - want).abs() } else { f64::INFINITY };
                *worst = worst.max(e);
                if e > TOL && bad.as_ref().is_none_or(|b| e > b.0) {
                    bad = Some((e, format!("{}: output [s={s}][h={h}][d={x}] is {got:.4}, expected {want:.4}{}", input.name(),
                        if got.is_nan() { "; NaN also stands for scratch that no pass wrote, for the caches behind the context and for undefined values" } else { "" })));
                }
            }
        }
    }
    bad.map(|(_, text)| Verdict::Reject(vec![Violation { kind: Kind::Value, text }]))
}

/// `folder`: of the plan, for the files that it names.
fn parse(text: &str, folder: &Path) -> Result<(Case, Vec<Pass>), String> {
    let (mut layer, mut passes) = (None, vec![]);
    for line in text.lines().map(|l| l.split('#').next().unwrap().trim()).filter(|l| !l.is_empty()) {
        let bad = |t: &str| format!("{line}: {t}");
        let w: Vec<&str> = line.split_whitespace().collect();
        let number = |x: &str| x.parse::<usize>().map_err(|e| bad(&format!("{x}: {e}")));
        match w[..] {
            ["layer", name, d, s, h, kvh, pos, cmax] if layer.is_none() => {
                let (d, s, h, kvh, pos, cmax) = (number(d)?, number(s)?, number(h)?, number(kvh)?, number(pos)?, number(cmax)?);
                if [d, s, h, kvh].contains(&0) || [d, s, h, kvh, pos, cmax].iter().any(|x| *x > 1 << 15) {
                    return Err(bad("a size of 0, or above 32768"));
                }
                if d % 4 != 0 || h % kvh != 0 || pos + s > cmax {
                    return Err(bad("D is a multiple of 4, H_q one of H_kv, and input_pos + S at most C_max"));
                }
                if s * h * (pos + s) > LARGEST {
                    return Err(bad("too large to run"));
                }
                let v = Variant {
                    name: "passes".into(), head_dim: d, tile_m: ROWS, tile_n: COLUMNS, subgroup: 0, local: [0; 3],
                    rules: Rules::HOST, spec: vec![],
                };
                layer = Some(Case { name: name.into(), v, s, h, kvh, pos, cmax, align: 1, alone: false });
            }
            ["pass", name, file, sg, groups, bound] => {
                let groups: Vec<u32> = groups.split(',').map(|x| number(x).map(|x| x as u32)).collect::<Result<_, _>>()?;
                let groups: [u32; 3] = groups.try_into().map_err(|_| bad("work groups are X,Y,Z"))?;
                if groups.contains(&0) || groups.iter().map(|x| *x as u64).product::<u64>() > 1 << 20 {
                    return Err(bad("1 to 1048576 work groups"));
                }
                let bound: Vec<String> = bound.split(',').map(String::from).collect();
                for (i, name) in bound.iter().enumerate() {
                    if !UNIFORMS.contains(&&**name) && !BUFFERS.contains(&&**name) {
                        return Err(bad(&format!("no resource {name}")));
                    }
                    if bound[..i].contains(name) {
                        return Err(bad(&format!("{name} twice")));
                    }
                }
                let path = folder.join(file);
                let bytes = std::fs::read(&path).map_err(|e| format!("{file}: {e}"))?;
                passes.push(Pass {
                    name: name.into(), module: load_with(&path, true), sha: sha256(&bytes),
                    subgroup: if sg == "-" { None } else { Some(number(sg)? as u32) }, groups, bound,
                });
            }
            _ => return Err(bad("neither `layer NAME D S H_q H_kv input_pos C_max`, once, nor `pass NAME FILE SUBGROUP X,Y,Z RESOURCES`")),
        }
    }
    if passes.is_empty() {
        return Err("no pass".into());
    }
    Ok((layer.ok_or("no layer")?, passes))
}

fn json(c: &Case, passes: &[Pass], a: &Answer, seconds: f64) -> String {
    let (word, faults, reason) = verdict(&a.verdict, "attn");
    let all: u64 = passes.iter().map(|p| p.groups.iter().map(|x| *x as u64).product::<u64>()).sum();
    let mut never = vec![];
    let mut count = 0;
    for (p, cov) in passes.iter().zip(&a.cov).filter(|x| a.ran && !x.1.is_empty()) {
        let blocks = blocks(p.module.as_ref().expect("it ran"), cov);
        count += blocks.len();
        never.extend(blocks.iter().filter(|b| !b.1).map(|(id, _, what)| object(&[("pass", quote(&p.name)), ("label", id.to_string()), ("holds", quote(what))])));
    }
    let layer = object(&[
        ("name", quote(&c.name)),
        ("op", quote("attention")),
        ("interface", quote("passes")),
        ("head_dim", c.v.head_dim.to_string()),
        ("rows", c.s.to_string()),
        ("query_heads", c.h.to_string()),
        ("kv_heads", c.kvh.to_string()),
        ("input_pos", c.pos.to_string()),
        ("context_max", c.cmax.to_string()),
        ("sha256", list(passes.iter().map(|p| quote(&p.sha)))),
        ("verdict", quote(word)),
        ("faults", faults),
        ("reason", reason),
        ("assumes", list([])),
        ("workgroups_run", if a.ran { all } else { 0 }.to_string()),
        ("workgroups", all.to_string()),
        ("numberings_run", (a.ran as u32).to_string()),
        ("orders_run", if a.ran { INPUTS.len() } else { 0 }.to_string()),
        ("outputs_compared", a.compared.to_string()),
        ("largest_error", if a.worst.is_finite() { format!("{:.6}", a.worst) } else { "null".into() }),
        ("seconds", format!("{seconds:.3}")),
        ("blocks", count.to_string()),
        ("blocks_never_run", list(never)),
    ]);
    document("tv attn", ["shuffled"], [(word, layer)])
}

fn answer(a: &[String]) -> Result<i32, String> {
    let mut opt = HashMap::new();
    let mut it = a.iter();
    while let Some(k) = it.next() {
        if !["--passes", "--json", "--shared", "--threads"].contains(&&**k) {
            return Err(format!("unknown argument {k} (see tv/src/attn/passes.rs)"));
        }
        if opt.insert(k.as_str(), it.next().ok_or(format!("{k} needs a value"))?).is_some() {
            return Err(format!("{k} twice"));
        }
    }
    let file = opt.get("--passes").ok_or("--passes is missing")?;
    let shared = opt.get("--shared").map_or(Ok(16384), |x| x.parse::<u32>().map_err(|e| format!("--shared {x}: {e}")))?;
    let text = std::fs::read_to_string(file).map_err(|e| format!("{file}: {e}"))?;
    let (c, passes) = parse(&text, Path::new(file).parent().unwrap_or(Path::new("")))?;
    // unlike --kernel, a constant that is left has the value of the shader, so it is refused
    if let Some(p) = passes.iter().find(|p| p.module.iter().flat_map(|m| &m.insts).any(|i| matches!(i.op, op::SPEC_CONSTANT | op::SPEC_CONSTANT_TRUE | op::SPEC_CONSTANT_FALSE))) {
        return Err(format!("{}: specialization constants are left to fill in", p.name));
    }
    let t = Instant::now();
    let r = check(&passes, &c, shared);
    let seconds = t.elapsed().as_secs_f64();
    println!("{}: {}, the largest error is {:.4}", c.name, r.verdict.word(), r.worst);
    match &r.verdict {
        Verdict::Accept => {}
        Verdict::Reject(l) => l.iter().for_each(|x| println!("    [{}] {}", x.kind.name(), x.text)),
        Verdict::Unknown(e) => println!("    {e}"),
    }
    eprintln!("{}: {seconds:.2} s", c.name);
    if let Some(o) = opt.get("--json") {
        std::fs::write(o, json(&c, &passes, &r, seconds)).map_err(|e| format!("{o}: {e}"))?;
    }
    Ok(match r.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 3 })
}

/// `a`: the arguments after "attn".
pub fn main(a: &[String]) -> i32 {
    match answer(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("tv attn --passes: {e}");
            2
        }
    }
}

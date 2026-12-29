//! `tv linear`: do the SPIR-V shaders that ExecuTorch runs for a 4-bit or fp16 linear layer compute that
//! layer on one shape? Executes the weight pack shader, for 8da4w the quantize-and-pack shader,
//! and the linear shader on what they wrote, and compares every output element with the
//! definition (`def.rs`). See docs/FINDINGS-item13.md.

pub mod cli;
pub mod def;
pub mod exec;
pub mod floats;
mod fp16;
pub mod host;
pub mod json;
pub mod val;

use std::collections::BTreeSet;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Mutex;
use std::time::Instant;

use crate::spec::exec::Spec;
use crate::spec::sym::Bad;
use crate::spec::{Kind, Verdict, Violation};
use crate::spirv::Module;
use def::El;
use exec::{Elems, Buf, Dispatch, Iface, Img, Machine, Numbering, Prog};
use host::{Io, Layer, Plan, Run, Zp};
use val::{Cmp, Scratch, Word, S};

pub struct Job<'a> {
    pub layer: Layer,
    pub plan: &'a Plan,
    pub pack: &'a Module,
    pub quant: Option<&'a Module>,
    pub linear: &'a Module,
    pub threads: usize,
    /// The linear shader runs once with each. `Numbering::ALL` unless the question asks for one.
    pub numberings: &'a [Numbering],
    /// Take sums and products in fp16 as right where the definition has fp32 (`Stats::halved`).
    pub fp16_sums: bool,
    /// Find out only whether the linear shader is harmless (`Stats::harmless`), which takes a fraction of the time: tensor
    /// data has no value, nothing is compared and the shaders before it do not run. Never ACCEPT.
    pub no_values: bool,
}

#[derive(Default, Clone, Debug)]
pub struct Stats {
    /// work groups executed: pack, quantize, linear (in each numbering); and the size of the linear
    /// dispatch
    pub pack: u64,
    pub quant: u64,
    pub linear: u64,
    pub groups: u64,
    /// numberings of the subgroups the linear shader ran with
    pub numberings: u64,
    /// output elements compared, group sums compared
    pub elements: u64,
    pub sums: u64,
    pub steps: u64,
    pub seconds: f64,
    /// blocks of the linear shader that do something, and those of them that no invocation came to in any
    /// numbering: the label, and what is in the block. Empty, both, if the shader did not run
    pub blocks: u64,
    pub never: Vec<(u32, String)>,
    /// the linear shader adds or multiplies tensor data in fp16, which `Job::fp16_sums` allowed
    pub halved: bool,
    /// With `Verdict::Unknown`: the linear shader ran to its end in every numbering and did nothing that is wrong whatever
    /// the open values are. No access is out of bounds, no two race, all invocations come to the same barriers, and no
    /// address, branch or barrier depends on an open value. What is open is the numbers in the output.
    pub harmless: bool,
    /// the operations whose result the tool did not compute, if `harmless`
    pub opaque: Vec<String>,
}

pub struct Answer {
    pub verdict: Verdict,
    /// If some invocations returned while the rest of their work group waited at a barrier (which
    /// alone makes the verdict REJECT): the verdict on everything else, with a returned
    /// invocation not taking part in later barriers.
    pub rest: Option<Verdict>,
    pub stats: Stats,
}

/// Work groups the tool is willing to execute, and 32-bit words of a packed tensor.
const MAX_GROUPS: u64 = 1 << 20;
const MAX_WORDS: u64 = 1 << 22;
/// Address space for the stack of a thread; what is not used costs nothing.
const STACK: usize = 1 << 29;

/// A word written to binding b at index at by invocation lid (None: undefined).
type Written<T = Word> = (u32, u64, Option<T>, u32);

struct GroupOut<T> {
    index: u64,
    viol: Vec<Violation>,
    unknown: Option<String>,
    /// likewise, but only about the numbers in the output (`Stats::harmless`)
    soft: Option<String>,
    returned: Option<String>,
    data: Vec<T>,
    steps: u64,
}

fn text(e: Bad) -> String {
    match e {
        Bad::Unknown(e) => e,
        Bad::Undef(e, _) => format!("undefined value: {e}"),
        Bad::Behaviour(e) => format!("undefined behaviour: {e}"),
    }
}

/// What the work groups have in common: the instructions that ran (`Machine::seen`), `Machine::halved` and `Machine::opaque`.
#[derive(Default)]
struct Seen {
    ran: Vec<bool>,
    halved: bool,
    opaque: BTreeSet<String>,
}

/// Runs all work groups of a dispatch but those with every index below `skip`. They are handed out in order and no more are started once
/// one has a violation; the groups before the first such one are complete and later ones are
/// dropped, so the answer does not depend on the threads.
fn run_all<T: Send>(
    m: &Module,
    spec: &Spec,
    io: &Iface,
    d: Dispatch,
    threads: usize,
    skip: [u32; 3],
    finish: &(dyn Fn(&mut Machine, &mut GroupOut<T>) + Sync),
    seen: Option<&Mutex<Seen>>,
) -> Result<Vec<GroupOut<T>>, String> {
    let n = d.groups.iter().map(|x| *x as u64).product::<u64>();
    if n > MAX_GROUPS {
        return Err(format!("a dispatch of {n} work groups is too large for this tool"));
    }
    let (next, stop) = (AtomicU64::new(0), AtomicU64::new(u64::MAX));
    let all: Mutex<Vec<GroupOut<T>>> = Mutex::new(Vec::new());
    let bad: Mutex<Option<String>> = Mutex::new(None);
    std::thread::scope(|s| {
        for _ in 0..threads.clamp(1, n.max(1) as usize) {
            // a sum over K is as deep as K if the shader adds one product at a time
            let big = std::thread::Builder::new().stack_size(STACK);
            let started = big.spawn_scoped(s, || {
                let fail = |e: Bad| *bad.lock().unwrap() = Some(text(e));
                let prog = match Prog::new(m, spec) {
                    Ok(p) => p,
                    Err(e) => return fail(e),
                };
                let mut mach = match Machine::new(&prog, io, d) {
                    Ok(p) => p,
                    Err(e) => return fail(e),
                };
                let mut mine = Vec::new();
                loop {
                    let i = next.fetch_add(1, Ordering::SeqCst);
                    if i >= n || i > stop.load(Ordering::SeqCst) {
                        break;
                    }
                    let wg = group_of(i, d.groups);
                    if (0..3).all(|k| wg[k] < skip[k]) {
                        continue;
                    }
                    let mut g = GroupOut { index: i, viol: vec![], unknown: None, soft: None, returned: None, data: vec![], steps: 0 };
                    if let Err(e) = mach.run_group(wg) {
                        g.unknown = Some(text(e));
                    }
                    if let Some(e) = mach.maybe.take() {
                        g.unknown.get_or_insert(e);
                    }
                    g.returned = mach.returned.take();
                    g.steps = mach.steps;
                    g.viol = std::mem::take(&mut mach.viol);
                    if g.unknown.is_none() && !mach.raced {
                        finish(&mut mach, &mut g);
                    }
                    if let (Some(e), true) = (mach.apart.take().or(mach.range.take()), g.viol.is_empty()) {
                        g.unknown.get_or_insert(e);
                    }
                    if let (Some(e), true) = (mach.soft.take(), g.viol.is_empty()) {
                        g.soft.get_or_insert(e);
                    }
                    if !g.viol.is_empty() || g.steps > exec::FUEL {
                        stop.fetch_min(i, Ordering::SeqCst);
                    }
                    mine.push(g);
                }
                all.lock().unwrap().append(&mut mine);
                if let Some(s) = seen {
                    let mut s = s.lock().unwrap();
                    s.ran.iter_mut().zip(&mach.seen).for_each(|(a, b)| *a |= b);
                    s.halved |= mach.halved;
                    s.opaque.append(&mut mach.opaque);
                }
            });
            if let Err(e) = started {
                *bad.lock().unwrap() = Some(format!("a thread could not be started: {e}"));
            }
        }
    });
    if let Some(e) = bad.into_inner().unwrap() {
        return Err(e);
    }
    let mut v = all.into_inner().unwrap();
    let last = stop.into_inner();
    v.retain(|g| g.index <= last);
    v.sort_by_key(|g| g.index);
    Ok(v)
}

fn group_of(i: u64, g: [u32; 3]) -> [u32; 3] {
    let (x, y) = (g[0] as u64, g[1] as u64);
    [(i % x) as u32, (i / x % y) as u32, (i / x / y) as u32]
}

fn reject(kind: Kind, text: String) -> Verdict {
    Verdict::Reject(vec![Violation { kind, text }])
}

/// Either a verdict that ends the check, or a value to go on with.
type Step<T> = Result<Result<T, Verdict>, String>;

/// The violations of the first faulty work group, else the reason of the first undecided one. (Not `GroupOut::soft`.)
fn settle<T>(gs: &mut [GroupOut<T>], who: &str, early: &mut Vec<String>) -> Step<()> {
    let n = gs.iter().filter(|g| g.returned.is_some()).count();
    if let Some(t) = gs.iter_mut().find_map(|g| g.returned.take()) {
        early.push(format!("{who}{t}; the same in {n} of {} work groups", gs.len()));
    }
    if let Some(g) = gs.iter_mut().find(|g| !g.viol.is_empty()) {
        return Ok(Err(Verdict::Reject(
            g.viol.drain(..).map(|v| Violation { kind: v.kind, text: format!("{who}{}", v.text) }).collect(),
        )));
    }
    match gs.iter().find_map(|g| g.unknown.clone()) {
        Some(e) => Err(format!("{who}{e}")),
        None => Ok(Ok(())),
    }
}

/// The words a work group wrote, in a form other threads and shaders can read.
fn words(m: &mut Machine, g: &mut GroupOut<Written>) {
    for w in std::mem::take(&mut m.buf) {
        let v = match w.val {
            S::I(c) => Some(Word::Bits { c, t: Box::new([]) }),
            S::V(v, f, c) => Some(Word::Bits { c, t: Box::new([(v, f)]) }),
            S::W(i) if m.ar.words[i as usize].portable() => Some(m.ar.words[i as usize].clone()),
            S::U(u) if m.ar.behind_opaque(u).is_none() => None,
            _ => {
                let why = if let S::U(u) = w.val { m.ar.behind_opaque(u) } else { None };
                let why = why.map_or("a stored word whose form is not known".into(), |t| format!("a stored word that the tool does not compute: {t}"));
                g.unknown.get_or_insert(format!("work group {:?}: {why}", m.wg));
                return;
            }
        };
        g.data.push((w.b, w.at, v, w.lid));
    }
}

/// What a dispatch wrote to binding b (len words). Two invocations must not write one word.
fn collect<T: Clone>(gs: &mut [GroupOut<Written<T>>], b: u32, len: u64, groups: [u32; 3], what: &str) -> Result<Vec<Option<T>>, Verdict> {
    let mut out: Vec<Option<T>> = vec![None; len as usize];
    let mut owner: Vec<u64> = vec![0; len as usize];
    for g in gs {
        let i = g.index;
        for (_, at, v, lid) in g.data.iter_mut().filter(|w| w.0 == b) {
            let (at, me) = (*at as usize, i << 16 | (*lid as u64 + 1));
            let o = std::mem::replace(&mut owner[at], me);
            if o != 0 && o != me {
                return Err(reject(
                    Kind::Race,
                    format!(
                        "{what} {at} is written by invocation {} of work group {:?} and by invocation {lid} of work group {:?}",
                        (o & 0xffff) - 1, group_of(o >> 16, groups), group_of(i, groups)
                    ),
                ));
            }
            out[at] = v.take();
        }
    }
    Ok(out)
}

pub fn check(j: &Job) -> Answer {
    let t = Instant::now();
    let (mut st, mut early) = (Stats { groups: j.plan.linear.groups.iter().map(|x| *x as u64).product(), ..Default::default() }, vec![]);
    let v = match decide(j, &mut st, &mut early) {
        Ok(Ok(v) | Err(v)) => v,
        Err(e) => Verdict::Unknown(e),
    };
    st.seconds = t.elapsed().as_secs_f64();
    st.harmless &= early.is_empty() && matches!(v, Verdict::Unknown(_));
    if !st.harmless {
        st.opaque.clear();
    }
    if early.is_empty() {
        return Answer { verdict: v, rest: None, stats: st };
    }
    let l = early.into_iter().map(|text| Violation { kind: Kind::Barrier, text }).collect();
    Answer { verdict: Verdict::Reject(l), rest: Some(v), stats: st }
}

fn dispatch(r: &Run, numbering: Numbering) -> Dispatch {
    Dispatch { groups: r.groups, sg_size: r.sg, numbering, spare: 0, elems: Elems::Rows }
}

/// The length of a buffer that a shader sees is that of what the host binds, which may be more than the tensor. The host does
/// not say how much, so a shader has to be right with nothing and with this many bytes past the end.
const SPARE: u64 = 1 << 16;

fn sees_lengths(m: &Module) -> bool {
    m.insts.iter().any(|i| i.op == crate::spirv::op::ARRAY_LENGTH)
}

/// Whether the module is one the dispatch of the host fits: it takes its work-group size from the
/// host's constants 0 to 2, declares no more shared memory than the host has made sure of, and multiplies
/// cooperative matrices of the sizes and types the host has made sure of.
fn fits(m: &Module, r: &Run, fp16_sums: bool) -> Result<(), String> {
    if !exec::size_from_constants(m) {
        return Err("it does not take its work-group size from the constants 0 to 2, so the dispatch of the host does not belong to it".into());
    }
    let p = Prog::new(m, &r.spec).map_err(text)?;
    crate::rules::valid(p.frozen())?;
    let l = [0, 1, 2].map(|k| r.spec.get(&k).copied().unwrap_or(0));
    if p.local != l {
        return Err(format!("its work-group size is {:?}, the host asks for {l:?}", p.local));
    }
    p.matrices_of_the_family(fp16_sums).map_err(text)?;
    let n = p.shared_bytes().map_err(text)?;
    if n > r.shared as u64 {
        return Err(format!("it declares {n} bytes of shared memory, the host makes sure of {}", r.shared));
    }
    Ok(())
}

/// Invocations past the grid that another work-group size may bring, in x and in y: enough for every
/// size up to 128 (the least maximum Vulkan guarantees).
const PAST: u32 = 127;

/// The adapter chooses the work-group size of the pack shader, and the shader sees nothing of it
/// (`sees_work_group`), so what an invocation does depends on its global id alone. The ids of the grid
/// run for every size, those past it only for some: they must do nothing. `gs` are the work groups that
/// have run; those further out run here.
fn past_the_grid<T: Send>(
    j: &Job,
    io: &Iface,
    grid: [u32; 3],
    gs: &[GroupOut<Written<T>>],
    finish: &(dyn Fn(&mut Machine, &mut GroupOut<Written<T>>) + Sync),
) -> Result<(), String> {
    let r = &j.plan.pack;
    let l = [0, 1, 2].map(|k| r.spec.get(&k).copied().unwrap_or(1).max(1));
    let no = |t: String| Err(format!("pack shader: {t}, so the answer depends on its work-group size, which the host does not fix"));
    let dim = [(grid[0] + PAST).div_ceil(l[0]), (grid[1] + PAST).div_ceil(l[1]), r.groups[2]];
    let d = Dispatch { groups: dim, sg_size: None, numbering: Numbering::Consecutive, spare: 0, elems: Elems::Rows };
    let more = run_all(j.pack, &r.spec, io, d, j.threads, r.groups, finish, None).map_err(|e| format!("pack shader: {e}"))?;
    for (gs, dim) in [(gs, r.groups), (&more[..], dim)] {
        for g in gs {
            let wg = group_of(g.index, dim);
            if let Some(v) = g.viol.first() {
                return no(format!("past the grid of {grid:?}, {}", v.text));
            }
            if let Some(e) = &g.unknown {
                return no(format!("past the grid of {grid:?}: {e}"));
            }
            for (_, at, _, lid) in &g.data {
                let id = [wg[0] * l[0] + lid % l[0], wg[1] * l[1] + lid / l[0] % l[1], wg[2] * l[2] + lid / l[0] / l[1]];
                if (0..3).any(|k| id[k] >= grid[k]) {
                    return no(format!("invocation {id:?}, past the grid of {grid:?}, writes element {at}"));
                }
            }
        }
    }
    Ok(())
}

fn decide(j: &Job, st: &mut Stats, early: &mut Vec<String>) -> Step<Verdict> {
    let (l, s) = (&j.layer, j.layer.s);
    if s.kind == def::Kind::Fp16 {
        return fp16::decide(j, st, early);
    }
    if s.m == 0 || s.n == 0 || s.k == 0 || s.g == 0 || s.k % 8 != 0 {
        return Err("a zero size, or K not a multiple of 8 (QuantizedLinear.cpp:351)".into());
    }
    if l.bias || l.batch != 1 || s.n % 4 != 0 {
        return Err("bias, batch and an N that is not a multiple of 4 are not supported".into());
    }
    let (k4, m4, n8, ng) = (s.k.div_ceil(4), s.m.div_ceil(4), s.n.div_ceil(8), def::groups(&s));
    let (plen, qlen, slen) = (4 * k4 as u64 * n8 as u64, 4 * k4 as u64 * m4 as u64, 4 * ng as u64 * m4 as u64);
    let out = s.m as u64 * s.n as u64;
    if [plen, qlen, slen, out / 8, s.k as u64 * s.m as u64 / 8].iter().any(|x| *x > MAX_WORDS) || s.m.max(s.n).max(s.k) >= 1 << 15 {
        return Err("a shape too large for this tool".into());
    }
    let i4 = |v: [u32; 4]| v.map(S::I).to_vec();
    let sizes = |b: u32, name: &'static str, w: u32| (b, name, i4([w, s.m, 1, 1]));
    // width-packed x: buffer [M, K], or texels (K / 4, M, 1)
    let x_img = |b: u32| (b, "t_input", Img::Input, vec![k4, s.m, 1]);
    let x_buf = |b: u32| (b, "t_input", Buf::Input, s.m as u64 * s.k as u64);
    let params = |b: u32| {
        [
            (b, "t_int8_input_scales", Img::Sx, vec![m4, 1, 1]),
            (b + 1, "t_int8_input_zps", Img::Zp { int: l.zp == Zp::Int8 }, vec![m4, 1, 1]),
        ]
    };

    // ---- the weight pack shader (QuantizedLinear.cpp:320-457)
    let mut push = i4([4 * k4, n8, 1, 1]);
    push.extend([S::I(s.k), S::I(s.n)]);
    let io = Iface {
        s,
        images: vec![(0, "t_packed_int4_weight", Img::OutWords, vec![k4, n8])],
        ubos: vec![],
        bufs: vec![(1, "t_int4_weight", Buf::Weight, s.n as u64 * s.k as u64 / 8)],
        push,
        fp16_sums: false,
        blind: false,
    };
    let weight = if j.no_values {
        vec![]
    } else {
        match pack(j, &io, [s.k.div_ceil(8), n8, 1], plen, &words, st, early)? {
            Ok(w) => w,
            Err(v) => return Ok(Err(v)),
        }
    };

    // ---- the quantize-and-pack shader (QuantizeDequantize.cpp:153-205)
    let (mut xq, mut sums) = (vec![], vec![]);
    if let (Some(r), Some(m), false) = (&j.plan.quant, j.quant, j.no_values) {
        let mut io = Iface {
            s,
            images: params(3).into(),
            ubos: vec![sizes(5, "input_sizes", s.k)],
            bufs: vec![(0, "t_packed_int8_input", Buf::OutWords, qlen), (1, "t_int8_input_sums", Buf::OutWords, slen)],
            push: vec![],
            fp16_sums: false,
        blind: false,
        };
        let any = Numbering::Consecutive; // no subgroup size, so the numbering cannot be seen
        if l.io == Io::Buffer { io.bufs.push(x_buf(2)) } else { io.images.push(x_img(2)) }
        fits(m, r, false).map_err(|e| format!("quantize shader: {e}"))?;
        if sees_lengths(m) {
            return Err("quantize shader: the length of a buffer".into());
        }
        let mut gs = run_all(m, &r.spec, &io, dispatch(r, any), j.threads, [0; 3], &words, None).map_err(|e| format!("quantize shader: {e}"))?;
        st.quant = gs.len() as u64;
        if let Err(v) = settle(&mut gs, "quantize shader, ", early)? {
            return Ok(Err(v));
        }
        if let Some(e) = gs.iter_mut().find_map(|g| g.soft.take()) {
            return Err(format!("quantize shader, {e}"));
        }
        for (b, len, to) in [(0, qlen, &mut xq), (1, slen, &mut sums)] {
            match collect(&mut gs, b, len, r.groups, "quantize shader, output: word") {
                Ok(w) => *to = w,
                Err(v) => return Ok(Err(v)),
            }
        }
        if let Err(v) = check_sums(&s, &sums, st)? {
            return Ok(Err(v));
        }
    }

    // ---- the linear shader
    let mut io = Iface { s, images: vec![], ubos: vec![], bufs: vec![], push: vec![], fp16_sums: j.fp16_sums, blind: j.no_values };
    if l.io == Io::Buffer {
        io.bufs.extend([(0, "t_output", Buf::Out, out), x_buf(1)]);
    } else {
        io.images.extend([(0, "t_output", Img::Out, vec![s.n / 4, s.m, 1]), x_img(1)]);
    }
    let w_img = |b: u32| (b, "t_packed_weight", Img::Words(&weight), vec![k4, n8]);
    let scales = |b: u32| (b, "t_weight_scales", Buf::Scales, ng as u64 * s.n as u64);
    // the host binds a tensor of one element when there is no bias
    let bias = |b: u32| (b, "t_bias", Buf::Bias, 1);
    match s.kind {
        def::Kind::W4 => {
            io.images.push(w_img(2));
            io.bufs.extend([scales(3), bias(4)]);
            io.ubos.extend([sizes(5, "output_sizes", s.n), sizes(6, "input_sizes", s.k)]);
        }
        def::Kind::Da8W4 => {
            io.images.extend(params(4));
            io.images.push(w_img(6));
            io.bufs.extend([
                (2, "t_packed_int8_input", Buf::Words(&xq), qlen),
                (3, "t_int8_input_sums", Buf::Words(&sums), slen),
                (7, "t_weight_sums", Buf::WeightSums, ng as u64 * s.n as u64),
                scales(8),
                bias(9),
            ]);
            io.ubos.extend([sizes(10, "output_sizes", s.n), sizes(11, "input_sizes", s.k)]);
        }
        def::Kind::Fp16 => unreachable!(),
    }
    all_numberings(j, &io, st, early)
}

/// Runs the pack shader and returns the `len` elements of what it writes to binding 0. `grid`: the invocations
/// the host asks for.
fn pack<T: Send + Clone>(
    j: &Job,
    io: &Iface,
    grid: [u32; 3],
    len: u64,
    finish: &(dyn Fn(&mut Machine, &mut GroupOut<Written<T>>) + Sync),
    st: &mut Stats,
    early: &mut Vec<String>,
) -> Step<Vec<Option<T>>> {
    let r = &j.plan.pack;
    fits(j.pack, r, false).map_err(|e| format!("pack shader: {e}"))?;
    if sees_lengths(j.pack) {
        return Err("pack shader: the length of a buffer".into());
    }
    // the host leaves its work-group size to the adapter (`host::create_lwg`)
    if let Some(i) = exec::sees_work_group(j.pack) {
        return Err(format!("pack shader: {i} depends on the work group, whose size is not fixed by the host"));
    }
    // no subgroup size, so the numbering cannot be seen
    let d = dispatch(r, Numbering::Consecutive);
    let mut gs = run_all(j.pack, &r.spec, io, d, j.threads, [0; 3], finish, None).map_err(|e| format!("pack shader: {e}"))?;
    st.pack = gs.len() as u64;
    if let Err(v) = settle(&mut gs, "pack shader, ", early)? {
        return Ok(Err(v));
    }
    if let Some(e) = gs.iter_mut().find_map(|g| g.soft.take()) {
        return Err(format!("pack shader, {e}"));
    }
    past_the_grid(j, io, grid, &gs, finish)?;
    let unit = if io.s.kind == def::Kind::Fp16 { "element" } else { "word" };
    Ok(collect(&mut gs, 0, len, r.groups, &format!("pack shader, packed weight: {unit}")))
}

/// The linear shader in every numbering of the subgroups.
fn all_numberings(j: &Job, io: &Iface, st: &mut Stats, early: &mut Vec<String>) -> Step<Verdict> {
    fits(j.linear, &j.plan.linear, j.fp16_sums)?;
    if j.numberings.is_empty() {
        return Err("no numbering of the subgroups to run".into());
    }
    // a fault in one numbering is an answer, even if another is undecided
    let (mut undecided, mut soft) = (None, None);
    let spares: &[u64] = if sees_lengths(j.linear) { &[0, SPARE] } else { &[0] };
    // Vulkan does not say which elements of a matrix an invocation holds, so the kernel has to be right for another way too
    let apart = Prog::new(j.linear, &j.plan.linear.spec).map_err(text)?.elements;
    let elems: &[Elems] = if apart { &[Elems::Rows, Elems::Scattered] } else { &[Elems::Rows] };
    for (spare, elems) in spares.iter().flat_map(|s| elems.iter().map(move |e| (s, *e))) {
        for n in j.numberings {
            let mut who = if *spare == 0 { String::new() } else { format!("buffers bound with {SPARE} bytes past their end, which .length() sees: ") };
            if apart && elems == Elems::Rows {
                who += "with the elements of a cooperative matrix held row by row, which Vulkan does not promise: ";
            }
            if elems == Elems::Scattered {
                who += "it depends on which elements of a cooperative matrix each invocation holds, or how many, and Vulkan leaves that to the device (loop to .length() and treat every element alike). With another order: ";
            }
            if *n != Numbering::Consecutive {
                who += &format!("subgroups numbered {}: ", n.name());
            }
            let r = linear(j, io, Dispatch { spare: *spare, elems, ..dispatch(&j.plan.linear, *n) }, &who, &mut soft, st, early);
            // the same numberings again with another size or order
            st.numberings = st.numberings.min(j.numberings.len() as u64);
            match r {
                Ok(Ok(())) => {}
                Ok(Err(v)) => return Ok(Err(v)),
                Err(e) => drop(undecided.get_or_insert(e)),
            }
        }
    }
    st.harmless = undecided.is_none() && soft.is_some() && j.numberings.len() == Numbering::ALL.len();
    match undecided.or(soft) {
        Some(e) => Err(e),
        None => Ok(Ok(Verdict::Accept)),
    }
}

/// The linear shader with one numbering of the subgroups and one size of the buffers. `soft`: gets a doubt that is about the
/// numbers in the output only, all else being right.
fn linear(j: &Job, io: &Iface, d: Dispatch, tag: &str, soft: &mut Option<String>, st: &mut Stats, early: &mut Vec<String>) -> Step<()> {
    let (s, r) = (j.layer.s, &j.plan.linear);
    let out = s.m as u64 * s.n as u64;
    let seen = Mutex::new(Seen { ran: vec![false; j.linear.insts.len()], ..Default::default() });
    let mut gs = run_all(j.linear, &r.spec, io, d, j.threads, [0; 3], &|m, g| compare_group(m, &s, j.no_values, g), Some(&seen))
        .map_err(|e| format!("{tag}{e}"))?;
    let seen = seen.into_inner().unwrap();
    st.halved |= seen.halved;
    seen.opaque.into_iter().for_each(|o| if !st.opaque.contains(&o) { st.opaque.push(o) });
    let all = crate::analysis::blocks(j.linear, &seen.ran);
    let never = all.iter().filter(|b| !b.1 && (st.numberings == 0 || st.never.iter().any(|n| n.0 == b.0)));
    st.never = never.map(|b| (b.0, b.2.clone())).collect();
    st.blocks = all.len() as u64;
    st.numberings += 1;
    st.linear = gs.len() as u64;
    st.steps += gs.iter().map(|g| g.steps).sum::<u64>();
    st.elements = gs.iter().flat_map(|g| &g.data).filter(|x| x.0 < out).count() as u64;
    // a definite fault first; an undecided work group does not hide one in the ownership
    let undecided = match settle(&mut gs, tag, early) {
        Ok(Err(v)) => return Ok(Err(v)),
        Ok(Ok(())) => None,
        Err(e) => Some(e),
    };
    let pad = exec::row(s.n) - s.n as u64;
    let mut owner: Vec<u64> = vec![0; (out + s.m as u64 * pad) as usize];
    let el = |i: u64| match i.checked_sub(out) {
        None => format!("y[{}][{}]", i / s.n as u64, i % s.n as u64),
        Some(i) => format!("y[{}][{}] (padding)", i / pad, s.n as u64 + i % pad),
    };
    let name = |o: u64| {
        let who = (o - 1) as u32;
        let g = group_of((o - 1) >> 32, r.groups);
        if who >> 31 == 1 { format!("subgroup {} of work group {g:?}", who & 0x7fff_ffff) } else { format!("invocation {who} of work group {g:?}") }
    };
    let mut n = 0;
    let mut undecided = undecided;
    for g in &gs {
        for (at, who) in &g.data {
            let me = (g.index << 32 | *who as u64) + 1;
            let o = std::mem::replace(&mut owner[*at as usize], me);
            if *at >= out {
                // the padding may be written twice, but not at the same time; inside a work group barriers may
                // order the writes, which the tool does not follow for buffers
                if o == 0 || o == me {
                    continue;
                }
                if (o - 1) >> 32 == g.index {
                    undecided.get_or_insert_with(|| format!("{tag}output {} is written twice, by {} and by {}: a race unless a barrier for buffers orders them", el(*at), name(o), name(me)));
                    continue;
                }
            }
            if o != 0 {
                return Ok(Err(reject(Kind::Ownership, format!("{tag}output {} is written twice: by {} and by {}", el(*at), name(o), name(me)))));
            }
            n += 1;
        }
    }
    if let Some(e) = undecided {
        return Err(e);
    }
    if n != out {
        let i = owner.iter().position(|o| *o == 0).unwrap() as u64;
        return Ok(Err(reject(Kind::Ownership, format!("{tag}output {} is never written; {} of {out} elements are missing", el(i), out - n))));
    }
    if let Some(e) = gs.iter_mut().find_map(|g| g.soft.take()) {
        soft.get_or_insert(format!("{tag}{e}"));
    }
    Ok(Ok(()))
}

/// t_int8_input_sums[(g * M4 + m / 4) * 4 + m % 4] = sum of xq[m][k] over group g. The linear
/// kernels checked here do not read it, but the kernels the host falls back to do.
fn check_sums(s: &def::Shape, sums: &[Option<Word>], st: &mut Stats) -> Step<()> {
    let (m4, mut ar, mut sc) = (s.m.div_ceil(4), val::Ar::default(), Scratch::default());
    // whole groups only: the shader's number of groups is K / g
    for g in 0..s.k / s.g {
        for m in 0..s.m {
            let i = (g * m4 + m / 4) as usize * 4 + m as usize % 4;
            let Some(w) = &sums[i] else {
                return Ok(Err(reject(Kind::Ownership, format!("quantize shader: the sum of row {m}, group {g} is never written"))));
            };
            ar.clear();
            let got = ar.word(w.clone());
            st.sums += 1;
            let want = |f: &mut dyn FnMut(f64, &[El])| def::group(s, g).for_each(|k| f(1.0, &[El::Xq(m, k)]));
            match ar.compare_word(got, &want, &mut sc) {
                Cmp::Equal => {}
                Cmp::Different(t) | Cmp::Undefined(t) => {
                    return Ok(Err(reject(Kind::Value, format!("quantize shader: sum of row {m}, group {g}: {t}"))));
                }
                Cmp::Unknown(t) => return Err(format!("quantize shader: sum of row {m}, group {g}: {t}")),
            }
        }
    }
    Ok(Ok(()))
}

/// Compare every element the work group wrote with the definition; not if `blind`.
fn compare_group(m: &mut Machine, s: &def::Shape, blind: bool, g: &mut GroupOut<(u64, u32)>) {
    if blind {
        g.data.extend(std::mem::take(&mut m.out).iter().map(|w| (w.at, w.who)));
        g.soft = Some(exec::BLIND.into());
        return;
    }
    let mut sc = Scratch::default();
    let mut bad = 0;
    for w in std::mem::take(&mut m.out) {
        g.data.push((w.at, w.who));
        if bad == 3 || w.at >= s.m as u64 * s.n as u64 {
            continue;
        }
        let (row, n) = ((w.at / s.n as u64) as u32, (w.at % s.n as u64) as u32);
        let who = if w.who >> 31 == 1 { format!("subgroup {}", w.who & 0x7fff_ffff) } else { format!("invocation {}", w.who) };
        let head = || format!("work group {:?}: output y[{row}][{n}], written by {who}", m.wg);
        match m.ar.compare(w.val, &|f| def::y(s, row, n, f), &mut sc) {
            Cmp::Equal => {}
            Cmp::Different(t) | Cmp::Undefined(t) => {
                bad += 1;
                g.viol.push(Violation { kind: Kind::Value, text: format!("{}: {t}", head()) });
            }
            Cmp::Unknown(t) => {
                g.soft.get_or_insert(format!("{}: {t}", head()));
            }
        }
    }
}

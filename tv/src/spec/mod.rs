//! `tv spec`: does a conv2d SPIR-V module, with the shader that packs its weight, compute conv2d
//! on one shape? The answer compares the output image with the definition (`conv2d.rs`), not the
//! inside of the shader with a model of it. See docs/FINDINGS-item10.md.

pub mod cli;
pub mod exec;
pub mod foreign;
pub mod foreign_cli;
pub mod host;
pub mod operands;
pub mod sym;

use std::collections::HashMap;
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::Mutex;
use std::time::Instant;

use crate::conv2d;
use crate::kernel::{Epi, Shape};
use crate::spirv::Module;
use exec::{Buf, Dispatch, Iface, Img, Machine, Prog, SgMap, Spec};
use sym::{atom, wanted, Atoms, Bad, Cmp, Expander, Poly, Scratch, E, PAR, S};

/// The part of the check that found a fault.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum Kind {
    /// an output lane is not the value of the definition
    Value,
    /// an output element written twice or not at all, or a write to something else
    Ownership,
    /// an access outside a buffer, image, array or shared variable
    Bounds,
    /// conflicting unordered accesses
    Race,
    /// a cooperative-matrix access whose pointer or stride is not aligned as Vulkan requires
    Align,
    /// invocations do not execute the same barriers or cooperative-matrix instructions
    Barrier,
}
impl Kind {
    pub fn name(self) -> &'static str {
        match self {
            Kind::Value => "value",
            Kind::Ownership => "ownership",
            Kind::Bounds => "bounds",
            Kind::Race => "race",
            Kind::Align => "alignment",
            Kind::Barrier => "uniformity",
        }
    }
}

#[derive(Clone, Debug)]
pub struct Violation {
    pub kind: Kind,
    pub text: String,
}

#[derive(Debug)]
pub enum Verdict {
    Accept,
    Reject(Vec<Violation>),
    Unknown(String),
}
impl Verdict {
    pub fn word(&self) -> &'static str {
        match self {
            Verdict::Accept => "ACCEPT",
            Verdict::Reject(_) => "REJECT",
            Verdict::Unknown(_) => "UNKNOWN",
        }
    }
}

/// One question: modules, specialization, dispatch, shape.
pub struct Job<'a> {
    pub conv: &'a Module,
    pub pack: &'a Module,
    pub shape: Shape,
    pub epi: Epi,
    pub spec: Spec,
    pub groups: [u32; 3],
    pub sg_size: u32,
    pub pack_spec: Spec,
    pub pack_groups: [u32; 3],
    /// The question gives the work-group size of the pack shader. If not, PACK_LOCAL is used, and the
    /// answer is UNKNOWN for a pack shader that can tell (`any_pack_size`).
    pub pack_local_known: bool,
    /// rows of the packed weight (4 input channels each): the size of its buffer and the push
    /// constant dims1.x of the pack shader
    pub packed_k4: u32,
    pub threads: usize,
    /// The one subgroup numbering to run with. None: all of `SgMap::ALL`, or a single run if nothing in
    /// the module depends on subgroups; an ACCEPT then needs every one of them.
    pub sg_map: Option<SgMap>,
}

#[derive(Default, Clone, Debug)]
pub struct Stats {
    pub groups: u64,
    pub groups_run: u64,
    pub pack_groups: u64,
    /// work groups of the gather dispatches (im2col route)
    pub gather_groups: u64,
    pub texels: u64,
    pub lanes: u64,
    pub steps: u64,
    /// the subgroup numberings the conv shader ran with; empty: nothing in it depends on subgroups
    pub sg_maps: Vec<&'static str>,
    /// `tv conv2d`: there was a step in fp16 that `Atoms::fp16_sums` took as right
    pub halved: bool,
    /// `tv conv2d`: the shader read the input with a sampler, or used the size of its image (`Atoms::border`)
    pub sampled: bool,
    /// `tv conv2d`: blocks of the shader that do something, and those that no invocation came to
    pub blocks: u64,
    pub never: Vec<(u32, String)>,
    pub pack_s: f64,
    pub conv_s: f64,
}

pub struct Answer {
    pub verdict: Verdict,
    pub stats: Stats,
}

/// What the host derives from a kernel's geometry and a shape (Conv2dWmmaFamily.cpp,
/// `conv2d_wmma_packed_k4`, `conv2d_wmma_wg_count`; Conv2dWmma.cpp for the constants).
#[derive(Clone, Debug)]
pub struct Kernel {
    pub name: String,
    pub conv: String,
    pub pack: String,
    pub wg: u32,
    pub sg: u32,
    pub tile_m: u32,
    pub tile_n: u32,
    pub tile_k: u32,
    /// the host requires C_in % tile_k == 0
    pub tap_uniform: bool,
}

pub const PACK_LOCAL: [u32; 2] = [8, 4];
/// Invocations past the grid that a work-group size nobody gave may bring, in x and in y: enough for
/// every size up to 128 (the least maximum Vulkan guarantees).
const PACK_PAST: u32 = 127;

/// The specialization of a pack shader and its dispatch, for work groups of the size `l`.
pub fn pack_dispatch(l: [u32; 2], n4: u32, packed_k4: u32) -> (Spec, [u32; 3]) {
    ([(0, l[0]), (1, l[1]), (2, 1)].into_iter().collect(), [n4.div_ceil(l[0]), packed_k4.div_ceil(l[1]), 1])
}

impl Kernel {
    /// `name conv.spv pack.spv wg sg tile_m tile_n tile_k tap_uniform` per line, `#` comments.
    pub fn parse(text: &str) -> Result<Vec<Kernel>, String> {
        let mut out = Vec::new();
        for l in text.lines() {
            let t: Vec<&str> = l.split('#').next().unwrap().split_whitespace().collect();
            if t.is_empty() {
                continue;
            }
            if t.len() != 9 {
                return Err(format!("kernel line with {} fields: {l}", t.len()));
            }
            let n = |i: usize| t[i].parse::<u32>().map_err(|e| format!("{l}: {e}"));
            out.push(Kernel {
                name: t[0].into(),
                conv: t[1].into(),
                pack: t[2].into(),
                wg: n(3)?,
                sg: n(4)?,
                tile_m: n(5)?,
                tile_n: n(6)?,
                tile_k: n(7)?,
                tap_uniform: n(8)? != 0,
            });
        }
        Ok(out)
    }

    pub fn fits(&self, s: &Shape) -> bool {
        !self.tap_uniform || s.cin % self.tile_k == 0
    }

    pub fn packed_k4(&self, s: &Shape) -> u32 {
        let step = self.tile_k / 4;
        (s.kh * s.kw * s.cin.div_ceil(4)).div_ceil(step) * step
    }

    pub fn groups(&self, s: &Shape, max_y: u32) -> [u32; 3] {
        let m = (s.wout as u64 * s.hout as u64).div_ceil(self.tile_m as u64);
        let y = m.min(max_y as u64).max(1);
        [s.cout.div_ceil(self.tile_n), y as u32, m.div_ceil(y) as u32]
    }

    pub fn job<'a>(&self, conv: &'a Module, pack: &'a Module, s: &Shape, epi: &Epi, max_y: u32, threads: usize) -> Job<'a> {
        let p = self.packed_k4(s);
        let (pack_spec, pack_groups) = pack_dispatch(PACK_LOCAL, s.n4() as u32, p);
        Job {
            conv,
            pack,
            shape: *s,
            epi: *epi,
            spec: conv_spec(self.wg, s, epi),
            groups: self.groups(s, max_y),
            sg_size: self.sg,
            pack_spec,
            pack_groups,
            pack_local_known: false,
            packed_k4: p,
            threads,
            sg_map: None,
        }
    }
}

/// The specialization constants Conv2dWmma.cpp passes.
pub fn conv_spec(wg: u32, s: &Shape, epi: &Epi) -> Spec {
    [wg, 1, 1, epi.has_act as u32, epi.act_op, epi.has_res as u32, epi.has_scale as u32, epi.res_op, s.cin, s.kh, s.kw, s.dh, s.dw]
        .into_iter()
        .enumerate()
        .map(|(i, v)| (i as u32, v))
        .collect()
}

/// Work groups the tool is willing to execute.
const MAX_GROUPS: u64 = 1 << 20;

/// What one work group left behind.
struct GroupOut<T> {
    index: u64,
    viol: Vec<Violation>,
    unknown: Option<String>,
    data: Vec<T>,
    steps: u64,
    lanes: u64,
}

/// `f`, with a panic turned into a message: a fault of the tool is a reason for UNKNOWN.
pub fn guarded<T>(f: impl FnOnce() -> T) -> Result<T, String> {
    std::panic::catch_unwind(std::panic::AssertUnwindSafe(f)).map_err(|e| {
        let t = e.downcast_ref::<String>().cloned().or_else(|| e.downcast_ref::<&str>().map(|s| s.to_string()));
        format!("the tool failed: {}", t.unwrap_or_default())
    })
}

/// Runs all work groups of a dispatch on `threads` threads. Work groups are handed out in order
/// and no more are started once one has a violation or ran out of steps, so all work groups before
/// the first such one are complete; later ones are dropped, so the answer does not depend on the
/// threads. Work groups inside the box `skip` are left out.
fn run_all<T: Send>(
    m: &Module,
    spec: &Spec,
    io: &Iface,
    d: Dispatch,
    threads: usize,
    skip: [u32; 3],
    finish: &(dyn Fn(&mut Machine, u64, &mut GroupOut<T>) + Sync),
) -> Result<Vec<GroupOut<T>>, String> {
    let n = d.groups.iter().map(|x| *x as u64).product::<u64>();
    if n > MAX_GROUPS {
        return Err(format!("a dispatch of {n} work groups is too large for this tool"));
    }
    let next = AtomicU64::new(0);
    let stop = AtomicU64::new(u64::MAX);
    let all: Mutex<Vec<GroupOut<T>>> = Mutex::new(Vec::new());
    let bad: Mutex<Option<String>> = Mutex::new(None);
    let left = AtomicUsize::new(threads.clamp(1, n.max(1) as usize));
    let k = left.load(Ordering::Relaxed);
    std::thread::scope(|s| {
        for _ in 0..k {
            let t = std::thread::Builder::new().stack_size(sym::STACK).spawn_scoped(s, || {
                let fail = |e: Bad| *bad.lock().unwrap() = Some(text(e));
                let prog = match guarded(|| Prog::new(m, spec)).unwrap_or_else(|e| Err(Bad::Unknown(e))) {
                    Ok(p) => p,
                    Err(e) => return fail(e),
                };
                let mut mach = match guarded(|| Machine::new(&prog, io, d)).unwrap_or_else(|e| Err(Bad::Unknown(e))) {
                    Ok(p) => p,
                    Err(e) => return fail(e),
                };
                let mut mine = Vec::new();
                loop {
                    let i = next.fetch_add(1, Ordering::SeqCst);
                    if i >= n || i > stop.load(Ordering::SeqCst) {
                        break;
                    }
                    let (x, y) = (d.groups[0] as u64, d.groups[1] as u64);
                    let wg = [(i % x) as u32, (i / x % y) as u32, (i / x / y) as u32];
                    if (0..3).all(|k| wg[k] < skip[k]) {
                        continue;
                    }
                    let mut g = GroupOut { index: i, viol: vec![], unknown: None, data: vec![], steps: 0, lanes: 0 };
                    let r = guarded(|| {
                        match mach.run_group(wg) {
                            Ok(()) => {}
                            Err(e) => g.unknown = Some(text(e)),
                        }
                        if let Some(e) = mach.maybe.take() {
                            g.unknown.get_or_insert(e);
                        }
                        g.steps = mach.steps;
                        g.viol = std::mem::take(&mut mach.viol);
                        if g.unknown.is_none() && !mach.raced {
                            finish(&mut mach, i, &mut g);
                        }
                    });
                    if let Err(e) = r {
                        // the machine is in no known state: this thread ends, and no later group matters
                        stop.fetch_min(i, Ordering::SeqCst);
                        mine.push(GroupOut { index: i, viol: vec![], unknown: Some(e), data: vec![], steps: 0, lanes: 0 });
                        break;
                    }
                    if let Some(e) = mach.unaligned.take().or(mach.ar.doubt.take()) {
                        g.unknown.get_or_insert(e);
                    }
                    if let (Some(v), true) = (mach.behaviour.take(), g.viol.is_empty()) {
                        g.viol.push(v);
                    }
                    if !g.viol.is_empty() || mach.steps > exec::FUEL {
                        stop.fetch_min(i, Ordering::SeqCst);
                    }
                    mine.push(g);
                }
                all.lock().unwrap().append(&mut mine);
            });
            t.expect("a thread cannot be started");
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

/// The violations of the first faulty work group, if any.
fn first_fault<T>(gs: &mut [GroupOut<T>], prefix: &str) -> Option<Vec<Violation>> {
    let g = gs.iter_mut().find(|g| !g.viol.is_empty())?;
    Some(g.viol.drain(..).map(|v| Violation { kind: v.kind, text: format!("{prefix}{}", v.text) }).collect())
}

fn group_of(i: u64, g: [u32; 3]) -> [u64; 3] {
    let (x, y) = (g[0] as u64, g[1] as u64);
    [i % x, i / x % y, i / x / y]
}

pub fn check(j: &Job) -> Answer {
    let mut st = Stats { groups: j.groups.iter().map(|x| *x as u64).product(), ..Default::default() };
    let verdict = match guarded(|| decide(j, &mut st)) {
        Ok(Ok(v)) => v,
        Ok(Err(e)) | Err(e) => Verdict::Unknown(e),
    };
    Answer { verdict, stats: st }
}

fn decide(j: &Job, st: &mut Stats) -> Result<Verdict, String> {
    let s = &j.shape;
    conv2d::defined(&j.epi)?;
    // the host guarantees activation_a <= activation_b for the clamp activation and for nothing else
    let at = Atoms { ordered: j.epi.has_act && j.epi.act_op == 0, ..Atoms::new(*s) };
    if s.fields()[..10].contains(&0) || s.dw == 0 || s.dh == 0 {
        return Err("a shape with a zero size, stride or dilation".into());
    }
    // element numbers fit the atoms' 60 bits
    let big = |v: &[u32]| v.iter().map(|x| *x as u128).product::<u128>() >= 1 << 58;
    if big(&[s.in_w, s.in_h, s.cin + 4]) || big(&[s.cout + 4, s.cin, s.kh, s.kw]) || big(&[s.wout, s.hout, s.cout + 4]) {
        return Err("a shape with too many elements for this tool".into());
    }

    // ---- the pack shader
    let t0 = Instant::now();
    let n4 = s.n4() as u32;
    let src = s.cout as u64 * s.cin as u64 * s.kh as u64 * s.kw as u64;
    let plen = j.packed_k4 as u64 * n4 as u64 * 16;
    if plen > 1 << 28 {
        return Err("a packed weight too large for this tool".into());
    }
    let i4 = |v: [u32; 4]| v.map(S::I).to_vec();
    let mut push = i4([s.cout, s.cin, s.kh, s.kw]);
    push.extend(i4([j.packed_k4, 0, 0, 0]));
    let io = Iface {
        at,
        images: vec![],
        ubos: vec![],
        bufs: vec![(0, "t_weight_packed", Buf::PackOut { len: plen }), (1, "t_weight_src", Buf::WeightSrc { len: src, live: None })],
        push,
        gathered: &[],
        undefined: &[],
    };
    if !j.pack_local_known {
        any_pack_size(j.pack)?;
    } else {
        let p = Prog::new(j.pack, &j.pack_spec).map_err(|e| format!("pack shader: {e:?}"))?;
        let l = [0, 1, 2].map(|k| j.pack_spec.get(&k).copied().unwrap_or(0));
        if p.local != l {
            return Err(format!("pack shader: its work-group size is {:?}, the question says {l:?}", p.local));
        }
    }
    valid(&Prog::new(j.pack, &j.pack_spec).map_err(text).map_err(|e| format!("pack shader: {e}"))?).map_err(|e| format!("pack shader: {e}"))?;
    // the host asks for no subgroup size here, so the shader may run with any
    let d = Dispatch { groups: j.pack_groups, sg_size: None, sg_map: SgMap::Linear, elems: Default::default(), spare: None };
    let mut gs = run_all(j.pack, &j.pack_spec, &io, d, j.threads, [0; 3], &|m, _, g: &mut GroupOut<exec::BufWrite>| {
        g.data = std::mem::take(&mut m.buf);
    })
    .map_err(|e| format!("pack shader: {e}"))?;
    st.pack_groups = gs.len() as u64;
    if let Some(v) = first_fault(&mut gs, "pack shader, ") {
        st.pack_s = t0.elapsed().as_secs_f64();
        return Ok(Verdict::Reject(v));
    }
    if let Some(e) = gs.iter().find_map(|g| g.unknown.clone()) {
        return Err(format!("pack shader: {e}"));
    }
    if !j.pack_local_known {
        past_the_grid(j, &io, n4, &gs)?;
    }
    let packed = match merge_pack(&gs, plen, j.pack_groups)? {
        Ok(p) => p,
        Err(v) => return Ok(Verdict::Reject(vec![v])),
    };
    drop(gs);
    st.pack_s = t0.elapsed().as_secs_f64();

    // ---- the conv shader
    let t1 = Instant::now();
    let par = |i: u64| S::FB(E::A(atom(PAR, i)));
    let io = Iface {
        at,
        images: vec![
            (0, "t_out", Img::Out, vec![s.wout, s.hout, n4]),
            (1, "t_in", Img::Input, vec![s.in_w, s.in_h, s.cin.div_ceil(4)]),
            (3, "t_bias", Img::Bias, vec![n4, 1]),
            // operands the epilogue does not have are bound to other tensors (conv2d_epilogue.glslh)
            (4, "t_residual", if j.epi.has_res { Img::Residual } else { Img::Absent }, vec![s.wout, s.hout, n4]),
            (5, "t_scale", if j.epi.has_scale { Img::Scale } else { Img::Absent }, vec![n4, 1]),
        ],
        ubos: vec![(6, "in_sizes", i4([s.in_w, s.in_h, s.cin, 1])), (7, "out_sizes", i4([s.wout, s.hout, s.cout, 1]))],
        bufs: vec![(2, "t_weight_packed", Buf::Packed(&packed))],
        // stride_h, stride_w, padding_h, padding_w, activation_a, activation_b, residual_alpha
        push: vec![S::I(s.sh), S::I(s.sw), S::I(s.ph), S::I(s.pw), par(0), par(1), par(2)],
        gathered: &[],
        undefined: &[],
    };
    let prog = Prog::new(j.conv, &j.spec).map_err(text)?;
    valid(&prog)?;
    let maps = numberings(&prog, j.sg_map)?;
    drop(prog);
    // A violation in any numbering is one, so it is looked for in all of them before an UNKNOWN is given.
    let r = every_numbering(st, &maps, j.sg_map.is_some(), &mut |st, map| {
        let d = Dispatch { groups: j.groups, sg_size: Some(j.sg_size), sg_map: map, elems: Default::default(), spare: None };
        let mut gs = run_all(j.conv, &j.spec, &io, d, j.threads, [0; 3], &|m, _, g: &mut GroupOut<(u64, u32)>| {
            compare_group(m, &at, &j.epi, &[], g)
        })?;
        st.groups_run = gs.len() as u64;
        st.steps = gs.iter().map(|g| g.steps).sum();
        st.lanes = gs.iter().map(|g| g.lanes).sum();
        st.texels = gs.iter().map(|g| g.data.len() as u64).sum();
        conclude(&j.shape, &[j.groups], &mut gs)
    });
    st.conv_s = t1.elapsed().as_secs_f64();
    r
}

/// The subgroup numberings a module has to be right for: the one asked for, or all of them, or one if
/// nothing in the module depends on subgroups.
fn numberings(p: &Prog, asked: Option<SgMap>) -> Result<Vec<SgMap>, String> {
    Ok(match (asked, exec::sees_subgroups(p).map_err(text)?) {
        (Some(m), _) => vec![m],
        (None, Some(_)) => SgMap::ALL.to_vec(),
        (None, None) => vec![SgMap::Linear],
    })
}

/// The answer over all the numberings `maps`: ACCEPT needs every one of them, and a violation in one is
/// looked for in all before an UNKNOWN is given. `run` gets empty statistics and fills them.
fn every_numbering(
    st: &mut Stats,
    maps: &[SgMap],
    asked: bool,
    run: &mut dyn FnMut(&mut Stats, SgMap) -> Result<Verdict, String>,
) -> Result<Verdict, String> {
    if maps.len() > 1 || asked {
        st.sg_maps = maps.iter().map(|m| m.name()).collect();
    }
    let mut unknown = None;
    let mut fewest = u64::MAX;
    for map in maps {
        let mut one = Stats::default();
        let r = run(&mut one, *map);
        fewest = fewest.min(one.groups_run);
        st.steps += one.steps;
        st.conv_s += one.conv_s;
        (st.lanes, st.texels, st.gather_groups) = (one.lanes, one.texels, one.gather_groups);
        let tag = if *map == SgMap::Linear { String::new() } else { format!("with {} subgroup numbers, ", map.name()) };
        match r {
            Ok(Verdict::Reject(v)) => {
                st.groups_run = fewest;
                st.sg_maps.retain(|m| *m == map.name());
                return Ok(Verdict::Reject(v.into_iter().map(|v| Violation { kind: v.kind, text: format!("{tag}{}", v.text) }).collect()));
            }
            Ok(Verdict::Unknown(e)) | Err(e) => drop(unknown.get_or_insert(format!("{tag}{e}"))),
            Ok(Verdict::Accept) => {}
        }
    }
    st.groups_run = fewest;
    unknown.map_or(Ok(Verdict::Accept), Err)
}

/// The module is valid with the constants of the question, not only with its defaults.
fn valid(p: &Prog) -> Result<(), String> {
    crate::rules::valid(p.frozen())
}

/// The text of a reason.
fn text(e: Bad) -> String {
    match e {
        Bad::Unknown(e) => e,
        Bad::Undef(e, _) => format!("undefined value: {e}"),
        Bad::Behaviour(e) => format!("undefined behaviour: {e}"),
    }
}

/// The work-group size of the pack shader is not given: it must come from the host's constants, and
/// nothing else in the module may depend on it.
fn any_pack_size(m: &Module) -> Result<(), String> {
    if !exec::size_from_constants(m) {
        return Err("pack shader: it does not take its work-group size from the constants 0 to 2, so the dispatch of the host may not fit it".into());
    }
    match exec::sees_work_group(m) {
        Some(i) => Err(format!("pack shader: {i} depends on the work group, and the work-group size of this dispatch is not known")),
        None => Ok(()),
    }
}

/// `any_pack_size` holds, so what an invocation of the pack shader does depends on its global id alone.
/// The ids of the grid (n4, packed_k4) run for every work-group size, those past it only for some: they
/// must do nothing. `gs` are the work groups that have run; those further out run here.
fn past_the_grid(j: &Job, io: &Iface, n4: u32, gs: &[GroupOut<exec::BufWrite>]) -> Result<(), String> {
    let l = PACK_LOCAL;
    let no = |t: String| Err(format!("pack shader: {t}, so the answer depends on the work-group size of this dispatch, which is not known"));
    let far = pack_dispatch(l, n4 + PACK_PAST, j.packed_k4 + PACK_PAST);
    let d = Dispatch { groups: far.1, sg_size: None, sg_map: SgMap::Linear, elems: Default::default(), spare: None };
    let more = run_all(j.pack, &far.0, io, d, j.threads, j.pack_groups, &|m, _, g: &mut GroupOut<exec::BufWrite>| {
        g.data = std::mem::take(&mut m.buf);
    })?;
    for (gs, dim) in [(gs, j.pack_groups), (&more[..], far.1)] {
        for g in gs {
            let wg = group_of(g.index, dim);
            if let Some(v) = g.viol.first() {
                return no(format!("past the grid of {n4} x {}, {}", j.packed_k4, v.text));
            }
            if let Some(e) = &g.unknown {
                return no(format!("past the grid of {n4} x {}: {e}", j.packed_k4));
            }
            for w in &g.data {
                let id = [wg[0] * l[0] as u64 + (w.lid % l[0]) as u64, wg[1] * l[1] as u64 + (w.lid / l[0]) as u64];
                if id[0] >= n4 as u64 || id[1] >= j.packed_k4 as u64 {
                    return no(format!("invocation {id:?}, past the grid of {n4} x {}, writes f16 element {}", j.packed_k4, w.at));
                }
            }
        }
    }
    Ok(())
}

/// The packed weight a pack dispatch leaves behind (None: not written), or the race between two
/// invocations that write the same element.
fn merge_pack(gs: &[GroupOut<exec::BufWrite>], plen: u64, groups: [u32; 3]) -> Result<Result<Vec<Option<E>>, Violation>, String> {
    let mut packed: Vec<Option<E>> = vec![None; plen as usize];
    let mut writer: Vec<u64> = vec![0; plen as usize];
    for g in gs {
        for w in &g.data {
            let who = g.index << 16 | (w.lid as u64 + 1);
            let i = w.at as usize;
            if writer[i] != 0 && writer[i] != who {
                let o = writer[i];
                return Ok(Err(Violation {
                    kind: Kind::Race,
                    text: format!(
                        "pack shader: f16 element {i} of t_weight_packed is written by invocation {} of work group {:?} and by invocation {} of work group {:?}",
                        (o & 0xffff) - 1, group_of(o >> 16, groups), w.lid, group_of(g.index, groups)
                    ),
                }));
            }
            writer[i] = who;
            packed[i] = match w.val {
                E::C(_) | E::Z | E::A(_) => Some(w.val),
                E::U(_) if w.poison => Some(E::U(exec::POISONED)),
                // an undefined element reads as one that was not written
                E::U(_) => None,
                _ => return Err("pack shader: a packed weight that is computed, not copied".into()),
            };
        }
    }
    Ok(Ok(packed))
}

/// Compare every lane the work group wrote with the definition.
fn compare_group(m: &mut Machine, at: &Atoms, epi: &Epi, parts: &[Poly], g: &mut GroupOut<(u64, u32)>) {
    let s = &at.s;
    let out = std::mem::take(&mut m.out);
    let mut want = Vec::with_capacity(out.len());
    for w in &out {
        let mut l = [sym::ZERO; 4];
        for (k, l) in l.iter_mut().enumerate() {
            match wanted(&mut m.ar, at, epi, w.at[0], w.at[1], 4 * w.at[2] + k as u32) {
                Ok(e) => *l = e,
                Err(e) => {
                    g.unknown = Some(format!("the definition: {e:?}"));
                    return;
                }
            }
        }
        want.push(l);
    }
    let mut ex = Expander::with_parts(&m.ar, *at, parts);
    let mut sc = Scratch::default();
    let mut bad = 0;
    for (w, l) in out.iter().zip(&want) {
        for k in 0..4 {
            let n = 4 * w.at[2] + k as u32;
            g.lanes += 1;
            let r = ex.compare(w.lanes[k], l[k], &mut sc);
            if matches!(r, Cmp::Equal) || (n >= s.cout && ex.is_zero(w.lanes[k])) {
                continue;
            }
            let pad = if n >= s.cout { format!(" (a padding lane: C_out is {})", s.cout) } else { String::new() };
            let head = format!("output element (x {}, y {}, channel {n}){pad}, written by invocation {}", w.at[0], w.at[1], w.lid);
            match r {
                Cmp::Different(t) | Cmp::Undefined(t) => {
                    bad += 1;
                    if bad <= 3 {
                        g.viol.push(Violation { kind: Kind::Value, text: format!("work group {:?}: {head}: {t}", m.wg) });
                    }
                }
                Cmp::Unknown(t) => {
                    g.unknown.get_or_insert(format!("work group {:?}: {head}: {t}", m.wg));
                }
                Cmp::Equal => unreachable!(),
            }
        }
        g.data.push((w.at[0] as u64 + s.wout as u64 * (w.at[1] as u64 + s.hout as u64 * w.at[2] as u64), w.lid));
    }
    if bad > 3 {
        g.viol.push(Violation { kind: Kind::Value, text: format!("... {bad} wrong lanes in this work group") });
    }
}

/// Work group `i` when the work groups of several dispatches are numbered through.
fn place(groups: &[[u32; 3]], mut i: u64) -> String {
    let mut t = 0;
    while i >= groups[t].iter().map(|x| *x as u64).product() {
        i -= groups[t].iter().map(|x| *x as u64).product::<u64>();
        t += 1;
    }
    let g = group_of(i, groups[t]);
    if groups.len() > 1 { format!("{g:?} of row tile {t}") } else { format!("{g:?}") }
}

/// The answer from the output texels written by the dispatches of `groups`, one after the other.
fn conclude(s: &Shape, groups: &[[u32; 3]], gs: &mut [GroupOut<(u64, u32)>]) -> Result<Verdict, String> {
    if let Some(v) = first_fault(gs, "") {
        return Ok(Verdict::Reject(v));
    }
    let texel = |i: u64| [i % s.wout as u64, i / s.wout as u64 % s.hout as u64, i / s.wout as u64 / s.hout as u64];
    // ownership: every texel exactly once over the dispatch
    let n = s.wout as u64 * s.hout as u64 * s.n4();
    let mut owner: HashMap<u64, (u64, u32)> = HashMap::new();
    for g in gs.iter() {
        for (i, lid) in &g.data {
            if let Some(o) = owner.insert(*i, (g.index, *lid)) {
                return Ok(Verdict::Reject(vec![Violation {
                    kind: Kind::Ownership,
                    text: format!(
                        "output texel {:?} is written twice: by invocation {} of work group {} and by invocation {lid} of work group {}",
                        texel(*i), o.1, place(groups, o.0), place(groups, g.index)
                    ),
                }]));
            }
        }
    }
    if let Some(e) = gs.iter().find_map(|g| g.unknown.clone()) {
        return Err(e);
    }
    if owner.len() as u64 != n {
        let i = (0..n).find(|i| !owner.contains_key(i)).unwrap();
        let t = texel(i);
        return Ok(Verdict::Reject(vec![Violation {
            kind: Kind::Ownership,
            text: format!(
                "output texel {t:?} (x {}, y {}, channels {} to {}) is never written; {} of {n} texels are missing",
                t[0], t[1], 4 * t[2], (4 * t[2] + 3).min(s.cout as u64 - 1), n - owner.len() as u64
            ),
        }]));
    }
    Ok(Verdict::Accept)
}

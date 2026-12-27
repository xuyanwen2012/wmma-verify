//! Comparison of the interpreted ISA's memory events with tv's SPIR-V event log, item-7 style:
//! per barrier interval and agent. The SPIR-V side is tv's log as tv writes it (`run_conv`,
//! `run_pack`), never re-derived. Rules (docs/FINDINGS-item9.md, section 3, gives the reasons):
//!
//! - L (LDS layout): `sh[u]` (uvec4) is LDS bytes [base + stride*u, +16); base and stride are
//!   derived from the data writes of each work group and must be the same everywhere.
//! - F (byte footprints): accesses are compared as sets of bytes, so access widths may differ:
//!   SPIR-V uvec4 / coopmat element / f16vec4 / float16_t accesses and ISA b128 / b64 / 2addr
//!   b32 / u16 accesses are expanded to the bytes they touch. LDS footprints are compared per
//!   (interval, wave) (a cooperative-matrix access belongs to its subgroup = wave), LDS data
//!   writes and buffer / image reads per (interval, invocation) = (wave, lane).
//! - H (hoisted reads): a read of a resource that nothing writes during the dispatch (t_in,
//!   t_bias, t_residual, t_scale, t_weight_packed; t_weight_src in the pack) may be issued in an
//!   earlier interval than in the SPIR-V: per (invocation, resource, byte or texel) the k-th
//!   ISA read must be in an interval <= the k-th SPIR-V read, with the same number of reads.
//!   Every such read is counted. Later or missing / extra reads are failures.
//! - D (dead reads): an image read that the ISA does not perform at all, at a texel none of whose
//!   four atoms occurs in any value of tv's log (image stores, LDS data, accumulator products),
//!   is admitted: its result reaches no memory event (reads have no side effects; Vulkan lets
//!   the compiler drop them). Counted.
//! - M (memory barriers): OpMemoryBarrier events are not compared (no ISA instruction of their
//!   own; the waits they require are static check 5a).
//! - P (parameters): UBO / push-constant / built-in reads are not compared per event; the UBO
//!   dwords the ISA loads are reported next to the fields tv's log reads.
//! - Values: LDS data writes by their f16 halves (index codes decoded), accumulator stores by
//!   tv's `res`/`resp` digests (recomputed from the ISA's WMMA products), LDS reads of the f32
//!   pool and image stores by their atom sets, the ISA's accumulator atoms renamed to tv's
//!   `acc(sg,at,r,c)` through the cmst footprints (dword `4*((at + r*stride)*4 + c)` + base).
//! - Data moved by reads (tv's `"data"`, labels): the k-th ISA read of a texel (buffer half) by
//!   an invocation returns the labels tv's k-th read of it by that invocation logs (the pairing
//!   of rule H; pack reads likewise), and every ISA LDS read of a byte of a coopMatLoad
//!   footprint in the same (interval, wave) returns the element's label.
//! - N (numbers, tv's numeric pass, `tv/src/num.rs`): inputs are the index codes as f16 values;
//!   tv computes the set of results the Vulkan precision rules permit (either rounding direction,
//!   flushed denormals, the fused form of a multiply feeding an add, on overflow infinity or the
//!   largest finite value; coopMatMulAdd by item 4's fitted 780M model, the implementation the
//!   spec leaves open). Accumulator stores and LDS reads of the pool must be bit-equal to tv's
//!   value, each image store channel must be one of tv's permitted f16 values.
//!
//! Anything else that differs is a failure.

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::rc::Rc;

use crate::json::{parse, J};
use crate::machine::*;

/// Comparison result. `fails` holds every difference, one line per differing event (or per
/// (interval, agent) for byte footprints); reports print a few and write all to a file.
#[derive(Default, Debug, Clone)]
pub struct Cmp {
    pub nfail: usize,
    pub fails: Vec<String>,
    pub by_cat: BTreeMap<String, usize>,
    pub admitted: BTreeMap<String, usize>,
    pub compared: BTreeMap<String, usize>,
    pub notes: Vec<String>,
}

impl Cmp {
    pub fn fail(&mut self, cat: &str, m: String) {
        self.nfail += 1;
        *self.by_cat.entry(cat.into()).or_default() += 1;
        self.fails.push(format!("[{cat}] {m}"));
    }
    /// Prefix every failure with `p` (the case, work group, ... it comes from).
    pub fn prefix(&mut self, p: &str) {
        for f in &mut self.fails {
            *f = format!("{p}{f}");
        }
    }
    /// Failures per category, e.g. `image store values 12, LDS read values 3`.
    pub fn cats(&self) -> String {
        self.by_cat.iter().map(|(k, v)| format!("{k} {v}")).collect::<Vec<_>>().join(", ")
    }
    fn cmpd(&mut self, cat: &str, n: usize) {
        *self.compared.entry(cat.into()).or_default() += n;
    }
    fn admit(&mut self, rule: &str, n: usize) {
        if n > 0 {
            *self.admitted.entry(rule.into()).or_default() += n;
        }
    }
    pub fn add(&mut self, o: &Cmp) {
        self.nfail += o.nfail;
        self.fails.extend(o.fails.iter().cloned());
        for (k, v) in &o.by_cat {
            *self.by_cat.entry(k.clone()).or_default() += v;
        }
        for (k, v) in &o.admitted {
            *self.admitted.entry(k.clone()).or_default() += v;
        }
        for (k, v) in &o.compared {
            *self.compared.entry(k.clone()).or_default() += v;
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Agent {
    Inv(u32),
    Sg(u32),
    G(i64, i64),
}

pub struct TvEv {
    pub iv: u32,
    pub agent: Agent,
    pub k: String,
    pub j: J,
}

pub fn parse_tv(lines: &[String]) -> Result<Vec<TvEv>, String> {
    let mut out = Vec::new();
    for l in lines {
        let j = parse(l).map_err(|e| format!("tv event {l}: {e}"))?;
        let iv = j.num("iv").ok_or("event without iv")? as u32;
        let agent = if let Some(i) = j.num("inv") {
            Agent::Inv(i as u32)
        } else if let Some(s) = j.num("sg") {
            Agent::Sg(s as u32)
        } else if let Some(g) = j.nums("g") {
            Agent::G(g[0], g[1])
        } else {
            return Err(format!("event without agent: {l}"));
        };
        let k = j.str("k").ok_or("event without k")?.to_string();
        out.push(TvEv { iv, agent, k, j });
    }
    Ok(out)
}

/// Why an event of tv's log does not have the shape the comparison reads (None: well formed):
/// a kind the conv's (pack's) log may hold, the agent that kind belongs to, and every field the
/// comparison uses with its type. The lengths of `data`, `val` and `num` are checked where they
/// are compared (`read_labels`, `numbers`).
fn malformed(e: &TvEv, pack: bool) -> Option<String> {
    let num = |k: &str| e.j.num(k).is_none().then(|| format!("no number {k:?}"));
    let string = |k: &str| e.j.str(k).is_none().then(|| format!("no string {k:?}"));
    let labels = |k: &str| e.j.strs(k).is_none().then(|| format!("no list of labels {k:?}"));
    let coord = |k: &str| (!e.j.nums(k).is_some_and(|v| v.len() == 2 || v.len() == 3)).then(|| format!("{k:?} is not a 2D or 3D coordinate"));
    let dims = || ["rows", "cols"].into_iter().find(|k| !e.j.num(k).is_some_and(|n| (1..=64).contains(&n))).map(|k| format!("{k:?} is not in 1..=64"));
    let (inv, sg, g) = match e.agent {
        Agent::Inv(_) => (true, false, false),
        Agent::Sg(_) => (false, true, false),
        Agent::G(..) => (false, false, true),
    };
    let agent = |ok: bool| (!ok).then(|| format!("agent {:?}", e.agent));
    match (e.k.as_str(), pack) {
        // reported by rules P and M, not compared per event
        ("param" | "puse" | "membar", _) => None,
        ("ret", _) => agent(if pack { g } else { inv }),
        ("bufld", _) => agent(if pack { g } else { inv }).or_else(|| string("buf")).or_else(|| num("at")),
        ("bufst", true) => agent(g).or_else(|| string("buf")).or_else(|| num("at")).or_else(|| labels("val")),
        ("fetch", false) => agent(inv).or_else(|| string("img")).or_else(|| coord("at")),
        ("imst", false) => agent(inv).or_else(|| string("img")).or_else(|| coord("at")).or_else(|| labels("val")),
        ("shst" | "shld", false) => agent(inv).or_else(|| num("at")).or_else(|| labels("val")),
        ("bar", false) => agent(inv).or_else(|| string("b")),
        ("cmld", false) => agent(sg).or_else(|| string("use")).or_else(|| num("at")).or_else(|| num("stride")).or_else(dims),
        ("cmst", false) => {
            agent(sg).or_else(|| num("at")).or_else(|| num("stride")).or_else(dims).or_else(|| string("acc")).or_else(|| num("res")).or_else(|| num("resp"))
        }
        _ => Some("a kind this log does not have".into()),
    }
}

/// Check every event of a log before anything reads it: a malformed one is a failure, and is
/// left out of the comparison (which may then report more differences, never fewer).
pub fn well_formed(cmp: &mut Cmp, tv: Vec<TvEv>, pack: bool) -> Vec<TvEv> {
    tv.into_iter()
        .enumerate()
        .filter_map(|(i, e)| match malformed(&e, pack) {
            None => Some(e),
            Some(m) => {
                cmp.fail("tv log", format!("event {i} ({} of {:?}, interval {}): {m}", e.k, e.agent, e.iv));
                None
            }
        })
        .collect()
}

/// Pairing of ISA s_barrier instructions with SPIR-V OpControlBarriers, over all runs of an ISA.
#[derive(Default, Clone, Debug)]
pub struct BarPairs {
    /// (isa, instruction line) -> SPIR-V barrier names seen
    pub pairs: BTreeMap<(String, usize), BTreeSet<String>>,
}

impl BarPairs {
    /// Each s_barrier must correspond to exactly one SPIR-V barrier (a function; several ISA
    /// barriers may be copies of one SPIR-V barrier after unrolling).
    pub fn check(&self) -> Vec<String> {
        self.pairs.iter().filter(|(_, v)| v.len() != 1).map(|((i, l), v)| format!("{i} line {l}: paired with {v:?}")).collect()
    }
}

/// LDS layout of `sh`: byte address of uvec4 element u = base + stride * u.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Layout {
    pub base: i64,
    pub stride: i64,
}

impl Layout {
    pub fn byte(&self, u: i64) -> i64 {
        self.base + self.stride * u
    }
}

/// Derive the layout from the data writes: per (interval, invocation), the k-th smallest uvec4
/// index tv stores to and the k-th smallest 16-byte data write of the lane.
pub fn derive_layout(tv: &[TvEv], isa: &[Event], wave: u32) -> Result<(Layout, usize), String> {
    let mut t: BTreeMap<(u32, u32), Vec<i64>> = BTreeMap::new();
    for e in tv {
        if let (Agent::Inv(i), "shst") = (&e.agent, e.k.as_str()) {
            t.entry((e.iv, *i)).or_default().push(e.j.num("at").unwrap() as i64);
        }
    }
    let mut s: BTreeMap<(u32, u32), Vec<i64>> = BTreeMap::new();
    for e in isa {
        if let (Some(l), Ev::LdsWr { addr, len: 16, sh, .. }) = (e.lane, &e.ev) {
            if sh.iter().all(|x| !matches!(x, Some(Sh::AccSt(_)))) {
                s.entry((e.iv, e.wave * wave + l)).or_default().push(*addr as i64);
            }
        }
    }
    let mut pairs = Vec::new();
    for (k, mut a) in t {
        let Some(mut b) = s.get(&k).cloned() else { continue };
        a.sort();
        a.dedup();
        b.sort();
        b.dedup();
        if a.len() == b.len() {
            pairs.extend(a.into_iter().zip(b));
        }
    }
    let (p0, p1) = {
        let p0 = *pairs.first().ok_or("no LDS data writes to derive the layout from")?;
        let p1 = *pairs.iter().find(|p| p.0 != p0.0).ok_or("LDS writes to one element only")?;
        (p0, p1)
    };
    let stride = (p1.1 - p0.1) / (p1.0 - p0.0);
    let base = p0.1 - stride * p0.0;
    let l = Layout { base, stride };
    let bad = pairs.iter().filter(|(u, a)| l.byte(*u) != *a).count();
    if bad > 0 {
        return Err(format!("LDS layout base {base} stride {stride} contradicted by {bad} of {} write pairs", pairs.len()));
    }
    Ok((l, pairs.len()))
}

/// Byte of accumulator element (r, c) of a cmst at uvec4 `at`, row stride `st` (uvec4): f32
/// dword e = (at + r * st) * 4 + c of `sh` viewed as dwords (tv's cmst convention).
pub(crate) fn acc_byte(lay: Layout, at: i64, st: i64, r: i64, c: i64) -> i64 {
    let e = (at + r * st) * 4 + c;
    lay.byte(e / 4) + 4 * (e % 4)
}

pub struct ConvCtx<'a> {
    pub wave: u32,
    pub layout: Layout,
    pub names: &'a HashMap<u32, String>,
    pub label: &'a dyn Fn(u16) -> Rc<str>,
    /// bytes per element of a buffer as the SPIR-V indexes it (t_weight_packed: f16vec4)
    pub elem: &'a HashMap<String, i64>,
    pub isa: &'a str,
}

fn bytes_of(a: i64, n: i64) -> impl Iterator<Item = i64> {
    a..a + n
}

/// Rule H comparison of read lists: key -> (tv intervals, ISA intervals).
fn reads_h(cmp: &mut Cmp, cat: &str, m: BTreeMap<String, (Vec<u32>, Vec<u32>)>) {
    let mut hoisted = 0;
    let mut n = 0;
    for (k, (mut t, mut s)) in m {
        t.sort();
        s.sort();
        n += t.len();
        if t.len() != s.len() {
            cmp.fail(cat, format!("{k}: SPIR-V reads in intervals {t:?}, ISA in {s:?}"));
            continue;
        }
        for (a, b) in t.iter().zip(&s) {
            if b < a {
                hoisted += 1;
            } else if b > a {
                cmp.fail(cat, format!("{k}: ISA read in interval {b}, after the SPIR-V read in {a}"));
            }
        }
    }
    cmp.cmpd(cat, n);
    cmp.admit(&format!("H {cat} read issued in an earlier interval"), hoisted);
}

fn set_diff<T: Ord + Clone + std::fmt::Debug>(cmp: &mut Cmp, cat: &str, what: &str, tv: &BTreeSet<T>, isa: &BTreeSet<T>) {
    cmp.cmpd(cat, tv.len());
    for x in tv.difference(isa) {
        cmp.fail(cat, format!("{what}: {x:?} only in SPIR-V"));
    }
    for x in isa.difference(tv) {
        cmp.fail(cat, format!("{what}: {x:?} only in ISA"));
    }
}

/// Byte ranges of a sorted byte list, e.g. `[0,16) [32,48)`.
fn ranges(bytes: &[i64]) -> String {
    let mut out = Vec::new();
    let mut i = 0;
    while i < bytes.len() {
        let mut j = i;
        while j + 1 < bytes.len() && bytes[j + 1] == bytes[j] + 1 {
            j += 1;
        }
        out.push(format!("[{},{})", bytes[i], bytes[j] + 1));
        i = j + 1;
    }
    out.join(" ")
}

/// Byte footprints (interval, agent, byte): one difference line per (interval, agent).
fn set_diff_bytes(cmp: &mut Cmp, cat: &str, agent: &str, tv: &BTreeSet<(u32, u32, i64)>, isa: &BTreeSet<(u32, u32, i64)>) {
    cmp.cmpd(cat, tv.len());
    let mut by: BTreeMap<(u32, u32), (Vec<i64>, Vec<i64>)> = BTreeMap::new();
    for x in tv.difference(isa) {
        by.entry((x.0, x.1)).or_default().0.push(x.2);
    }
    for x in isa.difference(tv) {
        by.entry((x.0, x.1)).or_default().1.push(x.2);
    }
    for ((iv, a), (t, i)) in by {
        cmp.fail(cat, format!("interval {iv} {agent} {a}: bytes only in SPIR-V {}; only in ISA {}", ranges(&t), ranges(&i)));
    }
}

/// Compare one conv work group. `pairs` collects the barrier pairing.
pub fn compare_conv(c: &ConvCtx, tv: &[TvEv], isa: &[Event], pairs: &mut BarPairs, prog: &crate::asm::Prog) -> Cmp {
    let mut cmp = Cmp::default();
    let w = c.wave;
    let lay = c.layout;
    let name = |b: u32| c.names.get(&b).cloned().unwrap_or(format!("binding{b}"));
    let inv_of = |e: &Event| e.wave * w + e.lane.unwrap_or(0);
    let mut membar = 0;
    // ---------------------------------------------------------------- image and buffer reads (H)
    let mut fetch: BTreeMap<String, (Vec<u32>, Vec<u32>)> = BTreeMap::new();
    let mut bufld: BTreeMap<String, (Vec<u32>, Vec<u32>)> = BTreeMap::new();
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("fetch", Agent::Inv(i)) => {
                let k = format!("inv {i} {} {:?}", e.j.str("img").unwrap(), e.j.nums("at").unwrap());
                fetch.entry(k).or_default().0.push(e.iv);
            }
            ("bufld", Agent::Inv(i)) => {
                let buf = e.j.str("buf").unwrap();
                let sz = c.elem.get(buf).copied().unwrap_or(1);
                let at = e.j.num("at").unwrap() as i64;
                for b in bytes_of(at * sz, sz) {
                    bufld.entry(format!("inv {i} {buf} byte {b}")).or_default().0.push(e.iv);
                }
            }
            ("membar", _) => membar += 1,
            _ => {}
        }
    }
    for e in isa {
        match &e.ev {
            Ev::Fetch { b, at, .. } => {
                let k = format!("inv {} {} {:?}", inv_of(e), name(*b), at);
                fetch.entry(k).or_default().1.push(e.iv);
            }
            Ev::BufLd { b, off, len, .. } => {
                for x in bytes_of(*off as i64, *len as i64) {
                    bufld.entry(format!("inv {} {} byte {x}", inv_of(e), name(*b))).or_default().1.push(e.iv);
                }
            }
            _ => {}
        }
    }
    // rule D: an image read the ISA does not perform at all, of a texel whose atoms appear in
    // no value of tv's log (no image store, LDS write or read, accumulator), is a dead read
    let mut used: BTreeSet<String> = BTreeSet::new();
    for e in tv {
        if let Some(v) = e.j.strs("val") {
            for x in v {
                for a in x.split('+') {
                    used.insert(a.split('#').next().unwrap().to_string());
                }
            }
        }
        if let Some(a) = e.j.str("acc") {
            for t in a.split(['+', '*']) {
                used.insert(t.to_string());
            }
        }
    }
    let mut dead = 0;
    fetch.retain(|k, (t, s)| {
        if !s.is_empty() || t.is_empty() {
            return true;
        }
        // key: "inv I IMG [c0, c1, ..]"
        let mut it = k.splitn(4, ' ');
        let (_, _, img, at) = (it.next(), it.next(), it.next().unwrap(), it.next().unwrap());
        let c: Vec<i64> = at.trim_matches(|x| x == '[' || x == ']').split(", ").map(|x| x.parse().unwrap()).collect();
        let atoms: Vec<String> = (0..4)
            .map(|l| match (img, c.len()) {
                ("t_in", 3) => format!("in({},{},{})", c[0], c[1], 4 * c[2] + l),
                ("t_residual", 3) => format!("res({},{},{})", c[0], c[1], 4 * c[2] + l),
                ("t_bias", 2) => format!("bias({},{},{l})", c[0], c[1]),
                ("t_scale", 2) => format!("scale({},{},{l})", c[0], c[1]),
                _ => format!("?{img}"),
            })
            .collect();
        if atoms.iter().any(|a| a.starts_with('?') || used.contains(a)) {
            return true;
        }
        dead += t.len();
        false
    });
    cmp.admit("D image read whose value no SPIR-V event uses, absent from the ISA", dead);
    reads_h(&mut cmp, "image reads", fetch);
    reads_h(&mut cmp, "buffer reads", bufld);
    read_data(&mut cmp, c, tv, isa);
    cmp.admit("M OpMemoryBarrier events not compared", membar);
    // ---------------------------------------------------------------- LDS writes
    // tv footprints
    let mut tw: BTreeSet<(u32, u32, i64)> = BTreeSet::new(); // (iv, wave, byte)
    let mut tw_data: BTreeSet<(u32, u32, i64)> = BTreeSet::new(); // (iv, inv, byte)
    let mut acc_name: HashMap<(u32, i64), String> = HashMap::new(); // (wave, byte) -> acc(sg,at,r,c)
    let mut cmsts = Vec::new();
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("shst", Agent::Inv(i)) => {
                let at = e.j.num("at").unwrap() as i64;
                for b in bytes_of(lay.byte(at), 16) {
                    tw.insert((e.iv, i / w, b));
                    tw_data.insert((e.iv, *i, b));
                }
            }
            ("cmst", Agent::Sg(s)) => {
                let (at, st, rows, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("rows").unwrap() as i64, e.j.num("cols").unwrap() as i64);
                for r in 0..rows {
                    for col in 0..cols {
                        let byte = acc_byte(lay, at, st, r, col);
                        for b in bytes_of(byte, 4) {
                            tw.insert((e.iv, *s, b));
                        }
                        acc_name.insert((*s, byte), format!("acc({s},{at},{r},{col})"));
                    }
                }
                cmsts.push(e);
            }
            _ => {}
        }
    }
    // ISA writes: footprints and the last write per byte (no two waves write a byte in one
    // interval: the interpreter fails on that race)
    let mut iw: BTreeSet<(u32, u32, i64)> = BTreeSet::new();
    let mut iw_data: BTreeSet<(u32, u32, i64)> = BTreeSet::new();
    let mut last: HashMap<(u32, i64), (u32, u8, Option<Sh>)> = HashMap::new(); // (iv, byte) -> (inv, value, dword shadow)
    for e in isa {
        if let Ev::LdsWr { addr, len, bytes, sh } = &e.ev {
            let inv = inv_of(e);
            let is_acc = sh.iter().any(|x| matches!(x, Some(Sh::AccSt(_))));
            for k in 0..*len as i64 {
                let b = *addr as i64 + k;
                iw.insert((e.iv, e.wave, b));
                if !is_acc {
                    iw_data.insert((e.iv, inv, b));
                }
                let dsh = sh.get((k / 4) as usize).cloned().flatten();
                last.insert((e.iv, b), (inv, bytes[k as usize], dsh));
            }
        }
    }
    set_diff_bytes(&mut cmp, "LDS write footprint", "wave", &tw, &iw);
    set_diff_bytes(&mut cmp, "LDS data writes", "inv", &tw_data, &iw_data);
    // values of the data writes
    let mut nval = 0;
    for e in tv.iter().filter(|e| e.k == "shst") {
        let Agent::Inv(i) = e.agent else { continue };
        let at = e.j.num("at").unwrap() as i64;
        let want = e.j.strs("val").unwrap();
        if want.len() != 8 {
            cmp.fail("LDS data values", format!("interval {} inv {i} sh[{at}]: {} labels (8 halves expected)", e.iv, want.len()));
            continue;
        }
        let base = lay.byte(at);
        let mut got = Vec::new();
        for h in 0..8 {
            let lo = last.get(&(e.iv, base + 2 * h));
            let hi = last.get(&(e.iv, base + 2 * h + 1));
            match (lo, hi) {
                (Some((a, x, _)), Some((b, y, _))) if *a == i && *b == i => got.push((c.label)(u16::from_le_bytes([*x, *y])).to_string()),
                _ => got.push("<not written by this invocation>".into()),
            }
        }
        nval += 1;
        if got != want {
            cmp.fail("LDS data values", format!("interval {} inv {i} sh[{at}]: SPIR-V {want:?}, ISA {got:?}", e.iv));
        }
    }
    cmp.cmpd("LDS data values", nval);
    // accumulator stores: tv's digests recomputed from the ISA's products
    for e in &cmsts {
        let Agent::Sg(s) = e.agent else { continue };
        let (at, st, rows, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("rows").unwrap() as u32, e.j.num("cols").unwrap() as u32);
        let mut bodies: HashMap<(u32, u32), String> = HashMap::new();
        let mut bad = None;
        for r in 0..rows {
            for col in 0..cols {
                let byte = acc_byte(lay, at, st, r as i64, col as i64);
                match last.get(&(e.iv, byte)) {
                    Some((inv, _, Some(Sh::AccSt(a)))) if inv / w == s && a.addr as i64 == byte => {
                        bodies.insert((r, col), a.node.body());
                    }
                    other => {
                        if bad.is_none() {
                            bad = Some(format!("element ({r},{col}) at byte {byte}: {:?}", other.map(|o| (o.0, o.2.is_some()))));
                        }
                    }
                }
            }
        }
        if let Some(b) = bad {
            cmp.fail("accumulator stores", format!("interval {} sg {s} cmst at {at}: no ISA accumulator store of this subgroup for {b}", e.iv));
            continue;
        }
        let canon = |r: u32, col: u32| format!("{r},{col}:{}|", bodies[&(r, col)]);
        let mut all = tv::value::FNV_BASIS;
        for r in 0..rows {
            for col in 0..cols {
                all = tv::value::fnv1a(all, &canon(r, col));
            }
        }
        let mut probe = tv::value::FNV_BASIS;
        for &r in &tv::value::probes(rows) {
            for &col in &tv::value::probes(cols) {
                probe = tv::value::fnv1a(probe, &canon(r, col));
            }
        }
        let (tr, tp) = (e.j.num("res").unwrap() as u64, e.j.num("resp").unwrap() as u64);
        cmp.cmpd("accumulator stores", 1);
        if (all, probe) != (tr, tp) {
            cmp.fail("accumulator stores", format!("interval {} sg {s} cmst at {at}: SPIR-V res {tr} resp {tp}, ISA {all} {probe}", e.iv));
        }
    }
    let rename = |atom: &str| -> String {
        // accst(w,byte)#h -> acc(sg,at,r,c)#h
        if let Some(r) = atom.strip_prefix("accst(") {
            let (wb, h) = r.split_once(")#").unwrap();
            let (wv, b) = wb.split_once(',').unwrap();
            let key = (wv.parse::<u32>().unwrap(), b.parse::<i64>().unwrap());
            return match acc_name.get(&key) {
                Some(n) => format!("{n}#{h}"),
                None => format!("acc?(wave {},byte {})#{h}", key.0, key.1),
            };
        }
        atom.to_string()
    };
    let render = |s: &str| -> String {
        if s == "0" || s.starts_with('u') || s.starts_with('f') || s == "?" {
            return s.to_string();
        }
        let set: BTreeSet<String> = s.split('+').map(rename).collect();
        set.into_iter().collect::<Vec<_>>().join("+")
    };
    // ---------------------------------------------------------------- LDS reads
    let mut tr: BTreeSet<(u32, u32, i64)> = BTreeSet::new();
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("cmld", Agent::Sg(s)) => {
                let (at, st, rows, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("rows").unwrap() as i64, e.j.num("cols").unwrap() as i64);
                for r in 0..rows {
                    for col in 0..cols {
                        // f16 element (r, c): half c % 8 of uvec4 at + r * stride + c / 8
                        let b0 = lay.byte(at + r * st + col / 8) + 2 * (col % 8);
                        for b in bytes_of(b0, 2) {
                            tr.insert((e.iv, *s, b));
                        }
                    }
                }
            }
            ("shld", Agent::Inv(i)) => {
                let at = e.j.num("at").unwrap() as i64;
                for b in bytes_of(lay.byte(at), 16) {
                    tr.insert((e.iv, i / w, b));
                }
            }
            _ => {}
        }
    }
    let mut ir: BTreeSet<(u32, u32, i64)> = BTreeSet::new();
    let mut rvals: HashMap<(u32, u32, i64), String> = HashMap::new(); // (iv, inv, dword byte) -> value
    for e in isa {
        if let Ev::LdsRd { addr, len, val, .. } = &e.ev {
            for b in bytes_of(*addr as i64, *len as i64) {
                ir.insert((e.iv, e.wave, b));
            }
            for (k, v) in val.iter().enumerate() {
                let key = (e.iv, inv_of(e), *addr as i64 + 4 * k as i64);
                // two ISA reads of one dword by one invocation in one interval must agree
                match rvals.get(&key) {
                    Some(old) if old != v => cmp.fail("LDS read values", format!("interval {} inv {} LDS byte {}: the ISA reads {old} and {v}", key.0, key.1, key.2)),
                    _ => {
                        rvals.insert(key, v.clone());
                    }
                }
            }
        }
    }
    set_diff_bytes(&mut cmp, "LDS read footprint", "wave", &tr, &ir);
    let mut nr = 0;
    for e in tv.iter().filter(|e| e.k == "shld") {
        let Agent::Inv(i) = e.agent else { continue };
        let at = e.j.num("at").unwrap() as i64;
        let want = e.j.strs("val").unwrap();
        if want.len() != 4 {
            cmp.fail("LDS read values", format!("interval {} inv {i} sh[{at}]: {} words (4 expected)", e.iv, want.len()));
            continue;
        }
        let got: Vec<String> = (0..4)
            .map(|k| rvals.get(&(e.iv, i, lay.byte(at) + 4 * k)).map(|v| render(if v == "u00000000" { "0" } else { v })).unwrap_or("<not read by this invocation>".into()))
            .collect();
        nr += 1;
        if got != want {
            cmp.fail("LDS read values", format!("interval {} inv {i} sh[{at}]: SPIR-V {want:?}, ISA {got:?}", e.iv));
        }
    }
    cmp.cmpd("LDS read values", nr);
    // ---------------------------------------------------------------- image stores
    let mut ts: BTreeMap<(u32, u32), Vec<String>> = BTreeMap::new();
    let mut is: BTreeMap<(u32, u32), Vec<String>> = BTreeMap::new();
    for e in tv.iter().filter(|e| e.k == "imst") {
        let Agent::Inv(i) = e.agent else { continue };
        ts.entry((e.iv, i)).or_default().push(format!("{} {:?} {:?}", e.j.str("img").unwrap(), e.j.nums("at").unwrap(), e.j.strs("val").unwrap()));
    }
    for e in isa {
        if let Ev::ImSt { b, at, val, .. } = &e.ev {
            let v: Vec<String> = val.iter().map(|x| render(x)).collect();
            is.entry((e.iv, inv_of(e))).or_default().push(format!("{} {:?} {:?}", name(*b), at, v));
        }
    }
    let mut nst = 0;
    let keys: BTreeSet<(u32, u32)> = ts.keys().chain(is.keys()).cloned().collect();
    for k in keys {
        let mut a = ts.get(&k).cloned().unwrap_or_default();
        let mut b = is.get(&k).cloned().unwrap_or_default();
        a.sort();
        b.sort();
        nst += a.len();
        if a != b {
            cmp.fail("image stores", format!("interval {} inv {}: SPIR-V {a:?}, ISA {b:?}", k.0, k.1));
        }
    }
    cmp.cmpd("image stores", nst);
    numbers(&mut cmp, c, tv, isa, &last);
    // ---------------------------------------------------------------- barriers and returns
    let mut tbar: BTreeMap<u32, Vec<(u32, String)>> = BTreeMap::new();
    let mut tret: BTreeMap<u32, BTreeSet<u32>> = BTreeMap::new();
    let mut per_inv: BTreeMap<u32, Vec<(u32, String)>> = BTreeMap::new();
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("bar", Agent::Inv(i)) => per_inv.entry(*i).or_default().push((e.iv, e.j.str("b").unwrap().to_string())),
            ("ret", Agent::Inv(i)) => {
                tret.entry(i / w).or_default().insert(e.iv);
            }
            _ => {}
        }
    }
    for (i, seq) in &per_inv {
        let wv = i / w;
        match tbar.get(&wv) {
            None => {
                tbar.insert(wv, seq.clone());
            }
            Some(s) if s != seq => cmp.fail("barriers", format!("invocations of wave {wv} disagree on their barriers (inv {i})")),
            _ => {}
        }
    }
    let mut ibar: BTreeMap<u32, Vec<(u32, usize)>> = BTreeMap::new();
    let mut iret: BTreeMap<u32, u32> = BTreeMap::new();
    for e in isa {
        match e.ev {
            Ev::Bar { inst } => ibar.entry(e.wave).or_default().push((e.iv, inst)),
            Ev::Ret => {
                iret.insert(e.wave, e.iv);
            }
            _ => {}
        }
    }
    let waves: BTreeSet<u32> = tbar.keys().chain(ibar.keys()).chain(tret.keys()).chain(iret.keys()).cloned().collect();
    for wv in waves {
        let t = tbar.get(&wv).cloned().unwrap_or_default();
        let s = ibar.get(&wv).cloned().unwrap_or_default();
        cmp.cmpd("barriers", t.len());
        if t.len() != s.len() || t.iter().zip(&s).any(|(a, b)| a.0 != b.0) {
            cmp.fail("barriers", format!("wave {wv}: SPIR-V barriers {t:?}, ISA s_barrier (interval, line) {:?}", s.iter().map(|(iv, i)| (iv, prog.insts[*i].line)).collect::<Vec<_>>()));
        } else {
            for (a, b) in t.iter().zip(&s) {
                pairs.pairs.entry((c.isa.to_string(), prog.insts[b.1].line)).or_default().insert(a.1.clone());
            }
        }
        let tr = tret.get(&wv).cloned().unwrap_or_default();
        let ir = iret.get(&wv).copied();
        cmp.cmpd("returns", 1);
        if tr.len() != 1 || ir != tr.iter().next().copied() {
            cmp.fail("returns", format!("wave {wv}: SPIR-V returns in intervals {tr:?}, ISA s_endpgm in {ir:?}"));
        }
    }
    cmp
}

/// The `data` of a read event of tv's log: present, an array of strings, `n` long. Checked
/// for every read, whether or not a rule admits the read (rule D's dead fetches included).
/// On an error the caller reports it and pairs `n` placeholder labels in its place, so the
/// k-th read pairing of the later reads is kept (and the ISA read paired with it fails too).
pub(crate) fn read_labels(e: &TvEv, n: usize) -> Result<Vec<String>, String> {
    match e.j.get("data") {
        None => Err("no data in tv's log".into()),
        Some(crate::json::J::A(v)) => {
            let d: Option<Vec<String>> = v.iter().map(|x| if let crate::json::J::S(s) = x { Some(s.clone()) } else { None }).collect();
            match d {
                None => Err("data is not a list of labels".into()),
                Some(d) if d.len() != n => Err(format!("{} data labels ({n} expected)", d.len())),
                Some(d) => Ok(d),
            }
        }
        Some(_) => Err("data is not a list".into()),
    }
}

/// Placeholder label of a read whose logged data is malformed.
const BAD_DATA: &str = "<malformed data in tv's log>";

/// Data moved by reads (tv's `"data"` labels): image reads, buffer reads, and the LDS bytes of
/// coopMatLoad footprints.
fn read_data(cmp: &mut Cmp, c: &ConvCtx, tv: &[TvEv], isa: &[Event]) {
    let w = c.wave;
    let lay = c.layout;
    let name = |b: u32| c.names.get(&b).cloned().unwrap_or(format!("binding{b}"));
    let inv_of = |e: &Event| e.wave * w + e.lane.unwrap_or(0);
    // image texels and buffer halves: the labels of the k-th read per (invocation, resource,
    // texel / half), in log order; the k-th ISA read is compared with the k-th SPIR-V read (the
    // pairing of rule H)
    let mut texel: HashMap<String, Vec<Vec<String>>> = HashMap::new();
    let mut half: HashMap<String, Vec<String>> = HashMap::new();
    // coopMatLoad elements: (interval, wave = subgroup, byte of the element) -> label
    let mut elem: BTreeMap<(u32, u32, i64), String> = BTreeMap::new();
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("fetch", Agent::Inv(i)) => {
                let k = format!("inv {i} {} {:?}", e.j.str("img").unwrap_or("?"), e.j.nums("at").unwrap_or_default());
                let d = read_labels(e, 4).unwrap_or_else(|m| {
                    cmp.fail("image read data", format!("interval {} {k}: fetch: {m}", e.iv));
                    vec![BAD_DATA.to_string(); 4]
                });
                texel.entry(k).or_default().push(d);
            }
            ("bufld", Agent::Inv(i)) => {
                let buf = e.j.str("buf").unwrap();
                let sz = c.elem.get(buf).copied().unwrap_or(2);
                let at = e.j.num("at").unwrap() as i64;
                let n = (sz / 2) as usize;
                let d = read_labels(e, n).unwrap_or_else(|m| {
                    cmp.fail("buffer read data", format!("interval {} inv {i} {buf} [{at}]: {m}", e.iv));
                    vec![BAD_DATA.to_string(); n]
                });
                for (h, l) in d.iter().enumerate() {
                    half.entry(format!("inv {i} {buf} byte {}", at * sz + 2 * h as i64)).or_default().push(l.clone());
                }
            }
            ("cmld", Agent::Sg(s)) => {
                let (at, st, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("cols").unwrap() as i64);
                let rows = e.j.num("rows").unwrap() as i64;
                match read_labels(e, (rows * cols) as usize) {
                    Ok(d) => {
                        for (k, l) in d.iter().enumerate() {
                            let (r, col) = (k as i64 / cols, k as i64 % cols);
                            let key = (e.iv, *s, lay.byte(at + r * st + col / 8) + 2 * (col % 8));
                            // overlapping coopMatLoads of one (interval, subgroup) must agree
                            // on every shared element before the footprint is normalized
                            match elem.get(&key) {
                                Some(old) if old != l => cmp.fail(
                                    "coopMatLoad data",
                                    format!("interval {} sg {s} LDS byte {}: overlapping coopMatLoads log {old} and {l}", key.0, key.2),
                                ),
                                _ => {
                                    elem.insert(key, l.clone());
                                }
                            }
                        }
                    }
                    Err(m) => cmp.fail("coopMatLoad data", format!("interval {} sg {s} at {at}: {m} ({rows}x{cols} elements)", e.iv)),
                }
            }
            _ => {}
        }
    }
    let (mut nt, mut nh, mut ne) = (0, 0, 0);
    // ISA LDS reads: (interval, wave, byte of an f16 half) -> labels read (several lanes may read it)
    let mut lds: BTreeMap<(u32, u32, i64), BTreeSet<String>> = BTreeMap::new();
    let mut nth: HashMap<String, usize> = HashMap::new();
    let mut kth = |k: &str| -> usize {
        let n = nth.entry(k.to_string()).or_default();
        *n += 1;
        *n - 1
    };
    for e in isa {
        match &e.ev {
            Ev::Fetch { b, at, data } => {
                let k = format!("inv {} {} {:?}", inv_of(e), name(*b), at);
                let got: Vec<String> = data.iter().map(|x| (c.label)(*x).to_string()).collect();
                let n = kth(&k);
                match texel.get(&k).and_then(|v| v.get(n)) {
                    Some(want) => {
                        nt += 1;
                        if *want != got {
                            cmp.fail("image read data", format!("interval {} {k} read {n}: SPIR-V {want:?}, ISA {got:?}", e.iv));
                        }
                    }
                    None => cmp.fail("image read data", format!("interval {} {k}: no SPIR-V read {n} of this texel by this invocation (ISA {got:?})", e.iv)),
                }
            }
            Ev::BufLd { b, off, data, .. } => {
                for (h, ch) in data.chunks(2).enumerate() {
                    let k = format!("inv {} {} byte {}", inv_of(e), name(*b), *off as i64 + 2 * h as i64);
                    let got = (c.label)(u16::from_le_bytes([ch[0], ch[1]])).to_string();
                    let n = kth(&k);
                    match half.get(&k).and_then(|v| v.get(n)) {
                        Some(want) => {
                            nh += 1;
                            if *want != got {
                                cmp.fail("buffer read data", format!("interval {} {k} read {n}: SPIR-V {want}, ISA {got}", e.iv));
                            }
                        }
                        None => cmp.fail("buffer read data", format!("interval {} {k}: no SPIR-V read {n} of this half by this invocation (ISA {got})", e.iv)),
                    }
                }
            }
            Ev::LdsRd { addr, data, .. } => {
                for (h, ch) in data.chunks(2).enumerate() {
                    let b = *addr as i64 + 2 * h as i64;
                    if elem.contains_key(&(e.iv, e.wave, b)) {
                        lds.entry((e.iv, e.wave, b)).or_default().insert((c.label)(u16::from_le_bytes([ch[0], ch[1]])).to_string());
                    }
                }
            }
            _ => {}
        }
    }
    for (k, want) in &elem {
        ne += 1;
        match lds.get(k) {
            Some(got) if got.len() == 1 && got.contains(want) => {}
            // a missing read is a footprint difference, reported there
            None => {}
            Some(got) => cmp.fail("coopMatLoad data", format!("interval {} wave {} LDS byte {}: SPIR-V element {want}, ISA lanes read {got:?}", k.0, k.1, k.2)),
        }
    }
    cmp.cmpd("image read data", nt);
    cmp.cmpd("buffer read data", nh);
    cmp.cmpd("coopMatLoad data", ne);
}

/// Rule N: tv's numeric pass against the ISA's bits (accumulator stores, LDS reads of the pool,
/// image stores).
fn numbers(cmp: &mut Cmp, c: &ConvCtx, tv: &[TvEv], isa: &[Event], last: &HashMap<(u32, i64), (u32, u8, Option<Sh>)>) {
    let w = c.wave;
    let lay = c.layout;
    let name = |b: u32| c.names.get(&b).cloned().unwrap_or(format!("binding{b}"));
    let inv_of = |e: &Event| e.wave * w + e.lane.unwrap_or(0);
    let hex = |v: &[u32]| v.iter().map(|x| format!("{x:x}")).collect::<Vec<_>>().join("|");
    // accumulator stores: every element's f32 bits
    let mut na = 0;
    for e in tv.iter().filter(|e| e.k == "cmst") {
        let Agent::Sg(s) = e.agent else { continue };
        let Some(num) = e.j.cands_list("num") else {
            cmp.fail("accumulator values", format!("interval {} sg {s}: cmst without numeric values in tv's log", e.iv));
            continue;
        };
        let (at, st, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("cols").unwrap() as i64);
        let rows = e.j.num("rows").unwrap() as i64;
        if num.len() as i64 != rows * cols || num.iter().any(|c| c.is_empty()) {
            cmp.fail("accumulator values", format!("interval {} sg {s} cmst at {at}: {} numeric values ({rows}x{cols} expected, none empty)", e.iv, num.len()));
            continue;
        }
        let mut bad = Vec::new();
        for (k, want) in num.iter().enumerate() {
            let (r, col) = (k as i64 / cols, k as i64 % cols);
            let byte = acc_byte(lay, at, st, r, col);
            let got: Option<u32> = (0..4)
                .map(|i| last.get(&(e.iv, byte + i)).filter(|x| x.0 / w == s).map(|x| x.1))
                .collect::<Option<Vec<u8>>>()
                .map(|b| u32::from_le_bytes([b[0], b[1], b[2], b[3]]));
            na += 1;
            match got {
                Some(g) if want.contains(&g) => {}
                Some(g) => bad.push(format!("({r},{col}) SPIR-V {} ISA {g:x}", hex(want))),
                // a missing store is a footprint difference, reported there
                None => {}
            }
        }
        if !bad.is_empty() {
            cmp.fail("accumulator values", format!("interval {} sg {s} cmst at {at}: {} elements differ: {}", e.iv, bad.len(), bad.join(", ")));
        }
    }
    cmp.cmpd("accumulator values", na);
    // LDS reads of the pool: the f32 words each invocation reads
    let mut words: HashMap<(u32, u32, i64), u32> = HashMap::new();
    for e in isa {
        if let Ev::LdsRd { addr, data, .. } = &e.ev {
            for (k, ch) in data.chunks(4).enumerate() {
                if ch.len() == 4 {
                    words.insert((e.iv, inv_of(e), *addr as i64 + 4 * k as i64), u32::from_le_bytes([ch[0], ch[1], ch[2], ch[3]]));
                }
            }
        }
    }
    let mut nr = 0;
    for e in tv.iter().filter(|e| e.k == "shld") {
        let Agent::Inv(i) = e.agent else { continue };
        let at = e.j.num("at").unwrap() as i64;
        let Some(num) = e.j.cands_list("num") else {
            cmp.fail("LDS read numbers", format!("interval {} inv {i} sh[{at}]: no numeric values in tv's log", e.iv));
            continue;
        };
        nr += 1;
        if num.len() != 4 || num.iter().any(|c| c.is_empty()) {
            cmp.fail("LDS read numbers", format!("interval {} inv {i} sh[{at}]: {} numeric words (4 expected, none empty)", e.iv, num.len()));
            continue;
        }
        let got: Vec<Option<u32>> = (0..4).map(|k| words.get(&(e.iv, i, lay.byte(at) + 4 * k)).copied()).collect();
        if num.iter().zip(&got).any(|(want, g)| !g.is_some_and(|g| want.contains(&g))) {
            cmp.fail(
                "LDS read numbers",
                format!(
                    "interval {} inv {i} sh[{at}]: SPIR-V [{}], ISA [{}]",
                    e.iv,
                    num.iter().map(|x| hex(x)).collect::<Vec<_>>().join(", "),
                    got.iter().map(|g| g.map(|x| format!("{x:x}")).unwrap_or("not read".into())).collect::<Vec<_>>().join(", ")
                ),
            );
        }
    }
    cmp.cmpd("LDS read numbers", nr);
    // image stores: each channel's f16 bits among tv's permitted values
    let mut ist: HashMap<(u32, u32, String), [u16; 4]> = HashMap::new();
    for e in isa {
        if let Ev::ImSt { b, at, bits, .. } = &e.ev {
            ist.insert((e.iv, inv_of(e), format!("{} {:?}", name(*b), at)), *bits);
        }
    }
    let mut ni = 0;
    for e in tv.iter().filter(|e| e.k == "imst") {
        let Agent::Inv(i) = e.agent else { continue };
        let key = format!("{} {:?}", e.j.str("img").unwrap(), e.j.nums("at").unwrap());
        let Some(num) = e.j.cands_list("num") else {
            cmp.fail("image store values", format!("interval {} inv {i} {key}: no numeric values in tv's log", e.iv));
            continue;
        };
        ni += 1;
        if num.len() != 4 || num.iter().any(|c| c.is_empty()) {
            cmp.fail("image store values", format!("interval {} inv {i} {key}: {} numeric channels (4 expected, none empty)", e.iv, num.len()));
            continue;
        }
        // a missing store is reported by the image-store comparison
        let Some(bits) = ist.get(&(e.iv, i, key.clone())) else { continue };
        let bad: Vec<String> = (0..4)
            .filter(|&l| !num[l].contains(&(bits[l] as u32)))
            .map(|l| format!("channel {l}: SPIR-V permits {}, ISA {:04x}", hex(&num[l]), bits[l]))
            .collect();
        if !bad.is_empty() {
            cmp.fail("image store values", format!("interval {} inv {i} {key}: {}", e.iv, bad.join("; ")));
        }
    }
    cmp.cmpd("image store values", ni);
}

/// Rule P report: UBO dwords the ISA loaded vs the UBO fields tv's log reads.
pub fn params_report(tv: &[TvEv], isa: &[Event], names: &HashMap<u32, String>) -> String {
    let mut t: BTreeSet<String> = BTreeSet::new();
    for e in tv.iter().filter(|e| e.k == "param") {
        let src = e.j.str("src").unwrap_or("?");
        if src == "in_sizes" || src == "out_sizes" {
            t.insert(format!("{src}{:?}", e.j.nums("at").unwrap_or_default()));
        } else {
            t.insert(src.to_string());
        }
    }
    let mut s: BTreeSet<String> = BTreeSet::new();
    for e in isa {
        if let Ev::SmemBuf { b, off, n } = e.ev {
            for d in 0..n {
                s.insert(format!("{}[{}]", names.get(&b).cloned().unwrap_or_default(), off / 4 + d));
            }
        }
    }
    format!("SPIR-V reads {}; ISA loads UBO dwords {}", t.into_iter().collect::<Vec<_>>().join(" "), s.into_iter().collect::<Vec<_>>().join(" "))
}

/// Compare the pack shader over the invocations tv ran (`keep`): per global invocation, the
/// source bytes read, the packed bytes and halves written, and the return.
pub fn compare_pack(tv: &[TvEv], isa: &[(Agent, Event)], label: &dyn Fn(u16) -> Rc<str>, keep: &dyn Fn(i64, i64) -> bool) -> Cmp {
    let mut cmp = Cmp::default();
    let mut reads: BTreeMap<String, (Vec<u32>, Vec<u32>)> = BTreeMap::new();
    // data read: (invocation, source byte of the half) -> label
    // k-th read per (invocation, byte), as in read_data
    let mut rdata: HashMap<String, Vec<String>> = HashMap::new();
    let mut nth: HashMap<String, usize> = HashMap::new();
    let mut ts: BTreeSet<String> = BTreeSet::new();
    let mut is: BTreeSet<String> = BTreeSet::new();
    let mut tret: BTreeSet<Agent> = BTreeSet::new();
    let mut iret: BTreeSet<Agent> = BTreeSet::new();
    let mut ndata = 0;
    for e in tv {
        match e.k.as_str() {
            "bufld" => {
                let at = e.j.num("at").unwrap() as i64;
                for b in bytes_of(2 * at, 2) {
                    reads.entry(format!("{:?} {} byte {b}", e.agent, e.j.str("buf").unwrap())).or_default().0.push(e.iv);
                }
                let d = read_labels(e, 1).unwrap_or_else(|m| {
                    cmp.fail("pack read data", format!("interval {} {:?} at {at}: {m}", e.iv, e.agent));
                    vec![BAD_DATA.to_string()]
                });
                rdata.entry(format!("{:?} byte {}", e.agent, 2 * at)).or_default().push(d[0].clone());
            }
            "bufst" => {
                let at = e.j.num("at").unwrap() as i64;
                let v = e.j.strs("val").unwrap();
                for (h, l) in v.iter().enumerate() {
                    ts.insert(format!("{:?} {} byte {} = {l}", e.agent, e.j.str("buf").unwrap(), 8 * at + 2 * h as i64));
                }
            }
            "ret" => {
                tret.insert(e.agent.clone());
            }
            _ => {}
        }
    }
    for (a, e) in isa {
        let Agent::G(x, y) = a else { continue };
        if !keep(*x, *y) {
            continue;
        }
        match &e.ev {
            Ev::BufLd { off, len, data, .. } => {
                for b in bytes_of(*off as i64, *len as i64) {
                    reads.entry(format!("{a:?} t_weight_src byte {b}")).or_default().1.push(e.iv);
                }
                for (h, ch) in data.chunks(2).enumerate() {
                    let k = format!("{a:?} byte {}", *off as i64 + 2 * h as i64);
                    let got = label(u16::from_le_bytes([ch[0], ch[1]])).to_string();
                    ndata += 1;
                    let n = nth.entry(k.clone()).or_default();
                    *n += 1;
                    match rdata.get(&k).and_then(|v| v.get(*n - 1)) {
                        Some(want) if *want == got => {}
                        want => cmp.fail("pack read data", format!("interval {} {k} read {}: SPIR-V {want:?}, ISA {got}", e.iv, *n - 1)),
                    }
                }
            }
            Ev::BufSt { off, len, val, .. } => {
                for h in 0..(*len / 2) as usize {
                    is.insert(format!("{a:?} t_weight_packed byte {} = {}", *off as i64 + 2 * h as i64, val[h]));
                }
            }
            Ev::Ret => {
                iret.insert(a.clone());
            }
            _ => {}
        }
    }
    reads_h(&mut cmp, "pack reads", reads);
    cmp.cmpd("pack read data", ndata);
    set_diff(&mut cmp, "pack stores", "packed halves written per invocation", &ts, &is);
    set_diff(&mut cmp, "pack returns", "invocations returning", &tret, &iret);
    cmp
}

/// SPIR-V-side facts of one work group from tv's log, for the static checks (statics.rs), as
/// `key value` lines:
/// - `A lo hi`, `B lo hi`: byte hull of the coopMatLoad footprints by use (layout applied);
/// - `accs n`: accumulators stored per subgroup (cmst events of subgroup 0);
/// - `seg PREV NEXT n m`: in the interval between barrier PREV (or START) and NEXT (or END) of
///   subgroup 0 each of the n accumulators gets m MulAdds (terms `A<iv>.` of its `acc` chain);
/// - `chain0 yes|no`: every accumulator chain starts from the zero matrix;
/// - `mul SG ACC STEP AIV ALO AHI BIV BLO BHI`: MulAdd STEP (1-based) of the ACC-th accumulator
///   subgroup SG stores (cmst order) reads the A fragment loaded in interval AIV with byte
///   footprint hull [ALO, AHI), and B likewise (fragment names `A<iv>.<at>` of its `acc` chain);
/// - `accst SG ACC LO HI`: byte hull of that accumulator's coopMatStore.
pub fn tv_facts(tv: &[TvEv], lay: Layout, wave: u32) -> R<Vec<String>> {
    let mut out = vec![format!("lay {} {}", lay.base, lay.stride)];
    // fragment (sg, use, iv, at) -> (stride, byte hull of its elements)
    let mut frag: HashMap<(u32, String, u32, i64), (i64, i64, i64)> = HashMap::new();
    let mut nacc: HashMap<u32, u32> = HashMap::new();
    // the static identity check (statics.rs / paths.rs) knows 16x16 row-major fragments only
    let shape = |e: &TvEv| -> R<()> {
        let (rows, cols, l) = (e.j.num("rows"), e.j.num("cols"), e.j.num("layout"));
        if rows != Some(16) || cols != Some(16) || l != Some(0) {
            return Err(format!("{} of {:?}: rows {rows:?} cols {cols:?} layout {l:?} (16, 16, row-major expected)", e.k, e.agent));
        }
        Ok(())
    };
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("cmld", Agent::Sg(s)) => {
                shape(e)?;
                let (at, st, rows, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("rows").unwrap() as i64, e.j.num("cols").unwrap() as i64);
                let (mut lo, mut hi) = (i64::MAX, i64::MIN);
                for r in 0..rows {
                    for c in 0..cols {
                        let b = lay.byte(at + r * st + c / 8) + 2 * (c % 8);
                        lo = lo.min(b);
                        hi = hi.max(b + 2);
                    }
                }
                frag.insert((*s, e.j.str("use").unwrap().to_string(), e.iv, at), (st, lo, hi));
            }
            ("cmst", Agent::Sg(s)) => {
                shape(e)?;
                let k = nacc.entry(*s).or_default();
                *k += 1;
                let (at, st, rows, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("rows").unwrap() as i64, e.j.num("cols").unwrap() as i64);
                let (mut lo, mut hi) = (i64::MAX, i64::MIN);
                for r in 0..rows {
                    for c in 0..cols {
                        let b = acc_byte(lay, at, st, r, c);
                        lo = lo.min(b);
                        hi = hi.max(b + 4);
                    }
                }
                out.push(format!("accst {s} {k} {at} {st} {lo} {hi}"));
                let acc = e.j.str("acc").unwrap();
                if !acc.starts_with("0+") {
                    return Err(format!("coopMatStore of subgroup {s}: accumulator {acc:?} does not start from 0"));
                }
                for (j, t) in acc.split('+').skip(1).enumerate() {
                    let (a, b) = t.split_once('*').ok_or("acc chain term")?;
                    let parse = |x: &str| -> R<(String, u32, i64)> {
                        let (u, rest) = x.split_at(1);
                        let (iv, at) = rest.split_once('.').ok_or("fragment name")?;
                        Ok((u.to_string(), iv.parse().map_err(|_| "fragment iv")?, at.parse().map_err(|_| "fragment at")?))
                    };
                    let (fa, fb) = (parse(a)?, parse(b)?);
                    let ha = frag.get(&(*s, fa.0.clone(), fa.1, fa.2)).ok_or_else(|| format!("no cmld of {a}"))?;
                    let hb = frag.get(&(*s, fb.0.clone(), fb.1, fb.2)).ok_or_else(|| format!("no cmld of {b}"))?;
                    if fa.0 != "A" || fb.0 != "B" {
                        return Err(format!("accumulator term {t}: A*B expected"));
                    }
                    // step, then per operand: interval, at, stride, byte hull
                    out.push(format!("mul {s} {k} {} {} {} {} {} {} {} {} {} {} {}", j + 1, fa.1, fa.2, ha.0, ha.1, ha.2, fb.1, fb.2, hb.0, hb.1, hb.2));
                }
            }
            _ => {}
        }
    }
    let mut hull: BTreeMap<String, (i64, i64)> = BTreeMap::new();
    let mut accs: Vec<String> = Vec::new();
    let mut bars: Vec<(u32, String)> = Vec::new();
    let mut ret_iv = None;
    for e in tv {
        match (e.k.as_str(), &e.agent) {
            ("cmld", Agent::Sg(_)) => {
                let (at, st, rows, cols) = (e.j.num("at").unwrap() as i64, e.j.num("stride").unwrap() as i64, e.j.num("rows").unwrap() as i64, e.j.num("cols").unwrap() as i64);
                let u = e.j.str("use").unwrap().to_string();
                for r in 0..rows {
                    for c in [0, cols - 1] {
                        let b = lay.byte(at + r * st + c / 8) + 2 * (c % 8);
                        let h = hull.entry(u.clone()).or_insert((i64::MAX, i64::MIN));
                        h.0 = h.0.min(b);
                        h.1 = h.1.max(b + 2);
                    }
                }
            }
            ("cmst", Agent::Sg(0)) => accs.push(e.j.str("acc").unwrap().to_string()),
            ("bar", Agent::Inv(0)) => bars.push((e.iv, e.j.str("b").unwrap().to_string())),
            ("ret", Agent::Inv(0)) => ret_iv = Some(e.iv),
            _ => {}
        }
    }
    let _ = wave;
    for (u, (lo, hi)) in &hull {
        out.push(format!("{u} {lo} {hi}"));
    }
    out.push(format!("accs {}", accs.len()));
    if !accs.is_empty() {
        // the barrier word of the work groups whose accumulators the `mul` / `accst` facts give
        let w: Vec<&str> = bars.iter().map(|b| b.1.as_str()).collect();
        out.push(format!("accword {}", if w.is_empty() { "()".to_string() } else { w.join(",") }));
    }
    if !accs.is_empty() {
        out.push(format!("chain0 {}", if accs.iter().all(|a| a.starts_with("0+")) { "yes" } else { "no" }));
    }
    // per interval: MulAdds per accumulator (must be the same for all accumulators)
    let last = ret_iv.ok_or("no return of invocation 0 in tv's log")?;
    for iv in 0..=last {
        let prev = if iv == 0 { "START".to_string() } else { bars.get(iv as usize - 1).map(|b| b.1.clone()).ok_or("interval without its barrier")? };
        let next = if iv == last { "END".to_string() } else { bars.get(iv as usize).map(|b| b.1.clone()).ok_or("interval without its barrier")? };
        let counts: BTreeSet<usize> = accs.iter().map(|a| a.split('+').filter(|t| t.starts_with(&format!("A{iv}."))).count()).collect();
        if counts.len() > 1 {
            return Err(format!("interval {iv}: accumulators with different MulAdd counts {counts:?}"));
        }
        let m = counts.into_iter().next().unwrap_or(0);
        out.push(format!("seg {prev} {next} {} {m}", if m == 0 { 0 } else { accs.len() }));
    }
    Ok(out)
}

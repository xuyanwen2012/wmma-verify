//! `tv attn` (item 11): the cooperative-matrix attention of `ref/sdpa-*/`, executed from
//! its shipped SPIR-V (pack pass, then prefill) and compared with causal softmax attention.
//! `docs/FINDINGS-item11.md` says what the answers mean.
//!
//! The modules and their parameters come from `tv/attn_variants.txt` (`config.rs`), so another
//! shader with the same bindings can be checked. The value check knows only the definition of the
//! output; tile sizes are used for the dispatch and to choose interesting orders of the scores.
mod bits;
pub mod config;
pub mod dom;
pub mod exec;
pub mod foreign;
pub mod iface;
mod inexact;
mod layout;
pub mod passes;
pub mod special;

use std::collections::HashMap;
use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;

use crate::check::repo_root;
use crate::interp::{Prog, Spec};
use crate::spirv::Module;
use config::{Modules, Replace, SpecVal, Variant};
use dom::{addm, atom, invm, mulm, splitmix, subm, Bad, Dom, Formal, Ieee, Kind, Src, MAX16, P, Q, X};
use exec::{Buf, Exec, Findings, Found, R};

#[derive(Clone, Debug)]
pub struct Case {
    pub name: String,
    pub v: Variant,
    /// Rows, query heads, K/V heads, input_pos, C_max of the caches.
    pub s: usize,
    pub h: usize,
    pub kvh: usize,
    pub pos: usize,
    pub cmax: usize,
    pub align: usize,
    /// Run `Order::Alone` for every row of a tile too.
    pub alone: bool,
}

impl Case {
    pub fn ctx(&self) -> usize {
        self.pos + self.s
    }
    /// The columns of the packed copies (add_sdpa_coopmat_nodes, SdpaCoopmat.cpp:183-185).
    pub fn cap(&self) -> usize {
        self.cmax.next_multiple_of(self.align)
    }
    pub(super) fn kv_of(&self, h: usize) -> usize {
        h * self.kvh / self.h
    }
    /// The orders of `orders` that this case has: `Alone` only for rows of a tile. `ORDERS` stands
    /// for everything, which is also every `Alone` for a case that asks for them.
    fn orders(&self, orders: &[Order]) -> Vec<Order> {
        let mut l: Vec<Order> = orders.iter().copied().filter(|o| !matches!(o, Order::Alone(k) if *k >= self.v.tile_m)).collect();
        if self.alone && orders == ORDERS {
            l.extend((0..self.v.tile_m).map(Order::Alone));
        }
        l
    }
    pub fn show(&self) -> String {
        format!("{} S={} H_q={} H_kv={} input_pos={} C_max={} (capacity {})", self.v.name, self.s, self.h, self.kvh, self.pos, self.cmax, self.cap())
    }
}

/// `name variant S H_q H_kv input_pos C_max [alone] [# note]` per line. Lines of variants that `ms` does not
/// hold are skipped, unless `strict`.
pub fn parse_cases(text: &str, ms: &Modules, strict: bool) -> R<Vec<Case>> {
    let mut out = Vec::new();
    for l in text.lines() {
        let l = l.split('#').next().unwrap().trim();
        if l.is_empty() {
            continue;
        }
        let w: Vec<&str> = l.split_whitespace().collect();
        let alone = w.len() == 8 && w[7] == "alone";
        if w.len() != 7 && !alone {
            return Err(format!("bad case line: {l}"));
        }
        let Some(v) = ms.variants.iter().find(|v| v.name == w[1]).cloned() else {
            if strict {
                return Err(format!("unknown variant {}", w[1]));
            }
            continue;
        };
        let n = |i: usize| w[i].parse::<usize>().map_err(|e| format!("{l}: {e}"));
        let c = Case { name: w[0].into(), v, s: n(2)?, h: n(3)?, kvh: n(4)?, pos: n(5)?, cmax: n(6)?, align: ms.pack_cfg.context_align, alone };
        if c.s == 0 || c.kvh == 0 || c.h == 0 || c.h % c.kvh != 0 {
            return Err(format!("{l}: not a shape sdpa_coopmat_supported lets through"));
        }
        out.push(c);
    }
    Ok(out)
}

/// The orders of the scores a case is executed for. The value of a score is symbolic; only the
/// outcome of comparisons is fixed.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Order {
    /// Score rises with the column: the maximum rises in every block.
    Rising,
    /// Falls with the column: the maximum is column 0 and never rises again.
    Falling,
    /// Even rows rise, odd rows fall.
    SomeRows,
    /// Row r rises in block b when (r + b) % 3 = 0, and the place in the block moves.
    Mixed,
    /// K repeats with the block, so every full block has the same maximum.
    Equal,
    Random,
    /// In block b only the rows r = b mod tile height rise, so a row rises alone in its work group.
    OneRow,
    /// Every row rises in every block, by one column whose place moves: each column of a block is the
    /// only one that holds the new maximum of a row once the blocks are as many as its columns.
    Peaks,
    /// All scores of a row are equal, in the concrete runs also exactly -65504 and 65504.
    Flat,
    /// The rows r = k mod tile height rise in every block after the first, all others never do: row k of
    /// every tile and head rises alone in its work group. Every row sees the first block if input_pos
    /// is at least its width.
    Alone(usize),
}
pub const ORDERS: [Order; 9] =
    [Order::Rising, Order::Falling, Order::SomeRows, Order::Mixed, Order::Equal, Order::Random, Order::OneRow, Order::Peaks, Order::Flat];

impl Order {
    pub fn name(self) -> String {
        let s = match self {
            Order::Alone(k) => return format!("alone-{k}"),
            Order::Rising => "rising",
            Order::Falling => "falling",
            Order::SomeRows => "some-rows",
            Order::Mixed => "mixed",
            Order::Equal => "equal",
            Order::Random => "random",
            Order::OneRow => "one-row",
            Order::Peaks => "peaks",
            Order::Flat => "flat",
        };
        s.into()
    }
    /// `alone-K`, or one of `ORDERS`; `alone`: every row of the largest tile.
    fn parse(n: &str, tile_m: usize) -> R<Vec<Order>> {
        if n == "alone" {
            return Ok((0..tile_m).map(Order::Alone).collect());
        }
        if let Some(k) = n.strip_prefix("alone-").and_then(|k| k.parse().ok()).filter(|k| *k < tile_m) {
            return Ok(vec![Order::Alone(k)]);
        }
        ORDERS.into_iter().find(|o| o.name() == n).map(|o| vec![o]).ok_or(format!("unknown order {n}"))
    }
    /// The shifts of `numeric`: which rows lie at the ends of fp16 changes with the order. `Flat` has
    /// every choice; the row that rises alone stays in the middle, where its steps are not rounded.
    fn shifts(self) -> Vec<usize> {
        match self {
            Order::Flat => vec![0, 1, 2],
            Order::Alone(k) => vec![(3 - k % 3) % 3],
            _ => vec![ORDERS.iter().position(|o| *o == self).unwrap() % 3],
        }
    }
    /// The score as a real number: orders the symbolic scores, and is the score of the concrete
    /// run. Distinct within a row except for `Equal` and `Flat`, where equal scores are the same
    /// expression. `m`, `n`: rows and columns of a tile.
    pub fn score(self, h: usize, r: usize, c: usize, (m, n): (usize, usize)) -> f64 {
        let up = c as f64 / 64.0;
        // Rises in the blocks b with up(b), falls slowly in the others; j: place inside the block.
        let steps = |up: &dyn Fn(usize) -> bool| {
            let (b, f) = (c / n, ((c * 7 + r * 5 + h) % n) as f64 / n as f64);
            let ups = (0..=b).filter(|&b| up(b)).count() as f64;
            if up(b) { ups + f / 2.0 } else { -f - b as f64 / 64.0 / n as f64 }
        };
        match self {
            Order::Rising => up,
            Order::Falling => -up,
            Order::SomeRows => if r % 2 == 0 { up } else { -up },
            Order::Mixed => steps(&|b| (r + b) % 3 == 0),
            Order::OneRow => steps(&|b| (b + h) % m == r % m),
            Order::Alone(k) => steps(&|b| b > 0 && r % m == k),
            Order::Peaks => {
                let (b, j) = (c / n, c % n);
                b as f64 + if j == (b + r * 5 + h) % n { 0.0 } else { -1.5 + j as f64 / (4 * n) as f64 }
            }
            Order::Flat => 0.0,
            Order::Equal => -((c % n) as f64) / 64.0,
            Order::Random => {
                let x = splitmix((h * 1_000_003 + r) as u64 ^ ((c as u64) << 32)) % 1024;
                x as f64 / 256.0 + c as f64 * 1e-7
            }
        }
    }
    fn k_col(self, c: usize, n: usize) -> usize {
        match self {
            Order::Equal => c % n,
            Order::Flat => 0,
            _ => c,
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
pub enum Verdict {
    Accept,
    Reject(String),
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

/// The first four are the points of the item. `numeric` is a set of concrete runs, so its ACCEPT
/// says only that these runs agree with the reference.
pub const POINTS: [&str; 5] = ["races", "bounds", "coverage", "value", "numeric"];

/// The specialization constants: raw words by SpecId, and the ids that hold the scale.
pub(super) fn spec_ids(xs: &[(u32, SpecVal)], c: &Case, local: [u32; 3]) -> (Spec, Vec<u32>) {
    let (mut m, mut scale) = (Spec::new(), Vec::new());
    for &(id, v) in xs {
        let x = match v {
            SpecVal::LocalX => local[0],
            SpecVal::LocalY => local[1],
            SpecVal::LocalZ => local[2],
            SpecVal::QRowStride => (c.h * c.v.head_dim) as u32,
            SpecVal::Capacity => c.cap() as u32,
            SpecVal::Raw(x) => x,
            SpecVal::Scale => {
                scale.push(id);
                continue;
            }
        };
        m.insert(id, x);
    }
    (m, scale)
}

/// What is dispatched: both passes for a case with given inputs, in any domain.
/// `only`: restrict prefill to these (tile, head) work groups.
pub struct Run<F> {
    pub out: Buf<F>,
    pub find: Findings,
    pub cov_pack: Vec<bool>,
    pub cov_prefill: Vec<bool>,
    pub wgs: u64,
    pub barriers: u64,
}

pub struct Inputs<F> {
    pub q: Vec<F>,
    /// The caches, `[C_max][H_kv][D]`; columns past the context are what the caller puts there.
    pub k: Vec<F>,
    pub v: Vec<F>,
    pub scale: F,
}

pub fn run_case<D: Dom>(ms: &Modules, c: &Case, d: &mut D, inp: Inputs<D::F>, only: Option<&[(usize, usize)]>) -> (Findings, Result<Run<D::F>, String>) {
    let mut find = Findings::default();
    let r = run_inner(ms, c, d, inp, only, &mut find);
    (find, r)
}

fn run_inner<D: Dom>(ms: &Modules, c: &Case, d: &mut D, inp: Inputs<D::F>, only: Option<&[(usize, usize)]>, find: &mut Findings) -> R<Run<D::F>> {
    let (cap, ctx, v) = (c.cap(), c.ctx(), &c.v);
    let packed = cap * c.kvh * v.head_dim;
    let u = |x: usize| x as u32;
    let q_sizes = vec![u(v.head_dim), u(c.h), u(c.s), 1];
    let kv_sizes = vec![u(v.head_dim), u(c.kvh), u(c.cmax), 1];
    let stale = d.bad(Bad::Stale);

    // pick_pack_gwg (SdpaCoopmat.cpp:112-133): local size 8 x 8 x 1, one invocation per 4 x 4.
    // The host's local size decides the number of work groups; what a work group is, the module says.
    let l = ms.pack_cfg.local;
    let grid = [ctx.div_ceil(v.tile_n) * v.tile_n / 4, v.head_dim / 4, c.kvh];
    let (sp, scale) = spec_ids(&ms.pack_cfg.spec, c, l);
    let p = Prog::new(&ms.pack, &sp)?;
    let mut e = Exec::new(&p, d, &scale, inp.scale, None, iface::Rules::HOST)?;
    e.bufs.insert(0, Buf::output("t_kt", packed, stale));
    e.bufs.insert(1, Buf::output("t_vt", packed, stale));
    e.bufs.insert(2, Buf::input("t_k", inp.k));
    e.bufs.insert(3, Buf::input("t_v", inp.v));
    e.ubos.insert(4, q_sizes.clone());
    e.ubos.insert(5, kv_sizes.clone());
    e.ubos.insert(6, vec![u(c.pos)]);
    let mut wgs = 0;
    let mut res = Ok(());
    'pack: for z in 0..u(grid[2]).div_ceil(l[2]) {
        for y in 0..u(grid[1]).div_ceil(l[1]) {
            for x in 0..u(grid[0]).div_ceil(l[0]) {
                wgs += 1;
                res = e.run_wg([x, y, z]);
                if res.is_err() {
                    break 'pack;
                }
            }
        }
    }
    let (mut kt, mut vt) = (e.bufs.remove(&0).unwrap(), e.bufs.remove(&1).unwrap());
    let cov_pack = e.cov;
    merge(find, e.find, "pack: ");
    res.map_err(|e| format!("pack: {e}"))?;
    for b in [&mut kt, &mut vt] {
        (b.writes, b.by, b.input) = (0, vec![0; packed], true);
    }

    // pick_prefill_gwg (SdpaCoopmat.cpp:89-108): one work group per tile of rows and head.
    let l = v.local;
    let m = ms.prefill.get(&v.name).ok_or("no module for this variant")?;
    let (sp, scale) = spec_ids(&v.spec, c, l);
    let p = Prog::new(m, &sp)?;
    let mut e = Exec::new(&p, d, &scale, inp.scale, Some(v.subgroup), v.rules)?;
    let bad = e.d.bad(Bad::Unwritten);
    e.bufs.insert(0, Buf::output("t_output", c.s * c.h * v.head_dim, bad));
    e.bufs.insert(1, Buf::input("t_q", inp.q));
    e.bufs.insert(2, kt);
    e.bufs.insert(3, vt);
    e.ubos.insert(4, q_sizes);
    e.ubos.insert(5, kv_sizes);
    e.ubos.insert(6, vec![u(c.pos)]);
    let mut res = Ok(());
    'prefill: for h in 0..c.h {
        for y in 0..c.s.div_ceil(v.tile_m) {
            if only.is_some_and(|o| !o.contains(&(y, h))) {
                continue;
            }
            wgs += 1;
            res = e.run_wg([0, u(y), u(h)]);
            if res.is_err() {
                break 'prefill;
            }
        }
    }
    let out = e.bufs.remove(&0).unwrap();
    let (cov_prefill, barriers) = (e.cov, e.barriers);
    merge(find, e.find, "prefill: ");
    res.map_err(|e| format!("prefill: {e}"))?;
    Ok(Run { out, find: find.clone(), cov_pack, cov_prefill, wgs, barriers })
}

fn merge(a: &mut Findings, b: Findings, pre: &str) {
    let m = |x: &mut Found, y: Found| {
        if x.first.is_none() {
            x.first = y.first.map(|s| format!("{pre}{s}"));
            x.open |= y.open;
        }
        x.n += y.n;
    };
    m(&mut a.race, b.race);
    m(&mut a.bounds, b.bounds);
    m(&mut a.cover, b.cover);
    m(&mut a.race_unknown, b.race_unknown);
}

/// The specification at the random point: scores and output.
struct Wanted {
    /// Q K^T and scale Q K^T, `[h][s][c]`, all columns of the context.
    dot: Vec<u64>,
    score: Vec<u64>,
    /// Sum of exp(score) over the visible columns, `[h][s]`.
    den: Vec<u64>,
    out: Vec<u64>,
}

const T_Q: u64 = 1;
const T_K: u64 = 2;
const T_V: u64 = 3;
const T_SCALE: u64 = 4;

fn spec_of(c: &Case, f: &Formal, i: &Inputs<X>) -> Wanted {
    let (d, ctx) = (c.v.head_dim, c.ctx());
    let mut sp = Wanted { dot: vec![0; c.h * c.s * ctx], score: vec![0; c.h * c.s * ctx], den: vec![0; c.h * c.s], out: vec![0; c.s * c.h * d] };
    for h in 0..c.h {
        for s in 0..c.s {
            let (mut num, mut den) = (vec![0u64; d], 0u64);
            let q = &i.q[(s * c.h + h) * d..][..d];
            for col in 0..ctx {
                let at = (col * c.kvh + c.kv_of(h)) * d;
                let t = q.iter().zip(&i.k[at..at + d]).fold(0, |t, (x, y)| addm(t, mulm(x.a, y.a, Q), Q));
                let a = mulm(t, i.scale.a, Q);
                sp.dot[(h * c.s + s) * ctx + col] = t;
                sp.score[(h * c.s + s) * ctx + col] = a;
                if col <= c.pos + s {
                    let e = f.gpow(a);
                    den = addm(den, e, P);
                    for (n, v) in num.iter_mut().zip(&i.v[at..at + d]) {
                        *n = addm(*n, mulm(e, v.b, P), P);
                    }
                }
            }
            sp.den[h * c.s + s] = den;
            let inv = invm(den, P);
            for (k, n) in num.iter().enumerate() {
                sp.out[(s * c.h + h) * d + k] = mulm(*n, inv, P);
            }
        }
    }
    sp
}

fn formal_inputs(c: &Case, o: Order, seed: u64, f: &Formal) -> Inputs<X> {
    let d = c.v.head_dim;
    let stale = f.bad(Bad::Stale);
    let cache = |t: u64, rep: bool| -> Vec<X> {
        (0..c.cmax * c.kvh * d)
            .map(|i| {
                let col = i / (c.kvh * d);
                if col >= c.ctx() {
                    return stale;
                }
                let col2 = if rep { o.k_col(col, c.v.tile_n) } else { col };
                atom(seed, t, (i - (col - col2) * c.kvh * d) as u64)
            })
            .collect()
    };
    Inputs {
        q: (0..c.s * c.h * d).map(|i| atom(seed, T_Q, i as u64)).collect(),
        k: cache(T_K, true),
        v: cache(T_V, false),
        scale: atom(seed, T_SCALE, 0),
    }
}

/// Result of one case over all orders.
pub struct Outcome {
    pub verdicts: [Verdict; 5],
    pub cov_pack: Vec<bool>,
    pub cov_prefill: Vec<bool>,
    pub wgs: u64,
    pub barriers: u64,
    /// Output elements compared, over all orders.
    pub compared: u64,
}

/// First REJECT, else first UNKNOWN, else ACCEPT.
fn worse(a: &mut Verdict, b: Verdict) {
    let rank = |v: &Verdict| match v {
        Verdict::Accept => 0,
        Verdict::Unknown(_) => 1,
        Verdict::Reject(_) => 2,
    };
    if rank(&b) > rank(a) {
        *a = b;
    }
}

fn blank_outcome() -> Outcome {
    Outcome {
        verdicts: std::array::from_fn(|_| Verdict::Accept),
        cov_pack: Vec::new(), cov_prefill: Vec::new(), wgs: 0, barriers: 0, compared: 0,
    }
}

impl Outcome {
    fn join(&mut self, b: Outcome) {
        for (x, y) in self.verdicts.iter_mut().zip(b.verdicts) {
            worse(x, y);
        }
        for (x, y) in [(&mut self.cov_pack, b.cov_pack), (&mut self.cov_prefill, b.cov_prefill)] {
            if x.is_empty() {
                *x = y;
            } else {
                x.iter_mut().zip(&y).for_each(|(x, y)| *x |= y);
            }
        }
        self.wgs += b.wgs;
        self.barriers += b.barriers;
        self.compared += b.compared;
    }
}

pub fn check_case(ms: &Modules, c: &Case, orders: &[Order], seed: u64) -> Outcome {
    check_all(ms, std::slice::from_ref(c), orders, seed, 1).pop().unwrap()
}

fn check_order(ms: &Modules, c: &Case, ord: Order, seed: u64, o: &mut Outcome) -> [Verdict; 5] {
    let mut f = Formal::new();
    let inp = formal_inputs(c, ord, seed, &f);
    // Columns past C_max have no K: the specification is not defined for such a step.
    let defined = c.ctx() <= c.cmax;
    let sp = if defined { Some(spec_of(c, &f, &inp)) } else { None };
    if let Some(sp) = &sp {
        // The order of the scores and, for scale > 0, of the products before scaling. Only the order
        // inside a row is given; what does not follow from it leaves the value undecided (`dom.rs`).
        // A masked score has no place: the output must not depend on it, also not as a reference.
        for (row, (a, t)) in sp.score.chunks(c.ctx()).zip(sp.dot.chunks(c.ctx())).enumerate() {
            for (col, (a, t)) in a.iter().zip(t).take(c.pos + row % c.s + 1).enumerate() {
                let r = ord.score(row / c.s, row % c.s, col, c.v.tile());
                f.rank.insert(*t, (r, Src::Dot(row as u32)));
                f.rank.insert(*a, (r, Src::Score(row as u32)));
            }
        }
        f.inputs.extend([&inp.q, &inp.k, &inp.v].into_iter().flatten().filter(|x| x.has_a()).map(|x| x.a));
        f.outs.extend(&sp.out);
        for (row, den) in sp.den.iter().enumerate() {
            let s = row % c.s;
            let at = |col: usize| ord.score(row / c.s, s, col, c.v.tile());
            let top = (0..=c.pos + s).max_by(|&i, &j| at(i).total_cmp(&at(j))).unwrap();
            let neg = subm(0, sp.score[row * c.ctx() + top], Q);
            f.ge1.insert(mulm(*den, f.gpow(neg), P));
        }
    }
    let (find, r) = run_case(ms, c, &mut f, inp, None);
    let tag = |s: &str| format!("order {}: {s}", ord.name());
    // After a comparison with an arbitrary outcome (`Formal::cmp`), what is found or not found is no
    // verdict: the inputs that take this path may not exist, and others take another one. Only the
    // concrete runs below can then reject.
    let open = f.undecided > 0;
    let first = f.why.clone().unwrap_or_default();
    let found = |open: bool, m: &str| if open {
        Verdict::Unknown(tag(&format!("only on a path chosen by a comparison that the order of the scores does not decide ({first}): {m}")))
    } else {
        Verdict::Reject(tag(m))
    };
    let of = |x: &Found| match &x.first {
        Some(m) => found(x.open, &format!("{m}{}", if x.n > 1 { format!(" (and {} more)", x.n - 1) } else { String::new() })),
        None if open => Verdict::Unknown(tag(&format!("the path depends on {} comparisons that the order of the scores does not decide, the first: {first}", f.undecided))),
        None => Verdict::Accept,
    };
    let mut v = [of(&find.race), of(&find.bounds), of(&find.cover), Verdict::Accept, Verdict::Accept];
    let weak = find.race_unknown.first.as_ref();
    if let Some(m) = weak {
        worse(&mut v[0], Verdict::Unknown(tag(&format!("ordered only by a barrier without memory semantics and separate memory barriers: {m}"))));
    }
    let run = match r {
        Ok(r) => Some(r),
        Err(e) => {
            for x in v.iter_mut() {
                worse(x, Verdict::Unknown(tag(&format!("execution stopped: {e}"))));
            }
            if !open {
                return v;
            }
            None
        }
    };
    if let Some(run) = &run {
        (o.cov_pack, o.cov_prefill) = (run.cov_pack.clone(), run.cov_prefill.clone());
        o.wgs += run.wgs;
        o.barriers += run.barriers;
        // Coverage of the output: writes outside are bounds findings, second writes are in `find`.
        if let Some(m) = never_written(c, &run.out) {
            worse(&mut v[2], found(open, &m));
        }
        if find.bounds.first.as_ref().is_some_and(|m| m.contains("write of t_output")) {
            worse(&mut v[2], found(find.bounds.open, "something outside the output is written, see bounds"));
        }
        match &sp {
            Some(sp) => {
                o.compared += run.out.by.iter().filter(|x| **x != 0).count() as u64;
                v[3] = value(ms, c, ord, &f, sp, &run.out);
            }
            None => v[3] = Verdict::Unknown(tag("input_pos + S > C_max: the caches hold no K and V for the last rows")),
        }
    }
    if v[..3].iter().any(|x| matches!(x, Verdict::Reject(_))) || weak.is_some() {
        v[4] = Verdict::Unknown(tag("not run, because an earlier point is not ACCEPT"));
    } else {
        v[4] = Verdict::Accept;
        for (k, large) in ord.shifts().into_iter().flat_map(|k| [(k, false), (k, true)]) {
            for (x, y) in v.iter_mut().zip(numeric(ms, c, ord, k, large)) {
                worse(x, y);
            }
        }
    }
    // A race makes everything after it undefined; what was found stays, nothing is accepted.
    if weak.is_some() || matches!(v[0], Verdict::Reject(_)) {
        for x in &mut v[1..] {
            worse(x, Verdict::Unknown(tag("not decided, because races is not ACCEPT")));
        }
    }
    if v[1] != Verdict::Accept {
        worse(&mut v[3], Verdict::Unknown(tag("not decided, because bounds is not ACCEPT")));
    }
    v
}

/// (row, head, d) of an output element.
fn place(c: &Case, i: usize) -> (usize, usize, usize) {
    let (d, h) = (c.v.head_dim, c.h);
    (i / (d * h), i / d % h, i % d)
}

fn never_written<F>(c: &Case, out: &Buf<F>) -> Option<String> {
    let i = out.by.iter().position(|x| *x == 0)?;
    let (s, h, d) = place(c, i);
    Some(format!("output [s={s}][h={h}][d={d}] is never written ({} elements missing)", out.by.iter().filter(|x| **x == 0).count()))
}

/// The output of the formal run against the specification. A difference is a REJECT if nothing
/// undecided went into it, or if the concrete run shows it.
fn value(ms: &Modules, c: &Case, ord: Order, f: &Formal, sp: &Wanted, out: &Buf<X>) -> Verdict {
    let tag = |s: &str| format!("order {}: {s}", ord.name());
    // elements that differ, elements made with an undecided step
    let (mut differ, mut open) = (Vec::new(), Vec::new());
    let mut unclear: Option<String> = None;
    for (i, x) in out.data.iter().enumerate() {
        if out.by[i] == 0 {
            unclear.get_or_insert("part of the output is never written".into());
            continue;
        }
        match x.kind() {
            Kind::Fin if x.b == sp.out[i] => {}
            // Converted to fp16 last, and not known to fit: if it fits, it is another number than the
            // specification says; if not, it is inf, and the specification is finite.
            Kind::Bad(Bad::Range) if x.converted().is_some_and(|b| b != sp.out[i]) => differ.push(i),
            Kind::Bad(Bad::Range | Bad::Order) => open.push(i),
            Kind::Fin | Kind::NegInf | Kind::PosInf | Kind::Nan | Kind::NonFin | Kind::Bad(Bad::Stale) => differ.push(i),
            Kind::Bad(w) => {
                unclear.get_or_insert(format!("output [s, h, d] = {:?} is not a number of the exact domain: {w:?}", place(c, i)));
            }
        }
    }
    let show = |i: usize| {
        let (s, h, d) = place(c, i);
        format!("output [s={s}][h={h}][d={d}]")
    };
    let what = |i: usize| match out.data[i].kind() {
        Kind::Fin | Kind::Bad(Bad::Range | Bad::Order) => "another expression than sum exp(s_c) V[c] / sum exp(s_c)".to_string(),
        Kind::Bad(_) => "a value that depends on cache contents past the context".to_string(),
        Kind::NonFin => "inf or NaN".to_string(),
        k => format!("{k:?}"),
    };
    let group = |i: usize| (place(c, i).0 / c.v.tile_m, place(c, i).1);
    if f.undecided == 0 {
        if let Some(&i) = differ.first() {
            let w = witness(ms, c, ord, group(i), &differ).unwrap_or("the concrete run does not show it".into());
            return Verdict::Reject(tag(&format!("{} is {} ({} elements differ); {w}", show(i), what(i), differ.len())));
        }
    }
    let reason = if f.undecided > 0 {
        Some(format!("{} comparisons that the order of the scores does not decide, the first: {}", f.undecided, f.why.as_deref().unwrap_or("?")))
    } else {
        open.first().map(|&i| match out.data[i].kind() {
            Kind::Bad(Bad::Order) => format!("{} is made from the larger of two values whose order is not known ({} elements), the first: {}", show(i), open.len(), f.why.as_deref().unwrap_or("?")),
            _ => format!("{} is made from a number converted to fp16 that is not known to fit ({} elements)", show(i), open.len()),
        })
    };
    if let Some(r) = reason {
        open.extend(differ);
        open.sort_unstable();
        if let Some(w) = open.first().and_then(|&i| witness(ms, c, ord, group(i), &open)) {
            return Verdict::Reject(tag(&format!("not decided in exact arithmetic ({r}), but wrong in the {w}")));
        }
        return Verdict::Unknown(tag(&r));
    }
    unclear.map_or(Verdict::Accept, |u| Verdict::Unknown(tag(&u)))
}

/// Largest error a concrete run accepts; V is an integer in -8..8. Rounding stays below 0.02.
pub const NUMERIC_TOL: f64 = 0.05;
/// The same for V in -60000..60000: as large relative to V.
pub const LARGE_TOL: f64 = NUMERIC_TOL / 8.0 * LARGE_V;
const LARGE_V: f64 = 60000.0;

/// The whole case on concrete numbers (`Ieee`) with a wide spread of scores, 16 times
/// `Order::score`: Q[s][h][d] = 2 if d = s mod tile height, K = 16 score(d, c), scale = 1/2. The rows
/// with (d + shift) mod 3 = 1 are moved to the low end and those with 2 to the high end of fp16 (steps
/// of 32 there); over the orders every row lies at both ends.
/// `large`: V is 51808 to 60000 for even d and the negative of that for odd d, so two columns of about
/// the same score already have a sum above fp16, while the output, their average, is inside it.
/// Shows what exact arithmetic cannot: e above 1, overflow of fp16, a reference far from the scores.
/// Races, bounds and coverage findings of the run are counterexamples too, first in the result. A step
/// past the end of the caches has no output to compare with, so it is run for those findings only.
fn numeric(ms: &Modules, c: &Case, ord: Order, shift: usize, large: bool) -> [Verdict; 5] {
    let mut v = blank_outcome().verdicts;
    let mut i = concrete_inputs(c, ord, (0, 0));
    if large {
        // integers k = -8..8 to 55904 + 512 k, which are fp16 numbers
        for (k, x) in i.v.iter_mut().enumerate() {
            *x = (55904.0 + 512.0 * *x) * if k % c.v.head_dim % 2 == 0 { 1.0 } else { -1.0 };
        }
    }
    let (w, m) = (c.v.head_dim, c.v.tile_m.min(c.v.head_dim));
    i.q.iter_mut().for_each(|x| *x *= 2.0);
    for d in 0..m {
        let x: Vec<f64> = (0..c.ctx().min(c.cmax)).map(|col| 16.0 * ord.score(0, d, col, c.v.tile())).collect();
        let lo = x.iter().copied().fold(f64::INFINITY, f64::min);
        let hi = x.iter().copied().fold(f64::NEG_INFINITY, f64::max);
        for (col, x) in x.iter().enumerate() {
            let y = match (d + shift) % 3 {
                0 => *x,
                1 => -MAX16 + (x - lo),
                _ => MAX16 - (hi - x),
            };
            for kv in 0..c.kvh {
                i.k[(col * c.kvh + kv) * w + d] = dom::round16(y as f32);
            }
        }
    }
    let (find, r) = run_case(ms, c, &mut Ieee, copy(&i), None);
    let inputs = format!(
        "order {}: concrete run (Q = 2 x unit rows, scale 1/2, K = 16 score_{}(r, c) with r = row mod {}, moved to -65504 for (r + {shift}) mod 3 = 1 and to 65504 for 2, V {})",
        ord.name(), ord.name(), c.v.tile_m, if large { "between 51808 and 60000 in magnitude" } else { "integers" }
    );
    for (x, y) in v.iter_mut().zip([&find.race, &find.bounds, &find.cover]) {
        if let Some(m) = &y.first {
            *x = Verdict::Reject(format!("{inputs}: {m}"));
        }
    }
    let r = match r {
        Ok(r) => r,
        Err(e) => {
            v[4] = Verdict::Unknown(format!("{inputs}: {e}"));
            return v;
        }
    };
    if let Some(m) = never_written(c, &r.out) {
        worse(&mut v[2], Verdict::Reject(format!("{inputs}: {m}")));
    }
    if v[..3].iter().any(|x| *x != Verdict::Accept) {
        v[4] = Verdict::Unknown(format!("{inputs}: not compared, because an earlier point is not ACCEPT"));
        return v;
    }
    if c.ctx() > c.cmax {
        v[4] = Verdict::Unknown(format!("order {}: not compared, input_pos + S > C_max", ord.name()));
        return v;
    }
    let dd = c.v.head_dim;
    let mut worst = (0.0, 0, 0.0, 0.0);
    for s in 0..c.s {
        for h in 0..c.h {
            for (d, want) in reference_row(c, &i, s, h).into_iter().enumerate() {
                let k = (s * c.h + h) * dd + d;
                let got = r.out.data[k] as f64;
                let e = if got.is_finite() { (got - want).abs() } else { f64::INFINITY };
                if e > worst.0 {
                    worst = (e, k, got, want);
                }
            }
        }
    }
    if worst.0 <= if large { LARGE_TOL } else { NUMERIC_TOL } {
        return v;
    }
    let (s, h, d) = place(c, worst.1);
    v[4] = Verdict::Reject(format!("{inputs}: [s={s}][h={h}][d={d}] = {:.5}, expected {:.5}", worst.2, worst.3));
    v
}

/// Reference in fp64: output row (s, h).
pub fn reference_row(c: &Case, i: &Inputs<f32>, s: usize, h: usize) -> Vec<f64> {
    let dd = c.v.head_dim;
    let q = &i.q[(s * c.h + h) * dd..][..dd];
    let at = |col: usize| (col * c.kvh + c.kv_of(h)) * dd;
    let score: Vec<f64> = (0..=c.pos + s)
        .map(|col| i.scale as f64 * q.iter().zip(&i.k[at(col)..]).map(|(x, y)| *x as f64 * *y as f64).sum::<f64>())
        .collect();
    let m = score.iter().cloned().fold(f64::NEG_INFINITY, f64::max);
    let (mut num, mut den) = (vec![0.0; dd], 0.0);
    for (col, x) in score.iter().enumerate() {
        let e = (x - m).exp();
        den += e;
        for (n, v) in num.iter_mut().zip(&i.v[at(col)..]) {
            *n += e * *v as f64;
        }
    }
    num.iter().map(|n| n / den).collect()
}

/// Concrete inputs whose scores are `Order::score` for one work group (tile, head):
/// Q[s][h][d] = 1 if d = s mod tile height, K[c][kv][d] = 2 score(row d, c), scale = 1/2,
/// V[c][kv][d] an integer in -8..8.
pub fn concrete_inputs(c: &Case, ord: Order, (tile, h): (usize, usize)) -> Inputs<f32> {
    let dd = c.v.head_dim;
    // rows that have a unit row of Q of their own
    let m = c.v.tile_m.min(dd);
    let mut k = Vec::with_capacity(c.cmax * c.kvh * dd);
    let mut v = Vec::with_capacity(c.cmax * c.kvh * dd);
    for i in 0..c.cmax * c.kvh * dd {
        let (col, d) = (i / (c.kvh * dd), i % dd);
        let stale = col >= c.ctx();
        k.push(if stale { f32::NAN } else if d < m { dom::round16(2.0 * ord.score(h, tile * c.v.tile_m + d, col, c.v.tile()) as f32) } else { 0.0 });
        v.push(if stale { f32::NAN } else { (splitmix(i as u64) % 17) as f32 - 8.0 });
    }
    let q = (0..c.s * c.h * dd).map(|i| if i % dd == i / (c.h * dd) % c.v.tile_m % m { 1.0 } else { 0.0 }).collect();
    Inputs { q, k, v, scale: 0.5 }
}

fn copy(i: &Inputs<f32>) -> Inputs<f32> {
    Inputs { q: i.q.clone(), k: i.k.clone(), v: i.v.clone(), scale: i.scale }
}

/// Run the work group of a wrong element on concrete numbers and show the largest difference, if it is
/// more than rounding.
fn witness(ms: &Modules, c: &Case, ord: Order, wg: (usize, usize), differ: &[usize]) -> Option<String> {
    let i = concrete_inputs(c, ord, wg);
    let (_, r) = run_case(ms, c, &mut Ieee, copy(&i), Some(&[wg]));
    let r = r.ok()?;
    let (dd, h) = (c.v.head_dim, c.h);
    let mut best: Option<(f64, usize, f64, f64)> = None;
    for &k in differ {
        let (s, hh, d) = (k / (dd * h), k / dd % h, k % dd);
        if (s / c.v.tile_m, hh) != wg {
            continue;
        }
        let (got, want) = (r.out.data[k] as f64, reference_row(c, &i, s, hh)[d]);
        let e = if got.is_nan() { f64::INFINITY } else { (got - want).abs() };
        if best.is_none_or(|b| e > b.0) {
            best = Some((e, k, got, want));
        }
    }
    let (e, k, got, want) = best?;
    let (s, hh, d) = place(c, k);
    (e > NUMERIC_TOL).then(|| format!("concrete run (Q = unit rows, scale 1/2, K = 2 score_{}(row, c), V integers): [s={s}][h={hh}][d={d}] = {got:.5}, expected {want:.5}", ord.name()))
}

/// Run every (case, order) pair on at most `jobs` threads, the largest first. The result does not
/// depend on the schedule.
pub fn check_all(ms: &Modules, cases: &[Case], orders: &[Order], seed: u64, jobs: usize) -> Vec<Outcome> {
    let orders: Vec<Vec<Order>> = cases.iter().map(|c| c.orders(orders)).collect();
    let mut work: Vec<(usize, usize)> = (0..cases.len()).flat_map(|i| (0..orders[i].len()).map(move |k| (i, k))).collect();
    work.sort_by_key(|&(i, _)| std::cmp::Reverse(cases[i].s * cases[i].ctx() * cases[i].h));
    let next = AtomicUsize::new(0);
    let done: Mutex<Vec<(usize, usize, Outcome)>> = Mutex::new(Vec::new());
    std::thread::scope(|t| {
        for _ in 0..jobs {
            t.spawn(|| loop {
                let Some(&(i, k)) = work.get(next.fetch_add(1, Ordering::Relaxed)) else { return };
                let mut o = blank_outcome();
                o.verdicts = check_order(ms, &cases[i], orders[i][k], seed, &mut o);
                done.lock().unwrap().push((i, k, o));
            });
        }
    });
    let mut v = done.into_inner().unwrap();
    v.sort_by_key(|x| (x.0, x.1));
    let mut out: Vec<Outcome> = cases.iter().map(|_| blank_outcome()).collect();
    for (i, _, o) in v {
        out[i].join(o);
    }
    out
}

/// Instructions no case executed, per module.
fn uncovered(name: &str, m: &Module, cov: &[bool]) -> String {
    let start = m.insts.iter().position(|i| i.op == crate::spirv::op::FUNCTION).unwrap_or(0);
    let miss: Vec<String> = (start..m.insts.len())
        .filter(|&k| !cov.get(k).copied().unwrap_or(false) && m.insts[k].op != crate::spirv::op::FUNCTION_END)
        .map(|k| format!("{}@{}", crate::spirv::op_name(m.insts[k].op).unwrap_or("?"), m.insts[k].word))
        .collect();
    format!("{name}: {} of {} instructions of main executed; not executed: {}\n", m.insts.len() - 1 - start - miss.len(), m.insts.len() - 1 - start, if miss.is_empty() { "none".into() } else { miss.join(" ") })
}

fn arg<'a>(a: &'a [String], k: &str) -> Option<&'a str> {
    a.iter().position(|x| x == k).and_then(|i| a.get(i + 1)).map(|s| s.as_str())
}

pub const USAGE: &str = "tv attn [--shape \"VARIANT S H_q H_kv input_pos C_max\" | --shapes FILE] [--only NAME[,NAME..]] [--orders NAME[,NAME..]] [--seed N] [--jobs N] [--out FILE]
        [--variants FILE] [--variant \"prefill NAME spv=.. head_dim=.. tile_m=.. tile_n=.. subgroup=.. spec=..\"] [--prefill NAME=FILE.spv] [--pack FILE.spv]
tv attn --special [--out FILE]
tv attn --kernel FILE.spv ...: a prefill shader that ExecuTorch does not know, see tv/src/attn/foreign.rs
Default modules: tv/attn_variants.txt (format there); --variant replaces its prefill lines; --prefill and --pack replace only the file of a module.";

/// Exit code: 0 all ACCEPT, 1 a REJECT, 3 no REJECT but an UNKNOWN, 2 usage.
pub fn main(a: &[String]) -> i32 {
    if a.iter().any(|x| x == "--passes") {
        return passes::main(&a[1..]);
    }
    if a.iter().any(|x| x == "--kernel") {
        return foreign::main(&a[1..]);
    }
    match cli(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("error: {e}\nusage: {USAGE}");
            2
        }
    }
}

/// Options with a value. An argument the tool does not know is an error: ignoring it would give the
/// verdict of another module or shape than the one asked for.
const OPTIONS: [&str; 11] =
    ["--shape", "--shapes", "--only", "--orders", "--seed", "--jobs", "--out", "--variants", "--variant", "--prefill", "--pack"];

fn known_args(a: &[String]) -> R<()> {
    let (mut k, mut seen) = (0, Vec::new());
    while k < a.len() {
        let x = a[k].as_str();
        if seen.contains(&x) {
            return Err(format!("{x} is given twice"));
        }
        seen.push(x);
        k += match x {
            "--special" => 1,
            _ if OPTIONS.contains(&x) && k + 1 < a.len() => 2,
            _ => return Err(format!("argument {x} is unknown or has no value")),
        };
    }
    Ok(())
}

/// `a`: "attn" and its arguments.
fn cli(a: &[String]) -> R<i32> {
    known_args(&a[1..])?;
    let mut text = String::new();
    let read = |k: &str, d: &str| {
        let f = arg(a, k).map(PathBuf::from).unwrap_or_else(|| repo_root().join(d));
        std::fs::read_to_string(&f).map_err(|e| format!("{}: {e}", f.display()))
    };
    let mut conf = read("--variants", "tv/attn_variants.txt")?;
    if let Some(v) = arg(a, "--variant") {
        conf = conf.lines().filter(|l| l.starts_with("pack")).collect::<Vec<_>>().join("\n") + "\n" + v;
    }
    let mut replace = Replace::new();
    let mut only = None;
    if let Some(x) = arg(a, "--prefill") {
        let (v, p) = x.split_once('=').ok_or("--prefill NAME=FILE")?;
        replace.insert(v, p);
        only = Some([v]);
    }
    if let Some(p) = arg(a, "--pack") {
        replace.insert("pack", p);
    }
    let ms = match Modules::load(&conf, &replace, only.as_ref().map(|x| &x[..])) {
        Ok(m) => m,
        // A module outside the supported subset has no verdict.
        Err(e) if e.starts_with("UNKNOWN") => {
            println!("{e}");
            return Ok(3);
        }
        Err(e) => return Err(e),
    };
    if ms.variants.is_empty() {
        return Err("no prefill module".into());
    }
    text += &ms.sources;
    let code;
    if a.iter().any(|x| x == "--special") {
        text += &special::report(&ms)?;
        code = 0;
    } else {
        let mut cases = match arg(a, "--shape") {
            Some(s) => parse_cases(&format!("shape {s}"), &ms, true)?,
            None => parse_cases(&read("--shapes", "tv/attn_shapes.txt")?, &ms, false)?,
        };
        if let Some(o) = arg(a, "--only") {
            if let Some(n) = o.split(',').find(|n| !cases.iter().any(|c| c.name == *n)) {
                return Err(format!("no case {n}"));
            }
            cases.retain(|c| o.split(',').any(|n| n == c.name));
        }
        if cases.is_empty() {
            return Err("no case".into());
        }
        let orders: Vec<Order> = match arg(a, "--orders") {
            None => ORDERS.to_vec(),
            Some(l) => {
                let m = cases.iter().map(|c| c.v.tile_m).max().unwrap();
                l.split(',').map(|n| Order::parse(n, m)).collect::<R<Vec<_>>>()?.concat()
            }
        };
        if let Some(c) = cases.iter().find(|c| c.orders(&orders).is_empty()) {
            return Err(format!("no order for {}: its tile has {} rows", c.name, c.v.tile_m));
        }
        let num = |k: &str, d: u64| arg(a, k).map_or(Ok(d), |x| x.parse().map_err(|e| format!("{k}: {e}")));
        let res = check_all(&ms, &cases, &orders, num("--seed", 1)?, num("--jobs", 4)?.clamp(1, 4) as usize);
        let (mut n, mut tot) = ([[0u32; 3]; 5], (0, 0, 0));
        let mut cov: HashMap<&str, Vec<bool>> = HashMap::new();
        for (c, r) in cases.iter().zip(&res) {
            text += &format!("{}: {}\n", c.name, c.show());
            for (k, v) in r.verdicts.iter().enumerate() {
                n[k][match v { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
                text += &match v {
                    Verdict::Accept => format!("  {:<8} ACCEPT\n", POINTS[k]),
                    Verdict::Reject(m) | Verdict::Unknown(m) => format!("  {:<8} {} {m}\n", POINTS[k], v.word()),
                };
            }
            tot = (tot.0 + r.wgs, tot.1 + r.compared, tot.2 + r.barriers);
            for (name, x) in [("pack", &r.cov_pack), (&*c.v.name, &r.cov_prefill)] {
                let y = cov.entry(name).or_insert_with(|| vec![false; x.len()]);
                y.iter_mut().zip(x).for_each(|(a, b)| *a |= b);
            }
        }
        text += &format!(
            "\n{} cases x {} orders ({}){}: {} work groups, {} barriers, {} output elements compared\n",
            cases.len(), orders.len(), orders.iter().map(|o| o.name()).collect::<Vec<_>>().join(", "),
            cases.iter().filter(|c| c.alone && c.orders(&orders).len() > orders.len()).map(|c| format!(" + {} x alone-0..{}", c.name, c.v.tile_m - 1)).collect::<String>(),
            tot.0, tot.2, tot.1
        );
        for (k, p) in POINTS.iter().enumerate() {
            text += &format!("{p:<8} ACCEPT {} REJECT {} UNKNOWN {}\n", n[k][0], n[k][1], n[k][2]);
        }
        text += &uncovered("pack", &ms.pack, cov.get("pack").map_or(&[], |v| v));
        for v in &ms.variants {
            if let (Some(m), Some(x)) = (ms.prefill.get(&v.name), cov.get(&*v.name)) {
                text += &uncovered(&v.name, m, x);
            }
        }
        code = if n.iter().any(|x| x[1] > 0) { 1 } else if n.iter().any(|x| x[2] > 0) { 3 } else { 0 };
    }
    print!("{text}");
    if let Some(f) = arg(a, "--out") {
        std::fs::write(f, &text).map_err(|e| format!("{f}: {e}"))?;
    }
    Ok(code)
}

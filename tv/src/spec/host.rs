//! `tv spec --jobs`: the conv2d_pw_coopmat kernels (item 12) with the parameters their host code
//! gives. A jobs file is the output of tv/host (the unmodified Conv2dPW.cpp, Conv2dGemm.cpp and
//! Conv2dIm2Col.cpp run on a list of convolutions): the work-group counts, push constants, specialization constants,
//! uniform buffers and tensor sizes below are read from it, none is derived here.
//!
//! One job is the pack dispatch that writes the buffer of binding 2, the cooperative-matrix
//! dispatch, and for split-K the merge dispatch, which reads what the one before it wrote. On the
//! im2col route (`_i2c`) a gather dispatch before the multiply writes the image it reads, and the
//! two may come several times, once per tile of output rows, on the same image. The graph's
//! barriers between these dispatches are trusted.

use std::collections::HashMap;
use std::path::Path;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Instant;

use super::exec::{who, Buf, Dispatch, Elems, Iface, Img, Live, Prog, SgMap, Spec};
use super::sym::{atom, Atoms, Bad, Expander, Params, Poly, E, PAR, S};
use super::*;
use crate::kernel::{Epi, Shape};
use crate::spirv::Module;

/// One dispatch as the host records it.
#[derive(Clone, Debug, Default)]
pub struct Node {
    pub kernel: String,
    pub groups: [u32; 3],
    pub local: [u32; 3],
    /// tensor and access (r, w, rw) of bindings 0, 1, ..
    pub bind: Vec<(String, String)>,
    /// uniform buffers, on the bindings after the tensors
    pub ubo: Vec<(String, [u32; 4])>,
    pub push: Vec<u32>,
    pub spec: Vec<u32>,
}

#[derive(Clone, Debug, Default)]
pub struct HostJob {
    pub name: String,
    pub variant: String,
    pub shape: Option<Shape>,
    pub epi: Option<Epi>,
    pub bias: bool,
    /// why the host does not take the variant for this convolution
    pub ineligible: Option<String>,
    /// bytes of shared memory the host counts for the variant (`shared_bytes`)
    pub shared: u32,
    /// the variant's required subgroup size
    pub subgroup: u32,
    /// first and number of the taps the host packs, rows then columns; None: all
    pub live: Option<[u32; 4]>,
    /// buffers: f16 elements; images: extent
    pub tensors: HashMap<String, Vec<u32>>,
    /// buffer, texture2d or texture3d
    pub kinds: HashMap<String, String>,
    pub prepack: Vec<Node>,
    pub nodes: Vec<Node>,
}

impl HostJob {
    /// The convolution in one line.
    pub fn describe(&self) -> String {
        let (Some(s), Some(e)) = (self.shape, self.epi) else { return "no shape".into() };
        let act = if e.has_act { ["clamp", "leaky", "relu"][[0, 15, 20].iter().position(|x| *x == e.act_op).unwrap()] } else { "none" };
        let res = if e.has_res { ["add", "sub", "mul"][e.res_op as usize] } else { "none" };
        format!(
            "C {}->{} K {}x{} stride {},{} pad {},{} dil {},{} in {}x{} out {}x{} bias {} act {act} res {res} scale {}",
            s.cin, s.cout, s.kh, s.kw, s.sh, s.sw, s.ph, s.pw, s.dh, s.dw, s.in_h, s.in_w, s.hout, s.wout, self.bias as u32, e.has_scale as u32
        )
    }
}

/// Prefix of the kernels that gather the taps of the im2col route (add_conv2d_im2col_node).
const GATHER: &str = "conv2d_im2col";

pub const PREFIX: &str = "conv2d_pw_coopmat_";

/// Kernel file name without its extension.
pub fn kernel_of(variant: &str) -> String {
    format!("{PREFIX}{variant}_half")
}

pub fn parse_jobs(text: &str) -> Result<Vec<HostJob>, String> {
    let mut out: Vec<HostJob> = Vec::new();
    let mut open = false;
    for l in text.lines() {
        let t: Vec<&str> = l.split_whitespace().collect();
        if t.is_empty() || t[0] == "#" {
            continue;
        }
        let nums = |v: &[&str]| -> Result<Vec<u32>, String> { v.iter().map(|x| x.parse().map_err(|e| format!("{l}: {e}"))).collect() };
        if t[0] == "job" {
            if open {
                return Err(format!("{l}: the job before has no end"));
            }
            open = true;
            out.push(HostJob { name: t[1].into(), variant: t[2].into(), ..Default::default() });
            continue;
        }
        let Some(j) = out.last_mut().filter(|_| open) else { return Err(format!("{l}: outside a job")) };
        match t[0] {
            "end" => open = false,
            "conv" => {
                // c_in c_out k_h k_w s_h s_w p_h p_w d_h d_w in_h in_w out_h out_w
                let v: [u32; 14] = nums(&t[1..])?.try_into().map_err(|_| format!("{l}: 14 numbers expected"))?;
                let [cin, cout, kh, kw, sh, sw, ph, pw, dh, dw, in_h, in_w, hout, wout] = v;
                j.shape = Some(Shape { in_w, in_h, cin, wout, hout, cout, kh, kw, sw, sh, pw, ph, dw, dh });
            }
            "epilogue" => {
                // the constants of unary_op.glslh and binary_op.glslh
                let (has_act, act_op) = match t[4] {
                    "none" => (false, 0),
                    "clamp" => (true, 0),
                    "relu" => (true, 20),
                    "leaky" => (true, 15),
                    x => return Err(format!("activation {x}")),
                };
                let (has_res, res_op) = match t[6] {
                    "none" => (false, 0),
                    "add" => (true, 0),
                    "sub" => (true, 1),
                    "mul" => (true, 2),
                    x => return Err(format!("residual {x}")),
                };
                j.bias = t[2] == "1";
                j.epi = Some(Epi { has_act, act_op, has_res, has_scale: t[8] == "1", res_op });
            }
            "ineligible" => j.ineligible = Some(t[1..].join(" ")),
            "shared" => j.shared = nums(&t[1..])?[0],
            "subgroup" => j.subgroup = nums(&t[1..])?[0],
            "live" => j.live = Some(nums(&t[1..])?.try_into().map_err(|_| format!("{l}: 4 numbers expected"))?),
            "tensor" => {
                let old = (j.tensors.insert(t[1].into(), nums(&t[3..])?), j.kinds.insert(t[1].into(), t[2].into()));
                if old != (None, None) {
                    return Err(format!("{l}: a second tensor of this name"));
                }
            }
            "prepack" | "node" => {
                let mut n = Node { kernel: t[1].into(), ..Default::default() };
                let (mut key, mut k) = ("", 2);
                while k < t.len() {
                    let x = t[k];
                    k += 1;
                    if matches!(x, "groups" | "local" | "bind" | "push" | "spec") {
                        key = x;
                        continue;
                    }
                    if x == "ubo" {
                        let v = nums(&t[k + 1..k + 5])?;
                        n.ubo.push((t[k].into(), v.try_into().unwrap()));
                        k += 5;
                        continue;
                    }
                    let num = || x.parse::<u32>().map_err(|e| format!("{l}: {x}: {e}"));
                    match key {
                        "bind" => {
                            let (a, b) = x.split_once(':').ok_or(format!("{l}: {x}"))?;
                            n.bind.push((a.into(), b.into()));
                        }
                        "push" => n.push.push(num()?),
                        "spec" => n.spec.push(num()?),
                        _ => {
                            let to = if key == "groups" { &mut n.groups } else { &mut n.local };
                            to.rotate_left(1);
                            to[2] = num()?;
                        }
                    }
                }
                if t[0] == "prepack" { j.prepack.push(n) } else { j.nodes.push(n) }
            }
            x => return Err(format!("{x}: unknown line")),
        }
    }
    if open { Err("the last job has no end".into()) } else { Ok(out) }
}

/// Where modules come from: a kernel name to its SPIR-V.
pub type Modules<'a> = dyn Fn(&str) -> Result<std::sync::Arc<Module>, String> + Sync + 'a;

#[derive(Clone, Copy, Default)]
pub struct Options {
    pub threads: usize,
    /// the one subgroup numbering to run the multiply with; None: all of `SgMap::ALL`
    pub sg_map: Option<SgMap>,
    pub elems: Elems,
}

fn spec_of(n: &Node) -> Spec {
    // Context::get_descriptor_set: the local size on ids 0 to 2, then the node's list
    n.local.iter().chain(&n.spec).enumerate().map(|(i, v)| (i as u32, *v)).collect()
}

pub fn check_job(j: &HostJob, modules: &Modules, o: &Options) -> Answer {
    let mut st = Stats::default();
    let verdict = guarded(|| decide_job(j, modules, o, &mut st)).and_then(|r| r).unwrap_or_else(Verdict::Unknown);
    Answer { verdict, stats: st }
}

/// Every module of the plan is valid with the constants of its dispatch (`valid`), not only with its
/// defaults. Returns the subgroup numberings the multiplies have to be right for.
fn prepared(p: &Plan, modules: &Modules, asked: Option<SgMap>) -> Result<Vec<SgMap>, String> {
    let mut seen: Vec<(&str, Spec)> = vec![];
    let mut maps = vec![SgMap::Linear];
    let nodes = p.tiles.iter().flat_map(|t| t.0.map(|g| (g, false)).into_iter().chain([(t.1, true)])).chain(p.merge.map(|m| (m, false)));
    for (n, multiply) in nodes {
        let spec = spec_of(n);
        if seen.iter().any(|x| x.0 == n.kernel && x.1 == spec) {
            continue;
        }
        let m = modules(&n.kernel)?;
        let prog = Prog::new(&m, &spec).map_err(text).map_err(|e| format!("{}: {e}", n.kernel))?;
        valid(&prog).map_err(|e| format!("{}: {e}", n.kernel))?;
        if multiply {
            let own = numberings(&prog, asked)?;
            if own.len() >= maps.len() {
                maps = own;
            }
        }
        seen.push((&n.kernel, spec));
    }
    Ok(maps)
}

/// The dispatches after the pack, in order. Nodes with an empty grid do nothing.
struct Plan<'a> {
    /// per tile of output rows: the gather, on the im2col route, and the multiply
    tiles: Vec<(Option<&'a Node>, &'a Node)>,
    /// split K: the sum of the parts of all tiles
    merge: Option<&'a Node>,
}

fn plan(j: &HostJob) -> Result<Plan<'_>, String> {
    let main = kernel_of(&j.variant);
    let (mut p, mut gather) = (Plan { tiles: vec![], merge: None }, None);
    for n in j.nodes.iter().filter(|n| !n.groups.contains(&0)) {
        if p.merge.is_some() {
            return Err(format!("{} after the merge", n.kernel));
        }
        if n.kernel.starts_with(GATHER) {
            if gather.replace(n).is_some() {
                return Err("two gather dispatches without a multiply between them".into());
            }
        } else if n.kernel == main {
            p.tiles.push((gather.take(), n));
        } else if n.kernel.contains("_merge_") && !p.tiles.is_empty() && gather.is_none() {
            p.merge = Some(n);
        } else {
            return Err(format!("the host dispatches {}", n.kernel));
        }
    }
    if p.tiles.is_empty() || gather.is_some() {
        return Err("no multiply after the last gather, or none at all".into());
    }
    let same = |b: usize| p.tiles.iter().all(|t| t.1.bind.get(b).map(|x| &x.0) == p.tiles[0].1.bind.get(b).map(|x| &x.0));
    let gathered = |t: &(Option<&Node>, &Node)| t.0.is_none_or(|g| g.bind.first().map(|x| &x.0) == t.1.bind.get(1).map(|x| &x.0));
    if !same(1) || !same(2) || !p.tiles.iter().all(gathered) || p.tiles.iter().any(|t| t.0.is_some() != p.tiles[0].0.is_some()) {
        return Err("row tiles that do not use the same gathered image and weight buffer".into());
    }
    Ok(p)
}

/// The image between the gather and the multiply. It keeps its contents from one row tile to the
/// next; before the first gather they are undefined.
struct Gathered {
    name: String,
    ext: Vec<u32>,
    lanes: Vec<Option<E>>,
}

/// What an invocation of the gather writes to a lane.
enum Lane {
    /// the reason, and whether it is poison
    Undefined(String, bool),
    Copy(E),
    Computed(Box<Poly>),
}

/// Runs a gather dispatch and updates the image. Some: its first faults.
#[allow(clippy::too_many_arguments)]
fn run_gather(
    j: &HostJob,
    g: &Node,
    m: &Module,
    at: Atoms,
    threads: usize,
    im: &mut Gathered,
    parts: &mut Vec<Poly>,
    undefined: &mut Vec<(String, bool)>,
    st: &mut Stats,
) -> Result<Option<Vec<Violation>>, String> {
    bound(g, &[(im.name.as_str(), "w"), ("in", "r")])?;
    let (input, s) = (tensor(j, "in", "texture3d")?, &at.s);
    if input != [s.in_w, s.in_h, s.cin.div_ceil(4)] {
        return Err(format!("tensor in of size {input:?}"));
    }
    let io = Iface {
        at,
        images: vec![(0, "the gathered input", Img::Out, im.ext.clone()), (1, "t_in", Img::Input, input.to_vec())],
        ubos: g.ubo.iter().enumerate().map(|(k, (_, v))| ((g.bind.len() + k) as u32, "in_sizes", v.map(S::I).to_vec())).collect(),
        bufs: vec![],
        push: g.push.iter().map(|x| S::I(*x)).collect(),
        gathered: &[],
        undefined: &[],
    };
    let d = Dispatch { groups: g.groups, sg_size: None, sg_map: SgMap::Linear, elems: Elems::default(), spare: None };
    let mut gs = run_all(m, &spec_of(g), &io, d, threads, [0; 3], &|m, _, o: &mut GroupOut<([u32; 3], u32, [Lane; 4])>| {
        let out = std::mem::take(&mut m.out);
        let mut ex = Expander::new(&m.ar, at);
        for w in out {
            let lanes = w.lanes.map(|e| match e {
                E::A(_) | E::C(_) => Lane::Copy(e),
                _ => match ex.portable(e) {
                    Ok(p) => Lane::Computed(Box::new(p)),
                    Err(Bad::Undef(why, poison)) => Lane::Undefined(why, poison),
                    Err(Bad::Unknown(t) | Bad::Behaviour(t)) => {
                        o.unknown.get_or_insert(format!("texel {:?}: {t}", w.at));
                        Lane::Undefined(t, true)
                    }
                },
            });
            o.data.push((w.at, w.lid, lanes));
        }
    })?;
    st.gather_groups += gs.len() as u64;
    if let Some(v) = first_fault(&mut gs, "") {
        return Ok(Some(v));
    }
    if let Some(e) = gs.iter().find_map(|g| g.unknown.clone()) {
        return Err(e);
    }
    let (w, h) = (im.ext[0] as usize, im.ext[1] as usize);
    let mut writer = vec![0u64; im.lanes.len() / 4];
    for o in gs {
        for (c, lid, lanes) in o.data {
            let (i, me) = (c[0] as usize + w * (c[1] as usize + h * c[2] as usize), who(o.index, lid));
            if writer[i] != 0 && writer[i] != me {
                let first = writer[i];
                return Ok(Some(vec![Violation {
                    kind: Kind::Race,
                    text: format!(
                        "texel {c:?} of the gathered input is written by invocation {} of work group {:?} and by invocation {lid} of work group {:?}",
                        (first & 0xffff) - 1, group_of(first >> 16, g.groups), group_of(o.index, g.groups)
                    ),
                }]));
            }
            writer[i] = me;
            for (l, x) in lanes.into_iter().enumerate() {
                im.lanes[4 * i + l] = match x {
                    Lane::Undefined(why, poison) => Some(number(undefined, (why, poison))),
                    Lane::Copy(e) => Some(e),
                    Lane::Computed(p) => {
                        parts.push(*p);
                        Some(E::P(parts.len() as u32 - 1))
                    }
                };
            }
        }
    }
    Ok(None)
}

/// The undefined value with this reason (`Iface::undefined`).
fn number(undefined: &mut Vec<(String, bool)>, why: (String, bool)) -> E {
    let i = undefined.iter().position(|x| *x == why).unwrap_or_else(|| {
        undefined.push(why);
        undefined.len() - 1
    });
    E::U(i as u32)
}

/// The recorded extent of a tensor, which has to be of the given kind.
fn tensor<'a>(j: &'a HostJob, name: &str, kind: &str) -> Result<&'a [u32], String> {
    let e = j.tensors.get(name).ok_or(format!("tensor {name} has no size"))?;
    let k = j.kinds.get(name).map_or("nothing", |k| k.as_str());
    if k != kind || e.len() != if kind == "buffer" { 1 } else { 3 } {
        return Err(format!("tensor {name} is a {k} of size {e:?}, where a {kind} is expected"));
    }
    Ok(e)
}

/// The tensors a node binds are the given ones, with the given access.
fn bound(n: &Node, want: &[(&str, &str)]) -> Result<(), String> {
    let got: Vec<(&str, &str)> = n.bind.iter().map(|(a, b)| (a.as_str(), b.as_str())).collect();
    if got == want { Ok(()) } else { Err(format!("{} binds {got:?}, where {want:?} is expected", n.kernel)) }
}

/// The epilogue's push constants, words 4 to 9 of the multiply and the merge: three values
/// rounded to f16, then the same not rounded. Every dispatch has to get the same.
fn params(p: &Plan, f32_acc: bool) -> Result<Params, String> {
    let words = |n: &Node| <[u32; 10]>::try_from(n.push.as_slice()).map_err(|_| format!("{} push constant words, 10 expected", n.push.len()));
    let w = words(p.tiles[0].1)?;
    for n in p.tiles.iter().map(|t| t.1).chain(p.merge) {
        if words(n)?[4..] != w[4..] {
            return Err("dispatches with different epilogue parameters".into());
        }
    }
    let v = |i: usize| f32::from_bits(w[i]) as f64;
    for i in 4..7 {
        if v(i) != crate::value::f16_value(crate::value::f16_bits(v(i + 3))) {
            return Err(format!("push constant word {i} is {}, not {} rounded to f16", v(i), v(i + 3)));
        }
    }
    // first the copy of the precision the kernel computes the epilogue in: the definition has it
    let (own, other) = if f32_acc { (7, 4) } else { (4, 7) };
    Ok(Params { v: [v(own), v(own + 1), v(own + 2), v(other), v(other + 1), v(other + 2)], f16: !f32_acc })
}

/// Everything of the interface of a multiply or merge but the buffer of binding 2, which has to be
/// `weight` with access `access`. An image holds what the tensor bound to it holds.
fn interface<'a>(j: &HostJob, n: &Node, at: Atoms, weight: (&str, &str), im: Option<&'a Gathered>, undefined: &'a [(String, bool)]) -> Result<Iface<'a>, String> {
    let mut io = Iface { at, images: vec![], ubos: vec![], bufs: vec![], push: vec![], gathered: im.map_or(&[], |g| &g.lanes), undefined };
    if n.bind.len() != 6 {
        return Err(format!("{} binds {} tensors, 6 expected", n.kernel, n.bind.len()));
    }
    let s = &at.s;
    for (b, (name, access)) in n.bind.iter().enumerate() {
        let (name, access) = (name.as_str(), access.as_str());
        if b == 2 {
            tensor(j, weight.0, "buffer")?;
            if (name, access) != weight {
                return Err(format!("{} binds {name}:{access} as the weight buffer, where {}:{} is expected", n.kernel, weight.0, weight.1));
            }
            continue;
        }
        if (b == 0) != (name == "out") || access != if b == 0 { "w" } else { "r" } {
            return Err(format!("{} has {name}:{access} on binding {b}", n.kernel));
        }
        let (nm, img, size) = match name {
            "out" => ("t_out", Img::Out, Some([s.wout, s.hout, s.n4() as u32])),
            "in" => ("t_in", Img::Input, Some([s.in_w, s.in_h, s.cin.div_ceil(4)])),
            "residual" if j.epi.is_some_and(|e| e.has_res) => ("t_residual", Img::Residual, Some([s.wout, s.hout, s.n4() as u32])),
            "bias_packed" if j.bias => ("t_bias", Img::Bias, None),
            "zeros_packed" => ("t_bias", Img::Zeros, None),
            "scale_packed" if j.epi.is_some_and(|e| e.has_scale) => ("t_scale", Img::Scale, None),
            _ => match im {
                Some(g) if b == 1 && *name == g.name => ("the gathered input", Img::Gathered, None),
                _ => return Err(format!("tensor {name} on binding {b}")),
            },
        };
        let flat = matches!(img, Img::Bias | Img::Zeros | Img::Scale);
        let e = tensor(j, name, if flat { "texture2d" } else { "texture3d" })?;
        if size.is_some_and(|x| x != *e) || flat && e[2] != 1 {
            return Err(format!("tensor {name} of size {e:?}"));
        }
        io.images.push((b as u32, nm, img, if flat { e[..2].to_vec() } else { e.to_vec() }));
    }
    for (k, (name, v)) in n.ubo.iter().enumerate() {
        let nm = if name == "out" { "out_sizes" } else { "in_sizes" };
        io.ubos.push(((n.bind.len() + k) as u32, nm, v.map(S::I).to_vec()));
    }
    let par = at.par.ok_or("no epilogue parameters")?;
    io.push = n.push[..4].iter().map(|x| S::I(*x)).collect();
    for i in 0..6usize {
        // place of word 4 + i in `Params`; the other precision's copy of the same value is the
        // same atom
        let k = if (i >= 3) == par.f16 { i % 3 + 3 } else { i % 3 };
        let k = if par.v[k] == par.v[k % 3] { k % 3 } else { k };
        io.push.push(S::FB(E::A(atom(PAR, k as u64))));
    }
    Ok(io)
}

fn decide_job(j: &HostJob, modules: &Modules, o: &Options, st: &mut Stats) -> Result<Verdict, String> {
    if let Some(r) = &j.ineligible {
        return Err(format!("the host does not take this variant: {r}"));
    }
    let s = j.shape.ok_or("no shape")?;
    let epi = j.epi.ok_or("no epilogue")?;
    conv2d::defined(&epi)?;
    if s.fields()[..10].contains(&0) || s.dw == 0 || s.dh == 0 {
        return Err("a shape with a zero size, stride or dilation".into());
    }
    let big = |v: &[u32]| v.iter().map(|x| *x as u128).product::<u128>() >= 1 << 58;
    if big(&[s.in_w, s.in_h, s.cin + 4]) || big(&[s.cout + 4, s.cin, s.kh, s.kw]) || big(&[s.wout, s.hout, s.cout + 4]) {
        return Err("a shape with too many elements for this tool".into());
    }

    let p = plan(j)?;
    let at = Atoms { s, bias: j.bias, par: Some(params(&p, j.variant.contains("_f32_"))?), ordered: false, fp16_sums: false, shared_at_16: false, border: false };
    let maps = prepared(&p, modules, o.sg_map)?;
    let main = p.tiles[0].1;
    let live = j.live.map(|[ki0, kh, kj0, kw]| Live { ki0, kh, kj0, kw, full: [s.kh, s.kw] });

    // ---- pack
    let t0 = Instant::now();
    let weight = &main.bind.get(2).ok_or("no weight binding")?.0;
    let mut packs = j.prepack.iter().filter(|p| p.bind.first().is_some_and(|b| b.0 == *weight));
    let (Some(pack), None) = (packs.next(), packs.next()) else { return Err("the weight buffer is not packed by one dispatch".into()) };
    // the host's names of the serialized weight and of its copy with the live taps only
    bound(pack, &[(weight.as_str(), "w"), (if live.is_some() { "weight_live" } else { "weight" }, "r")])?;
    let plen = tensor(j, weight, "buffer")?[0] as u64;
    if plen > 1 << 28 {
        return Err("a packed weight too large for this tool".into());
    }
    let taps = live.map(|l| l.kh * l.kw).unwrap_or(s.kh * s.kw);
    let src = s.cout as u64 * s.cin as u64 * taps as u64;
    let io = Iface {
        at,
        images: vec![],
        ubos: vec![],
        bufs: vec![(0, "t_weight_packed", Buf::PackOut { len: plen }), (1, "t_weight_src", Buf::WeightSrc { len: src, live })],
        push: pack.push.iter().map(|x| S::I(*x)).collect(),
        gathered: &[],
        undefined: &[],
    };
    let d = Dispatch { groups: pack.groups, sg_size: None, sg_map: SgMap::Linear, elems: o.elems, spare: None };
    let m = modules(&pack.kernel)?;
    valid(&Prog::new(&m, &spec_of(pack)).map_err(text).map_err(|e| format!("pack shader: {e}"))?).map_err(|e| format!("pack shader: {e}"))?;
    let mut gs = run_all(&m, &spec_of(pack), &io, d, o.threads, [0; 3], &|m, _, g: &mut GroupOut<exec::BufWrite>| {
        g.data = std::mem::take(&mut m.buf);
    })
    .map_err(|e| format!("pack shader: {e}"))?;
    st.pack_groups = gs.len() as u64;
    if let Some(v) = first_fault(&mut gs, "pack shader, ") {
        return Ok(Verdict::Reject(v));
    }
    if let Some(e) = gs.iter().find_map(|g| g.unknown.clone()) {
        return Err(format!("pack shader: {e}"));
    }
    let packed = match merge_pack(&gs, plen, pack.groups)? {
        Ok(p) => p,
        Err(v) => return Ok(Verdict::Reject(vec![v])),
    };
    drop(gs);
    st.pack_s = t0.elapsed().as_secs_f64();
    let count = |g: [u32; 3]| g.iter().map(|x| *x as u64).product::<u64>();
    // with split K those of the merge too, as in `groups_run`
    st.groups = p.tiles.iter().map(|t| t.1.groups).chain(p.merge.map(|m| m.groups)).map(count).sum();
    every_numbering(st, &maps, o.sg_map.is_some(), &mut |st, map| after_pack(j, &p, at, &epi, &packed, modules, o, map, st))
}

/// The dispatches after the pack, whose result is `packed`, with one subgroup numbering.
#[allow(clippy::too_many_arguments)]
fn after_pack(
    j: &HostJob,
    p: &Plan,
    at: Atoms,
    epi: &Epi,
    packed: &[Option<E>],
    modules: &Modules,
    o: &Options,
    map: SgMap,
    st: &mut Stats,
) -> Result<Verdict, String> {
    let (tiles, merge, s) = (&p.tiles, p.merge, at.s);
    let main = tiles[0].1;
    let weight = &main.bind.get(2).ok_or("no weight binding")?.0;

    // ---- per row tile: gather and multiply
    let conv = modules(&main.kernel)?;
    let tile = |t: usize| if tiles.len() > 1 { format!("row tile {t}: ") } else { String::new() };
    let mut image = match tiles[0].0 {
        None => None,
        Some(g) => {
            let name = &g.bind.first().ok_or("a gather without tensors")?.0;
            let ext = tensor(j, name, "texture3d")?.to_vec();
            let n = ext.iter().map(|x| *x as u64).product::<u64>() * 4;
            if n > 1 << 26 {
                return Err("a gathered input too large for this tool".into());
            }
            Some(Gathered { name: name.clone(), ext, lanes: vec![None; n as usize] })
        }
    };
    // values another dispatch computed: gathered lanes, partial sums
    let mut parts: Vec<Poly> = Vec::new();
    let mut undefined: Vec<(String, bool)> = Vec::new();
    // the weight buffer: with split K the multiplies write partial sums after the weights
    let mut buffer = packed.to_vec();
    let mut wrote: Vec<GroupOut<(u64, u32)>> = Vec::new();
    let groups: Vec<[u32; 3]> = tiles.iter().map(|t| t.1.groups).collect();
    let count = |g: [u32; 3]| g.iter().map(|x| *x as u64).product::<u64>();
    let mut first = 0;
    for (t, (gather, main)) in tiles.iter().enumerate() {
        let t1 = Instant::now();
        if let (Some(g), Some(im)) = (gather, &mut image) {
            let m = modules(&g.kernel)?;
            let head = format!("{}gather shader, ", tile(t));
            if let Some(v) = run_gather(j, g, &m, at, o.threads, im, &mut parts, &mut undefined, st).map_err(|e| format!("{head}{e}"))? {
                return Ok(Verdict::Reject(v.into_iter().map(|v| Violation { kind: v.kind, text: format!("{head}{}", v.text) }).collect()));
            }
        }
        let d = Dispatch { groups: main.groups, sg_size: Some(j.subgroup), sg_map: map, elems: o.elems, spare: None };
        let mut io = interface(j, main, at, (weight, if merge.is_some() { "rw" } else { "r" }), image.as_ref(), &undefined)?;
        if merge.is_none() {
            io.bufs.push((2, "t_weight_packed", Buf::Packed(&buffer)));
            let mut gs = run_all(&conv, &spec_of(main), &io, d, o.threads, [0; 3], &|m, _, g: &mut GroupOut<(u64, u32)>| compare_group(m, &at, epi, &parts, g))?;
            tally(st, &gs, t1);
            if let Some(v) = first_fault(&mut gs, &tile(t)) {
                return Ok(Verdict::Reject(v));
            }
            gs.iter_mut().for_each(|g| g.index += first);
            wrote.append(&mut gs);
        } else {
            let mut sums = Vec::new();
            match split_k(&conv, main, io, d, o, &buffer, &mut parts, &mut sums, st, t1).map_err(|e| format!("{}{e}", tile(t)))? {
                None => sums.into_iter().for_each(|(i, e)| buffer[i] = Some(e.unwrap_or_else(|why| number(&mut undefined, why)))),
                Some(v) => return Ok(Verdict::Reject(v.into_iter().map(|v| Violation { kind: v.kind, text: tile(t) + &v.text }).collect())),
            }
        }
        first += count(main.groups);
    }
    let Some(merge) = merge else {
        st.texels = wrote.iter().map(|g| g.data.len() as u64).sum();
        return conclude(&s, &groups, &mut wrote);
    };

    // ---- merge
    let t2 = Instant::now();
    let mut io = interface(j, merge, at, (weight, "r"), image.as_ref(), &undefined)?;
    io.bufs.push((2, "t_weight_packed", Buf::Packed(&buffer)));
    let d = Dispatch { groups: merge.groups, sg_size: None, sg_map: SgMap::Linear, elems: o.elems, spare: None };
    let m = modules(&merge.kernel)?;
    let mut gs = run_all(&m, &spec_of(merge), &io, d, o.threads, [0; 3], &|m, _, g: &mut GroupOut<(u64, u32)>| compare_group(m, &at, epi, &parts, g))
        .map_err(|e| format!("merge shader: {e}"))?;
    tally(st, &gs, t2);
    st.texels = gs.iter().map(|g| g.data.len() as u64).sum();
    Ok(match conclude(&s, &[merge.groups], &mut gs).map_err(|e| format!("merge shader: {e}"))? {
        Verdict::Reject(v) => Verdict::Reject(v.into_iter().map(|v| Violation { kind: v.kind, text: format!("after the merge, {}", v.text) }).collect()),
        v => v,
    })
}

/// A split-K multiply: the partial sums it writes into the weight buffer go to `sums` (element,
/// value). Some: its first faults.
#[allow(clippy::too_many_arguments)]
fn split_k(
    conv: &Module,
    main: &Node,
    io: Iface,
    d: Dispatch,
    o: &Options,
    buffer: &[Option<E>],
    parts: &mut Vec<Poly>,
    sums: &mut Vec<(usize, Result<E, (String, bool)>)>,
    st: &mut Stats,
    t1: Instant,
) -> Result<Option<Vec<Violation>>, String> {
    let at = io.at;
    let readers: Vec<AtomicU64> = (0..buffer.len()).map(|_| AtomicU64::new(0)).collect();
    let mut io = io;
    io.bufs.push((2, "t_weight_packed", Buf::ReadWrite { init: buffer, readers: &readers }));
    let before: &[Poly] = parts;
    let mut gs = run_all(conv, &spec_of(main), &io, d, o.threads, [0; 3], &|m, _, g: &mut GroupOut<(u64, u32, Result<Poly, (String, bool)>)>| {
        if !m.out.is_empty() {
            g.unknown.get_or_insert("a split-K dispatch that also writes the output image".into());
        }
        let w = std::mem::take(&mut m.buf);
        let mut ex = Expander::with_parts(&m.ar, at, before);
        for x in w {
            match ex.portable(x.val) {
                Ok(p) => g.data.push((x.at, x.lid, Ok(p))),
                Err(Bad::Undef(why, poison)) => g.data.push((x.at, x.lid, Err((why, poison)))),
                Err(Bad::Unknown(e) | Bad::Behaviour(e)) => {
                    g.unknown.get_or_insert(format!("f16 element {} of the scratch: {e}", x.at));
                }
            }
        }
    })?;
    tally(st, &gs, t1);
    if let Some(v) = first_fault(&mut gs, "") {
        return Ok(Some(v));
    }
    if let Some(e) = gs.iter().find_map(|g| g.unknown.clone()) {
        return Err(e);
    }
    let mut writer = vec![0u64; buffer.len()];
    let name = |x: u64| format!("invocation {} of work group {:?}", (x & 0xffff) - 1, group_of(x >> 16, main.groups));
    for g in gs {
        for (i, lid, p) in g.data {
            let (i, me) = (i as usize, who(g.index, lid));
            let race = |t: String| Ok(Some(vec![Violation { kind: Kind::Race, text: format!("f16 element {i} of t_weight_packed is {t}") }]));
            if writer[i] != 0 && writer[i] != me {
                return race(format!("written by {} and by {}", name(writer[i]), name(me)));
            }
            match readers[i].load(Ordering::Relaxed) {
                0 => {}
                u64::MAX => return race(format!("written by {} and read by several invocations", name(me))),
                r if r >> 16 != me >> 16 => return race(format!("written by {} and read by {}", name(me), name(r))),
                _ => return Err("a buffer element written and read in one work group".into()),
            }
            writer[i] = me;
            sums.push((i, p.map(|p| {
                parts.push(p);
                E::P(parts.len() as u32 - 1)
            })));
        }
    }
    Ok(None)
}

pub(super) fn tally<T>(st: &mut Stats, gs: &[GroupOut<T>], t: Instant) {
    st.groups_run += gs.len() as u64;
    st.steps += gs.iter().map(|g| g.steps).sum::<u64>();
    st.lanes += gs.iter().map(|g| g.lanes).sum::<u64>();
    st.conv_s += t.elapsed().as_secs_f64();
}

/// Reads modules from directories, each once; `replace` maps a kernel name to another file.
pub struct Library {
    pub dirs: Vec<std::path::PathBuf>,
    pub replace: HashMap<String, std::path::PathBuf>,
    seen: std::sync::Mutex<HashMap<String, Result<std::sync::Arc<Module>, String>>>,
}
impl Library {
    pub fn new(dirs: Vec<std::path::PathBuf>) -> Self {
        Library { dirs, replace: HashMap::new(), seen: Default::default() }
    }
    /// The modules of item 12: ref/ and the merge shaders kept beside the harness.
    pub fn item12(root: &Path) -> Self {
        Self::new(vec![root.join("ref/conv2d-pw-a96a98195d/build"), root.join("tv/host/copied/shaders")])
    }
    pub fn path(&self, name: &str) -> Option<std::path::PathBuf> {
        self.replace.get(name).cloned().or_else(|| self.dirs.iter().map(|d| d.join(format!("{name}.spv"))).find(|p| p.exists()))
    }
    pub fn get(&self, name: &str) -> Result<std::sync::Arc<Module>, String> {
        let mut seen = self.seen.lock().unwrap();
        if let Some(m) = seen.get(name) {
            return m.clone();
        }
        let r = match self.path(name) {
            None => Err(format!("no module {name}")),
            Some(p) => super::cli::load(&p).map(std::sync::Arc::new),
        };
        seen.insert(name.into(), r.clone());
        r
    }
}

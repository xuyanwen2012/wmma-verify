//! `tv conv2d`: a conv2d shader that somebody else wrote, for the interface of ExecuTorch's shaders. The host sets
//! what depends on the convolution; the caller answers for the work groups (`Custom`). Transcribed from ExecuTorch
//! `main`, commit 66ce9d4fb1 (`impl/convolution/`: PW = conv2d/Conv2dPW.cpp, DI = conv2d/Conv2dDirect.cpp,
//! TR = conv2d/Conv2dTapRange.h, CO = conv2d/Conv2d.cpp, BI = Convolution.cpp).
//!
//! Every convolution has the tensors 0 output, 1 input (texture3d, channels packed), 2 packed weight, 3 bias,
//! 4 residual, 5 scale (texture2d of one row). An operand that the epilogue does not have is another tensor. Without a
//! bias a tensor of zeros is bound. The rest depends on the kernel (`Route`).

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::time::Instant;

use super::exec::{self, Buf, BufWrite, Dispatch, Elems, Iface, Img, Prog, SgMap, Spec};
use super::sym::{atom, Atoms, Params, E, PAR, S};
use super::host::tally;
use super::*;
use crate::conv2d;
use crate::kernel::{Epi, Shape};
use crate::linear::host::create_lwg;
use crate::spirv::{op, Module};
use crate::value::{f16_bits, f16_value};

/// A convolution as a model has it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Layer {
    pub shape: Shape,
    pub epi: Epi,
    pub bias: bool,
    /// activation_a, activation_b, residual_alpha before the host rounds them to f16
    pub par: [f32; 3],
    /// None: the host's
    pub weight: Option<Weight>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Weight {
    Buffer,
    Texture2d,
}
impl Weight {
    pub fn name(self) -> &'static str {
        match self {
            Weight::Buffer => "buffer",
            Weight::Texture2d => "texture2d",
        }
    }
}

/// The two interfaces.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Route {
    /// 1x1, `conv2d_pw_tiled` (PW:331-390): 6 input sizes {W, H, C, 1}, 7 output sizes; push constants stride_h,
    /// stride_w, padding_h, padding_w, activation_a, activation_b, residual_alpha; constants 3 stride 1 without
    /// padding, 4 to 8 the epilogue, 9 folded accumulation (false: only on Adreno).
    Pointwise,
    /// Everything else, `conv2d_tiled` (DI:481-557): 6 {W, H, C / 4} of the output, 7 input sizes, 8 {kernel, stride,
    /// padding, dilation} each x then y, 9 {extent of the kernel in x and y, C_in rounded up to 4}, 10 activation_a,
    /// activation_b, residual_alpha; constants 3 groups (1), 4 C_in / 4, 5 kernel width, 6 has_bias, 7 C_in, 8 C_out,
    /// 9 to 13 the epilogue, 14 which taps to skip.
    Direct,
}
impl Route {
    pub fn name(self) -> &'static str {
        match self {
            Route::Pointwise => "pointwise",
            Route::Direct => "direct",
        }
    }
    /// The first constant that is the caller's.
    pub fn own_constants(self) -> u32 {
        match self {
            Route::Pointwise => 10,
            Route::Direct => 15,
        }
    }
}

impl Layer {
    pub fn route(&self) -> Route {
        // CO:122, get_conv2d_method
        if self.shape.kh == 1 && self.shape.kw == 1 { Route::Pointwise } else { Route::Direct }
    }
    /// What the host packs the weight into on a GPU that is neither a Mali nor an Adreno and reads fp16 buffers
    /// (PW:285, DI:588).
    pub fn weight(&self) -> Weight {
        self.weight.unwrap_or(match self.route() {
            Route::Pointwise => Weight::Buffer,
            Route::Direct => Weight::Texture2d,
        })
    }
    /// CO:56, the epilogue of a half output
    fn params(&self) -> [f32; 3] {
        self.par.map(|x| f16_value(f16_bits(x as f64)) as f32)
    }
}

/// How the output is divided into work groups.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Tile {
    /// `pixels` output pixels and `channels` output channels per work group. The pixels are counted row by row, in
    /// blocks of `block` (width, height), on the x or y axis of the dispatch; the channels are on the other.
    Flat { pixels: u32, channels: u32, block: [u32; 2], pixels_on_x: bool },
    /// width, height and channels of the output, on x, y and z
    Box([u32; 3]),
}

/// What the caller sets when it makes the pipeline.
#[derive(Clone, Debug)]
pub struct Custom {
    pub tile: Tile,
    pub local: [u32; 3],
    pub sg: u32,
    /// shared memory of the device, in bytes
    pub shared: u32,
    /// constants that the host does not set
    pub more: Spec,
}

/// maxComputeWorkGroupCount that every device has
const MAX_COUNT: u64 = 65535;

impl Custom {
    pub fn groups(&self, s: &Shape) -> Result<[u32; 3], String> {
        let up = |a: u32, b: u32| (a as u64).div_ceil(b as u64);
        let g = match self.tile {
            Tile::Flat { pixels, channels, block: [w, h], pixels_on_x } => {
                let (p, c) = ((up(s.wout, w) * up(s.hout, h)).div_ceil((pixels / (w * h)) as u64), up(s.cout, channels));
                if pixels_on_x { [p, c, 1] } else { [c, p, 1] }
            }
            Tile::Box([w, h, c]) => [up(s.wout, w), up(s.hout, h), up(s.cout, c)],
        };
        if g.iter().any(|x| *x > MAX_COUNT) {
            return Err(format!("a dispatch of {g:?} work groups: Vulkan only guarantees {MAX_COUNT} on an axis"));
        }
        Ok(g.map(|x| x as u32))
    }
}

/// One dispatch: its shader, constants and work groups.
pub struct Run {
    pub shader: String,
    pub spec: Spec,
    pub groups: [u32; 3],
}

/// The packed weight: the dispatch that writes it, its push constants, its size in f16vec4 (one row of a buffer is
/// [0] long).
pub struct Pack {
    pub run: Run,
    push: Vec<u32>,
    pub texels: [u32; 2],
}

fn run(shader: String, grid: [u32; 3], own: &[u32]) -> Run {
    let l = create_lwg(grid);
    let spec = l.iter().chain(own).enumerate().map(|(i, v)| (i as u32, *v)).collect();
    Run { shader, spec, groups: [0, 1, 2].map(|k| grid[k].div_ceil(l[k])) }
}

pub fn pack(l: &Layer) -> Pack {
    let s = &l.shape;
    let (n4, k4, to) = (s.cout.div_ceil(4), s.cin.div_ceil(4), l.weight());
    match l.route() {
        Route::Pointwise => {
            // PW:267-324: {N, K, B, is_transposed}
            let to = to.name();
            Pack { run: run(format!("pack_fp_linear_weight_{to}_half_half"), [n4, k4, 1], &[]), push: vec![s.cout, s.cin, 1, 1], texels: [4 * n4, k4] }
        }
        Route::Direct => {
            // DI:53-123: {4, H, W} of the tensor, reversed; then {W, H, C, N} of the weight; constant packed_dim = channels
            let texels = [4 * k4 * s.kw, s.cout.next_multiple_of(8) / 4 * s.kh];
            let to = if to == Weight::Buffer { "_buffer" } else { "" };
            Pack {
                run: run(format!("conv2d_prepack_weights{to}_half_half"), [texels[0], texels[1], 1], &[2]),
                push: vec![texels[0], texels[1], 4, 1, s.kw, s.kh, s.cin, s.cout],
                texels,
            }
        }
    }
}

/// TR: the constant skip_taps_mode, 0 none, 1 those that every pixel skips, 2 those that a 2 x 2 tile skips.
fn tap_range(s: &Shape) -> u32 {
    // input, output, kernel, stride, padding, dilation -> taps inside the input, over the tiles and in all
    let taps = |[i, o, k, st, p, d]: [u32; 6]| {
        let [i, o, k, st, p, d] = [i, o, k, st, p, d].map(|x| x as i64);
        let inside = |at: i64, t: i64| (0..i).contains(&(at * st - p + t * d));
        // the bounds of one output position: from the first tap at or after 0 to the last before the end
        let tile = (0..o).step_by(2).map(|a| (0..k).filter(|t| (a..(a + 2).min(o)).any(|x| inside(x, *t))).count() as u64).sum::<u64>();
        (tile, (0..k).filter(|t| (0..o).any(|x| inside(x, *t))).count() as u64)
    };
    let (x, y) = (taps([s.in_w, s.wout, s.kw, s.sw, s.pw, s.dw]), taps([s.in_h, s.hout, s.kh, s.sh, s.ph, s.dh]));
    let tiles = s.wout.div_ceil(2) as u64 * s.hout.div_ceil(2) as u64;
    let work = tiles * s.kw as u64 * s.kh as u64;
    let (tile, all) = (x.0 * y.0, tiles * x.1 * y.1);
    if tile == work {
        0
    } else if tiles * s.cout.div_ceil(8) as u64 >= 4096 && 100 * all.saturating_sub(tile) >= 30 * work {
        2
    } else {
        (all < work) as u32
    }
}

/// The constants of the conv shader: the work-group size, what the host sets, what the caller adds.
pub fn constants(l: &Layer, c: &Custom) -> Spec {
    let (s, e) = (&l.shape, &l.epi);
    let epi = [e.has_act as u32, if e.has_act { e.act_op } else { 0 }, e.has_res as u32, e.has_scale as u32, e.res_op];
    let mut v = c.local.to_vec();
    match l.route() {
        Route::Pointwise => {
            v.push(([s.sh, s.sw, s.ph, s.pw] == [1, 1, 0, 0]) as u32);
        }
        Route::Direct => v.extend([1, s.cin.div_ceil(4), s.kw, l.bias as u32, s.cin, s.cout]),
    }
    v.extend(epi);
    v.push(if l.route() == Route::Pointwise { 0 } else { tap_range(s) });
    let mut all: Spec = (0..).zip(v).collect();
    all.extend(&c.more);
    all
}

pub struct Question<'a> {
    pub layer: Layer,
    pub custom: &'a Custom,
    pub conv: &'a Module,
    pub pack: &'a Module,
    pub threads: usize,
    /// the subgroup numberings to run
    pub maps: &'a [SgMap],
    /// take sums and products in fp16 as right where the definition has fp32
    pub fp16_sums: bool,
}

pub fn check(q: &Question) -> Answer {
    let mut st = Stats::default();
    let verdict = guarded(|| decide(q, &mut st)).and_then(|r| r).unwrap_or_else(Verdict::Unknown);
    Answer { verdict, stats: st }
}

/// The module can be the pipeline that the question describes.
fn fits(m: &Module, spec: &Spec, c: &Custom) -> Result<(), String> {
    if !exec::size_from_constants(m) {
        return Err("it does not take its work-group size from the constants 0 to 2, so the dispatch of the host does not belong to it".into());
    }
    let p = Prog::new(m, spec).map_err(text)?;
    valid(&p)?;
    if p.local != c.local {
        return Err(format!("its work-group size is {:?}, the host asks for {:?}", p.local, c.local));
    }
    p.matrices_of_the_family().map_err(text)?;
    let n = p.shared_bytes().map_err(text)?;
    if n > c.shared as u64 {
        return Err(format!("it declares {n} bytes of shared memory, the device allows {}", c.shared));
    }
    Ok(())
}

fn decide(q: &Question, st: &mut Stats) -> Result<Verdict, String> {
    let (l, s, w) = (&q.layer, q.layer.shape, q.layer.weight());
    conv2d::defined(&l.epi)?;
    if s.fields()[..10].contains(&0) || s.dw == 0 || s.dh == 0 {
        return Err("a shape with a zero size, stride or dilation".into());
    }
    if l.epi.has_scale && !l.epi.has_res {
        return Err("a residual scale without a residual, which the host does not take".into());
    }
    let big = |v: &[u32]| v.iter().map(|x| *x as u128).product::<u128>() >= 1 << 40;
    if big(&[s.in_w, s.in_h, s.cin + 4]) || big(&[s.wout, s.hout, s.cout + 8]) || s.fields().iter().any(|x| *x > 1 << 15) {
        return Err("a shape too large for this tool".into());
    }
    let par = l.params();
    if par.iter().any(|x| !x.is_finite()) {
        return Err("a parameter of the epilogue that is no finite f16 number".into());
    }
    let v = par.map(|x| x as f64);
    let par = Some(Params { v: [v[0], v[1], v[2], v[0], v[1], v[2]], f16: false });
    let at = Atoms { s, bias: l.bias, par, ordered: false, fp16_sums: q.fp16_sums, shared_at_16: true, border: true };

    let spec = constants(l, q.custom);
    let groups = q.custom.groups(&s)?;
    st.groups = groups.iter().map(|x| *x as u64).product();
    fits(q.conv, &spec, q.custom)?;

    // ---- the shader that packs the weight
    let t0 = Instant::now();
    let p = pack(l);
    let len = 4 * p.texels[0] as u64 * p.texels[1] as u64;
    if len > 1 << 28 {
        return Err("a packed weight too large for this tool".into());
    }
    let ext = p.texels.to_vec();
    let mut io = Iface {
        at: Atoms { border: false, ..at },
        images: vec![],
        ubos: vec![],
        bufs: vec![(1, "t_weight_src", Buf::WeightSrc { len: s.cout as u64 * s.cin as u64 * s.kh as u64 * s.kw as u64, live: None })],
        push: p.push.iter().map(|x| S::I(*x)).collect(),
        gathered: &[],
        undefined: &[],
    };
    match w {
        Weight::Buffer => io.bufs.push((0, "t_weight_packed", Buf::PackOut { len })),
        Weight::Texture2d => io.images.push((0, "t_weight_packed", Img::Out, ext.clone())),
    }
    let d = Dispatch { groups: p.run.groups, sg_size: None, sg_map: SgMap::Linear, elems: Default::default(), spare: None };
    let mut gs = run_all(q.pack, &p.run.spec, &io, d, q.threads, [0; 3], &|m, _, g: &mut GroupOut<BufWrite>| {
        g.data = std::mem::take(&mut m.buf);
        for t in std::mem::take(&mut m.out) {
            let first = 4 * (t.at[0] as u64 + ext[0] as u64 * t.at[1] as u64);
            for (k, val) in (0..).zip(t.lanes) {
                if matches!(val, E::U(_)) {
                    g.unknown.get_or_insert("an undefined packed weight".into());
                }
                g.data.push(BufWrite { at: first + k, val, poison: false, lid: t.lid });
            }
        }
    })
    .map_err(|e| format!("pack shader: {e}"))?;
    st.pack_groups = gs.len() as u64;
    if let Some(v) = first_fault(&mut gs, "pack shader, ") {
        return Ok(Verdict::Reject(v));
    }
    if let Some(e) = gs.iter().find_map(|g| g.unknown.clone()) {
        return Err(format!("pack shader: {e}"));
    }
    let packed = match merge_pack(&gs, len, p.run.groups)? {
        Ok(p) => p,
        Err(v) => return Ok(Verdict::Reject(vec![v])),
    };
    drop(gs);
    st.pack_s = t0.elapsed().as_secs_f64();

    // ---- the conv shader
    let n4 = s.n4() as u32;
    // BI:30, padded to an even number of texels
    let flat = vec![n4.next_multiple_of(2), 1];
    let mut io = Iface {
        at,
        images: vec![
            (0, "t_out", Img::Out, vec![s.wout, s.hout, n4]),
            (1, "t_in", Img::Input, vec![s.in_w, s.in_h, s.cin.div_ceil(4)]),
            (3, "t_bias", if l.bias { Img::Bias } else { Img::Zeros }, flat.clone()),
            (4, "t_residual", if l.epi.has_res { Img::Residual } else { Img::Absent }, vec![s.wout, s.hout, n4]),
            (5, "t_scale", if l.epi.has_scale { Img::Scale } else { Img::Absent }, flat),
        ],
        ubos: vec![],
        bufs: vec![],
        push: vec![],
        gathered: &[],
        undefined: &[],
    };
    match w {
        Weight::Buffer => io.bufs.push((2, "t_weight_packed", Buf::Packed(&packed))),
        Weight::Texture2d => {
            io.images.push((2, "t_weight_packed", Img::Gathered, p.texels.to_vec()));
            io.gathered = &packed;
        }
    }
    let ints = |v: &[u32]| v.iter().map(|x| S::I(*x)).collect::<Vec<_>>();
    let floats = (0..3).map(|i| S::FB(E::A(atom(PAR, i))));
    let sizes = [("in_sizes", ints(&[s.in_w, s.in_h, s.cin, 1])), ("out_sizes", ints(&[s.wout, s.hout, s.cout, 1]))];
    match l.route() {
        Route::Pointwise => {
            io.ubos = (6..).zip(sizes).map(|(b, (n, v))| (b, n, v)).collect();
            io.push = ints(&[s.sh, s.sw, s.ph, s.pw]);
            io.push.extend(floats);
        }
        Route::Direct => {
            let [(_, input), _] = sizes;
            let extent = |k: u32, d: u32| k + (k - 1) * (d - 1);
            io.ubos = vec![
                (6, "out_limits", ints(&[s.wout, s.hout, n4])),
                (7, "in_sizes", input),
                (8, "kernel parameters", ints(&[s.kw, s.kh, s.sw, s.sh, s.pw, s.ph, s.dw, s.dh])),
                (9, "conv2d parameters", ints(&[extent(s.kw, s.dw), extent(s.kh, s.dh), s.cin.next_multiple_of(4)])),
                (10, "epilogue parameters", floats.collect()),
            ];
        }
    }
    let prog = Prog::new(q.conv, &spec).map_err(text)?;
    // one numbering stands for all if the shader cannot tell
    let maps = if exec::sees_subgroups(&prog).map_err(text)?.is_some() { q.maps } else { &q.maps[..1] };
    drop(prog);
    let seen = Mutex::new((vec![false; q.conv.insts.len()], false, false));
    let r = every_numbering(st, maps, true, &mut |st, map| {
        let elements = AtomicBool::new(false);
        let mut one = |elems, spare| {
            let t1 = Instant::now();
            let d = Dispatch { groups, sg_size: Some(q.custom.sg), sg_map: map, elems, spare: Some(spare) };
            let mut gs = run_all(q.conv, &spec, &io, d, q.threads, [0; 3], &|m, _, g: &mut GroupOut<(u64, u32)>| {
                compare_group(m, &at, &l.epi, &[], g);
                let mut s = seen.lock().unwrap();
                s.0.iter_mut().zip(&m.seen).for_each(|(a, b)| *a |= b);
                s.1 |= m.ar.halved;
                s.2 |= m.ar.sampled;
                elements.fetch_or(m.elements, Ordering::Relaxed);
            })?;
            tally(st, &gs, t1);
            st.texels = gs.iter().map(|g| g.data.len() as u64).sum();
            conclude(&s, &[groups], &mut gs)
        };
        let first = one(Elems::Rows, 0)?;
        if !matches!(first, Verdict::Accept) {
            return Ok(first);
        }
        // A buffer may be bound with more than the weight, and nothing says how much more
        if q.conv.insts.iter().any(|i| i.op == op::ARRAY_LENGTH) {
            const LONGER: &str = "with a buffer bound with 65536 bytes past its end, which .length() sees: ";
            let second = one(Elems::Rows, 1 << 16).map_err(|e| format!("{LONGER}{e}"))?;
            if !matches!(second, Verdict::Accept) {
                return Ok(told(LONGER, second));
            }
        }
        if !elements.load(Ordering::Relaxed) {
            return Ok(first);
        }
        // Vulkan does not say which elements of a matrix an invocation holds, so the kernel has to be right for another way too
        const OPEN: &str = "it depends on which elements of a cooperative matrix each invocation holds, or how many, and Vulkan leaves that to the device (loop to .length() and treat every element alike). With another order: ";
        Ok(told(OPEN, one(Elems::Uneven, 0).map_err(|e| format!("{OPEN}{e}"))?))
    });
    let (ran, halved, sampled) = seen.into_inner().unwrap();
    (st.halved, st.sampled) = (halved, sampled);
    let all = crate::analysis::blocks(q.conv, &ran);
    st.blocks = all.len() as u64;
    st.never = all.into_iter().filter(|b| !b.1).map(|b| (b.0, b.2)).collect();
    r
}

/// A verdict with what was different in this run before its text.
fn told(what: &str, v: Verdict) -> Verdict {
    match v {
        Verdict::Reject(v) => Verdict::Reject(v.into_iter().map(|v| Violation { text: format!("{what}{}", v.text), ..v }).collect()),
        Verdict::Unknown(e) => Verdict::Unknown(format!("{what}{e}")),
        Verdict::Accept => Verdict::Accept,
    }
}

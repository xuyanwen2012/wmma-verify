//! What ExecuTorch's host code derives for a 4-bit linear layer on a RADV integrated GPU: the
//! kernel, the specialization constants, the dispatch sizes, and the pack and quantize shaders
//! that go with it. Transcribed; line numbers are those of `ref/linear-e21d1ed1c7/` (CF =
//! CoopmatFamily.cpp, WL = WmmaLinear.cpp, QL = QuantizedLinear.cpp, QD = QuantizeDequantize.cpp)
//! and, for the two callers that are not in `ref/`, of pytorch/executorch main 89a46a18a1 (W4 =
//! Q4gswLinearWmma.cpp, DA = Dq8caQ4gswLinearWmma.cpp, DG = vk_api/DispatchGrid.cpp).

use super::def::{Kind, Shape};
use crate::spec::exec::Spec;

/// Storage of input and output (the weight of these kernels is always texture2d).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Io {
    Buffer,
    Texture3d,
}
/// Type of the zero-point tensor: int8 (`zpint8`) or that of the scales (`zpinherit`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Zp {
    Int8,
    Inherit,
}
impl Io {
    pub fn name(self) -> &'static str {
        if self == Io::Buffer { "buffer" } else { "texture3d" }
    }
}
impl Zp {
    pub fn name(self) -> &'static str {
        if self == Zp::Int8 { "zpint8" } else { "zpinherit" }
    }
}

/// A layer as the host sees it.
#[derive(Clone, Copy, Debug)]
pub struct Layer {
    pub s: Shape,
    /// product of the leading dimensions of the output (WL:107-109)
    pub batch: u32,
    pub bias: bool,
    pub io: Io,
    pub zp: Zp,
}

/// A kernel row: CF:175-225, `radv_integrated_rows`.
pub struct Row {
    pub base: &'static str,
    pub kind: Kind,
    /// tile M, N, K; subgroup grid X, Y; subgroup size
    pub tile: [u32; 3],
    pub grid: [u32; 2],
    pub sg: u32,
    /// has a kernel for buffer IO
    pub buffer: bool,
    /// shared memory declared for texture3d and buffer IO, bytes
    pub shared: [u32; 2],
    /// CF:159-173, on the shape with M rounded up
    pub ok: fn(&Shape) -> bool,
}

const fn w4(base: &'static str, tile: [u32; 3], grid: [u32; 2], shared: u32, ok: fn(&Shape) -> bool) -> Row {
    Row { base, kind: Kind::W4, tile, grid, sg: 32, buffer: false, shared: [shared, 0], ok }
}
pub const ROWS: [Row; 7] = [
    w4("linear_q4gsw_wmma_t256x128k32g18s32btf32c", [256, 128, 32], [1, 8], 61440, |s| s.n >= 1024 && s.k >= 4096),
    w4("linear_q4gsw_wmma_t256x128k32g24s32btf32c", [256, 128, 32], [2, 4], 61440, |s| s.n >= 2048 && s.k >= 3072 && s.k < 4096),
    w4("linear_q4gsw_wmma_t256x128k32g28s32btf32c", [256, 128, 32], [2, 8], 61440, |s| s.n >= 8192 && s.k < 3072),
    w4("linear_q4gsw_wmma_t128x128k32g24s32btf32c", [128, 128, 32], [2, 4], 40960, |s| s.k < 3072),
    w4("linear_q4gsw_wmma_t128x256k32g42s32btf32c", [128, 256, 32], [4, 2], 61440, |s| s.n >= 1024),
    w4("linear_q4gsw_wmma_t128x128k32g24s32btf32c", [128, 128, 32], [2, 4], 40960, |_| true),
    Row {
        base: "linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i",
        kind: Kind::Da8W4,
        tile: [128, 64, 32],
        grid: [2, 2],
        sg: 32,
        buffer: true,
        shared: [18176, 14080],
        ok: |_| true,
    },
];
impl Row {
    /// `WmmaTile::wg_size`: SG_GRID_X * SG_GRID_Y * subgroup size
    pub fn wg(&self) -> u32 {
        self.grid[0] * self.grid[1] * self.sg
    }
}

/// `kWmmaPartialTileM`, CoopmatFamily.h.
const PARTIAL_TILE_M: u32 = 128;

/// CF:290-353, `wmma_row_fits`, with the reason. Device conditions are taken as met: a RADV
/// integrated GPU with the family's cooperative matrices (CF:251-257) and at least 61440 bytes of
/// shared memory.
pub fn row_fits(l: &Layer, r: &Row) -> Result<(), String> {
    let s = &l.s;
    if s.kind != r.kind {
        return Err("another operator".into());
    }
    if l.bias {
        return Err("bias (CF:299)".into());
    }
    if s.m == 1 {
        return Err("M = 1, gemv (CF:299)".into());
    }
    if l.batch != 1 {
        return Err("batch is not 1 (CF:299)".into());
    }
    if l.io == Io::Buffer && !r.buffer {
        return Err("no kernel for buffer IO (CF:332)".into());
    }
    // CF:341-346: a partial last M tile, 4w with texture IO only
    let mut sel = *s;
    if s.kind == Kind::W4 && l.io == Io::Texture3d && s.m >= PARTIAL_TILE_M {
        sel.m = s.m.div_ceil(PARTIAL_TILE_M) * PARTIAL_TILE_M;
    }
    // CF:347-351
    for (what, v, t) in [("M", sel.m, r.tile[0]), ("N", sel.n, r.tile[1]), ("K", sel.k, r.tile[2]), ("group size", sel.g, r.tile[2])] {
        if v % t != 0 {
            return Err(format!("{what} = {v} is not a multiple of {t} (CF:348)"));
        }
    }
    if !(r.ok)(&sel) {
        return Err("size range of the row (CF:352)".into());
    }
    Ok(())
}

/// CF:355-364, `select_wmma_kernel`: the first row that fits. If none does, the callers keep the
/// existing kernels (DA:114-116), after a resize too (DA:63-70).
pub fn select(l: &Layer) -> Result<&'static Row, String> {
    let mut why = String::new();
    for r in &ROWS {
        match row_fits(l, r) {
            Ok(()) => return Ok(r),
            Err(e) if r.kind == l.s.kind => why = format!("{why}{}{}: {e}", if why.is_empty() { "" } else { "; " }, short(r.base)),
            Err(_) => {}
        }
    }
    Err(why)
}

/// `t128x128k32g24` of a kernel name.
pub fn short(base: &str) -> &str {
    let t = base.rsplit('_').next().unwrap();
    &t[..t.find('s').unwrap_or(t.len())]
}

/// One shader dispatch.
#[derive(Clone, Debug)]
pub struct Run {
    /// name of the shader, without `.spv`
    pub shader: String,
    pub spec: Spec,
    pub groups: [u32; 3],
    /// The subgroup size the host requires, with full subgroups (WL:59-68). None: it asks for none, so
    /// the device may use any and the shader must not depend on it.
    pub sg: Option<u32>,
    /// Shared memory the host has made sure of, in bytes: CF:335-340 for the linear shader, else the
    /// 16384 that every Vulkan device has.
    pub shared: u32,
}

#[derive(Clone, Debug)]
pub struct Plan {
    pub pack: Run,
    pub quant: Option<Run>,
    pub linear: Run,
}

/// A linear shader that is none of ROWS, for the interface of the shipped ones: what its caller sets when it
/// makes the pipeline. The host would not choose it, so the caller answers for these numbers.
#[derive(Clone, Debug)]
pub struct Custom {
    /// rows and columns of the output that one work group writes
    pub tile: [u32; 2],
    pub local: [u32; 3],
    pub sg: u32,
    /// shared memory of the device, in bytes
    pub shared: u32,
    /// constants besides 0 to 6, which the host sets
    pub more: Spec,
}

fn spec(local: [u32; 3], c: &[u32]) -> Spec {
    // local size: constants 0 to 2; the shader's own constants from 3 on
    local.iter().chain(c).enumerate().map(|(i, v)| (i as u32, *v)).collect()
}
fn groups(g: [u32; 3], l: [u32; 3]) -> [u32; 3] {
    // vk_api/Command.cpp:215-218; a zero size becomes one work group, api/Context.cpp:237-241
    if g.contains(&0) { [1; 3] } else { [0, 1, 2].map(|i| g[i].div_ceil(l[i])) }
}

/// The dispatches for a layer computed by row `r` (which `select` returned, or which the caller
/// wants to look at although the host would not take it).
pub fn plan(l: &Layer, r: &Row) -> Plan {
    let s = &l.s;
    let suffix = if s.kind == Kind::Da8W4 { format!("_{}", l.zp.name()) } else { String::new() };
    let c = Custom {
        tile: [r.tile[0], r.tile[1]],
        local: [r.wg(), 1, 1],
        sg: r.sg,
        shared: r.shared[(l.io == Io::Buffer) as usize],
        more: Spec::new(),
    };
    plan_custom(l, format!("{}_{}_texture2d_half{suffix}", r.base, l.io.name()), &c)
}

/// The same for a linear shader `shader` of the caller; the pack and quantize shaders are the host's.
pub fn plan_custom(l: &Layer, shader: String, c: &Custom) -> Plan {
    let s = &l.s;
    // QL:370-436: one invocation for 8 K x 8 N, local size from ComputeGraph::create_lwg
    let g = [s.k.div_ceil(4).div_ceil(2), s.n.div_ceil(8), 1];
    let lwg = create_lwg(g);
    let pack = Run { shader: "pack_q4_linear_weight_texture2d".into(), spec: spec(lwg, &[]), groups: groups(g, lwg), sg: None, shared: 16384 };
    let k4g = s.g.div_ceil(4);
    let quant = (s.kind == Kind::Da8W4).then(|| {
        // QD:63-98 and QD:179-187
        let (tag, lwg) = if s.g >= 128 { ("o2w32", [2, 1, 32]) } else { ("o4w16", [4, 1, 16]) };
        let g = [s.k.div_ceil(4) / k4g, s.m.div_ceil(4), 1];
        Run {
            shader: format!("quantize_and_pack_4h4w_with_group_sums_{tag}_buffer_{}_half_{}", l.io.name(), l.zp.name()),
            spec: spec(lwg, &[k4g]),
            groups: groups(g, lwg),
            sg: None,
            shared: 16384,
        }
    });
    // WL:137-158; constants {apply_bias, K4 per group, K / g, N}: DA:179-206, the same in W4
    let mut constants = spec(c.local, &[l.bias as u32, k4g, s.k / s.g, s.n]);
    constants.extend(&c.more);
    let linear = Run {
        shader,
        spec: constants,
        groups: [s.n.div_ceil(c.tile[1]), s.m.div_ceil(c.tile[0]), 1],
        sg: Some(c.sg),
        shared: c.shared,
    };
    Plan { pack, quant, linear }
}

/// `ComputeGraph::create_lwg` (graph/ComputeGraph.cpp:1034-1051) with 64 invocations, the default
/// of `Adapter::recommended_lwg_nthreads`; DG:44-60, 64-85, 107-160, 244-275. The result of the
/// pack shader must not depend on it.
pub fn create_lwg(g: [u32; 3]) -> [u32; 3] {
    const EXP: u32 = 6;
    let mut w = g.map(|x| (x > 1) as u32);
    if w == [0; 3] {
        w[0] = 1;
    }
    // D'Hondt: the axis with the highest weight / (exponent + 1), the first of equal ones
    let give = |mut n: u32, lim: [u32; 3], e: &mut [u32; 3]| {
        while n > 0 {
            let mut sel: Option<usize> = None;
            for a in 0..3 {
                if w[a] == 0 || e[a] >= lim[a] {
                    continue;
                }
                if sel.is_none_or(|s| w[a] * (e[s] + 1) > w[s] * (e[a] + 1)) {
                    sel = Some(a);
                }
            }
            let Some(a) = sel else { break };
            e[a] += 1;
            n -= 1;
        }
        n
    };
    let mut e = [0; 3];
    give(EXP, [EXP; 3], &mut e);
    let lim = g.map(|x| if x <= 1 { 0 } else { (x as u64 + 2).ilog2().min(EXP) });
    let mut excess = 0;
    for a in 0..3 {
        excess += e[a].saturating_sub(lim[a]);
        e[a] = e[a].min(lim[a]);
    }
    let mut left = give(excess, lim, &mut e);
    while left > 0 {
        // the axis with the most room, the first of equal ones
        let mut a = 0;
        for b in 1..3 {
            if lim[b] - e[b] > lim[a] - e[a] {
                a = b;
            }
        }
        let room = lim[a] - e[a];
        if room == 0 {
            break;
        }
        let n = left.min(room);
        e[a] += n;
        left -= n;
    }
    e.map(|x| 1 << x)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn local_sizes() {
        assert_eq!(create_lwg([512, 128, 1]), [8, 8, 1]);
        assert_eq!(create_lwg([4, 16, 1]), [4, 16, 1]);
        assert_eq!(create_lwg([12, 1024, 1]), [8, 8, 1]);
        assert_eq!(create_lwg([1, 1, 1]), [1, 1, 1]);
        assert_eq!(create_lwg([100, 1, 1]), [64, 1, 1]);
    }

    fn layer(kind: Kind, io: Io, m: u32, n: u32, k: u32, g: u32) -> Layer {
        Layer { s: Shape { kind, m, n, k, g }, batch: 1, bias: false, io, zp: Zp::Int8 }
    }
    #[test]
    fn selection() {
        let w = |m, n, k, g| select(&layer(Kind::W4, Io::Texture3d, m, n, k, g)).map(|r| short(r.base)).map_err(|_| ());
        assert_eq!(w(256, 1024, 4096, 32), Ok("t256x128k32g18"));
        assert_eq!(w(200, 2048, 3072, 32), Ok("t256x128k32g24"));
        assert_eq!(w(512, 8192, 96, 32), Ok("t256x128k32g28"));
        assert_eq!(w(128, 8192, 96, 32), Ok("t128x128k32g24"));
        assert_eq!(w(384, 1024, 3072, 32), Ok("t128x256k32g42"));
        assert_eq!(w(384, 1152, 3072, 32), Ok("t128x128k32g24"));
        assert_eq!(w(127, 128, 32, 32), Err(()));
        assert_eq!(w(128, 64, 32, 32), Err(()));
        assert!(select(&layer(Kind::W4, Io::Buffer, 128, 128, 32, 32)).is_err());
        let d = |io, m| select(&layer(Kind::Da8W4, io, m, 64, 32, 32)).is_ok();
        assert!(d(Io::Buffer, 128) && d(Io::Texture3d, 256) && !d(Io::Texture3d, 129));
    }
}

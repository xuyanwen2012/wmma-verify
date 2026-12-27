//! The resources of a conv2d_wmma dispatch and of its weight pack, as the interpreter sees
//! them: bindings (from the generated GLSL, `ref/a6ac00794b/build/*.glsl`), specialization
//! constants, UBOs, push constants and built-ins, set up from a shape the way the host does
//! (`Host.lean`, `Corresponds`), and symbolic data: texel lane l of input texel (x, y, z) is
//! `in(x,y,4z+l)` (channels-packed layout, H1), element i of the serialized weight
//! [C_out, C_in, K_h, K_w] is `w(n,c,tap)` with i = (n * C_in + c) * K_h * K_w + tap.

use std::collections::HashMap;
use std::rc::Rc;

use crate::interp::{Inv, Io, Machine, Prog, Spec, R};
use crate::spirv::Module;
use crate::value::V;

/// The 14 fields of `Wmma.Shape`, in its order.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Shape {
    pub in_w: u32,
    pub in_h: u32,
    pub cin: u32,
    pub wout: u32,
    pub hout: u32,
    pub cout: u32,
    pub kh: u32,
    pub kw: u32,
    pub sw: u32,
    pub sh: u32,
    pub pw: u32,
    pub ph: u32,
    pub dw: u32,
    pub dh: u32,
}

impl Shape {
    pub fn fields(&self) -> [u32; 14] {
        [
            self.in_w, self.in_h, self.cin, self.wout, self.hout, self.cout, self.kh, self.kw, self.sw,
            self.sh, self.pw, self.ph, self.dw, self.dh,
        ]
    }
    pub fn from_fields(f: &[u32]) -> Shape {
        Shape {
            in_w: f[0], in_h: f[1], cin: f[2], wout: f[3], hout: f[4], cout: f[5], kh: f[6], kw: f[7],
            sw: f[8], sh: f[9], pw: f[10], ph: f[11], dw: f[12], dh: f[13],
        }
    }
    pub fn n4(&self) -> u64 {
        (self.cout as u64).div_ceil(4)
    }
    pub fn c4(&self) -> u64 {
        (self.cin as u64).div_ceil(4)
    }
}

/// Epilogue specialization constants (G:112-116): has_activation, activation_op,
/// has_residual, has_scale, residual_op.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Epi {
    pub has_act: bool,
    pub act_op: u32,
    pub has_res: bool,
    pub has_scale: bool,
    pub res_op: u32,
}

/// The packed weight buffer: element -> its four f16 lanes (from the interpreted pack shader).
pub type Packed = HashMap<u64, [V; 4]>;

pub struct ConvIo {
    pub s: Shape,
    pub packed: Rc<Packed>,
    pub packed_len: u64,
}

fn texel(prefix: &str, c: &[i32], three: bool) -> V {
    V::vec(
        (0..4)
            .map(|l| {
                if three {
                    V::atom(format!("{prefix}({},{},{})", c[0], c[1], 4 * c[2] as i64 + l))
                } else {
                    V::atom(format!("{prefix}({},{},{l})", c[0], c[1]))
                }
            })
            .collect(),
    )
}

impl Io for ConvIo {
    fn name(&self, b: u32) -> String {
        ["t_out", "t_in", "t_weight_packed", "t_bias", "t_residual", "t_scale", "in_sizes", "out_sizes"]
            .get(b as usize)
            .unwrap_or(&"?")
            .to_string()
    }
    fn fetch(&mut self, b: u32, c: &[i32], _d: &mut Vec<String>) -> R<V> {
        match (b, c.len()) {
            (1, 3) => Ok(texel("in", c, true)),
            (3, 2) => Ok(texel("bias", c, false)),
            (4, 3) => Ok(texel("res", c, true)),
            (5, 2) => Ok(texel("scale", c, false)),
            _ => Err(format!("fetch from binding {b} with {} coordinates", c.len())),
        }
    }
    fn buf_load(&mut self, b: u32, path: &[u32], d: &mut Vec<String>) -> R<V> {
        if b != 2 || path.len() != 1 {
            return Err(format!("storage-buffer load from binding {b} path {path:?}"));
        }
        let i = path[0] as u64;
        if i >= self.packed_len {
            d.push(format!("t_weight_packed[{i}] read past the end ({})", self.packed_len));
        }
        Ok(match self.packed.get(&i) {
            Some(l) => V::vec(l.to_vec()),
            None => V::vec((0..4).map(|l| V::atom(format!("unwritten({i}.{l})"))).collect()),
        })
    }
    fn buf_store(&mut self, b: u32, _p: &[u32], _v: &V, _d: &mut Vec<String>) -> R<()> {
        Err(format!("store to read-only binding {b}"))
    }
    fn image_write(&mut self, b: u32, _c: &[i32], _t: &V, _d: &mut Vec<String>) -> R<()> {
        if b == 0 { Ok(()) } else { Err(format!("image write to binding {b}")) }
    }
    fn push_name(&self, m: u32) -> String {
        ["stride_h", "stride_w", "padding_h", "padding_w", "activation_a", "activation_b", "residual_alpha"]
            .get(m as usize)
            .unwrap_or(&"?")
            .to_string()
    }
    fn extent(&self, b: u32) -> Option<Vec<i64>> {
        let s = &self.s;
        let n4 = s.n4() as i64;
        match b {
            0 | 4 => Some(vec![s.wout as i64, s.hout as i64, n4]),
            1 => Some(vec![s.in_w as i64, s.in_h as i64, s.c4() as i64]),
            3 | 5 => Some(vec![n4, 1]),
            _ => None,
        }
    }
}

pub struct PackIo {
    pub s: Shape,
    pub out: Packed,
    pub out_len: u64,
}

impl Io for PackIo {
    fn name(&self, b: u32) -> String {
        ["t_weight_packed", "t_weight_src"].get(b as usize).unwrap_or(&"?").to_string()
    }
    fn fetch(&mut self, b: u32, _c: &[i32], _d: &mut Vec<String>) -> R<V> {
        Err(format!("image fetch from binding {b} in the pack shader"))
    }
    fn buf_load(&mut self, b: u32, path: &[u32], d: &mut Vec<String>) -> R<V> {
        if b != 1 || path.len() != 1 {
            return Err(format!("storage-buffer load from binding {b} path {path:?}"));
        }
        let s = &self.s;
        let i = path[0] as u64;
        let taps = s.kh as u64 * s.kw as u64;
        let len = s.cout as u64 * s.cin as u64 * taps;
        if i >= len {
            d.push(format!("t_weight_src[{i}] read past the end ({len})"));
        }
        let (n, c, tap) = (i / (s.cin as u64 * taps), i / taps % s.cin as u64, i % taps);
        Ok(V::atom(format!("w({n},{c},{tap})")))
    }
    fn buf_store(&mut self, b: u32, path: &[u32], v: &V, d: &mut Vec<String>) -> R<()> {
        if b != 0 || path.len() != 1 {
            return Err(format!("storage-buffer store to binding {b} path {path:?}"));
        }
        let i = path[0] as u64;
        if i >= self.out_len {
            d.push(format!("t_weight_packed[{i}] written past the end ({})", self.out_len));
        }
        let lanes = v.comps()?;
        let arr = [lanes[0].clone(), lanes[1].clone(), lanes[2].clone(), lanes[3].clone()];
        if self.out.insert(i, arr).is_some() {
            d.push(format!("t_weight_packed[{i}] written twice"));
        }
        Ok(())
    }
    fn image_write(&mut self, b: u32, _c: &[i32], _t: &V, _d: &mut Vec<String>) -> R<()> {
        Err(format!("image write to binding {b} in the pack shader"))
    }
    fn push_name(&self, m: u32) -> String {
        ["dims0", "dims1"].get(m as usize).unwrap_or(&"?").to_string()
    }
    fn extent(&self, _b: u32) -> Option<Vec<i64>> {
        None
    }
}

fn ivec4(a: u32, b: u32, c: u32, d: u32) -> V {
    V::vec(vec![V::I(a), V::I(b), V::I(c), V::I(d)])
}
fn uvec3(a: u32, b: u32, c: u32) -> V {
    V::vec(vec![V::I(a), V::I(b), V::I(c)])
}

pub struct ConvRun {
    pub events: Vec<String>,
    /// Workgroup accesses (interval, agent, uvec4, write), for the `races` comparison.
    pub shared: std::collections::BTreeSet<(u32, crate::interp::Agent, u32, bool)>,
    pub diags: Vec<String>,
    pub cov: crate::interp::Coverage,
}

/// Interpret one work group of a conv2d_wmma module.
#[allow(clippy::too_many_arguments)]
pub fn run_conv(
    m: &Module,
    s: &Shape,
    epi: &Epi,
    wg_size: u32,
    sg_size: u32,
    wg: [u32; 3],
    ngroups: [u32; 3],
    packed: Rc<Packed>,
    packed_len: u64,
) -> R<ConvRun> {
    run_conv_opts(m, s, epi, wg_size, sg_size, wg, ngroups, packed, packed_len, false, None)
}

/// Item 9's options: `log_data` adds the data image fetches, buffer loads and coopMatLoads
/// move (`"data"`, labels); `num` runs the numeric pass (`num.rs`) instead of the symbolic one,
/// with input element labels mapped to f16 bits by the given function and coopMatMulAdd
/// computed by the given implementation. tv's own checks use neither.
#[allow(clippy::too_many_arguments)]
pub fn run_conv_opts(
    m: &Module,
    s: &Shape,
    epi: &Epi,
    wg_size: u32,
    sg_size: u32,
    wg: [u32; 3],
    ngroups: [u32; 3],
    packed: Rc<Packed>,
    packed_len: u64,
    log_data: bool,
    num: Option<(&mut dyn FnMut(&str) -> R<u16>, &dyn crate::num::MmaModel)>,
) -> R<ConvRun> {
    let spec: Spec = [
        (0, wg_size),
        (1, 1),
        (2, 1),
        (3, epi.has_act as u32),
        (4, epi.act_op),
        (5, epi.has_res as u32),
        (6, epi.has_scale as u32),
        (7, epi.res_op),
        (8, s.cin),
        (9, s.kh),
        (10, s.kw),
        (11, s.dh),
        (12, s.dw),
    ]
    .into_iter()
    .collect();
    let prog = Prog::new(m, &spec)?;
    let mut io = ConvIo { s: *s, packed, packed_len };
    let mut mach = Machine::new(&prog, &mut io)?;
    mach.log_data = log_data;
    if let Some((label, mma)) = num {
        mach.num = Some(crate::interp::NumCtx::new(label, mma));
    }
    // in_sizes (binding 6), out_sizes (binding 7): WHCN, batch 1 (Host.lean, `Corresponds`)
    let ubo_in = mach.var(crate::interp::sc::UNIFORM, Some(6)).ok_or("no in_sizes")?;
    let ubo_out = mach.var(crate::interp::sc::UNIFORM, Some(7)).ok_or("no out_sizes")?;
    let push = mach.var(crate::interp::sc::PUSH_CONSTANT, None).ok_or("no push constants")?;
    mach.uniforms.insert(ubo_in, V::vec(vec![ivec4(s.in_w, s.in_h, s.cin, 1)]));
    mach.uniforms.insert(ubo_out, V::vec(vec![ivec4(s.wout, s.hout, s.cout, 1)]));
    // stride_h, stride_w, padding_h, padding_w, activation_a, activation_b, residual_alpha
    mach.uniforms.insert(
        push,
        V::vec(vec![V::I(s.sh), V::I(s.sw), V::I(s.ph), V::I(s.pw), V::F(0.5), V::F(6.0), V::F(0.25)]),
    );
    let mut invs: Vec<Inv> = Vec::new();
    for lid in 0..wg_size {
        let sg = lid / sg_size;
        let b: HashMap<u32, V> = [
            (27, uvec3(lid, 0, 0)), // LocalInvocationId
            (40, V::I(sg)),         // SubgroupId
            (26, uvec3(wg[0], wg[1], wg[2])),
            (24, uvec3(ngroups[0], ngroups[1], ngroups[2])),
        ]
        .into_iter()
        .collect();
        invs.push(mach.new_inv(lid, sg, format!("\"inv\":{lid}"), &b)?);
    }
    mach.run_group(&mut invs)?;
    Ok(ConvRun { events: mach.events, shared: mach.shared_log, diags: mach.diags, cov: mach.cov })
}

pub struct PackRun {
    pub events: Vec<String>,
    pub diags: Vec<String>,
    pub cov: crate::interp::Coverage,
    pub packed: Packed,
}

/// Interpret the pack shader for gl_GlobalInvocationID = (x, y), x0 <= x < x1, y < y_end.
/// Invocations do not interact (no shared memory, no barriers), so each runs on its own.
pub fn run_pack(m: &Module, s: &Shape, p: u32, x0: u32, x1: u32, y_end: u32, local: [u32; 2]) -> R<PackRun> {
    run_pack_opts(m, s, p, x0, x1, y_end, local, false)
}

/// `run_pack` with item 9's `log_data` option (see `run_conv_opts`).
#[allow(clippy::too_many_arguments)]
pub fn run_pack_opts(m: &Module, s: &Shape, p: u32, x0: u32, x1: u32, y_end: u32, local: [u32; 2], log_data: bool) -> R<PackRun> {
    let spec: Spec = [(0, local[0]), (1, local[1]), (2, 1)].into_iter().collect();
    let prog = Prog::new(m, &spec)?;
    let out_len = p as u64 * s.n4() * 4;
    let mut io = PackIo { s: *s, out: HashMap::new(), out_len };
    let (events, diags, cov) = {
        let mut mach = Machine::new(&prog, &mut io)?;
        mach.log_data = log_data;
        let push = mach.var(crate::interp::sc::PUSH_CONSTANT, None).ok_or("no push constants")?;
        // dims0 = (C_out, C_in, K_h, K_w), dims1.x = packed K rows (Host.lean, `Corresponds.pack`)
        mach.uniforms.insert(push, V::vec(vec![ivec4(s.cout, s.cin, s.kh, s.kw), ivec4(p, 0, 0, 0)]));
        for x in x0..x1 {
            for y in 0..y_end {
                let b: HashMap<u32, V> = [(28, uvec3(x, y, 0))].into_iter().collect();
                let mut inv = mach.new_inv(0, 0, format!("\"g\":[{x},{y}]"), &b)?;
                mach.run(&mut inv)?;
                if inv.status != crate::interp::Status::Done {
                    return Err("pack invocation stopped at a barrier".into());
                }
            }
        }
        (std::mem::take(&mut mach.events), std::mem::take(&mut mach.diags), mach.cov.clone())
    };
    Ok(PackRun { events, diags, cov, packed: io.out })
}

/// The key of an event for aligning the two passes: everything before its value fields.
fn event_key(e: &str) -> &str {
    let cut = [",\"val\":", ",\"data\":", ",\"res\":", ",\"num\":"]
        .iter()
        .filter_map(|k| e.find(k))
        .min()
        .unwrap_or(e.len() - 1);
    &e[..cut]
}

/// Append the numeric pass's `"num"` fields to the events of the symbolic pass of the same work
/// group: the two logs must have the same events in the same order (data do not steer control
/// flow: a branch on data is an error in both passes).
pub fn merge_num(sym: &mut [String], num: &[String]) -> R<usize> {
    if sym.len() != num.len() {
        return Err(format!("numeric pass: {} events, symbolic pass {}", num.len(), sym.len()));
    }
    let mut n = 0;
    for (k, (s, x)) in sym.iter_mut().zip(num).enumerate() {
        if event_key(s) != event_key(x) {
            return Err(format!("numeric pass event {k} {} differs from the symbolic {}", event_key(x), event_key(s)));
        }
        if let Some(i) = x.find(",\"num\":") {
            let field = &x[i..x.len() - 1];
            s.insert_str(s.len() - 1, field);
            n += 1;
        }
    }
    Ok(n)
}

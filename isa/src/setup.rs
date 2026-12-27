//! What the driver sets up before a wave starts (trusted, see docs/FINDINGS-item9.md): the
//! SGPR arguments, v0, EXEC, the descriptor set, the resources behind it, and the data.
//!
//! SGPR order (ISA guide 3.5.3.4, CS SGPR load: user data first, then the work-group ids, then
//! the tg_size word) with RADV's user data, as the ACO `p_startpgm` line of each dump lists them
//! (`isa/results/780m/2026-12-16/abi.txt`): s[0:1] ring offsets, s2 descriptor set 0 (low 32 bits
//! of its address; the shader supplies the high half 0xffff8000), the inlined push-constant
//! dwords, then for the conv kernel num_workgroups x, y, z, then work-group id x, y, z (pack:
//! x, y), then (conv) tg_size = {first_wave, 6'h0, wave_id_in_group[4:0], 2'h0,
//! ordered_append_term[11:0], workgroup_size_in_waves[5:0]}.
//!
//! v0 = local id x | y << 10 | z << 20 (the NIR `load_vector_arg_amd` upper bound 63 / 7175 =
//! 7 + 7 * 2^10 and the shaders' own unpacking), lane l of wave w = local invocation index
//! w * wave_size + l, EXEC = all invocations of the wave (3.5.1).
//!
//! Descriptor set layout (byte offset of each binding), deduced from the scalar loads of the
//! dumped ISAs and the descriptor sizes (storage image 32 B, combined image sampler 64 B,
//! buffers 16 B): conv: b0 0, b1 32, b3 96, b4 160, b5 224, b2 288, b6 304, b7 320; pack: b0 0,
//! b1 16. A wrong offset gives a resource of the wrong binding and is an error.

use std::collections::HashMap;
use std::rc::Rc;

use crate::machine::*;

pub const SET_LO: u32 = 0x0010_0000;
pub const SET_ADDR: u64 = 0xffff_8000_0000_0000 | SET_LO as u64;

/// Index coding of input elements: every label gets a distinct normal f16 value.
#[derive(Default)]
pub struct Coder {
    code: HashMap<String, u16>,
    label: HashMap<u16, Rc<str>>,
    next: u32,
}

impl Coder {
    pub fn code(&mut self, l: &str) -> R<(u16, Rc<str>)> {
        if let Some(c) = self.code.get(l) {
            return Ok((*c, self.label[c].clone()));
        }
        // normal f16 values, exponents taken middle-out from 1.0 (15, 14, 16, 13, 17, ..., 1, 29,
        // 30), positive before negative per exponent, so products and sums of a few codes stay
        // normal (61440 codes)
        let i = self.next;
        if i >= 61440 {
            return Err("more than 61440 distinct labels: the index coding is exhausted".into());
        }
        self.next += 1;
        let blk = i / 2048;
        let e: i32 = match blk {
            0 => 15,
            b if b <= 28 => {
                let k = (b as i32 + 1) / 2;
                if b % 2 == 1 { 15 - k } else { 15 + k }
            }
            _ => 30,
        };
        let r = i % 2048;
        let sign = if r >= 1024 { 0x8000u16 } else { 0 };
        let bits = sign | (e as u16) << 10 | (r % 1024) as u16;
        let rc: Rc<str> = l.into();
        self.code.insert(l.to_string(), bits);
        self.label.insert(bits, rc.clone());
        Ok((bits, rc))
    }
    pub fn label_of(&self, bits: u16) -> Rc<str> {
        if bits == 0 {
            return "0".into();
        }
        match self.label.get(&bits) {
            Some(l) => l.clone(),
            None => format!("?{bits:04x}").into(),
        }
    }
    pub fn count(&self) -> u32 {
        self.next
    }
}

pub fn image(b: u32, name: &str, offset: u32, size: u32, dims: Vec<u64>) -> Binding {
    Binding { binding: b, name: name.into(), offset, size, kind: ResKind::Image { dims } }
}
pub fn buffer(b: u32, name: &str, offset: u32, len: u64) -> Binding {
    Binding { binding: b, name: name.into(), offset, size: 16, kind: ResKind::Buffer { len } }
}
pub fn ubo(b: u32, name: &str, offset: u32) -> Binding {
    Binding { binding: b, name: name.into(), offset, size: 16, kind: ResKind::Ubo }
}

/// Shape of a conv dispatch, in tv's field names.
#[derive(Clone, Copy, Debug, Default)]
pub struct ConvDims {
    pub in_w: u64,
    pub in_h: u64,
    pub cin: u64,
    pub wout: u64,
    pub hout: u64,
    pub cout: u64,
    pub n4: u64,
    pub c4: u64,
    /// f16vec4 elements of the packed weight buffer
    pub packed_len: u64,
    /// width of the bias / scale texture
    pub bias_w: u64,
}

pub fn conv_bindings(d: &ConvDims) -> Vec<Binding> {
    vec![
        image(0, "t_out", 0, 32, vec![d.wout, d.hout, d.n4]),
        image(1, "t_in", 32, 64, vec![d.in_w, d.in_h, d.c4]),
        image(3, "t_bias", 96, 64, vec![d.bias_w, 1]),
        image(4, "t_residual", 160, 64, vec![d.wout, d.hout, d.n4]),
        image(5, "t_scale", 224, 64, vec![d.bias_w, 1]),
        buffer(2, "t_weight_packed", 288, d.packed_len * 8),
        ubo(6, "in_sizes", 304),
        ubo(7, "out_sizes", 320),
    ]
}

/// Conv work group: wg_size invocations in waves of 32; `push` = the inlined push dwords.
pub fn conv_setup(d: &ConvDims, wg_size: u32, push: &[u32], ngroups: [u32; 3], wg: [u32; 3], lds_size: u32) -> Setup {
    let waves = wg_size / 32;
    let mut sgprs = Vec::new();
    let mut v0 = Vec::new();
    let mut exec = Vec::new();
    for w in 0..waves {
        let mut s: Vec<(u16, u32)> = vec![(0, 0), (1, 0), (2, SET_LO)];
        let mut i = 3u16;
        for p in push {
            s.push((i, *p));
            i += 1;
        }
        for k in 0..3 {
            s.push((i, ngroups[k]));
            i += 1;
        }
        for k in 0..3 {
            s.push((i, wg[k]));
            i += 1;
        }
        let tg = (if w == 0 { 1u32 << 31 } else { 0 }) | (w << 20) | waves;
        s.push((i, tg));
        sgprs.push(s);
        v0.push((0..32).map(|l| w * 32 + l).collect());
        exec.push(0xffff_ffffu64);
    }
    Setup { lanes: 32, waves, sgprs, v0, exec, lds_size, bindings: conv_bindings(d), set_addr: SET_ADDR, set_bytes: 336 }
}

/// Pack work group (local size `local`, one wave of `lanes`): push dims0 (C_out, C_in, K_h,
/// K_w) and dims1.x (packed K rows).
pub fn pack_setup(push5: [u32; 5], local: [u32; 2], lanes: usize, wg: [u32; 2], src_len: u64, dst_len: u64) -> Setup {
    let mut s: Vec<(u16, u32)> = vec![(0, 0), (1, 0), (2, SET_LO)];
    for (i, p) in push5.iter().enumerate() {
        s.push((3 + i as u16, *p));
    }
    s.push((8, wg[0]));
    s.push((9, wg[1]));
    let n = (local[0] * local[1]) as usize;
    let v0: Vec<u32> = (0..n as u32).map(|l| (l % local[0]) | (l / local[0]) << 10).collect();
    let exec = if n == 64 { u64::MAX } else { (1u64 << n) - 1 };
    Setup {
        lanes,
        waves: 1,
        sgprs: vec![s],
        v0: vec![v0],
        exec: vec![exec],
        lds_size: 0,
        bindings: vec![buffer(0, "t_weight_packed", 0, dst_len), buffer(1, "t_weight_src", 16, src_len)],
        set_addr: SET_ADDR,
        set_bytes: 32,
    }
}

// ------------------------------------------------------------------ labelled data (item 3)

/// Labels as tv's `kernel.rs` gives them: texel lane l of input texel (x, y, z) is
/// `in(x,y,4z+l)`, `res(..)` likewise, bias / scale texel (x, y) lane l `bias(x,y,l)` /
/// `scale(x,y,l)`, weight element i = (n * C_in + c) * taps + tap is `w(n,c,tap)`, an unwritten
/// packed element `unwritten(i.l)`.
pub struct LabelEnv {
    pub coder: Coder,
    pub cin: u64,
    pub taps: u64,
    /// packed weight buffer bytes written by the pack (byte offset -> 16-bit element)
    pub packed: HashMap<u64, u16>,
    pub pack_twice: Vec<String>,
    pub ubos: HashMap<u32, [u32; 4]>,
    pub out: HashMap<Vec<i64>, [u16; 4]>,
    pub conv_mode: bool,
}

impl LabelEnv {
    pub fn new(cin: u64, taps: u64) -> LabelEnv {
        LabelEnv { coder: Coder::default(), cin, taps, packed: HashMap::new(), pack_twice: Vec::new(), ubos: HashMap::new(), out: HashMap::new(), conv_mode: false }
    }
}

impl Env for LabelEnv {
    fn texel(&mut self, b: u32, c: &[i64]) -> R<([u16; 4], Option<[Rc<str>; 4]>)> {
        let mut bits = [0u16; 4];
        let mut labs: Vec<Rc<str>> = Vec::new();
        for l in 0..4 {
            let name = match (b, c.len()) {
                (1, 3) => format!("in({},{},{})", c[0], c[1], 4 * c[2] + l),
                (4, 3) => format!("res({},{},{})", c[0], c[1], 4 * c[2] + l),
                (3, 2) => format!("bias({},{},{l})", c[0], c[1]),
                (5, 2) => format!("scale({},{},{l})", c[0], c[1]),
                _ => return Err(format!("image read of binding {b} with {} coordinates", c.len())),
            };
            let (code, rc) = self.coder.code(&name)?;
            bits[l as usize] = code;
            labs.push(rc);
        }
        Ok((bits, Some([labs[0].clone(), labs[1].clone(), labs[2].clone(), labs[3].clone()])))
    }
    fn store_texel(&mut self, b: u32, c: &[i64], t: [u16; 4]) -> R<()> {
        if b != 0 {
            return Err(format!("image store to binding {b}"));
        }
        self.out.insert(c.to_vec(), t);
        Ok(())
    }
    fn buf_read16(&mut self, b: u32, off: u64) -> R<(u16, Option<Rc<str>>)> {
        if self.conv_mode {
            if b != 2 {
                return Err(format!("buffer read of binding {b}"));
            }
            match self.packed.get(&off) {
                Some(v) => Ok((*v, Some(self.coder.label_of(*v)))),
                None => {
                    let (c, l) = self.coder.code(&format!("unwritten({}.{})", off / 8, off % 8 / 2))?;
                    Ok((c, Some(l)))
                }
            }
        } else {
            if b != 1 {
                return Err(format!("pack: buffer read of binding {b}"));
            }
            let i = off / 2;
            let (n, c, tap) = (i / (self.cin * self.taps), i / self.taps % self.cin, i % self.taps);
            let (code, l) = self.coder.code(&format!("w({n},{c},{tap})"))?;
            Ok((code, Some(l)))
        }
    }
    fn buf_write16(&mut self, b: u32, off: u64, v: u16) -> R<()> {
        if self.conv_mode || b != 0 {
            return Err(format!("buffer write to binding {b}"));
        }
        if self.packed.insert(off, v).is_some() {
            self.pack_twice.push(format!("t_weight_packed byte {off} written twice"));
        }
        Ok(())
    }
    fn ubo(&self, b: u32) -> R<[u32; 4]> {
        self.ubos.get(&b).copied().ok_or_else(|| format!("no UBO at binding {b}"))
    }
    fn label_of(&self, bits: u16) -> Rc<str> {
        self.coder.label_of(bits)
    }
    fn labelled(&self) -> bool {
        true
    }
}

// ------------------------------------------------------------------ concrete data (item 4)

pub struct DataEnv<'d> {
    pub s: &'d probes::conv::Shape,
    pub d: &'d probes::conv::Data,
    /// packed weight buffer (16-bit elements), initialised to 0xA5A5 as probes does
    pub packed: Vec<u16>,
    pub bias: Vec<u16>,
    pub ubos: HashMap<u32, [u32; 4]>,
    pub out: HashMap<(i64, i64, i64), [u16; 4]>,
    pub conv_mode: bool,
    pub twice: u64,
    /// which packed halves the pack wrote (and how often)
    pub packed_w: Vec<u8>,
}

impl Env for DataEnv<'_> {
    fn texel(&mut self, b: u32, c: &[i64]) -> R<([u16; 4], Option<[Rc<str>; 4]>)> {
        let s = self.s;
        let mut t = [0u16; 4];
        match (b, c.len()) {
            (1, 3) | (4, 3) => {
                for l in 0..4 {
                    let ch = 4 * c[2] as usize + l;
                    if c[0] < 0 || c[1] < 0 || c[0] as usize >= s.w || c[1] as usize >= s.h {
                        return Err(format!("input texel {c:?} outside the image"));
                    }
                    t[l] = if ch < s.cin { self.d.inp_at(s, ch, c[1] as usize, c[0] as usize) } else { 0 };
                }
            }
            (3, 2) | (5, 2) => {
                for l in 0..4 {
                    let i = 4 * c[0] as usize + l;
                    if c[1] != 0 || i >= self.bias.len() {
                        return Err(format!("bias texel {c:?} outside the texture"));
                    }
                    t[l] = self.bias[i];
                }
            }
            _ => return Err(format!("image read of binding {b}")),
        }
        Ok((t, None))
    }
    fn store_texel(&mut self, b: u32, c: &[i64], t: [u16; 4]) -> R<()> {
        if b != 0 {
            return Err(format!("image store to binding {b}"));
        }
        if self.out.insert((c[0], c[1], c[2]), t).is_some() {
            self.twice += 1;
        }
        Ok(())
    }
    fn buf_read16(&mut self, b: u32, off: u64) -> R<(u16, Option<Rc<str>>)> {
        if self.conv_mode {
            if b != 2 {
                return Err(format!("buffer read of binding {b}"));
            }
            Ok((self.packed[(off / 2) as usize], None))
        } else {
            if b != 1 {
                return Err(format!("pack: buffer read of binding {b}"));
            }
            Ok((self.d.wt[(off / 2) as usize], None))
        }
    }
    fn buf_write16(&mut self, b: u32, off: u64, v: u16) -> R<()> {
        if self.conv_mode || b != 0 {
            return Err(format!("buffer write to binding {b}"));
        }
        self.packed[(off / 2) as usize] = v;
        self.packed_w[(off / 2) as usize] = self.packed_w[(off / 2) as usize].saturating_add(1);
        Ok(())
    }
    fn ubo(&self, b: u32) -> R<[u32; 4]> {
        self.ubos.get(&b).copied().ok_or_else(|| format!("no UBO at binding {b}"))
    }
    fn label_of(&self, bits: u16) -> Rc<str> {
        format!("{bits:04x}").into()
    }
    fn labelled(&self) -> bool {
        false
    }
}

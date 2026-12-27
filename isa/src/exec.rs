//! Instruction semantics. Every mnemonic the interpreter executes is in `CITE` with the section
//! and page of the RDNA3 ISA guide (February 2023) whose pseudo-code it follows, except
//! s_waitcnt_depctr, which the guide does not describe (page 0; its public sources are given at
//! its entry); a mnemonic not in the table, or an operand form not handled below, is an error
//! (never skipped).

use std::collections::BTreeSet;
use std::rc::Rc;

use probes::model::F32;

use crate::asm::{Half, Inst, Op, Opnd, Src, EXEC_LO, NULL, VCC_LO};
use crate::machine::*;

/// (mnemonic, guide section, page). Chapter 16 pages are those of the opcode's entry.
pub const CITE: &[(&str, &str, u32)] = &[
    ("buffer_load_b64", "16.16 MUBUF; 9.4 buffer addressing", 542),
    ("buffer_load_d16_b16", "16.16 MUBUF", 544),
    ("buffer_load_d16_hi_b16", "16.16 MUBUF", 545),
    ("buffer_store_b64", "16.16 MUBUF", 543),
    ("ds_load_b64", "16.15 LDS & GDS; 12.5 LDS", 527),
    ("ds_load_u16_d16", "16.15 LDS & GDS", 532),
    ("ds_load_u16_d16_hi", "16.15 LDS & GDS", 532),
    ("ds_store_2addr_stride64_b32", "16.15 LDS & GDS", 505),
    ("ds_store_b128", "16.15 LDS & GDS", 536),
    ("image_load", "16.18 MIMG; 10.1 image instructions (DMASK field), 10.1.2 D16", 558),
    ("image_store", "16.18 MIMG; 10 image memory", 559),
    ("s_abs_i32", "16.3 SOP1", 213),
    ("s_addk_i32", "16.2 SOPK", 203),
    ("s_add_u32", "16.1 SOP2", 188),
    ("s_and_b32", "16.1 SOP2", 193),
    ("s_and_b64", "16.1 SOP2", 193),
    ("s_and_not1_b32", "16.1 SOP2", 195),
    ("s_and_not1_b64", "16.1 SOP2", 196),
    ("s_and_saveexec_b32", "16.3 SOP1", 217),
    ("s_and_saveexec_b64", "16.3 SOP1", 217),
    ("s_ashr_i32", "16.1 SOP2", 191),
    ("s_barrier", "16.5 SOPP; 5.5 barriers", 245),
    ("s_bfe_u32", "16.1 SOP2", 196),
    ("s_bfm_b32", "16.1 SOP2", 197),
    ("s_bfm_b64", "16.1 SOP2", 197),
    ("s_bitset0_b32", "16.3 SOP1", 212),
    ("s_branch", "16.5 SOPP", 240),
    ("s_brev_b32", "16.3 SOP1", 208),
    ("s_buffer_load_b128", "16.6 SMEM; 8 scalar memory", 248),
    ("s_buffer_load_b64", "16.6 SMEM; 8 scalar memory", 248),
    ("s_cbranch_execz", "16.5 SOPP", 242),
    ("s_cbranch_scc0", "16.5 SOPP", 240),
    ("s_cbranch_scc1", "16.5 SOPP", 240),
    ("s_clause", "16.5 SOPP (performance hint, no effect on results)", 234),
    ("s_cmp_eq_i32", "16.4 SOPC", 229),
    ("s_cmp_ge_u32", "16.4 SOPC", 231),
    ("s_cmpk_ge_u32", "16.2 SOPK", 202),
    ("s_cmp_lt_u32", "16.4 SOPC", 231),
    ("s_cselect_b32", "16.1 SOP2", 198),
    ("s_delay_alu", "16.5 SOPP; 5.7 (optional, not necessary for correct operation)", 236),
    ("s_endpgm", "16.5 SOPP (implicit s_waitcnt 0)", 243),
    ("s_load_b128", "16.6 SMEM; 8 scalar memory", 246),
    ("s_load_b256", "16.6 SMEM; 8 scalar memory", 247),
    ("s_lshl_b32", "16.1 SOP2", 190),
    ("s_lshr_b32", "16.1 SOP2", 190),
    ("s_mov_b32", "16.3 SOP1", 208),
    ("s_mov_b64", "16.3 SOP1", 208),
    ("s_movk_i32", "16.2 SOPK", 200),
    ("s_mul_hi_u32", "16.1 SOP2", 198),
    ("s_mul_i32", "16.1 SOP2", 198),
    ("s_mulk_i32", "16.2 SOPK", 203),
    ("s_nop", "16.5 SOPP (wait states only)", 233),
    ("s_nor_b32", "16.1 SOP2", 195),
    ("s_nor_b64", "16.1 SOP2", 195),
    ("s_or_b32", "16.1 SOP2", 193),
    ("s_or_b64", "16.1 SOP2", 194),
    ("s_sendmsg", "16.5 SOPP; MSG_DEALLOC_VGPRS: VGPRs unusable afterwards", 245),
    ("s_sub_i32", "16.1 SOP2", 188),
    ("s_waitcnt", "16.5 SOPP; 5.6 data dependency resolution", 238),
    // page 0: not in the guide (its opcode tables have no entry; 5.2 names S_WAIT_DEPCTR only in
    // the clause rules). Sources: the field layout of the immediate in LLVM's
    // llvm/lib/Target/AMDGPU/Utils/AMDGPUAsmUtils.cpp (DepCtrInfo: va_vdst 15:12, va_sdst 11:9,
    // va_ssrc 8, hold_cnt 7, vm_vsrc 4:2, va_vcc 1, sa_sdst 0; a field at its maximum does not
    // wait) and Mesa 26.1.1 src/amd/compiler/aco_ir.cpp parse_depctr_wait (lines 1590-1597);
    // ACO emits 0x0fff (va_vdst = 0: wait for every VALU instruction in flight to write its
    // VGPR result) and 0xfffd (va_vcc = 0: wait for in-flight VALU writes of VCC) to resolve
    // GFX11 VALU hazards (aco_insert_NOPs.cpp, e.g. lines 1475, 1482, 1507-1522).
    ("s_waitcnt_depctr", "not in the guide; LLVM AMDGPUAsmUtils.cpp DepCtrInfo and Mesa 26.1.1 aco_ir.cpp parse_depctr_wait: 0x0fff (va_vdst=0) and 0xfffd (va_vcc=0) wait for in-flight VALU writes", 0),
    ("s_xor_b32", "16.1 SOP2", 194),
    ("v_add3_u32", "16.12 VOP3", 421),
    ("v_add_f32_e32", "16.7 VOP2", 250),
    ("v_add_lshl_u32", "16.12 VOP3", 418),
    ("v_add_nc_u32_e32", "16.7 VOP2", 258),
    ("v_add_nc_u32_e64", "16.7 VOP2 (VOP3 form); 7.2.3.1 clamp: unsigned saturation", 258),
    ("v_and_b32_e32", "16.7 VOP2", 256),
    ("v_and_or_b32", "16.12 VOP3", 422),
    ("v_bfe_u32", "16.12 VOP3", 408),
    ("v_cmp_eq_i32_e32", "16.9 VOPC", 313),
    ("v_cmp_eq_i32_e64", "16.9 VOPC", 313),
    ("v_cmp_gt_f32_e32", "16.9 VOPC", 302),
    ("v_cmp_gt_f32_e64", "16.9 VOPC; 7.2.2.1 abs", 302),
    ("v_cmp_gt_i32_e32", "16.9 VOPC", 314),
    ("v_cmp_gt_u32_e32", "16.9 VOPC", 316),
    ("v_cmp_gt_u32_e64", "16.9 VOPC", 316),
    ("v_cmp_le_i32_e32", "16.9 VOPC", 313),
    ("v_cmp_le_i32_e64", "16.9 VOPC", 313),
    ("v_cmp_le_u32_e32", "16.9 VOPC", 316),
    ("v_cmp_le_u32_e64", "16.9 VOPC", 316),
    ("v_cmp_lt_f16_e32", "16.9 VOPC; 7.4 16-bit VGPR halves", 296),
    ("v_cmp_lt_f32_e64", "16.9 VOPC; 7.2.2.1 abs", 301),
    ("v_cmp_neq_f16_e32", "16.9 VOPC", 300),
    ("v_cmp_neq_f32_e32", "16.9 VOPC", 304),
    ("v_cmpx_le_u32_e32", "16.9 VOPC (writes EXEC only)", 342),
    ("v_cndmask_b16", "16.12 VOP3", 425),
    ("v_cndmask_b32_e32", "16.7 VOP2", 250),
    ("v_cndmask_b32_e64", "16.7 VOP2 (VOP3 form: mask in SRC2)", 250),
    ("v_cvt_f16_f32_e32", "16.8 VOP1", 268),
    ("v_cvt_f32_f16_e32", "16.8 VOP1", 268),
    ("v_cvt_f32_u32_e32", "16.8 VOP1", 267),
    ("v_cvt_u32_f32_e32", "16.8 VOP1", 267),
    ("v_dual_add_f32", "16.11 VOPD; 7.6 dual issue", 360),
    ("v_dual_add_nc_u32", "16.11 VOPD", 363),
    ("v_dual_and_b32", "16.11 VOPD", 363),
    ("v_dual_cndmask_b32", "16.11 VOPD (VCC_LO select)", 361),
    ("v_dual_lshlrev_b32", "16.11 VOPD", 363),
    ("v_dual_mov_b32", "16.11 VOPD", 361),
    ("v_dual_mul_f32", "16.11 VOPD", 360),
    ("v_fma_mix_f32", "16.10 VOP3P", 357),
    ("v_lshl_add_u32", "16.12 VOP3", 418),
    ("v_lshl_or_b32", "16.12 VOP3", 422),
    ("v_lshlrev_b32_e32", "16.7 VOP2", 255),
    ("v_lshrrev_b32_e32", "16.7 VOP2", 256),
    ("v_mad_i32_i24", "16.12 VOP3", 405),
    ("v_mad_u32_u24", "16.12 VOP3", 406),
    ("v_max_i32_e32", "16.7 VOP2", 255),
    ("v_mbcnt_lo_u32_b32", "16.12 VOP3", 435),
    ("v_min_u32_e32", "16.7 VOP2", 255),
    ("v_mov_b16_e32", "16.8 VOP1; 7.4", 272),
    ("v_mov_b32_e32", "16.8 VOP1", 265),
    ("v_mul_f32_e32", "16.7 VOP2", 252),
    ("v_mul_hi_u32", "16.12 VOP3", 440),
    ("v_mul_lo_u32", "16.12 VOP3", 440),
    ("v_mul_u32_u24_e32", "16.7 VOP2", 252),
    ("v_pack_b32_f16", "16.12 VOP3", 434),
    ("v_pk_fma_f16", "16.10 VOP3P; 7.5 packed math", 353),
    ("v_pk_max_f16", "16.10 VOP3P; 7.5", 354),
    ("v_pk_min_f16", "16.10 VOP3P; 7.5", 354),
    ("v_pk_mul_f16", "16.10 VOP3P; 7.5", 354),
    ("v_rcp_f32_e32", "16.8 VOP1 (1 ULP; modelled correctly rounded)", 275),
    ("v_readfirstlane_b32", "16.8 VOP1", 265),
    ("v_rndne_f32_e32", "16.8 VOP1", 273),
    ("v_sub_nc_u32_e32", "16.7 VOP2", 258),
    ("v_subrev_nc_u32_e32", "16.7 VOP2", 259),
    ("v_wmma_f32_16x16x16_f16", "16.10 VOP3P; 7.9 WMMA (layout p.75), item-4 fitted model", 358),
    ("v_xor_b32_e32", "16.7 VOP2", 256),
];

pub fn cite(mn: &str) -> Option<(&'static str, u32)> {
    CITE.iter().find(|(m, _, _)| *m == mn).map(|(_, s, p)| (*s, *p))
}

/// The modifiers the semantics of `mn` read: (those that must be present, those that may be).
/// - Buffers: only offen addressing is modelled. Scalar loads: none, not even an immediate offset
///   next to the offset operand (8.1.1 adds both).
/// - Images: unorm must be set on stores (10.1, table 48); loads without it are not modelled.
fn modifiers(mn: &str) -> (&'static [&'static str], &'static [&'static str]) {
    match mn {
        "buffer_load_b64" | "buffer_load_d16_b16" | "buffer_load_d16_hi_b16" | "buffer_store_b64" => (&["offen"], &["offset"]),
        "ds_load_b64" | "ds_load_u16_d16" | "ds_load_u16_d16_hi" | "ds_store_b128" => (&[], &["offset"]),
        "ds_store_2addr_stride64_b32" => (&[], &["offset0", "offset1"]),
        "image_load" => (&["dmask", "dim", "unorm"], &["d16"]),
        "image_store" => (&["dmask", "dim", "unorm"], &[]),
        "v_add_nc_u32_e64" => (&[], &["clamp"]),
        "v_pack_b32_f16" => (&[], &["op_sel"]),
        "v_fma_mix_f32" => (&[], &["op_sel", "op_sel_hi"]),
        "v_pk_fma_f16" | "v_pk_max_f16" | "v_pk_min_f16" | "v_pk_mul_f16" => (&[], &["op_sel", "op_sel_hi", "neg_lo", "neg_hi"]),
        _ => (&[], &[]),
    }
}

/// The modifiers of `op` are ones its semantics read, none they need is missing, and the elements
/// of the lists have values the guide allows (`check_lists`). Used by the interpreter (each half of
/// a VOPD too) and by check 5 (u), so neither a modifier nor a list element that the parser stores
/// and nobody reads can pass.
pub fn check_mods(op: &Op) -> R<()> {
    let (must, may) = modifiers(&op.mn);
    let has = op.mods.present();
    if let Some(m) = has.iter().find(|m| !must.contains(m) && !may.contains(m)) {
        return Err(format!("{}: modifier {m} not modelled", op.mn));
    }
    if let Some(m) = must.iter().find(|m| !has.contains(m)) {
        return Err(format!("{} without {m} not modelled", op.mn));
    }
    check_lists(op)
}

/// The elements of op_sel, op_sel_hi, neg_lo and neg_hi: each is 0 or 1, and
/// - v_pack_b32_f16: op_sel has the two sources and maybe the destination, whose bit must be 0 (it
///   is 32 bits wide; 7.2, OPSEL);
/// - v_pk_*: no element beyond the sources, and op_sel and op_sel_hi (all ones if absent) are 0
///   for a constant source (7.5);
/// - v_fma_mix_f32: one element per source. The two rules above do not hold for it (7.5, "OPSEL
///   for MIX instructions").
fn check_lists(op: &Op) -> R<()> {
    let m = &op.mods;
    let bad = |n: &str, l: &[u8], why: &str| Err(format!("{}: {n}:{l:?}: {why}", op.mn));
    let nsrc = if op.mn == "v_pk_fma_f16" { 3 } else { 2 };
    for (name, list) in [("op_sel", &m.op_sel), ("op_sel_hi", &m.op_sel_hi), ("neg_lo", &m.neg_lo), ("neg_hi", &m.neg_hi)] {
        let Some(l) = list else { continue };
        if l.iter().any(|x| *x > 1) {
            return bad(name, l, "elements must be 0 or 1");
        }
        if op.mn == "v_pack_b32_f16" && (!matches!(l.len(), 2 | 3) || l.get(2) == Some(&1)) {
            return bad(name, l, "must be two sources and a destination bit of 0 (7.2)");
        }
        if op.mn.starts_with("v_pk_") && l.len() > nsrc {
            return bad(name, l, "more elements than sources");
        }
        if op.mn == "v_fma_mix_f32" && l.len() != 3 {
            return bad(name, l, "must have one element per source");
        }
    }
    if op.mn.starts_with("v_pk_") {
        for i in (0..nsrc).filter(|i| matches!(op.ops.get(i + 1), Some(Src { o: Opnd::Imm(_), .. }))) {
            for (name, list, absent) in [("op_sel", &m.op_sel, 0), ("op_sel_hi", &m.op_sel_hi, 1)] {
                if list.as_ref().and_then(|l| l.get(i).copied()).unwrap_or(absent) != 0 {
                    return Err(format!("{}: {name} must be 0 for the constant source {i} (7.5)", op.mn));
                }
            }
        }
    }
    Ok(())
}

fn err<T>(i: &Inst, m: impl Into<String>) -> R<T> {
    Err(format!("{}: {}", inst_text(i), m.into()))
}

// ------------------------------------------------------------------ scalar operand access

fn imm32(v: i64) -> R<u32> {
    // inline constants -16..64 (7.2 table 26) or a 32-bit literal
    if (-16..=64).contains(&v) {
        Ok(v as i32 as u32)
    } else if v >= i32::MIN as i64 && v <= u32::MAX as i64 {
        Ok(v as u32)
    } else {
        Err(format!("constant {v} does not fit 32 bits"))
    }
}

fn s_read(g: &Group, w: usize, s: &Src) -> R<u32> {
    if s.abs || s.neg {
        return Err("input modifier on a scalar operand".into());
    }
    match &s.o {
        Opnd::S(n, 1) => {
            if *n == NULL {
                return Ok(0);
            }
            g.waves[w].check_ready(Reg::S(*n), "read of")?;
            Ok(g.waves[w].s[*n as usize])
        }
        Opnd::Imm(v) => imm32(*v),
        o => Err(format!("unexpected 32-bit scalar operand {o:?}")),
    }
}

fn s_read64(g: &Group, w: usize, s: &Src) -> R<u64> {
    match &s.o {
        Opnd::S(n, 2) => {
            let wv = &g.waves[w];
            wv.check_ready(Reg::S(*n), "read of")?;
            wv.check_ready(Reg::S(*n + 1), "read of")?;
            Ok(wv.s[*n as usize] as u64 | (wv.s[*n as usize + 1] as u64) << 32)
        }
        // inline constants are sign-extended (7.2.2.2 covers literals, not used here)
        Opnd::Imm(v) if (-16..=64).contains(v) => Ok(*v as u64),
        o => Err(format!("unexpected 64-bit scalar operand {o:?}")),
    }
}

fn s_dst(s: &Src) -> R<(u16, u16)> {
    match &s.o {
        Opnd::S(n, c) => Ok((*n, *c)),
        o => Err(format!("scalar destination expected, got {o:?}")),
    }
}

fn s_write(g: &mut Group, w: usize, d: &Src, v: u32) -> R<()> {
    let (n, c) = s_dst(d)?;
    if c != 1 {
        return Err("32-bit write to a register pair".into());
    }
    if n == NULL {
        return Ok(());
    }
    g.waves[w].check_ready(Reg::S(n), "overwrite of")?;
    g.waves[w].s[n as usize] = v;
    Ok(())
}

fn s_write64(g: &mut Group, w: usize, d: &Src, v: u64) -> R<()> {
    let (n, c) = s_dst(d)?;
    if c != 2 {
        return Err("64-bit write to a single register".into());
    }
    g.waves[w].check_ready(Reg::S(n), "overwrite of")?;
    g.waves[w].check_ready(Reg::S(n + 1), "overwrite of")?;
    g.waves[w].s[n as usize] = v as u32;
    g.waves[w].s[n as usize + 1] = (v >> 32) as u32;
    Ok(())
}

/// Lane mask operand of a wave (VCC or an SGPR / pair), wave32: one SGPR, wave64: a pair (7.2.6).
fn mask_read(g: &Group, w: usize, s: &Src) -> R<u64> {
    let lanes = g.waves[w].lanes;
    match (&s.o, lanes) {
        (Opnd::S(n, 1), 32) => s_read(g, w, s).map(|x| x as u64).and_then(|x| if *n == NULL { Err("null mask".into()) } else { Ok(x) }),
        (Opnd::S(_, 2), 64) => s_read64(g, w, s),
        (o, l) => Err(format!("mask operand {o:?} in a wave{l}")),
    }
}

fn mask_write(g: &mut Group, w: usize, d: &Src, m: u64) -> R<()> {
    let lanes = g.waves[w].lanes;
    match (&d.o, lanes) {
        (Opnd::S(_, 1), 32) => s_write(g, w, d, m as u32),
        (Opnd::S(_, 2), 64) => s_write64(g, w, d, m),
        (o, l) => Err(format!("mask destination {o:?} in a wave{l}")),
    }
}

// ------------------------------------------------------------------ vector operand access

/// A source operand of a VALU instruction, resolved once per instruction.
#[derive(Clone)]
enum VSrc {
    V(u16, Half),
    Const(u32),
}

fn vsrc(g: &Group, w: usize, s: &Src) -> R<VSrc> {
    match &s.o {
        Opnd::V(n, 1, h) => {
            if g.waves[w].vgprs_gone {
                return Err("VGPR read after MSG_DEALLOC_VGPRS".into());
            }
            match h {
                Half::Full => {
                    g.waves[w].check_ready(Reg::V(*n, 0), "read of")?;
                    g.waves[w].check_ready(Reg::V(*n, 1), "read of")?;
                }
                Half::Lo => g.waves[w].check_ready(Reg::V(*n, 0), "read of")?,
                Half::Hi => g.waves[w].check_ready(Reg::V(*n, 1), "read of")?,
            }
            Ok(VSrc::V(*n, *h))
        }
        Opnd::S(..) | Opnd::Imm(_) => Ok(VSrc::Const(s_read(g, w, &Src { abs: false, neg: false, ..s.clone() })?)),
        o => Err(format!("unexpected vector operand {o:?}")),
    }
}

impl VSrc {
    #[inline]
    fn get(&self, wv: &Wave, lane: usize) -> u32 {
        match self {
            VSrc::V(n, _) => wv.v[*n as usize * 64 + lane],
            VSrc::Const(c) => *c,
        }
    }
    fn sh<'w>(&self, wv: &'w Wave, lane: usize) -> Option<&'w Sh> {
        match self {
            VSrc::V(n, _) if !wv.vsh.is_empty() => wv.vsh[*n as usize * 64 + lane].as_ref(),
            _ => None,
        }
    }
    fn half(&self) -> Half {
        match self {
            VSrc::V(_, h) => *h,
            VSrc::Const(_) => Half::Full,
        }
    }
}

fn vdst(g: &Group, w: usize, d: &Src) -> R<(u16, Half)> {
    match &d.o {
        Opnd::V(n, 1, h) => {
            if g.waves[w].vgprs_gone {
                return Err("VGPR write after MSG_DEALLOC_VGPRS".into());
            }
            match h {
                Half::Full => {
                    g.waves[w].check_ready(Reg::V(*n, 0), "overwrite of")?;
                    g.waves[w].check_ready(Reg::V(*n, 1), "overwrite of")?;
                }
                Half::Lo => g.waves[w].check_ready(Reg::V(*n, 0), "overwrite of")?,
                Half::Hi => g.waves[w].check_ready(Reg::V(*n, 1), "overwrite of")?,
            }
            Ok((*n, *h))
        }
        o => Err(format!("vector destination expected, got {o:?}")),
    }
}

fn no_mods(s: &[Src]) -> R<()> {
    if s.iter().any(|x| x.abs || x.neg) {
        return Err("input modifiers on an integer or bitwise operand (undefined, 7.2.2.1)".into());
    }
    Ok(())
}

fn fmod32(x: u32, s: &Src) -> u32 {
    let mut x = x;
    if s.abs {
        x &= 0x7fff_ffff;
    }
    if s.neg {
        x ^= 0x8000_0000;
    }
    x
}

/// 16-bit shadow of half `h` of a 32-bit shadow.
fn half_sh(s: Option<&Sh>, h: usize) -> Option<Sh> {
    match s {
        None => None,
        Some(Sh::Halves(x)) => x[h].as_ref().map(|l| Sh::Halves([Some(l.clone()), None])),
        Some(Sh::HalfTaint(x)) => x[h].as_ref().map(|t| Sh::Taint(t.clone())),
        Some(other) => {
            let mut set = BTreeSet::new();
            other.atoms(&mut set);
            Some(Sh::Taint(Rc::new(set)))
        }
    }
}

/// Merge a 16-bit result shadow (label in position 0, or a taint) into half `h` of `prev`.
fn put_half(prev: Option<&Sh>, h: usize, new: Option<Sh>) -> Option<Sh> {
    let other = half_sh(prev, 1 - h);
    let lab = |s: &Option<Sh>| -> Result<Option<Rc<str>>, ()> {
        match s {
            None => Ok(None),
            Some(Sh::Halves([Some(l), None])) => Ok(Some(l.clone())),
            _ => Err(()),
        }
    };
    match (lab(&new), lab(&other)) {
        (Ok(a), Ok(b)) => {
            if a.is_none() && b.is_none() {
                None
            } else if h == 0 {
                Some(Sh::Halves([a, b]))
            } else {
                Some(Sh::Halves([b, a]))
            }
        }
        _ => {
            // per-half atoms: the new half and the other half of `prev`
            let set = |x: &Option<Sh>| {
                x.as_ref().map(|x| {
                    let mut s = BTreeSet::new();
                    x.atoms(&mut s);
                    Rc::new(s)
                })
            };
            let (n, o) = (set(&new), set(&other));
            Some(Sh::HalfTaint(if h == 0 { [n, o] } else { [o, n] }))
        }
    }
}

// ------------------------------------------------------------------ float helpers

fn is_den32(x: u32) -> bool {
    x & 0x7f80_0000 == 0 && x & 0x007f_ffff != 0
}
fn is_den16(x: u16) -> bool {
    x & 0x7c00 == 0 && x & 0x03ff != 0
}

pub fn f16_to_f32(h: u16) -> f32 {
    tv::value::f16_value(h) as f32
}
/// f32 -> f16, round to nearest even (FP_ROUND = 0, 7.2.4), denormals produced.
pub fn f32_to_f16(x: f32) -> u16 {
    if x.is_nan() {
        return ((x.to_bits() >> 16) & 0x8000) as u16 | 0x7e00;
    }
    tv::value::f16_bits(x as f64)
}


// ------------------------------------------------------------------ the wave loop

pub fn run_wave(g: &mut Group, w: usize) -> R<()> {
    loop {
        if g.fuel == 0 {
            return Err("instruction budget exhausted (no termination)".into());
        }
        g.fuel -= 1;
        let pc = g.waves[w].pc;
        let prog = g.prog;
        let Some(inst) = prog.insts.get(pc) else {
            return Err(format!("wave {w} ran past the end of the program"));
        };
        g.stats.insts += 1;
        if g.log {
            *g.stats.by_mnemonic.entry(inst.x.mn.clone()).or_default() += 1;
            if let Some(y) = &inst.y {
                *g.stats.by_mnemonic.entry(y.mn.clone()).or_default() += 1;
            }
        }
        match step(g, w, inst, pc).map_err(|e| if e.starts_with("line ") { e } else { format!("{}: {e}", inst_text(inst)) })? {
            Flow::Next => g.waves[w].pc = pc + 1,
            Flow::Jump(t) => g.waves[w].pc = t,
            Flow::Barrier => {
                g.waves[w].at_barrier = Some(pc);
                return Ok(());
            }
            Flow::End => {
                g.waves[w].done = true;
                return Ok(());
            }
        }
        let was_wmma = inst.x.mn.starts_with("v_wmma");
        let is_valu = inst.x.mn.starts_with("v_");
        if is_valu {
            g.waves[w].last_wmma_d = if was_wmma { wmma_d(inst) } else { None };
        }
    }
}

fn wmma_d(i: &Inst) -> Option<(u16, u16)> {
    match &i.x.ops.first()?.o {
        Opnd::V(n, c, _) => Some((*n, *c)),
        _ => None,
    }
}

enum Flow {
    Next,
    Jump(usize),
    Barrier,
    End,
}

fn step(g: &mut Group, w: usize, inst: &Inst, pc: usize) -> R<Flow> {
    let x = &inst.x;
    if cite(&x.mn).is_none() {
        return err(inst, format!("instruction {} has no implemented semantics", x.mn));
    }
    if let Some(y) = &inst.y {
        if cite(&y.mn).is_none() {
            return err(inst, format!("instruction {} has no implemented semantics", y.mn));
        }
        check_mods(x).and_then(|_| check_mods(y)).or_else(|e| err(inst, e))?;
        vopd(g, w, inst, x, y)?;
        return Ok(Flow::Next);
    }
    check_mods(x).or_else(|e| err(inst, e))?;
    let mn = x.mn.as_str();
    let o = &x.ops;
    match mn {
        // -------------------------------------------------------------- SOPP / control
        "s_nop" | "s_delay_alu" | "s_clause" => Ok(Flow::Next),
        // waits for VALU results still in flight (see CITE). Here every instruction writes its
        // results before the next one starts, so no VALU write is ever outstanding and the wait
        // is satisfied at once. Only the two encodings ACO emits for these waits are accepted.
        "s_waitcnt_depctr" => {
            let imm = x.raw.trim();
            let v = imm.strip_prefix("0x").and_then(|h| u32::from_str_radix(h, 16).ok()).ok_or_else(|| format!("s_waitcnt_depctr operand `{imm}`"))?;
            match v {
                0x0fff | 0xfffd => Ok(Flow::Next),
                _ => err(inst, format!("s_waitcnt_depctr {v:#06x}: only 0x0fff (va_vdst=0) and 0xfffd (va_vcc=0) are modelled")),
            }
        }
        "s_waitcnt" => {
            for part in x.raw.split_whitespace() {
                let (k, v) = part.strip_suffix(')').and_then(|p| p.split_once('(')).ok_or_else(|| format!("bad s_waitcnt operand {part}"))?;
                let n: u32 = v.parse().map_err(|_| format!("bad s_waitcnt count {part}"))?;
                match k {
                    "vmcnt" => g.waves[w].wait(Cnt::Vm, n),
                    "lgkmcnt" => g.waves[w].wait(Cnt::Lgkm, n),
                    _ => return Err(format!("s_waitcnt counter {k} not modelled")),
                }
            }
            Ok(Flow::Next)
        }
        "s_branch" => Ok(Flow::Jump(label(g, o)?)),
        "s_cbranch_scc0" => Ok(if !g.waves[w].scc { Flow::Jump(label(g, o)?) } else { Flow::Next }),
        "s_cbranch_scc1" => Ok(if g.waves[w].scc { Flow::Jump(label(g, o)?) } else { Flow::Next }),
        "s_cbranch_execz" => Ok(if g.waves[w].exec() == 0 { Flow::Jump(label(g, o)?) } else { Flow::Next }),
        "s_barrier" => {
            let out = g.waves[w].outstanding_lds();
            if !out.is_empty() {
                return Err(format!("s_barrier with outstanding LDS operations (issued at lines {out:?}) not waited for"));
            }
            g.ev(w as u32, None, pc, Ev::Bar { inst: pc });
            Ok(Flow::Barrier)
        }
        "s_endpgm" => {
            g.ev(w as u32, None, pc, Ev::Ret);
            Ok(Flow::End)
        }
        "s_sendmsg" => {
            if x.raw.trim() != "sendmsg(MSG_DEALLOC_VGPRS)" {
                return Err(format!("message {} not modelled", x.raw));
            }
            g.waves[w].vgprs_gone = true;
            Ok(Flow::Next)
        }
        // -------------------------------------------------------------- SOP1 / SOPK / SOP2 / SOPC
        "s_mov_b32" => {
            let v = s_read(g, w, &o[1])?;
            s_write(g, w, &o[0], v)?;
            Ok(Flow::Next)
        }
        "s_mov_b64" => {
            let v = s_read64(g, w, &o[1])?;
            s_write64(g, w, &o[0], v)?;
            Ok(Flow::Next)
        }
        "s_movk_i32" => {
            let v = simm16(&o[1])? as i16 as i32 as u32;
            s_write(g, w, &o[0], v)?;
            Ok(Flow::Next)
        }
        "s_addk_i32" | "s_mulk_i32" => {
            let d = s_read(g, w, &o[0])?;
            let k = simm16(&o[1])? as i16 as i32;
            if mn == "s_addk_i32" {
                let r = (d as i32).wrapping_add(k);
                g.waves[w].scc = ((d >> 31) == ((k as u32) >> 31)) && ((d >> 31) != ((r as u32) >> 31));
                s_write(g, w, &o[0], r as u32)?;
            } else {
                s_write(g, w, &o[0], (d as i32).wrapping_mul(k) as u32)?;
            }
            Ok(Flow::Next)
        }
        "s_cmpk_ge_u32" => {
            let a = s_read(g, w, &o[0])?;
            g.waves[w].scc = a >= simm16(&o[1])? as u32;
            Ok(Flow::Next)
        }
        "s_add_u32" | "s_sub_i32" | "s_mul_i32" | "s_mul_hi_u32" | "s_and_b32" | "s_or_b32" | "s_xor_b32" | "s_nor_b32" | "s_and_not1_b32" | "s_lshl_b32" | "s_lshr_b32"
        | "s_ashr_i32" | "s_bfe_u32" | "s_bfm_b32" | "s_cselect_b32" => {
            let a = s_read(g, w, &o[1])?;
            let b = s_read(g, w, &o[2])?;
            let scc = g.waves[w].scc;
            let (d, sc): (u32, Option<bool>) = match mn {
                "s_add_u32" => {
                    let t = a as u64 + b as u64;
                    (t as u32, Some(t >= 1 << 32))
                }
                "s_sub_i32" => {
                    let r = (a as i32).wrapping_sub(b as i32) as u32;
                    (r, Some((a >> 31 != b >> 31) && (a >> 31 != r >> 31)))
                }
                "s_mul_i32" => ((a as i32).wrapping_mul(b as i32) as u32, None),
                "s_mul_hi_u32" => (((a as u64 * b as u64) >> 32) as u32, None),
                "s_and_b32" => (a & b, Some(a & b != 0)),
                "s_or_b32" => (a | b, Some(a | b != 0)),
                "s_xor_b32" => (a ^ b, Some(a ^ b != 0)),
                "s_nor_b32" => (!(a | b), Some(!(a | b) != 0)),
                "s_and_not1_b32" => (a & !b, Some(a & !b != 0)),
                "s_lshl_b32" => (a << (b & 31), Some(a << (b & 31) != 0)),
                "s_lshr_b32" => (a >> (b & 31), Some(a >> (b & 31) != 0)),
                "s_ashr_i32" => (((a as i32) >> (b & 31)) as u32, Some(((a as i32) >> (b & 31)) != 0)),
                "s_bfe_u32" => {
                    let off = b & 31;
                    let width = (b >> 16) & 0x7f;
                    let m = if width >= 32 { u32::MAX } else { (1u32 << width).wrapping_sub(1) };
                    let r = (a >> off) & m;
                    (r, Some(r != 0))
                }
                "s_bfm_b32" => ((((1u64 << (a & 31)) - 1) as u32) << (b & 31), None),
                "s_cselect_b32" => (if scc { a } else { b }, None),
                _ => unreachable!(),
            };
            s_write(g, w, &o[0], d)?;
            if let Some(s) = sc {
                g.waves[w].scc = s;
            }
            Ok(Flow::Next)
        }
        "s_and_b64" | "s_or_b64" | "s_nor_b64" | "s_and_not1_b64" => {
            let a = s_read64(g, w, &o[1])?;
            let b = s_read64(g, w, &o[2])?;
            let d = match mn {
                "s_and_b64" => a & b,
                "s_or_b64" => a | b,
                "s_nor_b64" => !(a | b),
                _ => a & !b,
            };
            s_write64(g, w, &o[0], d)?;
            g.waves[w].scc = d != 0;
            Ok(Flow::Next)
        }
        "s_bfm_b64" => {
            let a = s_read(g, w, &o[1])?;
            let b = s_read(g, w, &o[2])?;
            let m = if a & 63 == 0 { 0 } else { u64::MAX >> (64 - (a & 63)) };
            s_write64(g, w, &o[0], m << (b & 63))?;
            Ok(Flow::Next)
        }
        "s_brev_b32" | "s_abs_i32" => {
            let a = s_read(g, w, &o[1])?;
            if mn == "s_brev_b32" {
                s_write(g, w, &o[0], a.reverse_bits())?;
            } else {
                let r = (a as i32).wrapping_abs() as u32;
                s_write(g, w, &o[0], r)?;
                g.waves[w].scc = r != 0;
            }
            Ok(Flow::Next)
        }
        "s_bitset0_b32" => {
            let a = s_read(g, w, &o[1])?;
            let d = s_read(g, w, &o[0])?;
            s_write(g, w, &o[0], d & !(1 << (a & 31)))?;
            Ok(Flow::Next)
        }
        "s_and_saveexec_b32" | "s_and_saveexec_b64" => {
            let wide = mn.ends_with("64");
            if wide != (g.waves[w].lanes == 64) {
                return Err("saveexec width does not match the wave size".into());
            }
            let s0 = if wide { s_read64(g, w, &o[1])? } else { s_read(g, w, &o[1])? as u64 };
            let old = g.waves[w].exec();
            let new = s0 & old;
            g.waves[w].set_exec(new);
            if wide { s_write64(g, w, &o[0], old)? } else { s_write(g, w, &o[0], old as u32)? }
            g.waves[w].scc = new != 0;
            Ok(Flow::Next)
        }
        "s_cmp_eq_i32" | "s_cmp_ge_u32" | "s_cmp_lt_u32" => {
            let a = s_read(g, w, &o[0])?;
            let b = s_read(g, w, &o[1])?;
            g.waves[w].scc = match mn {
                "s_cmp_eq_i32" => a == b,
                "s_cmp_ge_u32" => a >= b,
                _ => a < b,
            };
            Ok(Flow::Next)
        }
        // -------------------------------------------------------------- SMEM
        "s_load_b128" | "s_load_b256" | "s_buffer_load_b64" | "s_buffer_load_b128" => {
            smem(g, w, inst, pc)?;
            Ok(Flow::Next)
        }
        // -------------------------------------------------------------- memory
        "buffer_load_b64" | "buffer_load_d16_b16" | "buffer_load_d16_hi_b16" | "buffer_store_b64" => {
            mubuf(g, w, inst, pc)?;
            Ok(Flow::Next)
        }
        "image_load" | "image_store" => {
            mimg(g, w, inst, pc)?;
            Ok(Flow::Next)
        }
        "ds_load_b64" | "ds_load_u16_d16" | "ds_load_u16_d16_hi" | "ds_store_b128" | "ds_store_2addr_stride64_b32" => {
            ds(g, w, inst, pc)?;
            Ok(Flow::Next)
        }
        "v_wmma_f32_16x16x16_f16" => {
            wmma(g, w, inst, pc)?;
            Ok(Flow::Next)
        }
        _ if mn.starts_with("v_") => {
            valu(g, w, inst, x)?;
            Ok(Flow::Next)
        }
        _ => err(inst, format!("{mn}: cited but not dispatched")),
    }
}

fn simm16(s: &Src) -> R<u16> {
    match s.o {
        Opnd::Imm(v) if (-32768..=65535).contains(&v) => Ok(v as u16),
        _ => Err(format!("16-bit immediate expected, got {:?}", s.o)),
    }
}

fn label(g: &Group, o: &[Src]) -> R<usize> {
    match o.first().map(|s| &s.o) {
        Some(Opnd::Label(l)) => g.prog.target(l),
        _ => Err("branch without a label".into()),
    }
}

// ------------------------------------------------------------------ VALU

/// Per-lane result of one VALU operation: value and shadow (None: no shadow).
type LaneOut = (u32, Option<Sh>);

/// Compute a VOP1/VOP2/VOP3/VOPC/VOP3P operation for every active lane. Writes happen after all
/// lanes are computed (so a destination equal to a source is read first).
fn valu(g: &mut Group, w: usize, inst: &Inst, x: &Op) -> R<()> {
    let mn = x.mn.as_str();
    let base = mn.trim_end_matches("_e32").trim_end_matches("_e64");
    let o = &x.ops;
    let lanes = g.waves[w].lanes;
    let exec = g.waves[w].exec();
    if exec == 0 && !base.starts_with("v_cmp") && base != "v_readfirstlane_b32" {
        // no active lane: no VGPR is written (7.2.3); sources still must be ready
    }
    let shadows = g.use_shadows;
    // ---- compares
    if base.starts_with("v_cmp") {
        let is_x = base.starts_with("v_cmpx");
        let (dst, a, b) = if is_x { (None, &o[0], &o[1]) } else { (Some(&o[0]), &o[1], &o[2]) };
        if mn.ends_with("_e32") && !is_x {
            match dst.map(|d| &d.o) {
                Some(Opnd::S(VCC_LO, 1)) if lanes == 32 => {}
                Some(Opnd::S(VCC_LO, 2)) if lanes == 64 => {}
                _ => return err(inst, "VOPC e32 destination must be VCC"),
            }
        }
        let ty = base.rsplit('_').next().unwrap();
        let op = base.trim_start_matches("v_cmpx_").trim_start_matches("v_cmp_").split('_').next().unwrap().to_string();
        if !ty.starts_with('f') {
            no_mods(&[a.clone(), b.clone()])?;
        }
        let sa = vsrc(g, w, a)?;
        let sb = vsrc(g, w, b)?;
        let mut m = 0u64;
        let mut den = 0;
        {
            let wv = &g.waves[w];
            for l in 0..lanes {
                if exec >> l & 1 == 0 {
                    continue;
                }
                let (x, y) = (sa.get(wv, l), sb.get(wv, l));
                let r = match ty {
                    "u32" => cmp_ord(&op, x.cmp(&y))?,
                    "i32" => cmp_ord(&op, (x as i32).cmp(&(y as i32)))?,
                    "f32" => {
                        let (x, y) = (fmod32(x, a), fmod32(y, b));
                        if is_den32(x) || is_den32(y) {
                            den += 1;
                        }
                        cmp_f(&op, f32::from_bits(x) as f64, f32::from_bits(y) as f64)?
                    }
                    "f16" => {
                        let (x, y) = (sel16(&sa, x, 0), sel16(&sb, y, 0));
                        if a.abs || a.neg || b.abs || b.neg {
                            return Err("modifiers on f16 compare not modelled".into());
                        }
                        if is_den16(x) || is_den16(y) {
                            den += 1;
                        }
                        cmp_f(&op, tv::value::f16_value(x), tv::value::f16_value(y))?
                    }
                    _ => return Err(format!("compare type {ty} not modelled")),
                };
                if r {
                    m |= 1 << l;
                }
            }
        }
        if den > 0 {
            if ty == "f16" { g.stats.denorm_f16 += 1 } else { g.stats.denorm_f32 += 1 }
        }
        if is_x {
            // 16.9: EXEC[lane] = result for active lanes (inactive lanes stay 0)
            g.waves[w].set_exec(m);
        } else {
            mask_write(g, w, dst.unwrap(), m)?;
        }
        return Ok(());
    }
    if base == "v_readfirstlane_b32" {
        let s = vsrc(g, w, &o[1])?;
        let wv = &g.waves[w];
        let lane = if exec == 0 { 0 } else { exec.trailing_zeros() as usize };
        let v = s.get(wv, lane);
        if shadows && s.sh(wv, lane).is_some() {
            return Err("v_readfirstlane of labelled data not modelled".into());
        }
        s_write(g, w, &o[0], v)?;
        return Ok(());
    }
    // ---- everything else writes one VGPR (or half) per lane
    let (dn, dh) = vdst(g, w, &o[0])?;
    let is_cnd = base == "v_cndmask_b32" || base == "v_cndmask_b16";
    // v_cndmask: two data sources, then the mask (VCC written out in the e32 form)
    let nend = if is_cnd { 3 } else { o.len() };
    if is_cnd && o.len() != 4 {
        return err(inst, "v_cndmask needs two sources and a mask");
    }
    let srcs: Vec<VSrc> = o[1..nend].iter().map(|s| vsrc(g, w, s)).collect::<R<_>>()?;
    let mods: Vec<Src> = o[1..nend].to_vec();
    let int_ops = [
        "v_add_nc_u32", "v_sub_nc_u32", "v_subrev_nc_u32", "v_and_b32", "v_xor_b32", "v_lshlrev_b32", "v_lshrrev_b32", "v_min_u32", "v_max_i32", "v_mul_u32_u24",
        "v_mul_lo_u32", "v_mul_hi_u32", "v_mad_u32_u24", "v_mad_i32_i24", "v_add3_u32", "v_add_lshl_u32", "v_lshl_add_u32", "v_lshl_or_b32", "v_and_or_b32", "v_bfe_u32",
        "v_mbcnt_lo_u32_b32", "v_cvt_f32_u32",
    ];
    if int_ops.contains(&base) {
        no_mods(&mods)?;
        if x.mods.clamp && base != "v_add_nc_u32" {
            return err(inst, "clamp not modelled for this opcode");
        }
    }
    let mut outs: Vec<(usize, LaneOut)> = Vec::with_capacity(lanes);
    let mut den32 = 0u64;
    let mut den16 = 0u64;
    {
        let wv = &g.waves[w];
        let mask_src = if is_cnd {
            if mn.ends_with("_e32") {
                // VOP2 form: the mask is VCC (7.2.5)
                match &o[3].o {
                    crate::asm::Opnd::S(VCC_LO, 1) if lanes == 32 => {}
                    crate::asm::Opnd::S(VCC_LO, 2) if lanes == 64 => {}
                    _ => return err(inst, "v_cndmask e32 mask must be VCC"),
                }
            }
            Some(mask_read(g, w, &o[3])?)
        } else {
            None
        };
        for l in 0..lanes {
            if exec >> l & 1 == 0 {
                continue;
            }
            let a = |i: usize| srcs[i].get(wv, l);
            let sh = |i: usize| if shadows { srcs[i].sh(wv, l) } else { None };
            let taint = |n: usize| if shadows { taint_of(&(0..n).map(|i| sh(i)).collect::<Vec<_>>()) } else { None };
            let r: LaneOut = match base {
                "v_mov_b32" => (fmod32(a(0), &mods[0]), sh(0).cloned()),
                "v_cndmask_b32" => {
                    let c = mask_src.unwrap() >> l & 1 == 1;
                    let i = if c { 1 } else { 0 };
                    let v = if mods[i].abs || mods[i].neg { fmod32(a(i), &mods[i]) } else { a(i) };
                    (v, sh(i).cloned())
                }
                "v_add_nc_u32" => {
                    let s = a(0) as u64 + a(1) as u64;
                    let v = if x.mods.clamp { s.min(u32::MAX as u64) as u32 } else { s as u32 };
                    (v, taint(2))
                }
                "v_sub_nc_u32" => (a(0).wrapping_sub(a(1)), taint(2)),
                "v_subrev_nc_u32" => (a(1).wrapping_sub(a(0)), taint(2)),
                "v_and_b32" => (a(0) & a(1), taint(2)),
                "v_xor_b32" => (a(0) ^ a(1), taint(2)),
                "v_lshlrev_b32" => (a(1) << (a(0) & 31), taint(2)),
                "v_lshrrev_b32" => (a(1) >> (a(0) & 31), taint(2)),
                "v_min_u32" => (a(0).min(a(1)), taint(2)),
                "v_max_i32" => ((a(0) as i32).max(a(1) as i32) as u32, taint(2)),
                "v_mul_u32_u24" => ((a(0) & 0xff_ffff).wrapping_mul(a(1) & 0xff_ffff), taint(2)),
                "v_mul_lo_u32" => (a(0).wrapping_mul(a(1)), taint(2)),
                "v_mul_hi_u32" => (((a(0) as u64 * a(1) as u64) >> 32) as u32, taint(2)),
                "v_mad_u32_u24" => ((a(0) & 0xff_ffff).wrapping_mul(a(1) & 0xff_ffff).wrapping_add(a(2)), taint(3)),
                "v_mad_i32_i24" => {
                    let s24 = |x: u32| ((x << 8) as i32) >> 8;
                    (s24(a(0)).wrapping_mul(s24(a(1))).wrapping_add(a(2) as i32) as u32, taint(3))
                }
                "v_add3_u32" => (a(0).wrapping_add(a(1)).wrapping_add(a(2)), taint(3)),
                "v_add_lshl_u32" => (a(0).wrapping_add(a(1)) << (a(2) & 31), taint(3)),
                "v_lshl_add_u32" => ((a(0) << (a(1) & 31)).wrapping_add(a(2)), taint(3)),
                "v_lshl_or_b32" => ((a(0) << (a(1) & 31)) | a(2), taint(3)),
                "v_and_or_b32" => ((a(0) & a(1)) | a(2), taint(3)),
                "v_bfe_u32" => {
                    let w5 = a(2) & 31;
                    ((a(0) >> (a(1) & 31)) & ((1u32 << w5).wrapping_sub(1)), taint(3))
                }
                "v_mbcnt_lo_u32_b32" => {
                    let tm = ((1u64 << l) - 1) as u32;
                    (a(1).wrapping_add((a(0) & tm).count_ones()), taint(2))
                }
                "v_cvt_f32_u32" => ((a(0) as f32).to_bits(), taint(1)),
                "v_cvt_u32_f32" => {
                    let v = fmod32(a(0), &mods[0]);
                    if is_den32(v) {
                        den32 += 1;
                    }
                    ((f32::from_bits(v) as u32), taint(1))
                }
                "v_add_f32" | "v_mul_f32" => {
                    let (p, q) = (fmod32(a(0), &mods[0]), fmod32(a(1), &mods[1]));
                    let r = if base == "v_add_f32" { f32::from_bits(p) + f32::from_bits(q) } else { f32::from_bits(p) * f32::from_bits(q) };
                    if is_den32(p) || is_den32(q) || is_den32(r.to_bits()) {
                        den32 += 1;
                    }
                    (r.to_bits(), taint(2))
                }
                "v_rndne_f32" => {
                    let p = fmod32(a(0), &mods[0]);
                    if is_den32(p) {
                        den32 += 1;
                    }
                    (f32::from_bits(p).round_ties_even().to_bits(), taint(1))
                }
                "v_rcp_f32" => {
                    let p = fmod32(a(0), &mods[0]);
                    // 16.8: 1/x, denormals flushed; modelled as correctly rounded (the guide gives 1 ULP)
                    let xin = if is_den32(p) { f32::from_bits(p & 0x8000_0000) } else { f32::from_bits(p) };
                    let mut r = 1.0f32 / xin;
                    if is_den32(r.to_bits()) {
                        r = f32::from_bits(r.to_bits() & 0x8000_0000);
                    }
                    (r.to_bits(), taint(1))
                }
                "v_cvt_f16_f32" => {
                    if dh == Half::Full {
                        return err(inst, "v_cvt_f16_f32 to a full VGPR not modelled");
                    }
                    let p = fmod32(a(0), &mods[0]);
                    let h = f32_to_f16(f32::from_bits(p));
                    if is_den32(p) || is_den16(h) {
                        den16 += 1;
                    }
                    (h as u32, taint(1))
                }
                "v_cvt_f32_f16" => {
                    let h = sel16(&srcs[0], a(0), 0);
                    if mods[0].abs || mods[0].neg {
                        return err(inst, "modifiers on v_cvt_f32_f16 not modelled");
                    }
                    if is_den16(h) {
                        den16 += 1;
                    }
                    let hs = srcs[0].half();
                    let s = if shadows { half_sh(sh(0), if hs == Half::Hi { 1 } else { 0 }) } else { None };
                    (f16_to_f32(h).to_bits(), s.map(|s| taint_of(&[Some(&s)]).unwrap()))
                }
                "v_mov_b16" => {
                    if mods[0].abs || mods[0].neg {
                        return err(inst, "modifiers on v_mov_b16 not modelled");
                    }
                    let h = sel16(&srcs[0], a(0), 0);
                    let hs = if srcs[0].half() == Half::Hi { 1 } else { 0 };
                    (h as u32, if shadows { half_sh(sh(0), hs) } else { None })
                }
                "v_cndmask_b16" => {
                    let c = mask_src.unwrap() >> l & 1 == 1;
                    let i = if c { 1 } else { 0 };
                    if mods[i].abs || mods[i].neg {
                        return err(inst, "modifiers on v_cndmask_b16 not modelled");
                    }
                    let h = sel16(&srcs[i], a(i), 0);
                    let hs = if srcs[i].half() == Half::Hi { 1 } else { 0 };
                    (h as u32, if shadows { half_sh(sh(i), hs) } else { None })
                }
                "v_pack_b32_f16" => {
                    let os = x.mods.op_sel.clone().unwrap_or(vec![0, 0, 0]);
                    let lo = sel16(&srcs[0], a(0), os[0]);
                    let hi = sel16(&srcs[1], a(1), os[1]);
                    if mods[0].abs || mods[0].neg || mods[1].abs || mods[1].neg {
                        return err(inst, "modifiers on v_pack_b32_f16 not modelled");
                    }
                    if is_den16(lo) || is_den16(hi) {
                        den16 += 1;
                    }
                    let s = if shadows {
                        let hl = half_sh(sh(0), half_index(&srcs[0], os[0]));
                        let hh = half_sh(sh(1), half_index(&srcs[1], os[1]));
                        put_half(put_half(None, 0, hl).as_ref(), 1, hh)
                    } else {
                        None
                    };
                    (lo as u32 | (hi as u32) << 16, s)
                }
                "v_fma_mix_f32" => {
                    let os = x.mods.op_sel.clone().unwrap_or(vec![0, 0, 0]);
                    let oh = x.mods.op_sel_hi.clone().unwrap_or(vec![0, 0, 0]);
                    if x.mods.neg_hi.is_some() || x.mods.neg_lo.is_some() || mods.iter().any(|m| m.abs) {
                        return err(inst, "neg_lo/neg_hi/abs on v_fma_mix_f32 not modelled");
                    }
                    let mut v = [0f32; 3];
                    let mut d = false;
                    for i in 0..3 {
                        let raw = a(i);
                        let f = if oh[i] == 0 {
                            if is_den32(raw) {
                                d = true;
                            }
                            f32::from_bits(raw)
                        } else {
                            let h = if os[i] == 1 { (raw >> 16) as u16 } else { raw as u16 };
                            if is_den16(h) {
                                d = true;
                            }
                            f16_to_f32(h)
                        };
                        v[i] = if mods[i].neg { -f } else { f };
                    }
                    let r = v[0].mul_add(v[1], v[2]);
                    if d || is_den32(r.to_bits()) {
                        den32 += 1;
                    }
                    let s = if shadows {
                        let parts: Vec<Option<Sh>> = (0..3)
                            .map(|i| if oh[i] == 0 { sh(i).cloned() } else { half_sh(sh(i), os[i] as usize) })
                            .collect();
                        taint_of(&parts.iter().map(|p| p.as_ref()).collect::<Vec<_>>())
                    } else {
                        None
                    };
                    (r.to_bits(), s)
                }
                "v_pk_mul_f16" | "v_pk_fma_f16" | "v_pk_max_f16" | "v_pk_min_f16" => {
                    let n = if base == "v_pk_fma_f16" { 3 } else { 2 };
                    let os = x.mods.op_sel.clone().unwrap_or(vec![0; 3]);
                    let oh = x.mods.op_sel_hi.clone().unwrap_or(vec![1; 3]);
                    let nl = x.mods.neg_lo.clone().unwrap_or(vec![0; 3]);
                    let nh = x.mods.neg_hi.clone().unwrap_or(vec![0; 3]);
                    if mods.iter().any(|m| m.abs || m.neg) {
                        return err(inst, "abs/neg operand syntax on packed math not modelled");
                    }
                    let mut res = [0u16; 2];
                    let mut shs: [Option<Sh>; 2] = [None, None];
                    for h in 0..2 {
                        let mut f = [0f64; 3];
                        let mut parts: Vec<Option<Sh>> = Vec::new();
                        for i in 0..n {
                            if let VSrc::Const(c) = srcs[i] {
                                if c != 0 {
                                    return err(inst, "non-zero inline constant in packed math not modelled (7.5.1)");
                                }
                            }
                            let sel = if h == 0 { os.get(i).copied().unwrap_or(0) } else { oh.get(i).copied().unwrap_or(1) };
                            let raw = a(i);
                            let bits = if sel == 1 { (raw >> 16) as u16 } else { raw as u16 };
                            let neg = if h == 0 { nl.get(i).copied().unwrap_or(0) } else { nh.get(i).copied().unwrap_or(0) };
                            let bits = if neg == 1 { bits ^ 0x8000 } else { bits };
                            if is_den16(bits) {
                                den16 += 1;
                            }
                            if bits & 0x7c00 == 0x7c00 && bits & 0x3ff != 0 {
                                return err(inst, "NaN operand in packed math not modelled");
                            }
                            f[i] = tv::value::f16_value(bits);
                            if shadows {
                                parts.push(half_sh(sh(i), sel as usize));
                            }
                        }
                        let r = match base {
                            "v_pk_mul_f16" => f[0] * f[1],
                            "v_pk_fma_f16" => {
                                let p = f[0] * f[1];
                                let s = p + f[2];
                                if (s - p) != f[2] || (s - f[2]) != p {
                                    return err(inst, "f16 fma sum not exact in f64 (single rounding not modelled here)");
                                }
                                s
                            }
                            "v_pk_max_f16" | "v_pk_min_f16" => {
                                if f[0] == f[1] && f[0] == 0.0 && f[0].is_sign_negative() != f[1].is_sign_negative() {
                                    return err(inst, "max/min of +0 and -0 not modelled");
                                }
                                if base == "v_pk_max_f16" { f[0].max(f[1]) } else { f[0].min(f[1]) }
                            }
                            _ => unreachable!(),
                        };
                        // products of two f16 values are exact in f64, so rounding to f16 rounds once
                        let rb = tv::value::f16_bits(r);
                        if r != 0.0 && tv::value::f16_bits(r as f32 as f64) != rb {
                            return err(inst, "f16 result rounding through f32 differs (not modelled)");
                        }
                        if is_den16(rb) {
                            den16 += 1;
                        }
                        res[h] = rb;
                        shs[h] = if shadows { taint_of(&parts.iter().map(|p| p.as_ref()).collect::<Vec<_>>()) } else { None };
                    }
                    // each half carries its own atoms (7.5 packed math: the halves are independent)
                    let s = if shadows && (shs[0].is_some() || shs[1].is_some()) {
                        let set = |x: &Option<Sh>| {
                            x.as_ref().map(|x| {
                                let mut s = BTreeSet::new();
                                x.atoms(&mut s);
                                Rc::new(s)
                            })
                        };
                        Some(Sh::HalfTaint([set(&shs[0]), set(&shs[1])]))
                    } else {
                        None
                    };
                    (res[0] as u32 | (res[1] as u32) << 16, s)
                }
                _ => return err(inst, format!("{base}: no VALU semantics")),
            };
            outs.push((l, r));
        }
    }
    if den32 > 0 {
        g.stats.denorm_f32 += den32;
    }
    if den16 > 0 {
        g.stats.denorm_f16 += den16;
    }
    let wv = &mut g.waves[w];
    for (l, (v, s)) in outs {
        let i = dn as usize * 64 + l;
        match dh {
            Half::Full => {
                wv.v[i] = v;
                if shadows {
                    wv.vsh[i] = s;
                }
            }
            Half::Lo | Half::Hi => {
                let hidx = if dh == Half::Hi { 1 } else { 0 };
                let old = wv.v[i];
                wv.v[i] = if hidx == 0 { (old & 0xffff_0000) | (v & 0xffff) } else { (old & 0xffff) | (v << 16) };
                if shadows {
                    let s16 = match s {
                        None => None,
                        Some(Sh::Halves([a, b])) => Some(Sh::Halves([a.or(b), None])),
                        Some(Sh::HalfTaint([a, b])) => a.or(b).map(Sh::Taint),
                        Some(t) => Some(t),
                    };
                    let prev = wv.vsh[i].take();
                    wv.vsh[i] = put_half(prev.as_ref(), hidx, s16);
                }
            }
        }
    }
    Ok(())
}

fn half_index(s: &VSrc, opsel: u8) -> usize {
    match s.half() {
        Half::Hi => 1,
        Half::Lo => 0,
        Half::Full => opsel as usize,
    }
}

/// 16-bit value of a source: its half (`.l`/`.h`), or the OPSEL-selected half of a full VGPR.
fn sel16(s: &VSrc, raw: u32, opsel: u8) -> u16 {
    match s.half() {
        Half::Hi => (raw >> 16) as u16,
        Half::Lo => raw as u16,
        Half::Full => {
            if opsel == 1 { (raw >> 16) as u16 } else { raw as u16 }
        }
    }
}

fn cmp_ord(op: &str, o: std::cmp::Ordering) -> R<bool> {
    use std::cmp::Ordering::*;
    Ok(match op {
        "eq" => o == Equal,
        "gt" => o == Greater,
        "lt" => o == Less,
        "le" => o != Greater,
        "ge" => o != Less,
        "ne" => o != Equal,
        _ => return Err(format!("integer compare {op} not modelled")),
    })
}

fn cmp_f(op: &str, a: f64, b: f64) -> R<bool> {
    Ok(match op {
        "lt" => a < b,
        "gt" => a > b,
        "le" => a <= b,
        "ge" => a >= b,
        "eq" => a == b,
        // 16.9: NEQ = !(S0 == S1) (true for NaN)
        "neq" => !(a == b),
        _ => return Err(format!("float compare {op} not modelled")),
    })
}

/// VOPD (16.11): both halves read their sources before either writes (7.6). Wave32 only.
fn vopd(g: &mut Group, w: usize, inst: &Inst, x: &Op, y: &Op) -> R<()> {
    let shadows = g.use_shadows;
    let lanes = g.waves[w].lanes;
    if lanes != 32 {
        return err(inst, "VOPD in a wave64 (7.6: skipped)");
    }
    let exec = g.waves[w].exec();
    let mut writes: Vec<(u16, usize, u32, Option<Sh>)> = Vec::new();
    let mut den = 0u64;
    let mut dsts = Vec::new();
    for op in [x, y] {
        let (dn, dh) = vdst(g, w, &op.ops[0])?;
        if dh != Half::Full {
            return err(inst, "VOPD with a 16-bit destination");
        }
        dsts.push(dn);
        let base = op.mn.trim_start_matches("v_dual_");
        let srcs: Vec<VSrc> = op.ops[1..].iter().map(|s| vsrc(g, w, s)).collect::<R<_>>()?;
        if op.ops[1..].iter().any(|s| s.abs || s.neg) {
            return err(inst, "modifiers in VOPD");
        }
        let wv = &g.waves[w];
        if base == "cndmask_b32" {
            // the select is not among the operands (7.6)
            wv.check_ready(Reg::S(VCC_LO), "read of")?;
        }
        let vcc = wv.s[VCC_LO as usize] as u64;
        for l in 0..lanes {
            if exec >> l & 1 == 0 {
                continue;
            }
            let a = |i: usize| srcs[i].get(wv, l);
            let sh = |i: usize| if shadows { srcs[i].sh(wv, l) } else { None };
            let taint = |n: usize| if shadows { taint_of(&(0..n).map(|i| sh(i)).collect::<Vec<_>>()) } else { None };
            let r: (u32, Option<Sh>) = match base {
                "mov_b32" => (a(0), sh(0).cloned()),
                "cndmask_b32" => {
                    let i = if vcc >> l & 1 == 1 { 1 } else { 0 };
                    (a(i), sh(i).cloned())
                }
                "add_nc_u32" => (a(0).wrapping_add(a(1)), taint(2)),
                "and_b32" => (a(0) & a(1), taint(2)),
                "lshlrev_b32" => (a(1) << (a(0) & 31), taint(2)),
                "mul_f32" | "add_f32" => {
                    let (p, q) = (f32::from_bits(a(0)), f32::from_bits(a(1)));
                    let r = if base == "mul_f32" { p * q } else { p + q };
                    if is_den32(a(0)) || is_den32(a(1)) || is_den32(r.to_bits()) {
                        den += 1;
                    }
                    (r.to_bits(), taint(2))
                }
                _ => return err(inst, format!("VOPD op {base} not modelled")),
            };
            writes.push((dn, l, r.0, r.1));
        }
    }
    if dsts[0] == dsts[1] {
        return err(inst, "VOPD halves write the same VGPR");
    }
    g.stats.denorm_f32 += den;
    let wv = &mut g.waves[w];
    for (dn, l, v, s) in writes {
        let i = dn as usize * 64 + l;
        wv.v[i] = v;
        if shadows {
            wv.vsh[i] = s;
        }
    }
    Ok(())
}

// ------------------------------------------------------------------ WMMA

// Item-4 fitted 780M model (`probes::fitted::rdna3`), shared by every run.
thread_local! {
    static MODEL: probes::model::Model = probes::fitted::rdna3();
}

fn vrange(s: &Src) -> R<(u16, u16)> {
    match &s.o {
        Opnd::V(n, c, Half::Full) => Ok((*n, *c)),
        o => Err(format!("VGPR range expected, got {o:?}")),
    }
}

fn overlap(a: (u16, u16), b: (u16, u16)) -> bool {
    a.0 < b.0 + b.1 && b.0 < a.0 + a.1
}

/// V_WMMA_F32_16X16X16_F16 (7.9, layout p.75, wave32): A lane l < 16 = row l, VGPR i holds
/// K = 2i (bits 15:0) and 2i+1 (bits 31:16); B lane l < 16 = column l, same K packing; C/D VGPR i,
/// lane l = element (2i + l / 16, l % 16). Lanes 16-31 of A and B must replicate lanes 0-15.
fn wmma(g: &mut Group, w: usize, inst: &Inst, pc: usize) -> R<()> {
    let o = &inst.x.ops;
    if g.waves[w].lanes != 32 {
        return err(inst, "WMMA in a wave64 not modelled");
    }
    if inst.x.mods.neg_lo.is_some() || inst.x.mods.neg_hi.is_some() || inst.x.mods.op_sel.is_some() || o.iter().any(|s| s.abs || s.neg) {
        return err(inst, "WMMA modifiers not modelled");
    }
    if g.waves[w].exec() != 0xffff_ffff {
        return err(inst, "WMMA with EXEC not all ones not modelled");
    }
    let d = vrange(&o[0])?;
    let a = vrange(&o[1])?;
    let b = vrange(&o[2])?;
    if d.1 != 8 || a.1 != 8 || b.1 != 8 {
        return err(inst, "WMMA register ranges must be 8 VGPRs");
    }
    if overlap(d, a) || overlap(d, b) {
        return err(inst, "WMMA D overlaps A or B (7.9)");
    }
    if let Some(pd) = g.waves[w].last_wmma_d {
        if overlap(pd, a) || overlap(pd, b) {
            return err(inst, "back-to-back dependent WMMA: previous D overlaps A or B with no VALU between (7.9)");
        }
    }
    let c: Option<(u16, u16)> = match &o[3].o {
        Opnd::Imm(0) => None,
        Opnd::V(n, 8, Half::Full) => Some((*n, 8)),
        x => return err(inst, format!("WMMA C operand {x:?} not modelled")),
    };
    for r in [a, b].iter().chain(c.iter()) {
        for i in 0..r.1 {
            g.waves[w].check_ready(Reg::V(r.0 + i, 0), "read of")?;
            g.waves[w].check_ready(Reg::V(r.0 + i, 1), "read of")?;
        }
    }
    for i in 0..8 {
        g.waves[w].check_ready(Reg::V(d.0 + i, 0), "overwrite of")?;
        g.waves[w].check_ready(Reg::V(d.0 + i, 1), "overwrite of")?;
    }
    let shadows = g.use_shadows;
    let wv = &g.waves[w];
    let rd = |r: u16, lane: usize| wv.v[r as usize * 64 + lane];
    // replication of lanes 0-15 into 16-31
    for i in 0..8u16 {
        for l in 0..16 {
            if rd(a.0 + i, l) != rd(a.0 + i, l + 16) || rd(b.0 + i, l) != rd(b.0 + i, l + 16) {
                return err(inst, format!("WMMA A/B lanes 16-31 do not replicate lanes 0-15 (v{} / v{}, lane {l})", a.0 + i, b.0 + i));
            }
        }
    }
    let am = |m: usize, k: usize| -> u16 { (rd(a.0 + (k / 2) as u16, m) >> (16 * (k % 2))) as u16 };
    let bm = |k: usize, n: usize| -> u16 { (rd(b.0 + (k / 2) as u16, n) >> (16 * (k % 2))) as u16 };
    let mut outv = [[0u32; 32]; 8];
    let mut outs: Vec<Option<Sh>> = Vec::new();
    if shadows {
        outs = vec![None; 256];
    }
    let mut sh_err: Option<String> = None;
    MODEL.with(|model| {
        for m in 0..16 {
            let arow: Vec<u16> = (0..16).map(|k| am(m, k)).collect();
            for n in 0..16 {
                let bcol: Vec<u16> = (0..16).map(|k| bm(k, n)).collect();
                let (reg, lane) = (m / 2, (m % 2) * 16 + n);
                let cv = match c {
                    None => 0,
                    Some(c) => rd(c.0 + reg as u16, lane),
                };
                outv[reg][lane] = model.eval(&arow, &bcol, cv, F32, 16);
                if shadows {
                    let (init, prev) = match c {
                        None => ("0".into(), None),
                        Some(c) => match &wv.vsh[(c.0 as usize + reg) * 64 + lane] {
                            Some(Sh::Acc(p)) => ("0".into(), Some(p.clone())),
                            None if cv == 0 => ("0".into(), None),
                            other => {
                                sh_err = Some(format!("WMMA C element ({m},{n}) is not an accumulator ({other:?}, bits {cv:#x})"));
                                ("?".into(), None)
                            }
                        },
                    };
                    let mut prods = Vec::new();
                    for k in 0..16 {
                        let la = g.env.label_of(arow[k]);
                        let lb = g.env.label_of(bcol[k]);
                        if &*la != "0" && &*lb != "0" {
                            prods.push((la, lb));
                        }
                    }
                    outs[reg * 32 + lane] = Some(Sh::Acc(Rc::new(AccNode { init, prev, prods })));
                }
            }
        }
    });
    if let Some(e) = sh_err {
        return err(inst, e);
    }
    let cr = c.map(|c| c.0);
    let wv = &mut g.waves[w];
    for reg in 0..8 {
        for lane in 0..32 {
            let i = (d.0 as usize + reg) * 64 + lane;
            wv.v[i] = outv[reg][lane];
            if shadows {
                wv.vsh[i] = outs[reg * 32 + lane].take();
            }
        }
    }
    g.ev(w as u32, None, pc, Ev::Wmma { inst: pc, d: d.0, a: a.0, b: b.0, c: cr });
    Ok(())
}

// ------------------------------------------------------------------ SMEM

/// Destination of a scalar load (8.1, table 34, and 8.4): SGPRs or VCC, not EXEC, M0 or null; an
/// even register for 2 dwords, a multiple of 4 for more.
pub fn smem_dst_ok(d: &Opnd) -> bool {
    match *d {
        Opnd::S(VCC_LO, c) => c <= 2,
        Opnd::S(n, c) => n + c <= VCC_LO && n % c.clamp(1, 4) == 0,
        _ => false,
    }
}

fn smem(g: &mut Group, w: usize, inst: &Inst, pc: usize) -> R<()> {
    let o = &inst.x.ops;
    let mn = inst.x.mn.as_str();
    let ndw: u32 = match mn {
        "s_load_b128" | "s_buffer_load_b128" => 4,
        "s_load_b256" => 8,
        "s_buffer_load_b64" => 2,
        _ => unreachable!(),
    };
    let (dn, dc) = s_dst(&o[0])?;
    if dc as u32 != ndw {
        return err(inst, "SMEM destination size");
    }
    if !smem_dst_ok(&o[0].o) {
        return err(inst, "scalar load into something else than aligned SGPRs or VCC (8.1)");
    }
    let off = match &o[2].o {
        Opnd::Imm(v) => {
            if *v < 0 || *v >= 1 << 21 {
                return err(inst, "SMEM offset out of range");
            }
            *v as u32
        }
        Opnd::S(NULL, 1) => 0,
        Opnd::S(..) => s_read(g, w, &o[2])?,
        x => return err(inst, format!("SMEM offset {x:?}")),
    };
    let mut data = Vec::new();
    if mn.starts_with("s_load") {
        let base = s_read64(g, w, &o[1])?;
        let addr = base.wrapping_add(off as u64);
        if addr % 4 != 0 || addr < g.set_addr || addr + 4 * ndw as u64 > g.set_addr + 4 * g.set_mem.len() as u64 {
            return err(inst, format!("scalar load at {addr:#x} outside the descriptor set [{:#x}, +{})", g.set_addr, 4 * g.set_mem.len()));
        }
        let i0 = ((addr - g.set_addr) / 4) as usize;
        data.extend_from_slice(&g.set_mem[i0..i0 + ndw as usize]);
    } else {
        let (sn, sc) = match &o[1].o {
            Opnd::S(n, c) => (*n, *c),
            x => return err(inst, format!("buffer resource {x:?}")),
        };
        if sc != 4 {
            return err(inst, "buffer resource must be 4 SGPRs");
        }
        let mut toks = Vec::new();
        for i in 0..4 {
            g.waves[w].check_ready(Reg::S(sn + i), "read of")?;
            toks.push(g.waves[w].s[(sn + i) as usize]);
        }
        let b = g.binding_by_token(&toks)?.clone();
        if b.kind != ResKind::Ubo {
            return err(inst, format!("s_buffer_load from binding {} ({}), not a uniform buffer", b.binding, b.name));
        }
        if off % 4 != 0 || off + 4 * ndw > 16 {
            return err(inst, format!("s_buffer_load of [{off}, {}) outside the 16-byte UBO", off + 4 * ndw));
        }
        let u = g.env.ubo(b.binding)?;
        data.extend_from_slice(&u[(off / 4) as usize..(off / 4 + ndw) as usize]);
        g.ev(w as u32, None, pc, Ev::SmemBuf { b: b.binding, off, n: ndw });
    }
    // written at issue, pending until lgkmcnt proves completion (out of order, 5.6)
    let regs: Vec<Reg> = (0..ndw as u16).map(|i| Reg::S(dn + i)).collect();
    for i in 0..ndw as usize {
        g.waves[w].s[dn as usize + i] = data[i];
    }
    g.waves[w].issue(Cnt::Lgkm, false, inst.line, &regs)?;
    Ok(())
}

// ------------------------------------------------------------------ MUBUF

fn resource(g: &Group, w: usize, s: &Src, n: u16) -> R<Binding> {
    let (sn, sc) = match &s.o {
        Opnd::S(a, c) => (*a, *c),
        x => return Err(format!("resource operand {x:?}")),
    };
    if sc != n {
        return Err(format!("resource must be {n} SGPRs"));
    }
    let mut toks = Vec::new();
    for i in 0..n {
        g.waves[w].check_ready(Reg::S(sn + i), "read of")?;
        toks.push(g.waves[w].s[(sn + i) as usize]);
    }
    Ok(g.binding_by_token(&toks)?.clone())
}

fn mubuf(g: &mut Group, w: usize, inst: &Inst, pc: usize) -> R<()> {
    let x = &inst.x;
    let o = &x.ops;
    let mn = x.mn.as_str();
    if !x.mods.offen || x.mods.idxen {
        return err(inst, "only offen buffer addressing is modelled");
    }
    let b = resource(g, w, &o[2], 4)?;
    let ResKind::Buffer { len } = b.kind else { return err(inst, format!("buffer access to binding {} ({})", b.binding, b.name)) };
    let soff = s_read(g, w, &o[3])?;
    let ioff = x.mods.offset.unwrap_or(0);
    let va = vsrc(g, w, &o[1])?;
    let (dn, dc, dh) = match &o[0].o {
        Opnd::V(n, c, h) => (*n, *c, *h),
        y => return err(inst, format!("buffer data operand {y:?}")),
    };
    let (bytes, store) = match mn {
        "buffer_load_b64" => (8u32, false),
        "buffer_store_b64" => (8, true),
        _ => (2, false),
    };
    if (bytes == 8 && (dc != 2 || dh != Half::Full)) || (bytes == 2 && (dc != 1 || dh != Half::Full)) {
        return err(inst, "buffer data register count");
    }
    let lanes = g.waves[w].lanes;
    let exec = g.waves[w].exec();
    if store {
        for i in 0..dc {
            g.waves[w].check_ready(Reg::V(dn + i, 0), "read of")?;
            g.waves[w].check_ready(Reg::V(dn + i, 1), "read of")?;
        }
    }
    let mut regs = Vec::new();
    if !store {
        if g.waves[w].vgprs_gone {
            return err(inst, "VGPR write after MSG_DEALLOC_VGPRS");
        }
        match mn {
            "buffer_load_d16_b16" => regs.push(Reg::V(dn, 0)),
            "buffer_load_d16_hi_b16" => regs.push(Reg::V(dn, 1)),
            _ => {
                for i in 0..dc {
                    regs.push(Reg::V(dn + i, 0));
                    regs.push(Reg::V(dn + i, 1));
                }
            }
        }
    }
    for l in 0..lanes {
        if exec >> l & 1 == 0 {
            continue;
        }
        let off = va.get(&g.waves[w], l) as u64 + soff as u64 + ioff as u64;
        if off % bytes.min(4) as u64 != 0 {
            return err(inst, format!("misaligned buffer access at byte {off}"));
        }
        if off + bytes as u64 > len {
            return err(inst, format!("buffer {} access [{off}, {}) past its {len} bytes (lane {l})", b.name, off + bytes as u64));
        }
        if store {
            let mut val = Vec::new();
            for i in 0..dc as usize {
                let v = g.waves[w].v[(dn as usize + i) * 64 + l];
                for h in 0..2 {
                    let bits = (v >> (16 * h)) as u16;
                    g.env.buf_write16(b.binding, off + 4 * i as u64 + 2 * h as u64, bits)?;
                    if g.log {
                        val.push(g.env.label_of(bits).to_string());
                    }
                }
            }
            g.ev(w as u32, Some(l as u32), pc, Ev::BufSt { b: b.binding, off, len: bytes, val });
        } else {
            let mut halves = Vec::new();
            for k in 0..(bytes / 2) as u64 {
                halves.push(g.env.buf_read16(b.binding, off + 2 * k)?);
            }
            let data: Vec<u8> = halves.iter().flat_map(|(h, _)| h.to_le_bytes()).collect();
            g.ev(w as u32, Some(l as u32), pc, Ev::BufLd { b: b.binding, off, len: bytes, data });
            let wv = &mut g.waves[w];
            match mn {
                "buffer_load_b64" => {
                    for i in 0..2 {
                        let (lo, ll) = &halves[2 * i];
                        let (hi, lh) = &halves[2 * i + 1];
                        let idx = (dn as usize + i) * 64 + l;
                        wv.v[idx] = *lo as u32 | (*hi as u32) << 16;
                        if !wv.vsh.is_empty() {
                            wv.vsh[idx] = if ll.is_some() || lh.is_some() { Some(Sh::Halves([ll.clone(), lh.clone()])) } else { None };
                        }
                    }
                }
                _ => {
                    let hi = mn.contains("_hi_");
                    let (v16, lab) = &halves[0];
                    let idx = dn as usize * 64 + l;
                    let old = wv.v[idx];
                    wv.v[idx] = if hi { (old & 0xffff) | (*v16 as u32) << 16 } else { (old & 0xffff_0000) | *v16 as u32 };
                    if !wv.vsh.is_empty() {
                        let prev = wv.vsh[idx].take();
                        let new = lab.clone().map(|x| Sh::Halves([Some(x), None]));
                        wv.vsh[idx] = put_half(prev.as_ref(), if hi { 1 } else { 0 }, new);
                    }
                }
            }
        }
    }
    if !store {
        g.waves[w].issue(Cnt::Vm, true, inst.line, &regs)?;
    }
    Ok(())
}

// ------------------------------------------------------------------ MIMG

fn mimg(g: &mut Group, w: usize, inst: &Inst, pc: usize) -> R<()> {
    let x = &inst.x;
    let o = &x.ops;
    let store = x.mn == "image_store";
    let b = resource(g, w, &o[2], 8)?;
    let ResKind::Image { dims } = &b.kind else { return err(inst, format!("image access to binding {} ({})", b.binding, b.name)) };
    let dims = dims.clone();
    let nc = match x.mods.dim.as_deref() {
        Some("SQ_RSRC_IMG_3D") => 3,
        Some("SQ_RSRC_IMG_2D") => 2,
        d => return err(inst, format!("image dim {d:?} not modelled")),
    };
    if nc != dims.len() {
        return err(inst, format!("dim:{nc}D access to a {}D image ({})", dims.len(), b.name));
    }
    // 10.1 Instruction Fields, DMASK: the enabled components (R, G, B, A order) come from / go to
    // consecutive VGPRs; 10.1.2: with D16 two 16-bit components per VGPR, LSBs first.
    let dmask = x.mods.dmask.ok_or_else(|| format!("line {}: image access without dmask", inst.line))?;
    if dmask == 0 || dmask > 0xf {
        return err(inst, format!("dmask {dmask:#x} not modelled"));
    }
    if store && dmask != 0xf {
        return err(inst, "image store with dmask other than 0xf not modelled");
    }
    let chans: Vec<usize> = (0..4).filter(|c| dmask >> c & 1 == 1).collect();
    if x.mods.d16 && chans.len() % 2 == 1 {
        return err(inst, "d16 image load of an odd number of components (high half not specified)");
    }
    let addr: Vec<u16> = match &o[1].o {
        Opnd::V(n, c, Half::Full) if *c as usize == nc => (0..*c).map(|i| n + i).collect(),
        Opnd::V(n, 1, Half::Full) if nc == 1 => vec![*n],
        Opnd::VList(v) if v.len() == nc => v.clone(),
        y => return err(inst, format!("image address {y:?} for {nc} coordinates")),
    };
    for r in &addr {
        g.waves[w].check_ready(Reg::V(*r, 0), "read of")?;
        g.waves[w].check_ready(Reg::V(*r, 1), "read of")?;
    }
    let (dn, dc) = match &o[0].o {
        Opnd::V(n, c, Half::Full) => (*n, *c),
        y => return err(inst, format!("image data {y:?}")),
    };
    let d16 = x.mods.d16;
    if dc as usize != if d16 { chans.len().div_ceil(2) } else { chans.len() } {
        return err(inst, "image data register count does not match dmask/d16");
    }
    if store && d16 {
        return err(inst, "d16 image store not modelled");
    }
    if g.waves[w].vgprs_gone {
        return err(inst, "VGPR access after MSG_DEALLOC_VGPRS");
    }
    if store {
        for i in 0..dc {
            g.waves[w].check_ready(Reg::V(dn + i, 0), "read of")?;
            g.waves[w].check_ready(Reg::V(dn + i, 1), "read of")?;
        }
    }
    let lanes = g.waves[w].lanes;
    let exec = g.waves[w].exec();
    for l in 0..lanes {
        if exec >> l & 1 == 0 {
            continue;
        }
        let c: Vec<i64> = addr.iter().map(|r| g.waves[w].v[*r as usize * 64 + l] as i32 as i64).collect();
        let oob = c.iter().zip(&dims).any(|(x, d)| *x < 0 || *x as u64 >= *d);
        if store {
            if oob {
                return err(inst, format!("image store to {} at {c:?} outside {dims:?}", b.name));
            }
            let mut bits = [0u16; 4];
            let mut val = Vec::new();
            for ch in 0..4 {
                let i = (dn as usize + ch) * 64 + l;
                let v = g.waves[w].v[i];
                let f = f32::from_bits(v);
                let h = f32_to_f16(f);
                // the store converts f32 to the rgba16f format: only exact conversions are modelled
                if f.is_nan() || f16_to_f32(h).to_bits() != v {
                    return err(inst, format!("image store of {v:#010x} (lane {l}) not exactly representable in f16 (conversion not modelled)"));
                }
                bits[ch] = h;
                if g.log {
                    val.push(render_lane(g.waves[w].vsh.get(i).and_then(|s| s.as_ref()), v));
                }
            }
            g.env.store_texel(b.binding, &c, bits)?;
            g.ev(w as u32, Some(l as u32), pc, Ev::ImSt { b: b.binding, at: c, val, bits });
        } else {
            if oob {
                g.diags.push(format!("out-of-bounds fetch of {} at {c:?} (extent {dims:?})", b.name));
            }
            let (t, labels) = g.env.texel(b.binding, &c)?;
            g.ev(w as u32, Some(l as u32), pc, Ev::Fetch { b: b.binding, at: c, data: t });
            let wv = &mut g.waves[w];
            if d16 {
                for i in 0..dc as usize {
                    let idx = (dn as usize + i) * 64 + l;
                    let c0 = chans[2 * i];
                    let c1 = chans[2 * i + 1];
                    wv.v[idx] = t[c0] as u32 | (t[c1] as u32) << 16;
                    if !wv.vsh.is_empty() {
                        wv.vsh[idx] = labels.as_ref().map(|lb| Sh::Halves([Some(lb[c0].clone()), Some(lb[c1].clone())]));
                    }
                }
            } else {
                for (i, &ch) in chans.iter().enumerate() {
                    let idx = (dn as usize + i) * 64 + l;
                    // format conversion rgba16f -> f32 (exact)
                    wv.v[idx] = f16_to_f32(t[ch]).to_bits();
                    if !wv.vsh.is_empty() {
                        wv.vsh[idx] = labels.as_ref().map(|lb| Sh::Taint(Rc::new([lb[ch].clone()].into_iter().filter(|x| &**x != "0").collect())));
                    }
                }
            }
        }
    }
    if !store {
        let regs: Vec<Reg> = (0..dc).flat_map(|i| [Reg::V(dn + i, 0), Reg::V(dn + i, 1)]).collect();
        g.waves[w].issue(Cnt::Vm, true, inst.line, &regs)?;
    }
    Ok(())
}

/// One image-store channel as tv's `fmt_lanes` writes it: the sorted atoms joined by `+`, `0`
/// for a zero constant, `f<value>` for another constant.
pub fn render_lane(sh: Option<&Sh>, bits: u32) -> String {
    match sh {
        Some(s) => {
            let mut set = BTreeSet::new();
            s.atoms(&mut set);
            if set.is_empty() {
                return const_lane(bits);
            }
            set.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("+")
        }
        None => const_lane(bits),
    }
}

fn const_lane(bits: u32) -> String {
    let f = f32::from_bits(bits) as f64;
    if f == 0.0 { "0".into() } else { format!("f{f}") }
}

// ------------------------------------------------------------------ LDS

fn ds(g: &mut Group, w: usize, inst: &Inst, pc: usize) -> R<()> {
    let x = &inst.x;
    let o = &x.ops;
    let mn = x.mn.as_str();
    let lanes = g.waves[w].lanes;
    let exec = g.waves[w].exec();
    let shadows = g.use_shadows;
    if g.waves[w].vgprs_gone {
        return err(inst, "VGPR access after MSG_DEALLOC_VGPRS");
    }
    let is_store = mn.starts_with("ds_store");
    let va = if is_store { vsrc(g, w, &o[0])? } else { vsrc(g, w, &o[1])? };
    let off = x.mods.offset.unwrap_or(0);
    // data registers of stores: read at issue
    let data: Vec<(u16, u16)> = if is_store {
        o[1..].iter().map(|s| vrange(s)).collect::<R<_>>()?
    } else {
        Vec::new()
    };
    for (n, c) in &data {
        for i in 0..*c {
            g.waves[w].check_ready(Reg::V(n + i, 0), "read of")?;
            g.waves[w].check_ready(Reg::V(n + i, 1), "read of")?;
        }
    }
    let mut dregs = Vec::new();
    let (dst, dcount, dhalf) = if !is_store {
        match &o[0].o {
            Opnd::V(n, c, h) => (*n, *c, *h),
            y => return err(inst, format!("LDS destination {y:?}")),
        }
    } else {
        (0, 0, Half::Full)
    };
    if !is_store {
        match mn {
            "ds_load_b64" => {
                if dcount != 2 || dhalf != Half::Full {
                    return err(inst, "ds_load_b64 destination must be 2 VGPRs");
                }
                for i in 0..2 {
                    dregs.push(Reg::V(dst + i, 0));
                    dregs.push(Reg::V(dst + i, 1));
                }
            }
            "ds_load_u16_d16" => dregs.push(Reg::V(dst, 0)),
            "ds_load_u16_d16_hi" => dregs.push(Reg::V(dst, 1)),
            _ => unreachable!(),
        }
        if dhalf != Half::Full {
            return err(inst, "LDS destination with a half suffix");
        }
    }
    for l in 0..lanes {
        if exec >> l & 1 == 0 {
            continue;
        }
        let base = va.get(&g.waves[w], l);
        // (address, size, data words)
        let mut acc: Vec<(u32, u32, Vec<(u32, Option<Sh>)>)> = Vec::new();
        match mn {
            "ds_store_b128" => {
                let (n, c) = data[0];
                if c != 4 {
                    return err(inst, "ds_store_b128 data must be 4 VGPRs");
                }
                let words = (0..4).map(|i| (g.waves[w].v[(n as usize + i) * 64 + l], if shadows { g.waves[w].vsh[(n as usize + i) * 64 + l].clone() } else { None })).collect();
                acc.push((base.wrapping_add(off), 16, words));
            }
            "ds_store_2addr_stride64_b32" => {
                let (o0, o1) = (x.mods.offset0.unwrap_or(0), x.mods.offset1.unwrap_or(0));
                if data.len() != 2 || data[0].1 != 1 || data[1].1 != 1 {
                    return err(inst, "ds_store_2addr data must be two single VGPRs");
                }
                for (k, oo) in [(0usize, o0), (1, o1)] {
                    let n = data[k].0 as usize;
                    acc.push((base.wrapping_add(oo * 256), 4, vec![(g.waves[w].v[n * 64 + l], if shadows { g.waves[w].vsh[n * 64 + l].clone() } else { None })]));
                }
            }
            "ds_load_b64" => acc.push((base.wrapping_add(off), 8, Vec::new())),
            _ => acc.push((base.wrapping_add(off), 2, Vec::new())),
        }
        for (addr, size, words) in acc {
            if addr % size.min(16) != 0 {
                return err(inst, format!("misaligned LDS access of {size} bytes at {addr} (alignment modes not modelled)"));
            }
            g.lds_touch(w as u32, addr, size, is_store).map_err(|e| format!("{}: lane {l}: {e}", inst_text(inst)))?;
            let a = addr as usize;
            if is_store {
                let mut bytes = Vec::new();
                let mut shs = Vec::new();
                for (i, (v, s)) in words.iter().enumerate() {
                    let at = a + 4 * i;
                    g.lds[at..at + 4].copy_from_slice(&v.to_le_bytes());
                    bytes.extend_from_slice(&v.to_le_bytes());
                    if shadows {
                        let st = match s {
                            Some(Sh::Acc(node)) => {
                                let digest = tv::value::fnv1a(tv::value::FNV_BASIS, &node.body());
                                Some(Sh::AccSt(Rc::new(AccSt { wave: w as u32, addr: at as u32, digest, node: node.clone() })))
                            }
                            Some(Sh::AccSt(x)) => Some(Sh::AccSt(x.clone())),
                            Some(Sh::Taint(t)) => Some(Sh::Taint(t.clone())),
                            Some(Sh::HalfTaint(t)) => Some(Sh::HalfTaint(t.clone())),
                            _ => None,
                        };
                        g.lds_sh[at / 4] = st.clone();
                        shs.push(st);
                    }
                }
                g.ev(w as u32, Some(l as u32), pc, Ev::LdsWr { addr, len: size, bytes, sh: shs });
            } else {
                let mut val = Vec::new();
                if g.log && size >= 4 {
                    for i in 0..(size / 4) as usize {
                        let at = a + 4 * i;
                        let bits = u32::from_le_bytes(g.lds[at..at + 4].try_into().unwrap());
                        val.push(match shadows.then(|| g.lds_sh[at / 4].as_ref()).flatten() {
                            Some(Sh::AccSt(x)) => acc_atom(x.wave, x.addr, x.digest),
                            Some(other) => render_lane(Some(other), bits),
                            None => format!("u{bits:08x}"),
                        });
                    }
                }
                let data = g.lds[a..a + size as usize].to_vec();
                g.ev(w as u32, Some(l as u32), pc, Ev::LdsRd { addr, len: size, val, data });
                let wv = &mut g.waves[w];
                match mn {
                    "ds_load_b64" => {
                        for i in 0..2 {
                            let at = a + 4 * i;
                            let idx = (dst as usize + i) * 64 + l;
                            wv.v[idx] = u32::from_le_bytes(g.lds[at..at + 4].try_into().unwrap());
                            if shadows {
                                wv.vsh[idx] = g.lds_sh[at / 4].clone();
                            }
                        }
                    }
                    _ => {
                        let hi = mn.ends_with("_hi");
                        let h = u16::from_le_bytes(g.lds[a..a + 2].try_into().unwrap());
                        let idx = dst as usize * 64 + l;
                        let old = wv.v[idx];
                        wv.v[idx] = if hi { (old & 0xffff) | (h as u32) << 16 } else { (old & 0xffff_0000) | h as u32 };
                        if shadows {
                            if g.lds_sh[a / 4].is_some() {
                                return Err(format!("{}: 16-bit LDS read of a labelled 32-bit value", inst_text(inst)));
                            }
                            let prev = wv.vsh[idx].take();
                            wv.vsh[idx] = put_half(prev.as_ref(), if hi { 1 } else { 0 }, None);
                        }
                    }
                }
            }
        }
    }
    if !is_store {
        g.waves[w].issue(Cnt::Lgkm, true, inst.line, &dregs)?;
    } else {
        // stores have no destination but count in LGKMcnt: they must be waited for before s_barrier
        g.waves[w].issue(Cnt::Lgkm, true, inst.line, &[])?;
    }
    Ok(())
}

pub fn exec_lo_reg() -> u16 {
    EXEC_LO
}

//! Parser of the RADV_DEBUG=shaders disassembly (`disasm:` section, as saved under
//! `isa/results/780m/2026-12-16/isa/*.s`): one instruction per line, `BBn:` labels, the encoding
//! after `;` (ignored: the text is what is executed, so text mutants change behaviour), VOPD dual
//! issue as `x :: y`, and the disassembler's `(then repeated N times)` for N more copies of the
//! line before it.
//!
//! Operands are kept as written; anything the parser does not recognise is an error, never
//! skipped. A modifier it does recognise but the semantics of its instruction do not read is an
//! error too, in the interpreter and in check 5 (`exec::check_mods`).

use std::collections::HashMap;

/// Scalar register numbers of the special names (ISA guide 3.3, table "SGPR / special
/// registers"; 7.2 table 26 "VALU Instruction Operands": 106 VCC_LO, 107 VCC_HI, 124 NULL,
/// 125 M0, 126 EXEC_LO, 127 EXEC_HI).
pub const VCC_LO: u16 = 106;
pub const VCC_HI: u16 = 107;
pub const NULL: u16 = 124;
pub const M0: u16 = 125;
pub const EXEC_LO: u16 = 126;
pub const EXEC_HI: u16 = 127;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Half {
    Full,
    Lo,
    Hi,
}

#[derive(Clone, Debug, PartialEq)]
pub enum Opnd {
    /// SGPRs `n` .. `n + count - 1` (special registers by number).
    S(u16, u16),
    /// VGPRs `n` .. `n + count - 1`, or one half of VGPR `n`.
    V(u16, u16, Half),
    /// NSA address list `[v1, v2, v3]`.
    VList(Vec<u16>),
    /// Integer constant as written (inline constant or literal).
    Imm(i64),
    Label(String),
}

#[derive(Clone, Debug, PartialEq)]
pub struct Src {
    pub o: Opnd,
    pub abs: bool,
    pub neg: bool,
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Mods {
    pub offset: Option<u32>,
    pub offset0: Option<u32>,
    pub offset1: Option<u32>,
    pub dmask: Option<u32>,
    pub dim: Option<String>,
    pub unorm: bool,
    pub d16: bool,
    pub offen: bool,
    pub idxen: bool,
    pub clamp: bool,
    pub op_sel: Option<Vec<u8>>,
    pub op_sel_hi: Option<Vec<u8>>,
    pub neg_lo: Option<Vec<u8>>,
    pub neg_hi: Option<Vec<u8>>,
}

impl Mods {
    /// The modifiers present, by name. Every field is named here, so a new one cannot be left out.
    pub fn present(&self) -> Vec<&'static str> {
        let Mods { offset, offset0, offset1, dmask, dim, unorm, d16, offen, idxen, clamp, op_sel, op_sel_hi, neg_lo, neg_hi } = self;
        [
            ("offset", offset.is_some()),
            ("offset0", offset0.is_some()),
            ("offset1", offset1.is_some()),
            ("dmask", dmask.is_some()),
            ("dim", dim.is_some()),
            ("unorm", *unorm),
            ("d16", *d16),
            ("offen", *offen),
            ("idxen", *idxen),
            ("clamp", *clamp),
            ("op_sel", op_sel.is_some()),
            ("op_sel_hi", op_sel_hi.is_some()),
            ("neg_lo", neg_lo.is_some()),
            ("neg_hi", neg_hi.is_some()),
        ]
        .into_iter()
        .filter_map(|(n, p)| p.then_some(n))
        .collect()
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct Op {
    pub mn: String,
    pub ops: Vec<Src>,
    pub mods: Mods,
    /// Operand text of instructions with a special syntax (s_waitcnt, s_delay_alu, s_sendmsg ...).
    pub raw: String,
}

#[derive(Clone, Debug, PartialEq)]
pub struct Inst {
    /// 1-based line of the `.s` file.
    pub line: usize,
    pub text: String,
    pub x: Op,
    /// The second half of a VOPD pair.
    pub y: Option<Op>,
}

#[derive(Clone, Debug)]
pub struct Prog {
    pub insts: Vec<Inst>,
    /// label -> index of the instruction it precedes
    pub labels: HashMap<String, usize>,
    /// index -> label names that precede it
    pub label_at: HashMap<usize, Vec<String>>,
}

impl Prog {
    pub fn target(&self, l: &str) -> Result<usize, String> {
        self.labels.get(l).copied().ok_or_else(|| format!("unknown label {l}"))
    }
}

fn parse_int(s: &str) -> Option<i64> {
    let (neg, t) = match s.strip_prefix('-') {
        Some(t) => (true, t),
        None => (false, s),
    };
    let v = if let Some(h) = t.strip_prefix("0x") {
        i64::from_str_radix(h, 16).ok()?
    } else if !t.is_empty() && t.bytes().all(|b| b.is_ascii_digit()) {
        t.parse::<i64>().ok()?
    } else {
        return None;
    };
    Some(if neg { -v } else { v })
}

fn parse_reg(s: &str) -> Result<Opnd, String> {
    let special = |n: u16, c: u16| Ok(Opnd::S(n, c));
    match s {
        "vcc_lo" => return special(VCC_LO, 1),
        "vcc_hi" => return special(VCC_HI, 1),
        "vcc" => return special(VCC_LO, 2),
        "exec_lo" => return special(EXEC_LO, 1),
        "exec_hi" => return special(EXEC_HI, 1),
        "exec" => return special(EXEC_LO, 2),
        "m0" => return special(M0, 1),
        "null" => return special(NULL, 1),
        _ => {}
    }
    let kind = s.as_bytes().first().copied();
    if matches!(kind, Some(b's') | Some(b'v')) {
        let rest = &s[1..];
        let (base, count, half) = if let Some(r) = rest.strip_prefix('[').and_then(|r| r.strip_suffix(']')) {
            let (a, b) = r.split_once(':').ok_or_else(|| format!("bad register range {s}"))?;
            let (a, b): (u16, u16) = (a.parse().map_err(|_| format!("bad register {s}"))?, b.parse().map_err(|_| format!("bad register {s}"))?);
            if b < a {
                return Err(format!("bad register range {s}"));
            }
            (a, b - a + 1, Half::Full)
        } else if let Some(r) = rest.strip_suffix(".l") {
            (r.parse().map_err(|_| format!("bad register {s}"))?, 1, Half::Lo)
        } else if let Some(r) = rest.strip_suffix(".h") {
            (r.parse().map_err(|_| format!("bad register {s}"))?, 1, Half::Hi)
        } else {
            (rest.parse().map_err(|_| format!("bad operand {s}"))?, 1, Half::Full)
        };
        return Ok(if kind == Some(b's') {
            if half != Half::Full || base + count > 106 {
                return Err(format!("bad scalar register {s}"));
            }
            Opnd::S(base, count)
        } else {
            if base + count > 256 {
                return Err(format!("bad vector register {s}"));
            }
            Opnd::V(base, count, half)
        });
    }
    Err(format!("bad operand {s}"))
}

fn parse_src(s: &str) -> Result<Src, String> {
    let s = s.trim();
    if let Some(r) = s.strip_prefix('|').and_then(|r| r.strip_suffix('|')) {
        let mut x = parse_src(r)?;
        x.abs = true;
        return Ok(x);
    }
    if let Some(r) = s.strip_prefix("neg(").and_then(|r| r.strip_suffix(')')) {
        let mut x = parse_src(r)?;
        x.neg = true;
        return Ok(x);
    }
    if let Some(r) = s.strip_prefix('[').and_then(|r| r.strip_suffix(']')) {
        if !r.contains(':') {
            let mut v = Vec::new();
            for p in r.split(',') {
                match parse_reg(p.trim())? {
                    Opnd::V(n, 1, Half::Full) => v.push(n),
                    _ => return Err(format!("bad address list {s}")),
                }
            }
            return Ok(Src { o: Opnd::VList(v), abs: false, neg: false });
        }
    }
    if let Some(v) = parse_int(s) {
        return Ok(Src { o: Opnd::Imm(v), abs: false, neg: false });
    }
    if s.starts_with("BB") && s[2..].bytes().all(|b| b.is_ascii_digit()) && s.len() > 2 {
        return Ok(Src { o: Opnd::Label(s.to_string()), abs: false, neg: false });
    }
    if let Some(r) = s.strip_prefix('-') {
        if r.starts_with('v') || r.starts_with('s') {
            let mut x = parse_src(r)?;
            x.neg = true;
            return Ok(x);
        }
    }
    Ok(Src { o: parse_reg(s)?, abs: false, neg: false })
}

fn bits_list(v: &str) -> Result<Vec<u8>, String> {
    let r = v.strip_prefix('[').and_then(|r| r.strip_suffix(']')).ok_or_else(|| format!("bad modifier list {v}"))?;
    r.split(',').map(|x| x.trim().parse::<u8>().map_err(|_| format!("bad modifier list {v}"))).collect()
}

fn parse_mod(m: &mut Mods, t: &str) -> Result<(), String> {
    let num = |v: &str| parse_int(v).map(|x| x as u32).ok_or_else(|| format!("bad modifier {t}"));
    if let Some((k, v)) = t.split_once(':') {
        match k {
            "offset" => m.offset = Some(num(v)?),
            "offset0" => m.offset0 = Some(num(v)?),
            "offset1" => m.offset1 = Some(num(v)?),
            "dmask" => m.dmask = Some(num(v)?),
            "dim" => m.dim = Some(v.to_string()),
            "op_sel" => m.op_sel = Some(bits_list(v)?),
            "op_sel_hi" => m.op_sel_hi = Some(bits_list(v)?),
            "neg_lo" => m.neg_lo = Some(bits_list(v)?),
            "neg_hi" => m.neg_hi = Some(bits_list(v)?),
            _ => return Err(format!("unknown modifier {t}")),
        }
        return Ok(());
    }
    match t {
        "unorm" => m.unorm = true,
        "d16" => m.d16 = true,
        "offen" => m.offen = true,
        "idxen" => m.idxen = true,
        "clamp" => m.clamp = true,
        _ => return Err(format!("unknown modifier {t}")),
    }
    Ok(())
}

/// Split at commas outside brackets/parentheses.
fn split_top(s: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut depth = 0i32;
    let mut cur = String::new();
    let mut bar = false;
    for ch in s.chars() {
        match ch {
            '[' | '(' => depth += 1,
            ']' | ')' => depth -= 1,
            '|' => bar = !bar,
            _ => {}
        }
        if ch == ',' && depth == 0 && !bar {
            out.push(cur.trim().to_string());
            cur.clear();
        } else {
            cur.push(ch);
        }
    }
    if !cur.trim().is_empty() {
        out.push(cur.trim().to_string());
    }
    out
}

/// Split at spaces outside brackets/parentheses/bars.
fn split_ws(s: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut depth = 0i32;
    let mut cur = String::new();
    let mut bar = false;
    for ch in s.chars() {
        match ch {
            '[' | '(' => depth += 1,
            ']' | ')' => depth -= 1,
            '|' => bar = !bar,
            _ => {}
        }
        if ch.is_whitespace() && depth == 0 && !bar {
            if !cur.is_empty() {
                out.push(std::mem::take(&mut cur));
            }
        } else {
            cur.push(ch);
        }
    }
    if !cur.is_empty() {
        out.push(cur);
    }
    out
}

const RAW: [&str; 8] = ["s_waitcnt", "s_delay_alu", "s_sendmsg", "s_clause", "s_nop", "s_waitcnt_depctr", "s_endpgm", "s_barrier"];

pub fn parse_op(s: &str) -> Result<Op, String> {
    let s = s.trim();
    let (mn, rest) = match s.find(char::is_whitespace) {
        Some(i) => (&s[..i], s[i..].trim()),
        None => (s, ""),
    };
    let mut op = Op { mn: mn.to_string(), ops: Vec::new(), mods: Mods::default(), raw: rest.to_string() };
    if RAW.contains(&mn) {
        return Ok(op);
    }
    if rest.is_empty() {
        return Ok(op);
    }
    let parts = split_top(rest);
    let n = parts.len();
    for (i, p) in parts.iter().enumerate() {
        if i + 1 < n {
            op.ops.push(parse_src(p)?);
        } else {
            let toks = split_ws(p);
            let mut it = toks.iter();
            let first = it.next().ok_or_else(|| format!("empty operand in {s}"))?;
            // the last comma-separated part: one operand, then modifiers
            match parse_src(first) {
                Ok(x) => op.ops.push(x),
                Err(e) => {
                    if n == 1 {
                        parse_mod(&mut op.mods, first).map_err(|_| e)?;
                    } else {
                        return Err(format!("{e} in {s}"));
                    }
                }
            }
            for t in it {
                parse_mod(&mut op.mods, t).map_err(|e| format!("{e} in {s}"))?;
            }
        }
    }
    Ok(op)
}

/// Parse a `.s` file (the `disasm:` section as saved, first line `disasm:`).
pub fn parse(text: &str) -> Result<Prog, String> {
    let mut insts: Vec<Inst> = Vec::new();
    let mut labels = HashMap::new();
    let mut label_at: HashMap<usize, Vec<String>> = HashMap::new();
    for (i, raw) in text.lines().enumerate() {
        let line = i + 1;
        let code = raw.split(';').next().unwrap_or("").trim();
        if code.is_empty() || code == "disasm:" {
            continue;
        }
        if let Some(l) = code.strip_suffix(':') {
            if !(l.starts_with("BB") && l[2..].bytes().all(|b| b.is_ascii_digit())) {
                return Err(format!("line {line}: unexpected label {code}"));
            }
            if labels.insert(l.to_string(), insts.len()).is_some() {
                return Err(format!("line {line}: duplicate label {l}"));
            }
            label_at.entry(insts.len()).or_default().push(l.to_string());
            continue;
        }
        if let Some(r) = code.strip_prefix("(then repeated ").and_then(|r| r.strip_suffix(" times)")) {
            let n: usize = r.parse().map_err(|_| format!("line {line}: bad repeat {code}"))?;
            let prev = insts.last().cloned().ok_or_else(|| format!("line {line}: repeat with no instruction"))?;
            for _ in 0..n {
                insts.push(Inst { line, ..prev.clone() });
            }
            continue;
        }
        let (x, y) = match code.split_once(" :: ") {
            Some((a, b)) => (parse_op(a).map_err(|e| format!("line {line}: {e}"))?, Some(parse_op(b).map_err(|e| format!("line {line}: {e}"))?)),
            None => (parse_op(code).map_err(|e| format!("line {line}: {e}"))?, None),
        };
        insts.push(Inst { line, text: code.to_string(), x, y });
    }
    for l in labels.keys() {
        if labels[l] > insts.len() {
            return Err(format!("label {l} past the end"));
        }
    }
    Ok(Prog { insts, labels, label_at })
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn operands() {
        let o = parse_op("image_load v[8:9], [v21, v20, v17], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16").unwrap();
        assert_eq!(o.ops.len(), 3);
        assert_eq!(o.ops[1].o, Opnd::VList(vec![21, 20, 17]));
        assert_eq!(o.mods.dmask, Some(15));
        assert!(o.mods.d16 && o.mods.unorm);
        let o = parse_op("ds_store_2addr_stride64_b32 v108, v186, v187 offset0:4 offset1:6").unwrap();
        assert_eq!((o.mods.offset0, o.mods.offset1), (Some(4), Some(6)));
        let o = parse_op("v_cmp_gt_f32_e64 vcc_lo, s4, |v4|").unwrap();
        assert!(o.ops[2].abs);
        assert_eq!(o.ops[0].o, Opnd::S(VCC_LO, 1));
        let o = parse_op("v_fma_mix_f32 v3, s4, v5, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]").unwrap();
        assert!(o.ops[3].neg);
        assert_eq!(o.mods.op_sel_hi, Some(vec![0, 1, 0]));
        let o = parse_op("buffer_load_b64 v[28:29], v48, s[24:27], 0 offen").unwrap();
        assert!(o.mods.offen);
        assert_eq!(o.ops[3].o, Opnd::Imm(0));
        let o = parse_op("v_cvt_f16_f32_e32 v29.l, v17").unwrap();
        assert_eq!(o.ops[0].o, Opnd::V(29, 1, Half::Lo));
        assert!(parse_op("v_foo v1, bogus").is_err());
        let p = parse("disasm:\nBB0:\n\ts_nop 0 ; bf800000\n\t(then repeated 3 times)\n\ts_branch BB0\n").unwrap();
        assert_eq!(p.insts.len(), 5);
        assert_eq!(p.target("BB0").unwrap(), 0);
    }
}

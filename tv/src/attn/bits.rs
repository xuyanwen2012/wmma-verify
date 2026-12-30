//! Integers of the attention check: 32-bit words of which some bits may not be known, because they came from memory that
//! nobody wrote. Integers of 8 and 16 bits are kept in such a word too, extended with or without a sign as their type has
//! it; an instruction first reads them as it says itself (`viewed`), and its result is cut to its type (`cut`).

use crate::spirv::op::*;

/// The bits, and which of them are known (the others are 0).
pub type Word = (u32, u32);
pub const ALL_BITS: u32 = u32::MAX;

pub fn known(x: u32) -> Word {
    (x, ALL_BITS)
}
fn full(x: Word) -> bool {
    x.1 == ALL_BITS
}

/// The low `bits` of a word, extended to 32 with their sign or with zeros.
pub fn cut((x, k): Word, bits: u32, signed: bool) -> Word {
    if bits >= 32 {
        return (x, k);
    }
    let s = 32 - bits;
    let extend = |x: u32| ((x << s) as i32 >> s) as u32;
    if signed { (extend(x), extend(k)) } else { (x << s >> s, k << s >> s | !(ALL_BITS >> s)) }
}

/// How an instruction reads its small operands: with a sign, without, or None where only the low bits matter.
pub fn sign(o: u16, ext: Option<u32>) -> Option<bool> {
    match (ext, o) {
        (Some(5 | 7 | 39 | 42 | 45 | 74), _) => Some(true),
        (Some(38 | 41 | 44 | 73 | 75), _) => Some(false),
        (Some(_), _) => None,
        (_, U_DIV | U_MOD | SHIFT_RIGHT_LOGICAL | U_CONVERT | CONVERT_U_TO_F | I_EQUAL | I_NOT_EQUAL | BIT_COUNT) => Some(false),
        (_, U_GREATER_THAN | U_GREATER_THAN_EQUAL | U_LESS_THAN | U_LESS_THAN_EQUAL) => Some(false),
        (_, S_DIV | S_REM | S_MOD | SHIFT_RIGHT_ARITHMETIC | S_CONVERT | CONVERT_S_TO_F) => Some(true),
        (_, S_GREATER_THAN | S_GREATER_THAN_EQUAL | S_LESS_THAN | S_LESS_THAN_EQUAL) => Some(true),
        _ => None,
    }
}

/// Whether the second operand is an amount to shift by.
pub fn shifts(o: u16) -> bool {
    matches!(o, SHIFT_LEFT_LOGICAL | SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC)
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Got {
    I(Word),
    B(bool),
    /// It depends on bits that are not known.
    Open,
}

/// An instruction with one or two integer operands. Err: undefined behaviour, or one that is not here.
pub fn int(o: u16, a: Word, b: Word) -> Result<Got, String> {
    let ((x, kx), (y, ky)) = (a, b);
    let (sx, sy) = (x as i32, y as i32);
    let word = |x: u32, k: u32| Ok(Got::I((x & k, k)));
    match o {
        BITWISE_AND => return word(x & y, kx & ky | kx & !x | ky & !y),
        BITWISE_OR => return word(x | y, kx & ky | x | y),
        BITWISE_XOR => return word(x ^ y, kx & ky),
        NOT => return word(!x, kx),
        _ => {}
    }
    if matches!(o, U_DIV | U_MOD | S_DIV | S_REM | S_MOD) {
        if full(b) && y == 0 {
            return Err("integer division by zero".into());
        }
        if !full(a) || !full(b) {
            return Err("integer division of a number that is not known".into());
        }
    }
    if shifts(o) {
        if !full(b) {
            return Err("shift by a number that is not known".into());
        }
        if y >= 32 {
            return Err("shift by 32 or more".into());
        }
        return match o {
            SHIFT_LEFT_LOGICAL => word(x << y, !(!kx << y)),
            SHIFT_RIGHT_LOGICAL => word(x >> y, !(!kx >> y)),
            _ => word((sx >> y) as u32, (kx as i32 >> y) as u32),
        };
    }
    if matches!(o, I_ADD | I_SUB | I_MUL | S_NEGATE) {
        // the low bits, up to the first that is not known in one of the two
        let low = (kx & ky).trailing_ones();
        let k = if low == 32 { ALL_BITS } else { (1 << low) - 1 };
        return word(match o {
            I_ADD => x.wrapping_add(y),
            I_SUB => x.wrapping_sub(y),
            I_MUL => x.wrapping_mul(y),
            _ => x.wrapping_neg(),
        }, k);
    }
    if !full(a) || !full(b) {
        return Ok(Got::Open);
    }
    let i = |x: u32| Ok(Got::I(known(x)));
    let b = |b: bool| Ok(Got::B(b));
    match o {
        U_DIV => i(x / y),
        U_MOD => i(x % y),
        S_DIV | S_REM | S_MOD if (sx, sy) == (i32::MIN, -1) => Err("integer division that overflows".into()),
        S_DIV => i((sx / sy) as u32),
        S_REM => i((sx % sy) as u32),
        S_MOD => i(match sx % sy {
            r if r != 0 && (r < 0) != (sy < 0) => r + sy, // the signs differ, so this cannot overflow
            r => r,
        } as u32),
        BIT_COUNT => i(x.count_ones()),
        I_EQUAL => b(x == y),
        I_NOT_EQUAL => b(x != y),
        U_LESS_THAN => b(x < y),
        U_LESS_THAN_EQUAL => b(x <= y),
        U_GREATER_THAN => b(x > y),
        U_GREATER_THAN_EQUAL => b(x >= y),
        S_LESS_THAN => b(sx < sy),
        S_LESS_THAN_EQUAL => b(sx <= sy),
        S_GREATER_THAN => b(sx > sy),
        S_GREATER_THAN_EQUAL => b(sx >= sy),
        _ => Err(format!("unsupported instruction {}", crate::spirv::op_name(o).unwrap_or("?"))),
    }
}

/// OpBitFieldInsert, SExtract and UExtract. `insert`: the bits to put in.
pub fn field(o: u16, base: Word, insert: Word, offset: u32, count: u32) -> Result<Word, String> {
    if offset > 32 || count > 32 || offset + count > 32 {
        return Err(format!("a bit field of {count} bits from bit {offset}"));
    }
    if count == 0 {
        return Ok(if o == BIT_FIELD_INSERT { base } else { known(0) });
    }
    let mask = ALL_BITS >> (32 - count) << offset;
    Ok(match o {
        BIT_FIELD_INSERT => (base.0 & !mask | insert.0 << offset & mask, base.1 & !mask | insert.1 << offset & mask),
        _ => cut((base.0 >> offset, base.1 >> offset), count, o == BIT_FIELD_S_EXTRACT),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn signed_modulo() {
        for (x, y, want) in [(1_500_000_000, 2_000_000_000, 1_500_000_000), (-1, 5, 4), (1, -5, -4), (-6, -5, -1), (-5, 5, 0), (i32::MIN, i32::MAX, i32::MAX - 1)] {
            let Ok(Got::I(got)) = int(S_MOD, known(x as u32), known(y as u32)) else { panic!("{x} mod {y}") };
            assert_eq!(got.0 as i32, want, "{x} mod {y}");
        }
    }

    /// What is said to be known is right for every value of the bits that are not.
    #[test]
    fn known_bits() {
        let mut h = 7u64;
        let mut next = || {
            h = super::super::dom::splitmix(h);
            h as u32
        };
        for _ in 0..20_000 {
            let k = [next() | next(), next() | next() | 0xff];
            let v = [next(), next()];
            let ops = [BITWISE_AND, BITWISE_OR, BITWISE_XOR, NOT, I_ADD, I_SUB, I_MUL, S_NEGATE];
            let mut all: Vec<(u16, Word)> = ops.iter().map(|o| (*o, (v[1] & k[1], k[1]))).collect();
            all.extend([SHIFT_LEFT_LOGICAL, SHIFT_RIGHT_LOGICAL, SHIFT_RIGHT_ARITHMETIC].map(|o| (o, known(v[1] % 32))));
            for (o, y) in all {
                let x = (v[0] & k[0], k[0]);
                let Ok(Got::I((r, kr))) = int(o, x, y) else { panic!("{o}") };
                let (x2, y2) = (x.0 | next() & !x.1, y.0 | next() & !y.1);
                let Ok(Got::I((r2, ALL_BITS))) = int(o, known(x2), known(y2)) else { panic!("{o}") };
                assert_eq!(r & !kr, 0, "{o}");
                assert_eq!(r2 & kr, r, "{o} of {x:x?} and {y:x?}");
            }
            for (bits, signed) in [(8, false), (8, true), (16, false), (16, true), (32, true)] {
                let x = (v[0] & k[0], k[0]);
                let (r, kr) = cut(x, bits, signed);
                let (r2, full) = cut(known(x.0 | next() & !x.1), bits, signed);
                assert!(full == ALL_BITS && r & !kr == 0 && r2 & kr == r);
            }
        }
        assert_eq!(cut(known(0x1ff), 8, true), known(u32::MAX));
        assert_eq!(cut(known(0x1ff), 8, false), known(255));
        assert_eq!(cut((0, 0x7f), 8, true), (0, 0x7f));
        assert_eq!(cut((0, 0x7f), 8, false), (0, !0x80));
    }

    #[test]
    fn fields() {
        assert_eq!(field(BIT_FIELD_U_EXTRACT, known(0xabcd_1234), known(0), 8, 8), Ok(known(0x12)));
        assert_eq!(field(BIT_FIELD_S_EXTRACT, known(0xabcd_1234), known(0), 24, 8), Ok(known(0xffff_ffab)));
        assert_eq!(field(BIT_FIELD_INSERT, known(0xabcd_1234), known(0xff), 4, 4), Ok(known(0xabcd_12f4)));
        assert_eq!(field(BIT_FIELD_INSERT, known(1), known(0x7fff_fffe), 0, 32), Ok(known(0x7fff_fffe)));
        assert!(field(BIT_FIELD_U_EXTRACT, known(1), known(0), 16, 17).is_err());
        assert_eq!(field(BIT_FIELD_S_EXTRACT, known(1), known(0), 32, 0), Ok(known(0)));
    }
}

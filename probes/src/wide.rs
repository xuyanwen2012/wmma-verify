//! Exact fixed-point arithmetic for the reference model.
//!
//! A `W` is a 384-bit two's-complement integer; its value is `W * 2^-OFF` with OFF = 220.
//! Every finite fp16, fp32 and fp16 x fp16 product is an integer multiple of 2^-149 and below
//! 2^129 in magnitude, and every truncation point a model uses lies above 2^-OFF, so sums of up
//! to 2^30 such terms are held exactly (the top bit is 2^163). No floating point is used.

pub const OFF: i32 = 220;
const L: usize = 6;

#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub struct W(pub [u64; L]);

impl W {
    pub const ZERO: W = W([0; L]);

    /// m * 2^e. Panics if a set bit would fall below 2^-OFF or above the range.
    pub fn term(neg: bool, m: u64, e: i32) -> W {
        if m == 0 { return W::ZERO; }
        let sh = e + OFF;
        assert!(sh >= 0, "term below fixed-point range: m={m} e={e}");
        assert!(sh + 64 - (m.leading_zeros() as i32) < 64 * L as i32 - 2, "term above fixed-point range");
        let w = W::from_u64(m).shl(sh as u32);
        if neg { w.neg() } else { w }
    }
    pub fn from_u64(m: u64) -> W { let mut r = [0; L]; r[0] = m; W(r) }
    pub fn is_neg(&self) -> bool { self.0[L - 1] >> 63 == 1 }
    pub fn is_zero(&self) -> bool { self.0.iter().all(|&x| x == 0) }
    pub fn add(&self, o: &W) -> W {
        let mut r = [0u64; L]; let mut carry = 0u64;
        for i in 0..L {
            let (s1, c1) = self.0[i].overflowing_add(o.0[i]);
            let (s2, c2) = s1.overflowing_add(carry);
            r[i] = s2; carry = (c1 as u64) + (c2 as u64);
        }
        W(r)
    }
    pub fn neg(&self) -> W {
        let mut r = [0u64; L];
        for i in 0..L { r[i] = !self.0[i]; }
        W(r).add(&W::from_u64(1))
    }
    pub fn sub(&self, o: &W) -> W { self.add(&o.neg()) }
    pub fn abs(&self) -> W { if self.is_neg() { self.neg() } else { *self } }
    /// Logical shift left.
    pub fn shl(&self, s: u32) -> W {
        let mut r = [0u64; L];
        let (q, b) = ((s / 64) as usize, s % 64);
        for i in (q..L).rev() {
            let lo = self.0[i - q] << b;
            let hi = if b > 0 && i > q { self.0[i - q - 1] >> (64 - b) } else { 0 };
            r[i] = lo | hi;
        }
        W(r)
    }
    /// Logical shift right (for non-negative values).
    pub fn shr(&self, s: u32) -> W {
        let mut r = [0u64; L];
        if s as usize >= 64 * L { return W(r); }
        let (q, b) = ((s / 64) as usize, s % 64);
        for i in 0..L - q {
            let lo = self.0[i + q] >> b;
            let hi = if b > 0 && i + q + 1 < L { self.0[i + q + 1] << (64 - b) } else { 0 };
            r[i] = lo | hi;
        }
        W(r)
    }
    /// Arithmetic shift right (floor division by 2^s).
    pub fn sar(&self, s: u32) -> W {
        if self.is_neg() { self.neg().add(&W::from_u64(0)).sub_one_floor(s) } else { self.shr(s) }
    }
    fn sub_one_floor(&self, s: u32) -> W {
        // self is |x| for negative x: floor(-|x| / 2^s) = -ceil(|x| / 2^s)
        let q = self.shr(s);
        let ceil = if self.low_nonzero(s) { q.add(&W::from_u64(1)) } else { q };
        ceil.neg()
    }
    /// Number of significant bits of a non-negative value (0 for zero).
    pub fn bitlen(&self) -> i32 {
        for i in (0..L).rev() { if self.0[i] != 0 { return 64 * i as i32 + 64 - self.0[i].leading_zeros() as i32; } }
        0
    }
    pub fn bit(&self, i: u32) -> bool { (i as usize) < 64 * L && (self.0[(i / 64) as usize] >> (i % 64)) & 1 == 1 }
    /// Any of the low `s` bits set (non-negative values).
    pub fn low_nonzero(&self, s: u32) -> bool {
        let s = s.min(64 * L as u32);
        let (q, b) = ((s / 64) as usize, s % 64);
        self.0[..q].iter().any(|&x| x != 0) || (b > 0 && self.0[q] & ((1u64 << b) - 1) != 0)
    }
    pub fn low_u64(&self) -> u64 { self.0[0] }
    pub fn cmp_abs(&self, o: &W) -> std::cmp::Ordering {
        let (a, b) = (self.abs(), o.abs());
        for i in (0..L).rev() { if a.0[i] != b.0[i] { return a.0[i].cmp(&b.0[i]); } }
        std::cmp::Ordering::Equal
    }
    /// Exponent of the most significant bit (value in [2^e, 2^(e+1))), None for zero.
    pub fn msb_exp(&self) -> Option<i32> { let n = self.abs().bitlen(); if n == 0 { None } else { Some(n - 1 - OFF) } }
    /// Truncate to a multiple of 2^p toward zero (sign-magnitude truncation).
    pub fn trunc_rz(&self, p: i32) -> W {
        let s = p + OFF; if s <= 0 { return *self; }
        let m = self.abs().shr(s as u32).shl(s as u32);
        if self.is_neg() { m.neg() } else { m }
    }
    /// Truncate to a multiple of 2^p toward minus infinity (two's-complement truncation).
    pub fn trunc_floor(&self, p: i32) -> W {
        let s = p + OFF; if s <= 0 { return *self; }
        self.sar(s as u32).shl(s as u32)
    }
    /// Exact value as f64 when it is representable (debug printing only).
    pub fn to_f64_approx(&self) -> f64 {
        let a = self.abs(); let mut v = 0f64;
        for i in (0..L).rev() { v = v * 2f64.powi(64) + a.0[i] as f64; }
        let v = v * 2f64.powi(-OFF);
        if self.is_neg() { -v } else { v }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn basics() {
        let a = W::term(false, 3, -2); // 0.75
        let b = W::term(true, 1, -1);  // -0.5
        let s = a.add(&b);
        assert_eq!(s, W::term(false, 1, -2));
        assert_eq!(b.msb_exp(), Some(-1));
        assert_eq!(W::term(true, 3, -2).trunc_rz(-1), W::term(true, 1, -1));
        assert_eq!(W::term(true, 3, -2).trunc_floor(-1), W::term(true, 1, 0));
        assert_eq!(W::term(false, 1, 120).msb_exp(), Some(120));
        assert_eq!(W::term(false, 1, -200).msb_exp(), Some(-200));
        assert_eq!(W::term(true, 5, 0).sar(1), W::term(true, 5, -1));
        assert_eq!(W::term(true, 5, 0).sar(1 + OFF as u32), W::from_u64(3).neg()); // raw floor(-2.5) = -3
    }
}

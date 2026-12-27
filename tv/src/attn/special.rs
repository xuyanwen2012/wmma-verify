//! Special values (item 11): the shipped modules on concrete fp16 inputs (`Ieee`: fp32
//! operations and fp16 conversions rounded to nearest, inf and NaN as in IEEE 754). One head,
//! context capacity 128, the scale ExecuTorch uses by default, 1 / sqrt(D) (SDPA.cpp:1143-1145).
use super::dom::{round16, Ieee};
use super::exec::R;
use super::*;

struct Sp {
    name: &'static str,
    what: String,
    /// input_pos in blocks.
    pos: usize,
    /// Q[s][d], K[c][d], V[c][d] from (row or column, d).
    q: Box<dyn Fn(usize, usize) -> f32>,
    k: Box<dyn Fn(usize, usize) -> f32>,
    v: Box<dyn Fn(usize, usize) -> f32>,
}

fn list(v: &Variant) -> Vec<Sp> {
    let (n, m) = (v.tile_n, v.tile_m);
    let scale = 1.0 / (v.head_dim as f32).sqrt();
    let val = |c: usize, d: usize| ((c * 5 + d * 3) % 17) as f32 - 8.0;
    // a: smallest integer with D * scale * a^2 >= 65520, the first number fp16 rounds to inf
    let g = v.head_dim as f32 * scale;
    let a = (1..).map(|x| x as f32).find(|x| g * x * x >= 65520.0).unwrap();
    let mut l: Vec<Sp> = Vec::new();
    let flat = |name, what: String, pos, q: f32, k: Box<dyn Fn(usize) -> f32>| Sp {
        name, what, pos, q: Box::new(move |_, _| q), k: Box::new(move |c, _| k(c)), v: Box::new(val),
    };
    l.push(flat("score-max-finite", format!("Q = K[c=0] = {}, other K = 0: score {} in column 0", a - 1.0, g * (a - 1.0) * (a - 1.0)), 0, a - 1.0, Box::new(move |c| if c == 0 { a - 1.0 } else { 0.0 })));
    l.push(flat("score-above-fp16", format!("Q = K[c=0] = {a}, other K = 0: score {} in column 0", g * a * a), 0, a, Box::new(move |c| if c == 0 { a } else { 0.0 })));
    l.push(flat("score-below-fp16-only", format!("Q = {a}, K[c=0] = -{a}, other K = 0: row 0 sees only score {}", -g * a * a), 0, a, Box::new(move |c| if c == 0 { -a } else { 0.0 })));
    l.push(flat("score-below-fp16-first-block", format!("Q = {a}, K = -{a} in block 0, 0 after it: every row also sees score 0"), 1, a, Box::new(move |c| if c < n { -a } else { 0.0 })));
    l.push(flat("score-above-fp16-masked", format!("Q = K[c={}] = {a}, other K = 0: only the last row sees the large score", m - 1), 0, a, Box::new(move |c| if c == m - 1 { a } else { 0.0 })));
    l.push(flat("rise-over-88", format!("score 0 in block 0, {} after it: exp of the rise is above fp32", g * 100.0 / g), 1, 1.0, Box::new(move |c| if c < n { 0.0 } else { round16(100.0 / g) })));
    // The accumulator gets e in fp16, the sum gets it in fp32. Largest round16(exp(x)) / exp(x).
    let (kbest, _) = (0x8000u32..0xd000)
        .map(|b| crate::value::f16_value(b as u16) as f32)
        .filter(|k| k * scale > -8.0)
        .map(|k| {
            let e = (round16(k * scale) as f64).exp() as f32;
            (k, round16(e) as f64 / e as f64)
        })
        .fold((0.0, 0.0), |x: (f32, f64), y| if y.1 > x.1 { y } else { x });
    for (name, vv) in [("v-max", 65504.0f32), ("v-next-to-max", 65472.0)] {
        l.push(Sp {
            name, what: format!("V = {vv} everywhere, score 0 in column 0 and {:.6} in the others", round16(kbest * scale)), pos: 1,
            q: Box::new(move |s, d| if d == s % m { 1.0 } else { 0.0 }),
            k: Box::new(move |c, _| if c == 0 { 0.0 } else { kbest }),
            v: Box::new(move |_, _| vv),
        });
    }
    l.push(Sp {
        name: "inf-in-masked-v", what: format!("not a finite input: V[c={}] = inf, scores 0", m - 1), pos: 0,
        q: Box::new(|_, _| 1.0), k: Box::new(|_, _| 0.0), v: Box::new(move |c, d| if c == m - 1 { f32::INFINITY } else { val(c, d) }),
    });
    l.push(Sp {
        name: "inf-in-masked-k", what: format!("not a finite input: K[c={}] = inf", m - 1), pos: 0,
        q: Box::new(|_, _| 1.0), k: Box::new(move |c, _| if c == m - 1 { f32::INFINITY } else { 0.0 }), v: Box::new(val),
    });
    l
}

fn rows(xs: &[usize]) -> String {
    let mut out: Vec<(usize, usize)> = Vec::new();
    for &x in xs {
        match out.last_mut() {
            Some(r) if r.1 + 1 == x => r.1 = x,
            _ => out.push((x, x)),
        }
    }
    if out.is_empty() {
        return "none".into();
    }
    out.iter().map(|(a, b)| if a == b { format!("{a}") } else { format!("{a}..{b}") }).collect::<Vec<_>>().join(", ")
}

pub fn report(ms: &Modules) -> R<String> {
    let mut t = String::from("\nSpecial values: rows of the output (S = one tile) by what they hold; error = |output - fp64 reference|\n");
    for v in &ms.variants {
        for sp in list(v) {
            let c = Case { name: sp.name.into(), v: v.clone(), s: v.tile_m, h: 1, kvh: 1, pos: sp.pos * v.tile_n, cmax: 128, align: ms.pack_cfg.context_align, alone: false };
            let (d, scale) = (v.head_dim, 1.0 / (v.head_dim as f32).sqrt());
            let grid = |rows: usize, f: &dyn Fn(usize, usize) -> f32| (0..rows * d).map(|i| f(i / d, i % d)).collect::<Vec<f32>>();
            let cache = |f: &dyn Fn(usize, usize) -> f32| grid(c.cmax, &|x, y| if x < c.ctx() { f(x, y) } else { f32::NAN });
            let inp = Inputs { q: grid(c.s, &*sp.q), k: cache(&*sp.k), v: cache(&*sp.v), scale };
            if inp.q.iter().chain(&inp.k[..c.ctx() * d]).any(|x| x.is_finite() && round16(*x) != *x) {
                return Err(format!("{}: an input is not an fp16 number", sp.name));
            }
            let keep = Inputs { q: inp.q.clone(), k: inp.k.clone(), v: inp.v.clone(), scale };
            let (f, r) = run_case(ms, &c, &mut Ieee, inp, None);
            let r = r?;
            if f.race.n + f.bounds.n + f.cover.n > 0 {
                return Err("violations in a special-value run".into());
            }
            let (mut nan, mut inf, mut err) = (Vec::new(), Vec::new(), 0f64);
            for s in 0..c.s {
                let o = &r.out.data[s * d..][..d];
                if o.iter().any(|x| x.is_nan()) {
                    nan.push(s);
                } else if o.iter().any(|x| x.is_infinite()) {
                    inf.push(s);
                } else {
                    for (x, want) in o.iter().zip(reference_row(&c, &keep, s, 0)) {
                        err = err.max((*x as f64 - want).abs());
                    }
                }
            }
            t += &format!("{} {}: {}, input_pos {}\n    NaN rows: {}; inf rows: {}; largest error of the other rows {err:.4}\n", v.name, sp.name, sp.what, c.pos, rows(&nan), rows(&inf));
        }
    }
    Ok(t)
}

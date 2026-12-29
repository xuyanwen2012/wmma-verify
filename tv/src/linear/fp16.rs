//! An fp16 linear layer without quantization: `aten.linear` on half tensors. The pack shader puts the weight into
//! blocks of 4 output x 4 input channels in one of the layouts of `host::Weight`, and the layout decides which
//! interface the linear shader has (LI:330-421, GC:24-168; the names of the files are in `host.rs`):
//!
//! | binding | panel | buffer, texture2d |
//! |---|---|---|
//! | 0, 1, 2 | output, input, packed weight | the same |
//! | 3 | bias: a tensor of one element | input sizes |
//! | 4, 5, 6 | input sizes, output sizes, bias sizes | output sizes, -, - |
//! | push constants | weight_B = 1, alpha = 1.0, beta = 1.0 | weight_B = 1 |
//! | constants from 3 on | apply_bias, single_batch, tile_n4 | none |

use super::exec::{self, Buf, Iface, Img, Machine};
use super::host::{fp_weight, Io, Weight};
use super::val::{var, FW, S};
use super::{all_numberings, pack, GroupOut, Job, Stats, Step, Written, MAX_WORDS};
use crate::spec::sym::{E, ZERO};
use crate::spec::Verdict;

/// The f16 elements a work group wrote.
fn halves(m: &mut Machine, g: &mut GroupOut<Written<E>>) {
    for w in std::mem::take(&mut m.buf) {
        let v = match w.val {
            S::F(e @ (E::A(_) | E::C(_))) => Some(e),
            S::U(_) | S::F(E::U(_)) => None,
            _ => {
                g.unknown.get_or_insert(format!("work group {:?}: a stored weight that is neither an element of the weight nor a constant", m.wg));
                return;
            }
        };
        g.data.push((w.b, w.at, v, w.lid));
    }
}

fn i4(v: [u32; 4]) -> Vec<S> {
    v.map(S::I).to_vec()
}

pub fn decide(j: &Job, st: &mut Stats, early: &mut Vec<String>) -> Step<Verdict> {
    let (l, s) = (&j.layer, j.layer.s);
    if s.m == 0 || s.n == 0 || s.k == 0 {
        return Err("a zero size".into());
    }
    if l.bias || l.batch != 1 {
        return Err("bias and batch are not supported for fp16".into());
    }
    let (k4, n4, w) = (s.k.div_ceil(4), s.n.div_ceil(4), fp_weight(l));
    // GC:112-119
    let blocks = if w.tile_n4() > 0 { n4.next_multiple_of(w.tile_n4()) } else { n4 };
    let len = 16 * k4 as u64 * blocks as u64;
    let out = s.m as u64 * exec::row(s.n);
    if [len / 2, out / 8, s.m as u64 * s.k as u64 / 8].iter().any(|x| *x > MAX_WORDS) || s.m.max(s.n).max(s.k) >= 1 << 15 {
        return Err("a shape too large for this tool".into());
    }

    let mut io = Iface {
        s,
        images: vec![],
        ubos: vec![],
        bufs: vec![(1, "t_weight_src", Buf::Source, s.n as u64 * s.k as u64)],
        // GC:71-84: {N, K, B, is_transposed}
        push: i4([s.n, s.k, 1, 1]),
        fp16_sums: false,
        blind: false,
    };
    if w == Weight::Texture2d {
        io.images.push((0, "t_weight_packed", Img::OutHalves, vec![4 * n4, k4]));
    } else {
        io.bufs.push((0, "t_weight_packed", Buf::OutHalves, len));
    }
    if j.no_values {
        return linear(j, w, &vec![None; len as usize], st, early);
    }
    let weight = match pack(j, &io, [n4, k4, 1], len, &halves, st, early)? {
        Ok(w) => w,
        Err(v) => return Ok(Err(v)),
    };
    // The zeros of the last block, if N or K is not a multiple of 4: a shader sums them up like the weight, and
    // sums of constants leave a doubt that sums of data do not. A shader that is right for any value there is right
    // for 0, so only ACCEPT counts.
    if weight.contains(&Some(ZERO)) {
        let any = (0..).zip(&weight).map(|(i, w)| if *w == Some(ZERO) { Some(E::A(var(FW, 1 << 29, i))) } else { *w });
        let (any, mut stats, mut texts) = (any.collect::<Vec<_>>(), st.clone(), early.clone());
        if let Ok(Ok(Verdict::Accept)) = linear(j, w, &any, &mut stats, &mut texts) {
            (*st, *early) = (stats, texts);
            return Ok(Ok(Verdict::Accept));
        }
    }
    linear(j, w, &weight, st, early)
}

fn linear(j: &Job, w: Weight, weight: &[Option<E>], st: &mut Stats, early: &mut Vec<String>) -> Step<Verdict> {
    let (l, s) = (&j.layer, j.layer.s);
    let (k4, n4, texture) = (s.k.div_ceil(4), s.n.div_ceil(4), w == Weight::Texture2d);
    let mut io = Iface { s, images: vec![], ubos: vec![], bufs: vec![], push: vec![S::I(1)], fp16_sums: j.fp16_sums, blind: j.no_values };
    if l.io == Io::Buffer {
        io.bufs.extend([(0, "t_output", Buf::Out, s.m as u64 * exec::row(s.n)), (1, "t_mat1", Buf::Input, s.m as u64 * exec::row(s.k))]);
    } else {
        io.images.extend([(0, "t_output", Img::Out, vec![n4, s.m, 1]), (1, "t_mat1", Img::Input, vec![k4, s.m, 1])]);
    }
    if texture {
        io.images.push((2, "t_weight_packed", Img::Halves(weight), vec![4 * n4, k4]));
    } else {
        io.bufs.push((2, "t_weight_packed", Buf::Halves(weight), weight.len() as u64));
    }
    let mut sizes = vec![("mat1_sizes", i4([s.k, s.m, 1, 1])), ("out_sizes", i4([s.n, s.m, 1, 1]))];
    let mut first = 3;
    if w.tile_n4() > 0 {
        if l.io == Io::Buffer {
            // one element, padded like every row
            io.bufs.push((3, "t_bias", Buf::Bias, 4));
        } else {
            io.images.push((3, "t_bias", Img::Unused, vec![1, 1, 1]));
        }
        sizes.push(("bias_sizes", i4([1, 1, 1, 1])));
        io.push.extend([S::I(1f32.to_bits()); 2]);
        first = 4;
    }
    io.ubos.extend(sizes.into_iter().zip(first..).map(|((name, v), b)| (b, name, v)));
    all_numberings(j, &io, st, early)
}

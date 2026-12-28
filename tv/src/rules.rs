//! Rules about a module and about the ways of its invocations that do not depend on what the shader computes.
//! `tv spec` and `tv linear` share them; the operands of single instructions are in `spec/operands.rs`.

use std::collections::HashMap;

use crate::spec::sym::{unk, Bad, R};
use crate::spirv::{op, op_name, Id, Module};

// ---------------------------------------------------------------- the module

/// "The consumer is free to assume aliasing is not present between memory object declarations": an
/// OpVariable and an OpFunctionParameter of pointer type are such declarations. The interpreters give
/// the result with aliasing. So a function may not get one variable through two of its parameters, nor
/// a pointer to memory that it also reaches without the parameter. (Two parameters of the caller are
/// different variables for the same reason. Two variables are different memory, except on one binding:
/// the interpreters see to that.) `class`: the storage class of a value that is a pointer.
pub fn no_alias(m: &Module, class: &dyn Fn(Id) -> R<Option<u32>>) -> R<()> {
    use crate::spec::exec::sc;
    let base = |mut id: Id| loop {
        let i = m.inst(id);
        match i.op {
            op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN | op::COPY_OBJECT => id = i.w[2],
            _ => return id,
        }
    };
    for i in m.insts.iter().filter(|i| i.op == op::FUNCTION_CALL) {
        let at = format!("{} at word {}", op_name(i.op).unwrap_or("?"), i.word);
        let mut seen = vec![];
        for a in &i.w[3..] {
            let Some(c) = class(*a)? else { continue };
            if matches!(c, sc::PRIVATE | sc::WORKGROUP | sc::STORAGE_BUFFER) {
                return unk(format!("{at}: a pointer to a global variable as an argument, which may alias it"));
            }
            if c == sc::FUNCTION && seen.contains(&base(*a)) {
                return unk(format!("{at}: two pointers to one variable, which the compiler may take as different"));
            }
            seen.push(base(*a));
        }
    }
    Ok(())
}

/// The value of a specialization constant.
pub enum Lit {
    B(bool),
    I(u32),
    /// a vector: the type of its components, and they
    V(Id, Vec<Lit>),
}

/// The module with the constants of the question in place of its specialization constants, to be
/// validated: `spirv-val` looks only at the defaults of the module itself, so the length of an array or
/// the size of a matrix may break a rule that it did not see. OpSpecConstantOp becomes its value; one
/// that is undefined stays, which is valid too. `word`: the value of each OpSpecConstant; `lit`: that of a
/// constant with a type and an id, None if it is not one of `Lit`.
pub fn frozen(m: &Module, word: &HashMap<Id, u32>, lit: &dyn Fn(Id, Id) -> R<Option<Lit>>) -> R<Vec<u32>> {
    fn put(out: &mut Vec<u32>, o: u16, w: &[u32]) {
        out.push((w.len() as u32 + 1) << 16 | o as u32);
        out.extend(w);
    }
    fn freeze(t: Id, id: Id, v: &Lit, bound: &mut u32, out: &mut Vec<u32>) {
        match v {
            Lit::B(b) => put(out, if *b { op::CONSTANT_TRUE } else { op::CONSTANT_FALSE }, &[t, id]),
            Lit::I(x) => put(out, op::CONSTANT, &[t, id, *x]),
            Lit::V(e, xs) => {
                let mut w = vec![t, id];
                for x in xs {
                    *bound += 1;
                    let new = *bound - 1;
                    w.push(new);
                    freeze(*e, new, x, bound, out);
                }
                put(out, op::CONSTANT_COMPOSITE, &w);
            }
        }
    }
    let (mut out, mut bound) = (m.head.to_vec(), m.bound);
    for i in &m.insts {
        let w = &i.w;
        match i.op {
            op::DECORATE if w[1] == 1 => {}
            op::SPEC_CONSTANT => put(&mut out, op::CONSTANT, &[w[0], w[1], word[&w[1]]]),
            op::SPEC_CONSTANT_TRUE | op::SPEC_CONSTANT_FALSE => match lit(w[0], w[1])? {
                Some(v @ Lit::B(_)) => freeze(w[0], w[1], &v, &mut bound, &mut out),
                _ => return unk("a boolean specialization constant"),
            },
            op::SPEC_CONSTANT_COMPOSITE => put(&mut out, op::CONSTANT_COMPOSITE, w),
            op::SPEC_CONSTANT_OP => match lit(w[0], w[1])? {
                Some(v) => freeze(w[0], w[1], &v, &mut bound, &mut out),
                None => put(&mut out, i.op, w),
            },
            _ => put(&mut out, i.op, w),
        }
    }
    out[3] = bound;
    Ok(out)
}

/// The module is valid with the constants of the question, not only with its defaults.
pub fn valid(frozen: R<Vec<u32>>) -> Result<(), String> {
    let words = frozen.map_err(|e| match e {
        Bad::Unknown(e) => e,
        Bad::Undef(e, _) => format!("undefined value: {e}"),
        Bad::Behaviour(e) => format!("undefined behaviour: {e}"),
    })?;
    let bytes: Vec<u8> = words.iter().flat_map(|w| w.to_le_bytes()).collect();
    crate::spec::cli::validate(&bytes).map_err(|e| format!("with the constants of this question, {e}"))
}

// ---------------------------------------------------------------- the ways of the invocations

/// A structured loop or selection that an invocation has entered and not left.
#[derive(Clone, Copy)]
pub struct Open {
    pub header: Id,
    pub merge: Id,
    /// the continue target of a loop, 0 for a selection
    pub cont: Id,
    /// iteration of a loop
    pub iter: u32,
}

/// An entry of a log. Between two barriers, invocations that start at one dynamic instance and have
/// the same log so far are at the same one.
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Way {
    /// a conditional branch or switch went to `to`, with `depth` open constructs
    Branch { to: Id, depth: u32 },
    /// left a construct through its merge block; this many stay open
    Merge(u32),
    /// left constructs in another way (`continue`, next iteration, return); this many stay open
    Leave(u32),
    /// executed an instruction that the subgroup has to execute together
    Tangled(u32),
}

/// Where an invocation is in the structured control flow, and how it came there.
#[derive(Default)]
pub struct Trail {
    /// the open constructs, outermost first; those of the current function start at `base`
    pub open: Vec<Open>,
    pub base: usize,
    /// the way taken since the last barrier
    pub log: Vec<Way>,
}

impl Trail {
    pub fn clear(&mut self) {
        self.open.clear();
        self.base = 0;
        self.log.clear();
    }

    pub fn selection(&mut self, header: Id, merge: Id) {
        self.open.push(Open { header, merge, cont: 0, iter: 0 });
    }

    /// At an OpLoopMerge: a new loop, or the next iteration of the innermost one.
    pub fn enter_loop(&mut self, header: Id, merge: Id, cont: Id) {
        match self.open[self.base..].last_mut() {
            Some(l) if l.cont != 0 && l.header == header => l.iter += 1,
            _ => self.open.push(Open { header, merge, cont, iter: 0 }),
        }
    }

    /// Leave the open constructs from number `n` on.
    fn leave(&mut self, n: usize, log: bool, how: fn(u32) -> Way) {
        if n < self.open.len() {
            self.open.truncate(n);
            if log {
                self.log.push(how(n as u32));
            }
        }
    }

    pub fn branch(&mut self, to: Id) {
        self.log.push(Way::Branch { to, depth: self.open.len() as u32 });
    }

    /// Out of a construct to its merge block, or inside a loop to its continue target or header. A block
    /// declares its merge block alone, and the innermost open one is meant.
    pub fn jump(&mut self, target: Id, log: bool) {
        if let Some(i) = self.open[self.base..].iter().rposition(|o| o.merge == target) {
            self.leave(self.base + i, log, Way::Merge);
        }
        if let Some(i) = self.open[self.base..].iter().rposition(|o| o.cont != 0 && (o.cont == target || o.header == target)) {
            self.leave(self.base + i + 1, log, Way::Leave);
        }
    }

    /// Into a function; the result belongs to the frame of the caller, for `ret`.
    pub fn call(&mut self) -> usize {
        std::mem::replace(&mut self.base, self.open.len())
    }
    pub fn ret(&mut self, base: usize, log: bool) {
        self.leave(self.base, log, Way::Leave);
        self.base = base;
    }

    /// Call sites (`frames`: the place of each call and the caller's `base`) and iterations of the enclosing
    /// loops. Invocations that differ in this are at different dynamic instances for sure; those that do
    /// not may still be (`converged`).
    pub fn path(&self, frames: &[(usize, usize)]) -> Vec<u32> {
        let mut v = Vec::new();
        let mut from = 0;
        let iters = |v: &mut Vec<u32>, o: &[Open]| v.extend(o.iter().filter(|o| o.cont != 0).flat_map(|o| [o.header, o.iter]));
        for (n, f) in frames.iter().enumerate() {
            let to = frames.get(n + 1).map_or(self.base, |g| g.1);
            iters(&mut v, &self.open[from..to]);
            v.extend([f.0 as u32, u32::MAX]);
            from = to;
        }
        iters(&mut v, &self.open[from..]);
        v
    }
}

/// Compares the ways of all invocations since the last barrier, where they were at one dynamic
/// instance (so all open constructs were entered uniformly). `sg`: the subgroup of each. Returns whether
/// they are at one again, and the first instruction that a subgroup did not provably execute together,
/// with two invocations that came to it on different ways.
pub fn converged(logs: &[&[Way]], sg: &[u32]) -> (bool, Option<(usize, usize, u32)>) {
    let mut at = vec![0; logs.len()];
    let mut why = None;
    let uniform = loop {
        // uniform here: as far as all logs agree
        let mut same = logs[0].len() - at[0];
        for (l, a) in logs.iter().zip(&at) {
            same = logs[0][at[0]..at[0] + same].iter().zip(&l[*a..]).take_while(|(x, y)| x == y).count();
        }
        at.iter_mut().for_each(|a| *a += same);
        if logs.iter().zip(&at).all(|(l, a)| l.len() == *a) {
            break true;
        }
        // The first difference is a conditional branch, because a way is determined by its branches.
        // Any other one (or a log that ends) is an error of this tool, and is not taken as uniform.
        let mut depth = u32::MAX;
        for (l, a) in logs.iter().zip(&at) {
            match l.get(*a) {
                Some(Way::Branch { depth: d, .. }) if depth == u32::MAX || depth == *d => depth = *d,
                _ => depth = 0,
            }
        }
        // the innermost construct that all of them leave through its merge block
        let mut left = vec![0; depth as usize];
        let mut to = vec![vec![0; logs.len()]; depth as usize];
        for (k, (l, a)) in logs.iter().zip(&at).enumerate() {
            let mut low = depth;
            for (n, w) in l[*a..].iter().enumerate() {
                match w {
                    Way::Merge(d) if *d < low => {
                        low = *d;
                        left[low as usize] += 1;
                        to[low as usize][k] = a + n + 1;
                    }
                    Way::Leave(d) if *d < low => low = *d,
                    _ => {}
                }
                if low == 0 {
                    break;
                }
            }
        }
        let merge = left.iter().rposition(|n| *n == logs.len());
        let end: Vec<usize> = match merge {
            Some(d) => std::mem::take(&mut to[d]),
            None => logs.iter().map(|l| l.len()).collect(),
        };
        // On the way there, invocations of a subgroup are together as long as their ways are the same.
        for j in 0..logs.len() {
            let f = sg.iter().position(|s| *s == sg[j]).unwrap();
            let (x, y) = (&logs[f][at[f]..end[f]], &logs[j][at[j]..end[j]]);
            let same = x.iter().zip(y).take_while(|(x, y)| x == y).count();
            if let Some(Way::Tangled(pc)) = x[same..].iter().chain(&y[same..]).find(|w| matches!(w, Way::Tangled(_))) {
                why.get_or_insert((f, j, *pc));
            }
        }
        at = end;
        if merge.is_none() {
            break false;
        }
    };
    (uniform, why)
}

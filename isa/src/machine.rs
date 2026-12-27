//! State of one work group on the interpreted 780M: waves (SGPRs, VGPRs, EXEC, VCC, SCC, PC),
//! LDS, the resources behind the descriptor set, outstanding memory operations, and the event log.
//!
//! Section references are to AMD "RDNA3" Instruction Set Architecture Reference Guide (February
//! 2023), `docs/FINDINGS-item9.md` lists what is taken from elsewhere (driver setup).
//!
//! Memory counters (5.6 "Data Dependency Resolution"): a load writes its destination when it is
//! issued, and the destination stays *pending* until an `s_waitcnt` proves the load complete.
//! Reading a pending register, or overwriting it with anything other than a later load of the
//! same in-order group, is an error. Completion rule for `s_waitcnt X(N)`: the counter is at
//! most N, so at least `outstanding - N` operations of that counter completed; VMcnt operations
//! and the LDS operations of LGKMcnt complete in issue order ("the counter-decrement still
//! reflects in-order completion"), scalar memory loads and messages "may return completely
//! out-of-order", so with k of them outstanding only the oldest `outstanding - N - k` LDS
//! operations are known complete and a scalar load only when `N` = 0 forces all.

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::rc::Rc;

use crate::asm::{Half, Inst, Opnd, Prog, Src, EXEC_HI, EXEC_LO, M0, NULL, VCC_HI, VCC_LO};

pub type R<T> = Result<T, String>;

/// Value shadows (labels of the data a value carries), kept only in labelled runs.
#[derive(Clone, Debug)]
pub enum Sh {
    /// Two f16 halves, each the label of an input element (or none).
    Halves([Option<Rc<str>>; 2]),
    /// A WMMA accumulator element: its products.
    Acc(Rc<AccNode>),
    /// An accumulator element read back from LDS: who stored it, where, and its content digest.
    AccSt(Rc<AccSt>),
    /// Anything computed from labelled values: the set of atoms it depends on.
    Taint(Rc<BTreeSet<Rc<str>>>),
    /// Two f16 halves computed separately (packed math, 7.5): the atoms of each half.
    HalfTaint([Option<Rc<BTreeSet<Rc<str>>>>; 2]),
}

#[derive(Debug)]
pub struct AccNode {
    /// initial value label ("0" for the zero accumulator)
    pub init: Rc<str>,
    pub prev: Option<Rc<AccNode>>,
    /// (A element, B element) for k = 0..15 of one WMMA, zero operands left out
    pub prods: Vec<(Rc<str>, Rc<str>)>,
}

impl AccNode {
    /// `elem_body` of tv (value.rs): `init=..;` if nonzero, then `a*b;` per product in order.
    pub fn body(&self) -> String {
        let mut chain: Vec<&AccNode> = Vec::new();
        let mut cur = Some(self);
        while let Some(n) = cur {
            chain.push(n);
            cur = n.prev.as_deref();
        }
        chain.reverse();
        let mut s = String::new();
        let init = &chain[0].init;
        if &**init != "0" {
            s += &format!("init={init};");
        }
        for n in chain {
            for (a, b) in &n.prods {
                s += a;
                s.push('*');
                s += b;
                s.push(';');
            }
        }
        s
    }
}

#[derive(Debug)]
pub struct AccSt {
    pub wave: u32,
    pub addr: u32,
    pub digest: u64,
    pub node: Rc<AccNode>,
}

impl Sh {
    pub fn atoms(&self, out: &mut BTreeSet<Rc<str>>) {
        match self {
            Sh::Halves(h) => {
                for x in h.iter().flatten() {
                    if &**x != "0" {
                        out.insert(x.clone());
                    }
                }
            }
            Sh::Acc(n) => {
                out.insert(format!("accreg#{}", tv::value::fnv1a(tv::value::FNV_BASIS, &n.body())).into());
            }
            Sh::AccSt(a) => {
                out.insert(acc_atom(a.wave, a.addr, a.digest).into());
            }
            Sh::Taint(t) => out.extend(t.iter().cloned()),
            Sh::HalfTaint(h) => {
                for t in h.iter().flatten() {
                    out.extend(t.iter().cloned());
                }
            }
        }
    }
    pub fn half_atoms(&self, h: usize, out: &mut BTreeSet<Rc<str>>) {
        match self {
            Sh::Halves(x) => {
                if let Some(l) = &x[h] {
                    if &**l != "0" {
                        out.insert(l.clone());
                    }
                }
            }
            Sh::HalfTaint(x) => {
                if let Some(t) = &x[h] {
                    out.extend(t.iter().cloned());
                }
            }
            other => other.atoms(out),
        }
    }
}

/// Atom of an accumulator element stored by `wave` at LDS byte `addr`; renamed to tv's
/// `acc(sg,at,r,c)#h` by the comparison (the mapping is in `compare.rs`).
pub fn acc_atom(wave: u32, addr: u32, digest: u64) -> String {
    format!("accst({wave},{addr})#{digest}")
}

pub fn taint_of(parts: &[Option<&Sh>]) -> Option<Sh> {
    let mut set = BTreeSet::new();
    let mut any = false;
    for p in parts.iter().flatten() {
        any = true;
        p.atoms(&mut set);
    }
    if any { Some(Sh::Taint(Rc::new(set))) } else { None }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Cnt {
    Vm,
    Lgkm,
}

#[derive(Clone, Debug)]
struct Pend {
    id: u32,
    cnt: Cnt,
    /// in-order within its counter (VMEM loads; LDS); false: SMEM, messages
    ordered: bool,
    line: usize,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Reg {
    S(u16),
    /// VGPR, half (0 low, 1 high)
    V(u16, u8),
}

pub const POISON: u32 = 0xBAAD_F00D;

pub struct Wave {
    pub id: u32,
    pub lanes: usize,
    pub s: [u32; 128],
    pub scc: bool,
    /// v[reg * 64 + lane]
    pub v: Vec<u32>,
    pub vsh: Vec<Option<Sh>>,
    pub pc: usize,
    pub done: bool,
    pub at_barrier: Option<usize>,
    pend: Vec<Pend>,
    /// register -> id of the outstanding operation that wrote it
    pending: HashMap<Reg, (u32, usize)>,
    next_id: u32,
    /// number of the barrier interval this wave is in
    pub iv: u32,
    /// after s_sendmsg MSG_DEALLOC_VGPRS
    pub vgprs_gone: bool,
    /// D range of the previous VALU instruction if it was a WMMA (7.9 back-to-back rule)
    pub last_wmma_d: Option<(u16, u16)>,
}

impl Wave {
    pub fn new(id: u32, lanes: usize, shadows: bool) -> Wave {
        Wave {
            id,
            lanes,
            s: [POISON; 128],
            scc: false,
            v: vec![POISON; 256 * 64],
            vsh: if shadows { vec![None; 256 * 64] } else { Vec::new() },
            pc: 0,
            done: false,
            at_barrier: None,
            pend: Vec::new(),
            pending: HashMap::new(),
            next_id: 1,
            iv: 0,
            vgprs_gone: false,
            last_wmma_d: None,
        }
    }
    pub fn exec(&self) -> u64 {
        if self.lanes == 32 { self.s[EXEC_LO as usize] as u64 } else { self.s[EXEC_LO as usize] as u64 | (self.s[EXEC_HI as usize] as u64) << 32 }
    }
    pub fn set_exec(&mut self, m: u64) {
        self.s[EXEC_LO as usize] = m as u32;
        if self.lanes == 64 {
            self.s[EXEC_HI as usize] = (m >> 32) as u32;
        }
    }
    pub fn vcc(&self) -> u64 {
        if self.lanes == 32 { self.s[VCC_LO as usize] as u64 } else { self.s[VCC_LO as usize] as u64 | (self.s[VCC_HI as usize] as u64) << 32 }
    }

    // ---------------------------------------------------------------- outstanding operations

    /// Check that a register is not written by an outstanding load (a read, or an overwrite).
    pub fn check_ready(&self, r: Reg, what: &str) -> R<()> {
        if let Some((id, line)) = self.pending.get(&r) {
            let _ = id;
            return Err(format!("{what} {} before an s_waitcnt covering the load at line {line}", reg_name(r)));
        }
        Ok(())
    }
    /// Record an issued memory operation writing `regs` (written at issue, pending until waited).
    pub fn issue(&mut self, cnt: Cnt, ordered: bool, line: usize, regs: &[Reg]) -> R<()> {
        let id = self.next_id;
        self.next_id += 1;
        for r in regs {
            if let Some((old, oline)) = self.pending.get(r) {
                let op = self.pend.iter().find(|p| p.id == *old).unwrap();
                // a later load of the same in-order group may overwrite: it completes later
                if !(op.cnt == cnt && op.ordered && ordered) {
                    return Err(format!("load at line {line} overwrites {} still pending from line {oline} (different return order)", reg_name(*r)));
                }
            }
        }
        for r in regs {
            self.pending.insert(*r, (id, line));
        }
        self.pend.push(Pend { id, cnt, ordered, line });
        Ok(())
    }
    fn complete(&mut self, id: u32) {
        self.pend.retain(|p| p.id != id);
        self.pending.retain(|_, (i, _)| *i != id);
    }
    /// `s_waitcnt` for one counter (5.6).
    pub fn wait(&mut self, cnt: Cnt, n: u32) {
        let ops: Vec<Pend> = self.pend.iter().filter(|p| p.cnt == cnt).cloned().collect();
        let total = ops.len() as i64;
        let c = total - n as i64;
        if c <= 0 {
            return;
        }
        let unordered = ops.iter().filter(|p| !p.ordered).count() as i64;
        let ordered: Vec<&Pend> = ops.iter().filter(|p| p.ordered).collect();
        let k = (c - unordered).max(0) as usize;
        let mut done: Vec<u32> = ordered.iter().take(k).map(|p| p.id).collect();
        if c >= total {
            done.extend(ops.iter().filter(|p| !p.ordered).map(|p| p.id));
        }
        for id in done {
            self.complete(id);
        }
    }
    pub fn outstanding_lds(&self) -> Vec<usize> {
        self.pend.iter().filter(|p| p.cnt == Cnt::Lgkm && p.ordered).map(|p| p.line).collect()
    }
    pub fn outstanding(&self) -> usize {
        self.pend.len()
    }
}

pub fn reg_name(r: Reg) -> String {
    match r {
        Reg::S(n) => match n {
            VCC_LO => "vcc_lo".into(),
            VCC_HI => "vcc_hi".into(),
            M0 => "m0".into(),
            NULL => "null".into(),
            EXEC_LO => "exec_lo".into(),
            EXEC_HI => "exec_hi".into(),
            n => format!("s{n}"),
        },
        Reg::V(n, 0) => format!("v{n}.l"),
        Reg::V(n, _) => format!("v{n}.h"),
    }
}

// -------------------------------------------------------------------- resources and events

/// What a descriptor-set binding holds.
#[derive(Clone, Debug, PartialEq)]
pub enum ResKind {
    /// sampled or storage image: dimensions (x, y, z); rgba16f
    Image { dims: Vec<u64> },
    /// storage buffer of `len` bytes
    Buffer { len: u64 },
    /// uniform buffer, 16 bytes (ivec4)
    Ubo,
}

#[derive(Clone, Debug)]
pub struct Binding {
    pub binding: u32,
    pub name: String,
    /// byte offset of its descriptor in the set
    pub offset: u32,
    /// descriptor size in bytes (32 image, 64 combined image sampler, 16 buffer)
    pub size: u32,
    pub kind: ResKind,
}

/// Token for dword `j` of the descriptor of `binding` (the descriptor memory is opaque: memory
/// instructions check that their resource registers hold exactly the tokens of one binding).
pub fn desc_token(binding: u32, j: u32) -> u32 {
    0xD500_0000 | binding << 8 | j
}

/// The data side of a dispatch: input images, buffers, UBO contents, output.
pub trait Env {
    /// Texel of an input image (4 f16 lanes) and its labels (labelled runs).
    fn texel(&mut self, binding: u32, c: &[i64]) -> R<([u16; 4], Option<[Rc<str>; 4]>)>;
    fn store_texel(&mut self, binding: u32, c: &[i64], t: [u16; 4]) -> R<()>;
    /// 16-bit element of a storage buffer at byte offset `off` (even) and its label.
    fn buf_read16(&mut self, binding: u32, off: u64) -> R<(u16, Option<Rc<str>>)>;
    fn buf_write16(&mut self, binding: u32, off: u64, v: u16) -> R<()>;
    fn ubo(&self, binding: u32) -> R<[u32; 4]>;
    /// Label of f16 bits (labelled runs); "0" for zero.
    fn label_of(&self, bits: u16) -> Rc<str>;
    fn labelled(&self) -> bool;
}

#[derive(Clone, Debug)]
pub enum Ev {
    /// image load by a lane at texel coordinates
    /// (and the f16 bits of the texel's four channels it returned)
    Fetch { b: u32, at: Vec<i64>, data: [u16; 4] },
    /// buffer load: bytes [off, off+len) of binding b, and the bytes read
    BufLd { b: u32, off: u64, len: u32, data: Vec<u8> },
    /// buffer store with the labels of the halves written
    BufSt { b: u32, off: u64, len: u32, val: Vec<String> },
    /// image store: coordinates, per-channel atom sets, the f16 bits
    ImSt { b: u32, at: Vec<i64>, val: Vec<String>, bits: [u16; 4] },
    /// LDS read: bytes [addr, addr+len) and, per dword touched, the value read (rendered)
    /// and the bytes read
    LdsRd { addr: u32, len: u32, val: Vec<String>, data: Vec<u8> },
    /// LDS write: bytes [addr, addr+len), the bits written, per dword the shadow (if any)
    LdsWr { addr: u32, len: u32, bytes: Vec<u8>, sh: Vec<Option<Sh>> },
    /// scalar load from a buffer descriptor (UBO): dwords [off/4, off/4 + n)
    SmemBuf { b: u32, off: u32, n: u32 },
    /// s_barrier executed (instruction index)
    Bar { inst: usize },
    /// s_endpgm
    Ret,
    /// WMMA executed (instruction index) with the operand registers, for the static/dynamic checks
    Wmma { inst: usize, d: u16, a: u16, b: u16, c: Option<u16> },
}

#[derive(Clone, Debug)]
pub struct Event {
    pub iv: u32,
    pub wave: u32,
    /// lane (None: wave-level event)
    pub lane: Option<u32>,
    pub inst: usize,
    pub ev: Ev,
}

/// Counts of float operations whose result depends on the denormal mode (not in the dump).
#[derive(Clone, Debug, Default)]
pub struct Stats {
    pub insts: u64,
    pub denorm_f32: u64,
    pub denorm_f16: u64,
    pub by_mnemonic: BTreeMap<String, u64>,
}

pub struct Group<'a> {
    pub prog: &'a Prog,
    pub waves: Vec<Wave>,
    pub lds: Vec<u8>,
    pub lds_sh: Vec<Option<Sh>>,
    /// per LDS byte: waves that wrote / read it in the current interval (bit masks)
    lds_w: Vec<u16>,
    lds_r: Vec<u16>,
    pub lds_size: u32,
    pub bindings: Vec<Binding>,
    /// descriptor set: 64-bit address of its first byte, its dwords
    pub set_addr: u64,
    pub set_mem: Vec<u32>,
    pub env: &'a mut dyn Env,
    pub log: bool,
    pub events: Vec<Event>,
    pub errors: Vec<String>,
    /// non-fatal findings (out-of-bounds image fetches, as tv reports them)
    pub diags: Vec<String>,
    pub stats: Stats,
    pub iv: u32,
    pub fuel: u64,
    pub use_shadows: bool,
}

impl<'a> Group<'a> {
    pub fn binding_by_token(&self, toks: &[u32]) -> R<&Binding> {
        let b = (toks[0] >> 8) & 0xff;
        let bi = self.bindings.iter().find(|x| x.binding == b && toks[0] & 0xffff_0000 == 0xD500_0000).ok_or_else(|| format!("resource registers hold no descriptor ({:#x} ..)", toks[0]))?;
        for (j, t) in toks.iter().enumerate() {
            if *t != desc_token(bi.binding, j as u32) {
                return Err(format!("resource registers are not the descriptor of binding {} (dword {j} = {t:#x})", bi.binding));
            }
        }
        Ok(bi)
    }

    pub fn lds_touch(&mut self, wave: u32, addr: u32, len: u32, write: bool) -> R<()> {
        if addr as u64 + len as u64 > self.lds_size as u64 {
            return Err(format!("LDS access [{addr}, {}) outside the allocation of {} bytes", addr as u64 + len as u64, self.lds_size));
        }
        let me = 1u16 << wave;
        for a in addr..addr + len {
            let a = a as usize;
            let others_w = self.lds_w[a] & !me;
            let others_r = self.lds_r[a] & !me;
            if others_w != 0 || (write && others_r != 0) {
                return Err(format!(
                    "LDS race in interval {}: byte {a} {} by wave {wave}, {} by another wave in the same interval",
                    self.iv,
                    if write { "written" } else { "read" },
                    if others_w != 0 { "written" } else { "read" }
                ));
            }
            if write {
                self.lds_w[a] |= me;
            } else {
                self.lds_r[a] |= me;
            }
        }
        Ok(())
    }

    pub fn new_interval(&mut self) {
        self.iv += 1;
        self.lds_w.iter_mut().for_each(|x| *x = 0);
        self.lds_r.iter_mut().for_each(|x| *x = 0);
    }

    pub fn ev(&mut self, wave: u32, lane: Option<u32>, inst: usize, ev: Ev) {
        if self.log {
            self.events.push(Event { iv: self.iv, wave, lane, inst, ev });
        }
    }
}

pub struct Setup {
    pub lanes: usize,
    pub waves: u32,
    /// per wave: SGPR initial values (index, value)
    pub sgprs: Vec<Vec<(u16, u32)>>,
    /// per wave: v0 per lane
    pub v0: Vec<Vec<u32>>,
    /// per wave: EXEC
    pub exec: Vec<u64>,
    pub lds_size: u32,
    pub bindings: Vec<Binding>,
    pub set_addr: u64,
    pub set_bytes: u32,
}

impl<'a> Group<'a> {
    pub fn new(prog: &'a Prog, st: &Setup, env: &'a mut dyn Env, log: bool) -> Group<'a> {
        let shadows = env.labelled();
        let mut waves = Vec::new();
        for w in 0..st.waves as usize {
            let mut wv = Wave::new(w as u32, st.lanes, shadows);
            for (i, v) in &st.sgprs[w] {
                wv.s[*i as usize] = *v;
            }
            for (l, x) in st.v0[w].iter().enumerate() {
                wv.v[l] = *x;
            }
            wv.s[NULL as usize] = 0;
            wv.s[EXEC_HI as usize] = 0;
            wv.s[VCC_LO as usize] = POISON;
            wv.set_exec(st.exec[w]);
            waves.push(wv);
        }
        let mut set_mem = vec![0u32; st.set_bytes.div_ceil(4) as usize];
        for b in &st.bindings {
            for j in 0..b.size / 4 {
                set_mem[(b.offset / 4 + j) as usize] = desc_token(b.binding, j);
            }
        }
        let n = st.lds_size as usize;
        Group {
            prog,
            waves,
            lds: vec![0xBA; n],
            lds_sh: if shadows { vec![None; n.div_ceil(4)] } else { Vec::new() },
            lds_w: vec![0; n],
            lds_r: vec![0; n],
            lds_size: st.lds_size,
            bindings: st.bindings.clone(),
            set_addr: st.set_addr,
            set_mem,
            env,
            log,
            events: Vec::new(),
            errors: Vec::new(),
            diags: Vec::new(),
            stats: Stats::default(),
            iv: 0,
            fuel: FUEL.load(std::sync::atomic::Ordering::Relaxed),
            use_shadows: shadows,
        }
    }

    /// Run every wave to its end: each wave runs until s_barrier or s_endpgm; a barrier releases
    /// when every wave that has not ended waits at one (5.5: "waits on only the surviving waves").
    pub fn run(&mut self) -> R<()> {
        loop {
            let mut progressed = false;
            for w in 0..self.waves.len() {
                if self.waves[w].done || self.waves[w].at_barrier.is_some() {
                    continue;
                }
                crate::exec::run_wave(self, w)?;
                progressed = true;
            }
            if self.waves.iter().all(|w| w.done) {
                return Ok(());
            }
            if self.waves.iter().all(|w| w.done || w.at_barrier.is_some()) {
                for w in self.waves.iter_mut() {
                    if w.at_barrier.take().is_some() {
                        w.pc += 1;
                        w.iv += 1;
                    }
                }
                self.new_interval();
                continue;
            }
            if !progressed {
                return Err("no wave can make progress".into());
            }
        }
    }
}

/// Instruction budget of a work group (the mutant driver lowers it: a mutated branch may never
/// terminate).
pub static FUEL: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(2_000_000_000);

pub fn opnd_regs(s: &Src) -> Vec<Reg> {
    match &s.o {
        Opnd::S(n, c) => (0..*c).map(|i| Reg::S(n + i)).filter(|r| *r != Reg::S(NULL)).collect(),
        Opnd::V(n, c, h) => match h {
            Half::Full => (0..*c).flat_map(|i| [Reg::V(n + i, 0), Reg::V(n + i, 1)]).collect(),
            Half::Lo => vec![Reg::V(*n, 0)],
            Half::Hi => vec![Reg::V(*n, 1)],
        },
        Opnd::VList(v) => v.iter().flat_map(|n| [Reg::V(*n, 0), Reg::V(*n, 1)]).collect(),
        _ => Vec::new(),
    }
}

pub fn inst_text(i: &Inst) -> String {
    format!("line {}: {}", i.line, i.text)
}

//! Static facts about a module, for item 8 and the coverage report:
//! - the memory and barrier instructions, with the variable / resource they touch and their
//!   memory operands;
//! - a uniformity analysis: which values and which blocks are uniform across the work group
//!   (or the subgroup), so that every OpControlBarrier is shown to sit in work-group-uniform
//!   control flow and every cooperative-matrix operation in subgroup-uniform control flow with
//!   subgroup-uniform operands, for every input, not only the interpreted shapes.

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::fmt::Write as _;

use crate::interp::{sc_name, Coverage};
use crate::spirv::{op, op_name, Id, Inst, Module};

pub fn scope_name(s: u32) -> &'static str {
    match s {
        0 => "CrossDevice",
        1 => "Device",
        2 => "Workgroup",
        3 => "Subgroup",
        4 => "Invocation",
        5 => "QueueFamily",
        _ => "?",
    }
}

pub fn semantics_names(s: u32) -> String {
    let bits = [
        (0x2, "Acquire"),
        (0x4, "Release"),
        (0x8, "AcquireRelease"),
        (0x10, "SequentiallyConsistent"),
        (0x40, "UniformMemory"),
        (0x80, "SubgroupMemory"),
        (0x100, "WorkgroupMemory"),
        (0x200, "CrossWorkgroupMemory"),
        (0x400, "AtomicCounterMemory"),
        (0x800, "ImageMemory"),
        (0x1000, "OutputMemory"),
        (0x2000, "MakeAvailable"),
        (0x4000, "MakeVisible"),
        (0x8000, "Volatile"),
    ];
    let v: Vec<&str> = bits.iter().filter(|(b, _)| s & b != 0).map(|(_, n)| *n).collect();
    if v.is_empty() { "None".into() } else { v.join("|") }
}

/// Memory operands (OpLoad / OpStore / cooperative-matrix load and store): mask and the
/// scope ids that follow MakePointerAvailable / MakePointerVisible.
pub fn memory_operands(m: &Module, ops: &[u32]) -> String {
    if ops.is_empty() {
        return "none".into();
    }
    let mask = ops[0];
    let mut names = Vec::new();
    let mut k = 1;
    for (bit, n) in [(0x1, "Volatile"), (0x2, "Aligned"), (0x4, "Nontemporal"), (0x8, "MakePointerAvailable"), (0x10, "MakePointerVisible"), (0x20, "NonPrivatePointer")] {
        if mask & bit != 0 {
            match bit {
                0x2 => {
                    names.push(format!("Aligned {}", ops[k]));
                    k += 1;
                }
                0x8 | 0x10 => {
                    let sc = const_u32(m, ops[k]).map(scope_name).unwrap_or("?");
                    names.push(format!("{n} {sc}"));
                    k += 1;
                }
                _ => names.push(n.to_string()),
            }
        }
    }
    names.join("|")
}

pub fn const_u32(m: &Module, id: Id) -> Option<u32> {
    let i = m.inst(id);
    (i.op == op::CONSTANT).then(|| i.w[2])
}

/// The OpVariable a pointer id is derived from (through access chains).
pub fn root_var(m: &Module, mut id: Id) -> Option<Id> {
    loop {
        let i = m.inst(id);
        match i.op {
            op::VARIABLE => return Some(id),
            op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN | op::COPY_OBJECT => id = i.w[2],
            op::LOAD | op::IMAGE | op::SAMPLED_IMAGE => id = i.w[2],
            _ => return None,
        }
    }
}

pub fn var_desc(m: &Module, var: Id) -> String {
    let i = m.inst(var);
    let s = i.w[2];
    let mut d = format!("{} {}", sc_name(s), m.name(var));
    if let Some(b) = m.binding(var) {
        d += &format!(" (binding {b})");
    }
    if let Some(b) = m.builtin(var) {
        d += &format!(" (BuiltIn {b})");
    }
    d
}

pub struct MemInst {
    pub idx: usize,
    pub word: usize,
    pub op: u16,
    pub result: Option<Id>,
    pub var: Option<Id>,
    pub storage: Option<u32>,
    pub desc: String,
}

/// Every instruction that accesses memory or synchronizes, in module order.
pub fn memory_instructions(m: &Module) -> Vec<MemInst> {
    let mut out = Vec::new();
    for (k, i) in m.insts.iter().enumerate() {
        let (ptr, memops): (Option<Id>, &[u32]) = match i.op {
            op::LOAD => (Some(i.w[2]), &i.w[3..]),
            op::STORE => (Some(i.w[0]), &i.w[2..]),
            op::COOPERATIVE_MATRIX_LOAD_KHR => (Some(i.w[2]), if i.w.len() > 5 { &i.w[5..] } else { &[] }),
            op::COOPERATIVE_MATRIX_STORE_KHR => (Some(i.w[0]), if i.w.len() > 4 { &i.w[4..] } else { &[] }),
            op::IMAGE_FETCH | op::IMAGE_SAMPLE_EXPLICIT_LOD | op::IMAGE_READ => (Some(i.w[2]), &[]),
            op::IMAGE_WRITE => (Some(i.w[0]), &[]),
            op::CONTROL_BARRIER | op::MEMORY_BARRIER | op::RETURN | op::RETURN_VALUE => (None, &[]),
            _ => continue,
        };
        let var = ptr.and_then(|p| root_var(m, p));
        let storage = var.map(|v| m.inst(v).w[2]);
        let desc = match i.op {
            op::CONTROL_BARRIER => {
                let (e, me, s) = (const_u32(m, i.w[0]).unwrap(), const_u32(m, i.w[1]).unwrap(), const_u32(m, i.w[2]).unwrap());
                format!("execution {} memory {} semantics 0x{s:x} {}", scope_name(e), scope_name(me), semantics_names(s))
            }
            op::MEMORY_BARRIER => {
                let (me, s) = (const_u32(m, i.w[0]).unwrap(), const_u32(m, i.w[1]).unwrap());
                format!("memory {} semantics 0x{s:x} {}", scope_name(me), semantics_names(s))
            }
            op::RETURN | op::RETURN_VALUE => String::new(),
            _ => format!(
                "{}{}",
                var.map(|v| var_desc(m, v)).unwrap_or_else(|| "?".into()),
                if memops.is_empty() && !matches!(i.op, op::LOAD | op::STORE) { String::new() } else { format!(", memory operands {}", memory_operands(m, memops)) }
            ),
        };
        out.push(MemInst { idx: k, word: i.word, op: i.op, result: i.result(), var, storage, desc });
    }
    out
}

/// Blocks of the entry function: label -> (first instruction index, terminator index).
pub struct Cfg {
    pub blocks: Vec<Id>,
    pub range: HashMap<Id, (usize, usize)>,
    pub succ: HashMap<Id, Vec<Id>>,
    pub pred: HashMap<Id, Vec<Id>>,
    pub block_of: HashMap<usize, Id>,
}

pub fn cfg(m: &Module) -> Cfg {
    let f = m.entry_function();
    let start = m.def[&f];
    let mut blocks = Vec::new();
    let mut range = HashMap::new();
    let mut succ: HashMap<Id, Vec<Id>> = HashMap::new();
    let mut pred: HashMap<Id, Vec<Id>> = HashMap::new();
    let mut block_of = HashMap::new();
    let mut cur: Option<(Id, usize)> = None;
    for k in start..m.insts.len() {
        let i = &m.insts[k];
        if i.op == op::FUNCTION_END {
            break;
        }
        if i.op == op::LABEL {
            cur = Some((i.w[0], k));
            blocks.push(i.w[0]);
        }
        if let Some((b, s)) = cur {
            block_of.insert(k, b);
            let targets: Option<Vec<Id>> = match i.op {
                op::BRANCH => Some(vec![i.w[0]]),
                op::BRANCH_CONDITIONAL => Some(vec![i.w[1], i.w[2]]),
                op::SWITCH => Some(std::iter::once(i.w[1]).chain(i.w[2..].chunks(2).map(|c| c[1])).collect()),
                op::RETURN | op::RETURN_VALUE | op::KILL | op::UNREACHABLE => Some(vec![]),
                _ => None,
            };
            if let Some(t) = targets {
                let mut t2 = t.clone();
                t2.dedup();
                for x in &t2 {
                    pred.entry(*x).or_default().push(b);
                }
                succ.insert(b, t2);
                range.insert(b, (s, k));
                cur = None;
            }
        }
    }
    Cfg { blocks, range, succ, pred, block_of }
}

/// Immediate post-dominators (virtual exit = 0).
fn post_dominators(c: &Cfg) -> HashMap<Id, Id> {
    // iterative data-flow over sets; the function is small
    let all: BTreeSet<Id> = c.blocks.iter().copied().chain(std::iter::once(0)).collect();
    let mut pd: HashMap<Id, BTreeSet<Id>> = c.blocks.iter().map(|b| (*b, all.clone())).collect();
    pd.insert(0, [0].into_iter().collect());
    let succ_of = |b: Id| -> Vec<Id> {
        let s = &c.succ[&b];
        if s.is_empty() { vec![0] } else { s.clone() }
    };
    loop {
        let mut changed = false;
        for b in c.blocks.iter().rev() {
            let mut inter: Option<BTreeSet<Id>> = None;
            for s in succ_of(*b) {
                inter = Some(match inter {
                    None => pd[&s].clone(),
                    Some(x) => x.intersection(&pd[&s]).copied().collect(),
                });
            }
            let mut n = inter.unwrap_or_default();
            n.insert(*b);
            if n != pd[b] {
                pd.insert(*b, n);
                changed = true;
            }
        }
        if !changed {
            break;
        }
    }
    // immediate post-dominator: the strict post-dominator with the largest set
    let mut ipd = HashMap::new();
    for b in &c.blocks {
        let strict: Vec<Id> = pd[b].iter().copied().filter(|x| x != b).collect();
        let best = strict.iter().copied().max_by_key(|x| pd[x].len()).unwrap_or(0);
        ipd.insert(*b, best);
    }
    ipd
}

/// Control dependences: block -> the branch blocks it is control dependent on.
pub fn control_deps(c: &Cfg) -> HashMap<Id, BTreeSet<Id>> {
    let ipd = post_dominators(c);
    let mut cd: HashMap<Id, BTreeSet<Id>> = HashMap::new();
    for b in &c.blocks {
        let s = &c.succ[b];
        if s.len() < 2 {
            continue;
        }
        for x in s {
            let mut y = *x;
            while y != 0 && y != ipd[b] {
                cd.entry(y).or_default().insert(*b);
                y = ipd[&y];
            }
        }
    }
    cd
}

/// Uniformity levels: 0 = uniform in the work group, 1 = uniform in the subgroup, 2 = varying.
pub struct Uniformity {
    pub val: HashMap<Id, u8>,
    /// per block: the level of the conditions it is (transitively) control dependent on
    pub block: HashMap<Id, u8>,
    /// per branch block: level of its condition
    pub cond: HashMap<Id, u8>,
    pub cfg: Cfg,
    pub cd: HashMap<Id, BTreeSet<Id>>,
}

fn builtin_level(b: u32) -> u8 {
    match b {
        24 | 25 | 26 => 0, // NumWorkgroups, WorkgroupSize, WorkgroupId
        40 | 36 | 38 => 1, // SubgroupId, SubgroupSize, NumSubgroups
        _ => 2,            // LocalInvocationId, GlobalInvocationId, ...
    }
}

pub fn uniformity(m: &Module) -> Uniformity {
    let c = cfg(m);
    let cd = control_deps(&c);
    let mut val: HashMap<Id, u8> = HashMap::new();
    // module-level values are uniform
    for i in &m.insts {
        if let Some(r) = i.result() {
            if matches!(i.op, op::CONSTANT | op::CONSTANT_TRUE | op::CONSTANT_FALSE | op::CONSTANT_COMPOSITE | op::CONSTANT_NULL
                | op::SPEC_CONSTANT | op::SPEC_CONSTANT_TRUE | op::SPEC_CONSTANT_FALSE | op::SPEC_CONSTANT_COMPOSITE
                | op::SPEC_CONSTANT_OP | op::UNDEF | op::VARIABLE | op::EXT_INST_IMPORT)
            {
                val.insert(r, 0);
            }
        }
    }
    let mut block: HashMap<Id, u8> = c.blocks.iter().map(|b| (*b, 0)).collect();
    let mut cond: HashMap<Id, u8> = HashMap::new();
    let get = |val: &HashMap<Id, u8>, id: Id| *val.get(&id).unwrap_or(&0);
    loop {
        let mut changed = false;
        for b in &c.blocks {
            let (s, e) = c.range[b];
            for k in s..=e {
                let i: &Inst = &m.insts[k];
                let lvl: Option<u8> = match i.op {
                    op::LABEL | op::SELECTION_MERGE | op::LOOP_MERGE | op::BRANCH | op::RETURN | op::STORE
                    | op::CONTROL_BARRIER | op::MEMORY_BARRIER | op::IMAGE_WRITE | op::COOPERATIVE_MATRIX_STORE_KHR => None,
                    op::BRANCH_CONDITIONAL | op::SWITCH => {
                        let l = get(&val, i.w[0]);
                        if cond.insert(*b, l) != Some(l) {
                            changed = true;
                        }
                        None
                    }
                    op::PHI => {
                        let mut l = 0;
                        for p in i.w[2..].chunks(2) {
                            l = l.max(get(&val, p[0])).max(block[&p[1]]);
                            // a phi joining the arms of a branch is as uniform as its condition
                            if let Some(cl) = cond.get(&p[1]) {
                                l = l.max(*cl);
                            }
                        }
                        Some(l)
                    }
                    op::LOAD => {
                        let v = root_var(m, i.w[2]);
                        let base = match v.map(|v| m.inst(v).w[2]) {
                            Some(1) => builtin_level(m.builtin(v.unwrap()).unwrap_or(99)),
                            Some(0 | 2 | 9) => 0, // UniformConstant, Uniform, PushConstant
                            _ => 2,               // Workgroup, StorageBuffer written by others, Function, Private
                        };
                        Some(base.max(i.w[2..].iter().map(|x| get(&val, *x)).max().unwrap_or(0)))
                    }
                    op::COOPERATIVE_MATRIX_LOAD_KHR => Some(1.max(i.w[2..].iter().map(|x| get(&val, *x)).max().unwrap_or(0))),
                    _ => {
                        let args = &i.w[if crate::spirv::result_layout(i.op).0 { 2 } else { 1 }..];
                        Some(args.iter().map(|x| get(&val, *x)).max().unwrap_or(0))
                    }
                };
                if let (Some(l), Some(r)) = (lvl, i.result()) {
                    let old = val.get(&r).copied();
                    let n = l.max(old.unwrap_or(0));
                    if old != Some(n) {
                        val.insert(r, n);
                        changed = true;
                    }
                }
            }
        }
        // block levels: max over controlling branches of their condition level and their own block level
        for b in &c.blocks {
            let mut l = 0;
            if let Some(ds) = cd.get(b) {
                for d in ds {
                    l = l.max(*cond.get(d).unwrap_or(&0)).max(block[d]);
                }
            }
            if block[b] != l.max(block[b]) {
                block.insert(*b, l.max(block[b]));
                changed = true;
            }
        }
        if !changed {
            break;
        }
    }
    Uniformity { val, block, cond, cfg: c, cd }
}

pub fn level_name(l: u8) -> &'static str {
    ["work-group uniform", "subgroup uniform", "VARYING"][l.min(2) as usize]
}

/// Item 8 report for one module.
pub fn barrier_report(name: &str, m: &Module) -> (String, usize) {
    let mut s = String::new();
    let mut problems = 0;
    let (am, mm) = m.memory_model();
    let mm_name = match mm {
        0 => "Simple",
        1 => "GLSL450",
        2 => "OpenCL",
        3 => "Vulkan",
        _ => "?",
    };
    let _ = writeln!(s, "== {name}\nOpMemoryModel addressing {am} memory model {mm_name}");
    let u = uniformity(m);
    let mems = memory_instructions(m);
    let (mut nc, mut nm) = (0, 0);
    let _ = writeln!(s, "barriers (ordinal, word offset, block, control flow):");
    for mi in &mems {
        if mi.op == op::CONTROL_BARRIER || mi.op == op::MEMORY_BARRIER {
            let ord = if mi.op == op::CONTROL_BARRIER {
                nc += 1;
                format!("s{nc}")
            } else {
                nm += 1;
                format!("m{nm}")
            };
            let b = u.cfg.block_of[&mi.idx];
            let lvl = u.block[&b];
            if mi.op == op::CONTROL_BARRIER && lvl != 0 {
                problems += 1;
            }
            let _ = writeln!(s, "  {ord:3} word {:5} {} {} in block %{b}: {}", mi.word, op_name(mi.op).unwrap(), mi.desc, level_name(lvl));
        }
    }
    let _ = writeln!(s, "Workgroup-memory accesses (memory operands, control flow):");
    for mi in &mems {
        if mi.storage == Some(4) {
            let b = u.cfg.block_of[&mi.idx];
            let i = &m.insts[mi.idx];
            let need_avail = matches!(mi.op, op::STORE | op::COOPERATIVE_MATRIX_STORE_KHR);
            let ok_ops = mi.desc.contains("NonPrivatePointer")
                && (if need_avail { mi.desc.contains("MakePointerAvailable Workgroup") } else { mi.desc.contains("MakePointerVisible Workgroup") });
            if !ok_ops {
                problems += 1;
            }
            let mut extra = String::new();
            if matches!(mi.op, op::COOPERATIVE_MATRIX_LOAD_KHR | op::COOPERATIVE_MATRIX_STORE_KHR) {
                let lvl = u.block[&b];
                let ptr = if mi.op == op::COOPERATIVE_MATRIX_LOAD_KHR { i.w[2] } else { i.w[0] };
                let stride = if mi.op == op::COOPERATIVE_MATRIX_LOAD_KHR { i.w[4] } else { i.w[3] };
                let ol = u.val.get(&ptr).copied().unwrap_or(0).max(u.val.get(&stride).copied().unwrap_or(0));
                if lvl > 1 || ol > 1 {
                    problems += 1;
                }
                extra = format!("; control flow {}, pointer and stride {}", level_name(lvl), level_name(ol));
            }
            let _ = writeln!(
                s,
                "  word {:5} {} {}{}{}",
                mi.word,
                op_name(mi.op).unwrap(),
                mi.desc,
                if ok_ops { "" } else { "  <-- missing NonPrivatePointer / availability / visibility at Workgroup scope" },
                extra
            );
        }
    }
    // which branch conditions the barriers depend on
    let _ = writeln!(s, "branches that control a barrier block (condition uniformity):");
    let mut ctl: BTreeMap<usize, (Id, u8)> = BTreeMap::new();
    for mi in &mems {
        if mi.op == op::CONTROL_BARRIER {
            let b = u.cfg.block_of[&mi.idx];
            let mut stack: Vec<Id> = u.cd.get(&b).map(|x| x.iter().copied().collect()).unwrap_or_default();
            let mut seen = BTreeSet::new();
            while let Some(d) = stack.pop() {
                if !seen.insert(d) {
                    continue;
                }
                let t = u.cfg.range[&d].1;
                ctl.insert(t, (d, *u.cond.get(&d).unwrap_or(&0)));
                if let Some(x) = u.cd.get(&d) {
                    stack.extend(x.iter().copied());
                }
            }
        }
    }
    for (t, (b, l)) in &ctl {
        let i = &m.insts[*t];
        let _ = writeln!(s, "  word {:5} {} %{} in block %{b}: condition {}", i.word, op_name(i.op).unwrap(), i.w[0], level_name(*l));
    }
    let _ = writeln!(s, "static check: {}", if problems == 0 { "OK".to_string() } else { format!("{problems} PROBLEMS") });
    (s, problems)
}

/// Coverage report: memory / barrier instructions, branches and selects, with counts.
pub fn coverage_report(name: &str, m: &Module, cov: &Coverage) -> (String, Vec<String>) {
    let mut s = String::new();
    let mut uncovered = Vec::new();
    let _ = writeln!(s, "== {name}");
    let _ = writeln!(s, "memory and barrier instructions (executions, summed over invocations):");
    for mi in memory_instructions(m) {
        let n = cov.exec[mi.idx];
        let line = format!(
            "  word {:5} {:<30} {:>10}  {}{}",
            mi.word,
            op_name(mi.op).unwrap(),
            n,
            mi.result.map(|r| format!("%{r} ")).unwrap_or_default(),
            mi.desc
        );
        if n == 0 {
            uncovered.push(line.clone());
        }
        let _ = writeln!(s, "{line}");
    }
    let _ = writeln!(s, "conditional branches (true / false):");
    for (k, i) in m.insts.iter().enumerate() {
        if i.op == op::BRANCH_CONDITIONAL {
            let c = cov.br.get(&k).copied().unwrap_or([0, 0]);
            let line = format!("  word {:5} OpBranchConditional %{} {:>10} / {:<10}", i.word, i.w[0], c[0], c[1]);
            if c[0] == 0 || c[1] == 0 {
                uncovered.push(line.clone());
            }
            let _ = writeln!(s, "{line}");
        }
        if i.op == op::SWITCH {
            let targets: Vec<Id> = std::iter::once(i.w[1]).chain(i.w[2..].chunks(2).map(|c| c[1])).collect();
            let counts: Vec<String> = targets
                .iter()
                .map(|t| format!("%{t}:{}", cov.sw.get(&(k, *t)).copied().unwrap_or(0)))
                .collect();
            let line = format!("  word {:5} OpSwitch %{} {}", i.word, i.w[0], counts.join(" "));
            if targets.iter().any(|t| cov.sw.get(&(k, *t)).copied().unwrap_or(0) == 0) {
                uncovered.push(line.clone());
            }
            let _ = writeln!(s, "{line}");
        }
    }
    let _ = writeln!(s, "selects (condition lanes true / false / data-dependent):");
    for (k, i) in m.insts.iter().enumerate() {
        if i.op == op::SELECT {
            let c = cov.sel.get(&k).copied().unwrap_or([0; 3]);
            let line = format!("  word {:5} OpSelect %{} {:>10} / {:>10} / {:>10}", i.word, i.w[1], c[0], c[1], c[2]);
            if c[2] == 0 && (c[0] == 0 || c[1] == 0) {
                uncovered.push(line.clone());
            }
            let _ = writeln!(s, "{line}");
        }
    }
    let total = m.insts.iter().enumerate().filter(|(_, i)| executable(i.op)).count();
    let hit = m.insts.iter().enumerate().filter(|(k, i)| executable(i.op) && cov.exec[*k] > 0).count();
    let _ = writeln!(s, "instructions of the entry function executed: {hit} / {total}");
    for (k, i) in m.insts.iter().enumerate() {
        if executable(i.op) && cov.exec[k] == 0 {
            let l = format!("  never executed: word {} {}", i.word, op_name(i.op).unwrap());
            uncovered.push(l);
        }
    }
    (s, uncovered)
}

fn executable(o: u16) -> bool {
    !matches!(
        o,
        op::NOP | op::SOURCE | op::SOURCE_CONTINUED | op::SOURCE_EXTENSION | op::NAME | op::MEMBER_NAME | op::STRING
            | op::LINE | op::NO_LINE | op::EXTENSION | op::EXT_INST_IMPORT | op::MEMORY_MODEL | op::ENTRY_POINT
            | op::EXECUTION_MODE | op::CAPABILITY | op::DECORATE | op::MEMBER_DECORATE | op::MODULE_PROCESSED
            | op::FUNCTION | op::FUNCTION_END | op::FUNCTION_PARAMETER | op::LABEL | op::SELECTION_MERGE | op::LOOP_MERGE
    ) && !(19..=33).contains(&o)
        && !(41..=52).contains(&o)
        && o != op::TYPE_COOPERATIVE_MATRIX_KHR
        && o != op::UNDEF
        && !(o == op::VARIABLE)
}

/// Item 7, instructions without a Lean event: every `OpLoad` of a UniformConstant variable
/// loads an image handle. The handle carries no data; what it names (the binding) is part of
/// every `fetch` / `imst` event that consumes it. This returns, for each such load (by word
/// offset), the words of the `OpImageFetch` / `OpImageWrite` instructions its value reaches
/// through `OpImage`, `OpSampledImage` and `OpCopyObject`, or an error naming a use of any other
/// kind.
pub fn image_handle_loads(m: &Module) -> Vec<(usize, Result<Vec<usize>, String>)> {
    let mut out = Vec::new();
    for mi in memory_instructions(m) {
        if mi.op != op::LOAD || mi.storage != Some(0) {
            continue;
        }
        let mut live: BTreeSet<Id> = mi.result.into_iter().collect();
        let mut sinks = Vec::new();
        let mut err = None;
        loop {
            let before = live.len();
            for i in &m.insts {
                let uses = |k: usize| i.w.get(k).map(|x| live.contains(x)).unwrap_or(false);
                match i.op {
                    op::IMAGE | op::SAMPLED_IMAGE | op::COPY_OBJECT if uses(2) => {
                        live.insert(i.w[1]);
                    }
                    op::IMAGE_FETCH | op::IMAGE_SAMPLE_EXPLICIT_LOD | op::IMAGE_QUERY_SIZE_LOD if uses(2) => {
                        if !sinks.contains(&i.word) {
                            sinks.push(i.word);
                        }
                    }
                    op::IMAGE_WRITE if uses(0) => {
                        if !sinks.contains(&i.word) {
                            sinks.push(i.word);
                        }
                    }
                    op::IMAGE | op::SAMPLED_IMAGE | op::COPY_OBJECT | op::IMAGE_FETCH | op::IMAGE_WRITE => {}
                    _ => {
                        // the defining load itself mentions the pointer, not the value
                        if i.w.iter().any(|x| live.contains(x)) && i.result().map(|r| !live.contains(&r)).unwrap_or(true) {
                            err = Some(format!("value used by {} at word {}", op_name(i.op).unwrap_or("?"), i.word));
                        }
                    }
                }
            }
            if live.len() == before {
                break;
            }
        }
        out.push((mi.word, match err {
            Some(e) => Err(e),
            None if sinks.is_empty() => Err("handle never reaches an image instruction".into()),
            None => Ok(sinks),
        }));
    }
    out
}

/// The blocks that hold more than jumps: the label, whether an instruction of it ran, and what it holds.
pub fn blocks(m: &Module, seen: &[bool]) -> Vec<(u32, bool, String)> {
    let mut v = vec![];
    let mut at = 0;
    while let Some(first) = m.insts[at..].iter().position(|i| i.op == op::LABEL).map(|k| at + k) {
        at = first + 1;
        let (mut n, mut ran, mut does) = (0, false, vec![]);
        while let Some(i) = m.insts.get(at).filter(|i| i.op != op::LABEL && i.op != op::FUNCTION_END) {
            let jump = matches!(
                i.op,
                op::BRANCH | op::BRANCH_CONDITIONAL | op::SWITCH | op::RETURN | op::RETURN_VALUE | op::UNREACHABLE | op::PHI
                    | op::LOOP_MERGE | op::SELECTION_MERGE | op::LINE | op::NO_LINE | op::NOP
            );
            if !jump {
                n += 1;
                ran |= seen[at];
            }
            let name = op_name(i.op).unwrap_or("?");
            let effect = matches!(
                i.op,
                op::CONTROL_BARRIER | op::MEMORY_BARRIER | op::STORE | op::IMAGE_WRITE | op::COOPERATIVE_MATRIX_STORE_KHR
            );
            if effect && !does.contains(&name) {
                does.push(name);
            }
            at += 1;
        }
        if n > 0 {
            let does = if does.is_empty() { String::new() } else { format!(", with {}", does.join(", ")) };
            v.push((m.insts[first].w[0], ran, format!("{n} instructions{does}")));
        }
    }
    v
}

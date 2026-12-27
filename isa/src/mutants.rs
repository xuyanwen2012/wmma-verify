//! Item 9 / 6: mutation tests. ISA mutants (`isa/mutants.txt`: one line of a dumped .s file
//! replaced) are run through check 3 (comparison with tv's log, `tvcheck::run_case`), check 4
//! (kmatch output equality, `kmatch::run_kcase`) and check 5 (static checks,
//! `statics::check_isa`); a mutant is caught when at least one of them reports a failure or a
//! hard error (an interpreter error such as a register read before its covering s_waitcnt is a
//! check-3/4 failure: the run stops there). Perturbations of tv's log (an event moved to another
//! interval, two values swapped, a coordinate changed, an event removed) are run through check 3
//! on the shipped ISA; each must fail, except the control that rule H admits by design.

use std::collections::{BTreeMap, HashMap};
use std::fmt::Write as _;
use std::rc::Rc;
use std::sync::Mutex;
use std::sync::atomic::{AtomicUsize, Ordering};

use crate::compare::{BarPairs, TvEv};
use crate::json::J;
use crate::machine::R;
use crate::run::*;
use crate::statics::Inputs;
use crate::tvcheck::{Ctx, Perturb};

pub struct Mutant {
    pub id: String,
    pub isa: String,
    pub line: usize,
    pub was: String,
    pub new: String,
    pub class: String,
    /// further lines of a multi-line mutant (`L1+L2` in mutants.txt; `was` and `new` then hold
    /// one part per line, separated by ` ;; `)
    pub more: Vec<usize>,
}

pub fn load_mutants() -> R<Vec<Mutant>> {
    load_from(&std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("mutants.txt"))
}

/// The mutants of a file in the format of `isa/mutants.txt`.
pub fn load_from(p: &std::path::Path) -> R<Vec<Mutant>> {
    let t = std::fs::read_to_string(p).map_err(|e| format!("{}: {e}", p.display()))?;
    let mut v = Vec::new();
    for l in t.lines().filter(|l| !l.starts_with('#') && !l.trim().is_empty()) {
        let f: Vec<&str> = l.split('|').map(|x| x.trim()).collect();
        if f.len() != 6 {
            return Err(format!("mutants.txt: {l}"));
        }
        let ls: Vec<usize> = f[2].split('+').map(|x| x.parse().map_err(|_| format!("mutants.txt line {x}"))).collect::<R<_>>()?;
        v.push(Mutant { id: f[0].into(), isa: f[1].into(), line: ls[0], was: f[3].into(), new: f[4].into(), class: f[5].into(), more: ls[1..].to_vec() });
    }
    Ok(v)
}

/// The edits of a mutant: (line, `was`, replacement lines). A replacement part may hold several
/// instructions separated by ` && ` (lines inserted: `line_shift` maps the later lines).
fn edits(m: &Mutant) -> R<Vec<(usize, String, Vec<String>)>> {
    let ls: Vec<usize> = std::iter::once(m.line).chain(m.more.iter().copied()).collect();
    let was: Vec<&str> = m.was.split(" ;; ").collect();
    let new: Vec<&str> = m.new.split(" ;; ").collect();
    if was.len() != ls.len() || new.len() != ls.len() {
        return Err(format!("{}: {} lines, {} `was` parts, {} `new` parts", m.id, ls.len(), was.len(), new.len()));
    }
    Ok(ls.into_iter().zip(was).zip(new).map(|((l, w), n)| (l, w.to_string(), n.split(" && ").map(|x| x.to_string()).collect())).collect())
}

/// The mutated text: each edited line (1-based) replaced, after checking it contains its `was`.
pub fn mutate(text: &str, m: &Mutant) -> R<String> {
    let mut lines: Vec<String> = text.split('\n').map(|x| x.to_string()).collect();
    let es = edits(m)?;
    for (l, was, _) in &es {
        let x = lines.get(l - 1).ok_or_else(|| format!("{}: no line {l}", m.id))?;
        if !x.contains(was.as_str()) {
            return Err(format!("{}: line {l} is `{}`, expected `{was}`", m.id, x.trim()));
        }
    }
    // from the last line up, so earlier line numbers stay valid
    let mut es = es;
    es.sort_by_key(|e| std::cmp::Reverse(e.0));
    for (l, _, new) in es {
        lines.splice(l - 1..l, new.iter().map(|n| format!("\t{n}")));
    }
    Ok(lines.join("\n"))
}

/// Line of the mutated text that holds original line `x` (not itself edited).
pub fn line_shift(m: &Mutant, x: usize) -> usize {
    edits(m).map(|es| x + es.iter().filter(|e| e.0 < x).map(|e| e.2.len() - 1).sum::<usize>()).unwrap_or(x)
}

#[derive(Clone, Debug)]
pub enum Out {
    NA,
    Pass(String),
    Fail(usize, String),
    Error(String),
}

impl Out {
    pub fn caught(&self) -> bool {
        matches!(self, Out::Fail(..) | Out::Error(_))
    }
    pub fn cell(&self) -> String {
        match self {
            Out::NA => "n/a".into(),
            Out::Pass(c) => format!("pass ({c})"),
            Out::Fail(n, c) => format!("FAIL {n} ({c})"),
            Out::Error(_) => "ERROR".into(),
        }
    }
    pub fn detail(&self) -> Option<String> {
        match self {
            Out::Fail(_, c) | Out::Error(c) => Some(c.clone()),
            _ => None,
        }
    }
}

fn short(s: &str, n: usize) -> String {
    let s = s.replace('\n', " ");
    if s.chars().count() <= n { s } else { format!("{}...", s.chars().take(n).collect::<String>()) }
}

/// Check 3 on `case` with the ISA text of `isa` replaced by `text` (None: shipped text).
/// `dump`: write every difference to this file (tvcheck::write_differences).
fn check3(case: &str, kmatch_shape: bool, isa: &str, text: Option<&str>, perturb: Option<(&Perturb, bool)>, dump: Option<(std::path::PathBuf, String)>) -> Out {
    let r = (|| -> R<(usize, String, String)> {
        let cx = Ctx::new()?;
        if let Some(t) = text {
            cx.cat.texts.borrow_mut().insert(isa.to_string(), Rc::new(t.to_string()));
        }
        let cases = if kmatch_shape { cx.kmatch_cases()? } else { cx.amd_cases() };
        let c = cases.iter().find(|c| c.name == case).ok_or_else(|| format!("no case {case}"))?;
        let mut pairs = BarPairs::default();
        let (conv, pack) = match perturb {
            Some((f, true)) => (None, Some(f)),
            Some((f, false)) => (Some(f), None),
            None => (None, None),
        };
        let cr = crate::tvcheck::run_case_opts(&cx, c, &mut pairs, conv, pack)?;
        let bp = pairs.check();
        let n = cr.cmp.nfail + bp.len();
        let first = cr.cmp.fails.first().cloned().or_else(|| bp.first().map(|b| format!("[barrier pairing] {b}"))).unwrap_or_default();
        if let Some((path, head)) = dump {
            let all: Vec<String> = cr.cmp.fails.iter().cloned().chain(bp.iter().map(|b| format!("[barrier pairing] {b}"))).collect();
            if !all.is_empty() {
                std::fs::create_dir_all(path.parent().unwrap()).map_err(|e| e.to_string())?;
                crate::tvcheck::write_differences(&path, &format!("{head} (case {case}: wg: [category] ...)\n"), &all)?;
            }
        }
        let note = cr.text.lines().find(|l| l.contains("perturbed")).map(|l| l.trim().to_string()).unwrap_or_default();
        Ok((n, first, note))
    })();
    match r {
        Ok((0, _, note)) => Out::Pass(format!("{case}{}", if note.is_empty() { String::new() } else { format!("; {note}") })),
        Ok((n, f, note)) => Out::Fail(n, format!("{case}: {}{}", short(&f, 300), if note.is_empty() { String::new() } else { format!("; {note}") })),
        Err(e) => Out::Error(format!("{case}: {}", short(&e, 300))),
    }
}

fn check4(kname: &str, isa: &str, text: &str) -> Out {
    let r = (|| -> R<(usize, String)> {
        let dir = results_dir();
        let cat = Catalog::load(&dir)?;
        cat.texts.borrow_mut().insert(isa.to_string(), Rc::new(text.to_string()));
        let saved = crate::kmatch::saved_digests(&std::fs::read_to_string(dir.join("kmatch.txt")).map_err(|e| e.to_string())?);
        let ci: usize = kname[1..].parse().map_err(|_| "kmatch name")?;
        let cases = probes::cases::kmatch_cases(true);
        let o = crate::kmatch::run_kcase(&cat, ci, &cases[ci], saved.get(&ci))?;
        Ok((o.fails.len(), o.fails.join("; ")))
    })();
    match r {
        Ok((0, _)) => Out::Pass(kname.into()),
        Ok((n, f)) => Out::Fail(n, format!("{kname}: {}", short(&f, 300))),
        Err(e) => Out::Error(format!("{kname}: {}", short(&e, 300))),
    }
}

fn check5(inp: &Inputs, cat: &Catalog, m: &Mutant, text: &str) -> (Out, String) {
    let isa = m.isa.as_str();
    let cases = cat.isas().into_iter().find(|(i, _)| i == isa).map(|x| x.1).unwrap_or_default();
    let r = (|| -> R<crate::statics::IsaReport> {
        let c = cat.case(cases.first().ok_or("ISA without case")?)?;
        let p = crate::asm::parse(text)?;
        let pairs: HashMap<usize, String> = inp.pairs.get(isa).map(|ps| ps.iter().map(|(l, b)| (line_shift(m, *l), b.clone())).collect()).unwrap_or_default();
        crate::statics::check_isa_pairs(inp, isa, c, &p, &pairs)
    })();
    match r {
        Ok(rep) if rep.fails.is_empty() => (Out::Pass("a b c d ok".into()), "-".into()),
        Ok(rep) => {
            let n: usize = rep.fails.values().map(|v| v.len()).sum();
            let which: Vec<String> = rep.fails.iter().map(|(k, v)| format!("({k}) {}", v.len())).collect();
            let first: Vec<String> = rep.fails.iter().map(|(k, v)| format!("({k}) {}", short(&v[0], 200))).collect();
            (Out::Fail(n, first.join("; ")), which.join(" "))
        }
        Err(e) => (Out::Error(short(&e, 300)), "error".into()),
    }
}

/// The cases each check runs for an ISA: check 3 = the first tv case (or reduced kmatch shape)
/// of the ISA, check 4 = the first kmatch case. The pack ISAs: tv runs pack-8x4 (with every
/// case: uearly32 here), item 4 pack-8x8 (with every kmatch case: k02 here).
fn targets(cx: &Ctx, isa: &str) -> R<(Option<(String, bool)>, Option<String>)> {
    let pk4 = cx.cat.case("pack-8x4")?.isa.clone();
    let pk8 = cx.cat.case("pack-8x8")?.isa.clone();
    if isa == pk4 {
        return Ok((Some(("uearly32".into(), false)), None));
    }
    if isa == pk8 {
        return Ok((None, Some("k02".into())));
    }
    let tvc = cx.amd_cases().into_iter().find(|c| cx.cat.case(&c.name).map(|x| x.isa == isa).unwrap_or(false)).map(|c| (c.name, false));
    let tvc = match tvc {
        Some(x) => Some(x),
        None => cx.kmatch_cases()?.into_iter().find(|c| cx.cat.case(&c.name).map(|x| x.isa == isa).unwrap_or(false)).map(|c| (c.name, true)),
    };
    let mut ks: Vec<String> = cx.cat.cases.values().filter(|c| c.isa == isa && c.name.starts_with('k')).map(|c| c.name.clone()).collect();
    ks.sort();
    Ok((tvc, ks.into_iter().next()))
}

// ---------------------------------------------------------------- tv log perturbations

fn set(e: &mut TvEv, k: &str, v: J) {
    if let J::O(m) = &mut e.j {
        m.insert(k.into(), v);
    }
}

fn set_iv(e: &mut TvEv, iv: u32) {
    e.iv = iv;
    set(e, "iv", J::N(iv as i128));
}

fn first(tv: &[TvEv], k: &str, ok: impl Fn(&TvEv) -> bool) -> Option<usize> {
    tv.iter().position(|e| e.k == k && ok(e))
}

/// Swap field `f` of the first two events of kind `k` in one interval whose values differ.
fn swap_vals(tv: &mut [TvEv], k: &str, fs: &[&str]) -> Option<String> {
    let idx: Vec<usize> = (0..tv.len()).filter(|&i| tv[i].k == k).collect();
    for (n, &a) in idx.iter().enumerate() {
        for &b in &idx[n + 1..] {
            if tv[a].iv == tv[b].iv && tv[a].j.get(fs[0]) != tv[b].j.get(fs[0]) {
                for f in fs {
                    let (va, vb) = (tv[a].j.get(f).cloned()?, tv[b].j.get(f).cloned()?);
                    set(&mut tv[a], f, vb);
                    set(&mut tv[b], f, va);
                }
                return Some(format!("{k} {} swapped between events {a} and {b} (interval {})", fs.join("/"), tv[a].iv));
            }
        }
    }
    None
}

/// Insert before the first event of kind `k` a copy whose array field `f` has its first entry
/// replaced by a label no run produces.
fn dup_wrong(tv: &mut Vec<TvEv>, k: &str, f: &str) -> Option<String> {
    let i = first(tv, k, |_| true)?;
    let mut e = TvEv { iv: tv[i].iv, agent: tv[i].agent.clone(), k: tv[i].k.clone(), j: tv[i].j.clone() };
    let J::A(mut a) = e.j.get(f)?.clone() else { return None };
    *a.first_mut()? = J::S("wrong-value".into());
    set(&mut e, f, J::A(a));
    tv.insert(i, e);
    Some(format!("{k} event {i}: copy with {f}[0] = wrong-value inserted before it"))
}

pub struct Pert {
    /// the tv case whose log is perturbed, and whether the pack's log (else the conv's)
    pub case: &'static str,
    pub pack: bool,
    pub id: &'static str,
    pub what: &'static str,
    /// true: must fail; false: a control that the rules admit (rule H)
    pub must_fail: bool,
    pub f: Box<Perturb>,
}

pub fn perturbations() -> Vec<Pert> {
    fn mv(k: &'static str, d: i64) -> Box<Perturb> {
        Box::new(move |tv: &mut Vec<TvEv>| {
            let i = first(tv, k, |e| (e.iv as i64 + d) >= 0)?;
            let iv = (tv[i].iv as i64 + d) as u32;
            let from = tv[i].iv;
            set_iv(&mut tv[i], iv);
            Some(format!("{k} event {i} moved from interval {from} to {iv}"))
        })
    }
    vec![
        Pert { case: "uearly32", pack: false, id: "t01", what: "LDS data write (shst) moved to the next interval", must_fail: true, f: mv("shst", 1) },
        Pert { case: "uearly32", pack: false, id: "t02", what: "LDS data read (shld) moved to the next interval", must_fail: true, f: mv("shld", 1) },
        Pert { case: "uearly32", pack: false, id: "t03", what: "cooperative-matrix load (cmld) moved to the previous interval", must_fail: true, f: mv("cmld", -1) },
        Pert { case: "uearly32", pack: false, id: "t04", what: "accumulator store (cmst) moved to the next interval", must_fail: true, f: mv("cmst", 1) },
        Pert { case: "uearly32", pack: false, id: "t05", what: "image store (imst) moved to the previous interval", must_fail: true, f: mv("imst", -1) },
        Pert { case: "uearly32", pack: false, id: "t06", what: "barrier (bar) moved to the next interval", must_fail: true, f: mv("bar", 1) },
        Pert { case: "uearly32", pack: false, id: "t07", what: "image read (fetch) moved to the previous interval", must_fail: true, f: mv("fetch", -1) },
        Pert {
            case: "uearly32",
            pack: false,
            id: "t08",
            what: "buffer read (bufld): element index + 1",
            must_fail: true,
            f: Box::new(|tv: &mut Vec<TvEv>| {
                // tv writes a one-element access path as a number, a longer one as an array
                let i = first(tv, "bufld", |_| true)?;
                if let Some(a) = tv[i].j.num("at") {
                    set(&mut tv[i], "at", J::N(a + 1));
                    return Some(format!("bufld event {i}: index {a} -> {}", a + 1));
                }
                let mut at = tv[i].j.nums("at")?;
                *at.last_mut()? += 1;
                set(&mut tv[i], "at", J::A(at.iter().map(|x| J::N(*x as i128)).collect()));
                Some(format!("bufld event {i}: index {:?}", at))
            }),
        },
        Pert {
            case: "uearly32",
            pack: false,
            id: "t09",
            what: "control: image read (fetch) moved to a later interval (rule H admits an ISA read earlier than the SPIR-V read)",
            must_fail: false,
            f: mv("fetch", 1),
        },
        Pert { case: "uearly32", pack: false, id: "t10", what: "two LDS data writes (shst): values swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "shst", &["val"])) },
        Pert { case: "uearly32", pack: false, id: "t11", what: "two image stores (imst): values swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "imst", &["val"])) },
        Pert { case: "uearly32", pack: false, id: "t12", what: "two accumulator stores (cmst): result digests swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "cmst", &["res", "resp"])) },
        Pert { case: "uearly32", pack: false, id: "t13", what: "two LDS data reads (shld): values swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "shld", &["val"])) },
        Pert {
            case: "uearly32",
            pack: false,
            id: "t14",
            what: "image read (fetch): x coordinate + 1",
            must_fail: true,
            f: Box::new(|tv: &mut Vec<TvEv>| {
                let i = first(tv, "fetch", |_| true)?;
                let mut at = tv[i].j.nums("at")?;
                at[0] += 1;
                set(&mut tv[i], "at", J::A(at.iter().map(|x| J::N(*x as i128)).collect()));
                Some(format!("fetch event {i}: coordinate {:?}", at))
            }),
        },
        Pert {
            case: "uearly32",
            pack: false,
            id: "t15",
            what: "image store (imst): x coordinate + 1",
            must_fail: true,
            f: Box::new(|tv: &mut Vec<TvEv>| {
                let i = first(tv, "imst", |_| true)?;
                let mut at = tv[i].j.nums("at")?;
                at[0] += 1;
                set(&mut tv[i], "at", J::A(at.iter().map(|x| J::N(*x as i128)).collect()));
                Some(format!("imst event {i}: coordinate {:?}", at))
            }),
        },
        Pert {
            case: "uearly32",
            pack: false,
            id: "t16",
            what: "buffer read (bufld) removed",
            must_fail: true,
            f: Box::new(|tv: &mut Vec<TvEv>| {
                let i = first(tv, "bufld", |_| true)?;
                tv.remove(i);
                Some(format!("bufld event {i} removed"))
            }),
        },
        // review round 1 (blocker 1): the data and numeric fields of tv's log
        Pert { case: "uearly32", pack: false, id: "t18", what: "two image reads (fetch): data swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "fetch", &["data"])) },
        Pert { case: "uearly32", pack: false, id: "t19", what: "two buffer reads (bufld): data swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "bufld", &["data"])) },
        Pert { case: "uearly32", pack: false, id: "t20", what: "two cooperative-matrix loads (cmld): data swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "cmld", &["data"])) },
        Pert { case: "uearly32", pack: false, id: "t21", what: "two image stores (imst): numeric values swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "imst", &["num"])) },
        Pert { case: "uearly32", pack: false, id: "t22", what: "two accumulator stores (cmst): numeric values swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "cmst", &["num"])) },
        Pert { case: "uearly32", pack: false, id: "t23", what: "two LDS data reads (shld): numeric values swapped", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| swap_vals(tv, "shld", &["num"])) },
        // review round 2 (blocker 4): duplicated and truncated log data
        Pert { case: "uearly32", pack: false, id: "t24", what: "a conflicting copy of the first coopMatLoad (first element relabelled) inserted before it", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| dup_wrong(tv, "cmld", "data")) },
        Pert { case: "uearly32", pack: false, id: "t25", what: "the first accumulator store (cmst): numeric values emptied", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| {
            let i = first(tv, "cmst", |_| true)?;
            set(&mut tv[i], "num", J::A(vec![]));
            Some(format!("cmst event {i}: num = []"))
        }) },
        Pert { case: "uearly32", pack: false, id: "t26", what: "a conflicting copy of the first LDS data write (shst, first half relabelled) inserted before it", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| dup_wrong(tv, "shst", "val")) },
        // review round 3 (blocker 4): read data missing or malformed, whether or not a rule
        // admits the read (t27: rule D's dead t_scale fetch; t28: the pack, which panicked)
        Pert { case: "aepi4", pack: false, id: "t27", what: "the first t_scale fetch (dead, admitted by rule D): data removed", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| {
            let i = first(tv, "fetch", |e| e.j.str("img") == Some("t_scale"))?;
            if let J::O(o) = &mut tv[i].j {
                o.remove("data")?;
            }
            Some(format!("fetch event {i} (t_scale): data removed"))
        }) },
        Pert { case: "uearly32", pack: true, id: "t28", what: "the first pack read (bufld): data emptied", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| {
            let i = first(tv, "bufld", |_| true)?;
            set(&mut tv[i], "data", J::A(vec![]));
            Some(format!("pack bufld event {i}: data = []"))
        }) },
        Pert { case: "uearly32", pack: false, id: "t29", what: "the first coopMatLoad (cmld): data not a list of labels", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| {
            let i = first(tv, "cmld", |_| true)?;
            set(&mut tv[i], "data", J::A(vec![J::N(0)]));
            Some(format!("cmld event {i}: data = [0]"))
        }) },
        // review round 4: fields other than `data` (t30 panicked), and an event no comparison
        // looks at (t31 passed)
        Pert { case: "uearly32", pack: false, id: "t30", what: "the first LDS data read (shld): val removed", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| {
            let i = first(tv, "shld", |_| true)?;
            if let J::O(o) = &mut tv[i].j {
                o.remove("val")?;
            }
            Some(format!("shld event {i}: val removed"))
        }) },
        Pert { case: "uearly32", pack: false, id: "t31", what: "a copy of the first image store (imst) logged by a subgroup inserted after it", must_fail: true, f: Box::new(|tv: &mut Vec<TvEv>| {
            let i = first(tv, "imst", |_| true)?;
            let e = TvEv { iv: tv[i].iv, agent: crate::compare::Agent::Sg(0), k: tv[i].k.clone(), j: tv[i].j.clone() };
            tv.insert(i + 1, e);
            Some(format!("imst event {i}: copy with agent sg 0 inserted after it"))
        }) },
        Pert {
            case: "uearly32",
            pack: false,
            id: "t17",
            what: "barrier (bar) removed",
            must_fail: true,
            f: Box::new(|tv: &mut Vec<TvEv>| {
                let i = first(tv, "bar", |_| true)?;
                tv.remove(i);
                Some(format!("bar event {i} removed"))
            }),
        },
    ]
}

pub fn mutants(args: &[String]) -> R<()> {
    // `--file F`: the mutants of F instead of isa/mutants.txt; prints the table and saves nothing
    let mut args = args.to_vec();
    let file = match args.iter().position(|a| a == "--file") {
        Some(i) if i + 1 < args.len() => Some(args.drain(i..i + 2).nth(1).unwrap()),
        Some(_) => return Err("--file needs a name".into()),
        None => None,
    };
    let only: Vec<&String> = args.iter().filter(|a| !a.starts_with("--")).collect();
    let write = only.is_empty() && file.is_none();
    // a mutated branch may loop forever: 200M wave-instructions per work group (the shipped
    // ISAs need at most a few million)
    crate::machine::FUEL.store(200_000_000, Ordering::Relaxed);
    let ms = match &file {
        Some(f) => load_from(std::path::Path::new(f))?,
        None => load_mutants()?,
    };
    if let Some(o) = only.iter().find(|o| !ms.iter().any(|m| m.id == ***o)) {
        return Err(format!("no mutant {o}"));
    }
    let cx = Ctx::new()?;
    let todo: Vec<&Mutant> = ms.iter().filter(|m| only.is_empty() || only.iter().any(|o| *o == &m.id)).collect();
    // ------------------------------------------------------------ jobs: (mutant, check)
    #[derive(Clone)]
    enum Job {
        C3(usize, String, bool),
        C4(usize, String),
        P(usize),
    }
    let mut jobs = Vec::new();
    let mut texts = Vec::new();
    let mut tg = Vec::new();
    for (i, m) in todo.iter().enumerate() {
        let t = mutate(&cx.cat.text(&m.isa)?, m)?;
        texts.push(t);
        let (c3, c4) = targets(&cx, &m.isa)?;
        if let Some((c, km)) = &c3 {
            jobs.push(Job::C3(i, c.clone(), *km));
        }
        if let Some(k) = &c4 {
            jobs.push(Job::C4(i, k.clone()));
        }
        tg.push((c3, c4));
    }
    let perts = if write || args.iter().any(|a| a == "--perturb") { perturbations() } else { Vec::new() };
    for p in 0..perts.len() {
        jobs.push(Job::P(p));
    }
    let results: Mutex<BTreeMap<(usize, u8), Out>> = Default::default();
    // complete check-3 differences per mutant / perturbation (full runs only)
    let ddir = results_dir().join("mutant-differences");
    if write {
        let _ = std::fs::remove_dir_all(&ddir);
    }
    let next = AtomicUsize::new(0);
    let threads = threads().min(jobs.len().max(1));
    std::thread::scope(|sc| {
        for _ in 0..threads {
            sc.spawn(|| {
                loop {
                    let k = next.fetch_add(1, Ordering::SeqCst);
                    if k >= jobs.len() {
                        break;
                    }
                    let t0 = std::time::Instant::now();
                    let (key, o) = match &jobs[k] {
                        Job::C3(i, c, km) => {
                            let m = &todo[*i];
                            let d = write.then(|| (ddir.join(format!("{}.txt", m.id)), format!("# check 3 differences of mutant {} ({}: line {} `{}` -> `{}`)", m.id, m.isa, m.line, m.was, m.new)));
                            ((*i, 3), check3(c, *km, &m.isa, Some(&texts[*i]), None, d))
                        }
                        Job::C4(i, kn) => ((*i, 4), check4(kn, &todo[*i].isa, &texts[*i])),
                        Job::P(p) => {
                            let d = write.then(|| (ddir.join(format!("{}.txt", perts[*p].id)), format!("# check 3 differences of perturbation {} ({})", perts[*p].id, perts[*p].what)));
                            ((*p, 9), check3(perts[*p].case, false, "", None, Some((&*perts[*p].f, perts[*p].pack)), d))
                        }
                    };
                    let who = if key.1 == 9 { perts[key.0].id.to_string() } else { todo[key.0].id.clone() };
                    eprintln!("{who} check {}: {} ({:.1}s)", if key.1 == 9 { 3 } else { key.1 }, o.cell(), t0.elapsed().as_secs_f64());
                    results.lock().unwrap().insert(key, o);
                }
            });
        }
    });
    let res = results.into_inner().unwrap();
    let inp = Inputs::load()?;
    let mut out = String::new();
    let _ = writeln!(out, "# item 9 / 6: ISA mutants (isa/mutants.txt) through checks 3, 4 and 5; tv log perturbations through check 3");
    let _ = writeln!(out, "# check 3: isa check on the named case (tv's SPIR-V log vs the interpreted mutant); check 4: isa kmatch on the named case (emulator lanes, device digest);");
    let _ = writeln!(out, "# check 5: isa static on the mutated text (a = barriers, b = counters, c = WMMA, d = LDS bounds); FAIL n = number of failures reported; ERROR = hard error (run stopped)");
    let _ = writeln!(out, "\n# table: mutant | class | ISA line | check 3 | check 4 | check 5 | 5 by check | caught by");
    let mut details = String::new();
    let mut ncaught = 0;
    for (i, m) in todo.iter().enumerate() {
        let o3 = res.get(&(i, 3)).cloned().unwrap_or(Out::NA);
        let o4 = res.get(&(i, 4)).cloned().unwrap_or(Out::NA);
        let (o5, by5) = check5(&inp, &cx.cat, m, &texts[i]);
        let by: Vec<&str> = [(&o3, "3"), (&o4, "4"), (&o5, "5")].iter().filter(|(o, _)| o.caught()).map(|x| x.1).collect();
        if !by.is_empty() {
            ncaught += 1;
        }
        let _ = writeln!(
            out,
            "{} | {} | {} {} | {} | {} | {} | {} | {}",
            m.id,
            m.class,
            m.isa,
            m.line,
            o3.cell(),
            o4.cell(),
            o5.cell(),
            by5,
            if by.is_empty() { "NOT CAUGHT".to_string() } else { by.join(" ") }
        );
        let _ = writeln!(details, "\n{} ({}): line {} `{}` -> `{}`", m.id, m.class, m.line, m.was, m.new);
        let _ = writeln!(details, "  check 3 on {}: {}", tg[i].0.as_ref().map(|x| x.0.as_str()).unwrap_or("-"), o3.detail().unwrap_or_else(|| o3.cell()));
        let _ = writeln!(details, "  check 4 on {}: {}", tg[i].1.as_deref().unwrap_or("-"), o4.detail().unwrap_or_else(|| o4.cell()));
        let _ = writeln!(details, "  check 5: {}", o5.detail().unwrap_or_else(|| o5.cell()));
    }
    let _ = writeln!(out, "# {} mutants, caught {ncaught}", todo.len());
    let mut nperr = 0;
    if !perts.is_empty() {
        let _ = writeln!(out, "\n# table: perturbation of tv's log (shipped ISA; case uearly32 unless named) | expected | check 3 | as expected");
        for (p, pt) in perts.iter().enumerate() {
            let o = res.get(&(p, 9)).cloned().unwrap_or(Out::NA);
            let ok = if pt.must_fail { matches!(o, Out::Fail(..)) } else { matches!(o, Out::Pass(_)) };
            if !ok {
                nperr += 1;
            }
            let what = if pt.case == "uearly32" { pt.what.to_string() } else { format!("{} ({})", pt.what, pt.case) };
            let _ = writeln!(out, "{} {} | {} | {} | {}", pt.id, what, if pt.must_fail { "fail" } else { "admitted (rule H)" }, o.cell(), if ok { "yes" } else { "NO" });
            let _ = writeln!(details, "\n{} ({}): {}", pt.id, pt.what, o.detail().unwrap_or_else(|| o.cell()));
        }
        let _ = writeln!(out, "# {} perturbations, not as expected: {nperr}", perts.len());
    }
    out += "\n# details\n";
    out += &details;
    print!("{out}");
    if write {
        std::fs::write(results_dir().join("mutants.txt"), &out).map_err(|e| e.to_string())?;
    }
    if ncaught < todo.len() || nperr > 0 {
        return Err(format!("{} mutants not caught, {nperr} perturbations not as expected", todo.len() - ncaught));
    }
    Ok(())
}

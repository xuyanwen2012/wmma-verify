//! Event-by-event comparison of the interpreted SPIR-V with the Lean model.
//!
//! Both sides print one JSON object per event with the same keys in the same order
//! (`lean/WmmaVerify/Events.lean`). Events are compared as multisets per barrier interval
//! (`iv`): within an interval the order of different invocations' events is not meaningful.
//! The one renaming: the SPIR-V side names barriers by their ordinal in the module (`s1`..,
//! `m1`.. for OpControlBarrier / OpMemoryBarrier), the Lean side by source line (`G483`). The
//! pairing is read off the two traces of each invocation and must be one bijection across all
//! runs of a module (checked in `BarrierMap::check`).

use std::collections::{BTreeMap, BTreeSet};

/// `(iv, agent, rest)` of an event line `{"iv":I,<agent>,"k":...}`.
pub fn split(line: &str) -> Option<(u32, &str, &str)> {
    let l = line.strip_prefix("{\"iv\":")?;
    let c = l.find(',')?;
    let iv = l[..c].parse().ok()?;
    let rest = &l[c + 1..];
    let k = rest.find(",\"k\":")?;
    Some((iv, &rest[..k], &rest[k + 1..]))
}

/// Value of a string field `"key":"value"`.
pub fn field<'a>(line: &'a str, key: &str) -> Option<&'a str> {
    let pat = format!("\"{key}\":\"");
    let i = line.find(&pat)? + pat.len();
    let j = line[i..].find('"')?;
    Some(&line[i..i + j])
}

#[derive(Default)]
pub struct BarrierMap {
    /// SPIR-V barrier name -> Lean barrier names it was paired with.
    pub pairs: BTreeMap<String, BTreeSet<String>>,
}

impl BarrierMap {
    fn traces(lines: &[String]) -> BTreeMap<(String, String), Vec<(u32, String)>> {
        let mut t: BTreeMap<(String, String), Vec<(u32, String)>> = BTreeMap::new();
        for l in lines {
            if let Some((iv, ag, _)) = split(l) {
                if let (Some(k), Some(b)) = (field(l, "k"), field(l, "b")) {
                    t.entry((ag.to_string(), k.to_string())).or_default().push((iv, b.to_string()));
                }
            }
        }
        for v in t.values_mut() {
            v.sort();
        }
        t
    }

    /// Pair the barriers of each invocation's two traces (in interval order).
    pub fn learn(&mut self, spv: &[String], lean: &[String]) {
        let (a, b) = (Self::traces(spv), Self::traces(lean));
        for (key, xs) in &a {
            if let Some(ys) = b.get(key) {
                for ((_, x), (_, y)) in xs.iter().zip(ys) {
                    self.pairs.entry(x.clone()).or_default().insert(y.clone());
                }
            }
        }
    }

    /// The pairing as a function, if it is a bijection.
    pub fn check(&self) -> Result<BTreeMap<String, String>, String> {
        let mut f = BTreeMap::new();
        let mut seen = BTreeMap::new();
        for (x, ys) in &self.pairs {
            if ys.len() != 1 {
                return Err(format!("SPIR-V barrier {x} pairs with several model barriers {ys:?}"));
            }
            let y = ys.iter().next().unwrap().clone();
            if let Some(x0) = seen.insert(y.clone(), x.clone()) {
                return Err(format!("model barrier {y} pairs with SPIR-V barriers {x0} and {x}"));
            }
            f.insert(x.clone(), y);
        }
        Ok(f)
    }

    pub fn rename(&self, lines: &[String]) -> Vec<String> {
        let f: BTreeMap<String, String> =
            self.pairs.iter().filter(|(_, ys)| ys.len() == 1).map(|(x, ys)| (x.clone(), ys.iter().next().unwrap().clone())).collect();
        lines
            .iter()
            .map(|l| match field(l, "b") {
                Some(b) if f.contains_key(b) => l.replacen(&format!("\"b\":\"{b}\""), &format!("\"b\":\"{}\"", f[b]), 1),
                _ => l.clone(),
            })
            .collect()
    }
}

/// Parameter reads the SPIR-V and the model differ in only by the admitted compiler choices
/// (see `compare_params`), counted per (field, interval) over all agents.
#[derive(Default, Clone, Debug, PartialEq)]
pub struct ParamStats {
    /// (agent, field, value, interval) the model reads and the SPIR-V loads there
    pub matched: usize,
    /// model reads with no SPIR-V load in their interval, served by a SPIR-V *use* there of a
    /// value loaded earlier (compiler hoisting)
    pub hoisted: BTreeMap<String, usize>,
    /// loads beyond the first of a field and value in an interval
    pub reloaded: BTreeMap<String, usize>,
    /// (agent, interval) pairs in which the SPIR-V uses a value derived from a parameter read
    /// that the model does not read in that interval, per field (derived values carried in
    /// locals, `docs/FINDINGS-item7.md`); reported, not a failure
    pub unread: BTreeMap<String, usize>,
    /// number of `puse` events of the SPIR-V side
    pub uses: usize,
}

impl ParamStats {
    pub fn n_hoisted(&self) -> usize {
        self.hoisted.values().sum()
    }
    pub fn n_reloaded(&self) -> usize {
        self.reloaded.values().sum()
    }
    pub fn n_unread(&self) -> usize {
        self.unread.values().sum()
    }
    pub fn add(&mut self, o: &ParamStats) {
        self.matched += o.matched;
        self.uses += o.uses;
        for (k, n) in &o.hoisted {
            *self.hoisted.entry(k.clone()).or_default() += n;
        }
        for (k, n) in &o.reloaded {
            *self.reloaded.entry(k.clone()).or_default() += n;
        }
        for (k, n) in &o.unread {
            *self.unread.entry(k.clone()).or_default() += n;
        }
    }
    /// `a x64, b x2` (field@interval and the number of reads), empty if none.
    pub fn list(m: &BTreeMap<String, usize>) -> String {
        m.iter().map(|(k, n)| format!("{k} x{n}")).collect::<Vec<_>>().join(", ")
    }
}

pub struct Diff {
    pub intervals: usize,
    pub events: usize,
    /// (iv, line) present only in the SPIR-V log / only in the model log
    pub only_spv: Vec<String>,
    pub only_lean: Vec<String>,
    pub params: ParamStats,
}

impl Diff {
    pub fn ok(&self) -> bool {
        self.only_spv.is_empty() && self.only_lean.is_empty()
    }
}

fn is_param(l: &str) -> bool {
    l.contains("\"k\":\"param\"")
}

/// A `puse` event (SPIR-V side only): an instruction executed in this interval computed from
/// a value derived from the parameter read it names (`interp.rs`, `Tags`).
fn is_puse(l: &str) -> bool {
    l.contains("\"k\":\"puse\"")
}

/// `field[path]` of the rest of a `param` event line (the value is left out: it differs per agent).
fn param_name(rest: &str) -> String {
    let src = field(rest, "src").unwrap_or("?");
    let at = rest.find("\"at\":").map(|i| &rest[i + 5..]).and_then(|r| r.find(",\"val\"").map(|j| &r[..j])).unwrap_or("?");
    format!("{src}{}", if at == "[]" { "" } else { at })
}

/// `param` events: loads of built-ins, UBO fields and push-constant fields (Input, Uniform,
/// PushConstant: read-only for the whole dispatch), and the SPIR-V side's `puse` events.
///
/// The model states every read of such a field once per (agent, field, value, barrier interval)
/// (`Events.lean`, `paramEvs`, `inSizesEv`, `drainParams`). The compiled module may load a field
/// more often or less often than the source reads it, because nothing writes read-only memory
/// and a load has no side effect, but every value it computes from a parameter read carries the
/// read's provenance, and the interpreter logs, per (agent, interval), each parameter value some
/// executed instruction *used* (computed from, branched on, addressed memory with, or stored out
/// of Function storage: `Tags` in `interp.rs`). Per (agent, field, value), with L the intervals
/// with a SPIR-V load, U those with a SPIR-V use and M those with a model read:
/// 1. a model duplicate (the same read twice in an interval) fails;
/// 2. every interval of M must be in L (matched; a load repeated there is *reloaded*, admitted:
///    counted) or, for a field the source reads in place (`IN_PLACE`), in U (the value was
///    loaded earlier and is used here: *hoisted*, admitted: counted); a model read with neither
///    is invented and fails. A model read of any other field (read once into a local by the
///    source) in an interval without a SPIR-V load fails even when a derived value is used
///    there: the source has no read to hoist (review round 5, mutant `wgid-extra-drain`);
/// 3. every interval of L must be in M: a load where the model has no read fails;
/// 4. a field or value on one side only fails (no model read of a loaded field, no load or use of
///    a read field);
/// 5. an interval of U not in M and not in L is *unread*: the SPIR-V computes from a value
///    derived from the parameter there. For the fields the source reads in place (`IN_PLACE`)
///    this fails (the model dropped a read the source has); for the others (ids, `out_sizes`,
///    push constants: read once into locals, whose later uses are of derived values) it is
///    reported per field and not a failure.
/// Parameters the source reads at each place it uses them (`in_sizes` in load_a / store_ab,
/// gl_LocalInvocationID.x in store_ab and drain, the epilogue floats in drain, the pack shader's
/// built-in and dims): an interval in which the
/// SPIR-V computes from such a value must have a model read (rule 5 fails for them). The other
/// parameters (work-group ids, gl_SubgroupID, `out_sizes`, the push constants) are read once into
/// locals in the source (tile starts G:452-453, W_out / M / N4 G:474-478, the gather origin G:273),
/// so later uses of values derived from them are not model reads.
const IN_PLACE: [&str; 8] =
    ["in_sizes", "LocalInvocationId", "activation_a", "activation_b", "residual_alpha", "dims0", "dims1", "GlobalInvocationId"];

fn compare_params(
    spv: &[&String],
    uses: &[&String],
    lean: &[&String],
    only_spv: &mut Vec<String>,
    only_lean: &mut Vec<String>,
) -> ParamStats {
    type Key = (String, String);
    let group = |ls: &[&String]| {
        let mut m: BTreeMap<Key, BTreeMap<u32, usize>> = BTreeMap::new();
        for l in ls {
            if let Some((iv, ag, rest)) = split(l) {
                *m.entry((ag.to_string(), rest.to_string())).or_default().entry(iv).or_default() += 1;
            }
        }
        m
    };
    // `puse` lines name the same field and value after `"k":"puse",`: make them keys of `param` lines
    let ulines: Vec<String> = uses.iter().map(|l| l.replacen("\"k\":\"puse\"", "\"k\":\"param\"", 1)).collect();
    let line = |iv: u32, k: &Key| format!("{{\"iv\":{iv},{},{}", k.0, k.1);
    let (a, b) = (group(spv), group(lean));
    let u = group(&ulines.iter().collect::<Vec<_>>());
    let mut st = ParamStats { uses: uses.len(), ..Default::default() };
    for (k, us) in &b {
        for (iv, n) in us {
            if *n > 1 {
                only_lean.push(format!("{} (duplicate in the model: {n} times)", line(*iv, k)));
            }
        }
    }
    let none = BTreeMap::new();
    for (k, ivs) in &a {
        let Some(us) = b.get(k) else {
            ivs.keys().for_each(|iv| only_spv.push(line(*iv, k)));
            continue;
        };
        for iv in ivs.keys() {
            if !us.contains_key(iv) {
                only_spv.push(line(*iv, k));
            }
        }
        let name = param_name(&k.1);
        let used = u.get(k).unwrap_or(&none);
        for iv in us.keys() {
            match (ivs.get(iv), used.contains_key(iv)) {
                (Some(n), _) => {
                    st.matched += 1;
                    if *n > 1 {
                        *st.reloaded.entry(format!("{name}@iv{iv}")).or_default() += n - 1;
                    }
                }
                (None, true) => {
                    // a use of a value loaded earlier: the load has to precede the use, and only
                    // a field the source reads in place has a read the compiler can hoist
                    let in_place = IN_PLACE.contains(&field(&k.1, "src").unwrap_or("?"));
                    if in_place && ivs.keys().next().is_some_and(|l| l <= iv) {
                        *st.hoisted.entry(format!("{name}@iv{iv}")).or_default() += 1;
                    } else {
                        only_lean.push(line(*iv, k));
                    }
                }
                (None, false) => only_lean.push(line(*iv, k)),
            }
        }
    }
    for (k, us) in &b {
        if !a.contains_key(k) {
            // never loaded: a model read of a field the SPIR-V only uses without a load is also
            // a failure (the value would not exist)
            us.keys().for_each(|iv| only_lean.push(line(*iv, k)));
        }
    }
    for (k, ivs) in &u {
        let name = param_name(&k.1);
        let in_place = IN_PLACE.contains(&field(&k.1, "src").unwrap_or("?"));
        let m = b.get(k).unwrap_or(&none);
        let l = a.get(k).unwrap_or(&none);
        for iv in ivs.keys() {
            if !m.contains_key(iv) && !l.contains_key(iv) {
                if in_place {
                    only_spv.push(format!("{} (a use of a value derived from {name}, which the source reads in place; no model read in this interval)", line(*iv, k)));
                } else {
                    *st.unread.entry(name.clone()).or_default() += 1;
                }
            }
        }
    }
    st
}

/// Multiset comparison per interval (the interval is part of each line); `param` events as
/// described at `compare_params`.
pub fn compare(spv: &[String], lean: &[String]) -> Diff {
    let mut a: BTreeMap<&str, isize> = BTreeMap::new();
    for l in spv.iter().filter(|l| !is_param(l) && !is_puse(l)) {
        *a.entry(l).or_default() += 1;
    }
    for l in lean.iter().filter(|l| !is_param(l)) {
        *a.entry(l).or_default() -= 1;
    }
    let mut only_spv = Vec::new();
    let mut only_lean = Vec::new();
    for (l, n) in a {
        for _ in 0..n.max(0) {
            only_spv.push(l.to_string());
        }
        for _ in 0..(-n).max(0) {
            only_lean.push(l.to_string());
        }
    }
    let params = compare_params(
        &spv.iter().filter(|l| is_param(l)).collect::<Vec<_>>(),
        &spv.iter().filter(|l| is_puse(l)).collect::<Vec<_>>(),
        &lean.iter().filter(|l| is_param(l)).collect::<Vec<_>>(),
        &mut only_spv,
        &mut only_lean,
    );
    let ivs: BTreeSet<u32> = spv.iter().chain(lean).filter_map(|l| split(l).map(|x| x.0)).collect();
    Diff { intervals: ivs.len(), events: spv.len() - params.uses, only_spv, only_lean, params }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn split_and_compare() {
        let l = "{\"iv\":3,\"inv\":5,\"k\":\"shst\",\"at\":7}";
        assert_eq!(split(l), Some((3, "\"inv\":5", "\"k\":\"shst\",\"at\":7}")));
        assert_eq!(field(l, "k"), Some("shst"));
        let a = vec!["{\"iv\":0,\"inv\":0,\"k\":\"x\"}".to_string(), "{\"iv\":0,\"inv\":1,\"k\":\"x\"}".to_string()];
        let b = vec![a[1].clone(), a[0].clone()];
        assert!(compare(&a, &b).ok());
        let c = vec![a[0].clone(), a[0].clone()];
        let d = compare(&a, &c);
        assert_eq!((d.only_spv.len(), d.only_lean.len()), (1, 1));
    }
    #[test]
    fn params() {
        let p = |iv: u32, ag: &str, f: &str, v: &str| format!("{{\"iv\":{iv},\"inv\":{ag},\"k\":\"param\",\"src\":\"{f}\",\"at\":[],\"val\":{v}}}");
        let u = |iv: u32, ag: &str, f: &str, v: &str| p(iv, ag, f, v).replacen("\"param\"", "\"puse\"", 1);
        let lean = vec![p(0, "0", "stride_h", "2"), p(0, "0", "in_sizes", "1"), p(1, "0", "in_sizes", "1"), p(2, "0", "in_sizes", "1")];
        // a load repeated (reloaded), an `in_sizes` load absent from interval 1 but a value derived from it used
        // there (hoisted): admitted, counted
        let ok = vec![
            p(0, "0", "stride_h", "2"), p(0, "0", "stride_h", "2"), p(0, "0", "in_sizes", "1"), p(2, "0", "in_sizes", "1"),
            u(0, "0", "stride_h", "2"), u(0, "0", "in_sizes", "1"), u(1, "0", "in_sizes", "1"), u(2, "0", "in_sizes", "1"),
        ];
        let d = compare(&ok, &lean);
        assert!(d.ok());
        assert_eq!((d.params.matched, d.params.n_hoisted(), d.params.n_reloaded()), (3, 1, 1));
        assert_eq!(d.params.hoisted["in_sizes@iv1"], 1);
        assert_eq!(d.params.reloaded["stride_h@iv0"], 1);
        // the same without the use in interval 1: the model read in interval 1 is invented (the round-5 mutation)
        let no_use: Vec<String> = ok.iter().filter(|l| **l != u(1, "0", "in_sizes", "1")).cloned().collect();
        let d = compare(&no_use, &lean);
        assert!(!d.ok() && d.only_lean.len() == 1 && d.only_lean[0].contains("\"iv\":1"));
        // a use before the load cannot serve a read (the value would not exist)
        let early_use = vec![p(2, "0", "in_sizes", "1"), u(1, "0", "in_sizes", "1"), u(2, "0", "in_sizes", "1")];
        assert!(!compare(&early_use, &[p(1, "0", "in_sizes", "1"), p(2, "0", "in_sizes", "1")]).ok());
        // the same events on both sides (a use in every interval of a read is not required when loaded there)
        let d = compare(&lean, &lean);
        assert!(d.ok() && d.params.n_hoisted() == 0 && d.params.n_reloaded() == 0 && d.params.matched == 4);
        // uses in an interval without a model read: reported for a parameter read once into a local
        // (stride_h), a failure for one the source reads in place (in_sizes)
        let mut more = ok.clone();
        more.push(u(3, "0", "stride_h", "2"));
        let d = compare(&more, &lean);
        assert!(d.ok() && d.params.unread["stride_h"] == 1);
        let mut more = ok.clone();
        more.push(u(3, "0", "in_sizes", "1"));
        assert!(!compare(&more, &lean).ok());
        // a model read of a field the source reads once into a local (stride_h), in an interval
        // without a SPIR-V load but with a use of a derived value: invented, not hoisted (the
        // round-5 review mutation, `wgid-extra-drain`)
        let mut more = ok.clone();
        more.push(u(3, "0", "stride_h", "2"));
        let mut lean3 = lean.clone();
        lean3.push(p(3, "0", "stride_h", "2"));
        let d = compare(&more, &lean3);
        assert!(!d.ok() && d.only_lean.iter().any(|l| l.contains("\"iv\":3") && l.contains("stride_h")));
        // a model that drops one hoisted read: the interval-1 read removed while the SPIR-V uses the value there
        let dropped: Vec<String> = lean.iter().filter(|l| **l != p(1, "0", "in_sizes", "1")).cloned().collect();
        assert!(!compare(&ok, &dropped).ok());
        // a duplicate in the model (the round-4 review mutation) is a failure, even when the SPIR-V repeats it
        let dup: Vec<String> = lean.iter().chain(lean.iter()).cloned().collect();
        assert!(!compare(&ok, &dup).ok());
        assert!(!compare(&dup, &dup).ok());
        // every model parameter event moved to interval 999
        let moved: Vec<String> = lean.iter().map(|l| l.replacen("\"iv\":0", "\"iv\":999", 1).replacen("\"iv\":1", "\"iv\":999", 1).replacen("\"iv\":2", "\"iv\":999", 1)).collect();
        assert!(!compare(&ok, &moved).ok());
        // first use in another interval
        let late = vec![p(1, "0", "in_sizes", "1"), p(0, "0", "stride_h", "2")];
        assert!(!compare(&late, &lean).ok());
        // a load in an interval where the model does not read the field
        let extra = vec![p(0, "0", "stride_h", "2"), p(0, "0", "in_sizes", "1"), p(1, "0", "stride_h", "2")];
        assert!(!compare(&extra, &lean).ok());
        // a model read in an interval with no load and no earlier load (first read missing)
        let none_first = vec![p(0, "0", "stride_h", "2"), p(1, "0", "in_sizes", "1")];
        assert!(!compare(&none_first, &lean).ok());
        // wrong value, wrong field, missing field, other agent
        assert!(!compare(&[p(0, "0", "stride_h", "3"), p(0, "0", "in_sizes", "1")], &lean).ok());
        assert!(!compare(&[p(0, "0", "stride_w", "2"), p(0, "0", "in_sizes", "1")], &lean).ok());
        assert!(!compare(&[p(0, "0", "in_sizes", "1")], &lean).ok());
        assert!(!compare(&[p(0, "1", "stride_h", "2"), p(0, "1", "in_sizes", "1")], &lean).ok());
    }
    #[test]
    fn barrier_bijection() {
        let s = vec!["{\"iv\":0,\"inv\":0,\"k\":\"bar\",\"b\":\"s1\"}".to_string(), "{\"iv\":1,\"inv\":0,\"k\":\"bar\",\"b\":\"s2\"}".to_string()];
        let l = vec!["{\"iv\":0,\"inv\":0,\"k\":\"bar\",\"b\":\"G483\"}".to_string(), "{\"iv\":1,\"inv\":0,\"k\":\"bar\",\"b\":\"G491\"}".to_string()];
        let mut m = BarrierMap::default();
        m.learn(&s, &l);
        assert_eq!(m.check().unwrap()["s2"], "G491");
        assert!(compare(&m.rename(&s), &l).ok());
        let l2 = vec![l[0].clone(), "{\"iv\":1,\"inv\":0,\"k\":\"bar\",\"b\":\"G483\"}".to_string()];
        let mut m2 = BarrierMap::default();
        m2.learn(&s, &l2);
        assert!(m2.check().is_err());
    }
}

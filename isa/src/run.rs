//! The saved dumps (`isa/results/780m/2026-12-16/`): which ISA each case compiled to, the driver
//! facts of `abi.txt`, and running a work group of a conv or pack ISA.

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::rc::Rc;

use crate::asm::{parse, Prog};
use crate::machine::*;
use crate::setup::*;

pub fn results_dir() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("results/780m/2026-12-16")
}

#[derive(Clone, Debug)]
pub struct CaseIsa {
    pub name: String,
    pub spv: String,
    pub spec: Vec<u32>,
    pub isa: String,
    /// wave size (max_subgroup_size of the NIR header)
    pub wave: usize,
    pub shared: u32,
    /// SGPRs the ACO p_startpgm line assigns
    pub sgprs: u32,
    pub wg: [u32; 3],
}

pub struct Catalog {
    pub dir: PathBuf,
    pub cases: HashMap<String, CaseIsa>,
    /// parsed programs, each with the text it was parsed from: a text replaced in `texts` (a
    /// mutant) is parsed again, never served from here
    #[allow(clippy::type_complexity)]
    progs: std::cell::RefCell<HashMap<String, (Rc<String>, Rc<Prog>)>>,
    pub texts: std::cell::RefCell<HashMap<String, Rc<String>>>,
}

fn sgpr_count(aco: &str) -> R<u32> {
    let mut n = 0;
    for t in aco.split_whitespace() {
        let t = t.trim_end_matches(',');
        if let Some(r) = t.strip_prefix('%').and_then(|t| t.split(':').nth(1)).and_then(|r| r.strip_prefix("s[")).and_then(|r| r.strip_suffix(']')) {
            n += match r.split_once('-') {
                Some((a, b)) => b.parse::<u32>().map_err(|e| e.to_string())? - a.parse::<u32>().map_err(|e| e.to_string())? + 1,
                None => 1,
            };
        }
    }
    Ok(n)
}

impl Catalog {
    pub fn load(dir: &Path) -> R<Catalog> {
        let cases_txt = std::fs::read_to_string(dir.join("cases.txt")).map_err(|e| format!("cases.txt: {e}"))?;
        let abi = std::fs::read_to_string(dir.join("abi.txt")).map_err(|e| format!("abi.txt: {e}"))?;
        let mut cases = HashMap::new();
        for l in cases_txt.lines() {
            if l.starts_with('#') || l.trim().is_empty() {
                continue;
            }
            let f: Vec<&str> = l.split('|').map(|x| x.trim()).collect();
            let spec: Vec<u32> = f[3].trim_matches(|c| c == '[' || c == ']').split(',').map(|x| x.trim().parse().unwrap()).collect();
            cases.insert(
                f[0].to_string(),
                CaseIsa { name: f[0].into(), spv: f[1].into(), spec, isa: f[6][..16].to_string(), wave: 0, shared: 0, sgprs: 0, wg: [0; 3] },
            );
        }
        let mut cur: Option<String> = None;
        for l in abi.lines() {
            if let Some(h) = l.strip_prefix("== ") {
                cur = Some(h.split_whitespace().next().unwrap().to_string());
                continue;
            }
            let Some(c) = cur.as_ref().and_then(|n| cases.get_mut(n)) else { continue };
            let t = l.trim();
            if let Some(v) = t.strip_prefix("max_subgroup_size: ") {
                c.wave = v.parse().map_err(|_| "abi: wave size")?;
            } else if let Some(v) = t.strip_prefix("shared_size: ") {
                c.shared = v.parse().map_err(|_| "abi: shared size")?;
            } else if let Some(v) = t.strip_prefix("workgroup_size: ") {
                let x: Vec<u32> = v.split(',').map(|x| x.trim().parse().unwrap()).collect();
                c.wg = [x[0], x[1], x[2]];
            } else if let Some(v) = t.strip_prefix("aco ") {
                c.sgprs = sgpr_count(v)?;
            }
        }
        for c in cases.values() {
            if c.wave == 0 || c.sgprs == 0 {
                return Err(format!("abi.txt: no wave size or p_startpgm for {}", c.name));
            }
        }
        Ok(Catalog { dir: dir.to_path_buf(), cases, progs: Default::default(), texts: Default::default() })
    }
    pub fn case(&self, name: &str) -> R<&CaseIsa> {
        self.cases.get(name).ok_or_else(|| format!("no dumped ISA for case {name}"))
    }
    pub fn text(&self, isa: &str) -> R<Rc<String>> {
        if let Some(t) = self.texts.borrow().get(isa) {
            return Ok(t.clone());
        }
        let p = self.dir.join("isa").join(format!("{isa}.s"));
        let t = Rc::new(std::fs::read_to_string(&p).map_err(|e| format!("{}: {e}", p.display()))?);
        self.texts.borrow_mut().insert(isa.to_string(), t.clone());
        Ok(t)
    }
    pub fn prog(&self, isa: &str) -> R<Rc<Prog>> {
        let t = self.text(isa)?;
        if let Some((t0, p)) = self.progs.borrow().get(isa) {
            if Rc::ptr_eq(t0, &t) {
                return Ok(p.clone());
            }
        }
        let p = Rc::new(parse(&t).map_err(|e| format!("{isa}.s: {e}"))?);
        self.progs.borrow_mut().insert(isa.to_string(), (t, p.clone()));
        Ok(p)
    }
    /// Distinct ISAs (sha16) and the cases that compiled to each.
    pub fn isas(&self) -> Vec<(String, Vec<String>)> {
        let mut m: std::collections::BTreeMap<String, Vec<String>> = Default::default();
        for c in self.cases.values() {
            m.entry(c.isa.clone()).or_default().push(c.name.clone());
        }
        for v in m.values_mut() {
            v.sort();
        }
        m.into_iter().collect()
    }
}

pub struct GroupOut {
    pub events: Vec<Event>,
    pub diags: Vec<String>,
    pub stats: Stats,
}

/// Run one conv work group. `push` are the inlined push-constant dwords (the shader's own
/// argument count decides how many: `CaseIsa::sgprs` - 10).
pub fn run_conv_wg(prog: &Prog, c: &CaseIsa, d: &ConvDims, push: &[u32], ngroups: [u32; 3], wg: [u32; 3], env: &mut dyn Env, log: bool) -> R<GroupOut> {
    if c.sgprs != 10 + push.len() as u32 {
        return Err(format!("{}: the shader takes {} inlined push dwords, {} given", c.name, c.sgprs as i64 - 10, push.len()));
    }
    if c.wave != 32 {
        return Err(format!("{}: conv compiled for wave{}", c.name, c.wave));
    }
    let st = conv_setup(d, c.wg[0], push, ngroups, wg, c.shared);
    let mut g = Group::new(prog, &st, env, log);
    g.run()?;
    Ok(GroupOut { events: std::mem::take(&mut g.events), diags: std::mem::take(&mut g.diags), stats: g.stats.clone() })
}

/// Run one pack work group.
pub fn run_pack_wg(prog: &Prog, c: &CaseIsa, push5: [u32; 5], wg: [u32; 2], src_len: u64, dst_len: u64, env: &mut dyn Env, log: bool) -> R<GroupOut> {
    if c.sgprs != 10 {
        return Err(format!("{}: pack takes {} SGPR arguments, expected 10", c.name, c.sgprs));
    }
    let st = pack_setup(push5, [c.wg[0], c.wg[1]], c.wave, wg, src_len, dst_len);
    let mut g = Group::new(prog, &st, env, log);
    g.run()?;
    Ok(GroupOut { events: std::mem::take(&mut g.events), diags: std::mem::take(&mut g.diags), stats: g.stats.clone() })
}

/// Worker threads: `ISA_THREADS` if set, else the available parallelism (the symbolic runs of
/// the deep-K cases hold a few GB each: keep ISA_THREADS small for them).
pub fn threads() -> usize {
    std::env::var("ISA_THREADS").ok().and_then(|x| x.parse().ok()).unwrap_or_else(|| std::thread::available_parallelism().map(|x| x.get()).unwrap_or(4))
}

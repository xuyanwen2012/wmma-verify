//! The translation-validation run: for every case of the shape set, interpret the shipped
//! SPIR-V (pack shader, then the selected work groups of the conv kernel), ask the Lean model
//! (`tvgen`) for the same events, compare, and collect instruction coverage.

use std::collections::{BTreeMap, BTreeSet};
use std::fmt::Write as _;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::rc::Rc;

use crate::compare::{compare, BarrierMap, ParamStats};
use crate::interp::{Agent, Coverage};
use crate::kernel::{run_conv, run_pack, Epi, Packed, Shape};
use crate::spirv::{sha256, Module};

pub const VARIANTS: [(&str, &str, &str); 3] = [
    ("vAmd", "conv2d_wmma_t32x64k32g21s32f32a_half.spv", "e2ff8ea4a448ab6b492bb44c37a8dd6e4db337a35fd631be34b683f5372d31af"),
    ("vAmdU", "conv2d_wmma_t32x64k32g21s32f32au_half.spv", "8e374b2e891145686054cd6f5eaba0b2a3c9c79ae194845673e3962b8c68221d"),
    ("vXe2", "conv2d_wmma_t32x64k16g42s16m8flf32au_half.spv", "cb478b605b3982d88a41c759fa36f17bf66fe7a608f28fe2f01349ef3a4a53a9"),
];
pub const PACK: (&str, &str, &str) =
    ("pack", "pack_conv2d_wmma_weight_half.spv", "1f4d5c4d6bcaa329388283fe4bb8f18e28f7ede9e95fc62539cdee8c0dd7ec55");

/// Local size used for the pack dispatch (any size works: the shader only uses
/// gl_GlobalInvocationID; this one leaves padding invocations in both dimensions).
pub const PACK_LOCAL: [u32; 2] = [8, 4];

pub fn repo_root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).parent().unwrap().to_path_buf()
}

/// Read a shipped module and check its sha256 against `ref/a6ac00794b/build/README.md`.
pub fn load_module(file: &str, sha: &str) -> Result<(Module, Vec<u8>), String> {
    let p = repo_root().join("ref/a6ac00794b/build").join(file);
    let bytes = std::fs::read(&p).map_err(|e| format!("{}: {e}", p.display()))?;
    let h = sha256(&bytes);
    if h != sha {
        return Err(format!("{file}: sha256 {h}, expected {sha}"));
    }
    let readme = std::fs::read_to_string(repo_root().join("ref/a6ac00794b/build/README.md")).map_err(|e| e.to_string())?;
    if !readme.contains(&format!("| {file} | {sha} |")) {
        return Err(format!("{file}: hash not listed in the README"));
    }
    Ok((Module::parse(&bytes)?, bytes))
}

#[derive(Clone, Debug)]
pub struct Case {
    pub name: String,
    pub variant: String,
    pub shape: Shape,
    pub max_y: u32,
    pub epi: Epi,
    /// explicit work groups; empty = automatic choice
    pub wgs: Vec<[u32; 3]>,
    pub note: String,
}

/// Shape set file: `name variant <14 shape fields> maxY act actop res scale resop [x,y,z ...] [# note]`.
pub fn parse_cases(text: &str) -> Result<Vec<Case>, String> {
    let mut out = Vec::new();
    for (n, raw) in text.lines().enumerate() {
        let (line, note) = match raw.find('#') {
            Some(i) => (&raw[..i], raw[i + 1..].trim()),
            None => (raw, ""),
        };
        let t: Vec<&str> = line.split_whitespace().collect();
        if t.is_empty() {
            continue;
        }
        if t.len() < 22 {
            return Err(format!("shape set line {}: {} fields", n + 1, t.len()));
        }
        let num = |s: &str| s.parse::<u32>().map_err(|e| format!("line {}: {s}: {e}", n + 1));
        let f: Vec<u32> = t[2..16].iter().map(|s| num(s)).collect::<Result<_, _>>()?;
        let e: Vec<u32> = t[17..22].iter().map(|s| num(s)).collect::<Result<_, _>>()?;
        let mut wgs = Vec::new();
        for w in &t[22..] {
            let xs: Vec<u32> = w.split(',').map(num).collect::<Result<_, _>>()?;
            wgs.push([xs[0], xs[1], xs[2]]);
        }
        out.push(Case {
            name: t[0].into(),
            variant: t[1].into(),
            shape: Shape::from_fields(&f),
            max_y: num(t[16])?,
            epi: Epi { has_act: e[0] != 0, act_op: e[1], has_res: e[2] != 0, has_scale: e[3] != 0, res_op: e[4] },
            wgs,
            note: note.into(),
        });
    }
    Ok(out)
}

pub struct Meta {
    pub wg: u32,
    pub sg: u32,
    pub tile_n: u32,
    pub n4: u64,
    pub p: u64,
    pub nk: u64,
    pub m: u64,
    pub mtiles: u64,
    pub grid: [u64; 3],
}

fn num_field(line: &str, key: &str) -> Result<u64, String> {
    let pat = format!("\"{key}\":");
    let i = line.find(&pat).ok_or_else(|| format!("no {key} in {line}"))? + pat.len();
    let j = line[i..].find(|c: char| !c.is_ascii_digit()).unwrap_or(line.len() - i);
    line[i..i + j].parse().map_err(|e| format!("{key}: {e}"))
}

pub struct Lean {
    pub exe: PathBuf,
}

impl Lean {
    fn run(&self, args: &[String]) -> Result<Vec<String>, String> {
        let o = Command::new(&self.exe).args(args).output().map_err(|e| format!("{}: {e}", self.exe.display()))?;
        if !o.status.success() {
            return Err(format!("tvgen {args:?}: {}", String::from_utf8_lossy(&o.stderr)));
        }
        Ok(String::from_utf8_lossy(&o.stdout).lines().map(|s| s.to_string()).collect())
    }
    fn shape_args(c: &Case) -> Vec<String> {
        let mut a = vec![c.variant.clone()];
        a.extend(c.shape.fields().iter().map(|x| x.to_string()));
        a
    }
    pub fn meta(&self, c: &Case) -> Result<Meta, String> {
        let mut a = vec!["meta".to_string()];
        a.extend(Self::shape_args(c));
        a.push(c.max_y.to_string());
        let l = self.run(&a)?.pop().ok_or("empty meta")?;
        let gi = l.find("\"grid\":[").ok_or("no grid")? + 8;
        let g: Vec<u64> = l[gi..l[gi..].find(']').unwrap() + gi].split(',').map(|x| x.parse().unwrap()).collect();
        Ok(Meta {
            wg: num_field(&l, "wg")? as u32,
            sg: num_field(&l, "sg")? as u32,
            tile_n: num_field(&l, "tileN")? as u32,
            n4: num_field(&l, "n4")?,
            p: num_field(&l, "P")?,
            nk: num_field(&l, "nk")?,
            m: num_field(&l, "M")?,
            mtiles: num_field(&l, "mtiles")?,
            grid: [g[0], g[1], g[2]],
        })
    }
    pub fn conv(&self, c: &Case, wg: [u32; 3]) -> Result<Vec<String>, String> {
        let mut a = vec!["conv".to_string()];
        a.extend(Self::shape_args(c));
        a.push(c.max_y.to_string());
        a.extend(wg.iter().map(|x| x.to_string()));
        let e = c.epi;
        a.extend([e.has_act as u32, e.act_op, e.has_res as u32, e.has_scale as u32, e.res_op].iter().map(|x| x.to_string()));
        self.run(&a)
    }
    /// `Variant.events nk` of `Races.lean` for a work group (empty if it returns early).
    pub fn races(&self, c: &Case, wg: [u32; 3]) -> Result<Vec<String>, String> {
        let mut a = vec!["races".to_string()];
        a.extend(Self::shape_args(c));
        a.push(c.max_y.to_string());
        a.extend(wg.iter().map(|x| x.to_string()));
        self.run(&a)
    }
    /// Checks of the glue definitions themselves (`Events.lean`, `defsCheck`).
    pub fn defs(&self, variant: &str) -> Result<Vec<String>, String> {
        self.run(&["defs".to_string(), variant.to_string()])
    }
    pub fn pack(&self, c: &Case, x0: u64, x1: u64) -> Result<Vec<String>, String> {
        let mut a = vec!["pack".to_string()];
        a.extend(Self::shape_args(c));
        a.extend([x0, x1, PACK_LOCAL[1] as u64].iter().map(|x| x.to_string()));
        self.run(&a)
    }
}

/// Work groups to interpret for a case: the first, the last tile, the last channel tile,
/// a middle one, and one past the last tile if the padded grid has one (early return).
pub fn pick_wgs(meta: &Meta) -> Vec<[u32; 3]> {
    let [nx, ny, nz] = meta.grid;
    let t2g = |t: u64, x: u64| [x as u32, (t % ny) as u32, (t / ny) as u32];
    let mut v = vec![[0, 0, 0], t2g(meta.mtiles - 1, nx - 1), t2g(0, nx - 1), t2g(meta.mtiles / 2, nx / 2)];
    if ny * nz > meta.mtiles {
        v.push([0, (ny - 1) as u32, (nz - 1) as u32]);
    }
    let mut seen = BTreeSet::new();
    v.retain(|w| seen.insert(*w));
    v
}

/// Result of comparing the interpreted shared-memory accesses of a work group with
/// `Variant.events nk` of `Races.lean`, both as sets of (interval, agent, uvec4, write).
pub struct RaceDiff {
    pub spv: usize,
    pub lean: usize,
    pub only_spv: Vec<String>,
    pub only_lean: Vec<String>,
    /// reads of drain's final interval the model has and the shader does not (guard of G:422)
    pub guard_extra: usize,
}

fn parse_num(l: &str, key: &str) -> Option<u64> {
    let pat = format!("\"{key}\":");
    let i = l.find(&pat)? + pat.len();
    let j = l[i..].find(|c: char| !c.is_ascii_digit()).unwrap_or(l.len() - i);
    l[i..i + j].parse().ok()
}

/// `drain_iv`: the interval of drain's reads (num_k_steps + 2). The model drops the output
/// guard m < M && n4 < N4 (`Races.lean`, `drainEvs`), so it may have extra reads there; no other
/// difference is allowed in either direction.
pub fn compare_races(spv: &BTreeSet<(u32, Agent, u32, bool)>, lean: &[String], drain_iv: u32) -> RaceDiff {
    let key = |iv: u32, a: &str, addr: u32, w: bool| format!("iv {iv} agent {a} uvec4 {addr} {}", if w { "write" } else { "read" });
    let a: BTreeSet<String> = spv
        .iter()
        .map(|(iv, ag, addr, w)| {
            let a = match ag {
                Agent::Inv(l) => format!("i{l}"),
                Agent::Coop(sg, _) => format!("s{sg}"),
            };
            key(*iv, &a, *addr, *w)
        })
        .collect();
    let b: BTreeSet<String> = lean
        .iter()
        .filter_map(|l| {
            let ag = crate::compare::field(l, "ag")?;
            Some(key(parse_num(l, "iv")? as u32, ag, parse_num(l, "addr")? as u32, parse_num(l, "w")? == 1))
        })
        .collect();
    let only_spv: Vec<String> = a.difference(&b).cloned().collect();
    let mut only_lean: Vec<String> = Vec::new();
    let mut guard_extra = 0;
    for l in b.difference(&a) {
        if l.starts_with(&format!("iv {drain_iv} agent i")) && l.ends_with("read") {
            guard_extra += 1;
        } else {
            only_lean.push(l.clone());
        }
    }
    RaceDiff { spv: a.len(), lean: b.len(), only_spv, only_lean, guard_extra }
}

pub struct ModuleCov {
    pub name: String,
    pub module: Module,
    pub cov: Coverage,
}

pub struct Report {
    pub text: String,
    pub failures: usize,
    pub covs: Vec<ModuleCov>,
    pub barrier_maps: BTreeMap<String, BarrierMap>,
}

/// Lines of a diff for the report (at most `n` per side).
fn diff_lines(d: &crate::compare::Diff, n: usize) -> String {
    let mut s = String::new();
    for l in d.only_spv.iter().take(n) {
        let _ = writeln!(s, "      spv  only: {l}");
    }
    for l in d.only_lean.iter().take(n) {
        let _ = writeln!(s, "      lean only: {l}");
    }
    s
}

pub fn run_cases(cases: &[Case], lean: &Lean, out_dir: Option<&Path>, quiet: bool) -> Result<Report, String> {
    let mut mods: BTreeMap<String, ModuleCov> = BTreeMap::new();
    for (name, file, sha) in VARIANTS.iter().chain(std::iter::once(&PACK)) {
        let (m, _) = load_module(file, sha)?;
        let n = m.insts.len();
        mods.insert(name.to_string(), ModuleCov { name: format!("{name} ({file})"), module: m, cov: Coverage::new(n) });
    }
    let mut text = String::new();
    let mut failures = 0;
    let variants_used: BTreeSet<&str> = cases.iter().map(|c| c.variant.as_str()).collect();
    for v in &variants_used {
        let l = lean.defs(v)?;
        let ok = l.len() == 1 && l[0] == "{\"defs\":\"ok\"}";
        let _ = writeln!(text, "definition checks (Events.lean defsCheck) {v}: {}", if ok { "ok".to_string() } else { "FAILED".to_string() });
        if !ok {
            failures += 1;
            for x in l.iter().take(20) {
                let _ = writeln!(text, "    {x}");
            }
        }
    }
    let mut bmaps: BTreeMap<String, BarrierMap> = BTreeMap::new();
    let mut total_events = 0usize;
    let mut params_total = ParamStats::default();
    for c in cases {
        let mut expected_seen = 0usize;
        let meta = lean.meta(c)?;
        let _ = writeln!(
            text,
            "case {} [{}] shape {:?} maxY {} epi {:?}\n  N4 {} packed_k4 {} num_k_steps {} M {} m_tiles {} grid {:?}  {}",
            c.name, c.variant, c.shape.fields(), c.max_y, c.epi, meta.n4, meta.p, meta.nk, meta.m, meta.mtiles, meta.grid, c.note
        );
        let wgs = if c.wgs.is_empty() { pick_wgs(&meta) } else { c.wgs.clone() };
        // pack: the full padded grid when small, else the channel-texel columns the work groups read
        let lx = PACK_LOCAL[0] as u64;
        let ly = PACK_LOCAL[1] as u64;
        let x_full = meta.n4.div_ceil(lx) * lx;
        let y_end = meta.p.div_ceil(ly) * ly;
        let ranges: BTreeSet<(u64, u64)> = if x_full * y_end <= 1 << 16 {
            [(0, x_full)].into_iter().collect()
        } else {
            let t = meta.tile_n as u64 / 4;
            wgs.iter().map(|w| ((w[0] as u64 * t).min(meta.n4 - 1), (w[0] as u64 * t + t).min(meta.n4))).collect()
        };
        let mut packed = Packed::new();
        for (x0, x1) in &ranges {
            let pm = &mods["pack"].module;
            let r = run_pack(pm, &c.shape, meta.p as u32, *x0 as u32, *x1 as u32, y_end as u32, PACK_LOCAL)
                .map_err(|e| format!("case {}: pack: {e}", c.name))?;
            let l = lean.pack(c, *x0, *x1)?;
            if let Ok(dir) = std::env::var("TV_DUMP") {
                let _ = std::fs::write(format!("{dir}/pack-{}.spv.txt", c.name), r.events.join("\n"));
            }
            let d = compare(&r.events, &l);
            total_events += r.events.len() - d.params.uses;
            params_total.add(&d.params);
            let ok = d.ok() && r.diags.is_empty();
            let _ = writeln!(
                text,
                "  pack x in [{x0},{x1}) y < {y_end}{}: {} events, {}{}",
                if ranges.len() == 1 && *x0 == 0 && *x1 == x_full { " (full grid)" } else { " (columns read)" },
                r.events.len() - d.params.uses,
                if d.ok() { "match" } else { "MISMATCH" },
                if r.diags.is_empty() { String::new() } else { format!(", diagnostics: {:?}", r.diags) }
            );
            text += &param_lines(&d.params);
            if !ok {
                failures += 1;
                text += &diff_lines(&d, 10);
            }
            mods.get_mut("pack").unwrap().cov.merge(&r.cov);
            for (k, v) in r.packed {
                packed.insert(k, v);
            }
        }
        let packed = Rc::new(packed);
        let packed_len = meta.p * meta.n4 * 4;
        for wg in wgs {
            let m = &mods[&c.variant].module;
            let grid = [meta.grid[0] as u32, meta.grid[1] as u32, meta.grid[2] as u32];
            let r = run_conv(m, &c.shape, &c.epi, meta.wg, meta.sg, wg, grid, packed.clone(), packed_len)
                .map_err(|e| format!("case {} wg {wg:?}: {e}", c.name))?;
            let l = lean.conv(c, wg)?;
            if let Ok(dir) = std::env::var("TV_DUMP") {
                let _ = std::fs::write(format!("{dir}/conv-{}-{}.{}.{}.spv.txt", c.name, wg[0], wg[1], wg[2]), r.events.join("\n"));
                let _ = std::fs::write(format!("{dir}/conv-{}-{}.{}.{}.lean.txt", c.name, wg[0], wg[1], wg[2]), l.join("\n"));
            }
            let bm = bmaps.entry(c.variant.clone()).or_default();
            bm.learn(&r.events, &l);
            let renamed = bm.rename(&r.events);
            let d = compare(&renamed, &l);
            total_events += r.events.len() - d.params.uses;
            params_total.add(&d.params);
            // shapes outside the host checks: out-of-bounds fetches of t_in are the expected outcome
            let expect_oob = c.note.contains("expect: out-of-bounds");
            let (expected, unexpected): (Vec<&String>, Vec<&String>) =
                r.diags.iter().partition(|m| expect_oob && m.starts_with("out-of-bounds fetch of t_in "));
            if expect_oob {
                expected_seen += expected.len();
            }
            let ok = d.ok() && unexpected.is_empty();
            let kinds = kind_counts(&r.events);
            let _ = writeln!(
                text,
                "  wg {:?}: {} events in {} intervals {}, {}{}",
                wg,
                r.events.len() - d.params.uses,
                d.intervals,
                kinds,
                if d.ok() { "match" } else { "MISMATCH" },
                if unexpected.is_empty() { String::new() } else { format!(", diagnostics: {unexpected:?}") }
            );
            text += &param_lines(&d.params);
            if !expected.is_empty() {
                let _ = writeln!(text, "    expected: {} out-of-bounds fetches of t_in, first {}", expected.len(), expected[0]);
            }
            if !ok {
                failures += 1;
                text += &diff_lines(&d, 10);
                if let Some(dir) = out_dir {
                    let mut s = String::new();
                    for l in &d.only_spv {
                        s += &format!("spv  {l}\n");
                    }
                    for l in &d.only_lean {
                        s += &format!("lean {l}\n");
                    }
                    let _ = std::fs::write(dir.join(format!("diff-{}-{}-{}-{}.txt", c.name, wg[0], wg[1], wg[2])), s);
                }
            }
            // the shared-memory footprints `races` quantifies over (Variant.events nk)
            let lr = lean.races(c, wg)?;
            let rd = compare_races(&r.shared, &lr, meta.nk as u32 + 2);
            let rok = rd.only_spv.is_empty() && rd.only_lean.is_empty();
            let _ = writeln!(
                text,
                "    races footprint: {} interpreted shared accesses, {} in Variant.events ({} guard-dropped drain reads only in the model), {}",
                rd.spv,
                rd.lean,
                rd.guard_extra,
                if rok { "match" } else { "MISMATCH" }
            );
            if !rok {
                failures += 1;
                for l in rd.only_spv.iter().take(10) {
                    let _ = writeln!(text, "      spv  only: {l}");
                }
                for l in rd.only_lean.iter().take(10) {
                    let _ = writeln!(text, "      lean only: {l}");
                }
            }
            mods.get_mut(&c.variant).unwrap().cov.merge(&r.cov);
        }
        if expect_oob_case(c) && expected_seen == 0 {
            failures += 1;
            let _ = writeln!(text, "  expected out-of-bounds fetches of t_in, saw none");
        }
        if !quiet {
            eprint!("{}", text.lines().filter(|l| l.contains("case ")).last().map(|l| format!("{l}\n")).unwrap_or_default());
        }
    }
    for (v, bm) in &bmaps {
        match bm.check() {
            Ok(f) => {
                let _ = writeln!(text, "barrier pairing {v}: {}", f.iter().map(|(a, b)| format!("{a}={b}")).collect::<Vec<_>>().join(" "));
            }
            Err(e) => {
                failures += 1;
                let _ = writeln!(text, "barrier pairing {v}: NOT A BIJECTION: {e}");
            }
        }
    }
    let _ = writeln!(
        text,
        "parameter reads (Input, Uniform, PushConstant: read-only; model reads matched by a SPIR-V load: {}):\n  hoisted param reads: {} (model read with no load in its interval, served by a SPIR-V use there of a value loaded earlier)\n  reloaded param reads: {} (SPIR-V loads beyond the first of a field and value in an interval)\n  SPIR-V parameter uses logged: {}; (agent, interval) pairs using a derived value of a field the model does not read there: {} (reported, not failures)",
        params_total.matched,
        params_total.n_hoisted(),
        params_total.n_reloaded(),
        params_total.uses,
        params_total.n_unread()
    );
    for (k, n) in &params_total.hoisted {
        let _ = writeln!(text, "    hoisted {k} x{n}");
    }
    for (k, n) in &params_total.reloaded {
        let _ = writeln!(text, "    reloaded {k} x{n}");
    }
    for (k, n) in &params_total.unread {
        let _ = writeln!(text, "    used without a model read {k} x{n}");
    }
    let _ = writeln!(text, "total events compared: {total_events}; failures: {failures}");
    Ok(Report { text, failures, covs: mods.into_values().collect(), barrier_maps: bmaps })
}

/// The parameter-read categories of one comparison (`compare::compare_params`) as report lines.
fn param_lines(p: &ParamStats) -> String {
    let mut s = format!(
        "    param reads: matched {}, hoisted {}, reloaded {}; SPIR-V parameter uses logged {}, in intervals without a model read {}\n",
        p.matched,
        p.n_hoisted(),
        p.n_reloaded(),
        p.uses,
        p.n_unread()
    );
    if p.n_hoisted() > 0 {
        s += &format!("      hoisted: {}\n", ParamStats::list(&p.hoisted));
    }
    if p.n_reloaded() > 0 {
        s += &format!("      reloaded: {}\n", ParamStats::list(&p.reloaded));
    }
    if p.n_unread() > 0 {
        s += &format!("      used without a model read: {}\n", ParamStats::list(&p.unread));
    }
    s
}

fn expect_oob_case(c: &Case) -> bool {
    c.note.contains("expect: out-of-bounds")
}

fn kind_counts(evs: &[String]) -> String {
    let mut m: BTreeMap<String, usize> = BTreeMap::new();
    for e in evs {
        if let Some(k) = crate::compare::field(e, "k") {
            if k == "puse" {
                continue; // parameter uses are logged separately, not compared as events
            }
            let k = match (k, crate::compare::field(e, "img").or(crate::compare::field(e, "buf"))) {
                ("fetch" | "bufld", Some(n)) => format!("{k}:{n}"),
                _ => k.to_string(),
            };
            *m.entry(k).or_default() += 1;
        }
    }
    format!("({})", m.iter().map(|(k, n)| format!("{k} {n}")).collect::<Vec<_>>().join(", "))
}

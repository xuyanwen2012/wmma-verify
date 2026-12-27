//! Item 3: for every vAmd / vAmdU case of `tv/shapes.txt`, run tv's SPIR-V interpreter and the
//! ISA interpreter on the same work groups (tv's choice) and the same pack columns, and compare
//! the event logs with `compare.rs`. tv's log is used as tv produces it.

use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::fmt::Write as _;
use std::rc::Rc;

use crate::compare::*;
use crate::machine::*;
use crate::run::*;
use crate::setup::*;

/// coopMatMulAdd for tv's numeric pass: item 4's fitted 780M model, as the ISA interpreter's
/// WMMA uses it (exec.rs), K = 16.
pub struct FittedMma;

thread_local! {
    static MODEL: probes::model::Model = probes::fitted::rdna3();
}

impl tv::num::MmaModel for FittedMma {
    fn eval(&self, a: &[u16], b: &[u16], c: u32) -> u32 {
        assert_eq!(a.len(), 16, "coopMatMulAdd with K other than 16");
        MODEL.with(|m| m.eval(a, b, c, probes::model::F32, 16))
    }
}

pub struct CaseRun {
    pub name: String,
    pub isa: String,
    pub text: String,
    pub cmp: Cmp,
    pub layout: Option<Layout>,
    /// SPIR-V-side facts for the static checks: `isa key value..` lines (compare::tv_facts)
    pub facts: BTreeSet<String>,
}

/// Everything one case needs, kept for the perturbation runs.
/// A perturbation of tv's log of one conv work group (item 9 / 6): returns what it changed, or
/// None when the work group's log has nothing to perturb (the next work group is tried).
pub type Perturb = dyn Fn(&mut Vec<TvEv>) -> Option<String> + Send + Sync;

pub struct Ctx {
    pub cat: Catalog,
    pub lean: tv::check::Lean,
    pub cases: Vec<tv::check::Case>,
    pub pack_mod: tv::spirv::Module,
    pub mods: HashMap<String, tv::spirv::Module>,
}

impl Ctx {
    pub fn new() -> R<Ctx> {
        let cat = Catalog::load(&results_dir())?;
        let root = tv::check::repo_root();
        let cases = tv::check::parse_cases(&std::fs::read_to_string(root.join("tv/shapes.txt")).map_err(|e| e.to_string())?)?;
        let lean = tv::check::Lean { exe: root.join("lean/.lake/build/bin/tvgen") };
        let (pf, pfile, psha) = tv::check::PACK;
        let _ = pf;
        let (pack_mod, _) = tv::check::load_module(pfile, psha)?;
        let mut mods = HashMap::new();
        for (n, f, sha) in tv::check::VARIANTS {
            mods.insert(n.to_string(), tv::check::load_module(f, sha)?.0);
        }
        Ok(Ctx { cat, lean, cases, pack_mod, mods })
    }
    pub fn amd_cases(&self) -> Vec<tv::check::Case> {
        self.cases.iter().filter(|c| c.variant == "vAmd" || c.variant == "vAmdU").cloned().collect()
    }
    /// Item 4's kmatch shapes as tv cases (named kNN as in the dump; epilogue off as in probes),
    /// one per distinct conv ISA that no tv case compiled to: tv's SPIR-V log of these runs gives
    /// the barrier pairing of every ISA and extends the comparison to them.
    pub fn kmatch_cases(&self) -> R<Vec<tv::check::Case>> {
        let mut seen: BTreeSet<String> = BTreeSet::new();
        for c in self.amd_cases() {
            seen.insert(self.cat.case(&c.name)?.isa.clone());
        }
        let mut out = Vec::new();
        for (i, k) in probes::cases::kmatch_cases(true).iter().enumerate() {
            let name = format!("k{i:02}");
            let isa = self.cat.case(&name)?.isa.clone();
            if !seen.insert(isa) {
                continue;
            }
            // reduced shape with the same spec constants (C_in, K_h, K_w, dilation, variant),
            // stride and padding: two output rows and columns, C_out 4 (1 when K > 10000), so
            // that every input and weight element gets a distinct f16 index code
            let s = &k.s;
            let span = |kk: usize, d: usize, p: usize, st: usize| (d * (kk - 1) + 1 + st).saturating_sub(2 * p).max(1);
            let (ih, iw) = (span(s.kh, s.dil.0, s.pad.0, s.stride.0), span(s.kw, s.dil.1, s.pad.1, s.stride.1));
            let r = probes::conv::Shape { h: ih, w: iw, cout: if s.k() > 10000 { 1 } else { 4 }, ..*s };
            if !r.valid() {
                return Err(format!("{name}: reduced shape {r:?} invalid"));
            }
            let s = &r;
            let f = [
                s.w as u32, s.h as u32, s.cin as u32, s.w_out() as u32, s.h_out() as u32, s.cout as u32, s.kh as u32, s.kw as u32,
                s.stride.1 as u32, s.stride.0 as u32, s.pad.1 as u32, s.pad.0 as u32, s.dil.1 as u32, s.dil.0 as u32,
            ];
            out.push(tv::check::Case {
                name,
                variant: if k.v.tap_uniform { "vAmdU".into() } else { "vAmd".into() },
                shape: tv::kernel::Shape::from_fields(&f),
                max_y: 65535,
                epi: tv::kernel::Epi { has_act: false, act_op: 0, has_res: false, has_scale: false, res_op: 0 },
                wgs: Vec::new(),
                note: String::new(),
            });
        }
        Ok(out)
    }
}

fn tv_packed(p: &tv::kernel::Packed) -> usize {
    p.len()
}

/// Run one case on both sides and compare. `perturb` changes tv's log of the first conv work
/// group it applies to before the comparison (mutation tests of the comparison itself).
pub fn run_case(cx: &Ctx, c: &tv::check::Case, pairs: &mut BarPairs, perturb: Option<&Perturb>) -> R<CaseRun> {
    run_case_opts(cx, c, pairs, perturb, None)
}

/// `run_case`, and `pack_perturb` changes tv's log of the first pack range it applies to.
pub fn run_case_opts(cx: &Ctx, c: &tv::check::Case, pairs: &mut BarPairs, perturb: Option<&Perturb>, pack_perturb: Option<&Perturb>) -> R<CaseRun> {
    let mut text = String::new();
    let mut pack_perturbed = pack_perturb.is_none();
    let mut cmp = Cmp::default();
    let meta = cx.lean.meta(c)?;
    let s = c.shape;
    let ci = cx.cat.case(&c.name)?;
    let prog = cx.cat.prog(&ci.isa)?;
    let pk = cx.cat.case("pack-8x4")?;
    let pprog = cx.cat.prog(&pk.isa)?;
    let _ = writeln!(text, "case {} [{}] ISA {} (pack {}), shape {:?}, grid {:?}", c.name, c.variant, ci.isa, pk.isa, s.fields(), meta.grid);
    let wgs = if c.wgs.is_empty() { tv::check::pick_wgs(&meta) } else { c.wgs.clone() };
    // ------------------------------------------------------------ pack, tv's ranges
    let lx = tv::check::PACK_LOCAL[0] as u64;
    let ly = tv::check::PACK_LOCAL[1] as u64;
    if [pk.wg[0] as u64, pk.wg[1] as u64] != [lx, ly] {
        return Err("pack ISA local size differs from tv's PACK_LOCAL".into());
    }
    let x_full = meta.n4.div_ceil(lx) * lx;
    let y_end = meta.p.div_ceil(ly) * ly;
    let ranges: BTreeSet<(u64, u64)> = if x_full * y_end <= 1 << 16 {
        [(0, x_full)].into_iter().collect()
    } else {
        let t = meta.tile_n as u64 / 4;
        wgs.iter().map(|w| ((w[0] as u64 * t).min(meta.n4 - 1), (w[0] as u64 * t + t).min(meta.n4))).collect()
    };
    let mut env = LabelEnv::new(s.cin as u64, (s.kh * s.kw) as u64);
    let mut tv_packed_all = tv::kernel::Packed::new();
    let src_len = s.cout as u64 * s.cin as u64 * (s.kh * s.kw) as u64 * 2;
    let dst_len = meta.p * meta.n4 * 4 * 8;
    let mut kept_bytes: BTreeSet<u64> = BTreeSet::new();
    for &(x0, x1) in &ranges {
        let r = tv::kernel::run_pack_opts(&cx.pack_mod, &s, meta.p as u32, x0 as u32, x1 as u32, y_end as u32, tv::check::PACK_LOCAL, true)
            .map_err(|e| format!("case {}: tv pack: {e}", c.name))?;
        let mut tvev = parse_tv(&r.events)?;
        if !pack_perturbed {
            if let Some(d) = pack_perturb.unwrap()(&mut tvev) {
                let _ = writeln!(text, "  pack x in [{x0},{x1}): tv's log perturbed: {d}");
                pack_perturbed = true;
            }
        }
        let mut logc = Cmp::default();
        let tvev = well_formed(&mut logc, tvev, true);
        for (k, v) in r.packed {
            tv_packed_all.insert(k, v);
        }
        let mut isa_ev: Vec<(Agent, Event)> = Vec::new();
        let mut diags = Vec::new();
        for gx in x0 / lx..x1.div_ceil(lx) {
            for gy in 0..y_end / ly {
                let o = run_pack_wg(&pprog, pk, [s.cout, s.cin, s.kh, s.kw, meta.p as u32], [gx as u32, gy as u32], src_len, dst_len, &mut env, true)
                    .map_err(|e| format!("case {}: ISA pack wg ({gx},{gy}): {e}", c.name))?;
                diags.extend(o.diags);
                for e in o.events {
                    // a wave-level event (s_endpgm) belongs to every invocation of the wave
                    let lanes: Vec<u64> = match e.lane {
                        Some(l) => vec![l as u64],
                        None => (0..lx * ly).collect(),
                    };
                    for l in lanes {
                        let a = Agent::G((gx * lx + l % lx) as i64, (gy * ly + l / lx) as i64);
                        isa_ev.push((a, e.clone()));
                    }
                }
            }
        }
        let keep = |x: i64, y: i64| (x as u64) >= x0 && (x as u64) < x1 && (y as u64) < y_end;
        for (a, e) in &isa_ev {
            if let (Agent::G(x, y), Ev::BufSt { off, len, .. }) = (a, &e.ev) {
                if keep(*x, *y) {
                    kept_bytes.extend(*off..*off + *len as u64);
                }
            }
        }
        let label = |b: u16| env.coder.label_of(b);
        let mut pc = logc;
        pc.add(&compare_pack(&tvev, &isa_ev, &label, &keep));
        let n_tv = tvev.iter().filter(|e| e.k != "param" && e.k != "puse").count();
        let _ = writeln!(
            text,
            "  pack x in [{x0},{x1}) y < {y_end}: SPIR-V {n_tv} events (params not counted), ISA {} work groups, {}{}",
            (x1.div_ceil(lx) - x0 / lx) * (y_end / ly),
            if pc.nfail == 0 { "match" } else { "MISMATCH" },
            if diags.is_empty() && r.diags.is_empty() { String::new() } else { format!(", diags ISA {diags:?} SPIR-V {:?}", r.diags) }
        );
        if diags != r.diags {
            cmp.fail("pack diagnostics", format!("ISA {diags:?}, SPIR-V {:?}", r.diags));
        }
        show_fails(&mut text, &pc.fails);
        pc.prefix(&format!("pack x [{x0},{x1}): "));
        cmp.add(&pc);
    }
    // the packed buffer the conv reads: what the ISA pack wrote in tv's columns
    env.packed.retain(|k, _| kept_bytes.contains(k));
    // env.packed: one entry per 16-bit element; tv's Packed: one per f16vec4
    if env.packed.len() != 4 * tv_packed(&tv_packed_all) {
        cmp.fail("pack", format!("ISA pack wrote {} halves in tv's columns, tv {} f16vec4", env.packed.len(), tv_packed(&tv_packed_all)));
    }
    if !env.pack_twice.is_empty() {
        cmp.fail("pack", format!("ISA pack wrote bytes twice: {:?}", &env.pack_twice[..env.pack_twice.len().min(3)]));
    }
    // ------------------------------------------------------------ conv
    env.conv_mode = true;
    env.ubos.insert(6, [s.in_w, s.in_h, s.cin, 1]);
    env.ubos.insert(7, [s.wout, s.hout, s.cout, 1]);
    let d = ConvDims {
        in_w: s.in_w as u64,
        in_h: s.in_h as u64,
        cin: s.cin as u64,
        wout: s.wout as u64,
        hout: s.hout as u64,
        cout: s.cout as u64,
        n4: meta.n4,
        c4: s.c4(),
        packed_len: meta.p * meta.n4 * 4,
        bias_w: meta.n4,
    };
    if ci.wg[0] != meta.wg || ci.wave != 32 {
        return Err(format!("{}: ISA local size {:?} / wave {} vs tv wg {}", c.name, ci.wg, ci.wave, meta.wg));
    }
    let grid = [meta.grid[0] as u32, meta.grid[1] as u32, meta.grid[2] as u32];
    let tvp = Rc::new(tv_packed_all);
    // tv's symbolic runs of every work group first: their parameter reads give the inlined
    // push constants
    let mut tvruns = Vec::new();
    for &wg in &wgs {
        let r = tv::kernel::run_conv_opts(&cx.mods[&c.variant], &s, &c.epi, meta.wg, meta.sg, wg, grid, tvp.clone(), meta.p * meta.n4 * 4, true, None)
            .map_err(|e| format!("case {} wg {wg:?}: tv: {e}", c.name))?;
        tvruns.push(r);
    }
    // tv's push values (kernel.rs run_conv): stride_h, stride_w, padding_h, padding_w,
    // activation_a, activation_b, residual_alpha (dword i = member i). RADV passes the dwords
    // its final NIR loads, in dword order, as user SGPRs (Mesa 26.1.1 radv_shader_info.c
    // gather_push_constant_info, radv_shader_args.c allocate_inline_push_consts): the members
    // the specialized SPIR-V reads, which tv's log of this case's work groups gives. Their
    // number must be the ISA's count of inlined push SGPRs.
    let all = [s.sh, s.sw, s.ph, s.pw, 0.5f32.to_bits(), 6.0f32.to_bits(), 0.25f32.to_bits()];
    let pnames = ["stride_h", "stride_w", "padding_h", "padding_w", "activation_a", "activation_b", "residual_alpha"];
    let mut used: BTreeSet<usize> = BTreeSet::new();
    for r in &tvruns {
        for e in parse_tv(&r.events)?.iter().filter(|e| e.k == "param") {
            if let Some(i) = pnames.iter().position(|n| Some(*n) == e.j.str("src")) {
                used.insert(i);
            }
        }
    }
    let push: Vec<u32> = used.iter().map(|i| all[*i]).collect();
    if push.len() as u32 + 10 != ci.sgprs {
        return Err(format!("case {}: tv's log reads push members {used:?}, the ISA takes {} inlined push dwords", c.name, ci.sgprs as i64 - 10));
    }
    let _ = writeln!(text, "  inlined push dwords (members tv's log reads): {}", used.iter().map(|i| pnames[*i]).collect::<Vec<_>>().join(" "));
    let names: HashMap<u32, String> = conv_bindings(&d).into_iter().map(|b| (b.binding, b.name)).collect();
    let elem: HashMap<String, i64> = [("t_weight_packed".to_string(), 8i64)].into_iter().collect();
    let mut layout: Option<Layout> = None;
    let mut perturbed = perturb.is_none();
    let mut first_wg = true;
    let mut facts: BTreeSet<String> = BTreeSet::new();
    // the inlined push dwords, in SGPR order: the push-constant member each one holds
    facts.insert(format!("{} push {}", ci.isa, used.iter().map(|i| i.to_string()).collect::<Vec<_>>().join(" ")).trim_end().to_string());
    let expect_oob = c.note.contains("expect: out-of-bounds");
    for (wg, mut r) in wgs.into_iter().zip(tvruns) {
        let o = run_conv_wg(&prog, ci, &d, &push, grid, wg, &mut env, true).map_err(|e| format!("case {} wg {wg:?}: ISA: {e}", c.name))?;
        // tv's numeric pass of the same work group (rule N), with the ISA run's index codes
        // as the input values; its `num` fields are merged into the symbolic log
        let nnum = {
            let mut code = |l: &str| env.coder.code(l).map(|x| x.0);
            let rn = tv::kernel::run_conv_opts(&cx.mods[&c.variant], &s, &c.epi, meta.wg, meta.sg, wg, grid, tvp.clone(), meta.p * meta.n4 * 4, false, Some((&mut code, &FittedMma)))
                .map_err(|e| format!("case {} wg {wg:?}: tv numeric pass: {e}", c.name))?;
            tv::kernel::merge_num(&mut r.events, &rn.events).map_err(|e| format!("case {} wg {wg:?}: {e}", c.name))?
        };
        let mut tvev = parse_tv(&r.events)?;
        if !perturbed {
            if let Some(d) = perturb.unwrap()(&mut tvev) {
                let _ = writeln!(text, "  wg {wg:?}: tv's log perturbed: {d}");
                perturbed = true;
            }
        }
        let mut wc = Cmp::default();
        let tvev = well_formed(&mut wc, tvev, false);
        // diagnostics: the same set of messages (out-of-bounds fetches, expected only in unoh3)
        let td: BTreeSet<&String> = r.diags.iter().collect();
        let id: BTreeSet<&String> = o.diags.iter().collect();
        if td != id {
            wc.fail("diagnostics", format!("SPIR-V {:?}, ISA {:?}", td.iter().take(3).collect::<Vec<_>>(), id.iter().take(3).collect::<Vec<_>>()));
        }
        if !id.is_empty() && !(expect_oob && id.iter().all(|m| m.starts_with("out-of-bounds fetch of t_in "))) {
            wc.fail("diagnostics", format!("unexpected: {:?}", id.iter().take(3).collect::<Vec<_>>()));
        }
        // a work group without any LDS access on either side (early return) has no layout to
        // derive; the footprint comparison below still runs (and fails on any access)
        let no_lds = !tvev.iter().any(|e| matches!(e.k.as_str(), "shst" | "shld" | "cmst" | "cmld"))
            && !o.events.iter().any(|e| matches!(e.ev, Ev::LdsRd { .. } | Ev::LdsWr { .. }));
        let (lay, npairs) = if no_lds {
            (layout.unwrap_or(Layout { base: 0, stride: 16 }), 0)
        } else {
            match derive_layout(&tvev, &o.events, 32) {
                Ok(x) => x,
                Err(e) => {
                    wc.fail("LDS layout", e);
                    (Layout { base: 0, stride: 16 }, 0)
                }
            }
        };
        match layout {
            _ if no_lds => {}
            None => layout = Some(lay),
            Some(l) if l != lay => wc.fail("LDS layout", format!("wg {wg:?}: {lay:?}, other work groups {l:?}")),
            _ => {}
        }
        let label = |b: u16| env.coder.label_of(b);
        let ctx = ConvCtx { wave: 32, layout: lay, names: &names, label: &label, elem: &elem, isa: &ci.isa };
        let cc = compare_conv(&ctx, &tvev, &o.events, pairs, &prog);
        match tv_facts(&tvev, lay, 32) {
            Ok(f) => facts.extend(f.into_iter().map(|l| format!("{} {l}", ci.isa))),
            Err(e) => wc.fail("facts", e),
        }
        wc.add(&cc);
        let ivs: BTreeSet<u32> = o.events.iter().map(|e| e.iv).collect();
        let ntv = tvev.iter().filter(|e| e.k != "param" && e.k != "puse").count();
        let _ = writeln!(
            text,
            "  wg {wg:?}: SPIR-V {ntv} events (params not counted; {nnum} with numeric values), ISA {} events in {} intervals, {} instructions, LDS layout base {} stride {} ({} write pairs), denormal f32/f16 results {}/{}{}, {}",
            o.events.len(),
            ivs.len(),
            o.stats.insts,
            lay.base,
            lay.stride,
            npairs,
            o.stats.denorm_f32,
            o.stats.denorm_f16,
            if id.is_empty() { String::new() } else { format!(", {} out-of-bounds fetch diagnostics (= SPIR-V)", id.len()) },
            if wc.nfail == 0 { "match" } else { "MISMATCH" }
        );
        let mut comp: Vec<String> = cc.compared.iter().map(|(k, v)| format!("{k} {v}")).collect();
        comp.sort();
        let _ = writeln!(text, "    compared: {}", comp.join(", "));
        if !cc.admitted.is_empty() {
            let _ = writeln!(text, "    admitted: {}", cc.admitted.iter().map(|(k, v)| format!("{k}: {v}")).collect::<Vec<_>>().join(", "));
        }
        if first_wg {
            first_wg = false;
            let _ = writeln!(text, "    params (rule P): {}", params_report(&tvev, &o.events, &names));
        }
        show_fails(&mut text, &wc.fails);
        wc.prefix(&format!("wg {wg:?}: "));
        cmp.add(&wc);
    }
    let _ = writeln!(text, "  labels coded: {}", env.coder.count());
    if !perturbed || !pack_perturbed {
        return Err(format!("case {}: the perturbation applies to no work group", c.name));
    }
    Ok(CaseRun { name: c.name.clone(), isa: ci.isa.clone(), text, cmp, layout, facts })
}

/// The first SHOW failures of a work group in the report; the complete list goes to the
/// differences file (`write_differences`).
const SHOW: usize = 10;

fn show_fails(text: &mut String, fails: &[String]) {
    for f in fails.iter().take(SHOW) {
        let _ = writeln!(text, "    {f}");
    }
    if fails.len() > SHOW {
        let _ = writeln!(text, "    ... {} more (complete list in the differences file)", fails.len() - SHOW);
    }
}

/// Every failure, one per line (a difference of one event or one byte range per line), to
/// `path`; gzip-compressed (`path.gz`) above 1 MB. Returns the file written.
pub fn write_differences(path: &std::path::Path, header: &str, fails: &[String]) -> R<std::path::PathBuf> {
    let mut t = String::from(header);
    let _ = writeln!(t, "# {} differences", fails.len());
    for f in fails {
        t += f;
        t.push('\n');
    }
    let gz = path.with_extension("txt.gz");
    let _ = std::fs::remove_file(&gz);
    std::fs::write(path, &t).map_err(|e| e.to_string())?;
    if t.len() > 1 << 20 {
        let st = std::process::Command::new("gzip").arg("-9nf").arg(path).status().map_err(|e| format!("gzip: {e}"))?;
        if !st.success() {
            return Err(format!("gzip {}: {st}", path.display()));
        }
        return Ok(gz);
    }
    Ok(path.to_path_buf())
}

pub fn check(args: &[String]) -> R<()> {
    let cx = Ctx::new()?;
    let only: Option<&String> = args.iter().find(|a| !a.starts_with("--"));
    let kmatch = args.iter().any(|a| a == "--kmatch");
    let out = results_dir().join("tv-compare");
    let write = only.is_none();
    let mut pairs = BarPairs::default();
    let mut total = Cmp::default();
    let mut report = String::new();
    let mut layouts: BTreeMap<String, Layout> = BTreeMap::new();
    let mut allfacts: BTreeSet<String> = BTreeSet::new();
    let cases = if kmatch { cx.kmatch_cases()? } else { cx.amd_cases() };
    if kmatch {
        let _ = writeln!(report, "# item 9 / 3 (extension): interpreted 780M ISA vs tv's SPIR-V event log on reduced item-4 kmatch shapes (same spec constants, stride, padding; 2x2 output, C_out 4 or 1), one per distinct conv ISA not reached by tv/shapes.txt ({} cases)", cases.len());
    } else {
        let _ = writeln!(report, "# item 9 / 3: interpreted 780M ISA vs tv's SPIR-V event log, {} vAmd/vAmdU cases of tv/shapes.txt", cases.len());
    }
    let _ = writeln!(report, "# rules: isa/src/compare.rs header and docs/FINDINGS-item9.md");
    let todo: Vec<&tv::check::Case> = cases.iter().filter(|c| only.is_none_or(|o| o == &c.name)).collect();
    // cases are independent: one Ctx per worker thread, results in case order
    let next = std::sync::atomic::AtomicUsize::new(0);
    let results: std::sync::Mutex<BTreeMap<usize, R<(CaseRun, BarPairs)>>> = Default::default();
    let threads = crate::run::threads().min(todo.len().max(1));
    std::thread::scope(|sc| {
        for _ in 0..threads {
            sc.spawn(|| {
                let cx = match Ctx::new() {
                    Ok(c) => c,
                    Err(e) => {
                        results.lock().unwrap().insert(usize::MAX, Err(e));
                        return;
                    }
                };
                loop {
                    let k = next.fetch_add(1, std::sync::atomic::Ordering::SeqCst);
                    if k >= todo.len() {
                        break;
                    }
                    let t0 = std::time::Instant::now();
                    let mut p = BarPairs::default();
                    let r = run_case(&cx, todo[k], &mut p, None).map(|cr| (cr, p));
                    match &r {
                        Ok((cr, _)) => eprintln!("{}: {} failures ({:.1}s)", todo[k].name, cr.cmp.nfail, t0.elapsed().as_secs_f64()),
                        Err(e) => eprintln!("{}: error {e}", todo[k].name),
                    }
                    results.lock().unwrap().insert(k, r);
                }
            });
        }
    });
    for (_, r) in results.into_inner().unwrap() {
        let (mut cr, p) = r?;
        report += &cr.text;
        cr.cmp.prefix(&format!("case {}: ", cr.name));
        if let Some(l) = cr.layout {
            layouts.insert(cr.name.clone(), l);
        }
        total.add(&cr.cmp);
        allfacts.extend(cr.facts.iter().cloned());
        for (k, v) in p.pairs {
            pairs.pairs.entry(k).or_default().extend(v);
        }
    }
    let bp = pairs.check();
    let _ = writeln!(report, "\nbarrier pairing (each s_barrier instruction to one SPIR-V OpControlBarrier, over all runs):");
    let mut by_isa: BTreeMap<&str, Vec<String>> = BTreeMap::new();
    for ((i, l), v) in &pairs.pairs {
        by_isa.entry(i).or_default().push(format!("line {l} -> {}", v.iter().cloned().collect::<Vec<_>>().join("|")));
    }
    for (i, v) in by_isa {
        let _ = writeln!(report, "  {i}: {}", v.join(", "));
    }
    for b in &bp {
        total.fail("barrier pairing", b.clone());
    }
    let lset: BTreeSet<(i64, i64)> = layouts.values().map(|l| (l.base, l.stride)).collect();
    let _ = writeln!(report, "\nLDS layout of `sh` derived per case: {lset:?} (base, stride in bytes per uvec4) over {} cases", layouts.len());
    let _ = writeln!(report, "\ncompared (all cases): {}", total.compared.iter().map(|(k, v)| format!("{k} {v}")).collect::<Vec<_>>().join(", "));
    let _ = writeln!(report, "admitted (all cases): {}", if total.admitted.is_empty() { "none".to_string() } else { total.admitted.iter().map(|(k, v)| format!("{k}: {v}")).collect::<Vec<_>>().join(", ") });
    let _ = writeln!(report, "FAILURES: {}{}", total.nfail, if total.nfail > 0 { format!(" ({})", total.cats()) } else { String::new() });
    for f in total.fails.iter().take(40) {
        let _ = writeln!(report, "  {f}");
    }
    if total.fails.len() > 40 {
        let _ = writeln!(report, "  ... {} more", total.fails.len() - 40);
    }
    let dname = if kmatch { "differences-kmatch.txt" } else { "differences.txt" };
    let _ = writeln!(report, "complete list of differences: {dname}");
    print!("{report}");
    if write {
        std::fs::create_dir_all(&out).map_err(|e| e.to_string())?;
        std::fs::write(out.join(if kmatch { "kmatch-shapes.txt" } else { "summary.txt" }), &report).map_err(|e| e.to_string())?;
        write_differences(&out.join(dname), "# check 3: every difference between the ISA run and tv's log (case: wg: [category] ...)\n", &total.fails)?;
        let mut bp = String::from("# s_barrier instruction (ISA, line of the .s file) -> SPIR-V OpControlBarrier (tv's name), from the runs of this comparison\n");
        for ((i, l), v) in &pairs.pairs {
            let _ = writeln!(bp, "{i} {l} {}", v.iter().cloned().collect::<Vec<_>>().join("|"));
        }
        std::fs::write(out.join(if kmatch { "barrier-pairs-kmatch.txt" } else { "barrier-pairs.txt" }), bp).map_err(|e| e.to_string())?;
        let mut ft = String::from("# SPIR-V-side facts from tv's log per ISA (compare::tv_facts), for the static checks\n");
        for l in &allfacts {
            ft += l;
            ft.push('\n');
        }
        std::fs::write(out.join(if kmatch { "isa-facts-kmatch.txt" } else { "isa-facts.txt" }), ft).map_err(|e| e.to_string())?;
    }
    if total.nfail > 0 {
        return Err(format!("{} comparison failures", total.nfail));
    }
    Ok(())
}

//! Probes 1-8 (and the ISA dispatch for probe 9). Every probe prints its raw device outputs.
use crate::model::*;
use crate::vk::{Cfg, Ctx, DISPATCHES, VAL_ERRORS, VAL_WARNINGS};
use crate::{fitted, say, set_log, Opts};
use anyhow::{anyhow, bail, Result};
use ash::vk;
use std::sync::atomic::{AtomicUsize, Ordering};

static INCONSISTENT: AtomicUsize = AtomicUsize::new(0);

pub struct Case { pub a: Vec<u16>, pub b: Vec<u16>, pub c: u32 }

pub struct P { ctx: Ctx, idx: usize, m: u32, n: u32, k: u32, sg: u32, has16: bool, o_seed: u64, n_cases: usize, model: Option<String> }

fn ct(t: vk::ComponentTypeKHR) -> String {
    match t { vk::ComponentTypeKHR::FLOAT16 => "f16".into(), vk::ComponentTypeKHR::FLOAT32 => "f32".into(),
        vk::ComponentTypeKHR::FLOAT64 => "f64".into(), vk::ComponentTypeKHR::SINT8 => "s8".into(), vk::ComponentTypeKHR::UINT8 => "u8".into(),
        vk::ComponentTypeKHR::SINT32 => "s32".into(), vk::ComponentTypeKHR::UINT32 => "u32".into(),
        vk::ComponentTypeKHR::SINT16 => "s16".into(), vk::ComponentTypeKHR::UINT16 => "u16".into(), o if o.as_raw() == 1000141000 => "bf16".into(), o => format!("{:?}", o) }
}

pub fn fx(bits: u32, f: Fmt) -> String {
    if f == F32 { format!("0x{bits:08x} ({:e})", to_f64(bits, f)) } else { format!("0x{bits:04x} ({:e})", to_f64(bits, f)) }
}
fn f16v(v: f64) -> u16 { let b = f16_bits(v); assert_eq!(to_f64(b as u32, F16), v, "{v} not exact in fp16"); b }
fn f32v(v: f64) -> u32 { let b = f32_bits(v); assert_eq!(to_f64(b, F32), v, "{v} not exact in fp32"); b }
/// Two normal fp16 powers of two whose product is 2^e (-28 <= e <= 30).
fn split(e: i32) -> (f64, f64) {
    assert!((-28..=30).contains(&e));
    let ea = (e / 2).clamp(-14, 15); let eb = e - ea; assert!((-14..=15).contains(&eb));
    (2f64.powi(ea), 2f64.powi(eb))
}
/// A dot-product case of `len` products: `terms` are (index, a, b); index `len` sets c.
fn case(len: usize, terms: &[(usize, f64, f64)], c: f64, acc16: bool) -> Case {
    let mut a = vec![0u16; len]; let mut b = vec![0u16; len];
    for &(i, x, y) in terms { a[i] = f16v(x); b[i] = f16v(y); }
    Case { a, b, c: if acc16 { f16v(c) as u32 } else { f32v(c) } }
}
fn normal(r: &mut fastrand::Rng) -> f64 { let u1 = r.f64().max(1e-300); let u2 = r.f64(); (-2.0 * u1.ln()).sqrt() * (std::f64::consts::TAU * u2).cos() }

impl P {
    /// " model ok" or " MODEL=<bits> (mismatch)" for the fitted model on one case.
    fn mcheck(&self, cs: &Case, d: u32, acc16: bool, steps: u32) -> String {
        let _ = steps; let f = P::out_fmt(acc16);
        let m = self.model(acc16).eval(&cs.a, &cs.b, cs.c, f, self.k as usize);
        if same(m, d, f) { "  [model ok]".into() } else { format!("  [MODEL {} MISMATCH]", fx(m, f)) }
    }
    fn dev(&self) -> &crate::vk::Dev { self.ctx.dev.as_ref().unwrap() }
    fn cfg(&self, acc16: bool, steps: u32) -> Cfg { Cfg { m: self.m, n: self.n, k: self.k, acc16, steps } }
    fn ks(&self, steps: u32) -> usize { (self.k * steps) as usize }
    fn out_fmt(acc16: bool) -> Fmt { if acc16 { F16 } else { F32 } }

    /// Run dot-product cases, each replicated over the whole tile (every row of A is `a`,
    /// every column of B is `b`, every element of C is `c`); checks that all M*N outputs agree.
    pub fn dots(&self, acc16: bool, steps: u32, cases: &[Case]) -> Result<Vec<u32>> {
        let (m, n) = (self.m as usize, self.n as usize); let ks = self.ks(steps);
        let mut out = Vec::with_capacity(cases.len());
        for ch in cases.chunks(1024) {
            let nt = ch.len();
            let mut a = Vec::with_capacity(nt * m * ks); let mut b = Vec::with_capacity(nt * ks * n); let mut c = Vec::with_capacity(nt * m * n);
            for cs in ch {
                assert_eq!(cs.a.len(), ks);
                for _ in 0..m { a.extend_from_slice(&cs.a); }
                for kk in 0..ks { for _ in 0..n { b.push(cs.b[kk]); } }
                for _ in 0..m * n { c.push(cs.c); }
            }
            let r = self.dev().run(&self.cfg(acc16, steps), nt, &a, &b, &c)?;
            for t in 0..nt {
                let tile = &r[t * m * n..(t + 1) * m * n];
                if tile.iter().any(|&x| x != tile[0]) {
                    let k = INCONSISTENT.fetch_add(1, Ordering::SeqCst);
                    if k < 5 { say!("  INCONSISTENT tile: distinct outputs {:?}", { let mut v = tile.to_vec(); v.sort(); v.dedup(); v.iter().map(|x| format!("{x:08x}")).collect::<Vec<_>>() }); }
                }
                out.push(tile[0]);
            }
        }
        Ok(out)
    }
    /// Run full random tiles: a is nt x M x (K*steps), b is nt x (K*steps) x N, c is nt x M x N.
    pub fn tiles(&self, acc16: bool, steps: u32, nt: usize, a: &[u16], b: &[u16], c: &[u32]) -> Result<Vec<u32>> {
        let (m, n) = (self.m as usize, self.n as usize); let ks = self.ks(steps);
        let mut out = Vec::with_capacity(nt * m * n);
        let per = 512;
        for s in (0..nt).step_by(per) {
            let e = (s + per).min(nt);
            out.extend(self.dev().run(&self.cfg(acc16, steps), e - s, &a[s * m * ks..e * m * ks], &b[s * ks * n..e * ks * n], &c[s * m * n..e * m * n])?);
        }
        Ok(out)
    }
    fn model(&self, acc16: bool) -> Model {
        match &self.model { Some(n) => fitted::by_name(n).unwrap_or_else(|| panic!("no model {n}")), None => fitted::default_for(self.ctx.devs[self.idx].vendor, acc16) }
    }
}

pub fn run(o: &Opts, cmds: &[String]) -> Result<()> {
    let mut ctx = Ctx::new(o.validate)?;
    let want = o.dev.to_lowercase();
    let idx = ctx.devs.iter().position(|d| d.has_coopmat && d.name.to_lowercase().contains(&want))
        .ok_or_else(|| anyhow!("no device with VK_KHR_cooperative_matrix matching '{}'", o.dev))?;
    let d = &ctx.devs[idx];
    let sg = o.sg.unwrap_or(d.sg_default);
    if sg < d.sg_min || sg > d.sg_max || !d.req_stages_compute { bail!("subgroup size {sg} not requestable ({}..{})", d.sg_min, d.sg_max); }
    let is = |p: &crate::vk::CmProp, c: vk::ComponentTypeKHR| p.a_type == vk::ComponentTypeKHR::FLOAT16 && p.b_type == vk::ComponentTypeKHR::FLOAT16
        && p.c_type == c && p.result_type == c && p.scope == vk::ScopeKHR::SUBGROUP;
    let (m, n, k) = match o.shape { Some(s) => s, None => {
        let cands: Vec<_> = d.props.iter().filter(|p| is(p, vk::ComponentTypeKHR::FLOAT32)).map(|p| (p.m_size, p.n_size, p.k_size)).collect();
        *cands.iter().find(|s| (d.vendor == 0x8086 && **s == (8, 16, 16)) || **s == (16, 16, 16)).or(cands.first()).ok_or_else(|| anyhow!("no f16 x f16 -> f32 entry"))? } };
    let has16 = d.props.iter().any(|p| is(p, vk::ComponentTypeKHR::FLOAT16) && (p.m_size, p.n_size, p.k_size) == (m, n, k));
    ctx.open(idx, sg)?;
    let p = P { ctx, idx, m, n, k, sg, has16, o_seed: o.seed, n_cases: o.n, model: o.model.clone() };
    // validation messages of instance and device creation (printed at the top of the first file)
    let (es, ws) = (VAL_ERRORS.load(Ordering::SeqCst), VAL_WARNINGS.load(Ordering::SeqCst));
    let layer = if p.ctx.validation { "on" } else { "off" };
    let all = ["info", "p1", "p2", "p3", "p4", "p5", "p6", "p7"];
    let list: Vec<String> = cmds.iter().flat_map(|c| if c == "all" { all.iter().map(|s| s.to_string()).collect() } else { vec![c.clone()] }).collect();
    for c in &list {
        set_log(&o.out, c.split('=').next().unwrap())?;
        let t0 = std::time::Instant::now();
        let (e0, w0) = (VAL_ERRORS.load(Ordering::SeqCst), VAL_WARNINGS.load(Ordering::SeqCst));
        let n0 = DISPATCHES.load(Ordering::SeqCst);
        INCONSISTENT.store(0, Ordering::SeqCst);
        header(&p, c, o);
        match c.as_str() {
            "info" => info(&p),
            "p1" => p1(&p)?, "p2" => p2(&p)?, "p3" => p3(&p)?, "p4" => p4(&p)?, "p5" => p5(&p)?,
            "p6" => p6(&p)?, "p7" => p7(&p)?, "p8" => p8(&p)?, "isa" => isa(&p)?,
            c if c.starts_with("cases=") => cases_file(&p, &c[6..])?,
            _ => bail!("unknown command {c}"),
        }
        say!("# inconsistent tiles: {}", INCONSISTENT.load(Ordering::SeqCst));
        say!("# dispatches: {} (vkCmdDispatchBase, each one workgroup = one subgroup)", DISPATCHES.load(Ordering::SeqCst) - n0);
        say!("# validation: layer {layer}, errors {}, warnings {} (this command); setup (instance and device creation): errors {es}, warnings {ws}",
            VAL_ERRORS.load(Ordering::SeqCst) - e0, VAL_WARNINGS.load(Ordering::SeqCst) - w0);
        say!("# time {:.1} s", t0.elapsed().as_secs_f64());
    }
    // device and instance teardown, then the whole-process totals (in the last command's file)
    drop(p);
    say!("# validation, whole process (setup, every command, teardown): layer {layer}, errors {}, warnings {}",
        VAL_ERRORS.load(Ordering::SeqCst), VAL_WARNINGS.load(Ordering::SeqCst));
    Ok(())
}

fn header(p: &P, cmd: &str, o: &Opts) {
    let d = &p.ctx.devs[p.idx];
    say!("# probe {cmd}: device '{}', driver '{}' '{}', shape {}x{}x{}, subgroup {} (required, full subgroups), seed {}",
        d.name, d.driver_name, d.driver_info, p.m, p.n, p.k, p.sg, o.seed);
    say!("# MESA_SHADER_CACHE_DISABLE={}", std::env::var("MESA_SHADER_CACHE_DISABLE").unwrap_or_else(|_| "<unset>".into()));
}

fn info(p: &P) {
    for (i, d) in p.ctx.devs.iter().enumerate() {
        say!("device {i}: '{}' vendor 0x{:04x} api {}.{}.{} driver '{}' '{}' coopmat {} subgroup {}..{} (required size for compute: {})",
            d.name, d.vendor, vk::api_version_major(d.api), vk::api_version_minor(d.api), vk::api_version_patch(d.api),
            d.driver_name, d.driver_info, d.has_coopmat, d.sg_min, d.sg_max, d.req_stages_compute);
        for q in &d.props {
            say!("  VkCooperativeMatrixPropertiesKHR M={} N={} K={} A={} B={} C={} Result={} saturatingAccumulation={} scope={:?}",
                q.m_size, q.n_size, q.k_size, ct(q.a_type), ct(q.b_type), ct(q.c_type), ct(q.result_type), q.saturating_accumulation, q.scope);
        }
    }
    say!("selected: device {} shape {}x{}x{} subgroup {} fp16-accumulator entry for this shape: {}", p.idx, p.m, p.n, p.k, p.sg, p.has16);
}

fn accs(p: &P) -> Vec<bool> { if p.has16 { vec![false, true] } else { vec![false] } }

// ---------------------------------------------------------------------------------------------
// Probe 1: position consistency and determinism.
fn p1(p: &P) -> Result<()> {
    let mut r = fastrand::Rng::with_seed(p.o_seed);
    for acc16 in accs(p) {
        let f = P::out_fmt(acc16);
        for steps in [1u32, 4] {
            let ks = p.ks(steps);
            // replicated random dot products (normal values and random bit patterns)
            let mut cases = vec![];
            for i in 0..512 {
                let bits = i % 2 == 1;
                let a = (0..ks).map(|_| if bits { r.u16(..) } else { f16_bits(normal(&mut r)) }).collect();
                let b = (0..ks).map(|_| if bits { r.u16(..) } else { f16_bits(normal(&mut r)) }).collect();
                let c = if bits { if acc16 { r.u16(..) as u32 } else { r.u32(..) } } else if acc16 { f16_bits(normal(&mut r)) as u32 } else { f32_bits(normal(&mut r)) };
                cases.push(Case { a, b, c });
            }
            let before = INCONSISTENT.load(Ordering::SeqCst);
            let d1 = p.dots(acc16, steps, &cases)?;
            let d2 = p.dots(acc16, steps, &cases)?;
            let incons = INCONSISTENT.load(Ordering::SeqCst) - before;
            let diff = d1.iter().zip(&d2).filter(|(x, y)| x != y).count();
            say!("{} steps={steps} (K={ks}): {} replicated cases (half random bit patterns): tiles with non-identical outputs {incons}, run-to-run differences {diff}", f.name(), cases.len());
            // full random tiles, run twice, bitwise
            let nt = 256; let (m, n) = (p.m as usize, p.n as usize);
            let a: Vec<u16> = (0..nt * m * ks).map(|_| r.u16(..)).collect();
            let b: Vec<u16> = (0..nt * ks * n).map(|_| r.u16(..)).collect();
            let c: Vec<u32> = (0..nt * m * n).map(|_| if acc16 { r.u16(..) as u32 } else { r.u32(..) }).collect();
            let t1 = p.tiles(acc16, steps, nt, &a, &b, &c)?; let t2 = p.tiles(acc16, steps, nt, &a, &b, &c)?;
            say!("{} steps={steps}: {} random-bit tiles ({} outputs) run twice: bitwise differences {}", f.name(), nt, t1.len(), t1.iter().zip(&t2).filter(|(x, y)| x != y).count());
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 2: summation structure (FPRev with +U at i, -U at j, v elsewhere; c is index K*steps).
fn p2(p: &P) -> Result<()> {
    for acc16 in accs(p) {
        let f = P::out_fmt(acc16);
        // fp32: U = 2^30, v = 2^-10 (ratio 2^40); fp16: U = 2^14, v = 2^-14 (ratio 2^28) and
        // U = 2^24 (beyond fp16 range, cancels inside the sum), v = 2^-14 (ratio 2^38)
        for (eu, ev) in if acc16 { vec![(14, -14), (24, -14)] } else { vec![(30, -10)] } {
        let (ua, ub) = split(eu); let (va, vb) = split(ev);
        for steps in [1u32, 2, 4] {
            let t = p.ks(steps);
            let mut cases = vec![]; let mut idx = vec![];
            for i in 0..=t { for j in i + 1..=t {
                let mut terms = vec![]; let mut c = 2f64.powi(ev);
                for q in 0..t { let (x, y) = if q == i { (ua, ub) } else if q == j { (-ua, ub) } else { (va, vb) }; terms.push((q, x, y)); }
                if j == t { if eu > 15 && acc16 { continue; } c = -2f64.powi(eu); }
                cases.push(case(t, &terms, c, acc16)); idx.push((i, j));
            } }
            let d = p.dots(acc16, steps, &cases)?;
            say!("== {} steps={steps}: K*steps={t}, U=2^{eu}, v=2^{ev}; entry (i,j) = d/v (index {t} = c); '?' = not an integer multiple of v", f.name());
            let mut mat = vec![vec![String::from("."); t + 1]; t + 1];
            for (q, &(i, j)) in idx.iter().enumerate() {
                let v = to_f64(d[q], f) / 2f64.powi(ev);
                mat[i][j] = if v.fract() == 0.0 && v.is_finite() { format!("{}", v as i64) } else { format!("?{}", fx(d[q], f)) };
            }
            for (i, row) in mat.iter().enumerate() { say!("i={i:2}: {}", row[i + 1..].join(" ")); }
            // which sequential-group structures reproduce the whole matrix
            let mut best = (0usize, String::new());
            for l in [1usize, 2, 4, 8, 16, 32].into_iter().filter(|&l| l <= p.k as usize) {
                for tr in [Trunc::RZ, Trunc::Floor, Trunc::Exact] { for cm in [CMode::First, CMode::Last] { for inter in [Some((F32, Round::RZ)), None] {
                    let mdl = Model { l, f: 27, trunc: tr, c_mode: cm, inter, ..fitted::base() };
                    let ok = cases.iter().zip(&d).filter(|(cs, dv)| same(mdl.eval(&cs.a, &cs.b, cs.c, f, p.k as usize), **dv, f)).count();
                    let desc = format!("L={l} trunc={tr:?} C={cm:?} running sum {}", if inter.is_some() { "rounded to fp32 per group" } else { "exact" });
                    if ok == cases.len() { say!("  FULL MATCH: {desc}"); }
                    if ok > best.0 { best = (ok, desc); }
                } } }
            }
            say!("  best candidate: {} ({}/{} entries)", best.1, best.0, cases.len());
            let fm = p.model(acc16);
            let bad: Vec<String> = cases.iter().zip(&d).zip(&idx).filter(|((cs, dv), _)| !same(fm.eval(&cs.a, &cs.b, cs.c, f, p.k as usize), **dv, f))
                .map(|((cs, dv), (i, j))| format!("({i},{j}): d/v={} model/v={}", to_f64(*dv, f) / 2f64.powi(ev), to_f64(fm.eval(&cs.a, &cs.b, cs.c, f, p.k as usize), f) / 2f64.powi(ev))).collect();
            say!("  fitted model '{}': {} mismatching entries {}", fm.name, bad.len(), bad.iter().take(24).cloned().collect::<Vec<_>>().join("; "));
        }
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 3: fused-sum precision F, and alignment truncation vs round-toward-zero.
fn p3(p: &P) -> Result<()> {
    let k = p.k as usize;
    for acc16 in accs(p) {
        let f = P::out_fmt(acc16);
        let eu: i32 = if acc16 { 14 } else { 30 };
        let (ua, ub) = split(eu);
        let lo = if acc16 { -24 } else { -28 };
        type Mk = Box<dyn Fn(f64) -> Case>;
        let mut sweeps: Vec<(String, Mk)> = vec![
            (format!("p0=+U p1=-U p2=+eps, c=0"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (1, -ua, ub), (2, x, y)], 0.0, acc16) })),
            (format!("p0=+U p1=-U p2=-eps, c=0"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (1, -ua, ub), (2, -x, y)], 0.0, acc16) })),
            (format!("p0=+U p1=-U p{}=+eps (last index), c=0", k - 1), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (1, -ua, ub), (k - 1, x, y)], 0.0, acc16) })),
            (format!("c=+U p0=-U p1=+eps"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, -ua, ub), (1, x, y)], 2f64.powi(eu), acc16) })),
            (format!("p0=+U p1=-U, c=+eps"), Box::new(move |e| case(k, &[(0, ua, ub), (1, -ua, ub)], e, acc16))),
            (format!("p0=+U p1=-U p2=+1.5eps, c=0"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (1, -ua, ub), (2, 1.5 * x, y)], 0.0, acc16) })),
            (format!("p0=+U p1=-U p2=+1.75eps, c=0"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (1, -ua, ub), (2, 1.75 * x, y)], 0.0, acc16) })),
        ];
        sweeps.push((format!("p0=+U p4=+eps p8=-U, c=0 (eps in another group than U and -U)"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (4, x, y), (8, -ua, ub)], 0.0, acc16) })));
        sweeps.push((format!("p0=+U p4=-eps p8=-U, c=0"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, ua, ub), (4, -x, y), (8, -ua, ub)], 0.0, acc16) })));
        sweeps.push((format!("p0=+eps p4=+U, c=-U"), Box::new(move |e| { let (x, y) = split(e.log2() as i32); case(k, &[(0, x, y), (4, ua, ub)], -2f64.powi(eu), acc16) })));
        if !acc16 { sweeps.push((format!("p0=+U p1=-U, c=-eps"), Box::new(move |e| case(k, &[(0, ua, ub), (1, -ua, ub)], -e, acc16)))); }
        for (name, mk) in &sweeps {
            let ts: Vec<i32> = (0..=(eu - lo)).collect();
            let cases: Vec<Case> = ts.iter().map(|&t| mk(2f64.powi(eu - t))).collect();
            let d = p.dots(acc16, 1, &cases)?;
            say!("== {} {name}: U=2^{eu}, eps=2^(U-t)", f.name());
            let mut fmax = None;
            let kept: Vec<bool> = cases.iter().zip(&d).map(|(cs, &dv)| dv == exact_round(&cs.a, &cs.b, cs.c, f, Round::RNE)).collect();
            for (q, &t) in ts.iter().enumerate() { if kept[q] && (t == 0 || fmax == Some(t - 1)) { fmax = Some(t); } }
            let thr = fmax.unwrap_or(-1);
            let mut last = String::new();
            for (q, &t) in ts.iter().enumerate() {
                let ex = exact_round(&cases[q].a, &cases[q].b, cases[q].c, f, Round::RNE);
                // print rows near the threshold, and any row whose output pattern differs from the previous one
                let pat = if kept[q] { "kept".to_string() } else { fx(d[q], f) };
                if (t - thr).abs() <= 2 || (pat != last && !kept[q]) || t == *ts.last().unwrap() {
                    say!("  t={t:2} eps=2^{:3}  d={}  exact(RNE)={}  {}{}", eu - t, fx(d[q], f), fx(ex, f), if kept[q] { "kept" } else { "LOST/changed" }, p.mcheck(&cases[q], d[q], acc16, 1));
                }
                last = pat;
            }
            let mbad = cases.iter().zip(&d).filter(|(cs, dv)| p.mcheck(cs, **dv, acc16, 1).contains("MISMATCH")).count();
            say!("  -> eps exact for t = 0..{:?} (largest t with all smaller t kept); fitted model mismatches over the whole sweep: {mbad}/{}", fmax, cases.len());
        }
        // alignment truncation vs round-toward-zero: large + (-tiny), effective subtraction
        say!("== {} large + (-tiny): truncation of the aligned tiny term gives 'large'; true RZ gives large - ulp", f.name());
        let tests: Vec<(&str, Case)> = if !acc16 { vec![
            ("c=2, p0=-2^-28", case(k, &[(0, -2f64.powi(-14), 2f64.powi(-14))], 2.0, false)),
            ("c=1, p0=-2^-28", case(k, &[(0, -2f64.powi(-14), 2f64.powi(-14))], 1.0, false)),
            ("c=-2, p0=+2^-28", case(k, &[(0, 2f64.powi(-14), 2f64.powi(-14))], -2.0, false)),
            ("c=2, p0=+2^-28", case(k, &[(0, 2f64.powi(-14), 2f64.powi(-14))], 2.0, false)),
            ("c=2^20, p0=-2^-24", case(k, &[(0, -2f64.powi(-12), 2f64.powi(-12))], 2f64.powi(20), false)),
            ("p0=2^20, p1=-2^-24, c=0", case(k, &[(0, 1024.0, 1024.0), (1, -2f64.powi(-12), 2f64.powi(-12))], 0.0, false)),
            ("p0=2^20, p1=-2^-24, c=0 (p1 at last index)", case(k, &[(0, 1024.0, 1024.0), (k - 1, -2f64.powi(-12), 2f64.powi(-12))], 0.0, false)),
            ("c=1, p0=-2^-28, p1=-2^-28 (two tiny)", case(k, &[(0, -2f64.powi(-14), 2f64.powi(-14)), (1, -2f64.powi(-14), 2f64.powi(-14))], 1.0, false)),
            ("c=2, p0=(-2^-20)x2^-20 = -2^-40 (fp16 subnormal inputs)", case(k, &[(0, -2f64.powi(-20), 2f64.powi(-20))], 2.0, false)),
            ("c=2, p0=(-2^-20)x2^-20, p1=2^-14x2^-14 (subnormal and normal tiny)", case(k, &[(0, -2f64.powi(-20), 2f64.powi(-20)), (1, 2f64.powi(-14), 2f64.powi(-14))], 2.0, false)),
        ] } else { vec![
            ("c=2, p0=-2^-20", case(k, &[(0, -2f64.powi(-10), 2f64.powi(-10))], 2.0, true)),
            ("c=1, p0=-2^-24", case(k, &[(0, -2f64.powi(-12), 2f64.powi(-12))], 1.0, true)),
            ("c=-2, p0=+2^-20", case(k, &[(0, 2f64.powi(-10), 2f64.powi(-10))], -2.0, true)),
            ("p0=2^10, p1=-2^-20, c=0", case(k, &[(0, 32.0, 32.0), (1, -2f64.powi(-10), 2f64.powi(-10))], 0.0, true)),
            ("c=2, p0=(-2^-20)x2^-20 = -2^-40 (fp16 subnormal inputs)", case(k, &[(0, -2f64.powi(-20), 2f64.powi(-20))], 2.0, true)),
        ] };
        let d = p.dots(acc16, 1, &tests.iter().map(|(_, c)| Case { a: c.a.clone(), b: c.b.clone(), c: c.c }).collect::<Vec<_>>())?;
        for (q, (name, cs)) in tests.iter().enumerate() {
            let rz = exact_round(&cs.a, &cs.b, cs.c, f, Round::RZ); let rn = exact_round(&cs.a, &cs.b, cs.c, f, Round::RNE);
            say!("  {name:42} d={}  RZ(exact)={}  RNE(exact)={}{}", fx(d[q], f), fx(rz, f), fx(rn, f), p.mcheck(cs, d[q], acc16, 1));
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 4: output rounding mode, ties, sticky bit, odd symmetry.
fn modes_matching(cs: &Case, d: u32, f: Fmt) -> String {
    let m: Vec<String> = ROUNDS.iter().filter(|&&r| exact_round(&cs.a, &cs.b, cs.c, f, r) == d).map(|r| format!("{r:?}")).collect();
    if m.is_empty() { "none".into() } else { m.join(",") }
}
fn rounding_table(p: &P, acc16: bool) -> Result<()> {
    let k = p.k as usize; let f = P::out_fmt(acc16);
    // quarter-ulp steps of 1: fp32 2^-25, fp16 2^-12
    let q = if acc16 { -12 } else { -25 };
    let qa = |j: i32| -> (f64, f64) { (j as f64 * 2f64.powi(-14), 2f64.powi(q + 14)) };
    let mut tests: Vec<(String, Case)> = vec![];
    for &(base, uname) in &[(1.0f64, "1"), (-1.0, "-1")] {
        for j in -8i32..=8 { if j == 0 { continue; }
            let (x, y) = qa(j.abs()); let x = if j < 0 { -x } else { x };
            tests.push((format!("p0={uname} p1={j:+}/4 ulp"), case(k, &[(0, base, 1.0), (1, x, y)], 0.0, acc16)));
            tests.push((format!("c={uname} p0={j:+}/4 ulp"), case(k, &[(0, x, y)], base, acc16)));
        }
    }
    // odd neighbour (1 + ulp) for the tie-to-even rule; small term as product
    let ulp = if acc16 { 2f64.powi(-10) } else { 2f64.powi(-23) };
    for j in [-2i32, 2, 6, -6] {
        let (x, y) = qa(j.abs()); let x = if j < 0 { -x } else { x };
        tests.push((format!("c=1+ulp p0={j:+}/4 ulp"), case(k, &[(0, x, y)], 1.0 + ulp, acc16)));
        tests.push((format!("c=-(1+ulp) p0={:+}/4 ulp", -j), case(k, &[(0, -x, y)], -1.0 - ulp, acc16)));
    }
    // sticky: tie plus a tiny term further down (2^-28 for fp32; 2^-24 for fp16)
    let tiny = if acc16 { (2f64.powi(-12), 2f64.powi(-12)) } else { (2f64.powi(-14), 2f64.powi(-14)) };
    let (x, y) = qa(2);
    tests.push(("c=1 p0=+2/4 ulp p1=+tiny (tie+sticky)".into(), case(k, &[(0, x, y), (1, tiny.0, tiny.1)], 1.0, acc16)));
    tests.push(("c=1 p0=+2/4 ulp p1=-tiny (tie-sticky)".into(), case(k, &[(0, x, y), (1, -tiny.0, tiny.1)], 1.0, acc16)));
    tests.push(("c=1 p0=+2/4 ulp p15=+tiny".into(), case(k, &[(0, x, y), (k - 1, tiny.0, tiny.1)], 1.0, acc16)));
    tests.push(("c=-1 p0=-2/4 ulp p1=-tiny".into(), case(k, &[(0, -x, y), (1, -tiny.0, tiny.1)], -1.0, acc16)));
    let d = p.dots(acc16, 1, &tests.iter().map(|(_, c)| Case { a: c.a.clone(), b: c.b.clone(), c: c.c }).collect::<Vec<_>>())?;
    say!("== {} rounding: d, exact value, and the IEEE modes whose rounding of the exact value equals d", f.name());
    for (i, (name, cs)) in tests.iter().enumerate() {
        let ex = match exact(&cs.a, &cs.b, cs.c, f) { Ok((w, _)) => w.to_f64_approx(), Err(_) => f64::NAN };
        say!("  {name:40} d={}  exact={ex:e}  modes: {}{}", fx(d[i], f), modes_matching(cs, d[i], f), p.mcheck(cs, d[i], acc16, 1));
    }
    Ok(())
}
fn p4(p: &P) -> Result<()> {
    for acc16 in accs(p) {
        rounding_table(p, acc16)?;
        // odd symmetry f(-a, b, -c) = -f(a, b, c)
        let f = P::out_fmt(acc16);
        let mut r = fastrand::Rng::with_seed(p.o_seed + 4);
        let ks = p.ks(1);
        for class in ["normal", "wide-exponent"] {
            let mut cs = vec![]; let mut neg = vec![];
            for _ in 0..8192 {
                let g = |r: &mut fastrand::Rng| if class == "normal" { normal(r) } else { normal(r) * 2f64.powi(r.i32(-12..=12)) };
                let a: Vec<u16> = (0..ks).map(|_| f16_bits(g(&mut r))).collect();
                let b: Vec<u16> = (0..ks).map(|_| f16_bits(g(&mut r))).collect();
                let c = if acc16 { f16_bits(g(&mut r)) as u32 } else { f32_bits(g(&mut r)) };
                neg.push(Case { a: a.iter().map(|x| x ^ 0x8000).collect(), b: b.clone(), c: c ^ f.sign_bit() });
                cs.push(Case { a, b, c });
            }
            let d1 = p.dots(acc16, 1, &cs)?; let d2 = p.dots(acc16, 1, &neg)?;
            let bad = d1.iter().zip(&d2).filter(|(x, y)| **x ^ f.sign_bit() != **y).count();
            let bad_nz = d1.iter().zip(&d2).filter(|(x, y)| **x ^ f.sign_bit() != **y && (**x & !f.sign_bit()) != 0).count();
            let exact_hits: Vec<usize> = ROUNDS.iter().map(|&m| cs.iter().zip(&d1).filter(|(c, d)| exact_round(&c.a, &c.b, c.c, f, m) == **d).count()).collect();
            let mbad = cs.iter().zip(&d1).chain(neg.iter().zip(&d2)).filter(|(c, d)| p.mcheck(c, **d, acc16, 1).contains("MISMATCH")).count();
            say!("== {} odd symmetry ({class}, {} cases): f(-a,b,-c) != -f(a,b,c) in {bad} cases ({bad_nz} with nonzero result); d equals exact rounded with RZ/RNE/RNA/RD/RU in {:?} cases; fitted model mismatches (both runs) {mbad}", f.name(), cs.len(), exact_hits);
            for (i, (x, y)) in d1.iter().zip(&d2).enumerate().filter(|(_, (x, y))| **x ^ f.sign_bit() != **y).take(5) {
                say!("   e.g. case {i}: f={} f(neg)={}", fx(*x, f), fx(*y, f));
            }
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 5: fp16 accumulator specifics.
fn p5(p: &P) -> Result<()> {
    if !p.has16 { say!("no fp16-accumulator entry for this shape; probe 5 skipped"); return Ok(()); }
    let k = p.k as usize; let f = F16;
    let t12 = (2f64.powi(-6), 2f64.powi(-6)); // product 2^-12 = quarter ulp of 1 in fp16
    let mut tests: Vec<(String, u32, Case)> = vec![
        ("internal width: c=1, p0..p2 = 2^-12 (sum 0.75 ulp)".into(), 1, case(k, &[(0, t12.0, t12.1), (1, t12.0, t12.1), (2, t12.0, t12.1)], 1.0, true)),
        ("internal width: c=1, p0 = 2^-12, p15 = 2^-12, p7 = 2^-12".into(), 1, case(k, &[(0, t12.0, t12.1), (k / 2 - 1, t12.0, t12.1), (k - 1, t12.0, t12.1)], 1.0, true)),
        ("group rounding: c=1, p0=p1=2^-12, p14=p15=2^-12 (2 x half ulp)".into(), 1, case(k, &[(0, t12.0, t12.1), (1, t12.0, t12.1), (k - 2, t12.0, t12.1), (k - 1, t12.0, t12.1)], 1.0, true)),
        ("p0 = 2^30, p1 = -2^30, c = 1 (intermediate beyond fp16 range)".into(), 1, case(k, &[(0, 32768.0, 32768.0), (1, -32768.0, 32768.0)], 1.0, true)),
        ("p0 = 2^30, c = -65504".into(), 1, case(k, &[(0, 32768.0, 32768.0)], -65504.0, true)),
        ("overflow: c=65504, p0=16 (65520, RNE->inf)".into(), 1, case(k, &[(0, 4.0, 4.0)], 65504.0, true)),
        ("overflow: c=65504, p0=8 (65512)".into(), 1, case(k, &[(0, 4.0, 2.0)], 65504.0, true)),
        ("overflow: c=65504, p0=15.75 (65519.75)".into(), 1, case(k, &[(0, 3.9375, 4.0)], 65504.0, true)),
        ("overflow: c=-65504, p0=-16".into(), 1, case(k, &[(0, -4.0, 4.0)], -65504.0, true)),
        ("overflow: c=65504, p0=65504 (131008)".into(), 1, case(k, &[(0, 65504.0, 1.0)], 65504.0, true)),
        ("overflow: p0..p1 = 2*65504 then p2 = -65504, c=0".into(), 1, case(k, &[(0, 65504.0, 1.0), (1, 65504.0, 1.0), (2, -65504.0, 1.0)], 0.0, true)),
        ("subnormal result: p0 = 2^-20 (fp16 subnormal), c=0".into(), 1, case(k, &[(0, 2f64.powi(-10), 2f64.powi(-10))], 0.0, true)),
        ("subnormal result: p0 = 2^-25 (half the smallest subnormal), c=0".into(), 1, case(k, &[(0, 2f64.powi(-12), 2f64.powi(-13))], 0.0, true)),
        ("subnormal result: p0 = 3*2^-26, c=0".into(), 1, case(k, &[(0, 3.0 * 2f64.powi(-14), 2f64.powi(-12))], 0.0, true)),
        ("subnormal result: c = 2^-24, p0 = 2^-25".into(), 1, case(k, &[(0, 2f64.powi(-12), 2f64.powi(-13))], 2f64.powi(-24), true)),
        ("subnormal c: c = 2^-24, products 0".into(), 1, case(k, &[], 2f64.powi(-24), true)),
    ];
    // per-MulAdd rounding when chaining: each step adds 2 x 2^-12 (half ulp) to c = 1
    let ks4 = p.ks(4);
    let mut chain = vec![];
    for s in 0..4 { chain.push((s * k, t12.0, t12.1)); chain.push((s * k + 1, t12.0, t12.1)); }
    tests.push(("chained 4 steps, each adds 2^-11 (half ulp) to c=1".into(), 4, case(ks4, &chain, 1.0, true)));
    let mut chain = vec![];
    for s in 0..4 { chain.push((s * k, t12.0, t12.1)); }
    tests.push(("chained 4 steps, each adds 2^-12 (quarter ulp) to c=1".into(), 4, case(ks4, &chain, 1.0, true)));
    say!("== fp16 accumulator: d, exact rounded with RNE/RZ, and the modes matching (single rounding of the exact value)");
    for (name, steps, cs) in &tests {
        let d = p.dots(true, *steps, std::slice::from_ref(cs))?[0];
        say!("  {name:62} d={}  RNE={}  RZ={}  modes: {}{}", fx(d, f), fx(exact_round(&cs.a, &cs.b, cs.c, f, Round::RNE), f),
            fx(exact_round(&cs.a, &cs.b, cs.c, f, Round::RZ), f), modes_matching(cs, d, f), p.mcheck(cs, d, true, *steps));
    }
    let sat = p.ctx.devs[p.idx].props.iter().filter(|q| q.c_type == vk::ComponentTypeKHR::FLOAT16 && q.a_type == vk::ComponentTypeKHR::FLOAT16)
        .map(|q| format!("{}x{}x{}:{}", q.m_size, q.n_size, q.k_size, q.saturating_accumulation)).collect::<Vec<_>>();
    say!("  saturatingAccumulation of the f16 x f16 -> f16 entries: {:?}", sat);
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 6: product normalisation (+-1.5 x 1.5 x 2^e).
fn p6(p: &P) -> Result<()> {
    let k = p.k as usize;
    for acc16 in accs(p) {
        let f = P::out_fmt(acc16);
        let eu: i32 = if acc16 { 14 } else { 30 };
        let lo = if acc16 { -24 } else { -28 };
        for (name, ua, ub) in [("U = 2^eu (1 x 1 x 2^eu)", 2f64.powi(eu / 2), 2f64.powi(eu - eu / 2)), ("U = 2.25 x 2^eu (1.5 x 1.5 x 2^eu)", 1.5 * 2f64.powi(eu / 2), 1.5 * 2f64.powi(eu - eu / 2)),
                                ("U = 3.9 x 2^eu (1.97 x 1.97 x 2^eu)", 1.974609375 * 2f64.powi(eu / 2), 1.974609375 * 2f64.powi(eu - eu / 2))] {
            let ts: Vec<i32> = (0..=(eu - lo)).collect();
            let cases: Vec<Case> = ts.iter().map(|&t| { let (x, y) = split(eu - t); case(k, &[(0, ua, ub), (1, -ua, ub), (2, x, y)], 0.0, acc16) }).collect();
            let d = p.dots(acc16, 1, &cases)?;
            let kept: Vec<bool> = cases.iter().zip(&d).map(|(cs, &dv)| dv == exact_round(&cs.a, &cs.b, cs.c, f, Round::RNE)).collect();
            let fmax = kept.iter().position(|&x| !x).map(|x| x as i32 - 1);
            let mbad = cases.iter().zip(&d).filter(|(cs, dv)| p.mcheck(cs, **dv, acc16, 1).contains("MISMATCH")).count();
            say!("== {} {name}, p0=+U p1=-U p2=eps=2^(eu-t): eps kept for t = 0..{:?}; fitted model mismatches over the sweep: {mbad}/{}", f.name(), fmax, cases.len());
            for (q, &t) in ts.iter().enumerate() { if (t - fmax.unwrap_or(99)).abs() <= 3 { say!("  t={t:2} d={} {}", fx(d[q], f), if kept[q] { "kept" } else { "lost" }); } }
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 7: special values and subnormals.
fn p7(p: &P) -> Result<()> {
    let k = p.k as usize;
    for acc16 in accs(p) {
        let f = P::out_fmt(acc16);
        let raw = |a: &[(usize, u16, u16)], c: u32| -> Case { let mut x = vec![0u16; k]; let mut y = vec![0u16; k]; for &(i, u, v) in a { x[i] = u; y[i] = v; } Case { a: x, b: y, c } };
        let one = 0x3c00u16; let inf = 0x7c00u16; let ninf = 0xfc00u16; let nan = 0x7e00u16;
        let c0 = 0u32; let cneg0 = f.sign_bit(); let cinf = f.inf(false); let cninf = f.inf(true);
        let cnan = if acc16 { 0x7e00 } else { 0x7fc00000 };
        let c1 = if acc16 { 0x3c00 } else { 0x3f800000 }; let cm1 = c1 | f.sign_bit();
        let mut t: Vec<(&str, Case)> = vec![
            ("a=2^-24 (min fp16 subnormal) b=1", raw(&[(0, 0x0001, one)], c0)),
            ("a=0x03ff (max subnormal) b=2^10", raw(&[(0, 0x03ff, 0x6400)], c0)),
            ("a=0x0200 b=0x0200 (both subnormal)", raw(&[(0, 0x0200, 0x0200)], c0)),
            ("a=2^-24 b=2^15", raw(&[(0, 0x0001, 0x7800)], c0)),
            ("c=1 a=0x0200 b=2^-1 (subnormal product next to 1)", raw(&[(0, 0x0200, 0x3800)], c1)),
            ("c=min subnormal, products 0", raw(&[], 1)),
            ("c=0x...200.. subnormal, products 0", raw(&[], if acc16 { 0x0200 } else { 0x00400000 })),
            ("c=-subnormal, products 0", raw(&[], f.sign_bit() | 3)),
            ("c=subnormal, p0=2^-28 (a=b=2^-14)", raw(&[(0, 0x0400, 0x0400)], 1)),
            ("c=+0, products +0 (a=0,b=1)", raw(&[(0, 0, one)], c0)),
            ("c=-0, products +0", raw(&[(0, 0, one)], cneg0)),
            ("c=-0, all products -0 (a=-0, b=1)", raw(&(0..k).map(|i| (i, 0x8000u16, one)).collect::<Vec<_>>(), cneg0)),
            ("c=+0, all products -0", raw(&(0..k).map(|i| (i, 0x8000u16, one)).collect::<Vec<_>>(), c0)),
            ("c=-0, all a=+0 b=+0 (products +0)", raw(&(0..k).map(|i| (i, 0u16, 0u16)).collect::<Vec<_>>(), cneg0)),
            ("c=1, p0=-1 (exact cancellation)", raw(&[(0, 0xbc00, one)], c1)),
            ("c=-1, p0=+1", raw(&[(0, one, one)], cm1)),
            ("c=0, p0=1, p1=-1", raw(&[(0, one, one), (1, 0xbc00, one)], c0)),
            ("c=-0, p0=1, p1=-1", raw(&[(0, one, one), (1, 0xbc00, one)], cneg0)),
            ("-0 product control: c=+0, p0=1, p1=+0 (a=+0, b=1)", raw(&[(0, one, one), (1, 0, one)], c0)),
            ("-0 product: c=+0, p0=1, p1=-0 (a=-0, b=1)", raw(&[(0, one, one), (1, 0x8000, one)], c0)),
            ("-0 product: c=+0, p0=1, p1=-0 (a=+0, b=-1)", raw(&[(0, one, one), (1, 0, 0xbc00)], c0)),
            ("+0 product control: c=+0, p0=1, p1=(-0)x(-1)=+0", raw(&[(0, one, one), (1, 0x8000, 0xbc00)], c0)),
            ("-0 product control, cancelling C: c=-1, p0=1, p1=+0", raw(&[(0, one, one), (1, 0, one)], cm1)),
            ("-0 product, cancelling C: c=-1, p0=1, p1=-0 (a=-0, b=1)", raw(&[(0, one, one), (1, 0x8000, one)], cm1)),
            ("a=inf b=1", raw(&[(0, inf, one)], c0)),
            ("a=-inf b=1", raw(&[(0, ninf, one)], c0)),
            ("a=inf b=0", raw(&[(0, inf, 0)], c0)),
            ("a=inf b=-0", raw(&[(0, inf, 0x8000)], c0)),
            ("a=inf b=subnormal 2^-24", raw(&[(0, inf, 0x0001)], c0)),
            ("p0=inf p1=-inf", raw(&[(0, inf, one), (1, ninf, one)], c0)),
            ("p0=inf, c=-inf", raw(&[(0, inf, one)], cninf)),
            ("p0=inf, c=+inf", raw(&[(0, inf, one)], cinf)),
            ("c=inf, products finite", raw(&[(0, one, one)], cinf)),
            ("c=-inf, products 0", raw(&[], cninf)),
            ("a=NaN 0x7e00 b=1", raw(&[(0, nan, one)], c0)),
            ("a=NaN 0x7e01 b=1", raw(&[(0, 0x7e01, one)], c0)),
            ("a=sNaN 0x7c01 b=1", raw(&[(0, 0x7c01, one)], c0)),
            ("a=-NaN 0xfe00 b=1", raw(&[(0, 0xfe00, one)], c0)),
            ("a=NaN b=0", raw(&[(0, nan, 0)], c0)),
            ("c=NaN (canonical), products 0", raw(&[], cnan)),
            ("c=NaN payload 1", raw(&[], cnan | 1)),
            ("c=sNaN", raw(&[], if acc16 { 0x7c01 } else { 0x7f800001 })),
            ("c=-NaN", raw(&[], cnan | f.sign_bit())),
            ("c=NaN, p0=inf", raw(&[(0, inf, one)], cnan)),
            ("a=65504 b=65504 in all K (largest products)", raw(&(0..k).map(|i| (i, 0x7bffu16, 0x7bffu16)).collect::<Vec<_>>(), c0)),
            ("zero product with large field exponent: a0=0 b0=65504, p1=(1+2^-10)^2 2^-24", raw(&[(0, 0, 0x7bff), (1, 0x0c01, 0x0c01)], c0)),
            ("same with a0=-0", raw(&[(0, 0x8000, 0x7bff), (1, 0x0c01, 0x0c01)], c0)),
            ("reference: p1=(1+2^-10)^2 2^-24 only", raw(&[(1, 0x0c01, 0x0c01)], c0)),
            ("c=subnormal 0x0200 (fp16) / 0x00400000 (fp32), p0=2^-14 (a=2^-14,b=1)", raw(&[(0, 0x0400, one)], if acc16 { 0x0200 } else { 0x00400000 })),
            ("p0 = (1-2^-11) * 2^-14: halfway between max subnormal and min normal fp16", raw(&[(0, 0x3bff, 0x0400)], c0)),
            ("p0 = (1-2^-11)*(1+2^-10) * 2^-14: just above halfway", raw(&[(0, 0x3bff, 0x0401)], c0)),
            ("p0 = 0.75 * 2^-14 (fp16 subnormal value, normal inputs)", raw(&[(0, 0x3a00, 0x0400)], c0)),
            ("zero product a0=0 b0=65504, c=(1+2^-23)*2^-20 (fp32) / (1+2^-10)2^-14 (fp16)", raw(&[(0, 0, 0x7bff)], if acc16 { 0x0401 } else { 0x35800001 })),
        ];
        let d = p.dots(acc16, 1, &t.iter().map(|(_, c)| Case { a: c.a.clone(), b: c.b.clone(), c: c.c }).collect::<Vec<_>>())?;
        say!("== {} special values: d and the IEEE single-rounding reference (RNE, subnormals kept)", f.name());
        for (i, (name, cs)) in t.drain(..).enumerate() {
            say!("  {name:72} d={}  ieee-RNE={}{}", fx(d[i], f), fx(exact_round(&cs.a, &cs.b, cs.c, f, Round::RNE), f), p.mcheck(&cs, d[i], acc16, 1));
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 8: bit-exact differential test against the fitted model.
#[derive(Clone, Copy, Debug)]
enum Class { Bits, Normal, Uniform, Heavy, IllCond, WideExp, Subnormal, Special, Inf, NaN }
/// Special is the original sparse mix (inf, NaN, zeros, max finite among finite values). Inf and
/// NaN guarantee an infinity (or a NaN) in every dot product of the tile; the tile's source
/// operand (A: one entry in every row of A, B: one entry in every column of B, C: every C) is
/// drawn per tile. The other values are finite normals with 3% zeros, plus with probability
/// 0.1 per entry-row/column a second special (inf of either sign, NaN, or inf x 0 partners).
const CLASSES: [Class; 10] = [Class::Bits, Class::Normal, Class::Uniform, Class::Heavy, Class::IllCond, Class::WideExp, Class::Subnormal, Class::Special, Class::Inf, Class::NaN];

/// Source of the guaranteed special operand of an Inf/NaN tile ('-' for the other classes).
fn gen_tile(r: &mut fastrand::Rng, cl: Class, m: usize, n: usize, ks: usize, acc16: bool) -> (Vec<u16>, Vec<u16>, Vec<u32>, char) {
    let f = P::out_fmt(acc16);
    let fb = |v: f64| -> u32 { if acc16 { f16_bits(v) as u32 } else { f32_bits(v) } };
    let rnd_sub16 = |r: &mut fastrand::Rng| -> u16 { r.u16(1..0x400) | if r.bool() { 0x8000 } else { 0 } };
    let rnd_subc = |r: &mut fastrand::Rng| -> u32 { if acc16 { rnd_sub16(r) as u32 } else { r.u32(1..0x800000) | if r.bool() { 0x80000000 } else { 0 } } };
    let special16 = |r: &mut fastrand::Rng| -> u16 { [0x7c00u16, 0xfc00, 0x7e00, 0x0000, 0x8000, 0x7c01 | r.u16(..0x3ff), 0x7bff, 0xfbff][r.usize(..8)] };
    let specialc = |r: &mut fastrand::Rng| -> u32 { if acc16 { special16(r) as u32 } else { [0x7f800000u32, 0xff800000, 0x7fc00000, 0, 0x80000000, 0x7f800001 | r.u32(..0x3fffff), 0x7f7fffff, 0xff7fffff][r.usize(..8)] } };
    let gv = |r: &mut fastrand::Rng| -> f64 { match cl {
        Class::Normal | Class::Subnormal | Class::Special | Class::IllCond | Class::Inf | Class::NaN => normal(r),
        Class::Uniform => r.f64() * 2.0 - 1.0,
        Class::Heavy => normal(r) + if r.f64() < 0.001 { 100.0 * normal(r) } else { 0.0 },
        Class::WideExp => normal(r) * 2f64.powi(r.i32(-14..=14)),
        Class::Bits => 0.0,
    } };
    let mut a: Vec<u16> = (0..m * ks).map(|_| if matches!(cl, Class::Bits) { r.u16(..) } else { f16_bits(gv(r)) }).collect();
    let mut b: Vec<u16> = (0..ks * n).map(|_| if matches!(cl, Class::Bits) { r.u16(..) } else { f16_bits(gv(r)) }).collect();
    let mut c: Vec<u32> = (0..m * n).map(|_| match cl {
        Class::Bits => if acc16 { r.u16(..) as u32 } else { r.u32(..) },
        Class::WideExp if !acc16 => f32_bits(normal(r) * 2f64.powi(r.i32(-40..=40))),
        _ => fb(gv(r)) }).collect();
    match cl {
        Class::Subnormal => {
            for x in a.iter_mut().chain(b.iter_mut()) { if r.f64() < 0.3 { *x = rnd_sub16(r); } }
            for x in c.iter_mut() { if r.f64() < 0.3 { *x = rnd_subc(r); } }
        }
        Class::Special => {
            for x in a.iter_mut().chain(b.iter_mut()) { if r.f64() < 0.01 { *x = special16(r); } }
            for x in c.iter_mut() { if r.f64() < 0.05 { *x = specialc(r); } }
        }
        Class::IllCond => {
            // c = -(sum of products) rounded to the accumulator format: heavy cancellation
            for i in 0..m { for j in 0..n {
                let col: Vec<u16> = (0..ks).map(|kk| b[kk * n + j]).collect();
                let row = &a[i * ks..(i + 1) * ks];
                let s = exact_round(row, &col, 0, f, Round::RNE);
                c[i * n + j] = if f.is_nan(s) { 0 } else { s ^ f.sign_bit() };
                if r.f64() < 0.25 { c[i * n + j] ^= 1; } // and off by one ulp
            } }
        }
        Class::Inf | Class::NaN => {
            let nan16 = |r: &mut fastrand::Rng| -> u16 { 0x7c00 | r.u16(1..0x400) | if r.bool() { 0x8000 } else { 0 } };
            let nanc = |r: &mut fastrand::Rng| -> u32 { if acc16 { nan16(r) as u32 } else { 0x7f80_0000 | r.u32(1..0x80_0000) | if r.bool() { 0x8000_0000 } else { 0 } } };
            let inf16 = |r: &mut fastrand::Rng| -> u16 { if r.bool() { 0x7c00 } else { 0xfc00 } };
            let infc = |r: &mut fastrand::Rng| -> u32 { f.inf(r.bool()) };
            let is_inf = matches!(cl, Class::Inf);
            let s16 = |r: &mut fastrand::Rng| -> u16 { if is_inf { inf16(r) } else { nan16(r) } };
            let sc = |r: &mut fastrand::Rng| -> u32 { if is_inf { infc(r) } else { nanc(r) } };
            // a second, optional special anywhere: opposite infinity, NaN, or a zero partner
            let extra16 = |r: &mut fastrand::Rng| -> u16 { [0x7c00u16, 0xfc00, 0x0000, 0x8000, nan16(r)][r.usize(..5)] };
            for x in a.iter_mut().chain(b.iter_mut()) { if r.f64() < 0.03 { *x = if r.bool() { 0 } else { 0x8000 }; } }
            let src = ['A', 'B', 'C'][r.usize(..3)];
            match src {
                'A' => for i in 0..m { a[i * ks + r.usize(..ks)] = s16(r); if r.f64() < 0.1 { a[i * ks + r.usize(..ks)] = extra16(r); } },
                'B' => for j in 0..n { b[r.usize(..ks) * n + j] = s16(r); if r.f64() < 0.1 { b[r.usize(..ks) * n + j] = extra16(r); } },
                _ => for x in c.iter_mut() { *x = sc(r); },
            }
            if src == 'C' { for i in 0..m { if r.f64() < 0.1 { a[i * ks + r.usize(..ks)] = extra16(r); } } }
            // guarantee: re-place the special if an extra overwrote it
            match src {
                'A' => for i in 0..m { let row = &mut a[i * ks..(i + 1) * ks]; if !row.iter().any(|&x| if is_inf { x & 0x7fff == 0x7c00 } else { F16.is_nan(x as u32) }) { row[0] = s16(r); } },
                'B' => for j in 0..n { if !(0..ks).any(|kk| { let x = b[kk * n + j]; if is_inf { x & 0x7fff == 0x7c00 } else { F16.is_nan(x as u32) } }) { b[j] = s16(r); } },
                _ => {}
            }
            return (a, b, c, src);
        }
        _ => {}
    }
    (a, b, c, '-')
}

/// Single-parameter perturbations of a fitted model (ablation: each should fail probe 8).
fn variants(m: &Model) -> Vec<(String, Model)> {
    let mut v: Vec<(String, Model)> = vec![];
    let mut add = |n: String, x: Model| v.push((n, x));
    if m.l > 1 { add(format!("L={}", m.l / 2), Model { l: m.l / 2, ..*m }); }
    add(format!("L={}", m.l * 2), Model { l: m.l * 2, ..*m });
    add(format!("F={}", m.f - 1), Model { f: m.f - 1, ..*m });
    add(format!("F={}", m.f + 1), Model { f: m.f + 1, ..*m });
    for t in [Trunc::RZ, Trunc::Floor, Trunc::Exact] { if t != m.trunc { add(format!("trunc={t:?}"), Model { trunc: t, ..*m }); } }
    add(format!("C={:?}", if m.c_mode == CMode::First { CMode::Last } else { CMode::First }), Model { c_mode: if m.c_mode == CMode::First { CMode::Last } else { CMode::First }, ..*m });
    add(format!("running sum exponent {}", if m.s_group_exp { "= leading bit" } else { "= group emax" }), Model { s_group_exp: !m.s_group_exp, ..*m });
    add(format!("running sum {}", if m.inter.is_some() { "exact" } else { "rounded to fp32 RNE" }), Model { inter: if m.inter.is_some() { None } else { Some((F32, Round::RNE)) }, ..*m });
    if m.c_mode == CMode::Last { add(format!("final add with F={}", m.f), Model { final_f: if m.final_f.is_some() { None } else { Some(m.f) }, ..*m }); }
    for r in [Round::RZ, Round::RNE, Round::RD] { if r != m.out32 { add(format!("fp32 rounding {r:?}"), Model { out32: r, ..*m }); } }
    for r in [Round::RZ, Round::RNE] { if r != m.out16 { add(format!("fp16 rounding {r:?}"), Model { out16: r, ..*m }); } }
    add(format!("fp16 output {}", if m.via32 { "direct" } else { "via fp32" }), Model { via32: !m.via32, ..*m });
    add(format!("ftz_in={}", !m.ftz_in), Model { ftz_in: !m.ftz_in, ..*m });
    add(format!("ftz_c={}", !m.ftz_c), Model { ftz_c: !m.ftz_c, ..*m });
    add(format!("ftz_out={}", !m.ftz_out), Model { ftz_out: !m.ftz_out, ..*m });
    add(format!("renorm={}", !m.renorm), Model { renorm: !m.renorm, ..*m });
    add(format!("zero_in_emax={}", !m.zero_in_emax), Model { zero_in_emax: !m.zero_in_emax, ..*m });
    if m.c_mode == CMode::First { for d in [-1, 1] { add(format!("c_eadj={}", m.c_eadj + d), Model { c_eadj: m.c_eadj + d, ..*m }); } }
    if let Some((bp, bc)) = m.ones {
        add("ones=None".into(), Model { ones: None, ..*m });
        for (x, y) in [(0, bc), (bp, 0), (bp, bc - 1), (bp, bc + 1), (bp - 1, bc)] { add(format!("ones=({x},{y})"), Model { ones: Some((x, y)), ..*m }); }
    }
    if let Some((fm, _)) = m.inter {
        for r in [Round::RZ, Round::RD] { add(format!("running sum rounded {r:?}"), Model { inter: Some((fm, r)), ..*m }); }
        let other = if fm == F32 { F16 } else { F32 };
        add(format!("running sum rounded to {}", other.name()), Model { inter: Some((other, Round::RNE)), ..*m });
    }
    if m.nan_prod.is_some() { add("NaN rule: one fixed encoding".into(), Model { nan_prod: None, ..*m }); }
    add(format!("inf/NaN resolved {}", if m.special_per_group { "per step (IEEE)" } else { "per group" }), Model { special_per_group: !m.special_per_group, ..*m });
    for z in [ZeroSign::Ieee, ZeroSign::AlwaysPos, ZeroSign::PosAll] { if z != m.zero_sign { add(format!("zero sign {z:?}"), Model { zero_sign: z, ..*m }); } }
    v
}

fn p8(p: &P) -> Result<()> {
    let (m, n) = (p.m as usize, p.n as usize);
    let per_tile = m * n;
    let nt = p.n_cases.div_ceil(per_tile);
    for acc16 in accs(p) {
        let f = P::out_fmt(acc16);
        let mdl = p.model(acc16);
        let vars = variants(&mdl);
        let mut vbad = vec![0usize; vars.len()];
        // the same counts restricted to cases whose inputs (A row, B column, C) hold no inf or NaN
        let mut vbad_fin = vec![0usize; vars.len()];
        let (mut total, mut total_fin) = (0usize, 0usize);
        say!("== {} model {:?}", f.name(), mdl);
        for steps in [1u32, 4] {
            let ks = p.ks(steps);
            for (ci, &cl) in CLASSES.iter().enumerate() {
                if steps == 4 && !matches!(cl, Class::Bits | Class::Normal | Class::WideExp | Class::IllCond | Class::Special | Class::Inf | Class::NaN) { continue; }
                let mut r = fastrand::Rng::with_seed(p.o_seed * 1000 + ci as u64 * 10 + steps as u64 + if acc16 { 500 } else { 0 });
                let (mut a, mut b, mut c, mut srcs) = (vec![], vec![], vec![], vec![]);
                for _ in 0..nt { let (x, y, z, s) = gen_tile(&mut r, cl, m, n, ks, acc16); a.extend(x); b.extend(y); c.extend(z); srcs.push(s); }
                let d = p.tiles(acc16, steps, nt, &a, &b, &c)?;
                let (mut bad, mut nan_pat, mut rne_hits, mut rz_hits) = (0usize, std::collections::BTreeMap::new(), 0usize, 0usize);
                let mut nan_only = 0usize;
                // per source of the guaranteed operand: (cases, cases containing inf, cases containing NaN, strict mismatches)
                let mut by_src: std::collections::BTreeMap<char, [usize; 4]> = std::collections::BTreeMap::new();
                let mut shown = 0;
                for t in 0..nt { for i in 0..m { for j in 0..n {
                    let row = &a[t * m * ks + i * ks..t * m * ks + (i + 1) * ks];
                    let col: Vec<u16> = (0..ks).map(|kk| b[t * ks * n + kk * n + j]).collect();
                    let cv = c[t * m * n + i * n + j]; let dv = d[t * m * n + i * n + j];
                    let mv = mdl.eval(row, &col, cv, f, p.k as usize);
                    let has_inf = row.iter().chain(&col).any(|&x| x & 0x7fff == 0x7c00) || cv & !f.sign_bit() == f.inf(false);
                    let has_nan = row.iter().chain(&col).any(|&x| F16.is_nan(x as u32)) || f.is_nan(cv);
                    let e = by_src.entry(srcs[t]).or_insert([0; 4]);
                    e[0] += 1; e[1] += has_inf as usize; e[2] += has_nan as usize; e[3] += !same(mv, dv, f) as usize;
                    if !same(mv, dv, f) && same_up_to_nan(mv, dv, f) { nan_only += 1; }
                    if f.is_nan(dv) { *nan_pat.entry(dv).or_insert(0usize) += 1; }
                    if exact_round(row, &col, cv, f, Round::RNE) == dv { rne_hits += 1; }
                    if exact_round(row, &col, cv, f, Round::RZ) == dv { rz_hits += 1; }
                    let fin = !has_inf && !has_nan; total_fin += fin as usize;
                    for (vi, (_, vm)) in vars.iter().enumerate() { if !same(vm.eval(row, &col, cv, f, p.k as usize), dv, f) { vbad[vi] += 1; vbad_fin[vi] += fin as usize; } }
                    if !same(mv, dv, f) {
                        bad += 1;
                        if shown < 6 { shown += 1;
                            say!("   MISMATCH tile {t} ({i},{j}): device {} model {} exactRNE {}", fx(dv, f), fx(mv, f), fx(exact_round(row, &col, cv, f, Round::RNE), f));
                            say!("     a = {}", row.iter().map(|x| format!("{x:04x}")).collect::<Vec<_>>().join(" "));
                            say!("     b = {}", col.iter().map(|x| format!("{x:04x}")).collect::<Vec<_>>().join(" "));
                            say!("     c = {}", fx(cv, f));
                        }
                    }
                } } }
                let tot = nt * per_tile; total += tot;
                say!("{} steps={steps} K={ks} class {:10}: {tot} cases, model mismatches {bad} (strict bits; {nan_only} of them differ only in the NaN encoding), device == exact-RNE in {rne_hits}, == exact-RZ in {rz_hits}, NaN outputs {:?}",
                    f.name(), format!("{cl:?}"), {
                        // the 8 most frequent encodings, then how many other distinct ones
                        let mut v: Vec<(u32, usize)> = nan_pat.iter().map(|(&k, &n)| (k, n)).collect();
                        v.sort_by(|x, y| y.1.cmp(&x.1).then(x.0.cmp(&y.0)));
                        let mut s: Vec<String> = v.iter().take(8).map(|(k, n)| format!("{k:x}:{n}")).collect();
                        if v.len() > 8 { s.push(format!("+{} other distinct encodings ({} results)", v.len() - 8, v[8..].iter().map(|x| x.1).sum::<usize>())); }
                        s
                    });
                say!("    by source of the guaranteed special: {}", by_src.iter().map(|(s, v)| format!("{s}: {} cases, {} with inf, {} with NaN, {} mismatches", v[0], v[1], v[2], v[3])).collect::<Vec<_>>().join("; "));
            }
        }
        say!("== {} ablation: each fitted parameter changed alone, mismatches over all {} cases above, and over the {} of them with finite inputs only (no inf/NaN in A row, B column or C)", f.name(), total, total_fin);
        say!("  {:40} {:>9} {:>9}", "variant", "all", "finite");
        for (vi, (name, _)) in vars.iter().enumerate() { say!("  {:40} {:>9} {:>9}", name, vbad[vi], vbad_fin[vi]); }
    }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Probe 9 helper: build and dispatch each configuration once (run under the driver's shader dump).
fn isa(p: &P) -> Result<()> {
    for acc16 in accs(p) { for steps in [1u32, 4] {
        let ks = p.ks(steps);
        let cs = Case { a: vec![f16_bits(1.0); ks], b: vec![f16_bits(1.0); ks], c: if acc16 { 0 } else { 0 } };
        let d = p.dots(acc16, steps, &[cs])?;
        say!("{} steps={steps}: d={}", P::out_fmt(acc16).name(), fx(d[0], P::out_fmt(acc16)));
    } }
    Ok(())
}

// ---------------------------------------------------------------------------------------------
// Ad-hoc cases from a file, one per line: `f32|f16 STEPS C [i:a:b ...]` with C, a, b as hex bit
// patterns or decimal values (fp16 for a, b; accumulator format for C); `#` starts a comment.
fn cases_file(p: &P, path: &str) -> Result<()> {
    let txt = std::fs::read_to_string(path)?;
    // hex bit patterns must fit the format (fp16: 16 bits); decimal values must be exact in it
    let num = |s: &str, f: Fmt| -> Result<u32> { if let Some(h) = s.strip_prefix("0x") {
        let x = u32::from_str_radix(h, 16)?;
        if f == F16 && x > 0xffff { bail!("0x{x:x} does not fit in 16 bits (fp16)"); }
        Ok(x)
    } else {
        let v: f64 = s.parse()?;
        let x = if f == F16 { f16_bits(v) as u32 } else { f32_bits(v) };
        if to_f64(x, f) != v && !v.is_nan() { bail!("{v} is not exact in {}", f.name()); }
        Ok(x) } };
    // parse all lines (any malformed line is an error), then run them batched per (accumulator, steps)
    let mut parsed: Vec<(String, bool, u32, Case)> = vec![];
    for (ln, line) in txt.lines().enumerate() {
        let (body, note) = match line.split_once('#') { Some((b, n)) => (b.trim(), format!("  # {}", n.trim())), None => (line.trim(), String::new()) };
        if body.is_empty() { continue; }
        let bad = |why: &str| anyhow!("{path}:{}: {why}: '{body}'", ln + 1);
        let w: Vec<&str> = body.split_whitespace().collect();
        if w.len() < 3 { return Err(bad("expected `f32|f16 STEPS C [i:a:b ...]`")); }
        let acc16 = match w[0] { "f32" => false, "f16" => true, _ => return Err(bad("accumulator must be f32 or f16")) };
        if acc16 && !p.has16 { return Err(bad("this device/shape has no fp16-accumulator entry")); }
        let f = P::out_fmt(acc16);
        let steps: u32 = w[1].parse().map_err(|_| bad("STEPS is not a number"))?;
        if !(1..=64).contains(&steps) { return Err(bad("STEPS must be 1..=64")); }
        let c = num(w[2], f).map_err(|e| bad(&format!("C: {e}")))?;
        let ks = p.ks(steps);
        let mut a = vec![0u16; ks]; let mut b = vec![0u16; ks];
        for t in &w[3..] {
            let q: Vec<&str> = t.split(':').collect();
            if q.len() != 3 { return Err(bad("product must be i:a:b")); }
            let i: usize = q[0].parse().map_err(|_| bad("product index"))?;
            if i >= ks { return Err(bad(&format!("product index {i} >= K*STEPS = {ks}"))); }
            a[i] = num(q[1], F16).map_err(|e| bad(&format!("a: {e}")))? as u16; b[i] = num(q[2], F16).map_err(|e| bad(&format!("b: {e}")))? as u16;
        }
        parsed.push((format!("{body}{note}"), acc16, steps, Case { a, b, c }));
    }
    // dispatch every (accumulator, steps) combination that occurs; a row without a device
    // result is an error, never a pass
    let mut res: Vec<Option<u32>> = vec![None; parsed.len()];
    let mut groups: Vec<(bool, u32)> = parsed.iter().map(|x| (x.1, x.2)).collect();
    groups.sort(); groups.dedup();
    for (acc16, steps) in groups {
        let idx: Vec<usize> = (0..parsed.len()).filter(|&i| parsed[i].1 == acc16 && parsed[i].2 == steps).collect();
        let cs: Vec<Case> = idx.iter().map(|&i| Case { a: parsed[i].3.a.clone(), b: parsed[i].3.b.clone(), c: parsed[i].3.c }).collect();
        let d = p.dots(acc16, steps, &cs)?;
        if d.len() != idx.len() { bail!("{} results for {} cases", d.len(), idx.len()); }
        for (j, &i) in idx.iter().enumerate() { res[i] = Some(d[j]); }
    }
    let mdl = |acc16: bool| p.model(acc16);
    let (mut bad, mut missing) = (0, 0);
    for (i, (line, acc16, _, cs)) in parsed.iter().enumerate() {
        let f = P::out_fmt(*acc16);
        let ex = match exact(&cs.a, &cs.b, cs.c, f) { Ok((w, _)) => format!("{:e}", w.to_f64_approx()), Err(o) => format!("{o:?}") };
        let m = mdl(*acc16).eval(&cs.a, &cs.b, cs.c, f, p.k as usize);
        match res[i] {
            None => { missing += 1; say!("{line} | d=<not run> exact={ex} model=0x{m:x} NO DEVICE RESULT"); }
            Some(d) => {
                if !same(m, d, f) { bad += 1; }
                say!("{line} | d=0x{d:x} exact={ex} model=0x{m:x}{}", if same(m, d, f) { "" } else { " MISMATCH" });
            }
        }
    }
    say!("# {} cases, {} model mismatches, {} without a device result", parsed.len(), bad, missing);
    if missing > 0 { bail!("{missing} case(s) have no device result"); }
    Ok(())
}

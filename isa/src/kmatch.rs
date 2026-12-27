//! Item 4 output equality: every 780M `kmatch` case of item 4 (probes `kmatch_cases(true)`,
//! same seeds, same data, same dispatch as probes `run_conv`), the pack ISA (pack-8x8, the local
//! size probes uses) and the case's conv ISA interpreted on concrete data. Every image store is
//! compared bit for bit with item 4's emulator (`probes::conv::emulate`, fitted rdna3 model);
//! every work group of each dispatch runs, and the digest of the whole output image (unwritten
//! texels = probes' sentinel 0x7d5a) is compared with the device digest saved in `kmatch.txt`.

use std::collections::{BTreeMap, HashMap};
use std::fmt::Write as _;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;

use probes::conv::*;

use crate::machine::*;
use crate::run::*;
use crate::setup::*;

pub const SEED: u64 = 20261215;

fn digest16(v: &[u16]) -> String {
    let b: Vec<u8> = v.iter().flat_map(|x| x.to_le_bytes()).collect();
    probes::sha256::hex(&probes::sha256::sha256(&b))[..16].to_string()
}

/// Saved device digests (kmatch.txt, column "device digest") by case index.
pub fn saved_digests(text: &str) -> HashMap<usize, String> {
    let mut m = HashMap::new();
    for l in text.lines() {
        let f: Vec<&str> = l.split('|').map(|x| x.trim()).collect();
        if f.len() >= 14 {
            if let Ok(i) = f[0].parse::<usize>() {
                m.insert(i, f[10].to_string());
            }
        }
    }
    m
}

pub struct KOut {
    pub line: String,
    pub fails: Vec<String>,
    pub digest_ok: bool,
}

pub fn run_kcase(cat: &Catalog, ci: usize, kc: &probes::cases::KCase, saved: Option<&String>) -> R<KOut> {
    let (s, v) = (&kc.s, &kc.v);
    let name = format!("k{ci:02}");
    let case = cat.case(&name)?;
    let prog = cat.prog(&case.isa)?;
    let pk = cat.case("pack-8x8")?;
    let pprog = cat.prog(&pk.isa)?;
    let dat = gen_data(s, kc.dist, kc.bias, SEED.wrapping_add(1000 * ci as u64));
    let (n4, c4, pk4) = (s.n4(), s.c4(), s.packed_k4(v));
    let (wo, ho) = (s.w_out(), s.h_out());
    let bias_texels = s.cout.div_ceil(8) * 2;
    let mut bias = vec![0u16; bias_texels * 4];
    for n in 0..s.cout {
        bias[n] = dat.bias_at(n);
    }
    let mut env = DataEnv {
        s,
        d: &dat,
        packed: vec![0xA5A5; pk4 * n4 * 16],
        bias,
        ubos: HashMap::new(),
        out: HashMap::new(),
        conv_mode: false,
        twice: 0,
        packed_w: vec![0; pk4 * n4 * 16],
    };
    // pack: local (8, 8), grid (ceil(N4/8), ceil(pk4/8)), push dims0 = (C_out, C_in, K_h, K_w),
    // dims1.x = pk4 (probes run_conv)
    let (lx, ly) = (8usize, 8usize);
    if [pk.wg[0] as usize, pk.wg[1] as usize] != [lx, ly] {
        return Err("pack-8x8 ISA local size".into());
    }
    let mut fails = Vec::new();
    for gy in 0..pk4.div_ceil(ly) {
        for gx in 0..n4.div_ceil(lx) {
            let o = run_pack_wg(&pprog, pk, [s.cout as u32, s.cin as u32, s.kh as u32, s.kw as u32, pk4 as u32], [gx as u32, gy as u32], dat.wt.len() as u64 * 2, (pk4 * n4 * 32) as u64, &mut env, false)
                .map_err(|e| format!("{name}: pack wg ({gx},{gy}): {e}"))?;
            if !o.diags.is_empty() {
                fails.push(format!("pack diagnostics {:?}", &o.diags[..o.diags.len().min(3)]));
            }
        }
    }
    let unpacked = env.packed_w.iter().filter(|x| **x == 0).count();
    let packed_twice = env.packed_w.iter().filter(|x| **x > 1).count();
    if unpacked + packed_twice > 0 {
        fails.push(format!("pack: {unpacked} halves of the packed buffer not written, {packed_twice} written more than once"));
    }
    // conv
    env.conv_mode = true;
    env.ubos.insert(6, [s.w as u32, s.h as u32, s.cin as u32, 1]);
    env.ubos.insert(7, [wo as u32, ho as u32, s.cout as u32, 1]);
    let d = ConvDims {
        in_w: s.w as u64,
        in_h: s.h as u64,
        cin: s.cin as u64,
        wout: wo as u64,
        hout: ho as u64,
        cout: s.cout as u64,
        n4: n4 as u64,
        c4: c4 as u64,
        packed_len: (pk4 * n4 * 4) as u64,
        bias_w: bias_texels as u64,
    };
    if case.spec != vec![v.wg_size(), 1, 1, 0, 0, 0, 0, 0, s.cin as u32, s.kh as u32, s.kw as u32, s.dil.0 as u32, s.dil.1 as u32] {
        return Err(format!("{name}: dumped spec constants {:?} differ from the case", case.spec));
    }
    let all_push = [s.stride.0 as u32, s.stride.1 as u32, s.pad.0 as u32, s.pad.1 as u32, 0, 0, 1.0f32.to_bits()];
    let push = &all_push[..(case.sgprs - 10) as usize];
    let wc = wg_count(v, s.cout, s.m(), 65535);
    // every work group of the dispatch
    let wgs: Vec<[u32; 3]> = (0..wc[2]).flat_map(|z| (0..wc[1]).flat_map(move |y| (0..wc[0]).map(move |x| [x, y, z]))).collect();
    let mut insts = 0u64;
    let mut den = (0u64, 0u64);
    for wg in &wgs {
        let o = run_conv_wg(&prog, case, &d, push, wc, *wg, &mut env, false).map_err(|e| format!("{name} wg {wg:?}: {e}"))?;
        insts += o.stats.insts;
        den.0 += o.stats.denorm_f32;
        den.1 += o.stats.denorm_f16;
        if !o.diags.is_empty() {
            fails.push(format!("wg {wg:?}: diagnostics {:?}", &o.diags[..o.diags.len().min(3)]));
        }
    }
    // compare every store with the emulator
    let (emu, _) = emulate(&probes::fitted::rdna3(), v, s, &dat);
    let mut out = vec![0x7d5au16; wo * ho * n4 * 4];
    let mut bad = 0usize;
    // in output order (z, y, x), so the listed differences do not depend on hash order
    let mut texels: Vec<_> = env.out.iter().collect();
    texels.sort_by_key(|((x, y, z), _)| (*z, *y, *x));
    for ((x, y, z), t) in texels {
        for j in 0..4 {
            let i = ((*z as usize * ho + *y as usize) * wo + *x as usize) * 4 + j;
            out[i] = t[j];
            if t[j] != emu[i] {
                bad += 1;
                if fails.len() < 10 {
                    fails.push(format!("texel ({x},{y},{z}) lane {j}: ISA {:04x}, emulator {:04x}", t[j], emu[i]));
                }
            }
        }
    }
    // which texels the chosen work groups must write: the M tiles they cover, all channels
    let mut expect = 0usize;
    for wg in &wgs {
        let tile = wg[1] as usize + wg[2] as usize * wc[1] as usize;
        let m0 = tile * v.tile_m as usize;
        let m1 = (m0 + v.tile_m as usize).min(s.m());
        let n0 = wg[0] as usize * v.tile_n as usize / 4;
        let n1 = (n0 + v.tile_n as usize / 4).min(n4);
        expect += m1.saturating_sub(m0) * n1.saturating_sub(n0);
    }
    if env.out.len() != expect {
        fails.push(format!("{} texels stored, the work groups' tiles have {expect}", env.out.len()));
    }
    if env.twice > 0 {
        fails.push(format!("{} texels stored twice", env.twice));
    }
    if bad > 0 {
        fails.push(format!("{bad} lanes differ from the emulator"));
    }
    let dg = digest16(&out);
    let digest_ok = saved == Some(&dg);
    if !digest_ok {
        fails.push(format!("digest {dg} != saved device digest {saved:?}"));
    }
    let line = format!(
        "{name} | {} | {} | dist {} bias {} | grid {wc:?} | ISA {} | work groups run {}/{} | packed halves unwritten {unpacked} | texels stored {} | lanes compared {} | differ from emulator {bad} | {} | insts {insts} | denormal f32/f16 results {}/{} | {}",
        v.name,
        s.label(),
        kc.dist.name(),
        if kc.bias { "on" } else { "off" },
        case.isa,
        wgs.len(),
        wc[0] * wc[1] * wc[2],
        env.out.len(),
        env.out.len() * 4,
        if digest_ok { format!("digest {dg} = saved device digest") } else { format!("digest {dg} != saved {saved:?}") },
        den.0,
        den.1,
        if fails.is_empty() { "ok" } else { "FAIL" }
    );
    Ok(KOut { line, fails, digest_ok })
}

pub fn kmatch(args: &[String]) -> R<()> {
    let only: Vec<usize> = args.iter().filter_map(|a| a.strip_prefix('k').and_then(|x| x.parse().ok())).collect();
    let dir = results_dir();
    let saved = saved_digests(&std::fs::read_to_string(dir.join("kmatch.txt")).map_err(|e| e.to_string())?);
    let cases = probes::cases::kmatch_cases(true);
    let todo: Vec<usize> = (0..cases.len()).filter(|i| only.is_empty() || only.contains(i)).collect();
    let next = AtomicUsize::new(0);
    let results: Mutex<BTreeMap<usize, R<KOut>>> = Mutex::new(BTreeMap::new());
    let threads = crate::run::threads().min(todo.len().max(1));
    std::thread::scope(|sc| {
        for _ in 0..threads {
            sc.spawn(|| {
                let cat = match Catalog::load(&dir) {
                    Ok(c) => c,
                    Err(e) => {
                        results.lock().unwrap().insert(usize::MAX, Err(e));
                        return;
                    }
                };
                loop {
                    let k = next.fetch_add(1, Ordering::SeqCst);
                    if k >= todo.len() {
                        break;
                    }
                    let ci = todo[k];
                    let t0 = std::time::Instant::now();
                    let r = run_kcase(&cat, ci, &cases[ci], saved.get(&ci));
                    eprintln!("k{ci:02}: {} ({:.1}s)", r.as_ref().map(|o| if o.fails.is_empty() { "ok" } else { "FAIL" }).unwrap_or("error"), t0.elapsed().as_secs_f64());
                    results.lock().unwrap().insert(ci, r);
                }
            });
        }
    });
    let results = results.into_inner().unwrap();
    let mut rep = String::new();
    let _ = writeln!(rep, "# item 9 / 4: interpreted 780M ISA (pack-8x8 + conv) on item 4's kmatch cases vs item 4's emulator and the saved device digests (kmatch.txt)");
    let _ = writeln!(rep, "# data: probes gen_data, seed {SEED} + 1000 * case; every work group of every dispatch");
    let mut nfail = 0;
    let (mut nall, mut ndig, mut lanes) = (0, 0, 0usize);
    for (ci, r) in &results {
        match r {
            Ok(o) => {
                let _ = writeln!(rep, "{}", o.line);
                for f in &o.fails {
                    let _ = writeln!(rep, "    {f}");
                }
                if !o.fails.is_empty() {
                    nfail += 1;
                }
                nall += 1;
                if o.digest_ok {
                    ndig += 1;
                }
                lanes += o.line.split("lanes compared ").nth(1).and_then(|x| x.split(' ').next()).and_then(|x| x.parse::<usize>().ok()).unwrap_or(0);
            }
            Err(e) => {
                nfail += 1;
                let _ = writeln!(rep, "k{ci:02} ERROR {e}");
            }
        }
    }
    let _ = writeln!(rep, "# {} cases, {lanes} output lanes compared with the emulator, {nall} cases ran every work group, {ndig} of them digest = saved device digest; failing cases: {nfail}", results.len());
    print!("{rep}");
    if only.is_empty() {
        std::fs::write(dir.join("kmatch-isa-run.txt"), &rep).map_err(|e| e.to_string())?;
    }
    if nfail > 0 {
        return Err(format!("{nfail} failing cases"));
    }
    Ok(())
}

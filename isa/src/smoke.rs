//! Development driver: run the ISA of one tv case on its work groups and print what happened.

use std::collections::BTreeSet;

use crate::machine::*;
use crate::run::*;
use crate::setup::*;

pub fn smoke(args: &[String]) -> R<()> {
    let name = args.first().ok_or("case name")?;
    let cat = Catalog::load(&results_dir())?;
    let root = tv::check::repo_root();
    let cases = tv::check::parse_cases(&std::fs::read_to_string(root.join("tv/shapes.txt")).map_err(|e| e.to_string())?)?;
    let c = cases.iter().find(|c| &c.name == name).ok_or("no such case")?;
    let lean = tv::check::Lean { exe: root.join("lean/.lake/build/bin/tvgen") };
    let meta = lean.meta(c)?;
    let s = c.shape;
    let ci = cat.case(name)?;
    let prog = cat.prog(&ci.isa)?;
    let pk = cat.case("pack-8x4")?;
    let pprog = cat.prog(&pk.isa)?;
    let mut env = LabelEnv::new(s.cin as u64, (s.kh * s.kw) as u64);
    // pack: the whole padded grid (small cases)
    let lx = 8u64;
    let ly = 4u64;
    let x_full = meta.n4.div_ceil(lx) * lx;
    let y_end = meta.p.div_ceil(ly) * ly;
    let src_len = s.cout as u64 * s.cin as u64 * (s.kh * s.kw) as u64 * 2;
    let dst_len = meta.p * meta.n4 * 4 * 8;
    let mut npe = 0;
    for gx in 0..x_full / lx {
        for gy in 0..y_end / ly {
            let o = run_pack_wg(&pprog, pk, [s.cout, s.cin, s.kh, s.kw, meta.p as u32], [gx as u32, gy as u32], src_len, dst_len, &mut env, true)?;
            npe += o.events.len();
        }
    }
    println!("pack: {npe} events, packed bytes {}, twice {}", env.packed.len(), env.pack_twice.len());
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
    let npush = ci.sgprs - 10;
    let all = [s.sh, s.sw, s.ph, s.pw, 0.5f32.to_bits(), 6.0f32.to_bits(), 0.25f32.to_bits()];
    let push: Vec<u32> = all[..npush as usize].to_vec();
    let grid = [meta.grid[0] as u32, meta.grid[1] as u32, meta.grid[2] as u32];
    for wg in tv::check::pick_wgs(&meta) {
        let o = run_conv_wg(&prog, ci, &d, &push, grid, wg, &mut env, true)?;
        let ivs: BTreeSet<u32> = o.events.iter().map(|e| e.iv).collect();
        println!("wg {wg:?}: {} events, intervals {:?}, insts {}, diags {}, denorm f32 {} f16 {}", o.events.len(), ivs, o.stats.insts, o.diags.len(), o.stats.denorm_f32, o.stats.denorm_f16);
        for e in o.events.iter().filter(|e| matches!(e.ev, Ev::ImSt { .. })).take(2) {
            println!("  {e:?}");
        }
    }
    println!("labels coded: {}", env.coder.count());
    Ok(())
}

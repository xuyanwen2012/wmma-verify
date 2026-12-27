//! Item 9 regression tests on the saved dumps (isa/results/780m/2026-12-16): small cases of
//! checks 3, 4 and 5, a mutant of each kind of check, and a perturbation of tv's log.

use std::collections::HashSet;
use std::rc::Rc;

use isa::compare::BarPairs;
use isa::mutants::{Out, line_shift, load_mutants, mutate, perturbations};
use isa::run::{Catalog, results_dir};
use isa::setup::Coder;
use isa::statics::{Inputs, check_isa, check_isa_pairs};
use isa::tvcheck::{Ctx, run_case, run_case_opts};

#[test]
fn index_coding_is_distinct_normal_f16() {
    let mut c = Coder::default();
    let mut seen = HashSet::new();
    for i in 0..61440 {
        let (b, _) = c.code(&format!("x{i}")).unwrap();
        let e = (b >> 10) & 0x1f;
        assert!(e != 0 && e != 31, "code {b:04x} not a normal f16");
        assert!(seen.insert(b));
    }
    // the first codes are near 1.0, the same label gets the same code, the coding is finite
    assert_eq!(c.code("x0").unwrap().0, 0x3c00);
    assert!(c.code("one too many").is_err());
}

fn tv_case(cx: &Ctx, name: &str) -> isa::tvcheck::CaseRun {
    let c = cx.amd_cases().into_iter().find(|c| c.name == name).unwrap();
    let mut pairs = BarPairs::default();
    let r = run_case(cx, &c, &mut pairs, None).unwrap();
    assert!(pairs.check().is_empty());
    r
}

#[test]
fn check3_uearly32_matches_and_perturbations_fail() {
    let cx = Ctx::new().unwrap();
    let r = tv_case(&cx, "uearly32");
    assert_eq!(r.cmp.nfail, 0, "{:?}", r.cmp.fails);
    for p in perturbations() {
        // each on its own case, on the conv's or the pack's log (t27: aepi4, t28: the pack)
        let c = cx.amd_cases().into_iter().find(|c| c.name == p.case).unwrap();
        let mut pairs = BarPairs::default();
        let (conv, pack) = if p.pack { (None, Some(&*p.f)) } else { (Some(&*p.f), None) };
        let r = run_case_opts(&cx, &c, &mut pairs, conv, pack).unwrap();
        assert_eq!(r.cmp.nfail + pairs.check().len() > 0, p.must_fail, "{} {}", p.id, p.what);
    }
}

/// The mutants that are wrong only in a branch no work group of checks 3 and 4 takes must be wrong
/// there: on work group [1234, 0, 0] of ulim3 (the same ISA, no early return) the shipped text
/// matches tv's log and every such mutant differs from it or stops the interpreter. A guard no
/// work group can satisfy (s10 = 16 * WorkgroupId.x there, once compared with 1234) fails this.
#[test]
fn untested_branch_mutants_are_reachable() {
    isa::machine::FUEL.store(200_000_000, std::sync::atomic::Ordering::Relaxed);
    let ms: Vec<_> = load_mutants().unwrap().into_iter().filter(|m| m.class.starts_with("untested branch")).collect();
    assert!(ms.len() >= 18 && ms.iter().all(|m| m.new.starts_with("s_cmp_eq_i32 s10, 0x4d20 && ")));
    let run = |t: Option<&isa::mutants::Mutant>| {
        let cx = Ctx::new().unwrap();
        let mut c = cx.amd_cases().into_iter().find(|c| c.name == "ulim3").unwrap();
        c.wgs = vec![[1234, 0, 0]];
        if let Some(m) = t {
            let x = mutate(&cx.cat.text(&m.isa).unwrap(), m).unwrap();
            cx.cat.texts.borrow_mut().insert(m.isa.clone(), Rc::new(x));
        }
        run_case(&cx, &c, &mut BarPairs::default(), None).map(|r| r.cmp.nfail)
    };
    assert_eq!(run(None), Ok(0));
    let next = std::sync::atomic::AtomicUsize::new(0);
    std::thread::scope(|sc| {
        for _ in 0..4 {
            sc.spawn(|| {
                while let Some(m) = ms.get(next.fetch_add(1, std::sync::atomic::Ordering::Relaxed)) {
                    let r = run(Some(m));
                    eprintln!("{} on ulim3 work group [1234, 0, 0]: {}", m.id, match &r {
                        Ok(n) => format!("{n} differences"),
                        Err(e) => format!("ERROR {e}"),
                    });
                    assert_ne!(r, Ok(0), "{}: its branch does nothing on work group [1234, 0, 0]", m.id);
                    // for its destination, not for a descriptor the branch does not have
                    assert!(m.id != "m75" || r.is_err_and(|e| e.contains("s_buffer_load_b64 exec") && e.contains("(8.1)")), "m75");
                }
            });
        }
    });
}

#[test]
fn check4_k02_all_work_groups_equal_device() {
    let dir = results_dir();
    let cat = Catalog::load(&dir).unwrap();
    let saved = isa::kmatch::saved_digests(&std::fs::read_to_string(dir.join("kmatch.txt")).unwrap());
    let cases = probes::cases::kmatch_cases(true);
    let o = isa::kmatch::run_kcase(&cat, 2, &cases[2], saved.get(&2)).unwrap();
    assert!(o.fails.is_empty() && o.digest_ok, "{:?}", o.fails);
}

#[test]
fn check5_shipped_ok_and_mutants_caught() {
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let isa = "1cfd5c4b8414abf5";
    let c = cat.case("uearly32").unwrap();
    let r = check_isa(&inp, isa, c, &cat.prog(isa).unwrap()).unwrap();
    assert!(r.fails.is_empty(), "{:?}", r.fails);
    let ms = load_mutants().unwrap();
    // static check letter each of these mutants must trip
    // m38: K-loop back edge dropped (review blocker 2); m39-m42: WMMA A / D / C / B identity
    // (review blocker 3, m40 = the stale accumulator stored)
    // review round 2: m17 inverted early return (blocker 3, the work-group condition of each
    // barrier word); m44-m47 element identity and final-part addresses (blocker 2); m48 EXEC = 0
    // at the WMMAs, a (c) failure (it inserts a line, so the barrier pairing is shifted as
    // `isa mutants` does)
    for (id, k) in [
        ("m01", 'b'),
        ("m04", 'a'),
        ("m05", 'a'),
        ("m07", 'c'),
        ("m08", 'c'),
        ("m17", 'a'),
        ("m31", 'd'),
        ("m38", 'a'),
        ("m39", 'c'),
        ("m40", 'c'),
        ("m41", 'c'),
        ("m42", 'c'),
        ("m44", 'c'),
        ("m45", 'c'),
        ("m46", 'c'),
        ("m47", 'c'),
        ("m48", 'c'),
        // review round 3: a path that never ends (blocker 2), a final part overwritten before
        // the barrier (blocker 3), EXEC set by a 64-bit move in the drain loop (blocker 1)
        ("m49", 'a'),
        ("m50", 'c'),
        ("m51", 'd'),
        // review round 3, adjacent holes: an unaligned store over half of two final parts, a
        // DS atomic on a final part (a DS form not modelled)
        ("m52", 'c'),
        ("m53", 'c'),
        // review round 4: final parts stored after their barrier, EXEC restored from the high
        // half of a 64-bit copy before an endless loop, an endless pack shader
        ("m54", 'c'),
        ("m55", 'a'),
        ("m56", 'a'),
        // close-out: wrong only in a branch no test work group takes, so check 5 alone can see
        // them: instructions the checks have no semantics for (EXEC as a carry-out, a swap), the
        // halves of a final part exchanged, a negated B element, EXEC from null and from
        // EXEC_HI, WMMA neg_lo, v_readfirstlane under EXEC = 0, a saturating add, a full EXEC
        // copied to null, to itself and to EXEC_HI, the VGPRs deallocated before their last use,
        // WMMA D over its A, a VOPD writing one VGPR twice, a misaligned LDS read
        ("m57", 'u'),
        ("m58", 'u'),
        ("m59", 'c'),
        ("m60", 'c'),
        ("m61", 'c'),
        ("m62", 'c'),
        ("m63", 'u'),
        ("m64", 'd'),
        ("m65", 'd'),
        ("m66", 'c'),
        ("m67", 'c'),
        ("m68", 'c'),
        ("m69", 'c'),
        ("m70", 'u'),
        ("m71", 'u'),
        ("m72", 'u'),
        ("m73", 'd'),
        // close-out, second review: VCC read by v_dual_cndmask_b32 while a load writes it, a
        // scalar load into EXEC, a VOPD in a wave64
        ("m74", 'b'),
        ("m75", 'u'),
        ("m76", 'u'),
        // close-out, third review: modifiers the parser keeps and nobody read: an immediate offset
        // next to the SGPR offset of a scalar load (uniform buffer, extents of the early return,
        // descriptors), and unorm left out of an image load and store
        ("m77", 'u'),
        ("m78", 'u'),
        ("m79", 'u'),
        ("m80", 'u'),
        ("m81", 'u'),
        // close-out, fourth review: list elements the guide forbids: the destination bit of a
        // pack's op_sel, and op_sel / op_sel_hi = 1 for a constant source of a packed operation
        ("m82", 'u'),
        ("m83", 'u'),
        ("m84", 'u'),
    ] {
        let m = ms.iter().find(|m| m.id == id).unwrap();
        let t = mutate(&cat.text(&m.isa).unwrap(), m).unwrap();
        let c = cat.case(&cat.isas().into_iter().find(|x| x.0 == m.isa).unwrap().1[0]).unwrap();
        let pairs = inp.pairs.get(&m.isa).into_iter().flatten().map(|(l, b)| (line_shift(m, *l), b.clone())).collect();
        let r = check_isa_pairs(&inp, &m.isa, c, &isa::asm::parse(&t).unwrap(), &pairs).unwrap();
        assert!(r.fails.contains_key(&k), "{id}: {:?}", r.fails);
        if id == "m40" {
            assert!(r.fails[&'c'].iter().any(|f| f.contains("line 391: stores version 1 of the chain")), "{:?}", r.fails);
        }
        if id == "m54" {
            assert!(r.fails[&'c'].iter().any(|f| f.contains("in barrier interval 3, the SPIR-V's coopMatStores are in interval 2")), "{:?}", r.fails);
        }
    }
}

#[test]
fn mutant_text_is_guarded() {
    let ms = load_mutants().unwrap();
    assert!(ms.len() >= 20);
    let mut m = ms.into_iter().next().unwrap();
    let cat = Catalog::load(&results_dir()).unwrap();
    let t = cat.text(&m.isa).unwrap();
    let mt = mutate(&t, &m).unwrap();
    assert_eq!(mt.lines().count(), t.lines().count());
    m.line += 1;
    assert!(mutate(&t, &m).is_err());
}

#[test]
fn mutant_interpreter_errors() {
    // m05 (s_barrier removed): the interpreter reports the LDS race of the next interval; m74:
    // v_dual_cndmask_b32 reads a VCC still pending; m78: a scalar load with two offsets; m81: an
    // image store without unorm
    let ms = load_mutants().unwrap();
    for (id, why) in [("m05", "LDS race"), ("m74", "read of vcc_lo before an s_waitcnt"), ("m78", "modifier offset not modelled"), ("m81", "image_store without unorm")] {
        let cx = Ctx::new().unwrap();
        let m = ms.iter().find(|m| m.id == id).unwrap();
        let t = mutate(&cx.cat.text(&m.isa).unwrap(), m).unwrap();
        cx.cat.texts.borrow_mut().insert(m.isa.clone(), Rc::new(t));
        let c = cx.amd_cases().into_iter().find(|c| c.name == "uearly32").unwrap();
        let e = run_case(&cx, &c, &mut BarPairs::default(), None).err().unwrap();
        assert!(e.contains(why), "{id}: {e}");
    }
    let _ = Out::NA;
}

#[test]
fn check3_epilogue_value_mutants_caught() {
    // review blocker 1: value-only changes in the epilogue (bias add -> mul, ReLU max -> min)
    // change the stored bits; the numeric comparison (rule N) must report them
    let cx = Ctx::new().unwrap();
    let ms = load_mutants().unwrap();
    for (id, case) in [("m36", "aepi1"), ("m37", "aepi2")] {
        let m = ms.iter().find(|m| m.id == id).unwrap();
        let c = cx.amd_cases().into_iter().find(|c| c.name == case).unwrap();
        let base = run_case(&cx, &c, &mut BarPairs::default(), None).unwrap();
        assert_eq!(base.cmp.nfail, 0, "{case}: {:?}", base.cmp.fails);
        let cx1 = Ctx::new().unwrap();
        let t = mutate(&cx1.cat.text(&m.isa).unwrap(), m).unwrap();
        cx1.cat.texts.borrow_mut().insert(m.isa.clone(), Rc::new(t));
        let r = run_case(&cx1, &c, &mut BarPairs::default(), None).unwrap();
        assert!(r.cmp.by_cat.get("image store values").copied().unwrap_or(0) > 0, "{id}: {:?}", r.cmp.by_cat);
    }
}

#[test]
fn check5_masked_shift_lds_bound() {
    // review blocker 4: s_lshr_b32 by 32 shifts by 0 (the count's low 5 bits); with s3 = 1 the
    // access starts at byte 16384, beyond the 14336-byte pool: (d) must not bound it lower
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    let p = isa::asm::parse("s_add_u32 s20, s3, 0x3fff\ns_lshr_b32 s20, s20, 32\nv_mov_b32_e32 v8, s20\nds_load_b64 v[20:21], v8\ns_waitcnt lgkmcnt(0)\ns_endpgm").unwrap();
    let r = check_isa(&inp, &c.isa, c, &p).unwrap();
    assert!(r.fails.contains_key(&'d'), "{:?} {:?}", r.fails, r.lines);
}

#[test]
fn depctr_only_cited_encodings() {
    // review blocker 5: s_waitcnt_depctr is executed only in the two encodings whose meaning is
    // cited (0x0fff va_vdst=0, 0xfffd va_vcc=0); any other immediate is an error
    let cx = Ctx::new().unwrap();
    let isa = cx.cat.case("uearly32").unwrap().isa.clone();
    let t = cx.cat.text(&isa).unwrap();
    let mut lines: Vec<String> = t.lines().map(str::to_owned).collect();
    assert!(lines[31].contains("s_waitcnt_depctr 0xfff"));
    lines[31] = "\ts_waitcnt_depctr 0xffe3".into();
    cx.cat.texts.borrow_mut().insert(isa, Rc::new(lines.join("\n")));
    let c = cx.amd_cases().into_iter().find(|c| c.name == "uearly32").unwrap();
    let e = run_case(&cx, &c, &mut BarPairs::default(), None).err().unwrap();
    assert!(e.contains("only 0x0fff"), "{e}");
}

#[test]
fn check5_crossed_accumulator_chains() {
    // review blocker 3 (the reviewer's two-line variant of m41): lines 375 and 376 of
    // 1cfd5c4b exchange their C operands, so each chain continues the other's accumulator
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    let t = cat.text(&c.isa).unwrap();
    let mut lines: Vec<String> = t.split('\n').map(str::to_owned).collect();
    for (n, old, new) in [(375, ", v[88:95] ;", ", v[96:103] ;"), (376, ", v[96:103] ;", ", v[88:95] ;")] {
        assert!(lines[n - 1].contains(old), "{}", lines[n - 1]);
        lines[n - 1] = lines[n - 1].replacen(old, new, 1);
    }
    let r = check_isa(&inp, &c.isa, c, &isa::asm::parse(&lines.join("\n")).unwrap()).unwrap();
    assert!(r.fails.contains_key(&'c'), "{:?}", r.fails);
}

#[test]
fn check5_exec_refinement_needs_provenance() {
    // review round 2, blocker 1 (the reviewer's reproducer): EXEC = lane 0, the compare fails
    // there, and -1 & ~EXEC enables all 32 lanes, whose v8 << 10 reaches [14336, 14344) in lane
    // 14. The complement is not of a copy of the pre-compare EXEC, so (d) must not narrow v8.
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    let text = "v_and_b32_e32 v8, 31, v0\ns_mov_b32 exec_lo, 1\nv_cmpx_le_u32_e32 1, v8\ns_and_not1_b32 s20, -1, exec_lo\ns_mov_b32 exec_lo, s20\nv_lshlrev_b32_e32 v8, 10, v8\nds_load_b64 v[20:21], v8\ns_waitcnt lgkmcnt(0)\ns_endpgm";
    let r = check_isa(&inp, &c.isa, c, &isa::asm::parse(text).unwrap()).unwrap();
    assert!(r.fails.get(&'d').is_some_and(|f| !f.is_empty()), "{:?} {:?}", r.fails, r.lines);
    // the same with the pre-compare EXEC saved in s20 (ACO's pattern) is refined: v8 = 0
    let text = "v_and_b32_e32 v8, 31, v0\ns_mov_b32 exec_lo, 1\ns_mov_b32 s20, exec_lo\nv_cmpx_le_u32_e32 1, v8\ns_and_not1_b32 s20, s20, exec_lo\ns_mov_b32 exec_lo, s20\nv_lshlrev_b32_e32 v8, 10, v8\nds_load_b64 v[20:21], v8\ns_waitcnt lgkmcnt(0)\ns_endpgm";
    let r = check_isa(&inp, &c.isa, c, &isa::asm::parse(text).unwrap()).unwrap();
    assert!(!r.fails.contains_key(&'d'), "{:?}", r.fails);
}

#[test]
fn check5_exec_refinement_stale_facts() {
    // review round 2, blocker 1 follow-up: a fact "sA = lanes that failed the compare" must die
    // when sA is overwritten by any instruction (here a 64-bit move and s_and_saveexec, which
    // the value analysis handles on their own paths), and the pending v_cmpx with it when EXEC
    // is written implicitly. In both texts EXEC ends up holding lanes 1..31, and v8 << 10
    // reaches [14336, 14344) in lane 14: (d) must fail.
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    let head = "v_and_b32_e32 v8, 31, v0\ns_mov_b32 s20, exec_lo\nv_cmpx_le_u32_e32 1, v8\ns_and_not1_b32 s20, s20, exec_lo\n";
    let tail = "v_lshlrev_b32_e32 v8, 10, v8\nds_load_b64 v[20:21], v8\ns_waitcnt lgkmcnt(0)\ns_endpgm";
    for mid in [
        // s20 = all lanes
        "s_mov_b64 s[20:21], -1\ns_mov_b32 exec_lo, s20\n",
        // s20 = EXEC after the compare (lanes 1..31), EXEC unchanged
        "s_mov_b32 s22, -1\ns_and_saveexec_b32 s20, s22\ns_mov_b32 exec_lo, s20\n",
    ] {
        let text = format!("{head}{mid}{tail}");
        let r = check_isa(&inp, &c.isa, c, &isa::asm::parse(&text).unwrap()).unwrap();
        assert!(r.fails.get(&'d').is_some_and(|f| !f.is_empty()), "{mid}: {:?} {:?}", r.fails, r.lines);
    }
}

/// The shipped text of `isa` with `ins` inserted after line `after` (1-based), checked with the
/// barrier pairing shifted to match.
fn check_inserted(cat: &Catalog, inp: &Inputs, isa: &str, case: &str, after: usize, ins: &[&str]) -> isa::statics::IsaReport {
    let c = cat.case(case).unwrap();
    let mut lines: Vec<String> = cat.text(isa).unwrap().lines().map(str::to_owned).collect();
    lines.splice(after..after, ins.iter().map(|x| format!("\t{x}")));
    let n = ins.len();
    let pairs = inp.pairs[isa].iter().map(|(l, b)| (if *l > after { l + n } else { *l }, b.clone())).collect();
    check_isa_pairs(inp, isa, c, &isa::asm::parse(&lines.join("\n")).unwrap(), &pairs).unwrap()
}

#[test]
fn check5_exec_b64_write() {
    // review round 3, blocker 1: `s_mov_b64 exec, -1` after the refined EXEC enables every
    // lane again (exec.rs: lane 14 reaches [14336, 14344)); (d) must see it
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    let text = "v_and_b32_e32 v8, 31, v0\ns_mov_b32 s20, exec_lo\nv_cmpx_le_u32_e32 1, v8\ns_and_not1_b32 s20, s20, exec_lo\ns_mov_b32 exec_lo, s20\ns_mov_b64 exec, -1\nv_lshlrev_b32_e32 v8, 10, v8\nds_load_b64 v[20:21], v8\ns_waitcnt lgkmcnt(0)\ns_endpgm";
    let r = check_isa(&inp, &c.isa, c, &isa::asm::parse(text).unwrap()).unwrap();
    assert!(r.fails.get(&'d').is_some_and(|f| f.iter().any(|x| x.contains("line 8"))), "{:?} {:?}", r.fails, r.lines);
}

#[test]
fn check5_nonterminating_path() {
    // review round 3, blocker 2: a branch into a loop that never ends. With EXEC known to be 0
    // the branch is decided (only the loop is reachable); with EXEC unknown both successors
    // are; either way (a) must fail, never drop the path.
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let isa = "1cfd5c4b8414abf5";
    for exec in ["0", "s1"] {
        let c = cat.case("uearly32").unwrap();
        let mut lines: Vec<String> = cat.text(isa).unwrap().lines().map(str::to_owned).collect();
        let head = [format!("\ts_mov_b32 s0, exec_lo"), format!("\ts_mov_b32 exec_lo, {exec}"), "\ts_cbranch_execz BB9999".into(), "\ts_mov_b32 exec_lo, s0".into()];
        lines.splice(1..1, head);
        lines.extend(["BB9999:".to_string(), "\ts_branch BB9999".to_string()]);
        let pairs = inp.pairs[isa].iter().map(|(l, b)| (l + 4, b.clone())).collect();
        let r = check_isa_pairs(&inp, isa, c, &isa::asm::parse(&lines.join("\n")).unwrap(), &pairs).unwrap();
        assert!(r.fails.get(&'a').is_some_and(|f| f.iter().any(|x| x.contains("termination not proven"))), "exec {exec}: {:?}", r.fails);
    }
}

#[test]
fn check5_clobbered_accumulator_parts() {
    // review round 3, blocker 3: a final part overwritten by the same wave before the barrier
    // (the reviewer's insertion after line 394), and by the other wave only (wave 1's lanes:
    // v0 >= 32; wave 0's EXEC is then exactly 0 and its store writes nothing) at byte 0, which
    // holds wave 0's part of SPIR-V accumulator 1
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let isa = "1cfd5c4b8414abf5";
    let r = check_inserted(&cat, &inp, isa, "uearly32", 394, &["v_mov_b32_e32 v14, 0", "ds_store_2addr_stride64_b32 v62, v14, v14 offset0:12 offset1:14"]);
    assert!(r.fails.get(&'c').is_some_and(|f| f.iter().any(|x| x.contains("overwritten by line 396"))), "{:?}", r.fails);
    let r = check_inserted(&cat, &inp, isa, "uearly32", 394, &["v_mov_b32_e32 v14, 0", "v_cmpx_le_u32_e32 32, v0", "ds_store_b32 v14, v14", "s_mov_b32 exec_lo, -1"]);
    let c = r.fails.get(&'c').cloned().unwrap_or_default();
    assert!(c.iter().any(|x| x.contains("wave 1 may store to LDS byte 0")), "{:?}", r.fails);
    assert!(!c.iter().any(|x| x.contains("end of the path")), "{:?}", r.fails);
}

#[test]
fn check5_exec_implicit_writes() {
    // review round 3 (beyond blocker 1): EXEC written implicitly by a form not modelled exactly
    // (s_or_saveexec: EXEC = S0 | EXEC; s_and_not1_wrexec: EXEC = S0 & ~EXEC; s_movreld:
    // SGPR[D + M0]) after the refined EXEC. Before, the mask became unknown but the narrowed
    // active-lane values stayed, as with blocker 1's 64-bit move; (d) must fail
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    for w in ["s_or_saveexec_b32 s21, -1", "s_and_not1_wrexec_b32 s21, -1", "s_movreld_b32 s0, -1", "v_cmp_ne_u32_e64 exec_lo, 0, v8"] {
        let text = format!("v_and_b32_e32 v8, 31, v0\ns_mov_b32 s20, exec_lo\nv_cmpx_le_u32_e32 1, v8\ns_and_not1_b32 s20, s20, exec_lo\ns_mov_b32 exec_lo, s20\n{w}\nv_lshlrev_b32_e32 v8, 10, v8\nds_load_b64 v[20:21], v8\ns_waitcnt lgkmcnt(0)\ns_endpgm");
        let r = check_isa(&inp, &c.isa, c, &isa::asm::parse(&text).unwrap()).unwrap();
        assert!(r.fails.get(&'d').is_some_and(|f| f.iter().any(|x| x.contains("line 8"))), "{w}: {:?} {:?}", r.fails, r.lines);
    }
}

#[test]
fn check5_partial_and_unmodelled_lds_writes() {
    // review round 3 (beyond blocker 3): writes that overwrite part of a final accumulator
    // dword. (1) zeros stored 2 bytes past the parts' addresses (known lane by lane; the
    // replay matched stores by exact byte, and the data is no accumulator part, so the
    // "stored once" rule does not see it either); (2) a DS atomic and a DS exchange, forms the checks
    // do not model: an LDS write anywhere for (c), unbounded for (d)
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let isa = "1cfd5c4b8414abf5";
    let r = check_inserted(&cat, &inp, isa, "uearly32", 394, &["v_add_nc_u32_e32 v20, 2, v62", "v_mov_b32_e32 v21, 0", "ds_store_2addr_stride64_b32 v20, v21, v21 offset0:12 offset1:14"]);
    assert!(r.fails.get(&'c').is_some_and(|f| f.iter().any(|x| x.contains("partly overwritten by line 397"))), "{:?}", r.fails);
    for ins in ["ds_add_u32 v62, v14 offset:3072", "ds_storexchg_rtn_b32 v20, v62, v14 offset:3072"] {
        let r = check_inserted(&cat, &inp, isa, "uearly32", 394, &[ins]);
        assert!(r.fails.get(&'c').is_some_and(|f| f.iter().any(|x| x.contains("partly overwritten by line 395"))), "{ins}: {:?}", r.fails);
        assert!(r.fails.get(&'d').is_some_and(|f| f.iter().any(|x| x.contains("line 395"))), "{ins}: {:?}", r.fails);
    }
}

#[test]
fn check5_unmodelled_control_transfer() {
    // control transfers the CFG does not model are rejected, never taken as falling through
    let cat = Catalog::load(&results_dir()).unwrap();
    let inp = Inputs::load().unwrap();
    let c = cat.case("uearly32").unwrap();
    for x in ["s_sethalt 1", "s_setpc_b64 s[0:1]", "s_endpgm_saved"] {
        let text = format!("v_mov_b32_e32 v1, 0\n{x}\ns_endpgm");
        assert!(check_isa(&inp, &c.isa, c, &isa::asm::parse(&text).unwrap()).is_err(), "{x}");
    }
}

#[test]
fn replaced_text_is_parsed_again() {
    // review round 4: the catalog kept the program parsed before a text was replaced, so a
    // mutant set on a used context ran as the shipped ISA
    let cat = Catalog::load(&results_dir()).unwrap();
    let isa = cat.case("uearly32").unwrap().isa.clone();
    let n = cat.prog(&isa).unwrap().insts.len();
    cat.texts.borrow_mut().insert(isa.clone(), Rc::new("s_endpgm".into()));
    assert!(n > 1 && cat.prog(&isa).unwrap().insts.len() == 1);
}

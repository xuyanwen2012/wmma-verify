//! Tests against the shipped modules: the parser agrees with spirv-dis, the static barrier
//! check (item 8) holds, and, when the Lean event generator is built, the full shape set
//! matches with exactly the expected instructions left uncovered.

use std::collections::BTreeSet;
use std::process::Command;

use tv::analysis::{barrier_report, coverage_report, memory_instructions};
use tv::check::{load_module, parse_cases, repo_root, run_cases, Lean, PACK, VARIANTS};
use tv::spirv::{op, op_name};

fn modules() -> Vec<(&'static str, &'static str, &'static str)> {
    VARIANTS.iter().copied().chain(std::iter::once(PACK)).collect()
}

/// Every instruction: opcode name and result id as `spirv-dis --raw-id` prints them.
#[test]
fn parser_matches_spirv_dis() {
    for (name, file, sha) in modules() {
        let (m, _) = load_module(file, sha).unwrap();
        let path = repo_root().join("ref/a6ac00794b/build").join(file);
        let out = match Command::new("spirv-dis").args(["--raw-id", "--no-header", "--no-indent"]).arg(&path).output() {
            Ok(o) if o.status.success() => String::from_utf8(o.stdout).unwrap(),
            _ => {
                eprintln!("spirv-dis not available: skipping the cross-check of {name}");
                continue;
            }
        };
        let dis: Vec<(Option<String>, String)> = out
            .lines()
            .filter(|l| !l.trim().is_empty())
            .map(|l| match l.split_once(" = ") {
                Some((r, rest)) => (Some(r.trim().to_string()), rest.split_whitespace().next().unwrap().to_string()),
                None => (None, l.split_whitespace().next().unwrap().to_string()),
            })
            .collect();
        assert_eq!(dis.len(), m.insts.len(), "{name}: instruction count");
        for (i, (r, o)) in m.insts.iter().zip(&dis) {
            assert_eq!(op_name(i.op), Some(o.as_str()), "{name}: word {}", i.word);
            assert_eq!(i.result().map(|x| format!("%{x}")), *r, "{name}: word {} {o}", i.word);
        }
    }
}

/// Item 8, static part: four OpControlBarrier(Workgroup, Workgroup, AcquireRelease |
/// WorkgroupMemory) per conv module, each right after an OpMemoryBarrier(QueueFamily,
/// AcquireRelease | WorkgroupMemory), the Vulkan memory model, every Workgroup access
/// non-private and made available / visible at Workgroup scope, barriers in work-group-uniform
/// control flow, no barrier in the pack shader.
#[test]
fn barriers_static() {
    for (name, file, sha) in modules() {
        let (m, _) = load_module(file, sha).unwrap();
        let (report, problems) = barrier_report(name, &m);
        assert_eq!(problems, 0, "{report}");
        let mems = memory_instructions(&m);
        let ctrl: Vec<_> = mems.iter().filter(|x| x.op == op::CONTROL_BARRIER).collect();
        let memb: Vec<_> = mems.iter().filter(|x| x.op == op::MEMORY_BARRIER).collect();
        if name == "pack" {
            assert!(ctrl.is_empty() && memb.is_empty());
            continue;
        }
        assert_eq!(m.memory_model().1, 3, "{name}: Vulkan memory model");
        assert_eq!((ctrl.len(), memb.len()), (4, 4), "{name}");
        for b in &ctrl {
            let i = &m.insts[b.idx];
            let w: Vec<u32> = i.w.iter().map(|&id| tv::analysis::const_u32(&m, id).unwrap()).collect();
            assert_eq!(w, vec![2, 2, 0x108], "{name}: OpControlBarrier at word {}", i.word);
            let prev = &m.insts[b.idx - 1];
            assert_eq!(prev.op, op::MEMORY_BARRIER, "{name}: word {}", i.word);
            let pw: Vec<u32> = prev.w.iter().map(|&id| tv::analysis::const_u32(&m, id).unwrap()).collect();
            assert_eq!(pw, vec![5, 0x108], "{name}: OpMemoryBarrier at word {}", prev.word);
        }
    }
}

/// The whole shape set against the Lean model (needs `lake build` in lean/; skipped without it).
#[test]
fn shape_set_matches_lean() {
    let exe = repo_root().join("lean/.lake/build/bin/tvgen");
    if !exe.exists() {
        eprintln!("{} not built: skipping (run `lake build` in lean/)", exe.display());
        return;
    }
    let text = std::fs::read_to_string(repo_root().join("tv/shapes.txt")).unwrap();
    let cases = parse_cases(&text).unwrap();
    let rep = run_cases(&cases, &Lean { exe }, None, true).unwrap();
    assert_eq!(rep.failures, 0, "{}", rep.text);
    // parameter provenance is tracked: the SPIR-V side logs uses (derived values) of parameter reads,
    // the staging intervals' `in_sizes` reads are served by loads or uses there, and the uses of
    // derived values (tile start, W_out, padding ...) outside the model's reads are reported
    assert!(rep.text.contains("SPIR-V parameter uses logged: "), "{}", rep.text);
    assert!(!rep.text.contains("SPIR-V parameter uses logged: 0;"), "{}", rep.text);
    assert!(rep.text.contains("used without a model read WorkgroupId[0]"), "{}", rep.text);
    // instructions never covered, by module: exactly the infeasible / dead branches of
    // docs/FINDINGS-item7.md (word offsets of the branch instructions)
    let expected: [(&str, &[usize]); 4] = [
        ("pack", &[486, 515, 1218, 1908, 2598]),
        ("vAmd", &[]),
        ("vAmdU", &[1436, 1638, 2714, 2921]),
        ("vXe2", &[1217, 1797]),
    ];
    for mc in &rep.covs {
        let (_, unc) = coverage_report(&mc.name, &mc.module, &mc.cov);
        let words: BTreeSet<usize> =
            unc.iter().map(|l| l.split_whitespace().nth(1).unwrap().parse().unwrap()).collect();
        let key = mc.name.split_whitespace().next().unwrap();
        let want: BTreeSet<usize> = expected.iter().find(|(k, _)| *k == key).unwrap().1.iter().copied().collect();
        assert_eq!(words, want, "{}: uncovered\n{}", mc.name, unc.join("\n"));
    }
}

/// The interpreter's race check is live: with any one barrier pair (OpMemoryBarrier +
/// OpControlBarrier) of a conv module replaced by OpNop, the basic case reports a race.
#[test]
fn removed_barrier_is_a_race() {
    use std::rc::Rc;
    use tv::kernel::{run_conv, Packed};
    use tv::spirv::Module;
    let text = std::fs::read_to_string(repo_root().join("tv/shapes.txt")).unwrap();
    let cases = parse_cases(&text).unwrap();
    // (variant, basic case, work-group size, subgroup size)
    for (v, case, wg, sg) in [("vAmd", "abasic", 64, 32), ("vAmdU", "ubasic", 64, 32), ("vXe2", "xbasic", 128, 16)] {
        let (_, file, sha) = VARIANTS.iter().find(|x| x.0 == v).unwrap();
        let (m, bytes) = load_module(file, sha).unwrap();
        let c = cases.iter().find(|c| c.name == case).unwrap();
        let ctrl: Vec<usize> = m.insts.iter().filter(|i| i.op == op::CONTROL_BARRIER).map(|i| i.word).collect();
        let mems: Vec<usize> = m.insts.iter().filter(|i| i.op == op::MEMORY_BARRIER).map(|i| i.word).collect();
        assert_eq!(ctrl.len(), 4);
        for (k, (&cw, &mw)) in ctrl.iter().zip(&mems).enumerate() {
            let mut b = bytes.clone();
            for (w, n) in [(mw, 3), (cw, 4)] {
                for x in w..w + n {
                    b[4 * x..4 * x + 4].copy_from_slice(&0x0001_0000u32.to_le_bytes());
                }
            }
            let mm = Module::parse(&b).unwrap();
            let r = run_conv(&mm, &c.shape, &c.epi, wg, sg, [0, 0, 0], [1, 1, 1], Rc::new(Packed::new()), 1 << 20);
            let racy = match &r {
                Ok(run) => run.diags.iter().any(|d| d.starts_with("race")),
                Err(_) => false,
            };
            assert!(racy, "{v}: barrier pair {} removed: no race reported ({:?})", k + 1,
                r.map(|x| x.diags.into_iter().take(3).collect::<Vec<_>>()));
        }
    }
}

/// Item 7, every memory instruction has an obligation. Each (opcode, storage class) pair of
/// the executed memory instructions of every module is one of the classes below; classes with a
/// Lean event are compared event for event (`shape_set_matches_lean`), image-handle loads are
/// shown to feed only image fetches / writes (whose events name the image).
#[test]
fn every_memory_instruction_has_an_obligation() {
    // (opcode, storage class, what the comparison does with it)
    let table: [(u16, Option<u32>, &str); 16] = [
        (op::LOAD, Some(4), "shld"),
        (op::STORE, Some(4), "shst"),
        (op::LOAD, Some(12), "bufld"),
        (op::STORE, Some(12), "bufst"),
        (op::LOAD, Some(1), "param (Input)"),
        (op::LOAD, Some(2), "param (Uniform)"),
        (op::LOAD, Some(9), "param (PushConstant)"),
        (op::LOAD, Some(0), "image handle: static check"),
        (op::IMAGE_FETCH, Some(0), "fetch"),
        (op::IMAGE_WRITE, Some(0), "imst"),
        (op::COOPERATIVE_MATRIX_LOAD_KHR, Some(4), "cmld"),
        (op::COOPERATIVE_MATRIX_STORE_KHR, Some(4), "cmst"),
        (op::CONTROL_BARRIER, None, "bar"),
        (op::MEMORY_BARRIER, None, "membar"),
        (op::RETURN, None, "ret"),
        (op::RETURN_VALUE, None, "ret"),
    ];
    for (name, file, sha) in modules() {
        let (m, _) = load_module(file, sha).unwrap();
        for mi in memory_instructions(&m) {
            assert!(
                table.iter().any(|(o, s, _)| *o == mi.op && *s == mi.storage),
                "{name}: word {} {} on storage {:?} has no comparison class",
                mi.word,
                op_name(mi.op).unwrap(),
                mi.storage
            );
        }
        let loads = tv::analysis::image_handle_loads(&m);
        for (word, r) in &loads {
            assert!(r.is_ok(), "{name}: image-handle load at word {word}: {:?}", r);
        }
        eprintln!("{name}: {} image-handle loads, each feeding only image fetches / writes", loads.len());
    }
}

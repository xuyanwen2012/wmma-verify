//! `tv attn` (item 11) on the shipped attention modules: accepted on small shapes, wrong modules
//! rejected, unsupported ones unknown, and the module description on the command line works.
//! The whole shape set and the GLSL mutants are run by hand, see docs/FINDINGS-item11.md.

use std::path::PathBuf;
use std::process::Command;

use tv::analysis::memory_instructions;
use tv::attn::config::{Modules, Replace};
use tv::attn::{check_all, parse_cases, Order, Outcome, Verdict, ORDERS, POINTS};
use tv::check::repo_root;
use tv::spirv::{op, op_name, Module};

const BUILD: &str = "ref/sdpa-8c3479b140/build";
const FILES: [(&str, &str); 3] = [
    ("pack", "sdpa_coopmat_pack_kv_buffer_half.spv"),
    ("d64", "sdpa_coopmat_prefill_d64_t32x32s32_buffer_half.spv"),
    ("d128", "sdpa_coopmat_prefill_d128_t16x64s32_buffer_half.spv"),
];
/// Partial last tile (d64: more than 16 rows, so that both 16-row halves matter), input_pos inside a block, shared K/V heads, spare capacity, several blocks.
const SMALL: [(&str, &str); 2] = [("d64", "a d64 53 2 1 40 100"), ("d128", "a d128 21 2 1 70 130")];

const BUILD_NEW: &str = "ref/sdpa-cb889d560e/build";

fn config() -> String {
    std::fs::read_to_string(repo_root().join("tv/attn_variants.txt")).unwrap()
}

/// The changed prefill shader (start value -65504, divisor max(row_sum, 1)).
fn changed() -> Modules {
    let text = std::fs::read_to_string(repo_root().join("tv/attn_variants_cb889d560e.txt")).unwrap();
    Modules::load(&text, &Replace::new(), None).unwrap()
}

fn shipped() -> Modules {
    Modules::load(&config(), &Replace::new(), None).unwrap()
}

fn bytes(name: &str) -> Vec<u8> {
    let f = FILES.iter().find(|x| x.0 == name).unwrap().1;
    std::fs::read(repo_root().join(BUILD).join(f)).unwrap()
}

fn run(ms: &Modules, line: &str) -> Outcome {
    check_all(ms, &parse_cases(line, ms, true).unwrap(), &ORDERS, 1, 4).pop().unwrap()
}

fn words(o: &Outcome) -> Vec<&'static str> {
    o.verdicts.iter().map(|v| v.word()).collect()
}

/// `run` with one module replaced.
fn with(name: &str, b: &[u8], line: &str) -> Outcome {
    let mut ms = shipped();
    let m = Module::parse(b).unwrap();
    if name == "pack" {
        ms.pack = m;
    } else {
        ms.prefill.insert(name.into(), m);
    }
    run(&ms, line)
}

fn nop(b: &mut [u8], word: usize, n: usize) {
    for x in word..word + n {
        b[4 * x..4 * x + 4].copy_from_slice(&0x0001_0000u32.to_le_bytes());
    }
}

fn tv_attn(args: &[&str]) -> (i32, String) {
    let o = Command::new(env!("CARGO_BIN_EXE_tv")).arg("attn").args(args).output().unwrap();
    (o.status.code().unwrap(), String::from_utf8(o.stdout).unwrap())
}

/// A file for this test process only, inside the build directory.
fn scratch(name: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(name)
}

#[test]
fn attn_parser_matches_spirv_dis() {
    for (name, file) in FILES {
        let m = Module::parse(&bytes(name)).unwrap();
        let out = match Command::new("spirv-dis").args(["--raw-id", "--no-header", "--no-indent"]).arg(repo_root().join(BUILD).join(file)).output() {
            Ok(o) if o.status.success() => String::from_utf8(o.stdout).unwrap(),
            _ => {
                eprintln!("spirv-dis not available: skipping {name}");
                continue;
            }
        };
        let dis: Vec<&str> = out.lines().filter(|l| !l.trim().is_empty()).collect();
        assert_eq!(dis.len(), m.insts.len(), "{name}: instruction count");
        for (i, l) in m.insts.iter().zip(&dis) {
            let (r, o) = l.split_once(" = ").map_or((None, *l), |(r, o)| (Some(r.trim().to_string()), o));
            assert_eq!(op_name(i.op), o.split_whitespace().next(), "{name}: word {}", i.word);
            assert_eq!(i.result().map(|x| format!("%{x}")), r, "{name}: word {}", i.word);
        }
    }
}

#[test]
fn shipped_modules_are_accepted() {
    for ms in [shipped(), changed()] {
        for (_, line) in SMALL {
            let o = run(&ms, line);
            for (p, v) in POINTS.iter().zip(&o.verdicts) {
                assert_eq!(*v, Verdict::Accept, "{line}: {p}");
            }
        }
    }
}

/// The start value -65504 replaced in the SPIR-V. The value check decides none of these (the
/// divisor is no sum it knows to be at least 1); none may be accepted.
#[test]
fn wrong_start_value() {
    for (name, line) in SMALL {
        let file = FILES.iter().find(|x| x.0 == name).unwrap().1;
        let b = std::fs::read(repo_root().join(BUILD_NEW).join(file)).unwrap();
        let m = Module::parse(&b).unwrap();
        let bits = (-65504.0f32).to_bits();
        let at: Vec<usize> = m.insts.iter().filter(|i| i.op == op::CONSTANT && i.w.len() == 3 && i.w[2] == bits).map(|i| i.word + 3).collect();
        assert_eq!(at.len(), 1, "{name}");
        // the next fp32 number, and numbers further away
        for (x, word) in [(f32::from_bits(bits - 1), "UNKNOWN"), (-65503.5, "UNKNOWN"), (-60000.0, "REJECT"), (-1.0, "REJECT")] {
            let mut y = b.clone();
            y[4 * at[0]..4 * at[0] + 4].copy_from_slice(&x.to_bits().to_le_bytes());
            let mut ms = changed();
            ms.prefill.insert(name.into(), Module::parse(&y).unwrap());
            let o = run(&ms, line);
            assert_ne!(o.verdicts[3], Verdict::Accept, "{name}: start value {x}");
            assert!(words(&o).contains(&word), "{name}: start value {x}: {:?}", o.verdicts);
        }
    }
}

/// The GLSL of a shipped module with each edit applied once, compiled; None without glslc.
fn edited(build: &str, module: &str, name: &str, edits: &[(&str, &str)]) -> Option<Vec<u8>> {
    let file = FILES.iter().find(|x| x.0 == module).unwrap().1.replace(".spv", ".glsl");
    let mut t = std::fs::read_to_string(repo_root().join(build).join(file)).unwrap();
    for (old, new) in edits {
        assert_eq!(t.matches(old).count(), 1, "{name}: {old}");
        t = t.replace(old, new);
    }
    let dir = scratch(&format!("attn-glsl-{name}-{module}"));
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("common.glslh"), "// nothing of it is used\n").unwrap();
    let (src, out) = (dir.join("a.glsl"), dir.join("a.spv"));
    std::fs::write(&src, t).unwrap();
    match Command::new("glslc").args(["-fshader-stage=compute", "--target-env=vulkan1.1", "-O", "-I"]).arg(&dir).arg(&src).arg("-o").arg(&out).status() {
        Ok(s) => assert!(s.success(), "{name}: glslc"),
        Err(_) => {
            eprintln!("glslc not available: skipping {name}");
            return None;
        }
    }
    Some(std::fs::read(&out).unwrap())
}

/// The three wrong shaders of the review of 2026-12-26, all accepted before: the output written at
/// an offset, a pack shader with a smaller work group, a start value that is wrong in row 0 only.
#[test]
fn accepted_in_review() {
    let local = "layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;";
    for (name, line) in SMALL {
        // 16 bytes are 8 elements: the last ones fall outside, the first ones are never written
        if let Some(b) = edited(BUILD, name, "out-offset", &[("    float16_t t_output[];", "    layout(offset = 16) float16_t t_output[];")]) {
            let o = with(name, &b, line);
            assert_eq!([1, 2].map(|k| o.verdicts[k].word()), ["REJECT"; 2], "{name}: {:?}", o.verdicts);
        }
        if let Some(b) = edited(BUILD, "pack", &format!("small-{name}"), &[(local, "layout(local_size_x = 4, local_size_y = 8, local_size_z = 1) in;")]) {
            let o = with("pack", &b, line);
            assert_eq!(o.verdicts[2].word(), "REJECT", "{name}: {:?}", o.verdicts);
        }
        if let Some(b) = edited(BUILD_NEW, name, "start-row-0", &[("float row_max = MIN_SCORE;", "float row_max = e_row == 0u ? -60000.0 : MIN_SCORE;")]) {
            let mut ms = changed();
            ms.prefill.insert(name.into(), Module::parse(&b).unwrap());
            let o = run(&ms, line);
            assert_eq!([3, 4].map(|k| o.verdicts[k].word()), ["UNKNOWN", "REJECT"], "{name}: {:?}", o.verdicts);
        }
    }
}

/// Rules that are wrong for one row, or one column of one row: they show only when that row rises
/// alone (`Order::OneRow`) or that column alone holds the maximum (`Order::Peaks`).
#[test]
fn wrong_for_one_row() {
    let m4 = "const vec4 m4 = max(own_lo[i], own_hi[i]);";
    let m4_new = "const vec4 m4 = max(own_lo[i], mix(own_hi[i], vec4(NEG_INF), bvec4(e_row == 5u && e_seg == 0u && i == 0u, false, false, false)));";
    // The left-out column is seen on any shape: the shader never compared it with the reference.
    if let Some(b) = edited(BUILD, "d64", "column-small", &[(m4, m4_new)]) {
        let o = with("d64", &b, "a d64 33 2 1 0 64");
        assert_eq!(o.verdicts[3].word(), "UNKNOWN", "{:?}", o.verdicts);
    }
    let line = "a d64 32 1 1 1060 1100";
    for (name, old, new, ord) in [
        ("vote", "subgroupAny(new_max > row_max)", "subgroupAny(new_max > row_max && e_row != 5u)", Order::OneRow),
        ("column", m4, m4_new, Order::Peaks),
    ] {
        let Some(b) = edited(BUILD, "d64", name, &[(old, new)]) else { return };
        let mut ms = shipped();
        let case = parse_cases(line, &ms, true).unwrap();
        let o = check_all(&ms, &case, &[ord], 1, 1).pop().unwrap();
        assert_eq!(words(&o), ["ACCEPT"; 5], "{name}: {:?}", o.verdicts);
        ms.prefill.insert("d64".into(), Module::parse(&b).unwrap());
        let o = check_all(&ms, &case, &[ord], 1, 1).pop().unwrap();
        assert_eq!([3, 4].map(|k| o.verdicts[k].word()), ["UNKNOWN", "REJECT"], "{name}: {:?}", o.verdicts);
    }
}

/// The vote of one row in the rescale left out, in one tile or one head only: seen when that row
/// rises alone there (`Order::Alone`, every row of a tile on a shape marked `alone`).
#[test]
fn one_vote_missing() {
    let vote = "subgroupAny(new_max > row_max)";
    for (name, line, m) in [("d64", "a d64 95 2 1 70 200", 32), ("d128", "a d128 47 2 1 130 200", 16)] {
        for (build, label, what) in [(BUILD, "tile", "gl_WorkGroupID.y"), (BUILD_NEW, "tile", "gl_WorkGroupID.y"), (BUILD_NEW, "head", "q_h")] {
            let new = format!("subgroupAny(new_max > row_max && !({what} == 1u && e_row == WG_TILE_M - 5u))");
            let Some(b) = edited(build, name, &format!("vote-{label}-{}", &build[9..11]), &[(vote, &new)]) else { return };
            let mut ms = if build == BUILD { shipped() } else { changed() };
            ms.prefill.insert(name.into(), Module::parse(&b).unwrap());
            let case = parse_cases(line, &ms, true).unwrap();
            let at = |orders: &[Order]| words(&check_all(&ms, &case, orders, 1, 4)[0]);
            assert_eq!(at(&[Order::OneRow, Order::Mixed, Order::Alone(m - 4)]), ["ACCEPT"; 5], "{label} {name}");
            assert_eq!(at(&[Order::Alone(m - 5)]), ["ACCEPT", "ACCEPT", "ACCEPT", "UNKNOWN", "REJECT"], "{label} {name}");
        }
        // the whole set for a shape with the mark
        for ms in [shipped(), changed()] {
            let o = run(&ms, &format!("{line} alone"));
            assert_eq!(words(&o), ["ACCEPT"; 5], "{name}: {:?}", o.verdicts);
            assert_eq!(o.compared, (9 + m as u64) * run(&ms, line).compared / 9, "{name}");
        }
    }
}

/// The module of `build` with edits in `name`, on one shape; None without glslc.
fn run_edited(build: &str, name: &str, label: &str, edits: &[(&str, &str)], line: &str) -> Option<Outcome> {
    let b = edited(build, name, &format!("{label}-{}", &build[9..11]), edits)?;
    let mut ms = if build == BUILD { shipped() } else { changed() };
    let m = Module::parse(&b).unwrap();
    if name == "pack" {
        ms.pack = m;
    } else {
        ms.prefill.insert(name.into(), m);
    }
    Some(run(&ms, line))
}

/// exp in fp16; the row sum stays fp32.
const EXP16: [(&str, &str); 4] = [
    ("const vec4 elo = exp(own_lo[i] - row_max);", "const f16vec4 elo = exp(f16vec4(own_lo[i] - row_max));"),
    ("const vec4 ehi = exp(own_hi[i] - row_max);", "const f16vec4 ehi = exp(f16vec4(own_hi[i] - row_max));"),
    ("row_sum += elo.x + elo.y + elo.z + elo.w;", "row_sum += float(elo.x) + float(elo.y) + float(elo.z) + float(elo.w);"),
    ("row_sum += ehi.x + ehi.y + ehi.z + ehi.w;", "row_sum += float(ehi.x) + float(ehi.y) + float(ehi.z) + float(ehi.w);"),
];

/// Numbers above 65504 in fp16, all accepted before: the value is not decided, and a concrete run
/// with large V, Q K^T or shape shows the overflow.
#[test]
fn fp16_overflow() {
    let cases = [
        ("div16", "acc[i][j] = acc[i][j] / den;", "acc[i][j] = ACC_T(OUT_T(acc[i][j]) / OUT_T(den));"),
        ("acc16", "acc[i][j] = coopMatMulAdd(mat_a[i], mat_b, acc[i][j]);", "acc[i][j] = ACC_T(OUT_T(coopMatMulAdd(mat_a[i], mat_b, acc[i][j])));"),
        ("rescale16", "acc[i][j] = acc[i][j] / grow_tile;", "acc[i][j] = ACC_T(OUT_T(acc[i][j] / grow_tile));"),
        // OpConvertSToF to fp16 of 1000 C_max
        ("count16", " / den;", " / den * (float(k_sizes.z * 1000) / float(float16_t(k_sizes.z * 1000)));"),
    ];
    for (name, line) in SMALL {
        for build in [BUILD, BUILD_NEW] {
            for (label, old, new) in cases {
                let Some(o) = run_edited(build, name, label, &[(old, new)], line) else { return };
                assert_eq!((o.verdicts[3] == Verdict::Accept, o.verdicts[4].word()), (false, "REJECT"), "{label} {name}: {:?}", o.verdicts);
            }
        }
        let edit = [("v[r] = f16vec4(t_v[src]);", "v[r] = (f16vec4(t_v[src]) + f16vec4(t_v[src])) * float16_t(0.5);")];
        let o = run_edited(BUILD, "pack", &format!("double-{name}"), &edit, line).unwrap();
        assert_eq!(words(&o)[3..], ["UNKNOWN", "REJECT"], "{name}: {:?}", o.verdicts);
    }
}

/// exp with an fp16 result overflows from 11.1 on like a conversion does.
#[test]
fn exp_in_fp16() {
    let wrong = [&EXP16[..], &[("max(m4.z, m4.w)", "m4.z")]].concat();
    for (name, line) in SMALL {
        for build in [BUILD, BUILD_NEW] {
            let Some(o) = run_edited(build, name, "exp16-max-lane", &wrong, line) else { return };
            assert_eq!(words(&o), ["ACCEPT", "ACCEPT", "ACCEPT", "UNKNOWN", "REJECT"], "{name}: {:?}", o.verdicts);
            // right, but score - max in fp16 is not known to fit
            let o = run_edited(build, name, "exp16-ok", &EXP16, line).unwrap();
            assert_eq!(words(&o), ["ACCEPT", "ACCEPT", "ACCEPT", "UNKNOWN", "ACCEPT"], "{name}: {:?}", o.verdicts);
        }
    }
}

/// What rests on an undecided comparison is no REJECT without a concrete run that shows it.
#[test]
fn undecided_is_not_rejected() {
    let max = "max(row_sum, 1.0)";
    let rise = "    // ---- rescale the rows whose maximum rose ----\n";
    for (name, line) in SMALL {
        // equivalent
        let Some(o) = run_edited(BUILD_NEW, name, "divisor-half", &[(max, "max(row_sum, 0.5)")], line) else { return };
        assert_eq!(words(&o), ["ACCEPT"; 5], "{name}: {:?}", o.verdicts);
        // Every row sees several columns: whether their sum is below 1.0001 depends on the scores.
        let low = [(max, "max(row_sum, 1.0001)")];
        let o = run_edited(BUILD_NEW, name, "divisor-1.0001", &low, line).unwrap();
        assert_eq!(words(&o)[3..], ["UNKNOWN", "ACCEPT"], "{name}: {:?}", o.verdicts);
        // Row 0 sees one column, so its sum is 1: decided, and wrong.
        let o = run_edited(BUILD_NEW, name, "divisor-1.0001", &low, &format!("a {name} 32 1 1 0 32")).unwrap();
        let Verdict::Reject(m) = &o.verdicts[3] else { panic!("{name}: {:?}", o.verdicts) };
        assert!(m.contains("[s=0]") && !m.contains("not decided"), "{name}: {m}");
        // a branch that makes no difference, on a comparison of a score with 0.5
        let o = run_edited(BUILD_NEW, name, "path", &[(rise, "    if (subgroupAny(new_max > 0.5)) { SH_SYNC(); }\n")], line).unwrap();
        assert_eq!(words(&o), ["UNKNOWN", "UNKNOWN", "UNKNOWN", "UNKNOWN", "ACCEPT"], "{name}: {:?}", o.verdicts);
        // the same without the vote is not uniform, and the concrete run shows it
        let o = run_edited(BUILD_NEW, name, "path-one", &[(rise, "    if (new_max > 0.5) { SH_SYNC(); }\n")], line).unwrap();
        assert!(matches!(&o.verdicts[0], Verdict::Reject(m) if m.contains("concrete run")), "{name}: {:?}", o.verdicts);
    }
}

/// Every descriptor set, binding and offset of every buffer changed alone in the SPIR-V: never
/// ACCEPT. Exchanged bindings are in attn_mutants.py.
#[test]
fn declarations_are_not_ignored() {
    for (module, line) in [("pack", SMALL[0].1), SMALL[0], SMALL[1]] {
        let b = bytes(module);
        let m = Module::parse(&b).unwrap();
        let mut n = 0;
        for i in &m.insts {
            // word of the literal and its new value
            let (at, x) = match (i.op, &i.w[..]) {
                (op::DECORATE, &[_, 34, s]) => (3, s + 1),
                (op::DECORATE, &[_, 33, s]) => (3, s + 7),
                (op::MEMBER_DECORATE, &[_, 0, 35, o]) => (4, o + 16),
                _ => continue,
            };
            n += 1;
            let mut y = b.clone();
            let k = 4 * (i.word + at);
            y[k..k + 4].copy_from_slice(&x.to_le_bytes());
            let o = with(module, &y, line);
            assert!(words(&o).iter().any(|w| *w != "ACCEPT") && o.verdicts[3] != Verdict::Accept, "{module}: word {}: {:?}", i.word, o.verdicts);
        }
        assert_eq!(n, 21, "{module}: three declarations of each of 7 buffers");
    }
}

/// A declaration the tool does not know is UNKNOWN on every point.
#[test]
fn unknown_declarations_are_unknown() {
    let b = bytes("d64");
    let m = Module::parse(&b).unwrap();
    // (instruction, operand, its value, new value)
    let cases = [
        ("execution mode LocalSizeHint", op::EXECUTION_MODE, 1, 17, 18),
        ("execution model Kernel", op::ENTRY_POINT, 0, 5, 6),
        ("memory model GLSL450", op::MEMORY_MODEL, 1, 3, 1),
        ("decoration Coherent", op::DECORATE, 1, 19, 23),
        ("integers of 16 bits", op::TYPE_INT, 1, 32, 16),
    ];
    for (name, o, k, old, new) in cases {
        let i = m.insts.iter().find(|i| i.op == o && i.w[k] == old).unwrap_or_else(|| panic!("{name}"));
        let mut y = b.clone();
        let at = 4 * (i.word + 1 + k);
        y[at..at + 4].copy_from_slice(&(new as u32).to_le_bytes());
        let mut ms = shipped();
        ms.prefill.insert("d64".into(), Module::parse(&y).unwrap());
        let case = parse_cases(SMALL[0].1, &ms, true).unwrap();
        let o = check_all(&ms, &case, &[Order::Rising], 1, 1).pop().unwrap();
        assert_eq!(words(&o), ["UNKNOWN"; 5], "{name}: {:?}", o.verdicts);
    }
}

/// Wrong shaders that `tv attn` once accepted, from the GLSL of the first version for d128:
/// (name, edits, point that must be REJECT). Needs glslc.
#[test]
fn once_accepted() {
    let sync = "    SH_SYNC();\n    [[unroll]] for (uint i = 0; i < MMAS_M; ++i) {\n      coopMatLoad(aq";
    let each = sync.replace("SH_SYNC();", "for (uint p = 0; p < 32u; ++p) { if (p == gl_SubgroupInvocationID) { SH_SYNC(); } }");
    let cases: [(&str, Vec<(&str, &str)>, usize); 4] = [
        // 0 / 0 for a row whose scores are all far below the start value
        ("start-finite", vec![("float row_max = NEG_INF;", "float row_max = -60000.0;")], 4),
        // the same barrier, but another dynamic instance for every invocation
        ("sync-iteration", vec![(sync, &each)], 0),
        ("id-segment", vec![("e_seg = gl_SubgroupInvocationID / WG_TILE_M;", "e_seg = gl_LocalInvocationID.x / WG_TILE_M;")], 0),
        ("write-input", vec![
            ("restrict readonly t_qBuffer", "restrict t_qBuffer"),
            ("  // ---- normalise and store ----\n", "  if (gl_SubgroupInvocationID == 0u) { t_q[q_base] = float16_t(0.0); }\n"),
        ], 2),
    ];
    for (name, edits, point) in cases {
        let Some(b) = edited(BUILD, "d128", name, &edits) else { return };
        let o = with("d128", &b, SMALL[1].1);
        assert_eq!(o.verdicts[point].word(), "REJECT", "{name}: {:?}", o.verdicts);
    }
}

/// Each OpControlBarrier removed alone, straight in the SPIR-V. Three are not needed (the
/// intervals they separate touch different arrays, or the same invocation's elements); the rest
/// must be races. d64 has 11 of the 13 SH_SYNC() of the source: the two under `SEGS > 1u` are
/// compiled out, so its barriers 5 and 8 are the source's 7 and 10.
#[test]
fn each_removed_barrier() {
    for (name, line) in SMALL {
        let b = bytes(name);
        let m = Module::parse(&b).unwrap();
        let bars: Vec<usize> = m.insts.iter().filter(|i| i.op == op::CONTROL_BARRIER).map(|i| i.word).collect();
        assert_eq!(bars.len(), if name == "d64" { 11 } else { 13 }, "{name}");
        let accepted: Vec<usize> = (0..bars.len())
            .filter(|&k| {
                let mut x = b.clone();
                nop(&mut x, bars[k], 4);
                let o = with(name, &x, line);
                assert_ne!(o.verdicts[0].word(), "UNKNOWN", "{name}: barrier {}", k + 1);
                o.verdicts[0] == Verdict::Accept
            })
            .map(|k| k + 1)
            .collect();
        assert_eq!(accepted, if name == "d64" { vec![5, 8] } else { vec![5, 7] }, "{name}: barriers whose removal is no race");
    }
}

/// Shared and buffer stores removed one at a time: nothing of what is stored may be unneeded.
#[test]
fn each_removed_store() {
    for (name, line) in [("pack", SMALL[0].1), SMALL[0], SMALL[1]] {
        let b = bytes(name);
        let m = Module::parse(&b).unwrap();
        let base = run(&shipped(), line);
        let cov = if name == "pack" { &base.cov_pack } else { &base.cov_prefill };
        let mut n = 0;
        for mi in memory_instructions(&m) {
            // Workgroup and StorageBuffer
            if ![op::STORE, op::COOPERATIVE_MATRIX_STORE_KHR].contains(&mi.op) || ![Some(4), Some(12)].contains(&mi.storage) || !cov[mi.idx] {
                continue;
            }
            let i = &m.insts[mi.idx];
            n += 1;
            let mut x = b.clone();
            nop(&mut x, i.word, i.w.len() + 1);
            let o = with(name, &x, line);
            assert!(words(&o).contains(&"REJECT"), "{name}: store at word {} removed: {:?}", i.word, o.verdicts);
        }
        assert!(n >= 2, "{name}: {n} stores");
    }
}

/// The module description as an argument: the same shader under another name gets the same
/// verdicts, and a description that dispatches too few work groups is rejected.
#[test]
fn variant_from_the_command_line() {
    let line = config().lines().find(|l| l.starts_with("prefill d64 ")).unwrap().replace("prefill d64 ", "prefill mine ");
    let shape = ["--shape", "mine 37 2 1 40 100"];
    let (code, out) = tv_attn(&["--variant", &line, shape[0], shape[1]]);
    assert_eq!(code, 0, "{out}");
    assert_eq!(out.matches(" ACCEPT\n").count(), 5, "{out}");
    let (code, out) = tv_attn(&["--variant", &line.replace("tile_m=32", "tile_m=64"), shape[0], shape[1]]);
    assert_eq!(code, 1, "{out}");
}

/// A mistyped argument is an error, not a verdict of the default modules.
#[test]
fn unknown_arguments_are_errors() {
    let shape = ["--shape", "d64 32 1 1 0 32"];
    for extra in [&["-offset.spv"][..], &["--prefil", "d64=x.spv"], &["--seed"], &["--seed", "1", "--seed", "2"], &["--only", "no-such-case"]] {
        let (code, out) = tv_attn(&[&shape[..], extra].concat());
        assert_eq!((code, out.as_str()), (2, ""), "{extra:?}");
    }
}

/// What the interpreter does not know is UNKNOWN with exit code 3, never ACCEPT.
#[test]
fn unsupported_is_unknown() {
    let mut b = bytes("d64");
    // the first OpFDiv (136) becomes OpOuterProduct (147), which the tool does not execute
    let m = Module::parse(&b).unwrap();
    let w = m.insts.iter().find(|i| i.op == 136).unwrap().word;
    let x = u32::from_le_bytes(b[4 * w..4 * w + 4].try_into().unwrap());
    b[4 * w..4 * w + 4].copy_from_slice(&(x & 0xffff_0000 | 147).to_le_bytes());
    let f = scratch("attn_outer.spv");
    std::fs::write(&f, &b).unwrap();
    let (code, out) = tv_attn(&["--prefill", &format!("d64={}", f.display()), "--shape", "d64 37 2 1 40 100"]);
    assert_eq!(code, 3, "{out}");
    assert!(out.contains("UNKNOWN") && !out.contains("value    ACCEPT"), "{out}");
}

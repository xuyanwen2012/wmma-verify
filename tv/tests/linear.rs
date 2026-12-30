//! Tests of `tv linear` (item 13).

use std::collections::BTreeSet;
use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;

use tv::check::repo_root;
use tv::linear::cli::{plan_of, run_case, run_with, shipped, shipped_fp16, Case, Modules};
use tv::linear::def::{self, El, Kind as Op, Shape};
use tv::linear::exec::Numbering;
use tv::linear::host;
use tv::linear::Answer;
use tv::spec::{Kind, Verdict};
use tv::spirv::{op, sha256, Module};

fn file(name: &str) -> Vec<Case> {
    Case::list(&std::fs::read_to_string(repo_root().join("tv/linear").join(name)).unwrap()).unwrap()
}
fn plan(c: &Case) -> host::Plan {
    host::plan(&c.layer, c.row().unwrap())
}

/// Kernels of ExecuTorch without cooperative matrices, for `--kernel`.
fn tiled() -> PathBuf {
    repo_root().join("ref/linear-tiled-66ce9d4fb1/build")
}

/// The modules are the ones README.md of the reference directory lists.
#[test]
fn modules_are_the_shipped_ones() {
    for (d, count) in [(shipped(), 19), (shipped_fp16(), 19), (tiled(), 4)] {
        let readme = std::fs::read_to_string(d.join("../README.md")).unwrap();
        let mut n = 0;
        for l in readme.lines().filter(|l| l.contains(".spv | ")) {
            let v: Vec<&str> = l.split('|').map(str::trim).collect();
            assert_eq!(sha256(&std::fs::read(d.join(v[1])).unwrap()), v[2], "{}", v[1]);
            n += 1;
        }
        assert_eq!(n, count);
    }
}

struct Rng(u64);
impl Rng {
    fn below(&mut self, n: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0 % n
    }
}

/// `def::y` against the loops of ExecuTorch's C++ references (`Q4gswLinearReference.cpp:13-48`,
/// `Dq8caQ4gswReference.cpp:14-50`), written out again here on the serialized bytes.
#[test]
fn definition_matches_the_reference_loops() {
    let mut r = Rng(0x9e37_79b9_7f4a_7c15);
    for (m, n, k, g) in [(3, 8, 16, 8), (2, 5, 24, 12), (4, 16, 64, 32), (1, 1, 8, 8), (5, 3, 32, 4)] {
        for kind in [Op::W4, Op::Da8W4] {
            let s = Shape { kind, m, n, k, g };
            let (mu, nu, ku, gu) = (m as usize, n as usize, k as usize, g as usize);
            let bytes: Vec<u8> = (0..nu * ku / 2).map(|_| r.below(256) as u8).collect();
            // integers, so that f64 sums are exact; scales [group, N] as the reference indexes them
            let scales: Vec<f64> = (0..nu * ku / gu).map(|_| 1.0 + r.below(9) as f64).collect();
            let x: Vec<f64> = (0..mu * ku).map(|_| r.below(256) as f64 - 128.0).collect();
            let sx: Vec<f64> = (0..mu).map(|_| 1.0 + r.below(9) as f64).collect();
            let zp: Vec<f64> = (0..mu).map(|_| r.below(256) as f64 - 128.0).collect();
            for b in 0..mu {
                for o in 0..nu {
                    let mut want = 0.0;
                    for i in 0..ku {
                        let byte = bytes[o * (ku / 2) + i / 2];
                        let w = if i % 2 == 0 { byte & 0xf } else { byte >> 4 } as i32 - 8;
                        let w = w as f64 * scales[(i / gu) * nu + o];
                        want += w * match kind {
                            Op::W4 => x[b * ku + i],
                            Op::Da8W4 => (x[b * ku + i] - zp[b]) * sx[b],
                            Op::Fp16 => unreachable!(),
                        };
                    }
                    let mut got = 0.0;
                    def::y(&s, b as u32, o as u32, &mut |c, f| {
                        got += f.iter().fold(c, |p, e| {
                            p * match *e {
                                El::X(m, k) | El::Xq(m, k) => x[m as usize * ku + k as usize],
                                El::Sx(m) => sx[m as usize],
                                El::Zp(m) => zp[m as usize],
                                El::W(..) => unreachable!(),
                                El::S(n, g) => scales[g as usize * nu + n as usize],
                                El::Q(n, k) => {
                                    let (at, shift) = def::weight_at(&s, n, k);
                                    ((bytes[at as usize] >> shift) & 0xf) as f64 - 8.0
                                }
                            }
                        })
                    });
                    assert_eq!(got, want, "{s:?} y[{b}][{o}]");
                }
            }
        }
    }
}

/// The shape set reaches every shipped linear and quantize module by the host's own choice.
#[test]
fn shape_set_covers_every_module() {
    let mut seen = BTreeSet::new();
    for c in file("shapes.txt").iter().filter(|c| c.row.is_none()) {
        let p = plan(c);
        for r in [Some(&p.pack), p.quant.as_ref(), Some(&p.linear)].into_iter().flatten() {
            seen.insert(r.shader.clone());
        }
    }
    let mut all: BTreeSet<String> = std::fs::read_dir(shipped())
        .unwrap()
        .filter_map(|f| f.unwrap().file_name().into_string().unwrap().strip_suffix(".spv").map(String::from))
        .collect();
    // 780M: the packed weight is a texture (WmmaLinear.cpp)
    assert!(all.remove("pack_q4_linear_weight_buffer"));
    assert_eq!(seen, all);
}

/// Shipped shaders on small layers: ACCEPT, every work group run, every element compared.
#[test]
fn shipped_shaders_are_accepted() {
    let small = ["s1", "s3", "s5", "f1", "f2", "f5", "f8", "f9", "d1", "d1i", "d1t", "d1ti", "d4", "d4i", "d4t", "d4ti"];
    let cs: Vec<Case> = file("shapes.txt").into_iter().filter(|c| small.contains(&c.name.as_str())).collect();
    assert_eq!(cs.len(), small.len());
    let mut ms = Modules::new(&shipped());
    for c in &cs {
        let a = run_case(&mut ms, c, &plan(c), 2, &Numbering::ALL);
        assert!(matches!(a.verdict, Verdict::Accept), "{}: {:?}", c.name, a.verdict);
        assert_eq!(a.stats.numberings, 3, "{}", c.name);
        assert_eq!(a.stats.linear, a.stats.groups, "{}", c.name);
        assert_eq!(a.stats.elements, c.layer.s.m as u64 * c.layer.s.n as u64, "{}", c.name);
        let sums = if c.layer.s.kind == Op::W4 { 0 } else { c.layer.s.m as u64 * def::groups(&c.layer.s) as u64 };
        assert_eq!(a.stats.sums, sums, "{}", c.name);
    }
}

/// The early return of the quantize shader is reported, and nothing else is.
#[test]
fn early_return_is_reported() {
    let cs = file("shapes_early_return.txt");
    let mut ms = Modules::new(&shipped());
    for c in cs.iter().filter(|c| ["e1", "e3", "e6"].contains(&c.name.as_str())) {
        let a = run_case(&mut ms, c, &plan(c), 2, &Numbering::ALL);
        match &a.verdict {
            Verdict::Reject(v) => assert!(v.iter().all(|x| x.kind == Kind::Barrier), "{}: {}", c.name, v[0].text),
            v => panic!("{}: {v:?}", c.name),
        }
        assert!(matches!(a.rest, Some(Verdict::Accept)), "{}: {:?}", c.name, a.rest);
    }
}

fn with_words(name: &str, tag: &str, f: impl Fn(&mut [u32], &Module)) -> PathBuf {
    let b = std::fs::read(shipped().join(format!("{name}.spv"))).unwrap();
    let mut w: Vec<u32> = b.chunks(4).map(|b| u32::from_le_bytes(b.try_into().unwrap())).collect();
    f(&mut w, &Module::parse(&b).unwrap());
    let p = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("linear-{tag}.spv"));
    std::fs::write(&p, w.iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<_>>()).unwrap();
    p
}

fn ask(c: &Case, shader: &str, p: PathBuf) -> Answer {
    let mut ms = Modules::new(&shipped());
    ms.replace.insert(shader.into(), p);
    run_case(&mut ms, c, &plan(c), 2, &Numbering::ALL)
}

/// SPIR-V edits of three linear kernels, a quantize shader and the pack shader: each control
/// barrier removed is a race, each output store removed leaves elements out. The exception is the
/// first barrier of the 8da4w kernel: nothing written before it is read before the next one.
#[test]
fn removed_instructions_are_rejected() {
    let cs = file("shapes.txt");
    for name in ["s3", "d1", "d1ti"] {
        let c = cs.iter().find(|c| c.name == name).unwrap();
        let p = plan(c);
        for r in [Some(&p.pack), p.quant.as_ref(), Some(&p.linear)].into_iter().flatten() {
            let m = Module::parse(&std::fs::read(shipped().join(format!("{}.spv", r.shader))).unwrap()).unwrap();
            let first = m.insts.iter().find(|i| i.op == op::CONTROL_BARRIER).map(|i| i.word);
            let mut n = 0;
            for i in m.insts.iter().filter(|i| [op::CONTROL_BARRIER, op::IMAGE_WRITE].contains(&i.op)) {
                let out = with_words(&r.shader, &format!("{name}-{}", i.word), |w, _| w[i.word..i.word + i.w.len() + 1].fill(0x0001_0000));
                let v = ask(c, &r.shader, out).verdict;
                if r.shader.starts_with("linear_dq8ca") && Some(i.word) == first {
                    assert!(matches!(v, Verdict::Accept), "{}: {v:?}", r.shader);
                    continue;
                }
                let Verdict::Reject(v) = v else { panic!("{} word {} removed: {v:?}", r.shader, i.word) };
                if i.op == op::CONTROL_BARRIER {
                    assert_eq!(v[0].kind, Kind::Race, "{} word {}: {}", r.shader, i.word, v[0].text);
                }
                n += 1;
            }
            assert!(n >= 1, "{}: {n} edits", r.shader);
        }
    }
}

/// What the tool has no rule for is UNKNOWN.
#[test]
fn unsupported_is_unknown() {
    let cs = file("shapes.txt");
    let c = cs.iter().find(|c| c.name == "d1").unwrap();
    let p = plan(c);
    // int8 matrices multiplied without the signedness operands
    let out = with_words(&p.linear.shader, "unsigned", |w, m| {
        let i = m.insts.iter().find(|i| i.op == op::COOPERATIVE_MATRIX_MUL_ADD_KHR).unwrap();
        w[i.word + i.w.len()] = 0;
    });
    let a = ask(c, &p.linear.shader, out);
    assert!(matches!(a.verdict, Verdict::Unknown(_)), "{:?}", a.verdict);
    // an instruction that this tool does not execute
    let out = with_words(&p.linear.shader, "fmod", |w, m| {
        let i = m.insts.iter().find(|i| i.op == op::F_ADD).unwrap();
        w[i.word] = (w[i.word] & 0xffff_0000) | 141;
    });
    let a = ask(c, &p.linear.shader, out);
    assert!(matches!(&a.verdict, Verdict::Unknown(e) if e.contains("OpFMod")), "{:?}", a.verdict);
    let a = ask(c, &p.linear.shader, "does/not/exist.spv".into());
    assert!(matches!(a.verdict, Verdict::Unknown(_)));
}

/// Host parameters that do not belong to the layer are not accepted.
#[test]
fn wrong_parameters_are_rejected() {
    let cs = file("shapes.txt");
    let c = cs.iter().find(|c| c.name == "d2").unwrap();
    let mut ms = Modules::new(&shipped());
    let no = |ms: &mut Modules, p: &host::Plan, what: &str| {
        let v = run_case(ms, c, p, 2, &Numbering::ALL).verdict;
        assert!(matches!(v, Verdict::Reject(_)), "{what}: {v:?}");
    };
    let mut p = plan(c);
    p.linear.groups[1] -= 1;
    no(&mut ms, &p, "one row of work groups less");
    let mut p = plan(c);
    p.pack.groups[0] -= 1;
    no(&mut ms, &p, "weight pack one work group short");
    let mut p = plan(c);
    p.quant.as_mut().unwrap().groups[1] -= 1;
    no(&mut ms, &p, "quantize one work group short");
}

/// Layers the host's conditions keep away, run anyway: what the shader needs.
#[test]
fn host_conditions() {
    let cs = file("conditions.txt");
    for c in cs.iter().filter(|c| c.name.starts_with('n')) {
        assert!(c.row().is_err(), "{} is selected", c.name);
    }
    let mut ms = Modules::new(&shipped());
    let mut kind = |n: &str| {
        let c = cs.iter().find(|c| c.name == n).unwrap();
        match run_case(&mut ms, c, &plan(c), 2, &Numbering::ALL).verdict {
            Verdict::Reject(v) => Some(v[0].kind),
            Verdict::Accept => None,
            Verdict::Unknown(e) => panic!("{n}: {e}"),
        }
    };
    assert_eq!(kind("x1"), None);
    assert_eq!(kind("x3"), Some(Kind::Bounds));
    assert_eq!(kind("x4"), Some(Kind::Value));
    assert_eq!(kind("x5"), Some(Kind::Value));
}

/// Shaders that an earlier version accepted or that are close to such ones, with right controls
/// (`tv/linear/regress`; the first is the case a reviewer found).
#[test]
fn regressions() {
    let d = repo_root().join("tv/linear/regress");
    let build = std::fs::read_to_string(d.join("BUILD.txt")).unwrap();
    let text = std::fs::read_to_string(d.join("cases.txt")).unwrap();
    let rows: Vec<Vec<&str>> = text.lines().filter(|l| !l.starts_with('#')).map(|l| l.split('|').map(str::trim).collect()).collect();
    let run = |t: &Vec<&str>| -> Result<(), String> {
        let c = Case::parse(&format!("{} {}", t[0], t[3])).unwrap();
        let mut p = plan(&c);
        p.linear.shared += t.get(7).map_or(0, |x| x.parse().unwrap());
        let shader = match t[2] {
            "pack" => &p.pack.shader,
            "quant" => &p.quant.as_ref().unwrap().shader,
            _ => &p.linear.shader,
        };
        let file = d.join(format!("{}.spv", t[1]));
        let hash = sha256(&std::fs::read(&file).unwrap());
        assert!(build.contains(&format!("{hash}  {}.spv", t[1])), "{}: not the module of BUILD.txt", t[1]);
        let mut ms = Modules::new(&shipped());
        ms.replace.insert(shader.clone(), file);
        let v = run_case(&mut ms, &c, &p, 1, &Numbering::ALL).verdict;
        let why = match &v {
            Verdict::Accept => "",
            Verdict::Reject(v) => &v[0].text,
            Verdict::Unknown(e) => e,
        };
        if v.word() == t[4] && why.contains(t[5]) { Ok(()) } else { Err(format!("{}: {} {why}", t[0], v.word())) }
    };
    let next = AtomicUsize::new(0);
    let bad = Mutex::new(vec![]);
    std::thread::scope(|s| {
        for _ in 0..3 {
            s.spawn(|| {
                while let Some(t) = rows.get(next.fetch_add(1, Ordering::SeqCst)) {
                    if let Err(e) = run(t) {
                        bad.lock().unwrap().push(e);
                    }
                }
            });
        }
    });
    let bad = bad.into_inner().unwrap();
    assert!(bad.is_empty(), "{}", bad.join("\n"));
    let holes = rows.iter().filter(|t| t[4] != "ACCEPT" && t[6] == "ACCEPT").count();
    println!("{} cases, {holes} of them holes of the earlier version", rows.len());
    assert!(holes >= 30);
}

/// `--kernel` and `--json`: shaders that the host does not know, compiled for Vulkan 1.3 (tv/linear/kernel/build.py).
#[test]
fn foreign_kernels() {
    let d = repo_root().join("tv/linear/kernel");
    let ask = |name: &str, more: &[&str]| -> (i32, String) {
        let out = std::env::temp_dir().join(format!("tv-{}-{name}.json", std::process::id()));
        // the first of two values counts
        let mut a: Vec<String> = more.iter().map(|x| x.to_string()).collect();
        a.extend(["--tile", "128,128", "--local", "256,1,1", "--sg", "32", "--shared", "65536"].map(String::from));
        a.extend(["--kernel".into(), d.join(format!("{name}.spv")).display().to_string()]);
        a.extend(["--shapes".into(), d.join("shapes.txt").display().to_string(), "--json".into(), out.display().to_string()]);
        let code = tv::linear::cli::main(&a);
        let text = std::fs::read_to_string(&out).unwrap_or_default();
        let _ = std::fs::remove_file(&out);
        (code, text)
    };
    let count = |t: &str, x: &str| t.matches(x).count();
    let (code, text) = ask("right", &[]);
    assert!(code == 0 && count(&text, "\"verdict\": \"accept\"") == 4, "{text}");
    assert!(text.contains("\"schema\": \"wmma_verify.check.v1\"") && count(&text, "\"numberings_run\": 3") == 3, "{text}");
    assert!(text.contains(&sha256(&std::fs::read(d.join("right.spv")).unwrap())), "{text}");
    // the last layer has one chunk of K, so nothing comes to the barrier in the loop; in the others something does
    let never: Vec<bool> = text.lines().filter(|l| l.contains("blocks_never_run")).map(|l| {
        l.split("blocks_never_run").nth(1).unwrap().contains("OpControlBarrier")
    }).collect();
    assert!(never.len() == 3 && never.iter().filter(|x| **x).count() == 1, "{text}");
    let (code, text) = ask("subgroup-barrier", &[]);
    assert!(code == 1 && count(&text, "\"kind\": \"race\"") == 3, "{text}");
    // one chunk of K never comes to the barrier in the loop
    let (code, text) = ask("no-barrier-in-loop", &[]);
    assert!(code == 1 && count(&text, "\"kind\": \"race\"") == 2 && count(&text, "\"verdict\": \"accept\"") == 1, "{text}");
    let (code, text) = ask("own-size", &[]);
    assert!(code == 3 && count(&text, "\"verdict\": \"unknown\"") == 4 && text.contains("constants 0 to 2"), "{text}");
    let (code, text) = ask("right", &["--shared", "1024"]);
    assert!(code == 3 && text.contains("bytes of shared memory"), "{text}");
    // a subgroup does not lie in one row of the work group
    let (code, text) = ask("right", &["--local", "16,16,1"]);
    assert!(code == 3 && text.contains("is not a multiple of the subgroup size"), "{text}");
    // usage errors: a constant that the host sets, a row of the host
    assert_eq!(ask("right", &["--constant", "5=1"]).0, 2);
    assert_eq!(ask("right", &["--row", "t128x128k32g24"]).0, 2);
}

/// Ways to write a 4w kernel that the shipped ones do not use, `tv/linear/kernel/q4.comp`.
#[test]
fn foreign_q4_kernels() {
    let d = repo_root().join("tv/linear/kernel");
    let ask = |name: &str, more: &[&str]| -> (i32, String) {
        let out = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join("q4.json");
        let mut a: Vec<String> = ["--tile", "32,32", "--local", "64,1,1", "--sg", "32", "--shared", "32768"].map(String::from).to_vec();
        a.extend(["--kernel".into(), d.join(format!("q4-{name}.spv")).display().to_string(), "--json".into(), out.display().to_string()]);
        a.extend(["--shapes".into(), d.join("shapes_q4.txt").display().to_string()]);
        a.extend(more.iter().map(|x| x.to_string()));
        (tv::linear::cli::main(&a), std::fs::read_to_string(&out).unwrap())
    };
    let count = |t: &str, x: &str| t.matches(x).count();
    for name in ["right", "hint"] {
        let (code, text) = ask(name, &[]);
        assert!(code == 0 && count(&text, "\"assumes\": []") == 2 && count(&text, "\"numberings_run\": 3") == 2, "{name}: {text}");
    }
    for (name, kind) in [("no-subgroup-barrier", "race"), ("other-subgroup", "race"), ("read-both", "race"), ("offset", "value"), ("factor", "value")] {
        let (code, text) = ask(name, &[]);
        assert!(code == 1 && count(&text, "\"verdict\": \"reject\"") == 3 && count(&text, &format!("\"kind\": \"{kind}\"")) >= 2, "{name}: {text}");
    }
    // with this numbering alone, the race is between a write and the read of the other subgroup before the last one
    let (code, text) = ask("read-both", &["--sgmap", "consecutive"]);
    assert!(code == 1 && text.contains("\"kind\": \"race\""), "{text}");
}

/// ExecuTorch's fp16 kernels, by the host's own choice and with the other layouts of the weight. All but one
/// linear module (cooperative matrices, `foreign_fp16_kernels`) and both pack modules run.
#[test]
fn fp16_shaders_are_accepted() {
    let cs = file("shapes_fp16.txt");
    let mut ms = Modules::new(&shipped());
    let mut seen = BTreeSet::new();
    for c in &cs {
        let (p, name) = plan_of(c, None).unwrap();
        seen.extend([p.pack.shader.clone(), name.clone()]);
        let a = run_with(&mut ms, c, &p, 2, &Numbering::ALL, true);
        assert!(matches!(a.verdict, Verdict::Accept), "{}: {:?}", c.name, a.verdict);
        assert_eq!((a.stats.linear, a.stats.numberings), (a.stats.groups, 3), "{}", c.name);
        assert_eq!(a.stats.elements, c.layer.s.m as u64 * c.layer.s.n as u64, "{}", c.name);
        // texture3d kernels without panels, and `_acc32`, add up in fp32
        let fp32 = name.contains("_acc32") || name.contains("texture3d") && !name.contains("panel");
        assert_eq!(a.stats.halved, !fp32, "{}", c.name);
        if c.layer.s.m < 8 && c.layer.s.k < 64 {
            let a = run_case(&mut ms, c, &p, 1, &Numbering::ALL);
            let why = if let Verdict::Unknown(e) = &a.verdict { e.as_str() } else { "" };
            assert!(if fp32 { matches!(a.verdict, Verdict::Accept) } else { why.contains("in fp16") }, "{}: {:?}", c.name, a.verdict);
        }
    }
    let all: BTreeSet<String> = std::fs::read_dir(shipped_fp16())
        .unwrap()
        .filter_map(|f| f.unwrap().file_name().into_string().unwrap().strip_suffix(".spv").map(String::from))
        .filter(|n| n != "linear_coopmat_half")
        .collect();
    assert_eq!(seen, all);
}

/// Wrong dispatches and constants for the same kernels.
#[test]
fn wrong_fp16_parameters_are_rejected() {
    let cs = file("shapes_fp16.txt");
    let c = cs.iter().find(|c| c.name == "a1").unwrap();
    let mut ms = Modules::new(&shipped());
    let mut kind = |edit: &dyn Fn(&mut host::Plan)| {
        let mut p = plan_of(c, None).unwrap().0;
        edit(&mut p);
        match run_with(&mut ms, c, &p, 2, &Numbering::ALL, true).verdict {
            Verdict::Reject(v) => v[0].kind,
            v => panic!("{v:?}"),
        }
    };
    assert_eq!(kind(&|p| p.linear.groups[1] -= 1), Kind::Ownership);
    assert_eq!(kind(&|p| p.pack.groups[0] -= 1), Kind::Value);
    // the weight in panels of 1 block, or not in panels, read as panels of 2
    assert_eq!(kind(&|p| _ = p.pack.spec.insert(3, 1)), Kind::Value);
    assert_eq!(kind(&|p| _ = p.pack.spec.insert(3, 0)), Kind::Value);
    // a bias, which the layer does not have: not decided
    let mut p = plan_of(c, None).unwrap().0;
    p.linear.spec.insert(3, 1);
    let v = run_with(&mut ms, c, &p, 2, &Numbering::ALL, true).verdict;
    assert!(matches!(&v, Verdict::Unknown(e) if e.contains("t_bias")), "{v:?}");
}

/// fp16 kernels that the host does not know: `tv/linear/kernel/fp16.comp` and ExecuTorch's kernel with cooperative
/// matrices.
#[test]
fn foreign_fp16_kernels() {
    let d = repo_root().join("tv/linear/kernel");
    let ask = |file: PathBuf, more: &[&str]| -> (i32, String) {
        let out = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join("fp16.json");
        let mut a: Vec<String> = more.iter().map(|x| x.to_string()).collect();
        a.extend(["--tile", "32,32", "--local", "64,1,1", "--sg", "32", "--shared", "32768"].map(String::from));
        a.extend(["--kernel".into(), file.display().to_string(), "--json".into(), out.display().to_string()]);
        if !more.contains(&"--op") {
            a.extend(["--shapes".into(), d.join("shapes_fp16.txt").display().to_string()]);
        }
        (tv::linear::cli::main(&a), std::fs::read_to_string(&out).unwrap())
    };
    let own = |name: &str| d.join(format!("fp16-{name}.spv"));
    let count = |t: &str, x: &str| t.matches(x).count();
    let (code, text) = ask(own("right"), &[]);
    assert!(code == 0 && count(&text, "\"assumes\": []") == 2 && count(&text, "\"weight_layout\": \"buffer\"") == 2, "{text}");
    let (code, text) = ask(own("half"), &[]);
    assert!(code == 3 && count(&text, "--fp16-sums") == 2, "{text}");
    let (code, text) = ask(own("half"), &["--fp16-sums"]);
    assert!(code == 0 && count(&text, "\"assumes\": [\"fp16-sums\"]") == 2, "{text}");
    let (code, text) = ask(own("block-order"), &[]);
    assert!(code == 1 && count(&text, "\"verdict\": \"reject\"") == 3 && !text.contains("\"bounds\""), "{text}");
    // the last row of the input is the last of the buffer
    let (code, text) = ask(own("input-row"), &[]);
    assert!(code == 1 && count(&text, "\"kind\": \"value\"") >= 2 && text.contains("\"kind\": \"bounds\""), "{text}");
    let (code, text) = ask(own("no-barrier"), &[]);
    assert!(code == 1 && count(&text, "\"kind\": \"race\"") == 1 && count(&text, "\"verdict\": \"accept\"") == 1, "{text}");
    // what is in the padding of a row does not matter, but two work groups must not write it at the same time
    for (shape, wrong) in [("32,29,16", 3), ("64,31,16", 1)] {
        let layer = ["--op", "fp16", "--shape", shape, "--io", "buffer", "--weight", "buffer"];
        let (code, text) = ask(own("right"), &layer);
        assert!(code == 0, "{text}");
        let (code, text) = ask(own("padding-twice"), &layer);
        assert!(code == wrong && text.contains("(padding) is written twice") && text.contains("\"kind\": \"ownership\"") == (wrong == 1), "{text}");
    }

    let layer = |m: &'static str| ["--op", "fp16", "--shape", m, "--io", "buffer", "--weight", "buffer"];
    let size = ["--tile", "64,64", "--local", "256,1,1", "--sg", "64"];
    let coopmat = shipped_fp16().join("linear_coopmat_half.spv");
    let (code, text) = ask(coopmat.clone(), &[&layer("128,192,96")[..], &size[..]].concat());
    assert!(code == 0 && text.contains("\"assumes\": []"), "{text}");
    // Linear.cpp: it needs whole tiles
    for m in ["65,64,32", "64,64,48"] {
        let (code, text) = ask(coopmat.clone(), &[&layer(m)[..], &size[..]].concat());
        assert!(code == 1 && text.contains("\"kind\": \"bounds\""), "{text}");
    }
    // ExecuTorch counts the rows on x
    let panel = shipped_fp16().join("linear_vec_panel_n16_texture3d_buffer_half.spv");
    let layer = ["--op", "fp16", "--shape", "32,128,16", "--io", "texture3d", "--weight", "panel4", "--fp16-sums"];
    let size = ["--tile", "16,128", "--local", "8,8,1"];
    let (code, text) = ask(panel.clone(), &[&layer[..], &size[..], &["--rows-on", "x"]].concat());
    assert!(code == 0, "{text}");
    let (code, text) = ask(panel, &[&layer[..], &size[..]].concat());
    assert!(code == 1 && text.contains("is never written"), "{text}");
}

/// 8da4w kernels that are not the host's: ExecuTorch's own without cooperative matrices, where a new kernel may start
/// from, and small ones that add up the int8 x 4-bit products in six ways (tv/linear/kernel/dq8ca.comp).
#[test]
fn foreign_8da4w_kernels() {
    let d = repo_root().join("tv/linear/kernel");
    let ask = |file: PathBuf, more: &[&str]| -> (i32, String) {
        let name = file.file_stem().unwrap().to_str().unwrap().to_string();
        let out = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("{name}.json"));
        let mut a: Vec<String> = more.iter().map(|x| x.to_string()).collect();
        a.extend(["--tile", "32,64", "--local", "8,4,1", "--sg", "32", "--shared", "32768"].map(String::from));
        a.extend(["--kernel".into(), file.display().to_string(), "--json".into(), out.display().to_string()]);
        if !more.contains(&"--op") {
            a.extend(["--shapes".into(), d.join("shapes_dq8ca.txt").display().to_string()]);
        }
        (tv::linear::cli::main(&a), std::fs::read_to_string(&out).unwrap())
    };
    let own = |name: &str| d.join(format!("dq8ca-{name}.spv"));
    std::thread::scope(|s| {
        for name in ["signed", "unsigned", "fields", "floats", "int8", "ints"] {
            s.spawn(move || {
                let (code, text) = ask(own(name), &[]);
                assert!(code == 0 && text.matches("\"verdict\": \"accept\"").count() == 3, "{name}: {text}");
            });
        }
    });
    for name in ["no-offset", "sum-row"] {
        let (code, text) = ask(own(name), &[]);
        assert!(code == 1 && text.contains("\"kind\": \"value\", \"shader\": \"linear\""), "{name}: {text}");
    }
    let up = |name: &str| tiled().join(format!("linear_{name}_texture2d_half{}.spv", if name.starts_with('d') { "_zpint8" } else { "" }));
    let layer = |op: &'static str, shape: &'static str, io: &'static str| {
        ["--op", op, "--shape", shape, "--io", io, "--zp", if op == "4w" { "-" } else { "int8" }, "--local", "8,8,1", "--sg", "64"]
    };
    for io in ["texture3d", "buffer"] {
        let (code, text) = ask(up(&format!("dq8ca_q4gsw_tiled_{io}")), &layer("8da4w", "36,72,128,32", io));
        assert!(code == 0, "{text}");
    }
    // the fault is not the kernel's: 3 groups, for which ExecuTorch's quantize shader does not come to its barrier
    let (code, text) = ask(up("dq8ca_q4gsw_tiled_texture3d"), &layer("8da4w", "32,64,96,32", "texture3d"));
    assert!(code == 1 && text.contains("\"kind\": \"uniformity\", \"shader\": \"quantize\""), "{text}");
    let (code, text) = ask(up("q4gsw_tiled_texture3d"), &layer("4w", "36,72,96,32", "texture3d"));
    assert!(code == 0 && text.contains("\"assumes\": []"), "{text}");
    // the output is a buffer of fp16, and the sums are
    let (code, text) = ask(up("q4gsw_tiled_buffer"), &layer("4w", "36,72,96,32", "buffer"));
    assert!(code == 3 && text.contains("--fp16-sums"), "{text}");
    let (code, text) = ask(up("q4gsw_tiled_buffer"), &[&layer("4w", "36,72,96,32", "buffer")[..], &["--fp16-sums"]].concat());
    assert!(code == 0 && text.contains("\"assumes\": [\"fp16-sums\"]"), "{text}");
}

/// Kernels made from `tv/linear/kernel/<family>.comp`: the exit code and the JSON of one.
fn made(family: &str, name: &str, tile: &str, local: &str, more: &[&str]) -> (i32, String) {
    let d = repo_root().join("tv/linear/kernel");
    let out = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("{family}-{name}{}.json", more.len()));
    let mut a: Vec<String> = ["--tile", tile, "--local", local, "--sg", "32", "--shared", "32768"].map(String::from).to_vec();
    a.extend(["--kernel".into(), d.join(format!("{family}-{name}.spv")).display().to_string(), "--json".into(), out.display().to_string()]);
    a.extend(["--shapes".into(), d.join(format!("shapes_{family}.txt")).display().to_string()]);
    a.extend(more.iter().map(|x| x.to_string()));
    let code = tv::linear::cli::main(&a);
    (code, std::fs::read_to_string(&out).unwrap())
}
fn count(t: &str, x: &str) -> usize {
    t.matches(x).count()
}
const HARMLESS: &str = "\"harmless\": true";

/// Operations over the subgroup, `tv/linear/kernel/groups.comp`.
#[test]
fn operations_over_the_subgroup() {
    let ask = |name: &str, more: &[&str]| made("groups", name, "2,4", "64,1,1", more);
    for way in (1..=15).filter(|w| ![12, 13].contains(w)) {
        let (code, text) = ask(&format!("w{way}"), &[]);
        assert!(code == 0 && count(&text, "\"assumes\": []") == 2 && !text.contains(HARMLESS), "{way}: {text}");
    }
    // a sum in fp16: only the precision is open
    let (code, text) = ask("w12", &[]);
    assert!(code == 3 && count(&text, "--fp16-sums") == 2 && count(&text, "\"harmless\": true, \"opaque\": []") == 2, "{text}");
    let (code, text) = ask("w12", &["--fp16-sums"]);
    assert!(code == 0 && count(&text, "\"assumes\": [\"fp16-sums\"]") == 2, "{text}");
    // constants whose sum depends on the order
    let (code, text) = ask("w13", &[]);
    assert!(code == 3 && count(&text, "not exact in every order") >= 2, "{text}");
    for (fault, kind) in [(1, "value"), (3, ""), (4, ""), (5, ""), (6, "value"), (7, "value"), (8, "race"), (10, "bounds"), (12, "ownership"), (13, "value")] {
        let (code, text) = ask(&format!("f{fault}"), &[]);
        assert!(code == 1 && text.contains(&format!("\"kind\": \"{kind}")) && !text.contains(HARMLESS), "{fault}: {text}");
    }
    // not executed by the whole subgroup, or not provably
    for fault in [2, 9, 11] {
        let (code, text) = ask(&format!("f{fault}"), &[]);
        assert!(code == 3 && !text.contains(HARMLESS), "{fault}: {text}");
    }
}

/// Integers of 8 and 16 bits, matrices without sign and single elements of matrices, `tv/linear/kernel/small.comp`.
#[test]
fn small_integers_and_elements() {
    let ask = |name: &str| made("small", name, "16,16", "32,1,1", &[]);
    for way in 1..=7 {
        let (code, text) = ask(&format!("w{way}"));
        assert!(code == 0 && count(&text, "\"assumes\": []") == 2 && count(&text, "\"numberings_run\": 3") == 2, "{way}: {text}");
    }
    for (fault, kind) in [(1, "value"), (2, "value"), (4, "value"), (5, "value"), (6, "race"), (7, "bounds"), (8, "bounds")] {
        let (code, text) = ask(&format!("f{fault}"));
        assert!(code == 1 && text.contains(&format!("\"kind\": \"{kind}\"")), "{fault}: {text}");
        // 2 is right if every invocation holds the elements of one row, 8 if each holds as many
        assert_eq!([2, 8].contains(&fault), text.contains("which elements of a cooperative matrix each invocation holds"), "{fault}: {text}");
    }
    for (scan, right) in [(1, true), (2, false), (3, true), (4, false)] {
        let (code, text) = ask(&format!("s{scan}"));
        assert!(if right { code == 0 } else { code == 1 && text.contains("\"kind\": \"value\"") }, "{scan}: {text}");
    }
    let (code, text) = ask("f3");
    assert!(code == 3 && count(&text, "may leave 16 bits") >= 2, "{text}");
}

/// `harmless`: a kernel with an operation that the tool has no value for, if nothing but the output depends on it.
#[test]
fn harmless_or_not() {
    let ask = |name: &str| made("small", name, "16,16", "32,1,1", &[]);
    let (code, text) = ask("r1");
    assert!(code == 3 && count(&text, HARMLESS) == 2 && count(&text, "\"opaque\": [\"GLSL.std.450 instruction 31") == 2, "{text}");
    for (name, what) in [("r2", "an address that depends"), ("r3", "control flow (invocation"), ("r4", "control flow (invocation")] {
        let (code, text) = ask(name);
        assert!(code == 3 && count(&text, what) == 2 && !text.contains("harmless") && !text.contains("opaque"), "{name}: {text}");
    }
    let (code, text) = ask("r1-race");
    assert!(code == 1 && text.contains("\"kind\": \"race\"") && !text.contains("harmless"), "{text}");
    // only the accesses, not the numbers
    for (name, more) in [("w1", HARMLESS), ("w4", HARMLESS), ("w7", HARMLESS), ("r1", HARMLESS), ("f1", HARMLESS), ("r2", "an address"), ("f6", "\"kind\": \"race\""), ("f7", "\"kind\": \"bounds\"")] {
        let (code, text) = made("small", name, "16,16", "32,1,1", &["--no-values"]);
        assert!(code == if name.starts_with('f') && name != "f1" { 1 } else { 3 } && count(&text, more) >= 2, "{name}: {text}");
    }
    // not in every numbering
    let (code, text) = made("small", "r1", "16,16", "32,1,1", &["--sgmap", "shuffled"]);
    assert!(code == 3 && !text.contains("harmless"), "{text}");
}

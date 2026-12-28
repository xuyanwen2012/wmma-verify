//! Tests of `tv linear` (item 13).

use std::collections::BTreeSet;
use std::path::PathBuf;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;

use tv::check::repo_root;
use tv::linear::cli::{run_case, shipped, Case, Modules};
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

/// The modules are the ones README.md of the reference directory lists.
#[test]
fn modules_are_the_shipped_ones() {
    let readme = std::fs::read_to_string(repo_root().join("ref/linear-e21d1ed1c7/README.md")).unwrap();
    let mut n = 0;
    for l in readme.lines().filter(|l| l.contains(".spv | ")) {
        let v: Vec<&str> = l.split('|').map(str::trim).collect();
        assert_eq!(sha256(&std::fs::read(shipped().join(v[1])).unwrap()), v[2], "{}", v[1]);
        n += 1;
    }
    assert_eq!(n, 19);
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
                        };
                    }
                    let mut got = 0.0;
                    def::y(&s, b as u32, o as u32, &mut |c, f| {
                        got += f.iter().fold(c, |p, e| {
                            p * match *e {
                                El::X(m, k) | El::Xq(m, k) => x[m as usize * ku + k as usize],
                                El::Sx(m) => sx[m as usize],
                                El::Zp(m) => zp[m as usize],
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
    // an instruction the parser does not know
    let out = with_words(&p.linear.shader, "fmod", |w, m| {
        let i = m.insts.iter().find(|i| i.op == op::F_ADD).unwrap();
        w[i.word] = (w[i.word] & 0xffff_0000) | 141;
    });
    let a = ask(c, &p.linear.shader, out);
    assert!(matches!(&a.verdict, Verdict::Unknown(e) if e.contains("141")), "{:?}", a.verdict);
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

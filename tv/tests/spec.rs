//! Tests of `tv spec` (item 10).

use std::path::PathBuf;
use std::process::Command;

use tv::check::{load_module, parse_cases, repo_root, Case, Lean, PACK, VARIANTS};
use tv::conv2d::products;
use tv::kernel::{Epi, Shape};
use tv::spec::exec::SgMap;
use tv::spec::cli::{load, run_table, Options};
use tv::spec::{check, pack_dispatch, Answer, Kernel, Kind, Verdict};
use tv::spirv::{op, sha256, Module};

fn dir() -> PathBuf {
    repo_root().join("tv/variants")
}
fn kernels() -> Vec<Kernel> {
    Kernel::parse(&std::fs::read_to_string(dir().join("kernels.txt")).unwrap()).unwrap()
}
fn cases() -> Vec<Case> {
    parse_cases(&std::fs::read_to_string(dir().join("shapes.txt")).unwrap()).unwrap()
}
fn lean() -> Lean {
    Lean { exe: repo_root().join("lean/.lake/build/bin/tvgen") }
}

/// The Rust definition of conv2d has the same products as Lean's `Shape.conv`, each with the
/// same multiplicity, for every output element of 14 small shapes.
#[test]
fn definition_matches_lean() {
    let shapes: [[u32; 14]; 14] = [
        [4, 4, 1, 4, 4, 1, 3, 3, 1, 1, 1, 1, 1, 1],
        [4, 4, 3, 4, 4, 5, 3, 3, 1, 1, 1, 1, 1, 1],
        [7, 5, 2, 3, 3, 3, 3, 2, 2, 1, 0, 0, 1, 1],
        [6, 9, 2, 2, 4, 2, 2, 3, 3, 2, 1, 0, 1, 1],
        [9, 7, 1, 5, 3, 2, 3, 3, 1, 1, 0, 0, 2, 2],
        [8, 6, 3, 3, 4, 1, 2, 3, 2, 1, 1, 0, 2, 2],
        [3, 4, 2, 9, 10, 2, 3, 3, 1, 1, 4, 4, 1, 1],
        [5, 5, 5, 5, 5, 3, 1, 1, 1, 1, 0, 0, 1, 1],
        [2, 11, 4, 2, 4, 6, 5, 1, 1, 2, 0, 1, 1, 1],
        [11, 2, 4, 5, 2, 3, 1, 5, 2, 1, 2, 0, 1, 1],
        [1, 1, 7, 1, 1, 9, 1, 1, 1, 1, 0, 0, 1, 1],
        [6, 6, 2, 3, 2, 2, 2, 2, 2, 3, 1, 2, 3, 1],
        [10, 3, 1, 4, 5, 2, 3, 2, 3, 1, 2, 2, 1, 2],
        [5, 6, 3, 2, 2, 4, 4, 5, 1, 2, 0, 0, 1, 1],
    ];
    let mut lines = 0;
    for f in shapes {
        let s = Shape::from_fields(&f);
        let o = Command::new(lean().exe).arg("convdef").args(f.iter().map(|x| x.to_string())).output().unwrap();
        assert!(o.status.success(), "{f:?}: {}", String::from_utf8_lossy(&o.stderr));
        let text = String::from_utf8(o.stdout).unwrap();
        assert!(!text.contains("out"), "{f:?}: Lean reads outside the input or weight");
        let mut seen = std::collections::BTreeSet::new();
        for l in text.lines() {
            let (h, t) = l.split_once(':').unwrap();
            let h: Vec<u32> = h.split_whitespace().map(|x| x.parse().unwrap()).collect();
            let (m, n) = (h[0], h[1]);
            let mut want: Vec<[u64; 3]> = t
                .split_whitespace()
                .map(|p| {
                    let v: Vec<u64> = p.split(',').map(|x| x.parse().unwrap()).collect();
                    [v[0], v[1], v[2]]
                })
                .collect();
            want.sort();
            let mut mine: std::collections::BTreeMap<(u64, u64), u64> = Default::default();
            products(&s, m % s.wout, m / s.wout, n, &mut |(x, y, c), (o, ci, tap)| {
                let i = (y as u64 * s.in_w as u64 + x as u64) * s.cin as u64 + c as u64;
                let j = (o as u64 * s.cin as u64 + ci as u64) * s.kh as u64 * s.kw as u64 + tap as u64;
                *mine.entry((i, j)).or_default() += 1;
            });
            let mine: Vec<[u64; 3]> = mine.into_iter().map(|((i, j), k)| [i, j, k]).collect();
            assert_eq!(mine, want, "{f:?} pixel {m} channel {n}");
            assert!(seen.insert((m, n)));
            lines += 1;
        }
        assert_eq!(seen.len() as u32, s.wout * s.hout * s.cout, "{f:?}: output elements");
    }
    assert!(lines > 500);
}

/// packed_k4 and the dispatch size derived for the shipped variants are Lean's (`Host.lean`).
#[test]
fn host_plan_matches_lean() {
    let mut n = 0;
    for k in kernels().iter().filter(|k| VARIANTS.iter().any(|v| v.0 == k.name)) {
        for c in cases().iter().filter(|c| k.fits(&c.shape)) {
            let mut c = c.clone();
            c.variant = k.name.clone();
            let m = lean().meta(&c).unwrap();
            assert_eq!(k.packed_k4(&c.shape) as u64, m.p, "{} {}", k.name, c.name);
            assert_eq!(k.groups(&c.shape, c.max_y).map(|x| x as u64), m.grid, "{} {}", k.name, c.name);
            assert_eq!((k.wg, k.sg, k.tile_n), (m.wg, m.sg, m.tile_n));
            n += 1;
        }
    }
    assert!(n > 60, "{n}");
}

/// Shipped variants and the variants with a changed structure: ACCEPT on every shape, with every
/// work group executed and every texel written.
#[test]
fn right_shaders_are_accepted() {
    let ks = kernels();
    for (name, file, sha) in VARIANTS.iter().chain([&PACK]) {
        load_module(file, sha).unwrap();
        assert!(*name == "pack" || ks.iter().any(|k| k.name == *name && k.conv.ends_with(file)));
    }
    let cs = cases();
    let one = |k| run_table(&dir(), std::slice::from_ref(k), &cs, Options { threads: 2, sg_map: None, pack_local: None }, false);
    // the kernels side by side: each shape runs with three subgroup numberings
    let text = std::thread::scope(|s| {
        let one = &one;
        let all: Vec<_> = ks.iter().map(|k| s.spawn(move || one(k))).collect();
        all.into_iter().map(|t| t.join().unwrap()).fold(String::new(), |text, (t, code)| {
            assert_eq!(code, 0, "{t}");
            text + &t
        })
    });
    for l in text.lines().filter(|l| l.contains("ACCEPT  (")) {
        let v: Vec<u64> = l.split("ACCEPT  (").nth(1).unwrap().split(|c: char| !c.is_ascii_digit()).filter_map(|x| x.parse().ok()).collect();
        assert_eq!(v[0], v[1], "{l}");
    }
}

/// The committed modules of tv/variants are the ones BUILD.txt lists.
#[test]
fn variant_modules_are_the_built_ones() {
    let b = std::fs::read_to_string(dir().join("BUILD.txt")).unwrap();
    let mut n = 0;
    for f in std::fs::read_dir(dir()).unwrap().map(|f| f.unwrap().path()).filter(|f| f.extension().is_some_and(|e| e == "spv")) {
        let h = sha256(&std::fs::read(&f).unwrap());
        assert!(b.contains(&format!("{h}  {}", f.file_name().unwrap().to_str().unwrap())), "{}", f.display());
        n += 1;
    }
    assert_eq!(n, 8);
}

fn ask(k: &Kernel, c: &Case, conv: &Module) -> Answer {
    let pack = load(&dir().join(&k.pack)).unwrap();
    check(&k.job(conv, &pack, &c.shape, &c.epi, c.max_y, 4))
}

fn with_words(m: &[u8], f: impl Fn(&mut [u32])) -> Module {
    let mut w: Vec<u32> = m.chunks(4).map(|b| u32::from_le_bytes(b.try_into().unwrap())).collect();
    f(&mut w);
    Module::parse(&w.iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<_>>()).unwrap()
}

/// SPIR-V edits of every shipped variant: each control barrier removed is a race, each removed
/// output store leaves an element out, an unsupported instruction or bit pattern is UNKNOWN.
#[test]
fn wrong_shaders_are_rejected() {
    let cs = cases();
    for (name, file, sha) in VARIANTS {
        let k = kernels().into_iter().find(|k| k.name == name).unwrap();
        let (m, bytes) = load_module(file, sha).unwrap();
        let c = cs.iter().find(|c| c.name == "strided32").unwrap();
        let mut n = 0;
        for i in &m.insts {
            let len = i.w.len() + 1;
            let nop = |w: &mut [u32]| w[i.word..i.word + len].fill(0x0001_0000);
            let kind = match i.op {
                op::CONTROL_BARRIER => Kind::Race,
                op::IMAGE_WRITE => Kind::Ownership,
                _ => continue,
            };
            let a = ask(&k, c, &with_words(&bytes, nop));
            match a.verdict {
                Verdict::Reject(v) => assert_eq!(v[0].kind, kind, "{name}, word {}: {}", i.word, v[0].text),
                v => panic!("{name}, word {} removed: {v:?}", i.word),
            }
            n += 1;
        }
        assert!(n >= 5, "{name}: {n} edits");
        // an instruction that nothing here executes (OpFMod): UNKNOWN
        let i = m.insts.iter().find(|i| i.op == op::F_ADD).unwrap();
        let a = ask(&k, c, &with_words(&bytes, |w| w[i.word] = w[i.word] & 0xffff_0000 | 141));
        assert!(matches!(&a.verdict, Verdict::Unknown(t) if t.contains("OpFMod")), "{name}: {:?}", a.verdict);
        // one that the parser does not know (OpQuantizeToF16, a word shorter): no module, so UNKNOWN on the command line
        let mut b = bytes.clone();
        b[4 * i.word..4 * i.word + 4].copy_from_slice(&(4u32 << 16 | 116).to_le_bytes());
        b[4 * i.word + 16..4 * i.word + 20].copy_from_slice(&(1u32 << 16).to_le_bytes());
        let p = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("quantize-{name}.spv"));
        std::fs::write(&p, b).unwrap();
        assert!(load(&p).err().unwrap().contains("unsupported opcode 116"));
        // the f16 rounding with a changed bit constant: no longer the known form, so UNKNOWN
        let i = m.insts.iter().find(|i| i.op == op::CONSTANT && i.w.len() == 3 && i.w[2] == 0xfff).unwrap();
        let a = ask(&k, c, &with_words(&bytes, |w| w[i.word + 3] = 0xffe));
        assert!(matches!(a.verdict, Verdict::Unknown(_)), "{name}: {:?}", a.verdict);
    }
}

/// The shaders of tv/regress, which an earlier version of the tool accepted, and their controls:
/// each gets the answer cases.txt expects, for the reason it expects.
#[test]
fn regressions() {
    let d = repo_root().join("tv/regress");
    let k = kernels().into_iter().find(|k| k.name == "vAmd").unwrap();
    let build = std::fs::read_to_string(d.join("BUILD.txt")).unwrap();
    let module = |name: &str, shipped: &str| {
        if name == "-" {
            return load(&dir().join(shipped)).unwrap();
        }
        let p = d.join(format!("{name}.spv"));
        assert!(build.contains(&format!("{}  {name}.spv", sha256(&std::fs::read(&p).unwrap()))), "{name}: not the module of BUILD.txt");
        load(&p).unwrap()
    };
    let text = std::fs::read_to_string(d.join("cases.txt")).unwrap();
    let ask = |l: &str| {
        let t: Vec<&str> = l.split('|').map(str::trim).collect();
        let nums = |s: &str| s.split(',').map(|x| x.parse().unwrap()).collect::<Vec<u32>>();
        let s = Shape::from_fields(&nums(t[3]));
        let (conv, pack) = (module(t[1], &k.conv), module(t[2], &k.pack));
        let epi = Epi { has_act: false, act_op: 0, has_res: false, has_scale: false, res_op: 0 };
        let mut j = k.job(&conv, &pack, &s, &epi, 65535, 2);
        if let Some(l) = t.get(7) {
            let l = nums(l);
            (j.pack_spec, j.pack_groups) = pack_dispatch([l[0], l[1]], s.n4() as u32, j.packed_k4);
            j.pack_local_known = true;
        }
        assert_eq!(j.groups.to_vec(), nums(t[4]), "{}", t[0]);
        let a = check(&j);
        let why = match &a.verdict {
            Verdict::Accept => String::new(),
            Verdict::Reject(v) => v[0].text.clone(),
            Verdict::Unknown(e) => e.clone(),
        };
        assert_eq!(a.verdict.word(), t[5], "{}: {why}", t[0]);
        assert!(why.contains(t[6]), "{}: {why}", t[0]);
        t[5] == "ACCEPT"
    };
    let lines: Vec<&str> = text.lines().filter(|l| !l.starts_with('#')).collect();
    // four side by side
    let accept: usize = std::thread::scope(|s| {
        let lanes: Vec<_> = (0..4).map(|n| (n, &lines, &ask)).map(|(n, lines, ask)| s.spawn(move || lines.iter().skip(n).step_by(4).filter(|l| ask(l)).count())).collect();
        lanes.into_iter().map(|h| h.join().unwrap()).sum()
    });
    assert_eq!((accept, lines.len() - accept), (15, 98));
}

/// Every numbering puts every invocation in one place of one subgroup, and no two are the same.
#[test]
fn subgroup_numberings() {
    for (n, size) in [(64, 32), (32, 16), (32, 32), (128, 32)] {
        let all = SgMap::ALL.map(|m| m.places(n, size));
        for v in &all {
            let mut seen: Vec<u32> = v.iter().map(|(g, i)| g * size + i).collect();
            assert!(v.iter().all(|(g, i)| *g < n / size && *i < size));
            seen.sort_unstable();
            assert_eq!(seen, (0..n).collect::<Vec<_>>());
        }
        assert!(all[2] != all[0] && all[2] != all[1] && all[2][0] == (n / size - 1, size - 1));
        assert_eq!(all[0] == all[1], n == size);
    }
}

/// A fault of the tool is a reason for UNKNOWN, not the end of the process.
#[test]
fn a_panic_is_unknown() {
    assert_eq!(tv::spec::guarded(|| 1), Ok(1));
    let n = std::hint::black_box(0u32);
    assert!(tv::spec::guarded(|| 1 / n).unwrap_err().contains("divide by zero"));
}

/// No option is ignored: the table form uses --pack-local (a pack shader without the guard on its rows
/// writes past the end for 8 x 16), and options that do not belong to the form are input errors.
#[test]
fn options_are_not_ignored() {
    let mut k = kernels().into_iter().find(|k| k.name == "vAmd").unwrap();
    let cs: Vec<Case> = cases().into_iter().filter(|c| c.name == "onestep").collect();
    assert_eq!(cs.len(), 1);
    let code = |k: &Kernel, l: Option<[u32; 2]>| run_table(&dir(), std::slice::from_ref(k), &cs, Options { threads: 2, sg_map: None, pack_local: l }, false).1;
    assert_eq!((code(&k, None), code(&k, Some([8, 16])), code(&k, Some([3, 5]))), (0, 0, 0));
    k.pack = "../regress/pack-tail.spv".into();
    assert_eq!((code(&k, None), code(&k, Some([8, 16]))), (3, 1));
    let run = |a: &str| tv::spec::cli::main(&a.split(' ').map(String::from).collect::<Vec<_>>());
    for bad in ["--only onestep --pack-lokal 8,16", "--only onestep --groups 1,1,1", "--only onestep --sgmap other", "--only onestep --only basic", "--only onestep --pack-local"] {
        assert_eq!(run(bad), 2, "{bad}");
    }
}

/// `tv spec` has no values for the push constants. For a clamp the question is about
/// activation_a <= activation_b; with the bounds exchanged the clamp is poison for a < b.
#[test]
fn clamp_bounds_have_to_be_ordered() {
    let c = cases().into_iter().find(|c| c.name == "clampmul").unwrap();
    let k = kernels().into_iter().find(|k| k.name == "vAmd").unwrap();
    let bytes = std::fs::read(dir().join(&k.conv)).unwrap();
    let m = Module::parse(&bytes).unwrap();
    let at: Vec<usize> = m.insts.iter().filter(|i| i.op == op::EXT_INST && i.w[3] == 43).map(|i| i.word).collect();
    assert!(!at.is_empty());
    assert!(matches!(ask(&k, &c, &m).verdict, Verdict::Accept));
    let swapped = with_words(&bytes, |w| at.iter().for_each(|a| w.swap(a + 6, a + 7)));
    let v = ask(&k, &c, &swapped).verdict;
    assert!(matches!(&v, Verdict::Reject(x) if x[0].text.contains("a clamp with minVal 1000 > maxVal -1000, e.g.")), "{v:?}");
    // One bound replaced by the constant 0 (seeds 5210 and 5594 of the fuzzer are such edits). Its
    // order with the other one is not known, but with a = -1000, b = 1000 the bounds are ordered
    // and the value is wrong.
    let zero = m.insts.iter().find(|i| i.op == op::EXT_INST && i.w[3] == 40).expect("the max(x, 0) of ReLU").w[5];
    for bound in [6, 7] {
        let wrong = with_words(&bytes, |w| at.iter().for_each(|a| w[a + bound] = zero));
        let v = ask(&k, &c, &wrong).verdict;
        assert!(matches!(&v, Verdict::Reject(x) if x[0].text.contains("the shader gives 0, the definition")), "{bound}: {v:?}");
    }
}

/// Changed inputs of the question itself are not accepted either: another dispatch size, another
/// packed_k4, another epilogue than the one the constants select.
#[test]
fn wrong_questions_are_rejected() {
    let k = kernels().into_iter().find(|k| k.name == "vAmd").unwrap();
    let (conv, pack) = (load(&dir().join(&k.conv)).unwrap(), load(&dir().join(&k.pack)).unwrap());
    let c = cases().into_iter().find(|c| c.name == "strided").unwrap();
    let base = || k.job(&conv, &pack, &c.shape, &c.epi, c.max_y, 4);
    assert!(matches!(check(&base()).verdict, Verdict::Accept));
    let no = |j: tv::spec::Job, what: &str| assert!(matches!(check(&j).verdict, Verdict::Reject(_)), "{what}");
    let mut j = base();
    j.groups[1] -= 1;
    no(j, "one row of work groups less");
    let mut j = base();
    j.groups[0] -= 1;
    no(j, "one channel tile less");
    let mut j = base();
    j.packed_k4 -= 8;
    no(j, "packed weight eight rows short");
    let mut j = base();
    j.epi = Epi { has_act: true, act_op: 20, ..c.epi };
    no(j, "ReLU wanted, not selected");
    let mut j = base();
    j.spec.insert(12, 2);
    no(j, "dilation constant wrong");
}

/// An epilogue the definition does not have is UNKNOWN in both forms of the command, though the shader (and
/// once the definition) computes a clamp or an add for it; the ones it has are accepted.
#[test]
fn undefined_epilogues_are_unknown() {
    let k = kernels().into_iter().find(|k| k.name == "vAmd").unwrap();
    let shape = "4,4,64,4,4,8,3,3,1,1,1,1,1,1";
    let code = |e: [u32; 5]| {
        let epi = Epi { has_act: e[0] != 0, act_op: e[1], has_res: e[2] != 0, has_scale: e[3] != 0, res_op: e[4] };
        let c = Case { epi, ..cases().into_iter().find(|c| c.name == "basic").unwrap() };
        let table = run_table(&dir(), std::slice::from_ref(&k), &[c], Options { threads: 2, sg_map: None, pack_local: None }, false).1;
        let raw = format!(
            "--conv {} --pack {} --shape {shape} --groups 1,1,1 --subgroup 32 --wg 64 --packed-k4 144 --epi {}",
            dir().join(&k.conv).display(), dir().join(&k.pack).display(), e.map(|x| x.to_string()).join(",")
        );
        assert_eq!(tv::spec::cli::main(&raw.split(' ').map(String::from).collect::<Vec<_>>()), table, "{e:?}");
        table
    };
    for e in [[1, 7, 0, 0, 0], [1, 1, 0, 0, 0], [0, 0, 1, 0, 3], [0, 0, 1, 0, 6], [1, 3, 1, 1, 2]] {
        assert_eq!(code(e), 3, "{e:?}");
    }
    for e in [[1, 0, 0, 0, 0], [1, 15, 0, 0, 0], [1, 20, 0, 0, 0], [0, 0, 1, 0, 0], [0, 0, 1, 0, 1], [0, 0, 1, 0, 2]] {
        assert_eq!(code(e), 0, "{e:?}");
    }
}

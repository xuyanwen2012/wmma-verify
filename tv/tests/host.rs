//! Tests of `tv spec --jobs` (item 12): the conv2d_pw_coopmat kernels with the parameters of
//! their host code. The jobs files are the output of tv/host, so no C++ compiler is needed here.

use std::path::PathBuf;
use std::sync::Arc;

use tv::check::repo_root;
use tv::spec::cli::{default_threads, run_jobs};
use tv::spec::exec::{Elems, SgMap};
use tv::spec::host::{check_job, parse_jobs, HostJob, Library, Options};
use tv::spec::{Kind, Verdict};
use tv::spirv::{op, sha256, Module};

const WR: [&str; 3] = ["amd_t32x64_f32_alc_af_sd_bt_wr", "amd_t32x64_f32_alc_af_sd_mk_bt_wr", "amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr"];
const DG: &str = "amd_t16x32_f16_alc_af_dg";
const SK: &str = "amd_t16x32_f16_alc_af_sk2_dg";
const I2C: &str = "amd_t16x32_f16_alc_i2c";
const I2C_SK: &str = "amd_t16x32_f16_alc_sk2_i2c";

fn jobs(file: &str) -> Vec<HostJob> {
    parse_jobs(&std::fs::read_to_string(repo_root().join("tv/host/jobs").join(file)).unwrap()).unwrap()
}
fn job(variant: &str, name: &str) -> HostJob {
    jobs("shapes.jobs").into_iter().find(|j| j.variant == variant && j.name == name).unwrap()
}
fn lib() -> Library {
    Library::item12(&repo_root())
}
fn all(js: &[HostJob], o: Options) -> (String, i32) {
    run_jobs(&lib(), js, &o, false)
}
fn options() -> Options {
    Options { threads: default_threads().min(6), ..Default::default() }
}

/// ref/ is what its README says.
#[test]
fn reference_modules_are_unchanged() {
    let dir = repo_root().join("ref/conv2d-pw-a96a98195d");
    let readme = std::fs::read_to_string(dir.join("README.md")).unwrap();
    let mut n = 0;
    for l in readme.lines().filter(|l| l.contains(".spv |")) {
        let t: Vec<&str> = l.split('|').map(str::trim).collect();
        let bytes = std::fs::read(dir.join("build").join(t[1])).unwrap();
        assert_eq!(sha256(&bytes), t[2], "{}", t[1]);
        n += 1;
    }
    assert_eq!(n, 45);
}

/// The jobs cover all 32 variants, and the cases in the jobs files are those of the case files.
#[test]
fn jobs_match_their_cases() {
    let mut variants = std::collections::BTreeSet::new();
    for f in ["rows", "shapes", "tiles", "tall", "clamp", "small_tiles"] {
        let js = jobs(&format!("{f}.jobs"));
        // the im2col shapes again, with a smaller budget for the gathered matrix
        let small = f == "small_tiles";
        let text = std::fs::read_to_string(repo_root().join(format!("tv/host/{}.txt", if small { "shapes" } else { f }))).unwrap();
        let cases: Vec<Vec<&str>> =
            text.lines().filter(|l| !l.starts_with('#') && (!small || l.contains("_i2c"))).map(|l| l.split_whitespace().collect()).collect();
        assert_eq!(js.len(), cases.len(), "{f}");
        for (j, c) in js.iter().zip(&cases) {
            let s = j.shape.unwrap();
            let got = [s.cin, s.cout, s.kh, s.kw, s.sh, s.sw, s.ph, s.pw, s.dh, s.dw, s.in_h, s.in_w].map(|x| x.to_string());
            assert_eq!((j.name.as_str(), j.variant.as_str()), (c[0], c[1]));
            assert_eq!(got.iter().map(String::as_str).collect::<Vec<_>>(), c[2..14], "{f} {}", j.name);
            assert!(j.ineligible.is_none(), "{f} {}", j.name);
            variants.insert(j.variant.clone());
        }
    }
    assert_eq!(variants.len(), 32);
}

/// One in 13 of the synthetic shapes of every variant, one in 40 of the table's rows, and the
/// im2col route with several row tiles.
#[test]
fn kernels_are_accepted() {
    let mut js: Vec<HostJob> = jobs("shapes.jobs").into_iter().step_by(13).collect();
    js.extend(jobs("rows.jobs").into_iter().step_by(40));
    js.extend(jobs("tall.jobs").into_iter().step_by(11));
    js.extend(jobs("small_tiles.jobs").into_iter().step_by(5));
    let gathers = |j: &HostJob| j.nodes.iter().filter(|n| n.kernel.starts_with("conv2d_im2col")).count();
    assert!(js.iter().any(|j| gathers(j) == 1) && js.iter().any(|j| gathers(j) > 2));
    assert!(js.iter().any(|j| j.nodes[0].kernel == "conv2d_im2col_sub_texture3d_half"));
    let (text, _) = all(&js, options());
    // every work group counted once, those of the merge too
    for l in text.lines().filter(|l| l.contains(" work groups executed")) {
        let t: Vec<&str> = l.split_once(" work groups executed").unwrap().0.rsplit(' ').collect();
        assert_eq!(t[2].trim_start_matches('('), t[0], "{l}");
    }
    assert!(text.ends_with(&format!("total: {} ACCEPT, 0 REJECT, 0 UNKNOWN\n", js.len())), "{text}");
}

/// Which matrix elements an invocation holds, and which invocations form a subgroup, is up to
/// the implementation: the _wr kernels (element access) are right for both choices the tool has.
#[test]
fn wr_kernels_do_not_depend_on_the_mapping() {
    let js: Vec<HostJob> = jobs("shapes.jobs").into_iter().filter(|j| WR.contains(&j.variant.as_str())).step_by(9).collect();
    for (elems, map) in [(Elems::Columns, SgMap::Linear), (Elems::Rows, SgMap::Interleaved), (Elems::Columns, SgMap::Interleaved), (Elems::Columns, SgMap::Shuffled)] {
        let (text, code) = all(&js, Options { elems, sg_map: Some(map), ..options() });
        assert_eq!(code, 0, "{text}");
    }
}

/// A question with a wrong parameter is not answered with ACCEPT.
#[test]
fn wrong_parameters_are_rejected() {
    let l = lib();
    let ask = |what: &str, mut j: HostJob, kinds: &[Kind], f: &dyn Fn(&mut HostJob)| {
        let r = check_job(&j, &|k| l.get(k), &options());
        assert!(matches!(r.verdict, Verdict::Accept), "{what}: {:?}", r.verdict);
        f(&mut j);
        match check_job(&j, &|k| l.get(k), &options()).verdict {
            Verdict::Reject(v) => assert!(v.iter().all(|x| kinds.contains(&x.kind)), "{what}: {v:?}"),
            v => panic!("{what}: {v:?}"),
        }
    };
    // the dispatches that do something
    fn main(j: &mut HostJob) -> &mut tv::spec::host::Node {
        j.nodes.iter_mut().find(|n| n.groups[0] > 0).unwrap()
    }
    use Kind::*;
    let wr = || job(WR[2], "s3");
    ask("a tile fewer", wr(), &[Ownership], &|j| main(j).groups[0] -= 1);
    ask("a pixel tile fewer", wr(), &[Ownership], &|j| main(j).groups[1] -= 1);
    ask("padding", wr(), &[Value], &|j| main(j).push[2] += 1);
    ask("stride", job(WR[2], "s2"), &[Value, Bounds], &|j| main(j).push[0] = 1);
    ask("taps", wr(), &[Value, Bounds], &|j| main(j).spec[7] -= 1);
    ask("bias left out", wr(), &[Value], &|j| {
        let b = j.tensors["bias_packed"].clone();
        j.tensors.insert("scale_packed".into(), b);
        main(j).bind[3].0 = "scale_packed".into();
    });
    ask("the padding rows of the last weight tile", job(WR[0], "s0"), &[Bounds], &|j| {
        let w = main(j).bind[2].0.clone();
        // 72 columns; the last tile loads column 127 of the second K block
        j.tensors.insert(w, vec![(72 + 128) * 16 - 1]);
    });
    ask("the first live tap", jobs("shapes.jobs").into_iter().find(|j| j.variant == DG && j.live.is_some()).unwrap(), &[Value], &|j| {
        let l = j.live.as_mut().unwrap();
        l[0] = if l[0] > 0 { l[0] - 1 } else { l[0] + 1 };
    });
    ask("rows of the packed weight", job(DG, "s1"), &[Value, Bounds], &|j| j.prepack[0].push[6] -= 8);
    ask("weights before the scratch", job(SK, "s0"), &[Value, Bounds], &|j| j.nodes[1].push[1] -= 8);
    ask("number of parts", job(SK, "s0"), &[Value], &|j| j.nodes[1].push[0] = 1);
    // the im2col route: node 0 is the first gather, node 1 its multiply
    let row_tiles = |v: &str| jobs("small_tiles.jobs").into_iter().find(|j| j.variant == v && j.nodes.iter().filter(|n| n.kernel == j.nodes[0].kernel).count() > 1).unwrap();
    let sub = || jobs("shapes.jobs").into_iter().find(|j| j.variant == I2C && j.nodes[0].kernel.contains("_sub_")).unwrap();
    ask("K groups of the gather", job(I2C, "s0"), &[Value], &|j| j.nodes[0].groups[0] -= 1);
    ask("pixel groups of the gather", job(I2C_SK, "s0"), &[Value], &|j| j.nodes[0].groups[1] -= 1);
    ask("padding of the gather", job(I2C, "s0"), &[Value, Bounds], &|j| j.nodes[0].push[4] += 1);
    ask("dilation of the gather", job(I2C, "s0"), &[Value, Bounds], &|j| j.nodes[0].push[6] += 1);
    ask("padded channels of the gather", job(I2C, "s0"), &[Value, Bounds], &|j| j.nodes[0].push[8] -= 4);
    ask("a smaller gathered image", job(I2C, "s0"), &[Bounds], &|j| {
        let im = j.nodes[0].bind[0].0.clone();
        j.tensors.get_mut(&im).unwrap()[2] -= 1;
    });
    ask("live columns of the gather", sub(), &[Value], &|j| j.nodes[0].push[13] += 1);
    for v in [I2C, I2C_SK] {
        let second = |j: &HostJob| (1..j.nodes.len()).find(|i| j.nodes[*i].kernel == j.nodes[0].kernel).unwrap();
        ask("first row of the second gather", row_tiles(v), &[Value], &|j| {
            let i = second(j);
            j.nodes[i].push[9] = 0;
        });
        ask("first row of the second multiply", row_tiles(v), &[Value, Ownership], &|j| {
            let i = second(j);
            let n = (i + 1..j.nodes.len()).find(|k| j.nodes[*k].kernel == tv::spec::host::kernel_of(v)).unwrap();
            j.nodes[n].push[0] = 0;
        });
        ask("the second gather after its multiply is the first one again", row_tiles(v), &[Value], &|j| {
            let i = second(j);
            j.nodes[i] = j.nodes[0].clone();
        });
    }
    ask("merge groups", job(SK, "s0"), &[Ownership], &|j| j.nodes[1].groups[0] -= 1);
}

/// Without its gather, or with an order of dispatches the tool does not know, there is no answer.
#[test]
fn incomplete_jobs_are_unknown() {
    let l = lib();
    let ask = |f: &dyn Fn(&mut HostJob)| {
        let mut j = job(I2C, "s0");
        f(&mut j);
        let r = check_job(&j, &|k| l.get(k), &options());
        assert!(matches!(r.verdict, Verdict::Unknown(_)), "{:?}", r.verdict);
    };
    ask(&|j| drop(j.nodes.remove(0)));
    ask(&|j| j.nodes[0].groups = [0; 3]);
    ask(&|j| j.nodes.swap(0, 1));
    ask(&|j| j.nodes.insert(0, j.nodes[0].clone()));
    ask(&|j| j.nodes[0].kernel = "conv2d_im2col_texture2d_half".into());
    ask(&|j| j.nodes[0].bind[0].0 = "out".into());
}

/// The kernels that accumulate in f32 take the epilogue's parameters unrounded, the others
/// rounded to f16. Reading the other copy is a difference.
#[test]
fn epilogue_precision_is_part_of_the_question() {
    let l = lib();
    for (from, to) in [(DG, "amd_t32x64_f32_alc_af_dg"), (WR[2], "amd_t32x64_f16_alc_af_sd_dg_tu_bt_wr")] {
        let mut j = jobs("shapes.jobs").into_iter().find(|j| j.variant == from && j.describe().contains("act clamp")).unwrap();
        let (old, new) = (tv::spec::host::kernel_of(from), tv::spec::host::kernel_of(to));
        j.variant = to.into();
        j.nodes.iter_mut().for_each(|n| n.kernel = new.clone());
        let r = check_job(&j, &|k| l.get(if k == new { &old } else { k }), &options());
        assert!(matches!(&r.verdict, Verdict::Reject(v) if v.iter().all(|x| x.kind == Kind::Value)), "{from}: {:?}", r.verdict);
    }
}

fn changed(kernel: &str, f: impl Fn(&Module, &mut Vec<u32>)) -> Arc<Module> {
    let path: PathBuf = lib().path(kernel).unwrap();
    let bytes = std::fs::read(path).unwrap();
    let mut w = tv::spirv::read_words(&bytes).unwrap();
    f(&Module::parse(&bytes).unwrap(), &mut w);
    Arc::new(Module::parse(&w.iter().flat_map(|x| x.to_le_bytes()).collect::<Vec<u8>>()).unwrap())
}

/// Every control barrier of a _wr module and of a _dg module is needed on some shape, and a race
/// is what is found without it. The exception is the last one of a subgroup drain (_sd): it
/// protects a region that no fragment overwrites any more.
#[test]
fn dropped_barriers_are_races() {
    let l = lib();
    for v in [WR[2], DG, I2C] {
        let kernel = tv::spec::host::kernel_of(v);
        let js: Vec<HostJob> = jobs("shapes.jobs").into_iter().filter(|j| j.variant == v).take(6).collect();
        let m = l.get(&kernel).unwrap();
        let bars: Vec<usize> = m.insts.iter().filter(|i| i.op == op::CONTROL_BARRIER).map(|i| i.word).collect();
        assert!(bars.len() >= 3, "{v}");
        for (n, at) in bars.iter().copied().enumerate() {
            let wrong = changed(&kernel, |_, w| w[at..at + 4].fill(1 << 16));
            let mut kinds = vec![];
            for j in &js {
                match check_job(j, &|k| if k == kernel { Ok(wrong.clone()) } else { l.get(k) }, &options()).verdict {
                    Verdict::Reject(v) => kinds.extend(v.iter().map(|x| x.kind)),
                    Verdict::Accept => {}
                    Verdict::Unknown(e) => panic!("{v}, barrier at word {at}: {e}"),
                }
            }
            let idle = v.contains("_sd_") && n + 1 == bars.len();
            assert!(if idle { kinds.is_empty() } else { kinds.contains(&Kind::Race) }, "{v}, barrier at word {at}: {kinds:?}");
        }
    }
}

/// `kernel` with instructions inserted: `f` gets the module and a list to add (word, words) to.
fn inserted(kernel: &str, f: impl Fn(&Module, u32, &mut Vec<(usize, Vec<u32>)>, &mut Vec<u32>)) -> Arc<Module> {
    changed(kernel, |m, w| {
        let mut add = vec![];
        f(m, m.bound, &mut add, w);
        w[3] = m.bound + 8;
        add.sort_by_key(|x| std::cmp::Reverse(x.0));
        for (at, x) in add {
            w.splice(at..at, x);
        }
    })
}
fn inst(o: u16, w: &[u32]) -> Vec<u32> {
    std::iter::once((w.len() as u32 + 1) << 16 | o as u32).chain(w.iter().copied()).collect()
}

/// The first coordinate of gl_GlobalInvocationID is read as itself plus the scalar built-in `b`.
fn coordinate_plus(kernel: &str, b: u32) -> Arc<Module> {
    inserted(kernel, |m, new, add, w| {
        let find = |f: &dyn Fn(&tv::spirv::Inst) -> bool| m.insts.iter().find(|i| f(i)).unwrap();
        let gid = find(&|i| i.op == op::VARIABLE && m.builtin(i.w[1]) == Some(28)).w[1];
        let uint = |t: u32| m.inst(t).op == op::TYPE_INT;
        let chain = find(&|i| i.op == op::ACCESS_CHAIN && i.w[2] == gid && m.inst(i.w[3]).w[2] == 0);
        let load = find(&|i| i.op == op::LOAD && i.w[2] == chain.w[1]);
        assert!(uint(load.w[0]));
        let (var, sum, from) = (new, load.w[1], new + 1);
        let words = |i: &tv::spirv::Inst| i.w.len() + 1;
        add.push((find(&|i| i.op == op::DECORATE).word, inst(op::DECORATE, &[var, 11, b])));
        // the entry point lists it, and SubgroupId and the like need a capability
        let entry = find(&|i| i.op == op::ENTRY_POINT);
        w[entry.word] += 1 << 16;
        add.push((entry.word + words(entry), vec![var]));
        add.push((find(&|i| i.op == op::CAPABILITY).word, inst(op::CAPABILITY, &[61])));
        add.push((find(&|i| i.op == op::FUNCTION).word, inst(op::VARIABLE, &[chain.w[0], var, 1])));
        w[load.word + 2] = from;
        let mut code = inst(op::LOAD, &[load.w[0], new + 2, var]);
        code.extend(inst(op::I_ADD, &[load.w[0], sum, from, new + 2]));
        add.push((load.word + words(load), code));
    })
}

/// The host fixes the subgroup size of the multiply only. A pack, gather or merge shader whose
/// coordinates depend on the subgroup gets no answer. With the invocation's index in the work
/// group instead, the same change is a wrong shader.
#[test]
fn subgroup_dependent_auxiliary_shaders_are_unknown() {
    let l = lib();
    let merge = |j: &HostJob| j.nodes.last().unwrap().kernel.clone();
    let pack = |j: &HostJob| {
        let weight = &j.nodes.iter().find(|n| n.kernel == tv::spec::host::kernel_of(&j.variant)).unwrap().bind[2].0;
        j.prepack.iter().find(|p| p.bind[0].0 == *weight).unwrap().kernel.clone()
    };
    let gather = |j: &HostJob| j.nodes[0].kernel.clone();
    let sub = jobs("shapes.jobs").into_iter().find(|j| j.variant == I2C && j.nodes[0].kernel.contains("_sub_")).unwrap();
    let mut cases = vec![(job(I2C, "s0"), gather(&job(I2C, "s0"))), (sub.clone(), gather(&sub))];
    cases.extend([job(WR[2], "s3"), job(DG, "s1"), job(I2C_SK, "s0")].map(|j| (j.clone(), pack(&j))));
    cases.extend([job(SK, "s0"), job(I2C_SK, "s0")].map(|j| (j.clone(), merge(&j))));
    for (j, kernel) in cases {
        let ask = |b: u32| {
            let m = coordinate_plus(&kernel, b);
            check_job(&j, &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict
        };
        // SubgroupSize, NumSubgroups, SubgroupId, SubgroupLocalInvocationId
        for b in [36, 38, 40, 41] {
            assert!(matches!(ask(b), Verdict::Unknown(e) if e.contains("depends on subgroups")), "{kernel}, built-in {b}");
        }
        assert!(matches!(ask(29), Verdict::Reject(_)), "{kernel}");
    }
}

/// A cooperative matrix has the bits that are in shared memory, whatever type they were written
/// with. The modules (tv/host_mutants.py, same names) keep half matrices in shared f32 words:
/// 1.0 is the halves 0 and 1.875, two halves 1.0 are another number. `eq-fw` is right.
#[test]
fn half_matrices_in_float_words_have_the_bits() {
    let l = lib();
    for (name, v) in [("fw-load", WR[0]), ("fw-store", WR[0]), ("fw-swap", DG), ("eq-fw", DG)] {
        let kernel = tv::spec::host::kernel_of(v);
        let bytes = std::fs::read(repo_root().join(format!("tv/tests/data/float_words/{name}.spv"))).unwrap();
        let m = Arc::new(Module::parse(&bytes).unwrap());
        for s in ["s0", "s1", "s2"] {
            let r = check_job(&job(v, s), &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options());
            match r.verdict {
                Verdict::Accept => assert_eq!(name, "eq-fw", "{s}"),
                Verdict::Reject(x) => {
                    assert!(name != "eq-fw" && x.iter().all(|x| x.kind == Kind::Value), "{name} {s}: {x:?}");
                    assert!(x[0].text.contains("the shader gives"), "{name} {s}: {x:?}");
                }
                // these two compute 0 - 1 on the way, and no arithmetic on constants is done (`Prog::calc`);
                // on the branch of item 12 alone they were wrong by their value
                Verdict::Unknown(e) => assert!(matches!(name, "fw-load" | "fw-store") && e.contains("float arithmetic on constants"), "{name} {s}: {e}"),
            }
        }
    }
}

/// Pointer and stride of a cooperative access are multiples of 16 bytes for these matrices
/// (VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986). Shared float words and a buffer of uint are
/// only known to start at a multiple of 4: UNKNOWN, although the values are right. 9 words are 36
/// bytes, which no start makes right. `eq-fw` above has vectors of four float words instead.
#[test]
fn cooperative_accesses_have_to_be_aligned() {
    let l = lib();
    let base = "is only known to start at a multiple of 4 bytes";
    for (name, v, why) in [("fw-align", DG, base), ("fw-stride", DG, "a stride of 36 bytes; both must be multiples of 16"), ("wr-align", WR[0], base)] {
        let kernel = tv::spec::host::kernel_of(v);
        let bytes = std::fs::read(repo_root().join(format!("tv/tests/data/float_words/{name}.spv"))).unwrap();
        let m = Arc::new(Module::parse(&bytes).unwrap());
        for s in ["s0", "s1", "s2"] {
            let r = check_job(&job(v, s), &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options());
            let ok = match &r.verdict {
                Verdict::Unknown(e) => name != "fw-stride" && e.contains("multiples of 16 bytes") && e.contains(why),
                Verdict::Reject(v) => name == "fw-stride" && v[0].kind == Kind::Align && v[0].text.contains(why),
                Verdict::Accept => false,
            };
            assert!(ok, "{name} {s}: {:?}", r.verdict);
        }
    }
    // 32 bytes instead of 16 from one uvec4 of the buffer array to the next
    let kernel = tv::spec::host::kernel_of(WR[0]);
    let gaps = changed(&kernel, |m, w| {
        let i = m.insts.iter().find(|i| i.op == op::DECORATE && i.w[1] == 6 && m.inst(i.w[0]).op == op::TYPE_RUNTIME_ARRAY).unwrap();
        w[i.word + 3] = 32;
    });
    let r = check_job(&job(WR[0], "s0"), &|k| if k == kernel { Ok(gaps.clone()) } else { l.get(k) }, &options());
    assert!(matches!(&r.verdict, Verdict::Unknown(e) if e.contains("gaps between its elements")), "{:?}", r.verdict);
}

/// The module with the first operands of its floating-point clamps changed: `f` gets the
/// instruction number (43 FClamp, 81 NClamp) and the ids of x, minVal and maxVal.
fn clamps(m: &Arc<Module>, kernel: &str, f: impl Fn(&mut [u32])) -> Arc<Module> {
    let at: Vec<usize> = m.insts.iter().filter(|i| i.op == op::EXT_INST && i.w[3] == 43).map(|i| i.word).collect();
    if at.is_empty() { m.clone() } else { changed(kernel, |_, w| at.iter().for_each(|a| f(&mut w[a + 4..a + 8]))) }
}

/// FClamp and NClamp are undefined if minVal > maxVal:
/// row 16 of the table and one shape of every variant with reversed, equal and ordered bounds.
#[test]
fn reversed_clamp_bounds_are_undefined() {
    let l = lib();
    let js = jobs("clamp.jobs");
    assert_eq!(js.len(), 101);
    let mut n = 0;
    for j in &js {
        // rounded to f16 the bounds of `near` are equal; a kernel with an fp32 epilogue reads them unrounded
        let reversed = j.name.ends_with("_rev") || j.name.ends_with("_near") && j.variant.contains("_f32_");
        for number in [43, 81] {
            match check_job(j, &|k| l.get(k).map(|m| clamps(&m, k, |w| w[0] = number)), &options()).verdict {
                Verdict::Accept => assert!(!reversed, "{} {}", j.variant, j.name),
                Verdict::Reject(v) => {
                    assert!(reversed && v.iter().all(|x| x.kind == Kind::Value), "{} {}: {v:?}", j.variant, j.name);
                    assert!(v[0].text.contains("a clamp with minVal 1"), "{v:?}");
                    n += 1;
                }
                // a matrix put together from what the invocations hold is not known to be a number yet
                Verdict::Unknown(e) => assert!(number == 81 && !reversed && WR.contains(&j.variant.as_str()) && e.contains("NClamp"), "{} {}: {e}", j.variant, j.name),
            }
        }
    }
    assert_eq!(n, 2 * 34);
    // minVal is the value itself: undefined for data above maxVal
    let j = js.iter().find(|j| j.name == "row16_ord").unwrap();
    let r = check_job(j, &|k| l.get(k).map(|m| clamps(&m, k, |w| w[2] = w[1])), &options());
    assert!(matches!(&r.verdict, Verdict::Reject(v) if v[0].text.contains("> maxVal 1, e.g. with small integer data")), "{:?}", r.verdict);
}

/// `a <= b ? clamp(x, a, b) : clamp(x, b, a)` in row 16 of the table: the reversed clamp is poison,
/// but it is not selected. With a <= b the shader is right; with a = 1, b = 0 it gives
/// clamp(x, 0, 1) and the definition min(max(x, 1), 0) = 0, so it is wrong by its value.
#[test]
fn a_clamp_that_is_not_selected_does_not_count() {
    let l = lib();
    let kernel = tv::spec::host::kernel_of(DG);
    let m = Arc::new(Module::parse(&std::fs::read(repo_root().join("tv/tests/data/clamp/guard.spv")).unwrap()).unwrap());
    let mut seen = 0;
    for j in jobs("clamp.jobs").iter().filter(|j| j.variant == DG) {
        match check_job(j, &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict {
            Verdict::Accept => assert!(!j.name.ends_with("_rev"), "{}", j.name),
            Verdict::Reject(v) => {
                assert!(j.name.ends_with("_rev") && v[0].text.contains("the shader gives") && !v[0].text.contains("minVal"), "{}: {v:?}", j.name)
            }
            Verdict::Unknown(e) => panic!("{}: {e}", j.name),
        }
        seen |= if j.name == "row16_ord" { 1 } else if j.name == "row16_rev" { 2 } else { 0 };
    }
    assert_eq!(seen, 3);
}

/// The same with bounds the shader computes (tv/host_mutants.py, same names), also where the
/// value goes through the partial sums of split K, and where its bits are masked with 0. An input
/// of one row makes the bounds equal. `eq-i2c-clamp` computes its bounds as 1 - 1: right, but no
/// arithmetic on constants is done (`Prog::calc`).
#[test]
fn reversed_clamp_bounds_in_a_gather_are_undefined() {
    let l = lib();
    let kernel = "conv2d_im2col_texture3d_half";
    let js: Vec<HostJob> = jobs("shapes.jobs").into_iter().filter(|j| j.nodes[0].kernel == kernel).collect();
    let one = js.iter().find(|j| j.shape.unwrap().in_h == 1).unwrap();
    let mut some: Vec<&HostJob> = js.iter().filter(|j| ["s0", "s1", "s2"].contains(&j.name.as_str())).collect();
    assert!(some.iter().any(|j| j.variant == I2C) && some.iter().any(|j| j.variant == I2C_SK));
    some.push(one);
    for (name, wrong) in [("i2c-clamp", true), ("i2c-clamp-mask", true), ("eq-i2c-clamp", false)] {
        let m = Arc::new(Module::parse(&std::fs::read(repo_root().join(format!("tv/tests/data/clamp/{name}.spv"))).unwrap()).unwrap());
        for j in &some {
            let v = check_job(j, &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict;
            if wrong && j.shape.unwrap().in_h > 1 {
                assert!(matches!(&v, Verdict::Reject(x) if x[0].text.contains("> maxVal 0")), "{name} {} {}: {v:?}", j.variant, j.name);
            } else {
                let open = matches!(&v, Verdict::Unknown(e) if !wrong && e.contains("float arithmetic on constants"));
                assert!(open || matches!(v, Verdict::Accept), "{name} {} {}: {v:?}", j.variant, j.name);
            }
        }
    }
}

/// Without a bias the host binds zeros: which of them a shader reads does not matter, and a
/// convolution that has a bias needs the bias.
#[test]
fn a_missing_bias_is_zero() {
    let l = lib();
    for v in [WR[1], DG, SK, I2C] {
        let js = jobs("shapes.jobs").into_iter().filter(|j| j.variant == v);
        // more than one texel of output channels, so that the texel matters
        let js: Vec<HostJob> = js.filter(|j| j.shape.unwrap().cout > 4).collect();
        let (with, without) = (js.iter().find(|j| j.bias).unwrap(), js.iter().find(|j| !j.bias).unwrap());
        // the split-K multiply reads no bias, its merge does
        let kernel = if v == SK { with.nodes.last().unwrap().kernel.clone() } else { tv::spec::host::kernel_of(v) };
        // every fetch of t_bias reads texel (0, 0)
        let first = inserted(&kernel, |m, new, add, w| {
            let mut n = 0;
            for i in m.insts.iter().filter(|i| i.op == op::IMAGE_FETCH) {
                let mut from = m.inst(i.w[2]);
                while from.op != op::LOAD {
                    from = m.inst(from.w[2]);
                }
                if m.binding(from.w[2]) == Some(3) {
                    let ty = m.inst(i.w[3]).w[0];
                    if n == 0 {
                        let f = m.insts.iter().find(|i| i.op == op::FUNCTION).unwrap().word;
                        add.push((f, inst(op::CONSTANT_NULL, &[ty, new])));
                    }
                    w[i.word + 4] = new;
                    n += 1;
                }
            }
            assert!(n > 0, "{v}");
        });
        let ask = |j: &HostJob| check_job(j, &|k| if k == kernel { Ok(first.clone()) } else { l.get(k) }, &options()).verdict;
        assert!(matches!(ask(without), Verdict::Accept), "{v}: {:?}", ask(without));
        assert!(matches!(ask(with), Verdict::Reject(x) if x[0].text.contains("bias(")), "{v}");

        let mut j = with.clone();
        let zeros = j.tensors["bias_packed"].clone();
        j.tensors.insert("zeros_packed".into(), zeros);
        j.kinds.insert("zeros_packed".into(), "texture2d".into());
        j.nodes.iter_mut().flat_map(|n| &mut n.bind).filter(|b| b.0 == "bias_packed").for_each(|b| b.0 = "zeros_packed".into());
        match check_job(&j, &|k| l.get(k), &options()).verdict {
            Verdict::Reject(x) => assert!(x[0].text.contains("missing bias("), "{v}: {x:?}"),
            x => panic!("{v}: {x:?}"),
        }
        let mut j = without.clone();
        j.bias = true;
        assert!(matches!(check_job(&j, &|k| l.get(k), &options()).verdict, Verdict::Reject(_)), "{v}");
        let mut j = with.clone();
        j.bias = false;
        assert!(matches!(check_job(&j, &|k| l.get(k), &options()).verdict, Verdict::Unknown(_)), "{v}");
    }
}

/// The two numbers of a counterexample come from the host's push constants: under its clamp both
/// lie between the bounds.
#[test]
fn counterexamples_have_the_hosts_parameters() {
    let l = lib();
    let mut n = 0;
    for v in [WR[0], WR[2], DG, SK, I2C, I2C_SK] {
        for mut j in jobs("shapes.jobs").into_iter().filter(|j| j.variant == v && j.describe().contains("act clamp")).take(4) {
            let main = tv::spec::host::kernel_of(v);
            let node = j.nodes.iter_mut().find(|n| n.kernel == main).unwrap();
            let at = if v.contains("_f32_") { 7 } else { 4 };
            let [a, b] = [0, 1].map(|k| f32::from_bits(node.push[at + k]) as f64);
            assert!(a < b && b < 1.0);
            if j.bias {
                // two sizes of the weight swapped: wrong for some of the shapes
                let weight = node.bind[2].0.clone();
                j.prepack.iter_mut().find(|p| p.bind[0].0 == weight).unwrap().push.swap(2, 3);
            } else {
                // a bias that the shader does not get
                j.bias = true;
            }
            let r = check_job(&j, &|k| l.get(k), &options()).verdict;
            assert!(!matches!(r, Verdict::Unknown(_)), "{v} {}: {r:?}", j.name);
            let Verdict::Reject(x) = r else { continue };
            for t in x.iter().filter(|x| x.kind == Kind::Value && x.text.contains("the shader gives")) {
                let (got, want) = t.text.split_once("the shader gives ").unwrap().1.split_once(", the definition ").unwrap();
                for y in [got, want] {
                    let y: f64 = y.parse().unwrap();
                    assert!(a <= y && y <= b, "{v} {}: {}", j.name, t.text);
                }
                assert_ne!(got, want);
                n += 1;
            }
        }
    }
    assert!(n >= 12, "{n} counterexamples");
}

/// The rounded and the unrounded copy of a push constant are not independent: the f16 value of the
/// second is the first.
#[test]
fn the_two_copies_of_a_parameter_are_related() {
    let l = lib();
    // the kernel reads the other copy of the epilogue's parameters
    let other = |v: &str| {
        inserted(&tv::spec::host::kernel_of(v), |m, new, add, w| {
            let push = m.insts.iter().find(|i| i.op == op::VARIABLE && i.w[2] == 9).unwrap().w[1];
            let mut int = 0;
            for i in m.insts.iter().filter(|i| i.op == op::ACCESS_CHAIN && i.w[2] == push) {
                let c = m.inst(i.w[3]);
                if c.w[2] >= 4 {
                    int = c.w[0];
                    w[i.word + 4] = new + (c.w[2] - 1) % 3;
                }
            }
            // members 4 to 9: activation_a, activation_b, alpha, each rounded and then not
            let f = m.insts.iter().find(|i| i.op == op::FUNCTION).unwrap().word;
            let to = if v.contains("_f32_") { 4 } else { 7 };
            add.push((f, (0..3).flat_map(|k| inst(op::CONSTANT, &[int, new + k, to + k])).collect()));
        })
    };
    let ask = |v: &str, m: &Arc<Module>, what: &str| {
        let j = jobs("shapes.jobs").into_iter().find(|j| j.variant == v && j.describe().contains(what)).unwrap();
        let kernel = tv::spec::host::kernel_of(v);
        check_job(&j, &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict
    };
    // converted to f16, the unrounded copies are the rounded ones
    let m = other(DG);
    for what in ["act clamp", "act leaky", "res add"] {
        assert!(matches!(ask(DG, &m, what), Verdict::Accept), "{what}: {:?}", ask(DG, &m, what));
    }
    // in f32 the rounded copies are other numbers, unless the value is an f16 number
    let m = other(WR[2]);
    assert!(matches!(ask(WR[2], &m, "act clamp"), Verdict::Reject(_)));
    assert!(matches!(ask(WR[2], &m, "act relu res mul"), Verdict::Accept));
}

/// An fp32 epilogue with the lower bound `a == float(half(a)) ? a : b`: the conversion gives the
/// rounded copy. That is another number for a = -0.1, so the bound is b, and the same one for a = 0
/// and a = 0.5.
#[test]
fn rounding_a_parameter_gives_its_other_copy() {
    let l = lib();
    let v = WR[2];
    let kernel = tv::spec::host::kernel_of(v);
    let m = Arc::new(Module::parse(&std::fs::read(repo_root().join("tv/tests/data/clamp/round.spv")).unwrap()).unwrap());
    let ask = |j: &HostJob| check_job(j, &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict;
    let r = ask(&job(v, "s8"));
    assert!(matches!(&r, Verdict::Reject(x) if x[0].text.contains("the shader gives 0.699999988079071, the definition -0.1")), "{r:?}");
    let mut n = 0;
    for j in jobs("clamp.jobs").iter().filter(|j| j.variant == v && !j.name.ends_with("_rev")) {
        assert!(matches!(ask(j), Verdict::Accept), "{}: {:?}", j.name, ask(j));
        n += 1;
    }
    assert_eq!(n, 2);
}

/// Gathers with an invalid integer operation on the fetched texel or on constants. A shift by 32 or
/// more is poison whatever is shifted, also after a mask with 0; a division by zero is undefined
/// behaviour, used or not. A load that promises more alignment than its type has is not answered.
#[test]
fn invalid_integer_operations_are_wrong() {
    let l = lib();
    let kernel = "conv2d_im2col_texture3d_half";
    for (name, why) in [("shift", "shift by 4095"), ("udiv", "division by 0"), ("udiv-unused", "division by 0"), ("aligned", "Aligned 16 cannot be checked")] {
        let m = Arc::new(Module::parse(&std::fs::read(repo_root().join(format!("tv/tests/data/integer/{name}.spv"))).unwrap()).unwrap());
        for v in [I2C, I2C_SK] {
            let j = job(v, "s0");
            assert!(j.nodes.iter().any(|n| n.kernel == kernel));
            match check_job(&j, &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict {
                Verdict::Reject(x) => assert!(name != "aligned" && x[0].kind == Kind::Value && x[0].text.contains(why), "{v} {name}: {x:?}"),
                Verdict::Unknown(e) => assert!(name == "aligned" && e.contains(why), "{v} {name}: {e}"),
                Verdict::Accept => panic!("{v} {name}"),
            }
        }
    }
}

/// Modified gathers with undefined and packed values the tool does not decide: three of them can
/// write poison (a mask, or taking the other half of the word, hides where), two cannot.
#[test]
fn undefined_and_packed_values_are_not_decided() {
    let l = lib();
    let kernel = "conv2d_im2col_texture3d_half";
    for name in ["packed", "shiftbase", "undef", "odd", "small"] {
        let m = Arc::new(Module::parse(&std::fs::read(repo_root().join(format!("tv/tests/data/integer/{name}.spv"))).unwrap()).unwrap());
        for v in [I2C, I2C_SK] {
            let r = check_job(&job(v, "s0"), &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict;
            assert!(matches!(r, Verdict::Unknown(_)), "{v} {name}: {r:?}");
        }
    }
}

/// Weight pack shaders whose index is computed with fewer bits than it needs, or may be. The first
/// job of each has an index that does not fit, the second only ones that do. In order: the index
/// of the weight converted to f16 and back; `precision mediump int` for the whole shader, which
/// reaches the index of the packed weight; the index of the weight in a `mediump float`, and in a
/// variable declared `mediump int`; the same index split into an f16 product and a remainder; and
/// converted to f32, to f16 (OpFConvert) and back.
#[test]
fn indices_in_too_few_bits_are_not_decided() {
    let l = lib();
    let kernel = "pack_conv2d_gemm_weight_padk_wr_buffer_half_half";
    let rows = jobs("rows.jobs");
    let pick = |name: &str| match name.strip_prefix("row") {
        Some(_) => rows.iter().find(|j| j.variant == WR[0] && j.name == name).unwrap().clone(),
        None => job(WR[0], name),
    };
    let cases = [
        // 2240 weights, 64 weights
        ("f16", "s0", "s1", "2.049e3 is rounded in 16 bits"),
        // 276480 weights
        ("mediump_int", "row36", "s0", "RelaxedPrecision that is not in 0 to 32767"),
        ("mediump_float", "s0", "s1", "2.049e3 is rounded in 16 bits"),
        ("mediump_variable", "row36", "s0", "RelaxedPrecision that is not in 0 to 32767"),
        ("f16_product", "row36", "s0", "float arithmetic on constants"),
        ("rounded", "s0", "s1", "2.049e3 is rounded in 16 bits"),
    ];
    for (name, over, fits, why) in cases {
        let m = Arc::new(Module::parse(&std::fs::read(repo_root().join(format!("tv/tests/data/precision/{name}.spv"))).unwrap()).unwrap());
        let ask = |j: &str| check_job(&pick(j), &|k| if k == kernel { Ok(m.clone()) } else { l.get(k) }, &options()).verdict;
        let r = ask(over);
        assert!(matches!(&r, Verdict::Unknown(e) if e.contains(why)), "{name} {over}: {r:?}");
        let r = ask(fits);
        // the product of two constants is not computed, fitting or not
        let open = matches!(&r, Verdict::Unknown(e) if name == "f16_product" && e.contains(why));
        assert!(open || matches!(r, Verdict::Accept), "{name} {fits}: {r:?}");
    }
}

/// A dispatch that binds something else than the host's interface has gets no answer.
#[test]
fn inconsistent_bindings_are_unknown() {
    let l = lib();
    let ask = |v: &str, f: &dyn Fn(&mut HostJob)| {
        let mut j = job(v, "s0");
        assert!(matches!(check_job(&j, &|k| l.get(k), &options()).verdict, Verdict::Accept));
        f(&mut j);
        check_job(&j, &|k| l.get(k), &options()).verdict
    };
    let unknown = |what: &str, v: &str, f: &dyn Fn(&mut HostJob)| {
        let r = ask(v, f);
        assert!(matches!(r, Verdict::Unknown(_)), "{what}, {v}: {r:?}");
    };
    fn fallback(j: &HostJob) -> String {
        j.prepack[0].bind[0].0.clone()
    }
    fn main(j: &mut HostJob) -> &mut tv::spec::host::Node {
        let k = tv::spec::host::kernel_of(&j.variant);
        j.nodes.iter_mut().find(|n| n.kernel == k).unwrap()
    }
    fn pack(j: &mut HostJob) -> &mut tv::spec::host::Node {
        let w = main(j).bind[2].0.clone();
        j.prepack.iter_mut().find(|p| p.bind[0].0 == w).unwrap()
    }
    for v in [SK, I2C_SK] {
        if v == I2C_SK {
            unknown("the merge reads the weights of the fallback", v, &|j| {
                let t = fallback(j);
                j.nodes.last_mut().unwrap().bind[2].0 = t;
            });
        }
        unknown("the merge reads the bias as weights", v, &|j| j.nodes.last_mut().unwrap().bind[2].0 = "zeros_packed".into());
        unknown("the merge writes the weights", v, &|j| j.nodes.last_mut().unwrap().bind[2].1 = "rw".into());
        unknown("the merge without its last binding", v, &|j| drop(j.nodes.last_mut().unwrap().bind.pop()));
        unknown("the merge with another alpha", v, &|j| {
            let n = j.nodes.last_mut().unwrap();
            (n.push[6], n.push[9]) = (2f32.to_bits(), 2f32.to_bits());
        });
        // the runtime orders the two dispatches because the first one writes
        unknown("the multiply only reads the scratch", v, &|j| main(j).bind[2].1 = "r".into());
    }
    for v in [WR[0], DG, SK, I2C, I2C_SK] {
        unknown("weights in a texture", v, &|j| {
            let w = main(j).bind[2].0.clone();
            j.kinds.insert(w, "texture2d".into());
        });
        unknown("another source of the weights", v, &|j| pack(j).bind[1].0 = "in".into());
        unknown("the live taps, where all are packed", v, &|j| {
            let n = if j.live.is_some() { "weight" } else { "weight_live" };
            pack(j).bind[1].0 = n.into();
        });
        unknown("a pack that writes its source", v, &|j| pack(j).bind[1].1 = "rw".into());
        unknown("two packs of one buffer", v, &|j| {
            let p = pack(j).clone();
            j.prepack.push(p);
        });
        unknown("the output as a buffer", v, &|j| drop(j.kinds.insert("out".into(), "buffer".into())));
        unknown("an input of another size", v, &|j| j.tensors.get_mut("in").unwrap()[0] += 1);
        unknown("the output bound twice", v, &|j| main(j).bind[4].0 = "out".into());
    }
    for v in [I2C, I2C_SK] {
        unknown("the gather only reads its output", v, &|j| j.nodes[0].bind[0].1 = "r".into());
        unknown("the gathered matrix in a 2D image", v, &|j| {
            let t = j.nodes[0].bind[0].0.clone();
            j.kinds.insert(t, "texture2d".into());
        });
    }
}

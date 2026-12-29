//! `tv spec`, command line.
//!
//! One question, everything explicit:
//!   tv spec --conv F.spv --pack F.spv --shape <14 fields, comma-separated> --groups X,Y,Z
//!           --subgroup N --packed-k4 P (--spec ID=V,.. | --wg N) [--epi act,op,res,scale,resop]
//!           [--pack-local X,Y] [--threads N] [--sgmap linear|interleaved|shuffled]
//! Without --sgmap a shader that depends on subgroups runs with each of the three numberings of its
//! invocations (`exec::SgMap`), and ACCEPT needs all three.
//! Without --pack-local the pack shader runs with work groups of 8 x 4, may use nothing but its global
//! invocation id, and may do nothing in invocations past the grid. Its subgroup size is never known.
//! `--wg N` stands for the constants the host passes (Conv2dWmma.cpp): 0-2 = N,1,1, 3-7 the
//! epilogue, 8-12 the shape. The shape is inW,inH,C_in,W_out,H_out,C_out,K_h,K_w,stride_w,
//! stride_h,pad_w,pad_h,dil_w,dil_h.
//!
//! A table of kernels on a set of shapes, dispatch derived as the host does:
//!   tv spec [--kernels FILE] [--kernel NAME,..] [--shapes FILE] [--only NAME,..] [--out FILE]
//!           [--pack-local X,Y] [--threads N] [--sgmap linear|interleaved|shuffled]
//!
//! The conv2d_pw_coopmat kernels with the parameters their host code gives (item 12; JOBS is the
//! output of tv/host):
//!   tv spec --jobs FILE [--variant V,..] [--only NAME,..] [--dir BUILD,..] [--replace KERNEL=F.spv]
//!           [--elems columns] [--sgmap linear|interleaved|shuffled] [--out FILE] [--threads N]
//!           [--part I/N] (every N-th job, from the I-th, I from 0)
//!
//! Exit code: 0 all ACCEPT, 1 a REJECT, 3 no REJECT but an UNKNOWN, 2 usage or input error; a name
//! that is not in the files, or no run at all, is an input error.

use std::fmt::Write as _;
use std::io::Write as _;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::OnceLock;

use super::exec::{Elems, SgMap};
use super::host::{self, check_job, parse_jobs, HostJob, Library};
use super::{check, conv_spec, guarded, pack_dispatch, Answer, Job, Kernel, Verdict};
use crate::check::{parse_cases, repo_root, Case};
use crate::kernel::{Epi, Shape};
use crate::spirv::Module;

/// Peak resident memory of this process in MiB.
pub fn peak_mib() -> f64 {
    let s = std::fs::read_to_string("/proc/self/status").unwrap_or_default();
    let kb = s.lines().find_map(|l| l.strip_prefix("VmHWM:")).and_then(|l| l.split_whitespace().next()?.parse::<f64>().ok());
    kb.unwrap_or(0.0) / 1024.0
}

pub fn default_threads() -> usize {
    std::thread::available_parallelism().map(|n| n.get()).unwrap_or(4).min(8)
}

/// Run `spirv-val`. The tool relies on validity, so it has to be there.
pub fn validate(module: &[u8]) -> Result<(), String> {
    let gone = |e: std::io::Error| format!("spirv-val cannot be run ({e}), so the module may be invalid");
    let mut p = Command::new("spirv-val")
        .args(["--target-env", "vulkan1.3", "-"])
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::piped())
        .spawn()
        .map_err(gone)?;
    // it reads all of its input before it says anything
    let sent = p.stdin.take().unwrap().write_all(module);
    let o = p.wait_with_output().map_err(gone)?;
    if !o.status.success() {
        return Err(format!("spirv-val: {}", String::from_utf8_lossy(&o.stderr).lines().next().unwrap_or("invalid module")));
    }
    sent.map_err(gone)
}

/// Read a module. An error is a reason for UNKNOWN: the file is not a valid module or uses something the
/// parser does not know. `check` validates it again with the constants of the question.
pub fn load(path: &Path) -> Result<Module, String> {
    load_with(path, false)
}

pub fn load_with(path: &Path, groups: bool) -> Result<Module, String> {
    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    validate(&bytes)?;
    guarded(|| Module::parse_with(&bytes, groups)).and_then(|r| r)
}

pub fn report(a: &Answer) -> String {
    let s = &a.stats;
    let gather = if s.gather_groups > 0 { format!("{} gather work groups, ", s.gather_groups) } else { String::new() };
    let mut t = format!(
        "{}  ({} of {} work groups executed, {} pack work groups, {gather}{} texels, {} lanes compared{})\n",
        a.verdict.word(), s.groups_run, s.groups, s.pack_groups, s.texels, s.lanes,
        if s.sg_maps.is_empty() { String::new() } else { format!("; subgroup numbers: {}", s.sg_maps.join(", ")) }
    );
    match &a.verdict {
        Verdict::Accept => {}
        Verdict::Reject(v) => {
            for x in v {
                let _ = writeln!(t, "    [{}] {}", x.kind.name(), x.text);
            }
        }
        Verdict::Unknown(e) => {
            let _ = writeln!(t, "    {e}");
        }
    }
    t
}

fn exit_code(v: &Verdict) -> i32 {
    match v {
        Verdict::Accept => 0,
        Verdict::Reject(_) => 1,
        Verdict::Unknown(_) => 3,
    }
}

fn arg(a: &[String], k: &str) -> Option<String> {
    a.iter().position(|x| x == k).and_then(|i| a.get(i + 1).cloned())
}
fn nums(s: &str) -> Result<Vec<u32>, String> {
    s.split(',').map(|x| x.trim().parse::<u32>().map_err(|e| format!("{x}: {e}"))).collect()
}
fn fixed<const N: usize>(s: &str) -> Result<[u32; N], String> {
    nums(s)?.try_into().map_err(|_| format!("{s}: {N} numbers expected"))
}

pub fn unknown(e: String) -> Answer {
    Answer { verdict: Verdict::Unknown(e), stats: Default::default() }
}

/// What a table is run with. `pack_local`: the work-group size of the pack shader, if it is known.
#[derive(Clone, Copy)]
pub struct Options {
    pub threads: usize,
    pub sg_map: Option<SgMap>,
    pub pack_local: Option<[u32; 2]>,
}

/// One kernel on one case.
pub fn run_case(dir: &Path, k: &Kernel, c: &Case, o: Options) -> Answer {
    let r = load(&dir.join(&k.conv)).and_then(|m| Ok((m, load(&dir.join(&k.pack))?)));
    match r {
        Err(e) => unknown(e),
        Ok((conv, pack)) => {
            let mut j = k.job(&conv, &pack, &c.shape, &c.epi, c.max_y, o.threads);
            j.sg_map = o.sg_map;
            if let Some(l) = o.pack_local {
                (j.pack_spec, j.pack_groups) = pack_dispatch(l, c.shape.n4() as u32, j.packed_k4);
                j.pack_local_known = true;
            }
            check(&j)
        }
    }
}

pub fn main(a: &[String]) -> i32 {
    match run(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("tv spec: {e}");
            2
        }
    }
}

/// Every argument is an option of this form of the command with its value, given once: one that is
/// ignored would change the question.
fn known_options(a: &[String]) -> Result<(), String> {
    let has = |k: &str| a.iter().any(|x| x == k);
    let common = ["--threads", "--sgmap"];
    let own: &[&str] = if has("--jobs") {
        &["--jobs", "--variant", "--only", "--dir", "--replace", "--elems", "--out", "--part"]
    } else if has("--conv") {
        &["--conv", "--pack", "--shape", "--groups", "--subgroup", "--packed-k4", "--spec", "--wg", "--epi", "--pack-local"]
    } else {
        &["--kernels", "--kernel", "--shapes", "--only", "--out", "--pack-local"]
    };
    for (i, p) in a.chunks(2).enumerate() {
        if !common.contains(&p[0].as_str()) && !own.contains(&p[0].as_str()) {
            return Err(format!("{} is not an option of this form of the command", p[0]));
        }
        if p.len() < 2 {
            return Err(format!("{} without a value", p[0]));
        }
        if a.chunks(2).take(i).any(|q| q[0] == p[0]) {
            return Err(format!("{} twice", p[0]));
        }
    }
    if arg(a, "--spec").is_some() && arg(a, "--wg").is_some() {
        return Err("--spec and --wg exclude each other".into());
    }
    Ok(())
}

fn run(a: &[String]) -> Result<i32, String> {
    known_options(a)?;
    let threads = arg(a, "--threads").map(|x| x.parse().map_err(|e| format!("{x}: {e}"))).transpose()?.unwrap_or_else(default_threads);
    let sg_map = arg(a, "--sgmap").map(|x| SgMap::ALL.into_iter().find(|m| m.name() == x).ok_or(format!("--sgmap {x}"))).transpose()?;
    let pack_local: Option<[u32; 2]> = arg(a, "--pack-local").map(|x| fixed(&x)).transpose()?;
    if pack_local.is_some_and(|l| l.contains(&0)) {
        return Err("--pack-local 0".into());
    }
    let need = |k: &str| arg(a, k).ok_or(format!("{k} is missing (see tv/src/spec/cli.rs)"));
    if arg(a, "--conv").is_some() {
        let f: [u32; 14] = fixed(&need("--shape")?)?;
        let s = Shape::from_fields(&f);
        let e: [u32; 5] = fixed(&arg(a, "--epi").unwrap_or("0,0,0,0,0".into()))?;
        let epi = Epi { has_act: e[0] != 0, act_op: e[1], has_res: e[2] != 0, has_scale: e[3] != 0, res_op: e[4] };
        let spec = match arg(a, "--spec") {
            Some(l) => l
                .split(',')
                .map(|x| {
                    let (i, v) = x.split_once('=').ok_or(format!("{x}: ID=VALUE expected"))?;
                    Ok((nums(i)?[0], nums(v)?[0]))
                })
                .collect::<Result<_, String>>()?,
            None => conv_spec(nums(&need("--wg")?)?[0], &s, &epi),
        };
        let p = nums(&need("--packed-k4")?)?[0];
        let (pack_spec, pack_groups) = pack_dispatch(pack_local.unwrap_or(super::PACK_LOCAL), s.n4() as u32, p);
        let ans = match load(Path::new(&need("--conv")?)).and_then(|m| Ok((m, load(Path::new(&need("--pack")?))?))) {
            Err(e) => unknown(e),
            Ok((conv, pack)) => check(&Job {
                conv: &conv,
                pack: &pack,
                shape: s,
                epi,
                spec,
                groups: fixed(&need("--groups")?)?,
                sg_size: nums(&need("--subgroup")?)?[0],
                pack_spec,
                pack_groups,
                pack_local_known: pack_local.is_some(),
                packed_k4: p,
                threads,
                sg_map,
            }),
        };
        print!("{}", report(&ans));
        return Ok(exit_code(&ans.verdict));
    }
    if let Some(f) = arg(a, "--jobs") {
        let mut js = parse_jobs(&std::fs::read_to_string(&f).map_err(|e| format!("{f}: {e}"))?)?;
        let known = |l: &str, names: Vec<&String>| match l.split(',').find(|x| !names.iter().any(|n| n == x)) {
            Some(x) => Err(format!("{f}: no job or variant named {x}")),
            None => Ok(()),
        };
        if let Some(l) = arg(a, "--variant") {
            known(&l, js.iter().map(|k| &k.variant).collect())?;
            js.retain(|k| l.split(',').any(|x| x == k.variant));
        }
        if let Some(l) = arg(a, "--only") {
            known(&l, js.iter().map(|k| &k.name).collect())?;
            js.retain(|k| l.split(',').any(|x| x == k.name));
        }
        if let Some(l) = arg(a, "--part") {
            let v = l.split_once('/').and_then(|(i, n)| Some((i.parse::<usize>().ok()?, n.parse::<usize>().ok()?)));
            let (i, n) = v.filter(|(i, n)| i < n).ok_or(format!("--part {l}: I/N expected, I from 0"))?;
            let mut k = 0;
            js.retain(|_| {
                k += 1;
                (k - 1) % n == i
            });
        }
        let mut lib = match arg(a, "--dir") {
            Some(l) => Library::new(l.split(',').map(PathBuf::from).collect()),
            None => Library::item12(&repo_root()),
        };
        if let Some(l) = arg(a, "--replace") {
            let (k, v) = l.split_once('=').ok_or(format!("{l}: KERNEL=FILE expected"))?;
            lib.replace.insert(k.into(), v.into());
        }
        let elems = match arg(a, "--elems").as_deref() {
            None | Some("rows") => Elems::Rows,
            Some("columns") => Elems::Columns,
            Some(x) => return Err(format!("--elems {x}")),
        };
        let (text, code) = run_jobs(&lib, &js, &host::Options { threads, sg_map, elems }, true);
        if let Some(o) = arg(a, "--out") {
            std::fs::write(&o, &text).map_err(|e| format!("{o}: {e}"))?;
        }
        return Ok(code);
    }
    let kf = arg(a, "--kernels").map(PathBuf::from).unwrap_or_else(|| repo_root().join("tv/variants/kernels.txt"));
    let sf = arg(a, "--shapes").map(PathBuf::from).unwrap_or_else(|| repo_root().join("tv/variants/shapes.txt"));
    let read = |p: &Path| std::fs::read_to_string(p).map_err(|e| format!("{}: {e}", p.display()));
    let mut ks = Kernel::parse(&read(&kf)?)?;
    let mut cs = parse_cases(&read(&sf)?)?;
    let known = |l: &str, names: Vec<&String>| match l.split(',').find(|x| !names.iter().any(|n| n == x)) {
        Some(x) => Err(format!("no kernel or shape named {x}")),
        None => Ok(()),
    };
    if let Some(l) = arg(a, "--kernel") {
        known(&l, ks.iter().map(|k| &k.name).collect())?;
        ks.retain(|k| l.split(',').any(|x| x == k.name));
    }
    if let Some(l) = arg(a, "--only") {
        known(&l, cs.iter().map(|c| &c.name).collect())?;
        cs.retain(|c| l.split(',').any(|x| x == c.name));
    }
    let (text, code) = run_table(kf.parent().unwrap(), &ks, &cs, Options { threads, sg_map, pack_local }, true);
    if let Some(o) = arg(a, "--out") {
        std::fs::write(&o, &text).map_err(|e| format!("{o}: {e}"))?;
    }
    Ok(code)
}

/// Every kernel on every shape its host precondition admits and whose `variant` column names it
/// or is `*`.
pub fn run_table(dir: &Path, ks: &[Kernel], cs: &[Case], o: Options, print: bool) -> (String, i32) {
    let (mut text, mut n) = (String::new(), [0usize; 3]);
    let mut skipped = Vec::new();
    for k in ks {
        for c in cs {
            if c.variant != "*" && !c.variant.split(',').any(|v| v == k.name) {
                continue;
            }
            if !k.fits(&c.shape) {
                skipped.push(format!("{}/{}", k.name, c.name));
                continue;
            }
            let r = run_case(dir, k, c, o);
            let e = &c.epi;
            let l = format!(
                "{} {} shape {:?} epilogue {:?} groups {:?}: {}",
                k.name, c.name, c.shape.fields(),
                [e.has_act as u32, e.act_op, e.has_res as u32, e.has_scale as u32, e.res_op],
                k.groups(&c.shape, c.max_y),
                report(&r)
            );
            if print {
                print!("{l}");
                eprintln!("    {:.3} s pack, {:.3} s conv, {:.1} M instructions", r.stats.pack_s, r.stats.conv_s, r.stats.steps as f64 / 1e6);
            }
            text += &l;
            n[match r.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
        }
    }
    let mut tail = format!("total: {} ACCEPT, {} REJECT, {} UNKNOWN\n", n[0], n[1], n[2]);
    if !skipped.is_empty() {
        tail = format!("not run (C_in is not a multiple of the K tile, which the host requires): {}\n{tail}", skipped.join(" "));
    }
    if print {
        print!("{tail}");
    }
    text += &tail;
    (text, if n[1] > 0 { 1 } else if n[2] > 0 { 3 } else if n[0] == 0 { 2 } else { 0 })
}

/// Every job of a jobs file, reported in the order of the file. Small jobs run side by side with
/// one thread each, large ones one after the other with all threads.
pub fn run_jobs(lib: &Library, js: &[HostJob], o: &host::Options, print: bool) -> (String, i32) {
    let large = |j: &HostJob| j.shape.is_some_and(|s| [s.wout, s.hout, s.cout, s.cin, s.kh, s.kw].iter().map(|x| *x as u64).product::<u64>() > 30_000_000);
    let done: Vec<OnceLock<Answer>> = js.iter().map(|_| OnceLock::new()).collect();
    let next = AtomicUsize::new(0);
    std::thread::scope(|s| {
        for _ in 0..o.threads.max(1) {
            s.spawn(|| {
                loop {
                    let i = next.fetch_add(1, Ordering::Relaxed);
                    let Some(j) = js.get(i) else { break };
                    if !large(j) {
                        let _ = done[i].set(check_job(j, &|k| lib.get(k), &host::Options { threads: 1, ..*o }));
                    }
                }
            });
        }
    });
    let (mut text, mut n) = (String::new(), [0usize; 3]);
    for (j, r) in js.iter().zip(&done) {
        let r = r.get_or_init(|| check_job(j, &|k| lib.get(k), o));
        let l = format!("{} {} {}: {}", j.variant, j.name, j.describe(), report(r));
        if print {
            print!("{l}");
            eprintln!("    {:.3} s pack, {:.3} s conv, {:.1} M instructions", r.stats.pack_s, r.stats.conv_s, r.stats.steps as f64 / 1e6);
        }
        text += &l;
        n[match r.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
    }
    let tail = format!("total: {} ACCEPT, {} REJECT, {} UNKNOWN\n", n[0], n[1], n[2]);
    if print {
        print!("{tail}");
    }
    text += &tail;
    (text, if n[1] > 0 { 1 } else if n[2] > 0 { 3 } else if n[0] == 0 { 2 } else { 0 })
}

//! Cooperative-matrix numerics probes (item 2, docs/PLAN-item2-probes.md).
//!
//! usage: probes [--dev SUBSTR] [--validate] [--out DIR] [--sg N] [--shape MxNxK] [--n N]
//!               [--model NAME] <info|p1|p2|p3|p4|p5|p6|p7|p8|isa|all>...
//! Item 4 (the shipped conv2d kernel, `kernel.rs`): probes [--dev SUBSTR] [--validate] [--out DIR]
//!               [--ref DIR] <kmatch|p10>...   (GPU; --ref defaults to ../ref/a6ac00794b/build)
//!        probes [--out DIR] [--n N] kbound      (CPU only: the bound property test, N cases per device model)
//! Item 9 (`isadump.rs`): probes [--dev SUBSTR] [--validate] [--out DIR] [--ref DIR] --shapes tv/shapes.txt isadump
//!               (GPU, pipeline creation only; run with RADV_DEBUG=shaders to get the ISA on stderr)
mod bound;
mod isadump;
mod kernel;
mod probes;
mod vk;
use ::probes as lib;
use lib::{cases, conv, fitted, model, sha256};
#[cfg(test)]
use lib::wide;

use anyhow::{bail, Result};
use std::io::Write;
use std::sync::Mutex;

static LOG: Mutex<Option<std::fs::File>> = Mutex::new(None);
/// Lines printed before the first probe file was opened (setup diagnostics such as validation
/// messages from instance and device creation); written at the top of the first file, and to
/// stderr when printed.
static PENDING: Mutex<Vec<String>> = Mutex::new(Vec::new());

/// Print a line to stdout and to the current probe's log file.
pub fn out(s: &str) {
    println!("{s}");
    match LOG.lock().unwrap().as_mut() {
        Some(f) => { let _ = writeln!(f, "{s}"); }
        // no probe file yet: keep the line for the first file, and also put it on stderr,
        // which the wrappers keep, so it survives a setup failure
        None => { eprintln!("{s}"); PENDING.lock().unwrap().push(s.to_string()) }
    }
}
#[macro_export]
macro_rules! say { ($($t:tt)*) => { $crate::out(&format!($($t)*)) } }

pub fn set_log(dir: &std::path::Path, name: &str) -> Result<()> {
    std::fs::create_dir_all(dir)?;
    let mut f = std::fs::File::create(dir.join(format!("{name}.txt")))?;
    for l in PENDING.lock().unwrap().drain(..) { writeln!(f, "# setup: {l}")?; }
    *LOG.lock().unwrap() = Some(f);
    Ok(())
}

pub struct Opts { pub dev: String, pub validate: bool, pub out: std::path::PathBuf, pub sg: Option<u32>,
    pub shape: Option<(u32, u32, u32)>, pub n: usize, pub model: Option<String>, pub seed: u64, pub refdir: std::path::PathBuf,
    pub shapes: Option<std::path::PathBuf> }

fn main() -> Result<()> {
    let mut o = Opts { dev: String::new(), validate: false, out: "results/scratch".into(), sg: None, shape: None,
        n: 1 << 17, model: None, seed: 20261215, refdir: "../ref/a6ac00794b/build".into(), shapes: None };
    let mut cmds = vec![];
    let mut it = std::env::args().skip(1);
    while let Some(a) = it.next() {
        match a.as_str() {
            "--dev" => o.dev = it.next().unwrap(),
            "--validate" => o.validate = true,
            "--out" => o.out = it.next().unwrap().into(),
            "--sg" => o.sg = Some(it.next().unwrap().parse()?),
            "--n" => o.n = it.next().unwrap().parse()?,
            "--seed" => o.seed = it.next().unwrap().parse()?,
            "--model" => o.model = Some(it.next().unwrap()),
            "--ref" => o.refdir = it.next().unwrap().into(),
            "--shapes" => o.shapes = Some(it.next().unwrap().into()),
            "--shape" => { let v: Vec<u32> = it.next().unwrap().split('x').map(|x| x.parse().unwrap()).collect(); o.shape = Some((v[0], v[1], v[2])); }
            c if !c.starts_with('-') => cmds.push(c.to_string()),
            _ => bail!("unknown option {a}"),
        }
    }
    if cmds.is_empty() { bail!("no command (info p1 .. p8 isa all | kmatch p10 | kbound)"); }
    if cmds.iter().all(|c| c == "kbound") {
        set_log(&o.out, "kbound")?;
        say!("# kbound: property test of the item-4 bound against the emulator, {} checked cases (finite fp16 output) per device model, seed {}", o.n, o.seed);
        let mut bad = 0;
        for dev in [conv::Dev::Rdna3, conv::Dev::Xe2] { let t = bound::report(dev, o.n, o.seed); bad += t.viol_acc + t.viol_out; }
        if bad > 0 { bail!("{bad} violations"); }
        return Ok(());
    }
    if cmds.iter().all(|c| c == "kmatch" || c == "p10" || c == "isadump") { let r = o.refdir.clone(); return kernel::run(&o, &cmds, &r); }
    probes::run(&o, &cmds)
}

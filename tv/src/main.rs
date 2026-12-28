//! `tv check [--lean PATH] [--shapes FILE] [--out DIR] [--only NAME[,NAME..]]`: run the shape set,
//!   compare with the Lean model, write summary.txt, coverage.txt, barriers.txt to DIR.
//! `tv barriers`: item 8 static report (barriers, Workgroup accesses, uniformity) per module.
//! `tv attn ...`: item 11, the cooperative-matrix attention shaders (`attn/mod.rs`).
//! `tv spec ...`: check a conv2d module against the definition of conv2d (item 10; no Lean), see
//!   `src/spec/cli.rs`.
//! `tv conv2d ...`: the same for a shader that somebody else wrote, see `src/spec/foreign_cli.rs`.
//! `tv linear ...`: check the 4-bit linear kernels against their definition (item 13), see
//!   `src/linear/cli.rs`.
//! `tv events ...`: item 7's event comparison applied to the modules of tv/variants
//!   (`src/variant_events.rs`).
//! `tv disasm FILE`: one line per instruction (word offset, opcode name, result id), for the
//!   cross-check against spirv-dis in tests/disasm.rs.

use std::path::PathBuf;

use tv::analysis::{barrier_report, coverage_report};
use tv::check::{load_module, parse_cases, repo_root, run_cases, Lean, PACK, VARIANTS};
use tv::spirv::{op_name, Module};

fn arg(args: &[String], key: &str) -> Option<String> {
    args.iter().position(|a| a == key).and_then(|i| args.get(i + 1).cloned())
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let code = match args.first().map(|s| s.as_str()) {
        Some("check") => check(&args),
        Some("barriers") => barriers(),
        Some("attn") => tv::attn::main(&args),
        Some("events") => events(&args),
        Some("spec") => tv::spec::cli::main(&args[1..]),
        Some("conv2d") => tv::spec::foreign_cli::main(&args[1..]),
        Some("linear") => tv::linear::cli::main(&args[1..]),
        Some("disasm") => {
            let bytes = std::fs::read(&args[1]).expect("read");
            let m = Module::parse(&bytes).expect("parse");
            for i in &m.insts {
                println!("{} {} {}", i.word, op_name(i.op).unwrap(), i.result().map(|r| format!("%{r}")).unwrap_or_default());
            }
            0
        }
        _ => {
            eprintln!("usage: tv check [--lean PATH] [--shapes FILE] [--out DIR] [--only NAME[,NAME..]] | tv barriers | tv spec ... | tv conv2d ... | tv linear ... | tv events ... | tv attn ... | tv disasm FILE");
            2
        }
    };
    std::process::exit(code);
}

fn events(args: &[String]) -> i32 {
    let root = repo_root();
    let lean = Lean { exe: arg(args, "--lean").map(PathBuf::from).unwrap_or_else(|| root.join("lean/.lake/build/bin/tvgen")) };
    let read = |k: &str, d: &str| std::fs::read_to_string(arg(args, k).map(PathBuf::from).unwrap_or_else(|| root.join(d))).unwrap_or_else(|e| panic!("{k}: {e}"));
    let ks = tv::spec::Kernel::parse(&read("--kernels", "tv/variants/kernels.txt")).unwrap_or_else(|e| panic!("{e}"));
    let cs = parse_cases(&read("--shapes", "tv/variants/shapes.txt")).unwrap_or_else(|e| panic!("{e}"));
    let named = |k: &str, n: &str| arg(args, k).is_none_or(|l| l.split(',').any(|x| x == n));
    for k in ks.iter().filter(|k| named("--kernel", &k.name)) {
        let model = match k.name.as_str() {
            "vAmdU" => "vAmdU",
            n if n.to_lowercase().ends_with("xe2") => "vXe2",
            _ => "vAmd",
        };
        for c in cs.iter().filter(|c| named("--only", &c.name) && k.fits(&c.shape)) {
            print!("{}", tv::variant_events::run(&root.join("tv/variants"), k, c, &lean, model));
        }
    }
    0
}

fn barriers() -> i32 {
    let mut problems = 0;
    for (name, file, sha) in VARIANTS.iter().chain(std::iter::once(&PACK)) {
        let (m, _) = load_module(file, sha).unwrap_or_else(|e| panic!("{e}"));
        let (s, p) = barrier_report(&format!("{name} ({file}, sha256 {sha})"), &m);
        print!("{s}\n");
        problems += p;
    }
    if problems == 0 { 0 } else { 1 }
}

fn check(args: &[String]) -> i32 {
    let root = repo_root();
    let lean = Lean { exe: arg(args, "--lean").map(PathBuf::from).unwrap_or_else(|| root.join("lean/.lake/build/bin/tvgen")) };
    let shapes = arg(args, "--shapes").map(PathBuf::from).unwrap_or_else(|| root.join("tv/shapes.txt"));
    let text = std::fs::read_to_string(&shapes).unwrap_or_else(|e| panic!("{}: {e}", shapes.display()));
    let mut cases = parse_cases(&text).unwrap_or_else(|e| panic!("{e}"));
    if let Some(only) = arg(args, "--only") {
        cases.retain(|c| only.split(',').any(|o| c.name == o || c.name.starts_with(o)));
    }
    let out = arg(args, "--out").map(PathBuf::from);
    if let Some(d) = &out {
        std::fs::create_dir_all(d).expect("create output directory");
    }
    let rep = match run_cases(&cases, &lean, out.as_deref(), false) {
        Ok(r) => r,
        Err(e) => {
            eprintln!("error: {e}");
            return 2;
        }
    };
    let mut cov = String::new();
    let mut unc = String::new();
    for mc in &rep.covs {
        let (s, u) = coverage_report(&mc.name, &mc.module, &mc.cov);
        cov += &s;
        cov += "\n";
        unc += &format!("== {}: {} uncovered\n", mc.name, u.len());
        for l in u {
            unc += &format!("{l}\n");
        }
    }
    print!("{}", rep.text);
    print!("{unc}");
    if let Some(d) = &out {
        std::fs::write(d.join("summary.txt"), &rep.text).unwrap();
        std::fs::write(d.join("coverage.txt"), format!("{cov}\n{unc}")).unwrap();
    }
    if rep.failures == 0 { 0 } else { 1 }
}

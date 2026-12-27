//! `tv linear`, command line.
//!
//! One layer:
//!   tv linear --op 4w|8da4w --shape M,N,K,GROUP --io texture3d|buffer [--zp int8|inherit]
//! A list of layers:
//!   tv linear [--shapes FILE] [--only NAME,..]        (default tv/linear/shapes.txt)
//!     one per line: name op M N K group io zp [row=KERNEL] [batch=B] [bias]
//! The host's choice of kernel, constants and dispatch is transcribed in `host.rs`. A layer the
//! host gives to no kernel of the family is listed and not run. `row=` / `--row` (such as
//! t128x128k32g24) runs a kernel although the host would not choose it.
//! Common options: [--dir DIR] (the shipped modules) [--replace SHADER=FILE.spv ..] [--threads N]
//!   [--sgmap consecutive|interleaved|shuffled] (only this numbering of the subgroups instead of all
//!   three: a wrong shader may pass) [--out FILE] [--plan] (print the dispatches, do not run)
//!
//! Exit code: 0 all ACCEPT, 1 a REJECT, 3 no REJECT but an UNKNOWN, 2 usage or input error.

use std::collections::HashMap;
use std::fmt::Write as _;
use std::path::{Path, PathBuf};

use super::def::{Kind, Shape};
use super::exec::Numbering;
use super::host::{self, Io, Layer, Plan, Row, Zp};
use super::{check, Answer, Job};
use crate::check::repo_root;
use crate::spec::cli::{load, peak_mib};
use crate::spec::Verdict;
use crate::spirv::Module;

#[derive(Clone, Debug)]
pub struct Case {
    pub name: String,
    pub layer: Layer,
    pub row: Option<String>,
}

impl Case {
    /// `name op M N K group io zp [row=..] [batch=..] [bias]`
    pub fn parse(l: &str) -> Result<Case, String> {
        let t: Vec<&str> = l.split_whitespace().collect();
        if t.len() < 8 {
            return Err(format!("{l}: name op M N K group io zp expected"));
        }
        let n = |i: usize| t[i].parse::<u32>().map_err(|e| format!("{l}: {}: {e}", t[i]));
        let kind = match t[1] {
            "4w" => Kind::W4,
            "8da4w" => Kind::Da8W4,
            x => return Err(format!("{l}: operator {x}")),
        };
        let io = match t[6] {
            "texture3d" => Io::Texture3d,
            "buffer" => Io::Buffer,
            x => return Err(format!("{l}: storage {x}")),
        };
        let zp = match t[7] {
            "int8" | "-" => Zp::Int8,
            "inherit" => Zp::Inherit,
            x => return Err(format!("{l}: zero point {x}")),
        };
        let mut c = Case {
            name: t[0].into(),
            layer: Layer { s: Shape { kind, m: n(2)?, n: n(3)?, k: n(4)?, g: n(5)? }, batch: 1, bias: false, io, zp },
            row: None,
        };
        if [2, 3, 4, 5].iter().any(|i| n(*i) == Ok(0)) {
            return Err(format!("{l}: a size of 0"));
        }
        for x in &t[8..] {
            match x.split_once('=') {
                Some(("row", v)) => c.row = Some(v.into()),
                Some(("batch", v)) => c.layer.batch = v.parse().map_err(|e| format!("{l}: {e}"))?,
                None if *x == "bias" => c.layer.bias = true,
                _ => return Err(format!("{l}: {x}")),
            }
        }
        Ok(c)
    }

    pub fn list(text: &str) -> Result<Vec<Case>, String> {
        text.lines().map(|l| l.split('#').next().unwrap()).filter(|l| !l.trim().is_empty()).map(Case::parse).collect()
    }

    /// The kernel row, or why there is none.
    pub fn row(&self) -> Result<&'static Row, String> {
        match &self.row {
            None => host::select(&self.layer),
            Some(r) => host::ROWS
                .iter()
                .find(|x| host::short(x.base) == r && x.kind == self.layer.s.kind && (x.buffer || self.layer.io == Io::Texture3d))
                .ok_or(format!("no kernel {r} for this operator and storage")),
        }
    }
}

/// Shader modules: a directory, single shaders from elsewhere, what was read so far.
pub struct Modules {
    pub dir: PathBuf,
    pub replace: HashMap<String, PathBuf>,
    cache: HashMap<String, Result<Module, String>>,
}
impl Modules {
    pub fn new(dir: &Path) -> Modules {
        Modules { dir: dir.into(), replace: HashMap::new(), cache: HashMap::new() }
    }
    fn read(&mut self, name: &str) {
        if !self.cache.contains_key(name) {
            let p = self.replace.get(name).cloned().unwrap_or_else(|| self.dir.join(format!("{name}.spv")));
            self.cache.insert(name.into(), load(&p));
        }
    }
}

pub fn shipped() -> PathBuf {
    repo_root().join("ref/linear-e21d1ed1c7/build")
}

pub fn run_case(ms: &mut Modules, c: &Case, p: &Plan, threads: usize, numberings: &[Numbering]) -> Answer {
    let quant = p.quant.as_ref().map(|q| q.shader.clone());
    for n in [Some(&p.pack.shader), quant.as_ref(), Some(&p.linear.shader)].into_iter().flatten() {
        ms.read(n);
    }
    let get = |n: &str| ms.cache[n].as_ref().map_err(|e| format!("{n}: {e}"));
    let job = || -> Result<Answer, String> {
        Ok(check(&Job {
            layer: c.layer,
            plan: p,
            pack: get(&p.pack.shader)?,
            quant: quant.as_ref().map(|q| get(q)).transpose()?,
            linear: get(&p.linear.shader)?,
            threads,
            numberings,
        }))
    };
    job().unwrap_or_else(|e| Answer { verdict: Verdict::Unknown(e), rest: None, stats: Default::default() })
}

fn reasons(v: &Verdict, pad: &str) -> String {
    match v {
        Verdict::Accept => String::new(),
        Verdict::Reject(l) => l.iter().map(|x| format!("{pad}[{}] {}\n", x.kind.name(), x.text)).collect(),
        Verdict::Unknown(e) => format!("{pad}{e}\n"),
    }
}

pub fn head(c: &Case, r: &Row) -> String {
    let (l, s) = (&c.layer, &c.layer.s);
    let op = if s.kind == Kind::W4 { "4w".to_string() } else { format!("8da4w {}", l.zp.name()) };
    let f = if c.row.is_some() { " (forced)" } else { "" };
    format!("{} {op} {} M={} N={} K={} g={} {}{f}", c.name, l.io.name(), s.m, s.n, s.k, s.g, host::short(r.base))
}

pub fn report(a: &Answer) -> String {
    let s = &a.stats;
    let q = if s.quant > 0 { format!("{} quantize, ", s.quant) } else { String::new() };
    let sums = if s.sums > 0 { format!(", {} group sums", s.sums) } else { String::new() };
    let mut t = format!(
        "{}  (work groups: {} pack, {q}{} of {} linear; subgroup numberings: {}; {} elements{sums})\n{}",
        a.verdict.word(), s.pack, s.linear, s.groups, s.numberings, s.elements, reasons(&a.verdict, "    ")
    );
    if let Some(r) = &a.rest {
        let _ = write!(t, "    apart from that: {}\n{}", r.word(), reasons(r, "        "));
    }
    t
}

fn plan_text(p: &Plan) -> String {
    let mut t = String::new();
    for r in [Some(&p.pack), p.quant.as_ref(), Some(&p.linear)].into_iter().flatten() {
        let mut c: Vec<_> = r.spec.iter().collect();
        c.sort();
        let c: Vec<String> = c.iter().map(|(i, v)| format!("{i}={v}")).collect();
        let _ = writeln!(t, "    {} constants {} work groups {:?}", r.shader, c.join(","), r.groups);
    }
    t
}

/// Runs the cases; the text, and the number of ACCEPT, REJECT, UNKNOWN and not selected ones.
pub fn run_table(ms: &mut Modules, cs: &[Case], threads: usize, numberings: &[Numbering], print: bool, plan_only: bool) -> (String, [usize; 4]) {
    let (mut text, mut n) = (String::new(), [0usize; 4]);
    for c in cs {
        let l = match c.row() {
            Err(e) => {
                n[3] += 1;
                let s = &c.layer.s;
                format!("{} M={} N={} K={} g={}: not selected by the host: {e}\n", c.name, s.m, s.n, s.k, s.g)
            }
            Ok(r) => {
                let p = host::plan(&c.layer, r);
                if plan_only {
                    format!("{}\n{}", head(c, r), plan_text(&p))
                } else {
                    let a = run_case(ms, c, &p, threads, numberings);
                    if print {
                        eprintln!("{}: {:.2} s, {:.1} M instructions, peak {:.0} MiB", c.name, a.stats.seconds, a.stats.steps as f64 / 1e6, peak_mib());
                    }
                    n[match a.verdict { Verdict::Accept => 0, Verdict::Reject(_) => 1, Verdict::Unknown(_) => 2 }] += 1;
                    format!("{}: {}", head(c, r), report(&a))
                }
            }
        };
        if print {
            print!("{l}");
        }
        text += &l;
    }
    if !plan_only {
        let t = format!("total: {} ACCEPT, {} REJECT, {} UNKNOWN; {} not selected by the host\n", n[0], n[1], n[2], n[3]);
        if print {
            print!("{t}");
        }
        text += &t;
    }
    (text, n)
}

pub fn main(a: &[String]) -> i32 {
    match run(a) {
        Ok(c) => c,
        Err(e) => {
            eprintln!("tv linear: {e}");
            2
        }
    }
}

fn run(a: &[String]) -> Result<i32, String> {
    let (mut opt, mut flags): (Vec<(String, String)>, Vec<String>) = (vec![], vec![]);
    let mut it = a.iter();
    while let Some(k) = it.next() {
        match k.as_str() {
            "--plan" => flags.push(k.clone()),
            "--op" | "--shape" | "--io" | "--zp" | "--row" | "--shapes" | "--only" | "--dir" | "--replace" | "--threads" | "--sgmap" | "--out" => {
                opt.push((k.clone(), it.next().ok_or(format!("{k} needs a value"))?.clone()))
            }
            _ => return Err(format!("unknown argument {k} (see tv/src/linear/cli.rs)")),
        }
    }
    let get = |k: &str| opt.iter().find(|x| x.0 == k).map(|x| x.1.clone());
    let mut ms = Modules::new(&get("--dir").map(PathBuf::from).unwrap_or_else(shipped));
    for (_, v) in opt.iter().filter(|x| x.0 == "--replace") {
        let (n, f) = v.split_once('=').ok_or("--replace SHADER=FILE")?;
        ms.replace.insert(n.into(), f.into());
    }
    let threads = get("--threads").map(|x| x.parse::<usize>().map_err(|e| format!("{x}: {e}"))).transpose()?.unwrap_or(4);
    let numberings = match get("--sgmap") {
        None => Numbering::ALL.to_vec(),
        Some(x) => vec![*Numbering::ALL.iter().find(|n| n.name() == x).ok_or(format!("--sgmap {x}"))?],
    };
    let cs = if let Some(op) = get("--op") {
        let need = |k: &str| get(k).ok_or(format!("{k} is missing"));
        let row = get("--row").map(|r| format!("row={r}")).unwrap_or_default();
        let l = format!("layer {op} {} {} {} {row}", need("--shape")?.replace(',', " "), need("--io")?, get("--zp").unwrap_or("-".into()));
        vec![Case::parse(&l)?]
    } else {
        let f = get("--shapes").map(PathBuf::from).unwrap_or_else(|| repo_root().join("tv/linear/shapes.txt"));
        let mut cs = Case::list(&std::fs::read_to_string(&f).map_err(|e| format!("{}: {e}", f.display()))?)?;
        if let Some(o) = get("--only") {
            for n in o.split(',') {
                if !cs.iter().any(|c| c.name == n) {
                    return Err(format!("no case {n}"));
                }
            }
            cs.retain(|c| o.split(',').any(|n| n == c.name));
        }
        cs
    };
    let (text, n) = run_table(&mut ms, &cs, threads, &numberings, true, flags.iter().any(|f| f == "--plan"));
    if let Some(o) = get("--out") {
        std::fs::write(&o, &text).map_err(|e| format!("{o}: {e}"))?;
    }
    Ok(if n[1] > 0 { 1 } else if n[2] > 0 { 3 } else { 0 })
}

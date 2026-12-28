//! Which modules `tv attn` runs and with which parameters: `tv/attn_variants.txt` (format there),
//! or the same line on the command line.
use std::collections::HashMap;
use std::path::Path;

use super::exec::R;
use super::iface::Rules;
use crate::check::repo_root;
use crate::spirv::{sha256, Module};

#[derive(Clone, Copy, Debug, PartialEq)]
pub enum SpecVal {
    LocalX,
    LocalY,
    LocalZ,
    Scale,
    QRowStride,
    Capacity,
    Raw(u32),
}

#[derive(Clone, Debug)]
pub struct Variant {
    pub name: String,
    pub head_dim: usize,
    pub tile_m: usize,
    pub tile_n: usize,
    pub subgroup: u32,
    /// Work group size of the host.
    pub local: [u32; 3],
    pub rules: Rules,
    pub spec: Vec<(u32, SpecVal)>,
}

impl Variant {
    /// Rows and columns of a tile.
    pub fn tile(&self) -> (usize, usize) {
        (self.tile_m, self.tile_n)
    }
}

#[derive(Clone, Debug)]
pub struct Pack {
    pub local: [u32; 3],
    pub context_align: usize,
    pub spec: Vec<(u32, SpecVal)>,
}

pub struct Modules {
    pub pack: Module,
    pub pack_cfg: Pack,
    pub variants: Vec<Variant>,
    pub prefill: HashMap<String, Module>,
    /// Name and sha256 of what was loaded.
    pub sources: String,
}

fn module(name: &str, path: &Path, sha: Option<&str>, sources: &mut String) -> R<Module> {
    let bytes = std::fs::read(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let h = sha256(&bytes);
    if sha.is_some_and(|s| s != h) {
        return Err(format!("{}: sha256 {h}, expected {}", path.display(), sha.unwrap()));
    }
    *sources += &format!("{name} {h}{}\n", if sha.is_some() { "" } else { " (hash not checked)" });
    Module::parse(&bytes).map_err(|e| format!("UNKNOWN {name}: {e}"))
}

fn parse_spec(s: &str) -> R<Vec<(u32, SpecVal)>> {
    s.split(',')
        .map(|x| {
            let (id, v) = x.split_once(':').ok_or_else(|| format!("spec entry {x}"))?;
            let v = match v {
                "local_x" => SpecVal::LocalX,
                "local_y" => SpecVal::LocalY,
                "local_z" => SpecVal::LocalZ,
                "scale" => SpecVal::Scale,
                "q_row_stride" => SpecVal::QRowStride,
                "context_capacity" => SpecVal::Capacity,
                n => SpecVal::Raw(n.parse().map_err(|_| format!("spec value {n}"))?),
            };
            Ok((id.parse().map_err(|_| format!("spec id {id}"))?, v))
        })
        .collect()
}

/// Files that replace the configured ones, without a hash check: by variant name, or "pack".
pub type Replace<'a> = HashMap<&'a str, &'a str>;

impl Modules {
    /// `only`: load just these prefill variants.
    pub fn load(text: &str, replace: &Replace, only: Option<&[&str]>) -> R<Modules> {
        let (mut pack, mut variants, mut prefill, mut sources) = (None, Vec::new(), HashMap::new(), String::new());
        for l in text.lines().map(|l| l.split('#').next().unwrap().trim()).filter(|l| !l.is_empty()) {
            let mut w: Vec<&str> = l.split_whitespace().collect();
            let kind = w.remove(0);
            let name = if kind == "prefill" && !w.is_empty() { w.remove(0) } else { kind };
            let kv: HashMap<&str, &str> = w.iter().map(|x| x.split_once('=').ok_or(format!("{name}: {x} is not key=value"))).collect::<R<_>>()?;
            let get = |k: &str| kv.get(k).copied().ok_or(format!("{name}: {k}= is missing"));
            let num = |k: &str| get(k)?.parse::<usize>().map_err(|e| format!("{name}: {k}: {e}")).and_then(|x| if x == 0 { Err(format!("{name}: {k} is 0")) } else { Ok(x) });
            if kind == "prefill" && only.is_some_and(|o| !o.contains(&name)) {
                continue;
            }
            let path = |p: &str| repo_root().join(p);
            let m = match replace.get(name) {
                Some(p) => module(name, &std::env::current_dir().map_err(|e| e.to_string())?.join(p), None, &mut sources)?,
                None => module(name, &path(get("spv")?), kv.get("sha256").copied(), &mut sources)?,
            };
            match kind {
                "pack" => {
                    let l: Vec<u32> = get("local")?.split('x').map(|x| x.parse().map_err(|_| format!("local size {x}"))).collect::<R<_>>()?;
                    let local = <[u32; 3]>::try_from(l).map_err(|_| "local=XxYxZ")?;
                    pack = Some((m, Pack { local, context_align: num("context_align")?, spec: parse_spec(get("spec")?)? }));
                }
                "prefill" => {
                    let subgroup = num("subgroup")? as u32;
                    variants.push(Variant {
                        name: name.into(), head_dim: num("head_dim")?, tile_m: num("tile_m")?, tile_n: num("tile_n")?,
                        subgroup, local: [subgroup, 1, 1], rules: Rules::HOST, spec: parse_spec(get("spec")?)?,
                    });
                    prefill.insert(name.to_string(), m);
                }
                k => return Err(format!("unknown kind of module {k}")),
            }
        }
        let (pack, pack_cfg) = pack.ok_or("no pack module")?;
        Ok(Modules { pack, pack_cfg, variants, prefill, sources })
    }
}

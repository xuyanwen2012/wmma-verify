//! `tv events --kernel NAME[,..] --shapes FILE --only NAME[,..] [--model vAmd]`: item 7's event
//! comparison applied to a module of `tv/variants/kernels.txt`, to show what it says about a
//! shader whose structure is not the model's. Not part of `tv spec` (this one runs Lean).

use std::path::Path;
use std::rc::Rc;

use crate::check::{Lean, PACK_LOCAL};
use crate::compare::{compare, BarrierMap};
use crate::kernel::{run_conv, run_pack, Packed};
use crate::spec::cli::load;
use crate::spec::Kernel;

pub fn run(dir: &Path, k: &Kernel, c: &crate::check::Case, lean: &Lean, model: &str) -> String {
    let head = format!("{} {} against the model of {model}: ", k.name, c.name);
    let mut c = c.clone();
    c.variant = model.into();
    let go = || -> Result<String, String> {
        let (conv, pack) = (load(&dir.join(&k.conv))?, load(&dir.join(&k.pack))?);
        let meta = lean.meta(&c)?;
        let x1 = meta.n4.div_ceil(PACK_LOCAL[0] as u64) * PACK_LOCAL[0] as u64;
        let y1 = meta.p.div_ceil(PACK_LOCAL[1] as u64) * PACK_LOCAL[1] as u64;
        let p = run_pack(&pack, &c.shape, meta.p as u32, 0, x1 as u32, y1 as u32, PACK_LOCAL)?;
        let d = compare(&p.events, &lean.pack(&c, 0, x1)?);
        let mut t = format!("pack: {}", if d.ok() { "match".to_string() } else { format!("MISMATCH ({} events only in the shader, {} only in the model)", d.only_spv.len(), d.only_lean.len()) });
        let mut packed = Packed::new();
        packed.extend(p.packed);
        let grid = [meta.grid[0] as u32, meta.grid[1] as u32, meta.grid[2] as u32];
        let r = match run_conv(&conv, &c.shape, &c.epi, k.wg, k.sg, [0, 0, 0], grid, Rc::new(packed), meta.p * meta.n4 * 4) {
            Ok(r) => r,
            Err(e) => return Ok(format!("{t}; conv: CANNOT HANDLE: {}", e.chars().take(60).collect::<String>())),
        };
        let l = lean.conv(&c, [0, 0, 0])?;
        let mut bm = BarrierMap::default();
        bm.learn(&r.events, &l);
        let d = compare(&bm.rename(&r.events), &l);
        t += &format!(
            "; conv, work group (0,0,0): {} ({} events only in the shader, {} only in the model, {} diagnostics)",
            if d.ok() && r.diags.is_empty() && bm.check().is_ok() { "match" } else { "MISMATCH" },
            d.only_spv.len(), d.only_lean.len(), r.diags.len()
        );
        for (n, l) in [("shader", d.only_spv.first()), ("model", d.only_lean.first())] {
            if let Some(l) = l {
                t += &format!("\n    only in the {n}: {l}");
            }
        }
        Ok(t)
    };
    head + &go().unwrap_or_else(|e| format!("CANNOT HANDLE: {e}")) + "\n"
}

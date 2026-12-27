//! Item 9: create, without dispatching, the pipelines whose ISA the translation validation of
//! `isa/` checks, exactly as `run_conv` (kernel.rs) creates them for item 4, which follows
//! Conv2dWmma.cpp: same descriptor set layout (D:343-350), 28 bytes of push constants
//! (D:314-320, D:353-355), specialization constants ids 0..2 = local size (wg_size, 1, 1), ids
//! 3..12 = has_activation, activation_op, has_residual, has_scale, residual_op, in_channels,
//! kernel_h, kernel_w, dilation_h, dilation_w (D:322-333), required subgroup size 32 from the
//! generated GLSL's `// REQUIRED_SUBGROUP_SIZE` line, with REQUIRE_FULL_SUBGROUPS (wg 64).
//!
//! Run with `RADV_DEBUG=shaders`: the driver prints the shaders on stderr when a pipeline is
//! created. Before and after each pipeline this command prints a marker line on stderr
//! (`@@ISA9 BEGIN <case> ...` / `@@ISA9 END <case>`), so that `isa/tools/extract.py` can cut the
//! dump into one disassembly per case. Mesa writes to stderr unbuffered, and so does `eprintln!`.
//!
//! Cases: the weight-pack shader with local size (8, 8, 1) (item 4's harness; Conv2dWmma.cpp
//! leaves the pack's local size to ExecuTorch's `create_lwg`, outside `ref/`) and (8, 4, 1)
//! (item 7's `tv`, `PACK_LOCAL`); every vAmd / vAmdU case of `--shapes` (tv/shapes.txt); every
//! 780M case of item 4's `kmatch_cases(true)`, named `k00` .. `k55` in that order.

use crate::conv::{AMD, AMDU, Var};
use crate::cases::kmatch_cases;
use crate::kernel::{load_spv, Gpu};
use crate::say;
use anyhow::{bail, Result};
use ash::vk;
use std::path::Path;

/// One pipeline to create: case name, SPIR-V file, specialization constants (ids 0..), and
/// whether it is the conv kernel (descriptor layout of D:343-350) or the pack shader.
pub struct Pipe { pub name: String, pub file: String, pub spec: Vec<u32>, pub conv: bool }

/// The vAmd / vAmdU lines of tv/shapes.txt (format in that file's header).
pub fn tv_pipes(text: &str) -> Result<Vec<Pipe>> {
    let mut v = vec![];
    for raw in text.lines() {
        let line = raw.split('#').next().unwrap();
        let t: Vec<&str> = line.split_whitespace().collect();
        if t.is_empty() { continue; }
        if t.len() < 22 { bail!("shape line with {} fields: {raw}", t.len()); }
        let var: Var = match t[1] { "vAmd" => AMD, "vAmdU" => AMDU, _ => continue };
        let n: Vec<u32> = t[2..22].iter().map(|x| x.parse::<u32>()).collect::<Result<_, _>>()?;
        // n[0..14]: inW inH C_in W_out H_out C_out K_h K_w stride_w stride_h pad_w pad_h dil_w dil_h;
        // n[14] maxY; n[15..20]: has_activation activation_op has_residual has_scale residual_op
        let spec = vec![var.wg_size(), 1, 1, n[15], n[16], n[17], n[18], n[19], n[2], n[6], n[7], n[13], n[12]];
        v.push(Pipe { name: t[0].to_string(), file: var.spv(), spec, conv: true });
    }
    Ok(v)
}

/// Item 4's 780M kmatch cases, with the spec constants `run_conv` passes (kernel.rs).
pub fn kmatch_pipes() -> Vec<Pipe> {
    kmatch_cases(true).iter().enumerate().map(|(i, kc)| {
        let s = &kc.s;
        let spec = vec![kc.v.wg_size(), 1, 1, 0, 0, 0, 0, 0, s.cin as u32, s.kh as u32, s.kw as u32, s.dil.0 as u32, s.dil.1 as u32];
        Pipe { name: format!("k{i:02}"), file: kc.v.spv(), spec, conv: true }
    }).collect()
}

pub fn isadump(g: &Gpu, refdir: &Path, shapes: &Path) -> Result<()> {
    let mut pipes = vec![
        Pipe { name: "pack-8x8".into(), file: "pack_conv2d_wmma_weight_half.spv".into(), spec: vec![8, 8, 1], conv: false },
        Pipe { name: "pack-8x4".into(), file: "pack_conv2d_wmma_weight_half.spv".into(), spec: vec![8, 4, 1], conv: false },
    ];
    pipes.extend(tv_pipes(&std::fs::read_to_string(shapes)?)?);
    pipes.extend(kmatch_pipes());
    say!("# isadump: {} pipelines (create only, no dispatch); shapes {}", pipes.len(), shapes.display());
    use vk::DescriptorType as T;
    let ctypes = [T::STORAGE_IMAGE, T::COMBINED_IMAGE_SAMPLER, T::STORAGE_BUFFER, T::COMBINED_IMAGE_SAMPLER, T::COMBINED_IMAGE_SAMPLER,
        T::COMBINED_IMAGE_SAMPLER, T::UNIFORM_BUFFER, T::UNIFORM_BUFFER];
    let ptypes = [T::STORAGE_BUFFER, T::STORAGE_BUFFER];
    for p in &pipes {
        let spv = load_spv(refdir, &p.file)?;
        let (binds, push, req): (&[T], u32, u32) = if p.conv { (&ctypes, 28, spv.req_sg) } else { (&ptypes, 32, 0) };
        let line = format!("{} {} sha256 {} spec {:?} push {} req_sg {} full_subgroups {}", p.name, p.file, spv.sha, p.spec, push, req,
            req > 0 && p.spec[0] % req == 0);
        say!("{line}");
        eprintln!("@@ISA9 BEGIN {line}");
        let t0 = std::time::Instant::now();
        let (pl, lay, dsl) = g.pipeline(&spv, binds, push, &p.spec, req, p.spec[0])?;
        eprintln!("@@ISA9 END {} ({:.1} ms)", p.name, t0.elapsed().as_secs_f64() * 1e3);
        unsafe {
            let d = g.d();
            d.destroy_pipeline(pl, None);
            d.destroy_pipeline_layout(lay, None);
            d.destroy_descriptor_set_layout(dsl, None);
        }
    }
    Ok(())
}

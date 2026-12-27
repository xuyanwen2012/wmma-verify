//! Item 4 harness: the shipped, unmodified SPIR-V of `ref/a6ac00794b/build/` (sha256 checked
//! against its README before use) run the way `Conv2dWmma.cpp` sets it up.
//!
//! Host setup, with the lines it follows (D = ref/a6ac00794b/Conv2dWmma.cpp; ET = ExecuTorch at
//! the same commit a6ac00794b, outside `ref/`, read from the PR checkout and not frozen here):
//! - prepack (D:229-264): pack_conv2d_wmma_weight_half over a global grid (N4, packed_k4, 1),
//!   push constants dims0 = (C_out, C_in, K_h, K_w), dims1 = (packed_k4, 0, 0, 0) (D:245-262);
//!   source = the serialized fp16 weight [C_out][C_in][K_h][K_w]; output = packed_k4 x N4 x 16
//!   fp16 (D:236-237). Local size: (8, 8, 1) here; ET's `create_lwg` picks its own, which only
//!   changes which invocations exist, not what the pack writes (P:66 returns out of range).
//! - bias (D:299-305, ET Convolution.cpp `prepack_biases`): a width-packed texture2D of
//!   align_up(C_out, 8) channels, i.e. align_up(C_out, 8) / 4 rgba16f texels; zeros without a bias.
//! - no activation, residual or scale: spec constants has_activation = false,
//!   activation_op = kClamp (0), has_residual = false, has_scale = false, residual_op = kAdd (0)
//!   (D:323, ET Conv2d.cpp `append_conv2d_epilogue_spec_vars`); the residual binding gets the
//!   input and the scale binding the packed bias (D:306-309, ET Conv2d.cpp `Conv2dEpilogueArgs`);
//!   push constants after stride/padding: activation_a = 0, activation_b = 0,
//!   residual_alpha = 1 (D:319-320, ET Conv2d.h defaults, rounded to half).
//! - spec constants 3..12 in D:322-333 order (5 epilogue values, in_channels, kernel_h,
//!   kernel_w, dilation_h, dilation_w), after the local size (wg_size, 1, 1) as ids 0..2 (ET
//!   Context.cpp `get_descriptor_set`; D:176-187).
//! - push constants: ivec4 (stride_h, stride_w, padding_h, padding_w) then the three epilogue
//!   floats, packed from offset 0 (D:314-318, D:353-355).
//! - UBOs: sizes of input and output, WHCN int32 (D:352; ET `sizes_ubo`).
//! - bindings (D:343-350 and the generated layout B:85-128): 0 output image3D rgba16f, 1 input
//!   sampler3D, 2 packed weight buffer, 3 bias sampler2D, 4 residual sampler3D, 5 scale sampler2D,
//!   6 in_sizes UBO, 7 out_sizes UBO.
//! - required subgroup size from the `// REQUIRED_SUBGROUP_SIZE` line of the generated GLSL
//!   (32 / 16), chained as VkPipelineShaderStageRequiredSubgroupSizeCreateInfo, with
//!   REQUIRE_FULL_SUBGROUPS since wg_size % subgroup == 0 (ET Pipeline.cpp `full_subgroups_flag`).
//! - dispatch (D:156-174, F:192-207): vkCmdDispatch(wg_count) with wg_count =
//!   conv2d_wmma_wg_count(variant, C_out, M, maxComputeWorkGroupCount[1]), local (wg_size, 1, 1).
//! - images rgba16f (R16G16B16A16_SFLOAT), input/output 3D (W, H, C4) channels-packed, texel
//!   (x, y, c4) = channels 4 c4 .. 4 c4 + 3, zero past C_in (D:89-94).
use crate::conv::*;
use crate::model::*;
use crate::sha256::{hex, sha256};
use crate::vk::{Ctx, VAL_ERRORS, VAL_WARNINGS};
use crate::{fitted, say, set_log, Opts};
use anyhow::{anyhow, bail, Result};
use ash::vk;
use std::ffi::CString;
use std::path::Path;
use std::sync::atomic::Ordering;

pub struct Spv { pub file: String, pub words: Vec<u32>, pub sha: String, pub req_sg: u32 }

/// Load `file` from `dir` and check its sha256 against the table in `dir/README.md`.
pub fn load_spv(dir: &Path, file: &str) -> Result<Spv> {
    let readme = std::fs::read_to_string(dir.join("README.md"))?;
    let want = readme.lines().find_map(|l| {
        let c: Vec<&str> = l.split('|').map(|x| x.trim()).collect();
        (c.len() >= 3 && c[1] == file).then(|| c[2].to_string())
    }).ok_or_else(|| anyhow!("{file}: no sha256 in {}/README.md", dir.display()))?;
    let bytes = std::fs::read(dir.join(file))?;
    let got = hex(&sha256(&bytes));
    if got != want { bail!("{file}: sha256 {got} != README {want}"); }
    if bytes.len() % 4 != 0 { bail!("{file}: not a SPIR-V word stream"); }
    let words = bytes.chunks(4).map(|c| u32::from_le_bytes([c[0], c[1], c[2], c[3]])).collect();
    // the generator's REQUIRED_SUBGROUP_SIZE line of the generated GLSL next to it
    let glsl = dir.join(file.replace(".spv", ".glsl"));
    let req_sg = std::fs::read_to_string(&glsl).ok().and_then(|g| g.lines().next().and_then(|l| l.strip_prefix("// REQUIRED_SUBGROUP_SIZE = ").map(|x| x.trim().parse().unwrap()))).unwrap_or(0);
    Ok(Spv { file: file.to_string(), words, sha: got, req_sg })
}

struct Buf { b: vk::Buffer, mem: vk::DeviceMemory, ptr: *mut u8, size: usize }
struct Img { i: vk::Image, mem: vk::DeviceMemory, view: vk::ImageView, ext: vk::Extent3D }

pub struct Gpu<'a> {
    pub ctx: &'a Ctx, pub limits: vk::PhysicalDeviceLimits,
    pub(crate) pack: Spv, pub(crate) sampler: vk::Sampler,
}

fn memtype(g: &Gpu, bits: u32, want: &[vk::MemoryPropertyFlags]) -> Result<u32> {
    let mp = &g.ctx.dev.as_ref().unwrap().memprops;
    for w in want {
        if let Some(i) = (0..mp.memory_type_count).find(|&i| bits & (1 << i) != 0 && mp.memory_types[i as usize].property_flags.contains(*w)) { return Ok(i); }
    }
    Err(anyhow!("no memory type"))
}

impl<'a> Gpu<'a> {
    pub fn new(ctx: &'a Ctx, idx: usize, refdir: &Path) -> Result<Gpu<'a>> {
        let limits = unsafe { ctx.instance.get_physical_device_properties(ctx.devs[idx].pd) }.limits;
        let pack = load_spv(refdir, "pack_conv2d_wmma_weight_half.spv")?;
        let d = &ctx.dev.as_ref().unwrap().device;
        let sampler = unsafe { d.create_sampler(&vk::SamplerCreateInfo::default().mag_filter(vk::Filter::NEAREST).min_filter(vk::Filter::NEAREST)
            .mipmap_mode(vk::SamplerMipmapMode::NEAREST).address_mode_u(vk::SamplerAddressMode::CLAMP_TO_BORDER)
            .address_mode_v(vk::SamplerAddressMode::CLAMP_TO_BORDER).address_mode_w(vk::SamplerAddressMode::CLAMP_TO_BORDER)
            .border_color(vk::BorderColor::FLOAT_TRANSPARENT_BLACK).max_lod(vk::LOD_CLAMP_NONE), None)? };
        Ok(Gpu { ctx, limits, pack, sampler })
    }
    pub(crate) fn d(&self) -> &ash::Device { &self.ctx.dev.as_ref().unwrap().device }
    fn buf(&self, size: usize, usage: vk::BufferUsageFlags) -> Result<Buf> {
        let size = size.max(16);
        unsafe {
            let d = self.d();
            let b = d.create_buffer(&vk::BufferCreateInfo::default().size(size as u64).usage(usage), None)?;
            let req = d.get_buffer_memory_requirements(b);
            let hv = vk::MemoryPropertyFlags::HOST_VISIBLE | vk::MemoryPropertyFlags::HOST_COHERENT;
            let ti = memtype(self, req.memory_type_bits, &[hv | vk::MemoryPropertyFlags::DEVICE_LOCAL, hv])?;
            let mem = d.allocate_memory(&vk::MemoryAllocateInfo::default().allocation_size(req.size).memory_type_index(ti), None)?;
            d.bind_buffer_memory(b, mem, 0)?;
            let ptr = d.map_memory(mem, 0, vk::WHOLE_SIZE, vk::MemoryMapFlags::empty())? as *mut u8;
            std::ptr::write_bytes(ptr, 0, size);
            Ok(Buf { b, mem, ptr, size })
        }
    }
    fn free_buf(&self, b: Buf) { unsafe { let d = self.d(); d.unmap_memory(b.mem); d.destroy_buffer(b.b, None); d.free_memory(b.mem, None); } }
    fn img(&self, ty: vk::ImageType, ext: vk::Extent3D, usage: vk::ImageUsageFlags) -> Result<Img> {
        unsafe {
            let d = self.d();
            let i = d.create_image(&vk::ImageCreateInfo::default().image_type(ty).format(vk::Format::R16G16B16A16_SFLOAT).extent(ext)
                .mip_levels(1).array_layers(1).samples(vk::SampleCountFlags::TYPE_1).tiling(vk::ImageTiling::OPTIMAL)
                .usage(usage | vk::ImageUsageFlags::TRANSFER_DST | vk::ImageUsageFlags::TRANSFER_SRC).initial_layout(vk::ImageLayout::UNDEFINED), None)?;
            let req = d.get_image_memory_requirements(i);
            let ti = memtype(self, req.memory_type_bits, &[vk::MemoryPropertyFlags::DEVICE_LOCAL, vk::MemoryPropertyFlags::empty()])?;
            let mem = d.allocate_memory(&vk::MemoryAllocateInfo::default().allocation_size(req.size).memory_type_index(ti), None)?;
            d.bind_image_memory(i, mem, 0)?;
            let vt = if ty == vk::ImageType::TYPE_3D { vk::ImageViewType::TYPE_3D } else { vk::ImageViewType::TYPE_2D };
            let view = d.create_image_view(&vk::ImageViewCreateInfo::default().image(i).view_type(vt).format(vk::Format::R16G16B16A16_SFLOAT)
                .subresource_range(vk::ImageSubresourceRange::default().aspect_mask(vk::ImageAspectFlags::COLOR).level_count(1).layer_count(1)), None)?;
            Ok(Img { i, mem, view, ext })
        }
    }
    fn free_img(&self, m: Img) { unsafe { let d = self.d(); d.destroy_image_view(m.view, None); d.destroy_image(m.i, None); d.free_memory(m.mem, None); } }

    pub(crate) fn pipeline(&self, spv: &Spv, binds: &[vk::DescriptorType], push: u32, spec: &[u32], req_sg: u32, wg_x: u32)
        -> Result<(vk::Pipeline, vk::PipelineLayout, vk::DescriptorSetLayout)> {
        unsafe {
            let d = self.d();
            let b: Vec<_> = binds.iter().enumerate().map(|(i, t)| vk::DescriptorSetLayoutBinding::default().binding(i as u32).descriptor_type(*t)
                .descriptor_count(1).stage_flags(vk::ShaderStageFlags::COMPUTE)).collect();
            let dsl = d.create_descriptor_set_layout(&vk::DescriptorSetLayoutCreateInfo::default().bindings(&b), None)?;
            let ranges = [vk::PushConstantRange::default().stage_flags(vk::ShaderStageFlags::COMPUTE).offset(0).size(push)];
            let sets = [dsl];
            let pl = d.create_pipeline_layout(&vk::PipelineLayoutCreateInfo::default().set_layouts(&sets).push_constant_ranges(&ranges), None)?;
            let sm = d.create_shader_module(&vk::ShaderModuleCreateInfo::default().code(&spv.words), None)?;
            let entries: Vec<_> = (0..spec.len() as u32).map(|i| vk::SpecializationMapEntry::default().constant_id(i).offset(4 * i).size(4)).collect();
            let data: Vec<u8> = spec.iter().flat_map(|x| x.to_le_bytes()).collect();
            let si = vk::SpecializationInfo::default().map_entries(&entries).data(&data);
            let name = CString::new("main")?;
            let mut rs = vk::PipelineShaderStageRequiredSubgroupSizeCreateInfo::default().required_subgroup_size(req_sg);
            let mut stage = vk::PipelineShaderStageCreateInfo::default().stage(vk::ShaderStageFlags::COMPUTE).module(sm).name(&name).specialization_info(&si);
            if req_sg > 0 {
                stage = stage.push_next(&mut rs);
                if wg_x % req_sg == 0 { stage = stage.flags(vk::PipelineShaderStageCreateFlags::REQUIRE_FULL_SUBGROUPS); }
            }
            let ci = vk::ComputePipelineCreateInfo::default().stage(stage).layout(pl);
            let r = d.create_compute_pipelines(vk::PipelineCache::null(), &[ci], None);
            d.destroy_shader_module(sm, None);
            let p = r.map_err(|e| anyhow!("pipeline {}: {:?}", spv.file, e.1))?[0];
            Ok((p, pl, dsl))
        }
    }
}

fn layout_barrier(d: &ash::Device, cb: vk::CommandBuffer, img: &Img, from: vk::ImageLayout, to: vk::ImageLayout,
    sa: vk::AccessFlags, da: vk::AccessFlags, ss: vk::PipelineStageFlags, ds: vk::PipelineStageFlags) {
    let b = vk::ImageMemoryBarrier::default().image(img.i).old_layout(from).new_layout(to).src_access_mask(sa).dst_access_mask(da)
        .src_queue_family_index(vk::QUEUE_FAMILY_IGNORED).dst_queue_family_index(vk::QUEUE_FAMILY_IGNORED)
        .subresource_range(vk::ImageSubresourceRange::default().aspect_mask(vk::ImageAspectFlags::COLOR).level_count(1).layer_count(1));
    unsafe { d.cmd_pipeline_barrier(cb, ss, ds, vk::DependencyFlags::empty(), &[], &[], &[b]) };
}

/// What one kernel run used (printed with each result).
pub struct RunInfo { pub wg_count: [u32; 3], pub wg_size: u32, pub req_sg: u32, pub packed_k4: usize, pub spec: Vec<u32>, pub push: Vec<u32>, pub ms: f64 }

/// Prepack the weight, run the conv2d kernel once, read the whole output image back:
/// out[((n4 * H_out + y) * W_out + x) * 4 + j] = channel 4 n4 + j of pixel (x, y).
pub fn run_conv(g: &Gpu, conv: &Spv, v: &Var, s: &Shape, dat: &Data) -> Result<(Vec<u16>, RunInfo)> {
    let dev = g.ctx.dev.as_ref().unwrap();
    let d = g.d();
    let (n4, c4, pk4) = (s.n4(), s.c4(), s.packed_k4(v));
    let (wo, ho) = (s.w_out(), s.h_out());
    let su = vk::BufferUsageFlags::STORAGE_BUFFER | vk::BufferUsageFlags::TRANSFER_SRC | vk::BufferUsageFlags::TRANSFER_DST;
    // pack inputs and outputs (D:229-264)
    let wsrc = g.buf(dat.wt.len() * 2, su)?;
    unsafe { std::ptr::copy_nonoverlapping(dat.wt.as_ptr() as *const u8, wsrc.ptr, dat.wt.len() * 2); }
    let wpk = g.buf(pk4 * n4 * 16 * 2, su)?;
    unsafe { std::ptr::write_bytes(wpk.ptr, 0xA5, wpk.size); } // every element is written by the pack (Weights.lean D1)
    // images and their staging buffers
    let tu = vk::BufferUsageFlags::TRANSFER_SRC | vk::BufferUsageFlags::TRANSFER_DST;
    let in_ext = vk::Extent3D { width: s.w as u32, height: s.h as u32, depth: c4 as u32 };
    let mut inp = vec![0u16; s.w * s.h * c4 * 4];
    for c in 0..s.cin { for y in 0..s.h { for x in 0..s.w { inp[((c / 4 * s.h + y) * s.w + x) * 4 + c % 4] = dat.inp_at(s, c, y, x); } } }
    let in_st = g.buf(inp.len() * 2, tu)?;
    unsafe { std::ptr::copy_nonoverlapping(inp.as_ptr() as *const u8, in_st.ptr, inp.len() * 2); }
    let bias_texels = s.cout.div_ceil(8) * 2; // align_up(C_out, 8) / 4
    let mut bias = vec![0u16; bias_texels * 4];
    for n in 0..s.cout { bias[n] = dat.bias_at(n); }
    let b_st = g.buf(bias.len() * 2, tu)?;
    unsafe { std::ptr::copy_nonoverlapping(bias.as_ptr() as *const u8, b_st.ptr, bias.len() * 2); }
    let out_ext = vk::Extent3D { width: wo as u32, height: ho as u32, depth: n4 as u32 };
    let out_n = wo * ho * n4 * 4;
    let o_st = g.buf(out_n * 2, tu)?;
    // sentinel: a NaN payload no fp16 result of the kernel has (round_to_f16 passes NaN only from NaN)
    let sentinel = 0x7d5au16;
    unsafe { for i in 0..out_n { *(o_st.ptr as *mut u16).add(i) = sentinel; } }
    let i_in = g.img(vk::ImageType::TYPE_3D, in_ext, vk::ImageUsageFlags::SAMPLED)?;
    let i_bias = g.img(vk::ImageType::TYPE_2D, vk::Extent3D { width: bias_texels as u32, height: 1, depth: 1 }, vk::ImageUsageFlags::SAMPLED)?;
    let i_out = g.img(vk::ImageType::TYPE_3D, out_ext, vk::ImageUsageFlags::STORAGE)?;
    let ubo = |x: [i32; 4]| -> Result<Buf> { let b = g.buf(16, vk::BufferUsageFlags::UNIFORM_BUFFER)?; unsafe { std::ptr::copy_nonoverlapping(x.as_ptr() as *const u8, b.ptr, 16); } Ok(b) };
    let u_in = ubo([s.w as i32, s.h as i32, s.cin as i32, 1])?;
    let u_out = ubo([wo as i32, ho as i32, s.cout as i32, 1])?;

    // pipelines
    let (lx, ly) = (8u32, 8u32);
    let (pp, ppl, pdsl) = g.pipeline(&g.pack, &[vk::DescriptorType::STORAGE_BUFFER, vk::DescriptorType::STORAGE_BUFFER], 32, &[lx, ly, 1], 0, lx)?;
    let wgs = v.wg_size();
    if conv.req_sg != v.sg { bail!("{}: REQUIRED_SUBGROUP_SIZE {} but the variant row says {}", conv.file, conv.req_sg, v.sg); }
    let spec: Vec<u32> = vec![wgs, 1, 1, 0, 0, 0, 0, 0, s.cin as u32, s.kh as u32, s.kw as u32, s.dil.0 as u32, s.dil.1 as u32];
    use vk::DescriptorType as T;
    let ctypes = [T::STORAGE_IMAGE, T::COMBINED_IMAGE_SAMPLER, T::STORAGE_BUFFER, T::COMBINED_IMAGE_SAMPLER, T::COMBINED_IMAGE_SAMPLER,
        T::COMBINED_IMAGE_SAMPLER, T::UNIFORM_BUFFER, T::UNIFORM_BUFFER];
    let (cp, cpl, cdsl) = g.pipeline(conv, &ctypes, 28, &spec, conv.req_sg, wgs)?;
    let one = 1.0f32.to_bits();
    let push: Vec<u32> = vec![s.stride.0 as u32, s.stride.1 as u32, s.pad.0 as u32, s.pad.1 as u32, 0, 0, one];
    let wc = wg_count(v, s.cout, s.m(), g.limits.max_compute_work_group_count[1]);
    let info = RunInfo { wg_count: wc, wg_size: wgs, req_sg: conv.req_sg, packed_k4: pk4, spec: spec.clone(), push: push.clone(), ms: 0.0 };

    unsafe {
        let pool = d.create_descriptor_pool(&vk::DescriptorPoolCreateInfo::default().max_sets(2).pool_sizes(&[
            vk::DescriptorPoolSize::default().ty(T::STORAGE_BUFFER).descriptor_count(3),
            vk::DescriptorPoolSize::default().ty(T::STORAGE_IMAGE).descriptor_count(1),
            vk::DescriptorPoolSize::default().ty(T::COMBINED_IMAGE_SAMPLER).descriptor_count(4),
            vk::DescriptorPoolSize::default().ty(T::UNIFORM_BUFFER).descriptor_count(2)]), None)?;
        let sl = [pdsl, cdsl];
        let sets = d.allocate_descriptor_sets(&vk::DescriptorSetAllocateInfo::default().descriptor_pool(pool).set_layouts(&sl))?;
        let (pset, cset) = (sets[0], sets[1]);
        let bi = |b: &Buf| [vk::DescriptorBufferInfo::default().buffer(b.b).range(vk::WHOLE_SIZE)];
        let ii = |m: &Img, l: vk::ImageLayout| [vk::DescriptorImageInfo::default().image_view(m.view).image_layout(l).sampler(g.sampler)];
        let (pb0, pb1) = (bi(&wpk), bi(&wsrc));
        let ro = vk::ImageLayout::SHADER_READ_ONLY_OPTIMAL;
        let (o0, i1, b2, b3, i4, b5, u6, u7) = (ii(&i_out, vk::ImageLayout::GENERAL), ii(&i_in, ro), bi(&wpk), ii(&i_bias, ro), ii(&i_in, ro), ii(&i_bias, ro), bi(&u_in), bi(&u_out));
        let w = |set, b: u32, t| vk::WriteDescriptorSet::default().dst_set(set).dst_binding(b).descriptor_type(t);
        d.update_descriptor_sets(&[
            w(pset, 0, T::STORAGE_BUFFER).buffer_info(&pb0), w(pset, 1, T::STORAGE_BUFFER).buffer_info(&pb1),
            w(cset, 0, T::STORAGE_IMAGE).image_info(&o0), w(cset, 1, T::COMBINED_IMAGE_SAMPLER).image_info(&i1),
            w(cset, 2, T::STORAGE_BUFFER).buffer_info(&b2), w(cset, 3, T::COMBINED_IMAGE_SAMPLER).image_info(&b3),
            w(cset, 4, T::COMBINED_IMAGE_SAMPLER).image_info(&i4), w(cset, 5, T::COMBINED_IMAGE_SAMPLER).image_info(&b5),
            w(cset, 6, T::UNIFORM_BUFFER).buffer_info(&u6), w(cset, 7, T::UNIFORM_BUFFER).buffer_info(&u7)], &[]);

        let cb = d.allocate_command_buffers(&vk::CommandBufferAllocateInfo::default().command_pool(dev.pool).command_buffer_count(1))?[0];
        d.begin_command_buffer(cb, &vk::CommandBufferBeginInfo::default().flags(vk::CommandBufferUsageFlags::ONE_TIME_SUBMIT))?;
        let (top, xfer, cs, host) = (vk::PipelineStageFlags::TOP_OF_PIPE, vk::PipelineStageFlags::TRANSFER, vk::PipelineStageFlags::COMPUTE_SHADER, vk::PipelineStageFlags::HOST);
        let (none, tw, tr, sr, sw) = (vk::AccessFlags::empty(), vk::AccessFlags::TRANSFER_WRITE, vk::AccessFlags::TRANSFER_READ, vk::AccessFlags::SHADER_READ, vk::AccessFlags::SHADER_WRITE);
        let td = vk::ImageLayout::TRANSFER_DST_OPTIMAL;
        let copy = |m: &Img| [vk::BufferImageCopy::default().image_subresource(vk::ImageSubresourceLayers::default().aspect_mask(vk::ImageAspectFlags::COLOR).layer_count(1)).image_extent(m.ext)];
        // uploads
        for (st, m) in [(&in_st, &i_in), (&b_st, &i_bias), (&o_st, &i_out)] {
            layout_barrier(d, cb, m, vk::ImageLayout::UNDEFINED, td, none, tw, top, xfer);
            d.cmd_copy_buffer_to_image(cb, st.b, m.i, td, &copy(m));
        }
        layout_barrier(d, cb, &i_in, td, ro, tw, sr, xfer, cs);
        layout_barrier(d, cb, &i_bias, td, ro, tw, sr, xfer, cs);
        layout_barrier(d, cb, &i_out, td, vk::ImageLayout::GENERAL, tw, sw, xfer, cs);
        let hb = [vk::MemoryBarrier::default().src_access_mask(vk::AccessFlags::HOST_WRITE).dst_access_mask(sr | sw)];
        d.cmd_pipeline_barrier(cb, host, cs, vk::DependencyFlags::empty(), &hb, &[], &[]);
        // prepack (D:239-262)
        d.cmd_bind_pipeline(cb, vk::PipelineBindPoint::COMPUTE, pp);
        d.cmd_bind_descriptor_sets(cb, vk::PipelineBindPoint::COMPUTE, ppl, 0, &[pset], &[]);
        let pc: [i32; 8] = [s.cout as i32, s.cin as i32, s.kh as i32, s.kw as i32, pk4 as i32, 0, 0, 0];
        d.cmd_push_constants(cb, ppl, vk::ShaderStageFlags::COMPUTE, 0, std::slice::from_raw_parts(pc.as_ptr() as *const u8, 32));
        d.cmd_dispatch(cb, (n4 as u32).div_ceil(lx), (pk4 as u32).div_ceil(ly), 1);
        let mb = [vk::MemoryBarrier::default().src_access_mask(sw).dst_access_mask(sr)];
        d.cmd_pipeline_barrier(cb, cs, cs, vk::DependencyFlags::empty(), &mb, &[], &[]);
        // conv2d (D:338-361)
        d.cmd_bind_pipeline(cb, vk::PipelineBindPoint::COMPUTE, cp);
        d.cmd_bind_descriptor_sets(cb, vk::PipelineBindPoint::COMPUTE, cpl, 0, &[cset], &[]);
        d.cmd_push_constants(cb, cpl, vk::ShaderStageFlags::COMPUTE, 0, std::slice::from_raw_parts(push.as_ptr() as *const u8, 28));
        d.cmd_dispatch(cb, wc[0], wc[1], wc[2]);
        // readback
        layout_barrier(d, cb, &i_out, vk::ImageLayout::GENERAL, vk::ImageLayout::TRANSFER_SRC_OPTIMAL, sw, tr, cs, xfer);
        d.cmd_copy_image_to_buffer(cb, i_out.i, vk::ImageLayout::TRANSFER_SRC_OPTIMAL, o_st.b, &copy(&i_out));
        let rb = [vk::MemoryBarrier::default().src_access_mask(tw).dst_access_mask(vk::AccessFlags::HOST_READ)];
        d.cmd_pipeline_barrier(cb, xfer, host, vk::DependencyFlags::empty(), &rb, &[], &[]);
        d.end_command_buffer(cb)?;
        let fence = d.create_fence(&vk::FenceCreateInfo::default(), None)?;
        let cbs = [cb];
        let t0 = std::time::Instant::now();
        d.queue_submit(dev.queue, &[vk::SubmitInfo::default().command_buffers(&cbs)], fence)?;
        d.wait_for_fences(&[fence], true, 600_000_000_000)?;
        let ms = t0.elapsed().as_secs_f64() * 1e3;
        let mut out = vec![0u16; out_n];
        std::ptr::copy_nonoverlapping(o_st.ptr as *const u16, out.as_mut_ptr(), out_n);
        d.destroy_fence(fence, None);
        d.free_command_buffers(dev.pool, &cbs);
        d.destroy_descriptor_pool(pool, None);
        for (p, l, s) in [(pp, ppl, pdsl), (cp, cpl, cdsl)] { d.destroy_pipeline(p, None); d.destroy_pipeline_layout(l, None); d.destroy_descriptor_set_layout(s, None); }
        for b in [wsrc, wpk, in_st, b_st, o_st, u_in, u_out] { g.free_buf(b); }
        for m in [i_in, i_bias, i_out] { g.free_img(m); }
        Ok((out, RunInfo { ms, ..info }))
    }
}

fn hex16(v: &[u16]) -> String { v.iter().map(|x| format!("{x:04x}")).collect() }
fn digest16(v: &[u16]) -> String { let b: Vec<u8> = v.iter().flat_map(|x| x.to_le_bytes()).collect(); hex(&sha256(&b))[..16].to_string() }

use crate::cases::{kmatch_cases, sh};

pub fn run(o: &Opts, cmds: &[String], refdir: &Path) -> Result<()> {
    let mut ctx = Ctx::new(o.validate)?;
    let want = o.dev.to_lowercase();
    let idx = ctx.devs.iter().position(|d| d.has_coopmat && d.name.to_lowercase().contains(&want))
        .ok_or_else(|| anyhow!("no device with VK_KHR_cooperative_matrix matching '{}'", o.dev))?;
    let vendor = ctx.devs[idx].vendor;
    let amd = match vendor { 0x1002 => true, 0x8086 => false, _ => bail!("not a 780M or B580") };
    let sg = if amd { 32 } else { 16 };
    ctx.open(idx, sg)?;
    let (es, ws) = (VAL_ERRORS.load(Ordering::SeqCst), VAL_WARNINGS.load(Ordering::SeqCst));
    let layer = if ctx.validation { "on" } else { "off" };
    {
        let g = Gpu::new(&ctx, idx, refdir)?;
        for c in cmds {
            set_log(&o.out, c)?;
            let t0 = std::time::Instant::now();
            let (e0, w0) = (VAL_ERRORS.load(Ordering::SeqCst), VAL_WARNINGS.load(Ordering::SeqCst));
            let d = &ctx.devs[idx];
            say!("# {c}: device '{}', driver '{}' '{}', seed {}", d.name, d.driver_name, d.driver_info, o.seed);
            say!("# MESA_SHADER_CACHE_DISABLE={}", std::env::var("MESA_SHADER_CACHE_DISABLE").unwrap_or_else(|_| "<unset>".into()));
            say!("# limits: maxComputeWorkGroupCount {:?}, maxImageDimension3D {}", g.limits.max_compute_work_group_count, g.limits.max_image_dimension3_d);
            say!("# spv {}: sha256 {} (README match)", g.pack.file, g.pack.sha);
            match c.as_str() {
                "kmatch" => kmatch(&g, o, amd, refdir)?,
                "p10" => p10(&g, o, amd, refdir)?,
                "isadump" => crate::isadump::isadump(&g, refdir, o.shapes.as_deref().ok_or_else(|| anyhow!("isadump needs --shapes"))?)?,
                _ => bail!("unknown command {c}"),
            }
            say!("# validation: layer {layer}, errors {}, warnings {} (this command); setup (instance and device creation): errors {es}, warnings {ws}",
                VAL_ERRORS.load(Ordering::SeqCst) - e0, VAL_WARNINGS.load(Ordering::SeqCst) - w0);
            say!("# time {:.1} s", t0.elapsed().as_secs_f64());
        }
        unsafe { g.d().destroy_sampler(g.sampler, None); }
    }
    drop(ctx);
    say!("# validation, whole process (setup, every command, teardown): layer {layer}, errors {}, warnings {}",
        VAL_ERRORS.load(Ordering::SeqCst), VAL_WARNINGS.load(Ordering::SeqCst));
    Ok(())
}

fn model_for(amd: bool) -> Model { if amd { fitted::rdna3() } else { fitted::xe2() } }

/// The bit-exact comparison (done-criterion 2): every output lane of every texel.
fn kmatch(g: &Gpu, o: &Opts, amd: bool, refdir: &Path) -> Result<()> {
    let model = model_for(amd);
    let rules: &[Rule] = if amd { &AMD_RULES } else { &XE2_RULES };
    let mc = g.limits.max_compute_work_group_count;
    let cases = kmatch_cases(amd);
    let abls = ablations(amd);
    let mut abl_tot = vec![0usize; abls.len()];
    say!("# model {} (fitted.rs); epilogue: fp32 acc + bias (RNE), round_to_f16 (B:94-104); {} cases", model.name, cases.len());
    say!("# columns: case | variant | shape | K (padded K') | data | bias | selected by the rules (F:67-82, F:268-284) | wg_count | outputs compared | mismatches | device digest | device==RNE16(exact) | deterministic over 2 runs | device digest == emulator digest");
    let (mut tot, mut mism, mut unwritten) = (0usize, 0usize, 0usize);
    let mut spvs: std::collections::HashMap<&str, Spv> = Default::default();
    for (ci, kc) in cases.iter().enumerate() {
        let (s, v) = (&kc.s, &kc.v);
        assert!(s.valid());
        variant_fits_shape(v, s, mc, g.limits.max_storage_buffer_range as u64).map_err(|e| anyhow!("case {ci}: {e}"))?;
        if v.shared_bytes() > g.limits.max_compute_shared_memory_size || v.wg_size() > g.limits.max_compute_work_group_invocations { bail!("{}: does not fit (F:222-226)", v.name); }
        if !spvs.contains_key(v.name) {
            let sp = load_spv(refdir, &v.spv())?;
            say!("# spv {}: sha256 {} (README match), REQUIRED_SUBGROUP_SIZE {}", sp.file, sp.sha, sp.req_sg);
            spvs.insert(v.name, sp);
        }
        let seed = o.seed.wrapping_add(1000 * ci as u64);
        let dat = gen_data(s, kc.dist, kc.bias, seed);
        let (dev1, info) = run_conv(g, &spvs[v.name], v, s, &dat)?;
        let (dev2, _) = run_conv(g, &spvs[v.name], v, s, &dat)?;
        let det = dev1 == dev2;
        let (emu, _) = emulate(&model, v, s, &dat);
        let (wo, ho) = (s.w_out(), s.h_out());
        let kp = s.kpad(v);
        let mut bad = vec![];
        let mut rne_eq = 0usize;
        let cols: Vec<Vec<u16>> = (0..4 * s.n4()).map(|n| b_col(s, &dat, kp, n)).collect();
        // per pixel: (rne_eq, baseline mismatches, per-ablation mismatch counts)
        let per_m: Vec<(usize, Vec<(usize, u16, u16, i128)>, Vec<usize>, usize)> = par_map(s.m(), |m| {
            let a = a_row(s, &dat, kp, m);
            let mut ab = vec![0usize; abls.len()];
            let (mut req, mut bd, mut unw) = (0, vec![], 0);
            let idx = |n: usize| ((n / 4 * ho + m / wo) * wo + m % wo) * 4 + n % 4;
            for n in 0..4 * s.n4() {
                let i = idx(n);
                if dev1[i] == 0x7d5a { unw += 1; }
                let ex = exact48(&a, &cols[n], dat.bias_at(n));
                if dev1[i] == rne16_of_units48(ex) { req += 1; }
                if dev1[i] != emu[i] { bd.push((n, dev1[i], emu[i], ex)); }
                for (j, x) in abls.iter().enumerate() {
                    let y = match x.kind {
                        AblKind::Model(ref mo) => epilogue(emulate_acc(mo, v, &a, &cols[n]), dat.bias_at(n)),
                        AblKind::Perm(p) => epilogue(emulate_acc_perm(&model, v, &a, &cols[n], p), dat.bias_at(n)),
                        AblKind::EpiExact => epilogue_exact(emulate_acc(&model, v, &a, &cols[n]), dat.bias_at(n)),
                        AblKind::NoBias => epilogue(emulate_acc(&model, v, &a, &cols[n]), 0),
                        AblKind::LaneSwap => emu[idx(n ^ 1)],
                    };
                    if y != dev1[i] { ab[j] += 1; }
                }
            }
            (req, bd, ab, unw)
        });
        let mut abl_case = vec![0usize; abls.len()];
        for (m, (req, bd, ab, unw)) in per_m.into_iter().enumerate() {
            rne_eq += req; unwritten += unw;
            for (n, dv, ev, ex) in bd { bad.push((m, n, dv, ev, ex)); }
            for j in 0..abls.len() { abl_case[j] += ab[j]; abl_tot[j] += ab[j]; }
        }
        tot += s.m() * 4 * s.n4(); mism += bad.len();
        let sel = match select(rules, s, mc, g.limits.max_storage_buffer_range as u64) {
            Some((ri, sv)) if sv == *v => format!("yes (rule {ri})"),
            Some((ri, sv)) => format!("no (rule {ri} picks {})", sv.name),
            None => "no (no rule matches)".into(),
        };
        say!("{ci:2} | {} | {} | K {} ({}) | {} | bias {} | {sel} | {:?} | {} | {} | {} | {} | {} | {}", v.name, s.label(), s.k(), kp, kc.dist.name(),
            if kc.bias { "on" } else { "off" }, info.wg_count, s.m() * 4 * s.n4(), bad.len(), digest16(&dev1), rne_eq, if det { "det" } else { "NONDET" },
            if digest16(&dev1) == digest16(&emu) { "digest equal" } else { "digest differs" });
        say!("   spec {:?} push {:?} wg_size {} req_sg {} packed_k4 {} gpu {:.1} ms; input sha {} weight sha {}", info.spec, info.push, info.wg_size, info.req_sg,
            info.packed_k4, info.ms, digest16(&dat.inp), digest16(&dat.wt));
        for (m, n, dv, ev, ex) in bad.iter().take(40) {
            say!("   MISMATCH m {m} n {n}: device {} emulator {} exact {:e}", fx(*dv as u32, F16), fx(*ev as u32, F16), units48_to_f64(*ex));
        }
        say!("   ablations (mismatches of {}): {}", s.m() * 4 * s.n4(), abls.iter().zip(&abl_case).map(|(a, c)| format!("{} {c}", a.name)).collect::<Vec<_>>().join(", "));
    }
    say!("# total: {} cases, {tot} outputs compared, {mism} mismatches, {unwritten} unwritten (sentinel) lanes", cases.len());
    say!("# ablations, total mismatches over the {tot} outputs (negative controls: each is a plausible wrong emulator):");
    for (a, c) in abls.iter().zip(&abl_tot) { say!("#   {:<28} {c:>8}   {}", a.name, a.what); }
    Ok(())
}
enum AblKind { Model(Model), Perm(Perm), EpiExact, NoBias, LaneSwap }
struct Abl { name: String, what: &'static str, kind: AblKind }
/// Negative controls: emulators that differ from the fitted one in one respect.
fn ablations(amd: bool) -> Vec<Abl> {
    let mut v = vec![];
    let m = |name: &str, what: &'static str, mo: Model| Abl { name: name.into(), what, kind: AblKind::Model(mo) };
    if amd {
        let r = fitted::rdna3();
        v.push(m("model C last", "C added after the pairs (CMode::Last)", Model { c_mode: CMode::Last, ..r }));
        v.push(m("model running sum exact", "no RNE between pairs", Model { inter: None, ..r }));
        v.push(m("model F=23", "", Model { f: 23, ..r }));
        v.push(m("model F=25", "", Model { f: 25, ..r }));
        v.push(m("model L=4", "groups of 4 products", Model { l: 4, ..r }));
        v.push(m("model no offsets", "plain truncation, no -g / +2g", Model { ones: None, ..r }));
        v.push(m("model C at ec-1", "accumulator alignment offset -1", Model { c_eadj: -1, ..r }));
        v.push(m("model FTZ inputs", "fp16 subnormal inputs flushed", Model { ftz_in: true, ..r }));
        v.push(m("model xe2", "the B580 model", fitted::xe2()));
    } else {
        let x = fitted::xe2();
        v.push(m("model xe2-via32", "fp32 output rounded via fp32 (n/a for fp32 acc)", fitted::by_name("xe2-via32").unwrap()));
        v.push(m("model L=2", "", Model { l: 2, ..x }));
        v.push(m("model L=8", "", Model { l: 8, ..x }));
        v.push(m("model F=26", "", Model { f: 26, ..x }));
        v.push(m("model F=28", "", Model { f: 28, ..x }));
        v.push(m("model cut RZ", "truncation toward zero instead of floor", Model { trunc: Trunc::RZ, ..x }));
        v.push(m("model C first", "C fused with the first group", Model { c_mode: CMode::First, ..x }));
        v.push(m("model no FTZ inputs", "fp16 subnormal inputs kept", Model { ftz_in: false, ..x }));
        v.push(m("model rdna3", "the 780M model", fitted::rdna3()));
    }
    v.push(m("model ada-lit", "NVIDIA Ada literature parameters", fitted::ada()));
    for (p, w) in [(Perm::RevSteps, "K steps reversed"), (Perm::RevChunks, "MMA chunks of a K step reversed (no-op with one chunk)"),
        (Perm::Rev16, "k -> 15 - k inside each MMA"), (Perm::Rot1, "k -> (k + 1) % 16 inside each MMA"), (Perm::Swap8, "k -> k ^ 8 inside each MMA")] {
        v.push(Abl { name: format!("order {p:?}"), what: w, kind: AblKind::Perm(p) });
    }
    v.push(Abl { name: "epilogue exact".into(), what: "RNE16(acc + bias) without the fp32 addition", kind: AblKind::EpiExact });
    v.push(Abl { name: "epilogue no bias".into(), what: "bias ignored", kind: AblKind::NoBias });
    v.push(Abl { name: "drain lanes swapped".into(), what: "lane j of a texel holds channel 4 n4 + (j ^ 1)", kind: AblKind::LaneSwap });
    v
}
fn fx(bits: u32, f: Fmt) -> String { crate::probes::fx(bits, f) }
/// Probe 10 (done-criterion 4) on the real kernel.
fn p10(g: &Gpu, o: &Opts, amd: bool, refdir: &Path) -> Result<()> {
    let model = model_for(amd);
    let ada = fitted::ada();
    let v = if amd { AMDU } else { XE2 };
    let spv = load_spv(refdir, &v.spv())?;
    say!("# spv {}: sha256 {} (README match), REQUIRED_SUBGROUP_SIZE {}", spv.file, spv.sha, spv.req_sg);
    let dev = if amd { Dev::Rdna3 } else { Dev::Xe2 };
    say!("# variant {}, model {}; shape: input 11x11, 4x4 kernel, stride 1, padding 0 -> 8x8 output (M = 64), C_out = 64, C_in = K / 16; bias off", v.name, model.name);
    say!("# metric r = |y - y*| / S per output, S = sum |a_i b_i|; bound: Theorems 1-3 (FINDINGS-item4.md) per output, also / S");
    say!("# fp32 seq acc: the exact products summed in K order in IEEE fp32 (RNE) on the CPU; its acc bound gamma_(K'-1) S / S is printed last; ada-lit: Model ada() of fitted.rs (literature parameters, emulated, not measured)");
    say!("# columns: K | data | outputs | device max r | device mean r | bound max (B/S) | bound min (B/S) | max (|y-y*| / B) | violations | device==emu | device==RNE16(y*) | emu acc: max |acc-sum|/S, mean | fp32 seq acc: max, mean | ada-lit acc: max, mean | fp32 seq out: max r, mean r | ada-lit out: max r, mean r | fp32 seq acc bound / S");
    let mut raw = vec![];
    // (dist, K, series values) for the growth fit
    let mut fit: Vec<(Dist, usize, [f64; 10])> = vec![];
    for lk in 9..=16u32 {
        let k = 1usize << lk;
        for dist in [Dist::Pos, Dist::ZeroMean] {
            let s = sh(k / 16, 64, (4, 4), (11, 11), (1, 1), (0, 0), (1, 1));
            variant_fits_shape(&v, &s, g.limits.max_compute_work_group_count, g.limits.max_storage_buffer_range as u64).map_err(|e| anyhow!(e))?;
            let seed = o.seed ^ ((lk as u64) << 8) ^ if dist == Dist::Pos { 1 } else { 2 };
            let dat = gen_data(&s, dist, false, seed);
            let (devo, _) = run_conv(g, &spv, &v, &s, &dat)?;
            let kp = s.kpad(&v);
            let (wo, ho) = (s.w_out(), s.h_out());
            let cols: Vec<Vec<u16>> = (0..64).map(|n| b_col(&s, &dat, kp, n)).collect();
            #[derive(Default, Clone, Copy)]
            struct R { sb: f64, r: f64, b: f64, rb: f64, viol: bool, emu_eq: bool, rne_eq: bool, acc: f64, seq: f64, ada: f64, seq_r: f64, ada_r: f64 }
            let rows: Vec<R> = par_map(s.m() * 64, |t| {
                let (m, n) = (t / 64, t % 64);
                let a = a_row(&s, &dat, kp, m); let b = &cols[n];
                let i = ((n / 4 * ho + m / wo) * wo + m % wo) * 4 + n % 4;
                let y = devo[i];
                let ex = exact48(&a, b, 0);
                let bd = Bound::new(dev, &a, b, 0);
                let e = err48(y, ex).unsigned_abs() as f64 * P48;
                let acc = emulate_acc(&model, &v, &a, b);
                let emu = epilogue(acc, 0);
                let acc_err = (to_f64(acc, F32) - units48_to_f64(ex)).abs(); // ex fits f64 within 2^-53 relative; S >> that
                let sq = seq32_acc(&a, b);
                let sq_err = (sq as f64 - units48_to_f64(ex)).abs();
                let ad = emulate_acc(&ada, &v, &a, b);
                let ad_err = (to_f64(ad, F32) - units48_to_f64(ex)).abs();
                let seq_y = epilogue(sq.to_bits(), 0); let ada_y = epilogue(ad, 0);
                R { sb: seq32_bound(bd.kpad, bd.s) / bd.s, r: e / bd.s, b: bd.out / bd.s, rb: e / bd.out, viol: e > bd.out, emu_eq: emu == y, rne_eq: rne16_of_units48(ex) == y,
                    acc: acc_err / bd.s, seq: sq_err / bd.s, ada: ad_err / bd.s,
                    seq_r: err48(seq_y, ex).unsigned_abs() as f64 * P48 / bd.s, ada_r: err48(ada_y, ex).unsigned_abs() as f64 * P48 / bd.s }
            });
            let nrows = rows.len() as f64;
            let mx = |f: &dyn Fn(&R) -> f64| rows.iter().map(f).fold(0.0f64, f64::max);
            let mn = |f: &dyn Fn(&R) -> f64| rows.iter().map(f).sum::<f64>() / nrows;
            let bmin = rows.iter().map(|r| r.b).fold(f64::INFINITY, f64::min);
            say!("{k} | {} | {} | {:.4e} | {:.4e} | {:.4e} | {:.4e} | {:.4} | {} | {}/{} | {}/{} | {:.4e} {:.4e} | {:.4e} {:.4e} | {:.4e} {:.4e} | {:.4e} {:.4e} | {:.4e} {:.4e} | {:.4e}",
                dist.name(), rows.len(), mx(&|r| r.r), mn(&|r| r.r), mx(&|r| r.b), bmin, mx(&|r| r.rb), rows.iter().filter(|r| r.viol).count(),
                rows.iter().filter(|r| r.emu_eq).count(), rows.len(), rows.iter().filter(|r| r.rne_eq).count(), rows.len(),
                mx(&|r| r.acc), mn(&|r| r.acc), mx(&|r| r.seq), mn(&|r| r.seq), mx(&|r| r.ada), mn(&|r| r.ada),
                mx(&|r| r.seq_r), mn(&|r| r.seq_r), mx(&|r| r.ada_r), mn(&|r| r.ada_r), mx(&|r| r.sb));
            let kp1 = s.kpad(&v);
            let acc_n = acc_bound(dev, kp1, 1.0, 0.0, 1.0);
            let apriori = out_bound(acc_n, 1.0) - 1.0 / (1u64 << 25) as f64;
            say!("   K {k} {}: a-priori bound / S with |y*| = M = S and no subnormals (Theorems 1-3, plus 2^-25 / S): {:.4e}; accumulator part {:.4e}", dist.name(), apriori, acc_n);
            fit.push((dist, k, [mx(&|r| r.r), mn(&|r| r.r), mx(&|r| r.acc), mn(&|r| r.acc), mx(&|r| r.seq), mn(&|r| r.seq), mx(&|r| r.ada), mn(&|r| r.ada), mx(&|r| r.b), apriori]));
            raw.push(format!("{k} {} {} {}", dist.name(), digest16(&devo), hex16(&devo)));
        }
    }
    let names = ["device max r", "device mean r", "emulated acc max", "emulated acc mean", "fp32 seq acc max", "fp32 seq acc mean",
        "ada-lit acc max", "ada-lit acc mean", "bound max (per output)", "bound a-priori"];
    say!("# growth exponents: least-squares slope of log2(value) against log2(K), K = 2^9 .. 2^16 (value ~ K^slope)");
    for dist in [Dist::Pos, Dist::ZeroMean] {
        let pts: Vec<_> = fit.iter().filter(|x| x.0 == dist).collect();
        let line: Vec<String> = (0..names.len()).map(|j| {
            let xy: Vec<(f64, f64)> = pts.iter().filter(|x| x.2[j] > 0.0).map(|x| ((x.1 as f64).log2(), x.2[j].log2())).collect();
            let n = xy.len() as f64;
            let (sx, sy) = (xy.iter().map(|p| p.0).sum::<f64>(), xy.iter().map(|p| p.1).sum::<f64>());
            let sxx = xy.iter().map(|p| p.0 * p.0).sum::<f64>(); let sxy = xy.iter().map(|p| p.0 * p.1).sum::<f64>();
            format!("{} {:.3}", names[j], (n * sxy - sx * sy) / (n * sxx - sx * sx))
        }).collect();
        say!("# growth {}: {}", dist.name(), line.join(", "));
    }
    say!("# raw device outputs (K, data, digest, the whole output image as fp16 hex in the layout of run_conv: ((n4 * 8 + y) * 8 + x) * 4 + j):");
    for l in raw { say!("{l}"); }
    Ok(())
}

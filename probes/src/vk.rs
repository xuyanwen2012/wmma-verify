//! Minimal Vulkan harness: device selection, cooperative-matrix property query, probe dispatch.
use anyhow::{anyhow, Result};
use ash::{khr, vk, Entry, Instance};
use std::cell::RefCell;
use std::collections::HashMap;
use std::ffi::{c_void, CStr, CString};
use std::sync::atomic::{AtomicUsize, Ordering};

pub static VAL_ERRORS: AtomicUsize = AtomicUsize::new(0);
pub static VAL_WARNINGS: AtomicUsize = AtomicUsize::new(0);
/// Number of vkCmdDispatchBase calls recorded (each 1x1x1 workgroups).
pub static DISPATCHES: AtomicUsize = AtomicUsize::new(0);

unsafe extern "system" fn dbg_cb(sev: vk::DebugUtilsMessageSeverityFlagsEXT, _t: vk::DebugUtilsMessageTypeFlagsEXT,
    d: *const vk::DebugUtilsMessengerCallbackDataEXT<'_>, _u: *mut c_void) -> vk::Bool32 {
    let msg = unsafe { CStr::from_ptr((*d).p_message) }.to_string_lossy();
    if sev.contains(vk::DebugUtilsMessageSeverityFlagsEXT::ERROR) { VAL_ERRORS.fetch_add(1, Ordering::SeqCst); crate::out(&format!("[VALIDATION ERROR] {msg}")); }
    else if sev.contains(vk::DebugUtilsMessageSeverityFlagsEXT::WARNING) { VAL_WARNINGS.fetch_add(1, Ordering::SeqCst); crate::out(&format!("[VALIDATION WARNING] {msg}")); }
    vk::FALSE
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct Cfg { pub m: u32, pub n: u32, pub k: u32, pub acc16: bool, pub steps: u32 }

#[derive(Clone, Copy, Debug)]
pub struct CmProp { pub m_size: u32, pub n_size: u32, pub k_size: u32, pub a_type: vk::ComponentTypeKHR, pub b_type: vk::ComponentTypeKHR,
    pub c_type: vk::ComponentTypeKHR, pub result_type: vk::ComponentTypeKHR, pub saturating_accumulation: vk::Bool32, pub scope: vk::ScopeKHR }

pub struct DevInfo {
    pub pd: vk::PhysicalDevice, pub name: String, pub driver_name: String, pub driver_info: String,
    pub vendor: u32, pub api: u32, pub has_coopmat: bool, pub props: Vec<CmProp>,
    pub sg_min: u32, pub sg_max: u32, pub sg_default: u32, pub req_stages_compute: bool,
}

pub struct Ctx {
    _entry: Entry, pub instance: Instance, dbg: Option<(ash::ext::debug_utils::Instance, vk::DebugUtilsMessengerEXT)>,
    pub devs: Vec<DevInfo>, pub validation: bool,
    pub dev: Option<Dev>,
}
pub struct Dev {
    pub device: ash::Device, pub queue: vk::Queue, pub pool: vk::CommandPool, pub memprops: vk::PhysicalDeviceMemoryProperties,
    layout: vk::DescriptorSetLayout, pl_layout: vk::PipelineLayout, pub sg: u32,
    pipes: RefCell<HashMap<Cfg, vk::Pipeline>>, pub qfam: u32,
}

fn cstr(s: &[std::os::raw::c_char]) -> String { unsafe { CStr::from_ptr(s.as_ptr()) }.to_string_lossy().into_owned() }

impl Ctx {
    pub fn new(want_validation: bool) -> Result<Ctx> {
        let entry = unsafe { Entry::load()? };
        let layers = unsafe { entry.enumerate_instance_layer_properties()? };
        let have_val = layers.iter().any(|l| cstr(&l.layer_name) == "VK_LAYER_KHRONOS_validation");
        if want_validation && !have_val { return Err(anyhow!("--validate: VK_LAYER_KHRONOS_validation is not installed")); }
        let validation = want_validation;
        let app = vk::ApplicationInfo::default().api_version(vk::API_VERSION_1_3);
        let lname = CString::new("VK_LAYER_KHRONOS_validation")?;
        let lptrs = [lname.as_ptr()];
        let eptrs = [ash::ext::debug_utils::NAME.as_ptr()];
        let messenger_info = || vk::DebugUtilsMessengerCreateInfoEXT::default()
            .message_severity(vk::DebugUtilsMessageSeverityFlagsEXT::ERROR | vk::DebugUtilsMessageSeverityFlagsEXT::WARNING)
            .message_type(vk::DebugUtilsMessageTypeFlagsEXT::GENERAL | vk::DebugUtilsMessageTypeFlagsEXT::VALIDATION | vk::DebugUtilsMessageTypeFlagsEXT::PERFORMANCE)
            .pfn_user_callback(Some(dbg_cb));
        // Chained into VkInstanceCreateInfo, this messenger reports the diagnostics of
        // vkCreateInstance and vkDestroyInstance themselves; the persistent messenger below
        // covers everything in between.
        let mut chained = messenger_info();
        let mut ci = vk::InstanceCreateInfo::default().application_info(&app);
        if validation { ci = ci.enabled_layer_names(&lptrs).enabled_extension_names(&eptrs).push_next(&mut chained); }
        let instance = unsafe { entry.create_instance(&ci, None)? };
        let dbg = if validation {
            let du = ash::ext::debug_utils::Instance::new(&entry, &instance);
            let m = unsafe { du.create_debug_utils_messenger(&messenger_info(), None)? };
            Some((du, m))
        } else { None };
        let cm = khr::cooperative_matrix::Instance::new(&entry, &instance);
        let mut devs = vec![];
        for pd in unsafe { instance.enumerate_physical_devices()? } {
            let mut drv = vk::PhysicalDeviceDriverProperties::default();
            let mut sgc = vk::PhysicalDeviceSubgroupSizeControlProperties::default();
            let mut p2 = vk::PhysicalDeviceProperties2::default().push_next(&mut drv).push_next(&mut sgc);
            unsafe { instance.get_physical_device_properties2(pd, &mut p2) };
            let p = p2.properties;
            let exts = unsafe { instance.enumerate_device_extension_properties(pd)? };
            let has = exts.iter().any(|e| cstr(&e.extension_name) == "VK_KHR_cooperative_matrix");
            let props = if has { unsafe { cm.get_physical_device_cooperative_matrix_properties(pd)? }
                .into_iter().map(|x| CmProp { m_size: x.m_size, n_size: x.n_size, k_size: x.k_size, a_type: x.a_type, b_type: x.b_type,
                    c_type: x.c_type, result_type: x.result_type, saturating_accumulation: x.saturating_accumulation, scope: x.scope }).collect() } else { vec![] };
            let vendor = p.vendor_id;
            let (mn, mx) = (sgc.min_subgroup_size, sgc.max_subgroup_size);
            let sg_default = if vendor == 0x8086 && mn <= 16 && mx >= 16 { 16 } else if mn <= 32 && mx >= 32 { 32 } else { mn };
            devs.push(DevInfo { pd, name: cstr(&p.device_name), driver_name: cstr(&drv.driver_name), driver_info: cstr(&drv.driver_info),
                vendor, api: p.api_version, has_coopmat: has, props, sg_min: mn, sg_max: mx, sg_default,
                req_stages_compute: sgc.required_subgroup_size_stages.contains(vk::ShaderStageFlags::COMPUTE) });
        }
        Ok(Ctx { _entry: entry, instance, dbg, devs, validation, dev: None })
    }

    pub fn open(&mut self, idx: usize, sg: u32) -> Result<()> {
        let d = &self.devs[idx];
        let qfam = unsafe { self.instance.get_physical_device_queue_family_properties(d.pd) }
            .iter().position(|q| q.queue_flags.contains(vk::QueueFlags::COMPUTE)).ok_or_else(|| anyhow!("no compute queue"))? as u32;
        let prio = [1.0f32];
        let qci = [vk::DeviceQueueCreateInfo::default().queue_family_index(qfam).queue_priorities(&prio)];
        let mut f11 = vk::PhysicalDeviceVulkan11Features::default().storage_buffer16_bit_access(true);
        let mut f12 = vk::PhysicalDeviceVulkan12Features::default().shader_float16(true).vulkan_memory_model(true);
        let mut f13 = vk::PhysicalDeviceVulkan13Features::default().subgroup_size_control(true).compute_full_subgroups(true).maintenance4(true);
        let mut fcm = vk::PhysicalDeviceCooperativeMatrixFeaturesKHR::default().cooperative_matrix(true);
        let en = [khr::cooperative_matrix::NAME.as_ptr()];
        let ci = vk::DeviceCreateInfo::default().queue_create_infos(&qci).enabled_extension_names(&en)
            .push_next(&mut f11).push_next(&mut f12).push_next(&mut f13).push_next(&mut fcm);
        let device = unsafe { self.instance.create_device(d.pd, &ci, None)? };
        let queue = unsafe { device.get_device_queue(qfam, 0) };
        let pool = unsafe { device.create_command_pool(&vk::CommandPoolCreateInfo::default().queue_family_index(qfam).flags(vk::CommandPoolCreateFlags::RESET_COMMAND_BUFFER), None)? };
        let memprops = unsafe { self.instance.get_physical_device_memory_properties(d.pd) };
        let binds: Vec<_> = (0..4).map(|i| vk::DescriptorSetLayoutBinding::default().binding(i)
            .descriptor_type(vk::DescriptorType::STORAGE_BUFFER).descriptor_count(1).stage_flags(vk::ShaderStageFlags::COMPUTE)).collect();
        let layout = unsafe { device.create_descriptor_set_layout(&vk::DescriptorSetLayoutCreateInfo::default().bindings(&binds), None)? };
        let ls = [layout];
        let pl_layout = unsafe { device.create_pipeline_layout(&vk::PipelineLayoutCreateInfo::default().set_layouts(&ls), None)? };
        self.dev = Some(Dev { device, queue, pool, memprops, layout, pl_layout, sg, pipes: RefCell::new(HashMap::new()), qfam });
        Ok(())
    }
}
impl Drop for Ctx {
    fn drop(&mut self) {
        unsafe {
            if let Some(d) = &self.dev {
                d.device.device_wait_idle().ok();
                for (_, p) in d.pipes.borrow().iter() { d.device.destroy_pipeline(*p, None); }
                d.device.destroy_pipeline_layout(d.pl_layout, None);
                d.device.destroy_descriptor_set_layout(d.layout, None);
                d.device.destroy_command_pool(d.pool, None);
                d.device.destroy_device(None);
            }
            if let Some((du, m)) = &self.dbg { du.destroy_debug_utils_messenger(*m, None); }
            self.instance.destroy_instance(None);
        }
    }
}

pub struct Buf { b: vk::Buffer, mem: vk::DeviceMemory, ptr: *mut u8, size: usize }
impl Dev {
    fn buf(&self, size: usize) -> Result<Buf> {
        unsafe {
            let b = self.device.create_buffer(&vk::BufferCreateInfo::default().size(size as u64).usage(vk::BufferUsageFlags::STORAGE_BUFFER), None)?;
            let req = self.device.get_buffer_memory_requirements(b);
            let want = vk::MemoryPropertyFlags::HOST_VISIBLE | vk::MemoryPropertyFlags::HOST_COHERENT;
            let ti = (0..self.memprops.memory_type_count).find(|&i| req.memory_type_bits & (1 << i) != 0
                && self.memprops.memory_types[i as usize].property_flags.contains(want)).ok_or_else(|| anyhow!("no host-visible memory"))?;
            let mem = self.device.allocate_memory(&vk::MemoryAllocateInfo::default().allocation_size(req.size).memory_type_index(ti), None)?;
            self.device.bind_buffer_memory(b, mem, 0)?;
            let ptr = self.device.map_memory(mem, 0, vk::WHOLE_SIZE, vk::MemoryMapFlags::empty())? as *mut u8;
            Ok(Buf { b, mem, ptr, size })
        }
    }
    fn free(&self, b: Buf) { unsafe { self.device.unmap_memory(b.mem); self.device.destroy_buffer(b.b, None); self.device.free_memory(b.mem, None); } }

    fn pipeline(&self, cfg: &Cfg) -> Result<vk::Pipeline> {
        if let Some(p) = self.pipes.borrow().get(cfg) { return Ok(*p); }
        static F32: &[u8] = include_bytes!("../spv/probe_f32.spv");
        static F16: &[u8] = include_bytes!("../spv/probe_f16.spv");
        let bytes = if cfg.acc16 { F16 } else { F32 };
        let words: Vec<u32> = bytes.chunks(4).map(|c| u32::from_le_bytes([c[0], c[1], c[2], c[3]])).collect();
        let data: [u32; 5] = [self.sg, cfg.m, cfg.n, cfg.k, cfg.steps];
        let entries: Vec<vk::SpecializationMapEntry> = (0..5u32).map(|i| vk::SpecializationMapEntry::default()
            .constant_id(i).offset(4 * i).size(4)).collect();
        let dbytes: Vec<u8> = data.iter().flat_map(|x| x.to_le_bytes()).collect();
        let spec = vk::SpecializationInfo::default().map_entries(&entries).data(&dbytes);
        unsafe {
            let sm = self.device.create_shader_module(&vk::ShaderModuleCreateInfo::default().code(&words), None)?;
            let mut rs = vk::PipelineShaderStageRequiredSubgroupSizeCreateInfo::default().required_subgroup_size(self.sg);
            let entry = CString::new("main")?;
            let stage = vk::PipelineShaderStageCreateInfo::default().stage(vk::ShaderStageFlags::COMPUTE).module(sm).name(&entry)
                .specialization_info(&spec)
                .flags(vk::PipelineShaderStageCreateFlags::REQUIRE_FULL_SUBGROUPS).push_next(&mut rs);
            // DISPATCH_BASE: every tile is its own one-workgroup dispatch, with the tile index
            // as the dispatch's base workgroup (gl_WorkGroupID.x in the shader).
            let ci = vk::ComputePipelineCreateInfo::default().stage(stage).layout(self.pl_layout).flags(vk::PipelineCreateFlags::DISPATCH_BASE);
            let r = self.device.create_compute_pipelines(vk::PipelineCache::null(), &[ci], None);
            self.device.destroy_shader_module(sm, None);
            let p = r.map_err(|e| anyhow!("pipeline: {:?}", e.1))?[0];
            self.pipes.borrow_mut().insert(*cfg, p);
            Ok(p)
        }
    }

    /// Run `nt` tests. a: nt*M*K*steps u16, b: nt*K*steps*N u16, c: nt*M*N elements (u32 holding f32 bits or f16 bits).
    /// One test is one workgroup of one subgroup, launched by its own vkCmdDispatchBase
    /// (base = test index, count 1x1x1); the `nt` dispatches share one command buffer.
    pub fn run(&self, cfg: &Cfg, nt: usize, a: &[u16], b: &[u16], c: &[u32]) -> Result<Vec<u32>> {
        let (m, n, k, st) = (cfg.m as usize, cfg.n as usize, cfg.k as usize, cfg.steps as usize);
        assert_eq!(a.len(), nt * m * k * st); assert_eq!(b.len(), nt * k * st * n); assert_eq!(c.len(), nt * m * n);
        let esz = if cfg.acc16 { 2 } else { 4 };
        let pipe = self.pipeline(cfg)?;
        unsafe {
            let ba = self.buf(a.len() * 2)?; let bb = self.buf(b.len() * 2)?; let bc = self.buf(c.len() * esz)?; let bd = self.buf(c.len() * esz)?;
            std::ptr::copy_nonoverlapping(a.as_ptr() as *const u8, ba.ptr, ba.size);
            std::ptr::copy_nonoverlapping(b.as_ptr() as *const u8, bb.ptr, bb.size);
            if cfg.acc16 { for (i, &x) in c.iter().enumerate() { *(bc.ptr as *mut u16).add(i) = x as u16; } }
            else { std::ptr::copy_nonoverlapping(c.as_ptr() as *const u8, bc.ptr, bc.size); }
            std::ptr::write_bytes(bd.ptr, 0xAB, bd.size);
            let sizes = [(&ba, ba.size), (&bb, bb.size), (&bc, bc.size), (&bd, bd.size)];
            let pool = self.device.create_descriptor_pool(&vk::DescriptorPoolCreateInfo::default().max_sets(1)
                .pool_sizes(&[vk::DescriptorPoolSize::default().ty(vk::DescriptorType::STORAGE_BUFFER).descriptor_count(4)]), None)?;
            let ls = [self.layout];
            let set = self.device.allocate_descriptor_sets(&vk::DescriptorSetAllocateInfo::default().descriptor_pool(pool).set_layouts(&ls))?[0];
            let infos: Vec<[vk::DescriptorBufferInfo; 1]> = sizes.iter().map(|(b, s)| [vk::DescriptorBufferInfo::default().buffer(b.b).range(*s as u64)]).collect();
            let writes: Vec<_> = infos.iter().enumerate().map(|(i, inf)| vk::WriteDescriptorSet::default().dst_set(set).dst_binding(i as u32)
                .descriptor_type(vk::DescriptorType::STORAGE_BUFFER).buffer_info(inf)).collect();
            self.device.update_descriptor_sets(&writes, &[]);
            let cb = self.device.allocate_command_buffers(&vk::CommandBufferAllocateInfo::default().command_pool(self.pool).command_buffer_count(1))?[0];
            self.device.begin_command_buffer(cb, &vk::CommandBufferBeginInfo::default().flags(vk::CommandBufferUsageFlags::ONE_TIME_SUBMIT))?;
            self.device.cmd_bind_pipeline(cb, vk::PipelineBindPoint::COMPUTE, pipe);
            self.device.cmd_bind_descriptor_sets(cb, vk::PipelineBindPoint::COMPUTE, self.pl_layout, 0, &[set], &[]);
            for t in 0..nt as u32 { self.device.cmd_dispatch_base(cb, t, 0, 0, 1, 1, 1); }
            DISPATCHES.fetch_add(nt, Ordering::SeqCst);
            let bar = [vk::MemoryBarrier::default().src_access_mask(vk::AccessFlags::SHADER_WRITE).dst_access_mask(vk::AccessFlags::HOST_READ)];
            self.device.cmd_pipeline_barrier(cb, vk::PipelineStageFlags::COMPUTE_SHADER, vk::PipelineStageFlags::HOST, vk::DependencyFlags::empty(), &bar, &[], &[]);
            self.device.end_command_buffer(cb)?;
            let cbs = [cb];
            let fence = self.device.create_fence(&vk::FenceCreateInfo::default(), None)?;
            self.device.queue_submit(self.queue, &[vk::SubmitInfo::default().command_buffers(&cbs)], fence)?;
            self.device.wait_for_fences(&[fence], true, 20_000_000_000)?;
            let mut res = vec![0u32; c.len()];
            if cfg.acc16 { for i in 0..c.len() { res[i] = *(bd.ptr as *const u16).add(i) as u32; } }
            else { std::ptr::copy_nonoverlapping(bd.ptr as *const u32, res.as_mut_ptr(), c.len()); }
            self.device.destroy_fence(fence, None);
            self.device.free_command_buffers(self.pool, &cbs);
            self.device.destroy_descriptor_pool(pool, None);
            for b in [ba, bb, bc, bd] { self.free(b); }
            let _ = self.qfam;
            Ok(res)
        }
    }
}

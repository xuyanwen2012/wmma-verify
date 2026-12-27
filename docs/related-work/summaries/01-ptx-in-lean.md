# Formalizing PTX in Lean to Prove GPU Kernel Correctness

页数: 13 页(全文通读,含 limitations;参考文献只扫了一眼)。

## Citation
- Title: Formalizing PTX in Lean to Prove GPU Kernel Correctness
- Authors: Luk Koska, Tom Koska, Ben Koska (SF Tensor)
- Venue/year: arXiv preprint, [cs.AI], 3 Nov 2026 (v1)
- arXiv id: arXiv:2611.04447v1

## 一句话
在 Lean 4 中把 PTX 的(axiomatic)内存模型加上逐线程的小步语义形式化(81 条指令形式),手写 PTX 的 WGMMA GEMM、FlashAttention、3-kernel MoE 等被证明在"所有一致的完整执行"下输出正确(浮点按实数建模)。

## 问题与动机
- GPU kernel 越来越多由 LLM 生成,希望降低人工 review;LLM 写 Lean 证明,只需信任规格、形式化模型与 Lean kernel。
- 现有工作(Volta 等价检查)要求静态确定的控制流,且排除部分 PTX 内存模型;作者追求更一般:acquire-release、tensor core、proxy、async copy、数据相关控制流、多 kernel 流水线。代价是人工/LLM 辅助证明,没有判定过程。

## 方法
- 形式化对象: PTX(而非 CUDA),理由是多数 DSL 经 PTX 降到 SASS。基础是 Lustig 等的 axiomatic PTX 内存模型(po, rf, co, sw, causality 公理)及 mixed-proxy 扩展。
- 线程语义: 每个线程是确定性小步机 (pc, R, k),所有外部信息(load、shuffle、矩阵集体结果)来自 oracle `o : N → Value`;一次 step 产生 0 个或多个 event。kernel launch K=(P,G,I)(程序、网格/布局、初始字节映射)。
- "执行"=给每个线程一个 oracle + 有限步;"一致"=存在 bytewise rf、per-byte co、fence.sc 上的 sc 序,以及构造相关的匹配(barrier generation、mbarrier phase、async completion group),满足 value agreement、coherence/atomicity/SC-per-location/causality 公理。数据竞争的读被标记为 tainted(弱约束);mixed-size race 则不给任何保证。
- 建模的构造: CTA barrier(arrive/return + generation)、proxy 与 proxy fence、cp.async/TMA(不在 issuer 的 po 内,等待后才可见)、WGMMA(寄存器结果为 oracle 值,仅当按 ISA 要求同步时才约束为矩阵积加累加器,否则不受约束)、shfl.sync(按 generation 匹配)、多 kernel 同 stream 顺序(后继的初始字节图=前驱的输出图)。Cluster Launch Control 的扩展"尚未在 Lean 中形式化"。
- 终态: 用"observer read"事件覆盖所有已分配全局字节,通过 API sync 的 sw 边定义 kernel 结束后的内存。
- kernel 与模型的连接: PTX 文本在 Lean 中解析成指令列表;PTX 是手写的(非编译器输出)。证明靠手工/LLM(Codex、OpenCode,用到的模型名见论文 AI Usage Statement)写 Lean。
- 浮点: 全部当作实数(fma(a,b,c)=a·b+c,ex2(x)=exp(ln2·x))。

## 证明了什么 / 可信基 (trusted base)
- 定理形式: 对满足启动前置条件的每个 launch,每个一致且完整的执行都满足后置条件(partial correctness);另给每个变体构造性的 non-vacuity 定理(在具体 launch 上给出一个执行)。无 sorry、无自定义 axiom,#print axioms 只有 Lean 三个标准公理,Lean 4 v4.35.0 + Mathlib。
- 需信任: 规格、前置条件、PTX 解析与模型形式化、Lean kernel;以及外部假设: kernel 在 ISA 层无 UB(不证明)、ptxas 与硬件正确实现 PTX。
- 模型取保守(sound)方向: 模糊处允许更多结果;省略了 no-thin-air 公理与 Fence-SC 公理(弱化=接纳更多执行)。
- 不证终止(轮询 flag 的循环允许任意有限长度),因此是 partial correctness。

## 结果
- 9 个 PTX entry point、454 条指令,34,034 行证明(统计口径: theorem 声明的非空非注释行),模型定义 2,629 行;另有约 5,600 行共享引理未计入,Hopper kernel 还复用约 2,100 行单级版本的引理。
- 各 kernel(指令数; 证明行数): Elementwise affine 18; 1,077。Scalar matmul 42; 1,923。Ampere tiled matmul (cp.async + mma.sync m16n8k16,要求 16|M, 8|N, 16|K) 94; 5,418。Hopper matmul (TMA + mbarrier + wgmma m64n8k16,K=16T,T≥2) 98; 16,973。FlashAttention(标量,每输出元素一线程,online softmax 不变量)67; 2,045。MoE(2 专家 top-1,3 次 launch)120; 5,722。Simple megakernel(原子计数器分发)15; 876。
- 平均约 75 行证明/PTX 指令。所有 kernel 在 H100 与 B200 上对参考实现做了测试(WGMMA 只在 H100)。未报告证明耗时或 bug 发现数(论文没有)。

## 局限
- 论文自述: 只实现 81 条指令形式(66 标量/控制/访存 + 5 Ampere tensor-core/async-copy + 10 Hopper);无 tcgen05、无 distributed shared memory;浮点是符号实数,不能处理位级重解释与量化误差;kernel 是手写的,编译器输出(内联、整数除法消除)会更难;证明量大,需更多自动化;不证终止、不证 UB-freedom;不覆盖并发 kernel、多 GPU、host 并发修改、ld.global.nc。设想以 SASS 建模来绕开 NTA/UB 问题,并与 TorchLean 衔接做规格。
- 我们的读法: 没有自动化的 kernel-到-模型流程(手工),证明规模对数百个变体不可扩展;只有 NVIDIA;没有公开仓库在文中给出。

## 对我们项目的意义
- 子项目 5(coopmat 的 Lean 语义): 最有价值的是"矩阵集体操作的结果取自 oracle,仅在同步条件满足时才被约束成 A·B+C"这一手法,正好适合 layout/累加顺序 implementation-defined 的 coopmat;可直接借鉴 oracle 加约束的写法,但 coopmat 的语义要自己写(PTX 的 mma/wgmma 是固定 layout)。
- 子项目 8(共享内存 race/barrier): barrier generation、cp.async、proxy 的建模可作参照;但 Vulkan 内存模型(Availability/Visibility、Workgroup scope、`controlBarrier`/`memoryBarrier`)与 PTX 不同。论文提到 Dartagnan 同时覆盖 PTX 与 Vulkan 模型,是后续应查的工具(只是在 Related Work 中一句话,未细读)。
- 子项目 4(误差界): 本文明确放弃(实数模型),只能当"语义正确性"层;数值层要另做(见论文 03)。
- 子项目 7: 本文的"在 Lean 中解析 PTX 文本"思路可类比为解析 SPIR-V;但本文是手写+手证,不是自动化 translation validation。
- 可复用: 无公开代码/仓库在论文中给出;可复用的是定理形态(universal correctness + non-vacuity 配对)和 oracle 小步语义的设计。
- 差异: Vulkan/SPIR-V 无 PTX 式 thread-level 精确文档化的 tensor-core 指令;多厂商意味着必须对 layout 做抽象。75 行/指令的开销提示:不要走全手工路线,只对 race/barrier 这类小核做。

## 值得细读的章节
- §3.3 Definition (p.3-4): oracle + 小步语义 + 执行一致性的定义。
- §3.5 (p.5-6): barrier、proxy、WGMMA、多 kernel 的建模。
- §4 / §4.1 (p.6-7): kernel 清单与证明规模。
- §5.1-5.4 (p.8-10): 局限、UB 与 no-thin-air 的讨论。

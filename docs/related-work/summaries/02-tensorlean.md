# TensorLean: Formal Verification of Production GPU Kernels

页数: 38 页。通读: 摘要、§1-§6(含 6.1-6.5 评测)、Related Work、Limitations/Future Work;只扫了: 参考文献、附录里的 postmortem 与逐 bug 细节、Table 4/5/7/8 的逐行数字。

## Citation
- Title: TensorLean: Formal Verification of Production GPU Kernels (PDF 正文标题排印为 "TENSORLEAN")
- Authors: Wei Qiang*, Ganxiang Yang* (equal contribution), Yi Rong (Columbia University), Ronghui Gu (Columbia University and CertiK)
- Venue/year: arXiv preprint [cs.PL], 3 Dec 2026 (v1);论文没有给出会议名。
- arXiv id: arXiv:2612.05654v1
- 代码: 论文说开源 PTX 语义与可机检证明: https://github.com/TensorLean/TensorLean (只据论文所述,我们没有取下来看)。

## 一句话
对"编译后的 PTX"在符号 launch/shape 下自动验证数据竞争自由、终止性、对 tensor 级规格的函数正确性,以及(用归纳式舍入误差界)浮点容差内的正确性;在 FlashAttention-2/3/4、DeepGEMM、Liger 的 143 个 kernel、2,078 个实例上跑通,并发现 66 个新 bug。

## 问题与动机
- 生产 kernel 每个模板会实例化成成千上万个 PTX 程序(不同数据类型、layout、tile),逐个从零写规格不可行;异步流水线(TMA、warp specialization)使同步依赖于调度;低精度浮点舍入沿数千条指令累积;动态调度与分块产生依赖输入/shape 的循环,导致状态爆炸。
- 此前的工作要么只做并发(GPUVerify、Faial、WEFT、TensorRace),要么只在固定 shape/launch 下做实数等价(Volta、SentryWard)。

## 方法
- 规格(§3): tensor 级规格 = `requires` + `spec_math`(输出) + `spec_mut`(原地更新) + `spec_layout`(张量到内存地址的布局) + `spec_tol`(容差)。tensor 运算库 `Tensor.*` 一次定义(Mathlib 上约 0.4K 行,同一份被所有 kernel 与实例共享),`spec_layout` 与 `spec_tol` 按实例写。自动下降为 PTX 级 Hoare 三元组(前置: 内存在 layout 处存放输入;后置: 输出与 state' 在 ε 内,其余地址不变;另有 launch 维度、64 位地址边界、buffer 不重叠假设)。
- PTX 语义(§4.1): 在 Lean 4 中的小步操作语义,按 PTX ISA 9.5,覆盖 108 个指令族(Ampere/Hopper/Blackwell),含 cp.async、TMA、wgmma、tcgen05、mbarrier;状态包含寄存器、global/shared/tensor memory、barrier 状态与 inflight 异步操作队列。从扁平分支还原结构化 if/loop。
- 符号 happens-before 图: 线程按控制流分组(UNIFORM 条件),节点 op@⟨cta,tid,n⟩;每个 barrier/TMA/wgmma commit group 的 "occurrence"(第几次使用/第几相位)用 program order 上的计数闭式求出;7 个 well-formedness 条件(UNIFORM、PARITY、EXACT-ARRIVALS、EXACT-BYTES、IN-ORDER、NOT-LAPPED、INIT)。Theorem 1: 满足条件则每次执行都遵守该 hb 图。
- 数据竞争(SMT): 对每对 hb 未排序的写-读/写-写,证明地址在所有 CTA/线程/迭代下不相交;并加 fence.proxy.async 检查。Theorem 2: hb 可靠、无环且无竞争 => 对 PTX 弱内存模型(在 Lean 中形式化,扩展 Lustig 等)的任何执行,存在 SC 执行得到相同终态。对"良性"无序访问有三种模式(相同值写、可交换原子归约、原子 RMW)。
- 终止(§4.2): ranking function(循环剩余迭代数 + 节点级 rank,NoCycle 化为差分约束),加 FED 条件,Theorem 3(公平调度下终止)。
- 函数正确性(§4.3): push/pull 模型 + rely/guarantee,每个线程组局部符号执行;Theorem 4 (Composition)。对每个写,解 `spec_layout(C)(r,c) = addr` 得目标元素,取 hb 序最后一次写,证明值等于规格值(实数域)。同时证 `writes_in_outputs`、`outputs_covered`、`reads_from_inputs` 三个内存安全条件(这等价于我们的 in-bounds + 覆盖)。展开的归约用 e-graph anti-unification(egglog)折叠成 Σ,再用在 Lean 中验证过的代数重写规则 (R1-R9) 化简,剩余的索引相等交给 SMT。
- 浮点(§4.4): 先在实数语义下证明,再对每个输出地址归纳推 (lo, hi, atol, rtol) 四元组(区间算术 + 传播误差 + 舍入误差);对每条 PTX 浮点指令的误差界(Table 2)在 Lean 中证明 sound;界是"置换不变"的(原子归约保守地数 m 次舍入),所以覆盖任意调度。ex2.approx 等按 ISA 文档的误差界以公理方式给出(文中见 `axiom ex2_approx`)。最后与用户容差(如 allclose 的 rtol/atol)比较。
- 规模化(§5): 把 tile 循环的状态更新建模为半环 (⊕,⊗) 上的递推 f(k+1)=(a(k)⊗f(k))⊕b(k),自动推出闭式不变量;`TENSORLEAN_ASSERT` 断言作为 lemma 实例、VC 拆分、或归纳不变量(例如 FA3 的动态 tile 调度器、FastDivmod 的 `lemma_fastdiv`),断言先证后用,所以不在 TCB 里。
- kernel 与模型的连接: 全自动,输入是编译后的 PTX(CUDA C++/CuTe/Triton 均可);人工只写规格与少量断言。
- 实现: Lean 4,80.7K LoC (PTX parser 2.5K、tensor 库与规格 lowering 7.3K、hb/竞争/终止 16.8K、函数正确性 34.9K、浮点界 9.0K、不变量推断 6.0K、断言 4.2K),另调用 egglog 与 cvc5 + Z3 (并行,每个 SMT 查询 5 秒超时)。

## 证明了什么 / 可信基 (trusted base)
- 证明: 对每个已验证的实例,在所有合法输入、shape、launch、调度下: 无数据竞争、终止、值与规格在容差内一致、无越界/漏写。
- 信任: PTX 语义与 NVIDIA PTX ISA 一致;ptxas 与 GPU 硬件正确实现 PTX;每个 kernel 的 tensor 级规格;host 在 launch 时满足 `requires`;TensorLean 自身实现、Lean 4、cvc5、Z3。(注意: 单个 kernel 的证明主要由 SMT 与符号引擎完成,并非 Lean kernel 逐条检查; Lean 里机械化的是框架的 soundness 定理与每指令舍入界。)
- 软件框架 soundness 证明共 30.8K 行 Lean(含 13.4K 行每指令舍入界证明),一次性成本。

## 结果
- 2,078 个实例 / 143 个 kernel / 80.8K 行源码: FlashAttention-2/3/4 共 35 个 kernel、246 个实例;DeepGEMM 20 个 kernel、70 个实例;Liger 88 个 kernel、1,762 个实例。支持 2,068 (99.5%);1,180 个实例四项性质全部证明;在 888 个实例中发现 66 个此前未知的 bug(全部已报告);10 个 DeepGEMM 实例不在支持范围(2 个违反 UNIFORM,8 个用动态 mbarrier 地址)。
- 时间: 单实例 2 秒 (Liger `_swiglu_forward_kernel`) 到 78 分钟 (DeepGEMM `sm90_bf16_gemm_impl`),中位数 40 秒;平均每实例 2 分钟 (Liger)、12 分钟 (DeepGEMM)、12/15/18 分钟 (FA-2/3/4)。函数正确性+浮点占运行时间 70% 以上;不变量推断最多 6 秒,断言证明低于 30 秒(合计低于 4%)。证明与代码行数比 0.1:1 至 0.5:1。
- bug 类别: 错误算法、数值、未初始化内存、内存访问(最常见之一)、数据竞争、不终止、UB、编译器误编译;66 个中 57 个直接损坏输出或崩溃,9 个是潜在的。许多出现在"维度不被 tile 整除"(如 D=80)、128K+ 长上下文、paged KV 与 GQA 组合。66 个 bug 影响 86 个 kernel,共 888 个实例;30 个在共享库或重复代码中。代表例: FA3 append_kv 的 KV cache 越界写;DeepGEMM masked-grouped GEMM 在 M 不是 128 的倍数时最后一个 tile 覆盖下一个 expert 的输出(2D TMA 描述符应为 3D)。
- 对比(§6.3、Figure 22): 在 91 个 kernel、91 个(注入或已知)bug 的设置中检出 89 个;漏掉的 2 个: 一个违反 UNIFORM,一个依赖无序共享内存原子直方图。基线(SentryWard、Volta、GPUVerify、FaialAA、cuFuzz、M2K、CUDA Sanitizer)要么不支持大半 kernel,要么漏报,要么超时。TxVerify(Lean 中交互证明,每实例 99K-532K 行 Lean,13 个 kernel 共 1.44M 行)被指出依赖未验证的假设(tcgen05.ld 视为完成),并在 FA4 的一个 kernel 上错误地证明无竞争。

## 局限
- 论文自述: 只支持单 GPU、确定性函数(不含 NCCL/DeepEP、top-p 采样);需要 UNIFORM(线程组内控制流一致)与静态 barrier 索引;sound but incomplete(无序原子返回值不受约束,不能证明"不同线程拿到不同计数值",不建模 lock-free 握手);最坏情形舍入界保守,实际更小的误差仍可能验证失败;非半环循环与 SMT 超时需要人工断言。`spec_layout` 需手写,占规格工作的 51-76%,未来想从 DSL 编译器的布局信息生成;host 代码假设满足 `requires`;一次只验证一个 kernel;只建模 NVIDIA PTX,未来想扩到 AMD 等。
- 我们的读法: 浮点界是"最坏情形、每个输出独立推 atol/rtol",对 fp16 输入 + fp32 累加的 K 很大的 GEMM 可能过松(论文没有给出这类具体的紧度数据,此处是推测)。tensor core 指令(wgmma/mma)的内部累加精度如何建模,正文只在公式层面描述,我没有读到专门针对它的误差模型。

## 对我们项目的意义
- 子项目 1(索引数学)、2(pack/unpack): 这篇的 `spec_layout` + 三个条件(writes_in_outputs / outputs_covered / reads_from_inputs)就是我们要证的内容: 每个写落在输出内、输出每个元素都被写、读都在输入内。该形式可直接作为我们 Lean 规格的模板;FastDivmod lemma、"cdiv"、"tile 不整除时的尾部越界"类 bug 与我们的 tail 处理同类(DeepGEMM 的 M 非 128 倍数 bug 尤其像)。
- 子项目 3(split-K): 其 "atomic 归约可交换 + 保守数 m 次舍入、与到达顺序无关" 的处理,以及 e-graph 折叠归约为 Σ,可借来证明"分片划分 K、部分和相加"。
- 子项目 4(误差界): (lo,hi,atol,rtol) 归纳推断与每指令界在 Lean 中的 soundness 证明是最贴近我们的做法;可复用其思路(Table 2、Table 3 的容差格式条件),让测试容差来自证明。需要新增: coopmat mulAdd 的累加顺序/精度由实现定义,要把"任意累加顺序"的界作为 Vulkan 层面的置换不变界。
- 子项目 5: 本文对 wgmma 等是固定语义,不抽象 layout;不能直接复用,但 push/pull 加 rely/guarantee 的组织方式可借用。
- 子项目 7(translation validation): 路线相似(从编译产物 PTX 出发、自动推目标、SMT 分解)。区别: 他们是 Lean 内的符号引擎 80.7K 行;我们若用 rspirv 解析 SPIR-V,工作量可小得多,因为我们的 kernel 简单得多(无异步引擎)。可复用的是"每个实例单独验证,shape 保持符号"的策略,以及 `TENSORLEAN_ASSERT` 式的 proof hint(断言先证后用,不入 TCB)。
- 子项目 8: 其 hb 图 + 竞争检查 + fence 检查对应我们的 shared memory/barrier 问题,但对象是 PTX 与 mbarrier;Vulkan 的 workgroup barrier 更简单,但内存模型(Availability/Visibility)不同,需要自己建模。
- 子项目 6(选择规则): 本文不覆盖 host 侧;它明确把 host 的 `requires` 当作假设,并设想未来把 `requires` 编译为 host 检查,这正是我们 selection 规则与 yaml/C++ tile 一致性要连接的地方。
- 差异: 单厂商(NVIDIA PTX),不处理 SPIR-V/Vulkan 内存模型;不处理 implementation-defined 的 coopmat layout;多实例的组织方式(模板参数展开成数百个 PTX)与我们的"数百个 variant"很像,这是最值得借鉴的工程模式。

## 值得细读的章节
- §2 (p.2-5) 例子与整体流程图 (Figure 3)。
- §3 (p.6-7) 规格结构与 Hoare 三元组(Figure 7、8)。
- §4.1 (p.7-10) hb 图与 7 个条件、Theorem 1-2。
- §4.3 (p.12-15) push/pull、Theorem 4、e-graph 折叠与重写规则 Figure 13-14、racy kernel 的三种模式。
- §4.4 (p.15-18) 舍入界推断、Table 2/3。
- §5.1-5.2 (p.18-20) 半环不变量与断言。
- §6.1-6.2 (p.21-25) 结果与 bug 分类;§6.4 (p.26-27) 人力;Limitations/Future Work (约 p.29)。

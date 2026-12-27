# 27-heljanko-gpu-analysis-slides.pdf

## Citation
"Towards Unified Analysis of GPU Consistency", Haining Tong (Univ. of Helsinki), Natalia Gavrilenko (Huawei Dresden Research Center), Hernán Ponce de León (Huawei Dresden Research Center), Keijo Heljanko (Univ. of Helsinki; Helsinki Institute for Information Technology). Slides, 27 页, 页脚 "ASPLOS 2025 / Keijo Heljanko, 16/04/2025"。最后一页 (Slide 27) 指向 "ASPLOS'24fall, https://doi.org/10.1145/3622781.3674174" 即底层论文 (我们没有该论文, 只有 slides)。Slide 编号 = PDF 页码。

## 一句话
介绍 Dartagnan: 一个基于 SMT 的有界模型检测器, 直接读 SPIR-V (Vulkan 内存模型) 或 PTX, 对 GPU 程序在形式化弱内存模型下检查 safety、data race、termination, 并借此发现并修复了 Vulkan 内存模型规范里一个原子性 bug。

## 问题与动机
- Slides 2-6: 从 CPU 内存一致性讲起: sequential consistency 无商用处理器实现; x86 汇编例子里观察到 EAX=0, EBX=0 (SC 下不可能); x86-TSO 抽象机 (FIFO write buffer)。
- Slide 10 "Memory models for GPUs": 已有形式化 GPU 内存模型 PTXv6.0, PTXv7.5, Vulkan, OpenCL。Slide 10 上方的说法: 现有形式模型的验证工具 "impractical for real GPU code"。
- Slide 12 "Limitations of the existing tools": Herdtools7 的 GPU 支持 (OpenCL、旧 PTX 模型) 已被弃用; GPUVerify "Doesn't support weak memory models"; Alloy 系工具 (PTX 的 mixedproxy, Vulkan 的 Vulkan-MemoryModel) "support fine-grained weak concurrency, but does not scale beyond basic litmus tests"。
- Slides 13-17: 用 xf-barrier (Xiao & Feng, IPDPS 2010 的 inter-block barrier, OpenCL 写法) 做动机例子; Alloy 系工具只接受自定义伪汇编、不支持控制流 (该例子需手写 8 条控制流路径)。Slide 17: Alloy-Vulkan 在约 20 条指令处内存耗尽 (例如 8 线程的 SB/MP/LB test), Alloy-PTX 在约 60 条指令处 (28 线程); 而 xf-barrier 9 线程含 457 条指令。

## 方法
- Slides 7-9: 内存模型用 CAT 语言写 (Slide 8 给出 CAT 语法子集; Slide 7/11 给出 x86-TSO 与 PTX 7.5 的 CAT 模型); 用 Dartagnan 把 "程序语义 + 内存模型约束 + 断言违反" 编码成 SMT: 公式可满足当 "存在对程序的无环展开的某个执行, 满足内存模型约束, 且违反断言" (Slide 9)。
- Slides 18-22 "Our solution": 控制流支持 (不必手写所有路径); 真实代码 (SPIR-V) 输入。Slide 19 给出流水线: `clspv kernel.cl --cl-std=CL2.0 --inline-entry-points --spv-version=1.6`, `spirv-opt --upgrade-memory-model`, `spirv-dis`, 在反汇编里前置 annotation (`@Input`, `@Output`, `@Config`), 然后 `java -jar dartagnan.jar cat/spirv.cat --target=vulkan kernel.spv.dis`。SPIR-V 头部为 `OpCapability VulkanMemoryModel`, `OpMemoryModel Logical Vulkan`。
- 验证性质 (Slide 21): Safety (终态断言)、Data races (检测内存模型中指定的关系)、Termination (检测潜在死锁)。
- Slide 22: Dartagnan (github.com/hernanponcedeleon/Dat3M) 是 SMT 的 + 静态分析: 把为 CPU 模型设计的静态分析技术 (Gavrilenko 等 CAV 2019, Haas 等 OOPSLA 2023) 用于 GPU, 缩小 SMT 编码。

## 证明了什么 / 可信基
- 是有界模型检测 (无环展开): 找 bug 与在界内证明, 不是无界证明。
- 可信基: 形式化内存模型 (CAT 版 Vulkan/PTX 模型) 是否忠实于硬件与规范; SPIR-V 前端 (解析 + annotation); SMT 求解器。
- Slide 23-25 本身说明模型可能有错: 他们 "benchmarking revealed several issues in existing tools and formal models" (mixedproxy 与 Vulkan-MemoryModel 两个仓库)。

## 结果 (具体数字, 来自 slides; Slide 20 的数字是我从图像读出的)
- Slide 18: 伪汇编版 xf-barrier (4 线程, 2 个 workgroup) 总验证时间 "0.821 secs"。
- Slide 20 图: SB/MP/LB/IRIW 基准上, PTX 与 Vulkan 两种目标下, Alloy 系工具时间随线程数很快上升到 10^5 ms 量级 (Alloy-Vulkan 在约 10 线程之内就中断), 而 Dartagnan 到约 40 线程仍在 10^3~10^4 ms 量级。
- Slide 20 表 (列: Grid, |T|, |E|, Correct, Time (ms)): xf-barrier, Grid 3.3, |T|=9, |E|=457, Correct ✓, 13598 ms; xf-barrier-acq2rx-1/-2 与 -rel2rx-1/-2 四个变体, Grid 2.2, |T|=4, |E|=192, 均 ✗ (被检出不正确), 时间约 2661-2803 ms。
- Slide 24-25: 发现 Vulkan 内存模型 "broken atomicity" bug (Vulkan-MemoryModel issue #36), 被标准接受的修复: 约束 `empty rmw & (fre; (asmo & ext))`; 把 `fr` 的定义改为加入 `locord`: `let fr = (rf^-1; ([W]; locord; [W])) | (rf^-1; asmo) | (([IW]; rf)^-1; ((loc;[W]) \ id))`。
- Slide 26: 引用 MICRO'24 ScopeAdvice 的 "Tempting optimization": 避免被报告的过度同步可使若干 GPU 应用性能提升至 55%, 其依据是 "Since all fences, including the narrowest scope, ensure ordering, a wider-scoped one is unnecessary" (该 slide 把这个当作一个 "诱人但需要谨慎" 的优化; 我们没有看到详细论证)。

## 局限
- 只有 slides, 没有 ASPLOS 论文全文; 很多细节 (编码、静态分析、前端支持的 SPIR-V 子集) 只能看到标题。
- 仅覆盖并发/内存序 (safety, race, termination), 不处理数值、索引算术的函数正确性。
- 有界, 小规模线程数 (图上到约 40 线程); 输入通过 clspv 从 OpenCL 来, 没证明 GLSL 编译出来的 SPIR-V 同样可处理 (slides 没说)。
- 对 cooperative matrix 完全没有提及。

## 对我们项目的意义
**Slides 综述的工具与内存模型清单:**
| 工具/模型 | slide | 适用于 Vulkan/SPIR-V? |
|---|---|---|
| x86-TSO (CPU 模型, 入门) | 2-6 | 否, 仅背景 |
| CAT 语言 + Dartagnan | 7-9, 22 | 是: 支持 `--target=vulkan` 读 SPIR-V |
| Herdtools7 | 12 | 否: GPU 支持 (OpenCL, 旧 PTX) 已弃用 |
| GPUVerify | 12 | 部分: 针对 OpenCL/CUDA 源码 (见 10/11 号文档), 不支持弱内存模型; 不读 SPIR-V |
| Alloy 系 mixedproxy (PTX) | 12 | 否 (PTX) |
| Alloy 系 Vulkan-MemoryModel (KhronosGroup) | 12, 24-25 | 是 (Vulkan 模型本体), 但只能做小 litmus, 约 20 条指令内存耗尽 |
| PTX 6.0 / PTX 7.5 模型 | 10, 11 | 否 (NVIDIA PTX), 可作对照 |
| OpenCL 模型 (Batty 等 POPL'16) | 10 | 否 |
| Vulkan 内存模型 (CAT 版) | 10, 24-25 | 是, 直接相关 |

- **子项目 8 (shared memory race 与 barrier 正确性, Vulkan 内存模型)**: 最相关。Dartagnan 是目前 slides 里唯一直接吃 SPIR-V 并在 Vulkan 内存模型下检查 data race 的工具; 我们的 split-K 与 shared memory staging shader 可作为 SPIR-V 输入的试验对象 (需要先看 ASPLOS 论文了解 SPIR-V 前端支持的子集, 是否支持 coopmat 指令 -- 大概率不支持, 需要抽取非 coopmat 部分)。Slide 21 的三种性质也是我们要证明的子集。
- **子项目 7 (SPIR-V 翻译验证)**: Slide 19 的 `spirv-opt --upgrade-memory-model` + 反汇编 + annotation 的流水线是处理 SPIR-V 文本的现成模板。
- **子项目 3 (split-K)**: split-K 的 merge shader 若通过跨 workgroup 的全局内存与 dispatch 之间 barrier 同步, 属于 Vulkan 内存模型的范畴 (dispatch 之间的依赖由 host 的 pipeline barrier 提供, 不在 slides 讨论范围)。
- **子项目 5**: 反面提示 -- 形式化的 Vulkan 内存模型已经有人做且发现过规范 bug (Slides 24-25), 说明 "给 SPIR-V 特性写一个 Lean 语义" 的风险: 规范本身可能有错, 语义要有可测的 litmus/差分验证。
- Slide 26 提醒: 在 barrier/fence scope 上做 "优化" (缩小或放宽) 需要有形式模型支撑, 对我们的 barrier 精简有警示意义。

## 值得细读的章节
- Slides 10-12 (GPU 内存模型与既有工具的局限, 一页看清谱系)。
- Slide 19 (SPIR-V 输入流水线命令) 与 Slide 21 (性质)。
- Slides 24-25 (Vulkan 内存模型 bug 与修复的 CAT 片段)。
- Slide 20 (规模与性能对比)。
- 原论文 ASPLOS'24 fall (我们没有; 若做子项目 8 应补读)。

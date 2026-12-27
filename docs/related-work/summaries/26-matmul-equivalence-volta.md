# Equivalence Checking of ML GPU Kernels (Volta)

页数: 29 页。通读: 摘要、§1-§5(含语义、confluence、判定过程)、§6 评测表格、§7-§8;只扫了: 定理 3-6 的证明细节、参考文献。
注意: 形式化证明在 Agda(仅 Lemma 1 confluence),不是 Lean;实现是 Rust。

## Citation
- Title: Equivalence Checking of ML GPU Kernels
- Authors: Benjamin Driscoll*, Kshitij Dubey*, Anjiang Wei, Neeraj Kayal, Rahul Sharma, Alex Aiken (Stanford; Microsoft Research India; Google DeepMind India)
- Venue/year: PDF 页脚印出 "Vol. 1, No. 1, Article. Publication date: August 2026",DOI https://doi.org/10.1145/3839470。(论文 01 把它引为 Proc. ACM Program. Lang. 10(OOPSLA2):652-680, 2026;这一点是 01 的引用,不是本 PDF 自己印的。)
- arXiv id: arXiv:2511.12638v3 [cs.PL], 16 Aug 2026
- 代码: https://github.com/willtunnels/volta (Rust);内核基准与 Agda 证明在 Zenodo(论文 Data-Availability 一节;我没有取下来看)。

## 一句话
Volta 是第一个面向 GPU kernel 的等价检查器: 对 PTX 做符号执行(同时检测数据竞争/死锁),把每个输出元素表示成输入符号上的实数表达式,再用专用的规范化判定过程比较参考与优化 kernel,对"structured-CTA"类 kernel 声称既 sound 又 complete。

## 问题与动机
- 优化 kernel(手写、LLM、编译器)与参考实现的等价性只靠测试;浮点重排使位级比较不可行,而容差又可能掩盖真 bug(例如漏掉 clip);数据竞争可能只在特定运行时/硬件上潜伏(例子: 流行教程依赖 CUDA 9.0 后移除的 warp 同步)。
- 以往的等价检查器不支持 GPU 并行与同步;以往的竞争检测器要么指数爆炸、要么漏报、要么误报,且很多只支持全 CTA 的 syncthreads(不支持 syncwarp/tensor core 的子集同步)。

## 方法
- 假设类 "structured-CTA"(Volta 会检查并抛异常): 已知的 CTA 数与每 CTA 线程数、tensor 形状与 tile 大小静态已知、给定 tid 后所有分支目标与访存地址静态已知、控制流不依赖运行时值。每个线程因此是直线程序(循环被展开)。依据: 引用的实证研究(2770 个程序中 59.5% 访存控制/数据无关;CUDA SDK 76 个中 52 个访问不变);JAX 要求固定维度;Weft 做同样假设。逐 CTA 比较(实验只检查 blockIdx = 0 的 CTA,CTA 间独立)。排除: top-k/argsort、数据相关控制流、原子操作、跨 CTA 混合职责的优化;异步原语(arrive、pipeline、TMA)留作未来工作。
- 形式化: 小语言 L(寄存器、常量、二元运算 ⊕、读写共享内存、`sync I`,其中 I 是线程 ID 集合,既可模拟 syncthreads,也可模拟 warp 级 syncwarp / mma.sync);小步语义含 Schd(任意未阻塞线程可前进)与 Sync;数据竞争按 Brookes 的定义(存在两条迹使两次访问在不同顺序下直接相邻);用额外上下文 X 追踪每个地址的读者集合与最后写者及其未同步集合,从而线性时间检测竞争。
- 主要技术结果: Lemma 1 Confluence(在 Agda 中机械化): 若无竞争/死锁,任何调度得到同一终态;Theorem 1: 竞争/死锁自由(时间与指令数成正比);Theorem 2 "true positives": 每个被报告的竞争或死锁都对应一个具体调度;Theorem 5/6: 等价检查的 soundness 与 completeness(后者在 structured-CTA 类内)。
- 判定过程(§4.4): 对含加、乘、exp 的实函数等式 Σ p_i(x)·e^{h_i(x)} = 0,证明可判定(Theorem 7: h_i 两两不同时所有 p_i 必须恒为 0;多元情形用随机线性代入 + Schwartz-Zippel 约化到一元)。嵌套指数(如 softmax 套 softmax)不在可判定证明内,实现尽量简化但可能不完备。证明可判定性的论文说"据我们所知此前没有此类结果"。
- 实现(§5): Rust 概念验证工具,输入 PTX ISA 9.1 的单个 CTA 与参数(grid、输入输出张量位置与大小)。符号执行器(对每线程最多 N 条语句线性)+ 判定过程(canonicalizer: 有理函数,多项式项排序,hash-consing,常数用 GMP 有理数,min/max 排序去重,商用 monomial-quotient 检验处理 softmax 式缩放,一般用交叉相乘;结果按引用计数做记忆化)。线程轮询调度到阻塞,全阻塞则查 barrier 是否可释放否则报死锁。越界读也报错。
- 浮点: 明确按实数处理(类比 gcc -ffast-math),理由是开发者与领域编译器本来就按实数优化;因此不检查舍入、也不给误差界。

## 证明了什么 / 可信基 (trusted base)
- 证明: 对给定形状/launch 的单个 CTA,参考与优化 PTX 在实数语义下对所有输入、所有调度输出相同,且(检查通过时)无数据竞争与死锁;报告的竞争是真的。
- 信任: L 与真实 PTX/硬件的对应(没有机械化的 PTX 语义,PTX 解析与降级在 Rust 里);Agda 只机械化了 confluence 引理,其余定理是纸面证明;判定过程的实现正确性(Rust,没有证书);实数语义抽象(不覆盖浮点);CTA 间一致性(只查 CTA 0);写读宽度近似要求一致。

## 结果
- 规约 kernel(Harris 教程,单 CTA 128 线程): Red-1 到 Red-4 与 Red-1 等价,VC 生成约 0.002-0.004 秒;Red-5/6/7 依赖已被废弃的 warp-synchronous 执行,被检测为数据竞争并拒绝。
- matmul(Boehm 教程 SGEMM,M=N=K=4096,每 CTA 64×64 tile,最多 512 线程): MatMul-1 到 MatMul-7 全部与 MatMul-1 等价;VC 生成 30-45 秒,VC 检查约 89-94 秒,CTA 范围 block sync 131k-524k 次,PTX 185-325 行。
- 注意力(Q 16×64,K/V 512×64,单 CTA): Attention、FA1(128 线程)、FA1-TC(用 tensor core)、FA2-TC 全部与朴素 Attention 等价;VC 检查约 154 秒(FA 系列;朴素自检 3.0 秒);PTX 行数 477 到 2048。causal 版本(融合跳块 vs 朴素三角掩码)VC 检查 0.05-0.13 秒(表达式相同,缓存命中)。
- 2D 卷积(LLM 生成的 Stanford 博客内核,13 轮优化后,隐式 GEMM + tensor core、软件流水线、向量化,批 100,输入 3×224×224,96 个 11×11 滤波器,stride 4,padding 2; M=96, N=302,500, K=363; 256 线程算 128×128 tile): 与朴素参考等价,VC 生成 32.0 秒,VC 检查 14.3 秒,PTX 463 行 vs 1312 行,6.4k CTA 级与 102k warp 级同步。
- Claude Code 生成的 matmul (GEMM-1/2 共享内存,GEMM-3 tensor core)被证明与参考等价(Table 6,具体秒数我没有逐行核对)。TileLang 编译器生成的多个 f16 matmul(M=N=K=4096,经 CUTLASS 模板的 tensor core)两两等价,运行时间随 tile 增大平缓增长(Table 7)。
- 发现: 共享内存数组越界读(48 元素数组,64 线程读)在 Ampere/Hopper/Blackwell 上不崩溃、Compute Sanitizer 也未报,Volta 报告。FaialAA 的 GitHub 竞争基准(OpenMM、Megatron-LM 修复提交): 修复前的竞争都被 Volta 检出,修复后证明无竞争;Volta 也避免了 FaialAA 的一个规范误报例子(因为符号执行知道具体值)。
- 对比 Z3 (Table 9): 18 个不含指数的基准(规约/matmul/卷积)Z3 能解;8 个含指数(注意力)基准 Z3 只在执行后已平凡(p - p)时成功,加上 e^x·e^y=e^{x+y} 公理也不行。Volta 的"首个元素"时间常高于 Z3,但对同一行元素复用缓存后中位时间更低。

## 局限
- 论文自述: 需要 structured-CTA(静态形状、地址、分支);不支持 top-k/argsort/原子/数据相关控制流;不支持异步原语(arrive、pipeline、TMA);只看单个 CTA(假设 CTA 一致,多 CTA 可并行但成本未知);实数语义,不处理浮点(IEEE-754 不结合,会拒绝很多激进优化的 kernel,所以选择实数);嵌套指数不在可判定证明内;判定过程的复杂度没有研究;只对 NVIDIA PTX(声称技术适用于其他 GPU 运行时)。
- 我们的读法: 这是差分/等价检查而非对独立规格的验证: 需要一个"参考 kernel";"检查 CTA 0"对我们的 tail tile 与边界 CTA 会漏掉真正的边界行为(我们要检查边缘 tile);tensor core 指令按带同步的实数算术建模,所以 coopmat 的 layout/累加精度不确定性是被抽象掉的;结果的可信度取决于 Rust 工具而非证明助手(没有证书)。

## 对我们项目的意义
- 子项目 7(translation validation,Rust 解析 SPIR-V 后发出目标并自动判定): Volta 是最接近的先例。架构几乎一致: Rust 写的符号执行 + 判定过程,从编译后的低级 IR(PTX)出发,不关心 kernel 怎么产生,直接对每个输出元素产生符号表达式。我们可以把 rspirv 解析到的 SPIR-V 做同类符号执行。其 "kernel 全展开为直线程序" 的前提对我们的 coopmat kernel 也基本成立(tile 参数在变体里是常量)。我们也可以把输出表达式导出为 Lean 目标。
- 子项目 3(split-K): confluence + 规范化把"求和顺序"完全抹平,可以直接用来证明 split-K 的"分片相加 = 整体求和"(实数域);浮点重排界不在此文内。
- 子项目 1: 其"每个输出元素表示为输入的符号表达式 + 地址静态可解"正是 conv2d 的 im2col/直接收集的检查方式;文中 conv2d 隐式 GEMM(含 padding、stride 4、11×11)的验证实例,说明 conv 地址/填充逻辑属于可行的范围。注意它检查的是与参考等价,而不是我们想要的 in-bounds 的独立证明(不过越界读会被它报错)。
- 子项目 8: 其竞争检测(X 上下文,线性时间,支持子集 barrier,confluence 保证 一个调度足够)可以直接借鉴,用于我们 workgroup 内的共享内存 race 检查;Vulkan 的 `controlBarrier` 与子组操作可映射到 `sync I`。区别: Vulkan 内存模型的 Availability/Visibility 语义这里没有,原子与异步不支持。
- 子项目 5: 本文把 mma.sync 视为带子集同步的实数算术,对 layout 固定;对我们的 vendor-agnostic coopmat,可以类似"把 coopmat 的元素到调用的映射抽象掉,只要求整体矩阵级语义"。(这是我的推论,论文没有讨论 layout 实现定义。)
- 子项目 4: 不适用(实数);但可作为"实数层"的主证明,之后叠加另一层的浮点误差界(参见论文 02、03)。
- 可复用: Rust 实现 https://github.com/willtunnels/volta(论文给出);Agda 的 confluence 证明;其判定过程的可判定性定理(可移植到 Lean 作为规范化的正确性依据);Z3 对比实验提示: 含 exp 的恒等式不要交给通用 SMT,而对我们的纯线性/整数索引目标则 omega/bv_decide/SMT 够用。
- 差异: PTX 而非 SPIR-V;无内存模型细节;无多厂商;无 host 选择规则;"只检查 CTA 0"不能照搬。

## 值得细读的章节
- §3.2 (p.6-8) structured-CTA 假设与其经验依据。
- §4.1-4.3 (p.8-14) L 语言、竞争定义、Confluence 及 soundness/completeness 定理。
- §4.4 (p.14-16) 含 exp 等式的可判定性。
- §5 (p.16-18) Rust 实现与规范化细节。
- §6 (p.18-23) 表 1-9、越界发现、Z3 对比;§7 相关工作对竞争检测器的综述;§8 结论与异步原语的未来工作。

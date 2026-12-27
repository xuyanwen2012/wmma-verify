# Proving LLM-Generated GPU Kernels Correct and Safe: Floating-Point Verification in Lean and VerCors

页数: 20 页。通读: 正文 §1-§6、附录 A/B 主要部分;NeurIPS checklist 和参考文献只扫了。

## Citation
- Title: Proving LLM-Generated GPU Kernels Correct and Safe: Floating-Point Verification in Lean and VerCors
- Authors: Archibald Browne*, Eugene Lee*, Cristopher Salvi (Imperial College London; Logos Research)
- Venue/year: NeurIPS 2026 Workshop on AI for Verifiable Coding (页眉所示);arXiv 17 Oct 2026 (v1) [cs.PL]
- arXiv id: arXiv:2610.24548v1
- 代码: checklist 说代码随投稿提供给评审,"not otherwise publicly released"(没有公开仓库)。

## 一句话
一个 agent 框架: 用确定性的小型 CUDA-to-Lean 编译器把 LLM 生成的 CUDA kernel 变成 Velvet 方法,与 TorchLean 中的 PyTorch 规格在 Float32 上证明语义等价(cvc5 加 LLM prover),再由 VerCors 证明线程安全/无数据竞争;在 KernelBench 的 30 个问题上评测。

## 问题与动机
- KernelBench-Verified 显示 LLM kernel 可钻有限测试的空子。ProofWright 用 R/Z 推理且 CUDA 到 Rocq 的翻译由 LLM 完成(随机、未验证的验证目标)。作者要: (1) 在 IEEE Float32 上而非实数上推理,以捕捉特殊值差异;(2) 翻译确定性可审计。

## 方法
- 规格侧: torch.fx 抽图,经显式翻译表导入 TorchLean 的 NN.IR(Graph/Node 与 denotation);对本次 KernelBench 子集写了 30 个 spec module,并证明每个导入的 FX 图的 denotation 等于对应 TorchLean 规格。TorchLean 的张量对标量类型多态;Float32 的超越函数(exp 等)一律定义成 opaque 符号,不让 Lean kernel 里依赖机器编译代码。因此等价性对"该符号的任何解释"成立。
- kernel 侧: 一个小的确定性 CUDA-to-Lean 编译器: clang 抽 CUDA AST,规整成小 kernel IR,再翻译成 Velvet 方法(Dafny 式 `require`/`ensures`,`loom_solve` 生成 VC 并交给 cvc5)。编译器"假定 CUDA kernel 无竞争且其他方面安全",把并行执行替换为同步的顺序表示;被 barrier 分隔的区域建模为 phases。前置条件自动生成(数组长度、launch 维度、动态 shared 大小等);后置条件来自受信的参考规格(逐元素函数或索引式规格);输出大小保持、逐元素函数式后置条件、边界与"已算前缀"循环不变量由编译器发出。
- 证明: `loom_solve` 失败时调用 Prover agent(每轮 300 秒预算),可交互续证或往跨轮累积的 lemma 库加引理(每个新问题重置);所有证明与引理都用 Lean 的 axiom 检查审计(只允许 propext、Classical.choice、Quot.sound)。
- 安全: VerCors 对 Generator agent 写的 CUDA 注释(权限/契约)验证内存安全与无竞争。Generator 被要求推断"尽量弱的前置条件";论文承认只是鼓励,不保证。
- 流程: 每个问题最多 5 个"有效轮"(导入成功才算有效)。用 OpenCode 实现;全流程 CPU,无需 GPU。

## 证明了什么 / 可信基 (trusted base)
- 证明: 顺序化后的 kernel 在 Float32 下与 TorchLean 规格等价(含 NaN、-0.0 等特殊值);并且(分别地)VerCors 证明 kernel 的线程/内存安全。
- 需信任: CUDA-to-Lean 编译器(忠实性,论文自己强调 Lean 证明针对"adapted, sequential version",不是原 CUDA);无竞争假设是由 VerCors 另行承担的,二者之间的衔接靠人为约定;SMT 结果(cvc5 通过 loom_solve)被信任(他们提到 Lean-SMT 可做证明重构但未用);TorchLean 规格;超越函数在规格侧和 kernel 侧逐点一致(跨后端如 CPU 参考 vs GPU kernel 可能不成立);CUDA 编译器与硬件。"浮点验证从不依赖编译后的代码,总由 Lean kernel 检查"(摘要原话,但与上面 SMT 被信任并存,需要区分: 走 Prover 手工证明的由 kernel 检查,走 loom_solve 的依赖 cvc5)。

## 结果
- 30 个 KernelBench level 1-2 问题,分四族: Elementwise 11、Matmul 8、Gemm+epilogue 7、Reduction 4。
- GPT-5-fast: Joint(Lean 与 VerCors 同时通过) 11/30 (37%),Lean 18/30 (60%),VerCors 23/30 (77%)。Opus-5-fast: Joint 22/30 (73%),Lean 30/30 (100%),VerCors 23/30 (77%)。(Table 2;模型名称按论文原文。)
- 分族 Joint(GPT / Opus): Elementwise 6/11 与 11/11;Matmul 4/8 与 5/8;Gemm+epilogue 0/7 与 3/7;Reduction 1/4 与 3/4。安全轴两个模型通过的是同一批 23 题,在 matmul 与 gemm 族是瓶颈(结构化访问模式的内存安全注释最难写)。
- 总用时: GPT-5-fast 约 14 小时 / 131 轮;Opus-5-fast 约 9 小时 / 102 轮(流水线 wall-clock)。
- 捕获的语义差异: ELU 用 `__expf` 代替 `expf`(不同 opaque 符号,被拒);ReLU 对 -0.0 的行为(严格 `y>0` 写法返回 -0.0,而参考返回 +0.0,被拒);softmax 用 fmaxf(丢 NaN)而参考的 max 传播 NaN,GPT-5-fast 五次尝试都被拒。安全侧: matmul 例子里需要补上缓冲区长度 `\pointer_length` 并重述为循环不变量(kernel 本身没问题)。
- 附录 B.3: 反复出现的证明义务(如 `set_extend`: 写一格后逐元素后置条件保持,在 50 多个问题运行里重复证明;matmul 的单元素化为顺序累加循环;分段激活到 clamp/max 的桥接)说明需要更强自动化或标准库。
- 没有发现真实世界(非 LLM 生成)的 bug 数;只有单次 campaign,无方差。

## 局限
- 论文自述: 确定性编译器限制可表示的 CUDA 片段;没有硬件超越函数的语义,等价性以"两侧实现逐点一致"为前提;每个模型只跑一次 campaign、30 个问题、报原始计数,无方差。
- 我们的读法: 只处理朴素的、每线程一个输出的 kernel(30 题都是 KernelBench 的简单算子),没有 tensor core、没有共享内存分块、没有 split-K;"顺序化"假设无竞争,使得归约顺序/并行归约的浮点重排完全不在模型内(matmul 的求和顺序"是规格的一部分");论文没有任何关于归约乱序误差界的内容。证明对象不是 SPIR-V/PTX 而是源码级,编译器后端不在 TCB 外。

## 对我们项目的意义
- 子项目 4(误差界): 这篇的价值在于"Float32 的位级语义 + 超越函数 opaque"这种保持可靠性的做法;但没有误差界。我们若做 fp16/fp32 累加界,需要的是 FloatSpec、FLoPS、fp-lean 这类 Lean 浮点库(论文引用: FloatSpec https://github.com/Beneficial-AI-Foundation/FloatSpec 、fp-lean https://github.com/opencompl/fp-lean 、FLoPS),它们提供 IEEE 语义。这是我们可以去查的仓库,我没有拉取过其内容。
- 子项目 1/7: "确定性的小型 kernel 翻译器 + 契约自动生成(数组长度、launch 维度、输出前缀不变量)"与我们 Rust+rspirv 的方向一致;其设计理由(翻译器要小且可审计,而不是 LLM)直接支持我们的路线。Velvet + `loom_solve`(Dafny 式 VC + cvc5)可作为命令式小 kernel 的前端,也可参考 `omega`/`bv_decide` 之外的另一条自动化路径。
- 子项目 2: 规格形如 `∀k<gid, out[k]=spec(x[k])` 的"已写前缀"不变量可套用到 pack/unpack 和输出覆盖。
- 子项目 8: 他们把竞争/安全交给 VerCors(CUDA 级);对 GLSL/SPIR-V 没有现成工具,所以只能借鉴"两条轴分开(语义/安全)"的结构,不能直接复用。
- 不适用: tensor core、coopmat、多厂商、SPIR-V、host 侧选择规则。
- 可复用的具体物: TorchLean(torch.fx 到 Lean 的规格路径,可用来表达 conv2d 的参考语义,但是 TorchLean 对 conv2d 的覆盖本文没有说);"axiom 审计"(#print axioms)作为 agent 防作弊门;四族问题分类(逐元素/matmul/epilogue/归约)的证明形态差异。

## 值得细读的章节
- §3 (p.4-6): 流水线、超越函数 opaque 的论证、Velvet/CUDA AST Extraction、VerCors、与 ProofWright 的差异。
- §4 Table 2 (p.7) 与分析。
- §5 (p.8-9) 案例: -0.0、NaN 与 fmaxf。
- 附录 B (p.14-15 左右) 安全修复与反复出现的证明义务。

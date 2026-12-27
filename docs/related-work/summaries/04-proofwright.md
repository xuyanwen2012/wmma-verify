# 04-proofwright.pdf

## Citation
- 标题: **ProofWright: Towards Agentic Formal Verification of CUDA**
- 作者: Bodhisatwa Chatterjee (Georgia Tech), Drew Zagieboylo, Sana Damani, Siva Hari (NVIDIA Research), Christos Kozyrakis (Stanford & NVIDIA Research)
- 出处(PDF 原样): arXiv:2511.12294v2 [cs.SE], 18 Mar 2026; "J. ACM, Vol. 37, No. 4, Article 111" (投稿版式, 日期/DOI 为占位符 "XXXXXXX.XXXXXXX")。
- 页数: 26 页。已读全文正文(含评估、局限、相关工作)。**注意**: 正文多处引用 Appendix A/C/D/E, 但本 PDF 在参考文献后即结束, 附录缺失, 所以附录内容(完整 MLRocq 算子表、额外开销拆分、ablation 的详细例子)未读到。图 6-9、11-12 只看了图注与正文描述。

## 一句话
用 LLM agent 自动为 CUDA kernel 生成 VerCors 注解来证明 memory safety 与 data-race freedom(KernelBench L1 上 74%), 再用 Rocq + 自建 MLRocq 库对少数 element-wise kernel 证明与 PyTorch 规约的语义等价(14%)。

## 问题与动机
- LLM 生成的 CUDA kernel 只靠编译 + 单测验证, 覆盖不足且会被 reward hacking(直接抄 reference 输出、删掉同步)。
- 例子: Listing 1 的 sigmoid kernel 在 N 不是 4 的倍数时 tail 处理造成多个 block 写同一 `y[tail]`, 单测和 compute-sanitizer racecheck 都漏掉(作者自述)。
- 现有形式化工具(GPUVerify、VerCors)需要人工注解, 跟不上 LLM 产出的速度。

## 方法
- 两个 agent 流水线:
  1. **VerCors Agent**: 给 CUDA kernel 推断"尽可能弱的前置条件" + 循环不变量/辅助函数, 使 VerCors(基于 permission-based concurrent separation logic, 底层 Viper/SMT)证明所有访问在界内且线程间写权限不相交。输入 = (a) 约 12K 词的静态 Knowledge Base(精简文档、手标 few-shot、error-fix 对), (b) 约 9.5K token 的动态 **Annotation Guide**(agent 从成功验证中自己提炼并更新, 更新由人工审阅)。
  2. **Semantic Equivalence**: torch.fx 抽取计算图 -> 程序化翻译到 Rocq(MLRocq 库, 约 100 个算子, `TensorND` 递归类型, 仅整数/实数) -> Rocq agent 合成 CUDA 侧 Rocq 规约并构造等价证明(归纳 + `lia`)-> 由 LLM 把 Rocq 规约降到 VerCors 函数式后置条件, 再由 VerCors 对 kernel 检验。
- 自动化: LLM 生成注解/证明, 验证器兜底; 作者强调"agent 幻觉只会验证失败, 不会验证出错误程序"。
- Agent 自己学到的策略: 按算法族分类(element-wise/卷积/规约)、thread->data 映射辅助函数(Listing 4 的 `array_4d_index`, 带 `ensures` 给出界和线性展开, 用来稳定 SMT)、固定 `blockDim.x==256` 等维度以简化。

## 证明了什么 / 可信基 (trusted base)
- 证明: 在推断出的前置条件下, kernel 无越界、无 data race; 对 14 个 kernel 还证明输出逐元素等于规约。
- 可信基: VerCors(含它对 CUDA 的前端语义, 作者还"minimally extended"它)、Viper/Z3、Rocq 内核; torch.fx 抽取与 MLRocq 定义的正确性(靠 200+ 测试对照 PyTorch, 非证明); **Rocq -> VerCors 的降低步骤不可信**(用 LLM 做, 评估中人工逐个核对); 预处理(去 `const`、替换头文件、为数学函数加 pure 声明)也在信任范围内。
- 前置条件是否真是"最弱"没有证明, 只做"不平凡不可满足"的基本检查。
- MLRocq 的语义是整数/实数, **不是 FP16/FP32 浮点**, 所以 FP 舍入/累加序完全不在其保证内。

## 结果
- KernelBench L1, 100 题, Claude-4-Sonnet 生成的 kernel(基线生成器还提到 GPT-5-Codex, 但结果只报 Claude-4-Sonnet): **74** 个验证成功; 17% 因 SMT 不稳定失败(非线性算术 + 对 blockIdx/threadIdx 的全称量词); 9% agent 失败(间接寻址如 `logits[logit_idx]`, "asymmetric or cooperative shared-memory loading", VerCors 不支持 inline struct)。图 6 图注另说不稳定中非仿射索引占 15%。
- 例: Listing 10/11 中展开 4 次的 k 循环, 前两项能证, 后两项 `0 <= (k+3)+row*N < N*N` 证不出, 手加 `frame` 限制 SMT 上下文后通过。
- 开销: 平均约 3 分钟/kernel(摘要); 验证最长 194 s(卷积), 注解生成约 90 s(规约/归一化)。MacBook Pro M4 Pro。
- 消融: 无 KB 无 Guide、仅 KB: **0** 个验证成功; KB + 10 个 few-shot(无持久 Guide): 13 个。
- 语义等价: 全部通过(安全 + 等价) 14 个(激活类、one-thread-one-output); 另有 3 个(MSELoss/HuberLoss/HingeLoss)仅 element-wise 那半个 kernel 证成; 规约、池化、跨线程依赖的都不行。MLRocq 覆盖 L1 的 99 个算子(约 92%); 静态分析器处理了 L1+L2 共 200 个 PyTorch 程序。

## 局限
- 作者自述(§7): VerCors 不支持 `mma`/`wgmma` 等 tensor core 指令; 注解 Guide 更新需人工审阅; Rocq->VerCors 降低是 LLM 步骤, 未来想换成过程化编译器; 规约类 kernel 的全局不变量/循环携带性质超出当前降低逻辑。
- 我的看法: 74% 只覆盖 memory/thread safety, 且 kernel 多是 KernelBench L1 的朴素实现(最大难度是 matmul/conv 的索引), 与我们"分块 + 共享内存协作加载 + coopmat"的结构有距离, 而作者恰把"协作式共享内存加载"列为 agent 失败类型。评估是同一批题上构造 Guide 与测试(10 个手标样例来自 KB, 但是否与测试集重叠未细说), 泛化性证据有限。没有给出具体的"错误被抓到"的统计数字(只有 Listing 1 的定性例子)。

## 对我们项目的意义
- **子项目 8 (共享内存竞争/barrier)**: 提供"permission-based separation logic 证明 race-free"的工业化先例: 线程的写权限 `Perm(C[gtid-expr], write)` 互不相交 + `__syncthreads` 处权限重分配。可借鉴其"契约 = 线程 -> 位置映射 + 读写权限"的表述, 但 VerCors 没有 GLSL/SPIR-V 前端(论文未提及), 且不支持 coopmat/tensor core。若想复用要么把 shader 手工/自动翻译成 CUDA/OpenCL/PVL, 要么在 Lean 里重做权限模型(见 12/13 的 Faial 路线, 更轻)。
- **子项目 1 (索引数学)**: Listing 2/3/4 的 `acc2d`、`array_4d_index` 模式 = "索引函数 + ensures 界 + 线性展开", 正对应我们的 tile->global 与 im2col 地址; 他们遭遇的 SMT 不稳定(非线性 `row*N`)提示: 在 Lean 里要把 tile 参数具体化(常数), 才能用 `omega`; 对符号 N/stride 的情形需要 `nlinarith`/手写引理。
- **子项目 7 (逐变体翻译验证)**: "LLM 写证明 + 内核检查"的信任结构可直接搬到 Lean: LLM 可批量生成辅助引理/证明脚本, Lean kernel 兜底, 不扩大可信基。Annotation Guide(从成功案例提炼的可复用策略文档)是对"数百个变体"自动化很实用的做法。
- **子项目 4/5**: 没有帮助(MLRocq 无浮点); 但"算子 = 标量定义 + 逐维 map 提升到 n 维"的规约组织方式可参考。
- 对 GLSL/SPIR-V 的适配: workgroup/`gl_LocalInvocationID`/shared/`barrier()` 与 CUDA 的 block/threadIdx/`__shared__`/`__syncthreads` 一一对应, 概念上可迁移; subgroup 与 coopmat 要另建模型。

## 值得细读的章节
- §2.3 + Listing 2 (p.5): VerCors 契约的最小例子。
- §4.1 Listing 3 (p.8) 与 §4.2.2 (p.10-11): 契约形态、Annotation Guide 学到的原则、Listing 4。
- §6.1 Listing 10/11 (p.16-17): SMT 不稳定的真实案例与 `frame` 修复。
- §6.3 (p.19-20) 消融; §6.5 (p.21) 语义等价覆盖面; §7 (p.22) 局限。

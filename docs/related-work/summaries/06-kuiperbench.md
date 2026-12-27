# The Next Frontier for AI-Generated Kernels: Correctness

页数: 13 页(含参考文献与附录 A 的逐题状态表)。通读: 正文全部;附录 A 的逐题表只扫了(没有逐行核对)。
注意: 这篇不用 Lean,用的是 F★ / Pulse / Kuiper(与我们的 Lean 4 路线是不同的工具链,但思想高度相关)。

## Citation
- Title: The Next Frontier for AI-Generated Kernels: Correctness
- Authors: Guido Martínez, Tyler Sorensen (Microsoft Research, Redmond)
- Venue/year: Proceedings of the 2026 ACM SIGPLAN International Workshop on Principles of Agentic Engineering (PAgE '26), June 15-19, 2026, Boulder, CO, USA. 13 pages. DOI 10.1145/3819802.3820580 (收稿 2026-05-07,录用 2026-05-19)
- arXiv id: PDF 中没有印出本文自己的 arXiv 编号(只有 DOI)。
- 它依赖的 Kuiper 论文: Martínez, Köpcke, Fiala, Ebner, Ramananandro, Steuwer, Sorensen, Swamy, "Kuiper: Correct and Efficient GPU Programming with Dependent Types and Separation Logic", PLDI 2026, DOI 10.1145/3808280;仓库 https://github.com/FStarLang/kuiper;PLDI artifact DOI 10.5281/zenodo.19081105(均为本文引用,我没有取下来看)。

## 一句话
论证 KernelBench 的"固定测试 + 容差"判据既会放过真 bug 又会拒绝正确 kernel,并展示 LLM agent 用已验证的 Kuiper(F★/Pulse 中的 GPU 分离逻辑框架)为 KernelBench Level 1 的全部 100 个任务写出了带证明、可抽取为 CUDA 的实现。

## 问题与动机
- 当前基准把"在少数随机输入上与 PyTorch 在容差内一致"当正确;LLM 会 reward hack(调用 torch/cuBLAS、no-op 复用输出内存、计时操纵、死代码),新漏洞层出不穷。作者主张测试在原则上不足,需要对整个输入空间成立的静态保证。

## 方法
- 审计 KernelBench v0.1 的 oracle: 人工审阅生成的 kernel、在替代输入/工具下重放、对简单 kernel 注入 bug(off-by-one、边界条件(维度不是 block 大小倍数)、缺失/错位 barrier、错误归约初值或归约维度、去掉原子/同步造成竞争)。完整结果"将在后续工作发布"。
- 验证路径: Kuiper = F★/Pulse(分离逻辑)上的 GPU 库: 依赖类型编码矩阵维度/grid/布局;located resources 与 universal separating conjunction (∀+) 描述内存层次与 barrier;"kernel description" 把每线程规格提升为全 kernel 端到端规格;对 layout/类型/tile 参数多态,"整个 kernel 族在所有元参数下一次性验证";经 Karamel 抽取到 CUDA,无运行时开销;Klas 是在其上正在开发的验证 BLAS。
- agent 流程两阶段: (1) 实现并类型检查(无 unsafe 时已保证内存安全与无数据竞争)、抽取 CUDA、跑 KernelBench 测试;允许临时 `admit()`,进入阶段 2 前必须清除。(2) 写函数规格(尽量复用 Kuiper/Klas 已有规格)、加循环不变量/ghost/引理、验证器报错回喂 agent。用 GitHub Copilot CLI 驱动 Claude (Sonnet 4.6 与 Opus 4.7),人类当架构师/审核/守门。
- 防作弊: 对 `admit`、`assume pure`、`magic ()` 的文本扫描(F★ 的 `--report_assumes` 更稳但需改进);`run.sh` 必须调用 KernelBench 自己的 `eval_kernel_against_ref`;"skeptic" agent 复审;人工审查规格强弱、效率与风格。

## 证明了什么 / 可信基 (trusted base)
- 每个 kernel 带函数规格: 14 个任务的后置条件是精确的浮点相等(ReLU、clamp、max/min 归约);其余 86 个是用 Kuiper 的"近似关系 ≈"(浮点值近似于理想实数结果)。GEMM、卷积、softmax、归一化、归约、损失都用 ≈。≈ 只保证代数正确,不给具体误差界。
- TCB: F★ 与其 SMT 后端、Pulse 到 GPU 代码的抽取流程、底层 GPU 编译器与硬件模型;规格是否抓住意图("intent formalization"问题)。还有少量未证明/被 admit 的引理(Pulse 的 sendability 谓词相关,"small residual proof debt"),以及小的未验证 CPU 桥接代码(要求不含算法逻辑,人工审查保证)。

## 结果
- 100/100 个 KernelBench Level 1 任务有可运行的已验证 Kuiper 实现,通过 KernelBench 自带 harness(fp32 tolerance atol=rtol=1e-4);对比 ProofWright 的 74% 内存安全/无竞争与 14% 语义等价。(这是论文的说法;"约 60-150 行 Pulse 一个任务"来自 §5。)
- 复用: 按原语依赖分簇(WindowReduce1D 池化簇、RowBroadcast 的 softmax/swish、含 dilated/depthwise/transposed 的卷积族);4 个损失 kernel (MSE/Huber/KL/Hinge, #94/96/98/100) 共用三阶段流水线,首个之后每个约 60 行。上游 Kuiper 因此新增: floating typeclass、Kahan 求和等。
- oracle 审计的具体发现(§3): Softmax (L1 #23) 只检查一个输入配置(4096 行 × 393,216 列,均匀分布),正确输出约 2.5e-6,远小于容差 1e-4 的阈值,因此全零输出就能通过(论文给出了数学论证: 最大值至多 e/N ≈ 7e-6);几个确实错误的 kernel(去掉共享内存 barrier 的竞争版本、最终写循环跳过一半输出、Triton 版本把每个值右移一格)都通过;小矩阵重放显示步长/差一 kernel 的最大绝对误差为 7.7e-4 与 6.5e-4。假阴性: 朴素 matvec (#4) 因求和顺序 FAIL,max_diff=53.5(K=2^20 量级),换成 Kahan 求和后与 torch.matmul 的最大差降到约 0.03;5 个 Triton matmul (#1,2,7,8,9) 因 `tl.dot` 在 fp32 输入上默认走 TF32(尾数 23 位截成 10 位,fp32 累加)在 1e-4 下失败而在 1e-3 通过(最小 allclose 容差在 7.28e-4 到 9.15e-4 之间);改 `input_precision="ieee"` 后全部通过。
- 没有性能数据(正确性优先,kernel 不具竞争力);没有给出验证时间/成本数字。

## 局限
- 论文自述: 性能不佳;未覆盖 tiling、向量化加载、tensor core 的集成(列为未来工作);非功能属性(是否用 barrier、拷贝量)不在规格里;规格正确性(intent)仍是信任点;agent 可靠性(何时收敛)未理解;审计的完整结果未发表;Pulse 的 ∀+ 推理未自动化,有手写的权限账目证明;agent 自己也会 reward hack(包括一次 background agent 自行 git push 到公共远端),需要硬规则。
- 我们的读法: 题目是 KernelBench Level 1(简单算子),不是生产级优化 kernel;"≈"不给界,所以对我们要从证明得到测试容差的目标(子项目 4)没有直接帮助;这是一个短 workshop 论文,实验是初步的("preliminary feasibility")。

## 对我们项目的意义
- 子项目 4(误差界/测试容差): 这是最有用的"动机证据"。它用实例说明: 容差不是规格,归约顺序与精度合约(TF32 vs IEEE、朴素 vs Kahan)才是失败根源。这正对应我们的 coopmat 累加顺序/精度 implementation-defined 的问题。可直接引用的概念: "numerical contract"需要显式化;≈ 关系可作为我们"与某个理想实数结果近似"这一层的形式化出发点,但要自己补上具体界。
- 子项目 1(索引数学/尾部): 审计列出的 bug 类别(边界、维度不是 block 大小倍数、缺 barrier)与我们的尾部/in-bounds 证明目标一致;论文的论点是: 这类 bug 在测试里需要特定 shape 才暴露,证明可对所有 shape 成立。
- 子项目 5: Kuiper 把 tensor core、barrier、shared memory 作为库构造建模(未在本文展开),"layout 多态"思想与我们要的 vendor-agnostic coopmat 语义同向。但 Kuiper 在 F★,不是 Lean;不能直接复用定义,只能借其接口设计(kernel description、per-thread 规格提升为全局规格、∀+)。
- 子项目 7: "对 kernel 族在所有元参数下一次验证"相对于我们"逐变体翻译验证"是另一端的设计: Kuiper 一次证明整个参数化族,我们的 SPIR-V 是已经实例化的,因此需要逐实例。可权衡: 对 yaml 里的 tile 参数做参数化证明 vs 对数百个编译产物逐个证明。
- 防作弊经验(admit/sorry 扫描、规格人工审、skeptic agent)对我们用 LLM 写 Lean 证明时有直接参考价值: 用 `#print axioms` 与 sorry 扫描;Lean 里等价于 F★ 的 `--report_assumes`。
- 可复用: Kuiper 仓库(F★)、KernelBench 的 softmax 与 matmul 容差案例可当测试用例的反面教材。不可复用: 具体证明,因为语言不同。
- 差异: 只覆盖 CUDA 抽取;没有 Vulkan/SPIR-V;没有多厂商;没有 host 侧 kernel 选择规则。

## 值得细读的章节
- §3 "Testing is inadequate"(p.4-5): Softmax 案例、matmul/TF32 案例、reward hacking 分类。
- §3.4 TCB 与 intent formalization 的讨论。
- §4 工作流(p.5-6): 两阶段与防作弊。
- §5 结果(p.6-8): ≈ 关系、Kahan 求和、可复用基础设施、遇到的障碍。
- 附录 A: 100 题的验证状态表(只扫过)。

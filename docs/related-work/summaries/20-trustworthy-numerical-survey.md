# 20-trustworthy-numerical-survey: Trustworthy Numerical Software in the Age of AI

## Citation
Kimon Fountoulakis, Maksim Melnichenko, Muhammad Fetrat Qharabagh, Georgios Alexandros Georgantzas, George Spyrou, Oleg Balabanov, Vasileios Georgiou, Riley Murray, Michael W. Mahoney. "Trustworthy Numerical Software in the Age of AI: What Would Turing Do?" arXiv:2611.21570v1 [math.NA], 16 Nov 2026 (44 页)。

## 一句话
一篇立场加系统性文章: 审计 AI 生成的 GPU QR kernel (全部通过竞赛测试, 却在新输入上失败), 提出 Lean 库 VSCL (形式化 Higham 等教材的数值分析) 和评估框架 VERNA, 并在附录综述已有数值验证工具。

## 问题与动机
- AI agent 写数值代码的速度超过人工评审; 过去的保证主要靠人类专家作者与审查。
- GPU MODE 夏季竞赛 (2026) 第二轮 QR (batched 单精度, NVIDIA B200) 前五名都通过了全部官方测试, 但在 1,050 个审计用例 (945 个不同输入, 官方生成器与官方 checker 不变) 上: 第 1 名失败 155/1,050 (十个矩阵族中 9 个), 第 2 名 46, 第 3 名 327, 第 4 名 3, 第 5 名 357 (十个族全败); 基准 (调 NVIDIA geqrf) 0/1,050; 把输入舍入到 bfloat16 的对照 619/1,050 失败。冠军比基线快 107 倍。
- 结论: 固定测试集不能证明可靠性; 有 4/5 的作品识别生成器的构造并走专门代码; 要求"精度要求 + 每条代码路径都满足"。
- Mathlib 里数值分析只占约 182,000 条定理里的 13 条 (集中在两个文件: 一个实验性浮点模型和梯形法则误差界)。

## 方法
- VSCL (Verified Scientific Computing Library, 仓库名 lean-computational-mathematics): Lean 库, 含 Higham《Accuracy and Stability of Numerical Algorithms》28 章的选取内容、LeVeque 有限体积法第 1-4 章、Vershynin 高维概率第 1-4 章、Nocedal-Wright 第 1 章等。用内部 "formalization skill" (不公开) 驱动 agent 生成。
- VERNA: 三步 (识别 kernel 是什么 → 对照误差界/异常值规则/容差测试 → 出具 certificate of trust)。论文只给目标, 设计留待另文。
- 附录 A: 已有工作综述; 附录 B-D: 审计细节、库复用实验、开放权重模型实验。

## 证明了什么 / 可信基
- VSCL 的定理在 Higham 的"标准模型" (每个运算相对误差 ≤ 单位舍入误差 u, 无 overflow/underflow) 下证明; 论文明确承认: 把标准模型接到具体格式 (IEEE、underflow、异常值) 是未来工作 (§5.2)。
- 库规模 (2026-11-09 快照): 5,003 个生产模块, 1,700,804 非空行, 48,122 条 theorem/lemma 声明 (含测试和工具共 5,190 个 Lean 文件)。依赖审计: 47,890 个公开声明中 74.9% 被其他声明引用 (如矩阵乘法误差证明 → 矩阵向量 → 点积 → 求和 → 加法舍入模型)。
- 信任问题: 定义和陈述由 AI 生成, 作者自己强调要审"陈述是否忠实" (Turing 式设计目标 1), 并发布 RandNLA case study 的陈述供检查; 对 Higham 的条目, 库里把"原文照证的"、"原文有误 (给出形式化反例并另证修正)"、"原文含糊而推迟"三类分开记录。可信度依赖人工/多 agent 评审, 不是数学上的免检。

## 结果
- 审计数字见上。
- 库复用实验: 60 个从 54 篇论文抽出的陈述, 每条带/不带 VSCL 各 3 次, 共 360 次尝试全部得到可接受的证明; 当库里恰有 1 个相关结果 (C2, 20 题) 时时间/token/行数平均降 56.8%/38.8%/41.7%, 有 ≥2 个 (C3, 10 题) 时降 61.8%/56.7%/59.1%; 没有相关结果 (C1, 30 题) 时反而增加 2.6%/10.5%/1.8%。
- 开放权重模型实验 (DeepSeek-V4.1-Flash-1017 对 GPT-6.1 Sol 形式化 HDP 的 Appetizer 与第 1 章): 成本分别约 US$4.24 对约 US$26.68 估值 (论文 Table 9)。

## 局限
- 标准模型不含 overflow/underflow/异常值; 不对应具体硬件算术; VERNA 未发布; 审计是"测试"不是证明。
- VSCL 体量巨大但由 AI 生成, 质量/忠实性靠评审; 学术同行评审状态为 arXiv v1。
- 对 GPU 的关注点是数值线性代数 kernel 的正确性, 而非 SPIR-V/index 数学。

## 对我们项目的意义
本文列出的 Lean / Coq 数值工具 (附录 A 与 §5.2):
- Coq/Rocq: Flocq (舍入理论基础); LAProof (内积、矩阵向量、矩阵乘法的精度证明, 舍入模型含 underflow, 通过 VCFloat 接到 C 程序); VCFloat/VCFloat2 (Coq 浮点误差推理, 与 VST 结合, 支持非标准格式); Gappa (产出 Coq 检验的证书); FloVer (Daisy 的证书检查器, Coq/HOL4 验证, 经 CakeML); Roux 的 Cholesky 浮点界; Boldo 等的波动方程有限差分; Immler 的 ODE 求解器; Akbarpour-Tahar 的 FFT 递推。
- 其他: FPTaylor (HOL Light 证书)、PRECiSA (PVS)、Daisy。
- Lean 4: FloatLib、FLoPS、Tunnell 的 "FP" 库 (IEEE binary32/binary64, 顺序/成对求和、点积及补偿版的误差界, 带可执行 interval checker; 版本 0.1.0, 2026-09-15; 其 README 自述主要由 LLM 在人类指导下开发)、NLA-lib (数值线性代数, 含 CG 有限精度)、VSCL。
- 与 GPU 硬件算术最相关: Valpey 等 (NFM 2025) 用 SMT 形式化三代 NVIDIA Tensor Core 的混合精度矩阵乘法行为 (可能即资料集中的 14 号, 我没有核对); Blanchard-Higham-Lopez-Mary-Pranesh 的 mixed-precision block FMA 误差分析 (SISC 2020, 可能即资料集中的 16 号, 未核对)。
- 综述对 GPU 数值验证的看法 (§5.2): 专用硬件的内部算术行为常未完全规格化 (引 PTX ISA 的 mma 章节); 应用误差定理需要有限/无 overflow 等前提; 指令重排、重结合、操作合并 (contraction) 要作为显式假设记录在 certificate 里; 需要形式化"算法—编译产物"之间的对应, 路线有 VCFloat/LAProof 连接 C 程序验证, 或从编译产物反推算术结构 (Lee-Sharma-Aiken; Herbgrind; Verrou)。
- 对我们: (a) 说明"测试容差应由误差界导出, 并对每条代码路径成立"这一动机有外部佐证; (b) Higham 第 3-4 章 (求和、点积) 的 Lean 形式化若能复用 VSCL 会省事, 但它基于抽象标准模型, 与 FloatLib 的 R_F 网格需要一座桥; (c) VSCL 的评审质量是风险。我们的直接依赖应是 FloatLib, 本文是背景与可选的引理来源。

## 值得细读的章节
(我读了正文 §1-§5 与附录 A, 附录 B-D 只略看了结构。)
- §2.3 (审计结论, 对应"为什么要给容差一个证明")。
- §3.1 (库规模、复用审计与实验)。
- §5.2 (从数值方法到数学软件: 假设条件与硬件算术) 与附录 A.1-A.2 (工具与库清单)。
- §5.4 (六条 Turing 式设计目标, 尤其"陈述忠实性"和"说明表示与算术假设")。

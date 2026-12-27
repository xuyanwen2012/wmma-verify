# 14 — An SMT Formalization of Mixed-Precision Matrix Multiplication: Modeling Three Generations of Tensor Cores

## Citation
Benjamin Valpey (Univ. of Rochester), Xinyi Li (Univ. of Utah), Sreepathi Pai (Rochester), Ganesh Gopalakrishnan (Utah).
"An SMT Formalization of Mixed-Precision Matrix Multiplication: Modeling Three Generations of Tensor Cores". arXiv:2502.15999v1 [cs.AR], 21 Feb 2025. (PDF 页眉为 "B. Valpey et al.", LNCS 版式; 正文未印出会议/期刊名。)

## 一句话
用 cvc5/Z3 把 NVIDIA Volta/Turing/Ampere 的 HMMA 点积写成可执行、带参数的 bit-vector 模型, 并让 SMT 求解器自动生成"能区分不同硬件假设"的输入, 纠正了前人的结论: 累加不是 round-toward-zero 而是 **truncation**, 且 5 项累加器需要 3 个额外 carry-out 位。

## 问题与动机
- PTX 文档只说 "accumulation order, rounding, handling of subnormal inputs is unspecified"; Volta 白皮书只说 "FP16 乘积为 full precision, 用 FP32 加法累加"。
- 前人 (Fasi et al. 2021, Hickmann & Bradford 2019) 靠手工构造测试推断硬件行为, 费力且在新架构上要重做; 并且存在互相矛盾的结论 (RZ vs truncation; 2 vs 3 carry bits)。
- 目标: 参数化(可快速迁移到新架构)、可执行、可用于自动推理的形式模型, 并用它分析依赖 tensor core 的算法(Markidis 与 Ootomo-Yokota 的 FP32 误差补偿算法)。

## 方法
1. 观察: 对 HMMA 的 D = A·B + C, 只研究第一行/第一列/C 的第一个元素, 即一个点积 (假设所有输出位置行为一致; 本文未验证, 论文 15 的 Step 1 才验证)。
2. 把"硬件可能的设计选择"写成 SMT 性质 (Property 1..5): 乘法是否精确; 累加精度 (FP16 输入/输出时累加是否 FP32); 最终舍入模式; 累加顺序是否影响结果; 中间和是否 normalize; 需要几位 carry-out。
3. 让 cvc5 / Z3 (FP 理论 + 自己用 bitvector 写的"不做 normalization 的多项累加器", 因 SMT-LIB 的 FP 运算强制 IEEE normalize) 求出能区分两种假设的输入; 把输入送到真机, 看真机结果与哪个假设一致。
4. 例: Listing 1.1 里用 `fpMul` 在 FP16 与 FP32 下结果不同的 (a, b) 来检验乘积是否精确 (a=1.2587890625·2^-15, b=1.3681640625·2^-1, 精确积 1.4162635803222656·2^-17, 硬件给出精确值)。
5. 硬件: Titan V (Volta), RTX 2080 Ti (Turing), RTX A6000 (Ampere), CUDA 11.8; 求解器 Z3 4.8.9, cvc5 1.0.2; 求解机为 AMD EPYC 7502P。
6. 最终模型 (Algorithm 1, 括号内为 Ampere):
   1. FP16 逐对相乘, 结果在 FP32 中**精确**(11 bit × 11 bit 尾数 ≤ 24 bit, 不需舍入);
   2. 乘积与 FP32 化的 c 一起找最大指数;
   3. 每项 24(25) bit 尾数右移对齐, **多出的位直接丢弃** (Ampere 在 LSB 侧多保留 1 bit, 即先垫 1 位 padding);
   4. MSB 侧垫 3(4) 位 padding 防进位;
   5. 27(29) bit 整数尾数以**任意顺序**相加 (整数加法结合, 与顺序无关);
   6. normalize 到 FP32 (只在最后 normalize 一次);
   7. 丢弃高 3(4) 位 (和 Ampere 的最低 1 位);
   8. 输出 FP32 直接截断; 若请求 FP16 输出, 则对 FP32 结果做 **round-to-nearest** 到 FP16。

## 关键发现
- **乘法**: 精确 (FP16×FP16 → FP32 无舍入)。
- **累加精度**: 即使 C/D 为 FP16, 内部累加也是 FP32 宽度 (Property 1 的 SMT 输入已在真机确认); 不是 PTX 文档说的 "at least half precision" 的最低要求。
- **舍入模式 (累加)**: **不是 IEEE RZ, 而是 truncation**。原因: 对齐右移时被移出的尾数位直接丢失, 因此"有效减法且指数差 > 23"时等价于加 0。例: a=2^1, c=−2^-40, b=1: 严格 RZ 应得 2−2^-23, 真机得 2^1 (Table 3), 结果大于真值, 违反 RZ 的保证; 该现象只在 effective subtraction 出现, 这就是前人误判为 RZ 的原因。
- **FP16 输出的最终舍入**: RN (round-to-nearest), 且在 tensor core 内部完成, 不是软件做的 (SASS 里两条 `HMMA.884.F16.F16.STEP0/STEP1` 之间无其它指令, Listing 1.2; nvcc 11.3–12.4 一致), 修正了 Fasi et al. 的"软件舍入"说法。
- **顺序/normalization**: 结果与相加顺序无关 (Property 3); 中间和**不** normalize (Property 4); 所有移出位在 Volta/Turing 丢弃, Ampere 保留 1 位。
- **额外 carry 位**: 5 项累加 (Volta/Turing: 4 个乘积 + c) 需要 ⌈log2 N⌉ = 3 位, SMT 找到需要 3 位的输入 (cvc5 约 72.8 s, Z3 410.25 s 对应 "3 Carry Bits"), 真机确实给出 3 位的结果; 并证明 4 位等价于 3 位。Fasi et al. 只找到需 2 位的例子。Ampere 的 9 项累加理论上需 4 位, 但需要 17 个输入的查询 6 小时超时, 未证实 (cvc5 与 Z3 均 timeout)。
- **架构差异** (本文结论): Volta 与 Turing 数值行为相同 (4 项点积); Ampere 为 8 项点积 (8×8 块, HMMA.16816 取代 HMMA.884), 且多保留 1 个移出位。Ampere 上 `mma.m8n8k4` 不再走 tensor core, 而是编成一串 FMA (数值性质完全不同)。Hopper 只做了初步实验, 称"可能保留了更多对齐位"。
- **AMD / Intel**: 本文**没有** AMD 或 Intel 的测量结果。只在相关工作中提到 Li et al. (FTTN, CCGrid 2024) 研究过 AMD matrix cores; 无 RDNA/WMMA、无 Xe2/XMX/DPAS 内容。
- Ootomo–Yokota 案例: 用 SMT 找到 O-Y 算法 (在 tensor core 外做 RN 累加, 2^11 缩放残差) 误差**大于**更简单的 Markidis 算法的输入 (Table 5: a=(1.0009765625·2^-8, 1.326171875·2^-14, 2^-12, 2^-12), b=(1.998046875·2^-7, 1.4443359375·2^-7, 2^-12, 2^-12), c=2^-24; 真值 1+2^-23, Markidis 得 1+2^-23, O-Y 得 1.0; cvc5 < 5 分钟)。原因是 tensor core 内部不 normalize 反而保留了低位。这只说明"不是对所有输入都更准", 不否定其整体经验结论。

## 误差界公式
论文本身**没有给出解析误差界**, 给的是语义模型。可从模型直接读出 (属于我们的推导, 非论文原文):
- 设 N 个乘积 p_k = a_k b_k (FP32 内精确) 与 c, 令 e_max 为各项指数最大值, 则每项对齐后截断到 e_max−F 位 (Volta/Turing F=23, Ampere F=24 (多一位), 见论文 15 的 F 参数), 单项截断误差 < 2^(e_max−F), 共 (N+1) 项, 故
  `|fused_sum − exact| < (N+1) · 2^(e_max−F)` (单侧, 始终向零/向下方向偏)。
  注意: 这是相对于**最大项**的绝对误差, 不是相对于结果 — 大量抵消时相对误差无界。
- 最终 FP32 输出再截断一次 (≤ 1 ulp); FP16 输出为 RN (≤ 0.5 ulp_fp16)。

## 结果 (数字)
- Table 4 求解时间 (Z3 / cvc5): Exact Multiplication 0.55 s / 0.027 s; Exact Addition in FP16 27.59 s / 0.12 s; Rounding of Final Result 0.52 s / 0.008 s; Rounding of Accumulator 0.34 s / 0.017 s; Accumulation Order 9.87 s / 0.25 s; Normalization 9.63 s / 0.25 s; 3 Carry Bits 410.25 s / 72.793 s; 4 Carry Bits (Ampere) 均超 6 h。
- 输入个数: 精确乘/加/舍入 2 个 (FP16 则 4 个), normalization 与顺序 3 个, 3 carry bits 9 个, Ampere 4 carry bits 17 个。

## 局限
- 只有 NVIDIA Volta/Turing/Ampere, 只看 FP16/FP32; 无 AMD、Intel、Hopper 之后。
- 只研究输出矩阵的 (1,1) 元素, 不验证所有位置一致、也不对随机输入做大规模 bit-exact 差分验证 (论文 15 做了, 并给出与本文**不一致**之处, 见下)。
- 依赖"提出假设→求解器找区分输入"的人工建模步骤; 若真实硬件不在假设空间内就发现不了。
- Ampere 4 carry bits 未证实。
- 与论文 15 的冲突: 本文说 Turing = Volta (4 项, 丢弃所有移出位); 论文 15 的 Table III 给 Turing L_max=8, F=24 (与 Ampere 相同)。可能因为被测指令形状不同 (HMMA.884 vs 更大的 mma 形状), 但这是我的猜测, 文本里没有确认。对我们这是 NVIDIA 旧架构, 影响不大。

## 对我们项目的意义
- **FP16 输入 / FP32 累加变体**: 内部"融合求和"的精度有限 (F≈23–24 个小数位, 相对于该点积组里最大项), 单侧偏向零; 不能用 IEEE RN 的 γ_n·u 模型直接套, 应使用 "每个融合组: (N+1)·2^(−F)·最大项 + 输出 1 ulp 的 truncation" (见最终报告里的统一模型)。
- **FP16 累加变体**: 论文证明至少在 NVIDIA 上内部仍是 FP32 宽度, 只在每条 MMA 指令的输出处 RN 到 FP16 一次 → 误差来源是"每条指令一次 FP16 舍入 (u=2^-11)"而不是"每个乘加一次"。这比 PTX 文档的"至少 half precision"和论文 16 的 Table 2 (ū = u_fp16) 要乐观得多, 但我们不能假设 AMD/Intel 也如此, 必须测。
- **每厂商参数化**: 模型参数 = (L: 融合组长度, F: 小数位数, 对齐丢弃/保留的额外位, 输出舍入 ρ, 是否 normalize 中间和)。NVIDIA 取值见论文 15 Table III; 这里只提供 Volta/Turing/Ampere 的 (L, F) = (4,23) / (4,23) / (8,24)。
- **可以直接借用的微测试 (按本文方法)**:
  1. 乘积精确性: 取 FP16 的 (a,b) 使 FP16 乘积不精确, c=0 → 检查结果等于 FP32 精确积。
  2. 累加宽度 (FP16 acc): 取 a·b, c·d 都不能用 FP16 表示但和可表示 (Property 1), 看 FP16 累加结果是否等于 FP32 内部累加后再舍入。
  3. 截断 vs RZ vs RN: c=2^1, a·b=−2^-40 (有效减法, 指数差>F) → 结果 2 (truncation/RN) vs 2−2^-23 (真 RZ)。
  4. 输出舍入 (FP16 acc): 单项 a·b (其余为 0), 选使 RNE/RZ/RU/RD 到 FP16 结果各异的 (a,b), 可用 z3/cvc5 或 FP16 全空间枚举生成。
  5. 不 normalize / carry 位: 论文 5 项例子; 我们只需要知道上界, 可用论文 15 的 FusedSum 测试代替。
  6. 对"假设空间"之外的情况用论文 15 的随机差分验证补位。
- 用 SMT 自动生成区分输入的做法可以直接复用在 Vulkan coopmat 上 (把 PTX 换成 `OpCooperativeMatrixMulAddKHR` 的 SPIR-V compute shader)。

## 值得细读的章节
- §4.2 Rounding (truncation 论证与 Table 3), §4.3 (顺序、normalization、carry bits), §5 Algorithm 1 + Fig. 1 + Table 4, §6 (Table 5 与逐步演算, 展示"不 normalize 反而更准"的机理)。

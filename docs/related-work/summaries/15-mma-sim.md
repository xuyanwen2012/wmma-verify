# 15 — Bit-Accurate Modeling of GPU Matrix Multiply-Accumulate Units (MMA-Sim / CLFP)

## Citation
Peichen Xie, Shuotao Xu, Yang Wang, Fan Yang, Mao Yang (Microsoft Research).
"Bit-Accurate Modeling of GPU Matrix Multiply-Accumulate Units: Demystifying Numerical Discrepancy and Accuracy". arXiv:2511.10909v3 [cs.AR], 28 Sep 2026. 开源: https://github.com/microsoft/MMA-Sim (MIT)。附录里 artifact 名为 "MMA-Sim-MICRO2026-AE", 但页面未印出正式会议名。

## 一句话
提出 closed-loop feature probing (CLFP): 先黑盒探测 (求和树、精度、舍入、顺序、renormalization), 再用随机差分测试 bit-exact 验证并迭代修正, 为 NVIDIA Volta→RTX Blackwell 与 AMD **CDNA1–3** 的全部浮点 MMA 指令给出首个 bit-accurate 模型 (MMA-Sim), 并据此量化误差来源。

## 问题与动机
- 不同厂商/代际的 MMA 即使输入逐位相同输出也不同, 且有精度瓶颈: 例如 FP8 在 Hopper 上累加精度不足影响训练 (DeepSeek-V3 报告), CDNA2 对 FP16 子正规数 flush-to-zero 导致 PyTorch 训练不收敛。
- 前人 (feature probing) 的缺陷: (1) 从 API 而非指令级推断, 把软件行为误认为硬件行为 (例: Hickmann 把软件决定的 reduction 顺序当硬件; Fasi 把 FP16 输出舍入当软件); (2) 特性集不全 (是否 renormalize 乘积、求和顺序、溢出/下溢); (3) 没有 bit-level 验证 (Hickmann 认为 FP32 子正规数被当零, 后被推翻)。

## 方法
CLFP 五步 (论文 Fig. 1), 对每条 MMA 指令:
1. **确定性与跨位置一致性**: 随机生成 2K+1 个数 (a_0..a_{K−1}, b_0..b_{K−1}, c), 令所有 (i,j) 位置用同样的 a_k、b_k、c, 若输出 d_{ij} 逐位全等 → 可简化为单个点积 d = c + Σ a_k b_k (所有被测指令都通过)。
2. **求和顺序与元数 (summation tree)**: 改自 FPRev。取大数 U=2^eu 与小数 v=2^ev, 使 (K−1)v ± U = ±U。对每个 0≤i<j≤K 令 p_i=U, p_j=−U, 其余 =v (p_K=c)。输出 d^(i,j)/v 即"未被 U 吞掉的项数", 全部 (i,j) 唯一决定求和树。扩展: FPRev 假设融合求和是 limited-precision (FusedSum_LP(U, m1 v,…, −U)=0, 式 8), 但高精度融合求和 (HP) 满足 FusedSum_HP = Σ m_k v (式 9), 会让 FPRev 失效 (如 CDNA1 `mfma_f32_32x32x4bf16`), 因此加条件检查区分 LP/HP。
3. **探测细粒度算术特征 (Feature-Probing Tests, FPT)**:
   - FPT1 求和精度: 对每个二元加法用 Add(U, ε), 反复减半 ε, 直到 d ≠ U+ε → 精度为 eu − log2 ε − 1 个小数位; 对 n 元融合求和用 FusedSum(U, −U, ε)。
   - FPT2 舍入模式: 四组输入 U+1.5ε, U+0.5ε, −U−1.5ε, −U−0.5ε → 判 RU/RD/RZ/RA/RN; 若 RN 再用 U+ε, U+3ε, −U−ε, −U−3ε 判 tie 规则 (RNU/RND/RNZ/RNA/RNE/RNO)。
   - FPT3 融合求和内部顺序: 令 v=ε 重做 Step 2 的测试。
   - FPT4 乘积 renormalization: 把 ±U 换成 ±1.5×1.5×2^eu, 若 FusedSum(U,−U,2ε) 仍为 2ε 说明乘积未 renormalize (指数不变)。
   - 其它: 子正规数支持等二值特征。
4. **验证**: 对模型与硬件做随机差分测试, 输入三类: 常见分布 (N(0,1)、均匀、N(0,1)+Bernoulli(0.001)·N(0,10²))、大条件数 (Σ|p_k| ≫ |Σ p_k|)、随机比特流 (含子正规/inf/NaN, 实际最有效)。
5. **失败则转为新 FPT 并修模型** (minimum-failing-subset reduction: 把失败用例逐个置零缩到 2–4 个元素, 再调指数/翻转最低位等)。
- 实现: Python 的 MMA-Sim; NVIDIA 用 CUDA + inline PTX 并验证 PTX→SASS 映射; AMD 用 HIP + 指令 intrinsic。GPU 加速后 Step 4 由 10–20 小时 (100 万测试) 降到约 1 小时; 每条指令总建模 2–12 小时 (Table I), 多数 0–1 次修正, 最复杂的 CDNA3 FP8 指令修正了 10 次。
- 测试硬件: V100, T4, A100, RTX 4090, H100, B200, RTX PRO 6000 Blackwell; MI100 (gfx908), MI250X (gfx90a), MI300X (gfx942)。

## 关键发现
基本运算 (elementary ops) 与模型类型 (Table II): FTZ-Add/FTZ-Mul (CDNA2 FP16/BF16), FMA (所有 FP64; AMD 的 FP32), 及五六种 FDPA (fused dot-product-add):
- **E-FDPA** (CDNA1 BF16/FP16): 无限精度求和, 一次 RNE 到 FP32。
- **T-FDPA** (绝大多数 NVIDIA 混合精度指令), 参数 (L, F, ρ), 步骤: (1) 精确的未 renormalize 乘积 (定点有符号尾数积, 指数相加); (2) L 个乘积与 c 一起以 e_max 对齐, **每项 RZ (截断) 到 F 位小数**, 定点精确求和; (3) 按 ρ 转成输出格式。
- **TR-FDPA** (CDNA3 TF32/BF16/FP16): 先对 L 个乘积 (不含 c) 做 e_dot 对齐并 RZ 截断到 F 位, 求和 T; 再把 T 与 c 以 e_max 对齐并**向下舍入 (RD, 非对称)** 到 32 位以上/F 位小数后相加, 归一为 E8M31 (RD), 最后按 ρ 转出。
- **GTR-FDPA** (CDNA3 FP8): 偶/奇下标两组分别求截断和, 再 RD 合并 (含额外截断条件)。
- ST-FDPA / GST-FDPA: 带 MX 缩放因子的 FP8/6/4、MXFP4/NVFP4 (与我们无关)。

**按架构的参数 (Table III, FP16 输入)**:
| 架构 | 模型 | FP32 输出 (L, F, ρ) | FP16 输出 |
|---|---|---|---|
| Volta | T-FDPA | (4, 23, RZ_FP32) | RNE_FP16 |
| Turing | T-FDPA | (8, 24, RZ_FP32) | RNE_FP16 |
| Ampere / Ada | T-FDPA | (8, 24, RZ_FP32) | RNE_FP16 |
| Hopper / Blackwell / RTX Blackwell | T-FDPA | (16, 25, RZ_FP32) | RNE_FP16 |
| CDNA1 (MI100) | E-FDPA | 无限精度, L=4 (FP16), 2 (BF16), RNE_FP32 | n/a |
| CDNA2 (MI250X) | FTZ-MulAdd | L=4 (FP16; BF16 非 _1k 为 2, _1k 为 4), 成对 FTZ-Add 后顺序加, RNE_FP32 | n/a |
| CDNA3 (MI300X) | TR-FDPA | (8, 24, RNE_FP32) (L = 16 字节/输入字节数) | n/a |
- L_max 是融合组长度; K>L 时按 K/L 个 FDPA **顺序链接** (d ← FDPA(a_{k..k+L−1}, b_{k..k+L−1}, d))。
- FP64/FP32 MMA 在各厂商均是 FMA 链 (RNE 默认, NVIDIA 可配 RZ/RU/RD), 因此跨架构一致。
- 特殊值: T-FDPA 等的 NaN 编码、c=0 被当 0.0×2^(−108−F) (FP32) 或 0.0×2^(3−F) (FP16)。
- FP8 (QMMA/QGMMA, Ada/Hopper): F=13, ρ=RZ_E8M13 (FP32 输出时) → 比 FP16 路径精度低 2^(24−13)=2048 或 2^(25−13)=4096 (求和) 与 2^(23−13)=1024 (输出舍入)。
- Table IV 的统一示例 (a=(−2^13,−0.5,−0.25,−0.125,0…), b=(2^10,1,1,1,0…), c=2^23, 精确结果 −0.875): FP16 指令 Volta 0.0, Turing −0.5, Ampere −0.5, Ada −0.5, Hopper −0.75, Blackwell −0.75, CDNA1 −0.875, CDNA2 0.0, CDNA3 −0.5。跨厂商最多出现 6 个不同值 (0.0, −0.375, −0.5, −0.75, −0.875, −1.0)。
- **AMD**: 只有 **CDNA1–3 (MFMA)**。**没有 RDNA (含 RDNA3/780M) 的 WMMA 结果**, 也没有 Intel (Xe2/XMX/DPAS) 结果。
- 精度瓶颈 (Table VI): CDNA2 FP16 输入 FTZ (子正规 <2^-14 被置零); Ada/Hopper FP8 小 F 与 RZ_E8M13; 所有 NVIDIA FP16 输出的 RNE_FP16; CDNA3 的非对称 (RD) 导致偏置 (Φ(−A,B,−C) ≠ −Φ(A,B,C))。

## 误差界公式
Table V (每个基本运算的误差来源与上界, e_max 为融合组里最大项的指数, 绝对误差):
- FTZ-Add / FTZ-Mul: 加/乘舍入 ≤ 0.5 ulp (FP32 = 0.5·2^(e_result−23)); 输入 FTZ ≤ 2^-14 (FP16) 或 2^-126 (FP32/BF16); 输出 FTZ ≤ 2^-126。
- FMA, E-FDPA: 仅输出舍入, ≤ 0.5 ulp (RNE) 或 1 ulp (其它模式)。
- T-FDPA 及其它 FDPA: 融合求和 `≤ (L+1) · 2^(e_max − F)`, 加输出舍入 (RNE: 0.5 ulp, RZ: 1 ulp)。
- 各误差**加性累积**。
- 假设: 误差界相对于**组内最大项** (e_max), 而不是结果; 且本文给的是单个指令/FDPA 的界, 没有给出 K 方向链式累加的总界、也没有概率界。
- 偏置示例: CDNA3 的 RD 模型下 δ_RD 分布整体偏负; 把 RD 换成 RZ 后对称 (Fig. 3, A,B ~ 1000·N(0,1), C ~ N(0,1))。

## 结果 (数字)
- 建模时间 Table I: Step 1 约 5 分钟, Step 2 <1 分钟, Step 3 <1 小时 (人工), Step 4 约 1 小时, Step 5 约 4 小时 (人工); 总计 2–12 小时/指令。
- 变通方法效果 (128×128×128 GEMM 示例):
  - CDNA2 FP16 FTZ: 把输入放大避免子正规 (A~N(0,0.001²) 放大后再缩小输出), MSE 相对 FP64 从 7.632e-9 降到 1.591e-18。
  - CDNA3 偏置: 用 C=0 的 MMA 再用普通 FP32 单元加 C, 平均偏差由 −1.352e-6 变为 +7.467e-8 (FP16 输入 N(0,10²))。
  - NVIDIA FP16 输出改为 FP32 输出: MSE 由 0.247 降到 4.481e-8 (若 FP32 结果再转回 FP16 则 0.0551)。
  - FP8 改用 FP16 MMA: MSE 由 0.0103 降到 5.569e-11。

## 局限
- 只有指令级 NVIDIA 与 **CDNA** AMD; 没有 RDNA3 WMMA、没有 Intel、没有 Vulkan coopmat 层 (Vulkan 的 coopmat 到 HW 指令的映射、分块、K 拆分由驱动决定, 本文无法说明)。
- 模型是**经验的黑盒** (不是对 RTL 的证明); bit-exact 是在随机(含随机比特流)测试上验证的, 没有形式化证明。
- 没有给出 K 方向的总误差界, 也没有概率分析。
- 与论文 14 在 Turing 上不一致 (见论文 14 摘要); 论文 15 更新且做了大规模差分验证, 但 14 在 Ampere 的"保留 1 个移出位 (F=24)"与 15 的 F=24 吻合, Volta 的 F=23 也吻合。
- CLFP 目前半自动 (Step 3 的模型构造、Step 5 为人工)。

## 对我们项目的意义
- **FP16 输入/FP32 累加 (NVIDIA)**: 直接用 T-FDPA 的 (L, F, ρ)。对 Ada (4070 Ti, 如果 Vulkan coopmat 走 HMMA.16816): L=8, F=24, RZ。K=16 的 coopmat 对应 2 个链式 8 项融合组。每组误差界 (L+1)·2^(e_max−F) + 输出 1 ulp。
- **FP16 累加 (NVIDIA)**: 内部同样 F=24 融合求和, 但每条 MMA 指令输出处 RNE 到 FP16 (u=2^-11)。因此 FP16 累加误差主要是"每条 MMA 一次 2^-11 的相对舍入"×(K/K_inst) 次; 另外要考虑 FP16 溢出 (65504) 与 FP16 子正规 (绝对误差 ≥2^-25)。
- **AMD 780M (RDNA3)、Intel B580 (Xe2)**: 本文无数据。不能假设与 CDNA3 (TR-FDPA, RD) 或 NVIDIA 同构。需要用本文的 CLFP 测试集在 Vulkan 上重做 (见下)。保守封包: F ≥ 23 (所有被测 FP16 路径都满足: Volta 23, Turing/Ampere/Ada/CDNA3 24, Hopper+ 25, CDNA1 无限, CDNA2 为 RNE 的 FP32 加法), L ≤ 16, ρ ∈ {RZ, RNE}; 但这是从已测数据外推到未测的 RDNA3/Xe2, **需要测量确认**。注意 CDNA2 式的"输入 FTZ"若在 RDNA3 出现, 会在 FP16 子正规输入处带来 2^-14 量级的绝对误差。
- **每厂商参数化 (Lean 里的结构)**: `structure MmaModel := (L : ℕ) (F : ℕ) (ρ_out : RoundMode) (internalRound : RoundMode) (renormProduct : Bool) (ftzIn : Bool) (ftzOut : Bool) (chainOrder : ...)`; 融合组内顺序无关 (定点加法), 组与组之间顺序链接。
- **要在我们 GPU 上测的 (按本文 FPT 设计微测试)**: 见本文"方法"中的 Step 1–5; 具体清单见最终报告的 hardware probe 列表。核心:
  1. Step 1 一致性: 同一 a_k, b_k, c 铺满整个 16×16 tile → 所有输出逐位相同?
  2. Step 2 求和树 (FPRev + HP/LP 判别): K=16 的单条 coopmat op, 和链式多条 op, 找融合组边界 L。
  3. FPT1: FusedSum(U, −U, ε) 的最小 ε → F。
  4. FPT2: U+1.5ε / U+0.5ε / −U−1.5ε / −U−0.5ε → RZ/RN/RD; 对称性 Φ(−A,B,−C) = −Φ(A,B,C)。
  5. FPT4: 乘积 renormalize。
  6. 子正规/FTZ/inf/NaN, FP16 acc 的输出舍入与溢出。
  7. Step 4: 与 Python 模型随机 bitstream 差分 10^6 次。
- 开源 MMA-Sim 的 Python 模型可作为 Lean 模型的参考实现/测试 oracle (NVIDIA 路径可直接用)。

## 值得细读的章节
- §III (CLFP 方法, 公式 4–9, FPT 1–4), §IV-A 的 Algorithm 7 (T-FDPA) 与 Algorithm 10/11 (TR/GTR-FDPA), Table III (全部参数), §V (Table IV 讨论), §VI-A/B (Table V、VI 误差来源与瓶颈)。

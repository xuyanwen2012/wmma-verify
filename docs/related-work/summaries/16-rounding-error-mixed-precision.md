# 16 — Deterministic and Probabilistic Rounding Error Analysis for Mixed-Precision Arithmetic on Modern Computing Units

## Citation
Sahil Bhola, Karthik Duraisamy (Dept. of Aerospace Engineering & Michigan Institute for Computational Discovery and Engineering, University of Michigan).
"Deterministic and Probabilistic Rounding Error Analysis for Mixed-Precision Arithmetic on Modern Computing Units". arXiv:2411.18747v1 [stat.CO], 27 Nov 2024.

## 一句话
把 Higham 的 backward-error 框架 (确定性 γ_n 与 variance-informed 概率版 γ̃_n) 用到 FMA、mixed-precision FMA (MPFMA) 和 NVIDIA Tensor Core 的分块矩阵乘上, 得到 TC 的 forward error 公式, 并在 H100/cuBLAS 上验证 (概率界约比确定性界紧一个数量级, 但两者都比真实最大误差高约 10^5 倍)。

## 问题与动机
- 低精度/混合精度硬件使舍入误差变大; 经典最坏情形界 γ_n = nu/(1−nu) 随 n 线性增长, 在大规模下过于悲观。
- 把舍入误差当作 i.i.d. 随机变量可得到 ∝ √n 的概率界。
- 作者想为 FMA、MPFMA、Tensor Core 给出可用的确定性与概率误差界。

## 方法
1. 浮点模型: fl(z) = z(1+δ)^ρ, |δ|≤u, ρ=±1, u = ½ β^(1−p) (IEEE FP16 p=11, FP32 p=24, FP64 p=53)。
2. **DBEA** (Lemma 2.1): ∏(1+δ_i)^{ρ_i} = 1+θ_{nu}, |θ_{nu}| ≤ γ_{nu} = nu/(1−nu) (需 nu<1)。
3. **VIBEA** (Lemma 2.2, 引自 [23, Thm 3.4]): 若 δ_i i.i.d. 服从 U[−u,u] (且 u ≤ 1), 则对 λ ≥ 0, |θ̃| ≤ γ̃_{nu}(λ) 以概率至少
   `p_b(λ,u,n) = 1 − 2 exp( − λ² n u² / ( 2 (σ² + λ √n u² / (3(1−u))) ) )`, σ² 的表达式见论文 (我看到的文本里 γ̃_{nu}(λ) 本身的定义没有给出, 论文引自 [23]; 实验里 λ 的取值也没在我读到的正文中说明)。
4. MPFMA 模型: a,b 为 low precision (u_low), c 为 high precision (u_high); 乘积在 t̃ (ũ) 中**精确** (FP16×FP16 的 ≤20 位有效数可被 FP32 的 23 位尾数容纳); 累加在 t̄ (ū) 中舍入; 输出格式 u_FMA。
5. Tensor Core: D = C + AB, 块 b1×b2×b (Volta 为 4×4×4), 分块算法 Algorithm 1: 按块顺序 D_ij ← fl_{u_FMA}(D_ij + Ã_ik B̃_kj); 块内按"从左到右"逐元素累加建模 (ū)。
6. Table 2 (TC 的单位舍入): FP16 A,B + FP32 C,D: (u_low, u_high, ũ, ū, u_FMA) = (u_fp16, u_fp32, u_fp32, u_fp32, u_fp32); FP16 A,B + FP16 C,D: (u_fp16, u_fp16, u_fp32, **u_fp16**, u_fp16)。引用的 NVIDIA 文档: "FP16 C/D 时累加至少是 half precision"。

## 关键发现
- 对 FMA: 无表示误差时 DBEA 与 VIBEA 给出同一个界, 因为只有一次舍入。
- 精度转换 (FP32→FP16) 的表示误差是 MPFMA 误差的主项 (相对 FMA, 最大误差约 O(10^4) 倍, 论文称此代价换来约 2 倍性能)。
- TC 的确定性界相对 [Blanchard et al. 2020] 多了一个 n−1 的因子, 因为本文假设乘法无误差 (见公式)。
- 概率界对少量运算反而比确定性界松 (MAC 实验), 对大规模 GEMM 才紧约一个数量级。
- 论文用的是**标准 IEEE 舍入模型** (|δ|≤u, 且对概率版还假设 δ 零均值 i.i.d.), 没有涉及硬件实际的 truncation/RZ 与对齐丢位 (论文 14/15 的内容)。论文 17 指出: 在 RZ 下 "零均值" 假设对非零均值数据不成立, 概率界会失效。
- **AMD/Intel**: 完全没有 (只有 NVIDIA TC, 实验只在 H100 上)。

## 误差界公式
(记 ‖·‖ 为逐元素绝对值, 所有界都是**相对 |A||B|** 或 |AB| 的 componentwise 形式)

- FMA (Lemma 3.1 / eq. 4): `|ẑ−z|/|z| ≤ u (|a||b| + |c|)/|ab+c|`。
- FMA 含表示误差 (Lemma 3.2): `|ẑ−z|/|z| ≤ [ (u + γ_{2u} + uγ_{2u})|a||b| + (2u+u²)|c| ] / |ab+c|`; 概率版 Lemma 3.3 把 γ_{2u} 换成 γ̃_{2u}。
- MPFMA 无表示误差 (Lemma 3.4, eq. 5): ζ ≜ ū + u_FMA + ū u_FMA, `|ẑ−z|/|z| ≤ ζ (|a||b|+|c|)/|ab+c|`。
- MPFMA 有表示误差 (Lemma 3.5): `[ (γ_{2u_low} + ζ(1+γ_{2u_low}))|a||b| + (u_high + ζ(1+u_high))|c| ] / |ab+c|`; 概率版 Lemma 3.6 同形, 用 γ̃。
- **TC 矩阵乘, 输入已是 low precision (Theorem 3.7)**: 设 D=AB, 内维 n, 块 b, 块数 q = n/b:
  `|D̂ − D| / |D| ≤ ( γ^{ū}_{n−1} + γ^{u_FMA}_{q} + γ^{ū}_{n−1} γ^{u_FMA}_{q} ) · |A||B| / |AB|`
  (论文原式把 |A||B|/|AB| 写成逐元素比; q 的下标写成 "q u_FMA" 即 γ_{q·u_FMA}=q u_FMA/(1−q u_FMA))。
- **TC, 输入需从更高精度转 low precision (Theorem 3.8)**: `≤ (2u_low + u_low² + ζ(1+u_low)²) · |A||B|/|D|`, ζ ≜ γ^{ū}_{n−1} + γ^{u_FMA}_{q} + γ^{ū}_{n−1} γ^{u_FMA}_{q}。
- **概率版 (Theorem 3.9 / 3.10)**: 同样的式子把 γ 换成 γ̃, 以概率至少 `1 − m·t·Σ_{i=1..q} Σ_{j=(i−1)b+1..ib} (2 − p_b(λ,ū,c1) − p_b(λ,u_FMA,c2))` 成立 (c1 = b−((j−1) mod b)+b(q−max(2,i)+1), c2 = q−i+1; m×t 为输出大小)。
- 假设汇总: (a) 乘积在 t̃ 中精确; (b) 每次累加舍入为 IEEE 型 |δ|≤ū (RN 或至少 |δ|≤ū 的模型); (c) 块内从左到右逐个累加; (d) 块间按 k 顺序累加; (e) 概率版: δ i.i.d. 且零均值均匀分布; (f) nu<1。
- 注: 因为 (c), 论文把块内每个乘积的加法都当成一次舍入 (系数 n−1 而非 n/b), 这比"块内融合"的真实硬件 (论文 14/15) **保守得多**。对 FP16 累加, 由于 Table 2 设 ū = u_fp16, γ^{ū}_{n−1} 在 n ≥ 2048 时 (n−1)·2^-11 ≥ 1, 条件 nu<1 不满足, 界无意义。

## 结果 (数字)
- MAC 实验: a,b,c ~ U[1,2]; 确定性界对 FMA 与 MPFMA 都比概率界紧 (运算次数少时概率界反而松); MPFMA 最大误差比 FMA 约大 10^4 量级; 算术强度 (Flop/Byte): MAC 无 FMA 0.00995, 有 FMA 0.00989, MPFMA 0.02442; Flops/s 0.00004, 0.00004, 0.00008 (≈2×)。
- 矩阵乘实验: H100 + cuBLAS (`cublasGemmEx`, A,B 为 CUDA_R_16F, 计算类型 CUDA_R_32F, Listing 1 中 C 的类型也写成 CUDA_R_16F), m=2^10, t=2^15, n=2^3, 元素 ~ U(−1,1)。最大 forward error 约 O(10^-2); DBEA 界约 u_fp32 × 10^11 ≈ O(10^2); VIBEA 界 O(10^1)。VIBEA 比 DBEA 紧约一个数量级, 但两者对真实最大误差都高估约 O(10^5)。
- (注意: 摘要写数据为 U(−1,1), 结论写 U(0,1), 论文内部不一致; 我没法判断实验到底用的哪一个。)

## 局限
- 误差模型是教科书式 IEEE 舍入模型, 与论文 14/15 揭示的真实硬件 (truncation 对齐、融合求和、单侧偏) 不一致; 因此 Theorem 3.7 对 NVIDIA 仍是合法**上界**(多数情形下偏松), 但概率版的 i.i.d. 零均值假设在 RZ/truncation 下不成立 (论文 17 的结论)。
- 实验的 forward error 以相对 |D| 度量, D 接近 0 时比值爆炸, 所以界与实测差 10^5; 更合理的度量是相对 |A||B| (论文 17 的做法)。
- 只考虑 NVIDIA; 块内逐个累加的建模对 b>1 的融合硬件过于悲观; 没有处理 split-K (块间顺序/并行归约)、子正规数、溢出。
- 概率界的 γ̃ 与 λ 的具体取值、p_b 的数值在正文中没有展开。
- 摘要与正文的数据分布描述不一致 (见上)。

## 对我们项目的意义
- **FP16 输入 / FP32 累加**: 可用 Theorem 3.7 的形式 (γ^{ū}_{n−1} + γ^{u_FMA}_{q} + 交叉项), 令 ū=u_fp32 (RN 为 2^-24; 考虑 truncation 应取 2^-23, 见论文 14/15), u_FMA=u_fp32。它是**可证、保守**的 Lean 目标。但应改进块内项: 用论文 15 的"融合组"模型把 γ_{n−1} 替换成 (K/L)·((L+1)2^{−F} + 2^{−23}) 量级 (见最终报告)。
- **FP16 累加**: 表 2 的 ū=u_fp16 与 NVIDIA 实测不符 (论文 14/15 证明内部是 FP32 宽度, 每条指令输出才舍入到 FP16), 若直接套用, n≥2048 就失效。应改为 "ū≈2^-23 (融合内部) + 每条 MMA 指令一次 u_fp16": γ_q^{u_fp16} 的 q = K/K_inst。但**这是 NVIDIA 数据**, AMD/Intel 的 FP16 累加是否同样仅在输出舍入需测。
- **概率界**: 不要用于 coopmat 累加 (RZ/truncation 破坏零均值); 可以谨慎用于 split-K 合并着色器里的 FP32 RN 加法 (merge 是普通 shader 加法)。
- **测试容差**: 采用论文 16/17 一致的 componentwise 形式 `|ĉ_ij − c_ij| ≤ B · (|A||B|)_ij`, 不要用相对 |c_ij|。
- **要测的**: 本文没有测量; 它的价值是**公式形状**。需要测量的是 ū (有效内部单位舍入) 与 u_FMA, 用论文 14/15 的探针确定。

## 值得细读的章节
- §2 (Lemma 2.1/2.2, 即 Higham 的 γ 与概率 γ̃), §3.2 (MPFMA, 以 ζ 合并两次舍入), §3.3 (TC 的 Algorithm 1 与 Theorem 3.7–3.10 的推导) 以及 Table 2 (各变体的单位舍入取值)。§4.2 的实验与结论 (界与实测相差 10^5)。

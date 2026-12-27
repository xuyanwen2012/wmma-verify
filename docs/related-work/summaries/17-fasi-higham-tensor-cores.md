# 17 — Matrix Multiplication in Multiword Arithmetic: Error Analysis and Application to GPU Tensor Cores

## Citation
Massimiliano Fasi (Durham), Nicholas J. Higham (Manchester), Florent Lopez (Livermore Software Technology, ANSYS), Theo Mary (Sorbonne Université, CNRS, LIP6), Mantas Mikaitis (Manchester).
"Matrix Multiplication in Multiword Arithmetic: Error Analysis and Application to GPU Tensor Cores". MIMS EPrint 2022.3, Manchester Institute for Mathematical Sciences, version of 26 January 2022. (PDF 上印的是 EPrint; 已发表版本据论文 14 的参考文献为 SIAM J. Sci. Comput. 45(1):C1–C19, 2023, 该信息不在本 PDF 里。)

## 一句话
给出 block-FMA 硬件上 multiword (double-fp16 等) 矩阵乘的严格误差分析, 并在 V100/A100 上发现: tensor core 内部的 round-toward-zero 使误差在非零均值数据上贴着最坏界 (∝ n) 增长; 用 FABsum (块内 tensor core、块间高精度 fp32/fp64 累加, 即 split-K) 可显著改善, 误差界从 n·2^-24 降到 (b + n/b)·2^-24。

## 问题与动机
- tensor core 输入必须是低精度 (FP16/BF16), 带来 O(u_low) 的转换误差; multiword 把 A≈A1+A2, B≈B1+B2 (均为 fp16) 以 3–4 个 fp16 乘积恢复 fp32 精度。
- 想知道: 理论最坏界 (与 fp32 几乎相同: n·2^-24) 在真实 GPU 上是否达到 fp32 精度? 结果不是 (见发现)。

## 方法
- 在 Blanchard et al. (2020) 的 block FMA 框架下 (ū = u_high, 对应其 "TC32 变体"), 对 n 维点积: `Ĉ = C + ΔC, |ΔC| ≤ γ^{high}_n |A||B|` (式 2.1, 即 [5, Thm 3.1]; γ_n^{high}=n u_high/(1−n u_high))。
- 递归切分 (式 2.2): A_i = fl_low(A − Σ_{k<i} A_k), 同理 B_j; 得 A = ΣA_i + ΔA, |ΔA| ≤ u_low^p |A|。
- 只算 i+j ≤ p+1 的 p(p+1)/2 个乘积 (p=2 时 3 个 fp16 乘积, 丢掉 A2B2)。
- 模拟: CPFloat 库模拟 fp16-fp32 block FMA (Eigen 作 fp32/fp64 参考); 分析 GPU 行为时用能"尽量贴近 tensor core 行为"的 RZ 模拟器 (参照论文 14/15 的前身 Fasi et al. 2021)。
- 实验: V100 (cuBLAS 10.1.243)、A100 (cuBLAS 11.0.194) 的 `cublasGemmEx` (启发式算法选择, 内部算法未公开, 文档暗示是 blocked summation/"split-K"), 以及基于 CUTLASS "SplitK" 实现的 FABsum, 块大小 b ∈ {128, 256, 512}。
- 误差度量: 最大 componentwise 相对误差 `max_ij |C − Ĉ|_ij / (|A||B|)_ij` (参考解 fp64)。

## 关键发现
- 理论: 带 p 路切分的误差界 (定理 2.1) — 见下。fp16: p=2 就够 (u_low²=4 u_high); bf16: p=3。可丢弃 A2B2 项而不影响精度 (模拟验证曲线重合)。
- **实测发现**: double-fp16 在 cuBLAS (tensor core) 上, 当输入均值非零 (U(0,1]) 时精度不比 fp16 好 (n 大), 远不如 fp32; 误差贴着最坏界线性增长, 而 fp32 的误差远低于最坏界 (√n 式增长)。零均值 (U(−0.5,0.5]) 时问题较轻 (部分抵消)。
- **原因 (RZ)**: 概率分析可用 √n 替换 n, 但前提是舍入误差零均值。RN 通常近似满足, 而 tensor core 内部是 RZ/truncation (引 Fasi et al. 2021, 论文 14 修正为 truncation): 对非零均值数据, 部分和符号恒定, 每次舍入方向相同, 误差同号累积 → 线性增长。模拟中把 RZ 换成 RN 后 double-fp16 恢复到与 fp32 相当 (Fig. 4.3, 模拟 16 个块, block FMA 维度 4, A∈R^{16×n}, B∈R^{n×16}, U(0,1])。
- **FABsum** (fast and accurate blocked summation): 块内 b 项用快速办法 (tensor core), 块间用高精度累加 (RN)。v1: 块间 fp32; v2: 块间 fp64。
- 只需对一阶项 A1B1 用 FABsum 即可 (A1B2、A2B1 的误差 ≤ n·2^-11·2^-24, 在假设 fp32 满足 √n·2^-24 的前提下 n 大于约 2^22 ≈ 4×10^6 才显著)。
- AMD / Intel: **没有测量**。只在引言提到 AMD MI200 系列有矩阵单元 (引 [2],[3]); 提到 Henry et al. 考虑"面向未来 Intel 硬件"的 block FMA 模型 (triple-bf16), 这是模拟, 不是 Xe2 实测。无 RDNA、无 XMX/DPAS 数据。

## 误差界公式
(u_low=2^-11 (fp16), u_high=2^-24 (fp32); |·| 逐元素; γ_k^{high}=k u_high/(1−k u_high))
- Block FMA 点积 (式 2.1): `|ΔC| ≤ γ_n^{high} |A||B|`。
- 带 p 切分、全部 p² 个乘积 (式 2.3): `|E| ≤ (2u_low^p + u_low^{2p}) |A||B| + γ^{high}_{n+p²−1} Σ_{i,j} |A_i||B_j|`。
- 只算 i+j ≤ p+1 (式 2.5, 定理 2.1 / 2.6): `|E| ≤ ( (p+1) u_low^p + γ^{high}_{n+p²−1} ) |A||B| + O(u_high u_low + u_low^{p+1})`。
- 表 2.1 (dominant term, u_high=fp32): p=1 fp16: `2·2^-11 + n·2^-24`; p=2 double-fp16: `n·2^-24`; p=1 bf16: `2·2^-8 + n·2^-24`; p=2 double-bf16: `3·2^-16 + n·2^-24`; p=3 triple-bf16: `n·2^-24`。
- 概率版 (论文只作启发式替换): 把 n 换成 √n, 要求舍入误差零均值 — 对 RZ 不成立。
- **FABsum (§4.4)**: 块大小 b, n/b 个块:
  - v1 (块间 fp32): 最坏界 `(b + n/b)·2^-24` (替代 n·2^-24); 块间用 RN 故 n/b 项可换成 √(n/b)。
  - v2 (块间 fp64): `b·2^-24 + (n/b)·2^-53`。
  - 论文两个变体交叉点: FABsum-v1 b=128 与 v2 b=256 在 V100 上 n≈3×10^5, 在 A100 上 n≈10^5 交叉。
- 假设: 乘积 fp16×fp16 在内部精确 (u_high 下无舍入); 块 FMA 满足式 2.1 (最坏界, 不依赖 RN 还是 RZ, 因为 γ_n 对 |δ|≤u 的任意舍入成立 — 对 RZ 要取 u=2^-23, 论文用 u_high=2^-24, 这对 truncation 来说是乐观 2×, 见"局限"); 切分无下溢。

## 结果 (数字)
- 吞吐 (Table 4.1 / Fig. 4.1): 峰值 V100 fp32 14 Tflop/s, fp16 tc 91 Tflop/s (理论 31.4 / 125); A100 fp32 19, fp16 tc 158 (理论 19.5 / 312)。double-fp16 (cuBLAS 三次 GemmEx): V100 30 effective Tflop/s, A100 76; 比 fp16 慢约 3×, 比 fp32 快 2.2× (V100) 和 7.3× (A100)。
- 精度: n 到 10^6, A∈R^{512×n}, B∈R^{n×512}; 数据 U(0,1] 时 double-fp16 (cuBLAS) 误差达最坏界, 对大 n 不比 fp16 准, 远差于 fp32 (文字结论; 具体误差数值只在图里, 我没有从图中读数)。
- FABsum 实现 (CUTLASS SplitK, 块间 fp64 为修改后的 CUTLASS): 小 b 降低误差也降低吞吐; 适中 b 的 FABsum-v1 可与 cuBLAS 版本同速而显著更准, 小 b 的 FABsum-v2 可与 fp32 同精度且仍快。Fig. 4.5: A100 上 fp16-FABsum-v2 b=128 在 n≈10^6 与 double-fp16 b=256 同精度, 但后者更快。

## 局限
- 误差界对 u_high 用 RN 的 2^-24; 对 truncation/RZ 的硬件应取 2^-23 (相差一倍); 论文也没涉及 F (对齐位数) 带来的"相对最大项"的截断误差 (论文 14/15 的结果)。
- 实验只有 NVIDIA V100/A100; 无 AMD/Intel; cuBLAS 内部算法不透明 (作者靠"拟合模拟"选 16 块)。
- 误差界没有对"分块的具体顺序 (split-K 并行归约顺序)"做出细分, 只给了 b + n/b 形式的界。

## 对我们项目的意义
- **split-K (我们的问题 3)**: FABsum 就是 split-K 的数学模型: 块内 tensor core (长度 b=K/S), 块间在 FP32 shader 里相加 (merge shader)。直接得到最坏界 `(K/S + S)·u` (u 对 RN 是 2^-24, 对 truncation 的块内项取 2^-23), 最优分块 b≈√K。重排不同 S 的结果之差 ≤ 两者界之和。块间 merge 若为 FP32 RN 加, 则可对这一项用 γ_{S−1}^{u32}; 若 partial 以 FP16 存储, 每个 partial 再加 u_fp16。
- **FP16 输入 / FP32 累加**: Theorem 的 γ_n^{high} 形式 (可证, 与舍入模式无关, 只需 |δ|≤u); 对 RZ 硬件取 u_high = 2^-23 才是正确的可证界。
- **FP16 累加**: 本文没有 (u_high=fp32); 需要用论文 14/15 的"每条 MMA 一次 FP16 舍入"补充。
- **概率/√n 论证**: 在 coopmat 内部**不要**用; 数据非零均值 (卷积输入常为 ReLU 后的非负数!) 时误差会贴最坏界。因此我们的测试集要包含非负、同号数据 (U(0,1]) 来逼近最坏界, 并以最坏界作 pass/fail 门限, 不能用 √n 缩放。
- **每厂商参数化**: block 大小 b、内部舍入 (RZ/RN)、是否同号累积偏置——这是 FABsum 论证的三个关键参数。
- **要测的**: 在 780M / B580 / NVIDIA 上做论文 §4.3 的实验 (U(0,1] 数据, 误差随 n 增长是线性还是 √n; 把 RZ 换成 RN 的差别用我们自己的 shader 无法换, 只能比较 split-K 与非 split-K 的误差曲线)。具体:
  1. 固定 m=n_out=512(或 16×16 tile 级别), 扫 K ∈ 2^9..2^20, 数据 U(0,1] 与 U(−0.5,0.5]; 记录 max_ij |C−Ĉ|/(|A||B|)_ij。
  2. 对不同 S (split-K 片数) 重复; 验证 (K/S + S) 的 U 型曲线与最优 S≈√K。
  3. 用 fp64 参考; 以此检验 Lean 中证明的界的松紧 (预期实测远低于最坏界, 但 U(0,1] 数据应明显贴近 n·2^-23 的线性趋势, 如果硬件是 RZ)。

## 值得细读的章节
- §2 (式 2.1–2.6 与 Table 2.1: 全部 multiword 误差推导), §4.3 (RZ 为什么破坏 √n 论证, 模拟 RZ/RN 对照), §4.4 (FABsum-v1/v2 与 Algorithm 4.2–4.4 及界 (b+n/b)·2^-24、b·2^-24+(n/b)·2^-53)。

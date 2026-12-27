# 18-floatlib: FloatLib

## Citation
Robert Joseph George, Will Adkisson, Anima Anandkumar. "FloatLib: Verified Floating-Point Arithmetic and Numerical Computation in Lean". arXiv:2609.19352v2 [cs.LO], 4 Dec 2026 (40 页)。Caltech / WashU。代码: https://github.com/lean-dojo/FloatLib (MIT)。论文未印会议名。

## 一句话
Lean 4 里一个统一的浮点库: 以 format descriptor 参数化的 IEEE binary/decimal、posit、P3109、FP8/FP4、block-scaled (MX/NVFP4) 算术, 有 rounding/exactness/error 定理, 还带 `float_decide`、`interval`、`roundoff` 三个 tactic。

## 问题与动机
- 作者为 TorchLean (Lean 里验证 tensor program 的框架) 开发, 需要可执行的有限精度算术, 以及它与实数张量计算之间的定理 (softmax 用 exp, GELU 用 erf 等)。
- 现有 Lean 库覆盖不足 (FloatSpec 只有通用 rounding 基础和 noncomputable 模型, FLoPS 只管 P3109); Coq 的 Flocq 没有直接可用的 Lean 版本。
- 同时想让 kernel 内的数值证明足够快 (不用 `native_decide`, 避免新增信任假设)。

## 方法
- 分层 (Fig. 1): Definitions / Formats / Kernels / Numerics。编码 (`EncodedFormat`) 与算术语义 (`FormatSemantics`) 分开; 每个 format F 有 word 类型 W_F、decoded 值 V_F、rounding context C_F, 规格 S_F^o : C_F × W_F^r → W_F × Σ_F (含 status flags)。
- Rounding 理论沿用 Flocq 的 exponent-function 做法: `c_F(z)=max(k-p, 1-b-f)`, `R_{F,m}(z)=2^c · rnd_m(z·2^-c)`, m 可取 nearest-even、nearest-away、toward ±∞、toward zero。该实数网格没有指数上界, overflow/异常值由编码层的语义处理。
- 编码约定: `ieee`, `finiteMaxNaN` (E4M3 类), `finiteUnsignedZero` (FNUZ), `finite`。任意宽度 (例: `FloatFormat.ieee 7 16` 得到 24 位格式) 都由 descriptor 实例化。
- 实现与规格的 refinement: certified 实现 B_F(a)=S_F(a) (含 flags); kernel 路径用 `@[kernel_optimize]` 的 certified rewrite、dyadic/rational 精确算术、packed 整数 (Kronecker substitution)。
- `roundoff` tactic: 从可执行 Lean 定义自动生成 forward / backward / stochastic 误差定理, 保留符号格式参数和循环长度 (`Fin.foldl` 点积例子, Listing 3)。

## 证明了什么 / 可信基
证明了 (均为 Lean 定理):
- Thm 1: nearest-even 下 |R(z)-z| ≤ ulp(z)/2; |z| ≥ 2^(1-b) 时相对误差 ≤ 2^-p。subnormal 区相对界不成立。
- Thm 2: 有限操作数且和有限时 `val_F(a +_F b) = R_F(val_F a + val_F b)`; sub、mul、div (有限域)、sqrt、fma、conversions 同类。混合格式加法 `val_H(add_{F,G→H}(a,b)) = R_H(val_F a + val_G b)`。
- 精确 widening (`FloatFormat.Extends`, 例 bfloat16→binary32, E4M3→binary16); Sterbenz 引理; double-rounding 条件 (中间精度 ≥ 2p+2 等) 及反例。
- 误差模型 |R(z)-z| ≤ u|z| + η (u=2^-p, η=xsub_min/2)。
- 加法树: 叶子精确、最大深度 d 时 |Ŝ-Σx_i| ≤ ((1+u)^d - 1) Σ|x_i|; d=n-1 对应顺序累加, d=⌈log2 n⌉ 对应平衡归约; 混合 (含 η) 版本在附录 B.4; 附录 B.4 还有"叶子互为排列的归约树精确和相等"。
- 更锐的 nearest-even 界: 顺序求和 (n-1)u Σ|x_i|, 点积 nu Σ|x_i y_i| (后者要求精确乘积为 0 或 normal, 引 Rump / Higham)。
- Thm 6: 点积 mixed backward error, `|d̂_n - Σ x_j y_j (1+δ_j)| ≤ A`, `|δ_j| ≤ (1+u)^(n-j+1) - 1`。
- microscaling 点积: 精确累加与指定有限精度累加两种策略, 后者有单独的误差界。

可信基 (附录 C):
- 库源码拒绝 `sorry` 和自定义 axiom, 只允许 propext、Classical.choice、Quot.sound; 库内证明不用 `native_decide`; 报告的 kernel 检查都在 Lean 官方 kernel 上做。
- 参考规格"对照标准审阅并与独立实现测试", 并未证明与 IEEE 754 全面一致; 标准文本本身没有形式化。
- 编译执行依赖 Lean codegen/runtime; native half/bfloat16 的 add/sub/mul/div/sqrt 在 host binary32 上算再舍入到 16 位 (没有 native fma), widening/narrowing/NaN 归一化已证, host 算术和第二次舍入的正确性没证。
- 不含编译器或硬件正确性。

## 结果
- float_decide 相对直接 kernel reduction 约 44-88× 加速; 22 个已完成的算术对比里, 相对 Coq vm_compute 下的 Flocq 中位加速 24×。编译算术在某些精度下与 MPFR 中位运行时间相当。
- 39,994 个 Wintersteiger QF_FP 地面实例全部在 Lean kernel 里检查通过; 对 Berkeley TestFloat level-1 的 127,741,704 个向量 (210 个 campaign; 覆盖 binary16/32/64/128 和涉及 bfloat16 的转换) 结果与 flags 一致。
- NumFuzz 80 个程序中 75 个得到 forward 定理 (17 个小基准里 13 个与 NumFuzz 持平, 4 个更好; Gappa 在 7 个上更紧); FPBench 188 个已翻译用例中 186 个得到条件 forward 定理, 33 个得到数值 bound; 在 41 个可比较用例上, 其界比 FPTaylor/Gappa 松 (中位比 3.2 与 1.54)。参数化的顺序求和/Horner/点积定理 0.7-1.5 s 生成。
- QF_NRA: interval 证明 66 题中的 56 题 (Z3/cvc5/Yices 为 51/60/62)。
- 综述 (20 号) 注: "binary16/bfloat16/binary32/binary64 的 standard-model theorem" 在仓库 tag v2.0.0 (commit 51e6940, 2026-10-23), 晚于 arXiv 版。

## 局限
- 没有完整 IEEE 754-2019 符合性证明; 异构操作的 flags 和异常处理不完整。
- `float_decide` 只检查闭命题, 不做符号 FP 约束求解; 对 SMT-COMP 2025 的 275 题一个都解不了。
- 误差规则是对称的, 不跟踪舍入方向 (Gappa 在 7 个上更紧); bound 比 FPTaylor/Gappa 松。
- 点积/求和的 Σ|x_i y_i| 型界要求有限、无 overflow、乘积非 subnormal 等假设, 假设要自己discharge。
- 论文脚注自述 Lean 库演化很快, 论文只覆盖设计核心; 库很新 (2026-09 提交), 且绑定 Lean 4.33。

## 对我们项目的意义
覆盖面核对:
- binary16: 有。TestFloat 覆盖 binary16; 格式由 descriptor 实例化, FP16 即 (e=5, f=10) 的 IEEE 格式。
- FP32 (binary32): 有。
- Rounding modes: 有 nearest-even、nearest-away、toward ±∞、toward zero (实数层 `rnd_m`)。
- 非 IEEE 截断: 部分。FP8/FP6/FP4 的非 IEEE 编码、saturating cast、P3109、block-scaled 都有; "toward zero" 作为舍入方向有。但论文没有建模 tensor core 累加器那种"对齐后截断且不规格化"的内部语义 (全文无此内容; 那类建模见 14-smt-tensor-cores / 15-mma-sim / 17-fasi)。这部分需要我们自己写 (见下)。
- 混合精度: 有, `add_{F,G→H}` 等混合格式操作和 `Extends` 精确 widening; FP16 输入、FP32 累加正好落在这套接口上。(我的推断: FP16×FP16 乘积有 22 位有效位, 在 binary32 里可以精确表示, 不会下溢到 FP32 subnormal 以下, 因此 FP32 累加情形可以把乘积舍入误差为零, 只剩加法误差。需要我们自己在 Lean 里证。)
- 求和/点积误差界: 有。深度参数化的树求和界 (顺序 d=n-1, 平衡 d=⌈log2 n⌉)、(n-1)u 和 nu 的 nearest-even 界、Thm 6 的 index 依赖 backward 界、及"排列叶子的归约树精确和相等"。直接对应 item 3 (split-K 分块求和 = 两层树) 和 item 4。
- Mathlib: 基于 Mathlib (dyadic 的解释在 Mathlib 里证; 无理数结果用 Mathlib), 作者计划把通用理论上游到 Mathlib。Mathlib 里只有一个实验性浮点模型和 13 条数值分析定理 (见 20 号综述), 所以没有可替代的上游库。
- 成熟度: 新 (2026-09/12 v2), 作者承认库演化快, 大部分内容为 AI 辅助时代产物; trust audit 做得认真。需要 pin 住 commit 和 Lean toolchain。

对 item (4) 的可用性:
- 可以用。路线: 在实数网格上用 `R_{F,RNE}` 加 Thm 1/2、混合格式加法定理和树求和界, 推出"FP16 输入 + FP32 累加"和"FP16 累加"的测试容差。
- 不需要用它的 kernel 计算/tactic 部分; 只用规格层和误差定理。
- tensor core 的真实累加语义 (截断、块 FMA) 若与 RNE 模型不一致, 需要在其上自己定义"可配置累加器模型"并证明界; 我们的 cooperative-matrix 内部累加语义本身是厂商未完全公开的 (综述 5.2 也指出这点)。

## 值得细读的章节
- §3.2-3.5 (Thm 1、Thm 2、混合格式、double rounding、误差模型 (5)、树求和界 (6) 与 nu 点积界)。
- §5.2 (Thm 6 与 `roundoff` 的局部规则, 含 fma 只一次舍入、widening 零误差)。
- 附录 B.1 (加法正确性证明)、B.3 (Sterbenz)、B.4 (树求和界的证明与排列不变性)。
- 附录 C (trust and proof checking)。
- §3.3 Table 2 (各格式族的证明合同及适用范围)。

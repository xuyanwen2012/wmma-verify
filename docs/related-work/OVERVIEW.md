# Related work 总览：用 Rust + Lean 4 形式化验证 Vulkan coopmat conv2d shader

整理日期：2026-12-14。每篇的详细摘要在 `summaries/<编号>-*.md`，原文 PDF 在本目录。
摘要由子 agent 读 PDF 写成，引用的数字以原文为准；标了"粗读"的部分没有逐字核对。

## 子项目编号（下文引用）
1. 索引数学：tile → 全局坐标、im2col / direct gather 地址、padding/stride/dilation、尾块、不越界
2. 权重 pack/unpack 是双射且与 shader 读取一致（Rust + Charon/Aeneas）
3. split-K：K 分片划分正确，部分和相加等于全和；浮点换序误差界
4. FP16 / FP32 累加误差界，测试容差由证明推出
5. SPIR-V cooperative matrix 的 Lean 语义（对厂商布局不可知）
6. 选核规则的可靠性与完全性
7. 逐变体翻译验证（Rust 解析 SPIR-V → Lean 目标 → 自动证明）
8. 共享内存无数据竞争、barrier 正确（Vulkan 内存模型）

## 文献索引

| # | 文献 | 工具 | 一句话 | 主要相关 |
|---|---|---|---|---|
| 01 | Formalizing PTX in Lean (2611.04447) | Lean 4 | PTX 小步语义 + PTX 内存模型，手证 WGMMA GEMM / FlashAttention / MoE；34,034 行证明 | 5, 8 |
| 02 | TensorLean (2612.05654) | Lean 4 + cvc5/Z3 | 自动验证编译后 PTX，2,078 实例，发现 66 个新 bug（含 tile 尾块 bug） | 1, 2, 4, 7 |
| 03 | FP verification in Lean + VerCors (2610.24548) | Lean (Velvet) + VerCors | 确定性 CUDA→Lean 翻译 + LLM 证明 Float32 等价；30 题通过 11–22 | 7, 4 |
| 04 | ProofWright (2511.12294) | VerCors + Rocq | LLM 写 VerCors 注解，74% 证明安全与无竞争，14% 证明等价 | 7, 1 |
| 05 | Scalable Deductive Verification of DLP (2605.13616) | VerCors + Lean 4 | 线性下标量词改写；Lean 证明"混合进制不重叠 ⇒ 单射且有逆" | 1, 2, 8 |
| 06 | KuiperBench | F*/Pulse（不是 Lean） | KernelBench 审计：容差不是规格（matvec 误差 53.5；tl.dot 默认 TF32） | 4 |
| 07 | Rust-to-Lean pipeline with AI provers (2605.30106) | Charon+Aeneas / Hax → Lean | 生产级密码学 Rust 提取到 Lean；AI 能关结构性目标，规格和不变量仍需人工 | 2, 6 |
| 08 | Aeneas (ICFP 2022) | Rust → F*/Lean | safe Rust 的函数式翻译；溢出返回 Fail；2022 年版不支持循环/trait | 2, 6 |
| 09 | Charon | rustc driver | MIR → LLBC；不支持 dyn Trait、async 等；外部 crate 不可提取 | 2, 6, 7 |
| 10 | GPUVerify TOPLAS | Boogie/Z3 | 两线程归约的完整纸面证明 + 工作组间竞争；162 个 kernel 全部验证 | 8, 3, 1 |
| 11 | GPUVerify OOPSLA'12 | Boogie/Z3 | 竞争与 barrier 发散检查；71 个里 49 个全自动 | 8 |
| 12 | Faial (CAV 2021) | Coq + SMT | 访问内存协议；core 定理 Coq 机械化；约 217/218 of 227（原文数字自相矛盾） | 8 |
| 13 | Memory Access Protocols（期刊版） | Coq | 12 的扩展，加 if/else，逐条引理的证明框架 | 8, 1 |
| 14 | SMT formalization of tensor cores (2502.15999) | SMT | Volta/Turing/Ampere：累加是对齐后截断，不是真正的 RZ | 4 |
| 15 | MMA-Sim (2511.10909) | 模拟器 | Volta→Blackwell + AMD CDNA1–3 的逐位精确模型；参数 (L, F) 与舍入 | 4, 3 |
| 16 | Det./prob. rounding analysis (2411.18747) | 纸面 | Higham γ_n 与概率界；FP16 累加界在 n ≥ 2048 时失效 | 4 |
| 17 | Fasi–Higham multiword (MIMS 2022) | 纸面 | 截断破坏 √n 论证；FABsum（即 split-K）误差界 | 4, 3 |
| 18 | FloatLib (2609.19352) | Lean 4 / Mathlib | binary16/32、混合格式、求和树与点积误差界；无 sorry | 4, 3 |
| 19 | FLoPS (2602.15965) | Lean 4 | P3109 低精度格式；对我们用处小 | — |
| 20 | Trustworthy numerical software 综述 (2611.21570) | — | 工具清单；GPU MODE QR kernel 审计失败 3–357/1050 | 4 |
| 21 | ATL verified compiler (PLDI 2024) | Coq | reindexer 的单射/不越界/不覆盖；发现 truncl/truncr 越界 bug | 1, 7 |
| 22 | Verified tensor-program optimization (POPL 2022) | Coq | 调度改写定理；tiling、scatter→gather、1D im2col 推导 | 1 |
| 23 | Liu 硕士论文 (MIT 2022) | Coq | 与 22 大致重复；第 8 章 `check_safe` 访存越界策略 | 1 |
| 26 | Volta: Equivalence checking of ML GPU kernels (2511.12638) | Rust + Agda | PTX 符号执行；验证了 tensor core 隐式 GEMM 卷积；只查 CTA 0 | 7, 1, 3, 8 |
| 27 | Heljanko 幻灯片 (ASPLOS 2025) | Dartagnan | 读 SPIR-V，在 Vulkan 内存模型下查竞争；找到过内存模型 bug | 8 |
| 28 | Boudier coopmat 幻灯片 (2022) | — | 讲的是 NV 版扩展；精度、顺序、元素映射由实现决定；作用域内全员活跃 | 5, 4 |

未下载：Klimis 等 POPL 2023 SPIR-V 控制流论文（Imperial / ACM 只返回网页，需在浏览器手动下载）及其幻灯片；Dartagnan 的 ASPLOS'24 论文；MMAlgebra（GitHub 仓库）。

## 每个子项目的最佳起点

| 子项目 | 起点 | 我们需要自己补的 |
|---|---|---|
| 1 索引 | 05 的线性下标双射定理；21/22 的 reindexer 三性质与 guarded padding；23 的 `check_safe` | 32 位溢出；具体 tile 参数下用 `omega` / `decide` / `bv_decide` |
| 2 pack/unpack | 05 的定理 + Aeneas（07/08） | 确认当前 Aeneas 的数组/循环支持 |
| 3 split-K | 17 的 FABsum 界；18 的求和树与换序引理；10 的工作组间无竞争 | 分片划分证明；merge shader 的 FP32 舍入 |
| 4 误差界 | 15 的 (L, F, ρ) 模型；18 的 FloatLib；02 的舍入推断 | AMD RDNA3 与 Intel Xe2 的参数（任何论文都没测过） |
| 5 coopmat 语义 | 01 的"神谕值 + 同步时约束"；28 的语义规定 | KHR 规范版本；对布局、顺序、精度做全称量化 |
| 6 选核规则 | Aeneas（07/08），形态最适合 | — |
| 7 翻译验证 | 02 TensorLean 与 26 Volta 的架构（逐实例符号执行 + 自动证明）；03 的确定性翻译器 | SPIR-V 子集语义；覆盖所有工作组（Volta 只查 CTA 0） |
| 8 无竞争 | 12/13 的访问协议移植到 Lean；10/11 的两线程归约；27 Dartagnan | barrier() 到 Vulkan happens-before 的衔接；subgroup 作用域；coopmat 作为集体访问 |

## 跨文献结论
1. **方向是对的，空白也明确。** Lean 验证 GPU kernel 在 2026 年很活跃，但全部针对 NVIDIA PTX/CUDA。没有人做 SPIR-V、Vulkan 内存模型、实现决定的 coopmat 布局、跨厂商数值行为，或 host 侧选核规则。
2. **同一个下标引理库服务三个子项目。** "混合进制不重叠"条件同时给出 tile 映射的单射性（1）、pack/unpack 的可逆性（2）和线程写集合不相交（8）。
3. **把实现决定的部分建模为任意值。** coopmat 的布局、累加顺序和精度都用关系而不是函数来规定，证明对所有合法实现成立（01、10、28、15 的共同做法）。
4. **尾块是真实的 bug 大类。** TensorLean 的 66 个 bug 里有 tile 尾块问题；ATL 在 padding 截断上发现 soundness bug；Volta 恰好不查边缘 tile。
5. **规模化靠自动化，不靠手证。** 01 用 34k 行证明 454 条指令；02、26 逐实例自动生成并证完。用 LLM 写证明材料时，以 `#print axioms` 和 sorry 扫描作为门槛（01、03、06）。
6. **数值不能假设 IEEE。** NVIDIA 是对齐后截断，CDNA3 内部向下舍入，概率 √n 界在截断下失效（17）。RDNA3 与 Xe2 没有任何公开测量，需要自己探测。

## 推荐技术栈（初版）
- Lean 4 + Mathlib，锁定版本；浮点用 FloatLib 的规格层，自写一层抽象累加器接口 `MmaModel (L F ρ u_out ftzIn)`。
- Rust：一个无外部依赖、单态的纯函数 crate 放可提取逻辑（pack/unpack、选核规则），走 Charon+Aeneas；SPIR-V 解析工具（rspirv）不证明，只生成 Lean 目标，由 Lean 内核检查。
- 先做 1 与 3 的精确部分，选一个 1x1 FP32 累加变体手写模型；再推广到逐变体自动化（7）。

## 硬件探测清单（780M / B580 / NVIDIA，来自 14/15/17 的方法，详见 summaries/15、14、17）
1. 位置一致性与确定性
2. 求和树与融合组长 L（FPRev 式）
3. 累加精度 F；用 2 + (−2^-40) 区分截断与真 RZ
4. 舍入模式与平局规则；奇对称检查
5. FP16 累加的输出舍入；内部和是否宽于 FP16；65504 溢出
6. 乘积重规格化
7. 特殊值：FP16 次正规输入是否被冲零、inf、NaN
8. 与 Lean / Python 模型的逐位差分测试（约 10^6 组输入）
9. 与原生路径对照（CUDA mma.sync、HIP/rocWMMA、SYCL joint_matrix）
10. split-K：merge 的 FP32 舍入；误差随 K 的增长曲线（线性证实截断，(K/S + S) 的 U 形证实 FABsum）
11. 读 ISA 转储确认一条 coopmat K 步对应多少条硬件指令（如 RDNA3 `v_wmma_f32_16x16x16_f16`）

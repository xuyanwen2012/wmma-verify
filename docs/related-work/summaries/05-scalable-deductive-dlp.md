# 05-scalable-deductive-dlp.pdf

## Citation
- 标题: **Scalable Deductive Verification of Data-Level Parallel Programs**
- 作者: Lars B. van den Haak (TU Eindhoven), Anton Wijs (TU Eindhoven), Marieke Huisman (University of Twente)
- 出处(PDF 原样): arXiv:2605.13616v1 [cs.SE], 13 May 2026。PDF 上**没有印出会议/期刊名**; 正文提到的 artefact 链接是 "cav2026-anonymous", 我推测这是 CAV 2026 投稿版(推断, 非论文所述)。
- 页数: 24 页(含参考文献与 2 页附录)。已读全文, 含附录 B 的引理证明; 附录 A 的 Lean 证明本体(artefact 仓库)**未获取**, 只读了论文对它的描述。

## 一句话
给 VerCors 加了三个可扩展性技术: (1) 把带线性索引的嵌套量词重写成单量词以便生成 SMT trigger(并在 Lean 4 里证明重写正确, 约 2500 行); (2) `unique`/`immutable` 类型限定符减少别名检查; (3) kernel 体抽取; 在 CLBlast 等基准上平均快 9 倍、最高 150 倍。

## 问题与动机
- 数据并行程序(数组/矩阵、grid-stride 循环、展平多维数组)的 VerCors 证明常因 (a) 嵌套量词的 trigger 不能含算术(Viper 不允许 trigger 里有算术), E-matching 实例化不出来; (b) 多个数组可能别名, permission quantifier 的快照比较随数组数二次增长, 而不可验证或超时。
- 例: `ygm[\gtid + i*get_global_size(0)]` 不能直接当 trigger。

## 方法
- **量词重写 (§3)**: 形如 `∀x1..xk. X(x1..xk) ⇒ R(A[ak·xk+…+a1·x1+b], x⃗)` 的量词, 构造 `f` 与逆 `f⁻¹`(用 `off`、`base_i`、取模/整除还原各 xi), 重写为 `∀x. Y(x) ⇒ R(A[x], f⁻¹(x))`, 这样 `A[x]` 就能当 trigger。正确性条件:(1) `n_k>0`; (2) `a_i≠0`; (3) 相邻 `a_i` 同号; (4) 混合进制条件 `∀x∈X. Σ_{j≤i}|a_j|(x_j-min_j) < |a_{i+1}|`(各维不重叠)。附录 B 的 Lemma 1 给出实用判据: `n_i·a_i = a_{i+1}` 或 `|a_i|·n_i ≤ |a_{i+1}|`, 否则回退到符号求值器。
- **Lean 4 证明 (Appendix A)**: `f`、`f_inv`、`base`、`off`、域 X/Y 在 `Definitions.lean`; `f_inv_on'`(互逆)、`f_bij_on'`(X 与 Y 间双射)、`equiv_quantifier'`(定理 1)在 `Results.lean`。证明先做 C=true、min_i=0、b=0 的特例, 再用函数复合推广到任意 b/min_i/任意约束 C。
- **`immutable` / `unique<i>` 限定符 (§4)**: immutable 数组编码成数学序列(不在堆上); unique 编号不同的数组映射到 Viper 里不同的 field, 快照比较只比同 field 的 chunk。可由类型检查验证。
- **GPU body extraction**: 把 kernel 体抽成独立函数单独验证(`extract_body`)。
- 自动化: 全部在 VerCors/Viper(Silicon, 符号执行)/SMT 内; 重写条件由 VerCors 内一个"straightforward symbolic evaluator"检查。

## 证明了什么 / 可信基 (trusted base)
- Lean 里机械化证明的仅是**重写的数学定理**(在 `Z` 与 `Vector Int k` 上的双射 + 量词等价), 不是 VerCors 实现。
- 可信基: VerCors 对重写的实现(含检查条件 1-4 的符号求值器)与 Lean 定理的对应**未被验证**(我的读法); Viper/Silicon/Z3 全部在信任范围; 限定符的类型系统的健全性论文只说"can be verified with type checking", 没有机械化证明。
- Lean 证明里向量下标倒置(x1 对应 `xs.get (k-1)`), 与正文公式有转换。

## 结果
- 总体: CLBlast level-1 + level-2 GPU kernel 上, 全部技术合用平均 9 倍, 最高 150 倍(`xger`); 总时间 level 1 快 8.5 倍, level 2 快 10.8 倍; `xger`、`xher2` 因此才首次可验证。限定符本身最多约 10 倍。
- 重写是前提: "none of the experiments... were verifiable without" 该重写。
- HaliVer [22] 的复验(Table 1): 带函数式正确性 + 内存安全的总时间 1722 s -> 774 s(加速 2.2); 仅内存安全 1831 s -> 956 s(1.9)。`gemm` 变体 3 报 Error(重写不支持 `%` 的线性模式)是唯一未能验证者。
- 射电望远镜 pipeline (Padre, [23]) 的 Table 2: 带限定符使 3 个原本不可验证的情形可验证; 完整 `perform_iteration` 的 concrete-bounds(CB)版本首次验证成功, non-concrete-bounds(NCB)版本因非线性仍失败/超时。
- 设置: i7-11800H, 32GB, Ubuntu 23.04, 每实验 10 次取平均, 总超时 3600 s, 单断言 60 s; CLBlast 实验把 block size 固定为具体值以避开非线性。

## 局限
- 作者自述: 重写条件不满足(如含 `%` 的线性模式)就失败; 重写可能产生非线性子表达式(`x%n1`、`n1*n2`), 是否可解取决于 SMT; NCB 情形仍不行; 需手写 `unique` 标注(未来想用静态分析自动加); 想把重写下沉到 Viper。
- 我的看法: 评估时间只测 backend verification time; Lean 部分与工具实现之间是"信任桥"; 基准偏 OpenCL BLAS 与 Halide 生成的 CPU 代码, 没有 shared memory + barrier 协作加载的 GPU 例子, 也没有浮点/coopmat。

## 对我们项目的意义
- **子项目 1 (索引数学) —— 最直接**: 他们证明的"线性展开索引在满足混合进制(不重叠)条件(4)时是 X 到 Y 的双射, 且有显式逆(取模/整除)", 就是 tile->global 坐标、展平 NHWC/权重布局、im2col 地址所需的核心引理。条件(4)(各维覆盖范围不超过下一维步长)正是"tile 不重叠且无越界"的判据; Lemma 1 的两个充分条件(`n_i·a_i = a_{i+1}` 紧凑、`|a_i|n_i ≤ |a_{i+1}|` 带 padding)覆盖我们的紧凑与带 padding 布局。Lean 4 工件(`Definitions.lean`/`Results.lean`)值得向作者索取或仿写, 也可作为我们自己 Lean 库的蓝本。
- **子项目 2 (权重 pack/unpack 双射)**: 直接对应 `f_bij_on'` + `f_inv_on'`。我们的 pack 若是多级 tile 的混合进制索引, 可用此定理一次证明 pack/unpack 互逆, 再用 Aeneas 把 Rust 实现连到它。
- **子项目 8 (race freedom)**: 间接。permission 量词需要的"各线程写位置互不相交"同样归结为索引映射的单射性, 即上面的双射/不重叠条件; 但本文没有 barrier/共享内存的内容。
- **自动化**: 我们每个变体的 tile 参数是常数, 所有条件成为具体整数不等式, 可用 `omega`/`decide`/`bv_decide` 直接解决, 不会遇到论文里的非线性/trigger 问题; 论文的难点(符号 block size、符号 N)是我们可以靠"实例化具体参数"绕开的; 对符号尺寸(如卷积输入 H/W)的部分仍需条件(4)式的引理。
- 对 GLSL/SPIR-V: 索引是纯整数算术, 完全与语言无关; 唯一注意点是 SPIR-V/GLSL 的 32 位整数溢出(`uint`/`int` 环绕)——本文用无界 `Z`, 需要额外证明"值域 < 2^32"或改用 BitVec(`bv_decide`)。coopmat 的 `coopMatLoad(stride, offset)` 的地址也属于同类线性索引。

## 值得细读的章节
- §3 (p.6-10): 重写定义、条件(1)-(4)、定理 1、Example 1/2。
- Appendix A (p.22): Lean 工件结构; Appendix B (p.22-24): Lemma 1 完整证明(可直接转成 Lean/`omega` 脚本)。
- §5 (p.13-17): Table 1/2 与 Fig. 2 的实验设置与数字。
- §4 (p.11-13): unique/immutable 的动机(Viper 量化堆 chunk 二次比较)。

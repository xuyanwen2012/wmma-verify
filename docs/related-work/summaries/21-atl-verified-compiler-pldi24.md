# 21-atl-verified-compiler-pldi24: A Verified Compiler for a Functional Tensor Language

## Citation
Amanda Liu, Gilbert Bernstein, Adam Chlipala, Jonathan Ragan-Kelley. "A Verified Compiler for a Functional Tensor Language". Proc. ACM Program. Lang. 8, PLDI, Article 160 (June 2024), 23 页。https://doi.org/10.1145/3656390。Coq 机械化; 源码与证明作为 artifact 公开。

## 一句话
首次证明了"能分别控制计算顺序与存储顺序"的函数式张量语言 ATL 到命令式循环嵌套 (C 子集) 的 lowering 算法正确; 证明过程中发现旧算法对 truncation reshape 算子不安全, 用一个 pad type system 修复。

## 问题与动机
- ATL (POPL 2022, 见 22 号) 用 reshape operators (flatten、split、transpose、concat、pad、truncate) 把"计算顺序"和"存储顺序"解耦, 使 tiling、im2col 等优化能写成源到源 rewrite。但 lowering 到 C 的算法此前不在可信基之外 (旧实现用 Ltac 字符串拼接生成 C, 无形式语法和语义)。
- 目标: 证明 lowering 本身正确, 缩小可信基。

## 方法
- 源语言 ATL 改为深嵌入 (显式 AST) 并给出形式语义; 目标是 C 子集 (栈 + 堆, 大步语义; 不建模指针算术与别名; 标量为 Coq 实数)。重写 lowering 为 Gallina 里的函数 L(e, o, a, θ, c), 采用 destination-passing style。
- 关键数据结构: index = [(index表达式, 维度大小)] 的列表; reindexer θ : index → index 是逐层组合的函数; reshape 算子不产生代码, 只改 θ。Fig. 2 给出: flatten `(i*dim2+j, dim1*dim2)`, transpose 交换前两项, split k `(i/k, dim//k)::(i%k, k)`, truncr k 把维度减 k, truncl k 令 `(i-k, dim-k)`, padr/padl 同理加 k。最终存储地址 = flatten_index(θ [])。
- 正确性陈述 (§4.4) 的前提: 状态等价 Γ ~~ (st,h)、well_formed_allocation (θ 把张量所有下标映射到已分配区域内)、well_formed_reindexer θ (§4.3)。
- well-formed reindexer 的六条性质 (行为式, 而不是枚举每个算子): Variable Preservation、Well-Scoped Variables、Variable Substitution、Determinism、Injectivity (在张量下标域上 θ 单射)、Non-destructive Assignment (赋值型存储时, 目标位置在分配时为 0, 即未被写过)。
- pad type system (§6): 张量类型加入 pad 值 `()`; 类型 Π := (k, l, π1, r, π2, c) | (b), 保守地跟踪左右两端的 pad 个数 (k 左 pad, c 右 pad, l/r 为其后带子类型的元素数)。规则: GenPad、GuardPad/FalseGuardPad、ConcatPad、FlattenPad、SplitPad、TransposePad (强/弱)、PadrPad/PadlPad、TruncrPad (要求 0 ≤ a ≤ c)、TrunclPad (要求 0 ≤ a ≤ k)。即"只允许 truncate 已知为 padding 的元素"。

## 证明了什么 / 可信基
- Thm 6.1 (Pad Type Soundness): 若程序有 pad type π, 则其计算出的张量具有 π 所描述的 pad 模式 (`has_pad`)。
- Thm 6.2 (强化后的 compiler correctness) 与 Thm 6.3 (顶层): 对良类型 ATL 程序 e, lowering 的 C 程序执行后堆 = 初始分配 ⊎ tensor_to_array_delta (λi.i) t; 顶层定理里不出现那些复杂不变量, 所以即使不变量陈述有 bug 也不会让我们接受一个不安全的编译器 (论文原话大意)。
- 可信基: Coq 内核; ATL 与 C 子集的形式语义 (人工陈述); 脚注 1 说明语义里浮点数用数学实数, "扩展到可靠的浮点推理是有价值的未来工作"; 类型检查靠 tactic 机器, 但顶层定理不依赖其内部。

## 结果
- 没有新的性能数据 (沿用 POPL 2022 的结果)。
- Fig. 6 的评估集共 13 个程序: Gather、Scatter、Im2col Conv、Im2col Mat、Matmul、Tiled Matmul、Tiled+Tails Matmul、Two-Stage Blur、Fused Blur、Fused+Tails Blur、Tiled+Tails+Staged Blur、Tensor Add、Split Tensor Add, 统计了各自的 Gen/Concat/Truncate/Transpose/Flatten/Split 个数; 论文称这些程序都通过 pad type 检查并成功编译 (包括 tiled matmul 的两次 truncr 无对应显式 padr, 靠循环体 guard 推断安全)。
- 未报告证明行数。

## 局限
- 语义只在实数上, 不含浮点; 目标 C 子集, 不是 SPIR-V/GLSL, 无并行/线程语义; 只处理稠密张量。
- pad type 系统是保守的 (不完备); 对加速器指令和 mixed precision 无涉及。
- Coq, 不是 Lean。

## 对我们项目的意义
- 它如何陈述和证明 tiling 与 tail: tiling 写成 `truncr n (flatten (split k v))` 这一对"伴随" (adjoint) 算子的引入 (见 22 号) 再把 split 展开成 `⌈n/k⌉ × k` 的双层 generation, 并在体内加 guard `io*k+ii < n`。存储正确性由 reindexer 的 well-formedness 保证: 单射 (每个输出元素只写一次) + 非破坏性 (不覆盖已写) + 分配覆盖 (地址在 buffer 内)。Fig. 1 的 tiled 存储下标 `(io*k1+ii)*m + jo*k2+ji`。
- padding/tail 的 soundness bug: truncl/truncr 的 lowering 对任意程序不安全。例子一: `truncl k` 令存储下标 `o[i-k]`, 前 k 次迭代越界 (无 guard); 例子二: `truncr k` 减小维度而不减少迭代空间, 存储下标 `i*(m-k)+j` 在 buffer 只分配 n*(m-k) 元素时越界。原设计靠"只经验证的 rewrite 引入 pad/trunc 配对"而这两个例子不可达, 但算法本身没有形式化这一前提。修复 = 只在被 truncate 的元素确实是 padding (含被 guard 置假的位置) 时才允许。
- 可带到 Lean (以下是我的建议, 不是论文的主张):
  1. 把着色器索引数学写成 reindexer 风格的纯函数 (Nat 上的 div/mod/mul), 并证明三个性质: in-bounds (地址 < 分配大小)、injective (在有效 guard 域上)、non-destructive (split-K 的每个 partial 缓冲独立, 或累加型写入 `+=` 时覆盖恰好一次)。这对应 item (1)。
  2. 把"tail 是被 guard 掉的 padding"建模成有效域 (guard 为真的下标集合) 上的单射, 而不是全域上的单射; 这是该论文 §6.5.2 的改写: 单射和非破坏性只对非 pad 位置要求。
  3. 对 item (7): 论文没有触及 SPIR-V, 它是"源→C 的一次性证明编译器"; 我们 per-variant 的 translation validation 可借它的"顶层定理不含内部不变量"思想: 让 SPIR-V 语义直接与 Lean 的 conv2d 规格做等式, 不需要信任中间不变量的陈述。
  4. Lean 里要预先处理非线性 div/mod: 论文指出 tiling 带来的 `⌈n/k⌉`、乘法使表达式不仅是 affine, 一般情形不可判定; 它们靠 Euclidean 分解的规整形式处理。对我们: 每个 variant 的 tile 参数是编译期常量 (specialization constants), 固定具体值后 `omega`/`decide` 可行; 参数化证明需要 `Nat.div_add_mod` 等引理。
  5. 浮点: ATL 在实数上, 数值正确性要另外接 FloatLib 的误差界 (item 4), 两者拼接的接口是"求和顺序/分块结构"。
- 对 item (3) 的局限: 论文没有专门的 split-K 或归约重排的 rewrite; 求和只是 Σ 算子, 要自己建模。

## 值得细读的章节
- §2 (从 Fig. 1 到 reindexer 的动机例子) 和 Fig. 2、Fig. 3 (reindexer 与 lowering 算法)。
- §4.3 (well-formed reindexer 六条性质) 与 §4.4 (主定理陈述)。
- §5 (反例) 和 §6 (pad type、Fig. 4-5 规则、Thm 6.1-6.3)。
- §7.1-7.1.3 (tiled matmul + tails、loop separation) 与 Fig. 6。

# 22-verified-tensor-program-opt: Verified Tensor-Program Optimization Via High-Level Scheduling Rewrites

## Citation
Amanda Liu, Gilbert Louis Bernstein, Adam Chlipala, Jonathan Ragan-Kelley. "Verified Tensor-Program Optimization Via High-Level Scheduling Rewrites". Proc. ACM Program. Lang. 6, POPL, Article 55 (January 2022), 28 页。https://doi.org/10.1145/3498717。Coq。

## 一句话
把 Halide 式 scheduling (split、tile、reorder、fuse、compute_at、inline 等) 做成 Coq 里已证明的源到源 rewrite (定理), 在纯函数式张量语言 ATL 上推导优化程序并自动得到等价性证明; 另给出 Halide 做不到的 im2col 和 scatter-to-gather 推导。

## 问题与动机
- Halide/TVM 等 scheduling 语言把调度当作编译器内部的指令, 对"调度前后是否等价"没有形式保证, 且难扩展新指令。
- 目标: 每一步优化都是 Coq 里从第一性原理证明的 rewrite, 用户用 tactic 脚本组合; 同时保持可竞争的性能。

## 方法
- ATL: 张量类型 = 标量 (实数) 或 list of tensor; 核心构造: 张量生成 `Σ`-式 generation (大算符 ⊔ 型 comprehension)、求和 Σ、guard `[p]·e` (取值 0/1 的指示函数, 用来避开越界访问)、let、gather `e[i]`、加法 ⊕。越界访问在语义里返回默认零值。
- reshape operators (flatten、split、transpose、concat、pad、truncate): 可由核心构造导出, 但在 lowering 时只改存储下标 (不生成代码), 用来把计算顺序与存储顺序解耦 (见 21 号)。
- 优化即 rewrite: 如 `v = truncr n (flatten (split k v))` (0 ≤ k, shape(v)=n::s) 引入 tile; 然后展开 split 得到 `⌈n/k⌉ × k` 的双层生成并带 guard `io*k+ii < n`。引入算子时总以 identity 对 (adjoint) 方式成对引入 (§6.3), 其中一个展开, 另一个留作 lowering 指令。
- 自动化: `rw` tactic 按定理改写; `inline`; 需要证明的前置条件主要是维度算术相等/不等, 无 tiling 时是仿射算术 (可判定), 有 tiling/flatten 时含上取整和乘法 (一般不可判定), 但生成的表达式具有"已知项的 Euclidean 分解"规整形式, 因此例子里都能自动证。
- 一致性/形状 (shape consistency) 用一个偏关系而不是依赖类型; `check_safe` tactic 检查所有访问下标非负且小于张量长度 (见 23 号)。
- 编译 (§5): 先归一化 (这部分不必信任, 因为只含已证 rewrite), 再用"可信"的 lowering 生成 C。

## 证明了什么 / 可信基
- 每条 scheduling rewrite 是 Coq 定理 (在 ATL 的 Gallina 语义下); 因此任何经 rw 得到的程序与原程序语义相等。
- 用到 functional extensionality 等公理 (文中提到)。
- 可信基: ATL 到 C 的 lowering (本文未验证, 后来在 21 号里验证); ATL 语义的陈述; Coq; 下游 C 编译器 (clang 12, openmp, fast-math, O3)。

## 结果
- Blur 基准 (Fig. 10; tile 64x64, 外层并行, clang 12 + OpenMP + fast-math + O3; Halide 为 2021-06 snapshot 基于 LLVM 12): 两阶段 blur 为 Halide 3.75 ms / ATL 3.71 ms; tiled blur 为 Halide 1.13 ms / ATL 1.24 ms。
- 另有 fully-fused 等调度的比较 (Fig. 10 只摘出上述两个数字)。
- 推导了 scatter-to-gather (Fig. 11: 把 `[r = i - p]` 型 scatter 通过一串 rewrite 变成 `[p + r < W]·x[n;c;p+r]·w[k;c;r]` 型 gather, 使外层可并行) 和 1D im2col (Fig. 12: 把读偏移 `x[n;c;p+r]` 绑定到 `a` 并逐层外提, 得到 `a[n;p;c;r]` 这一物化的 im2col 张量, 剩余部分是标准矩阵乘); 注明 2D 只需再加垂直维。这两类变换在 Halide/TVM 的表达范围之外。
- 无证明规模数字 (我只在正文里没找到, 未统计)。

## 局限
- 语义是实数, 无浮点; sliding-window、显式向量化和线程并行未覆盖 (交给下游编译器)。
- 脚本需要较多人工 (粒度比 Halide 细); 性能只在小例子上对比 Halide。
- lowering 没验证 (后续 21 号工作补上, 并发现 truncation 不安全)。
- 正文给的是 1D 卷积的 im2col, 不是完整 2D conv2d。

## 对我们项目的意义
- tiling 与 tail: 以 `truncr n (flatten (split k v))` + guard 表达; 等价性是定理, 证明靠 Euclidean 分解 (i = io*k + ii, ii < k)。尾部处理的 soundness 论证: 任何经"伴随对"引入的 truncate 都配有对应的 pad 或 guard (§6.2, "安全垃圾"); 21 号指出这个前提在 lowering 里没有被形式化。
- im2col 与 gather: Fig. 12 的推导是代数性的, 本质是 let-hoisting (`let a := x[n;c;p+r]` 外提) 和 Σ/生成的交换; 正好对应我们的"k×k via im2col"与"direct gather"两条路线的等价性 (item 1)。conv 边界处理对应 Fig. 11 的 guard `0 ≤ p+r ∧ p+r < W`。
- 在 Lean 里复刻的方式 (我的建议): 不必复刻整个 rewrite 框架, 只需把 conv2d 规格写成 Finset 求和, 然后证明 (a) 直接 gather 形式与 im2col + GEMM 形式相等 (用 `Finset.sum_comm`、`Finset.sum_product`、guard 下的求和重索引); (b) tile 分解 `i = io*T + ii` 的双射与覆盖 (`Nat.div_add_mod`、`Nat.mod_lt`)。
- 对 item (7) 帮助有限: 论文是源级 rewrite, 不涉及后端 IR。
- 对 item (3) 帮助有限, 理由同 21 号。

## 值得细读的章节
- §2 (总览例子) 和 §4 (rewrite 与自动化)。
- §6 (reshape operators, 尤其 §6.2 Safe Garbage 和 §6.3 Adjoint Introduction)。
- §8.2 (scatter-to-gather, Fig. 11) 与 §8.3 (im2col, Fig. 12)。

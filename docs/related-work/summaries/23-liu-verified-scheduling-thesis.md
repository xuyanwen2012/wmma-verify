# 23-liu-verified-scheduling-thesis: Verified Scheduling Via High-Level Scheduling Rewrites

## Citation
Amanda Liu. "Verified Scheduling Via High-Level Scheduling Rewrites". Master of Science thesis, Department of Electrical Engineering and Computer Science, MIT, May 2022 (论文提交日 May 13, 2022; 45 页)。导师: Adam Chlipala, Jonathan Ragan-Kelley。

## 一句话
POPL 2022 论文 (22 号) 的硕士论文版: 框架与评估内容基本相同, 另有两章独有内容, 讲实现细节 (shape consistency 与 access-safety tactic) 和较长的 future work (验证 lowering、Exo/Bedrock2、硬件加速器)。

## 问题与动机
同 22 号: 在 Coq 里用已证明的高层 scheduling rewrite 优化张量程序。论文开头明说"大部分内容已作为 POPL 2022 论文发表"; 措辞里仍有"proposal"/"we plan"的痕迹 (§1.2 贡献用将来时)。

## 方法
- 章节: 1 引言; 2 相关工作; 3 张量语言 ATL; 4 Verified Rewrite Framework (scheduling rewrites、binders and contexts、rewrite tactics); 5 编译 (normalization、code generation); 6 Reshape Operators (compute vs storage order、Safe Garbage、Adjoint Introduction); 7 评估 (Blur、Scatter-to-Gather、Im2col); 8 实现细节 (Consistency and Shape、Access Safety); 9 Future Work。
- 独有内容:
  - §8.1: 不用依赖类型张量 (Coq 里不好用), 而是给每个维度数一个 shape 类型 (嵌套 tuple), 再用偏关系 "consistency" (e ≀ s) 把表达式与形状联系起来; 每个语言构造有 consistency 引理, 可语法导向地自动证形状。
  - §8.2: `check_safe` tactic: 沿程序结构收集 guard 上下文, 遇到每个访问就尝试证明下标 ≥ 0 且 < 张量长度; 成功则 C 版本不会越界, 所以 C 对越界是 undefined behavior 而 ATL 语义返回 0 的差别无关紧要。
  - §9 future work: 9.1 更高层自动化 (如用 cost model 搜索 tiling, 因为 Coq 里外部逻辑不影响正确性); 9.2 sliding-window 与带 well-founded 关系的递归 comprehension; 9.3 验证当前到 C 的 lowering (形式化归一化后的 ATL、C 子集的栈/堆语义、destination-passing style, 这就是 21 号的内容); 9.4 以 Exo 为起点 proof-generating 地编译到暴露加速器的低层 IR, 语义可能用 interaction trees; 9.5 经 Bedrock2 编译到机器码; 9.6 用 Kôika 验证硬件加速器 (向量扩展、简单 TPU)。

## 证明了什么 / 可信基
- 同 22 号: rewrite 为定理; lowering 在本论文时间点仍是可信的 (§9.3 说明正在验证)。
- 我没有逐段对照第 3-7 章与 POPL 论文; 依据目录和摘要判断内容对应。

## 结果
- 与 22 号相同的 Halide 对比 (Blur 两阶段与 tiled; scatter-to-gather; im2col)。本文我未单独摘取新数字。

## 局限
- 同 22 号; 另外这是硕士论文, 未经同行评审流程, 硬件验证部分是计划而非结果。

## 对我们项目的意义
- 主要可取之处是 §8.2 的 `check_safe` 思路: 对"每个下标访问 0 ≤ idx < len"做上下文敏感的自动证明, 并把 guard 作为路径条件收集。在 Lean 中可对应为: 把 shader 的每一次 buffer 访问收成证明义务, 用 `omega`/`decide` (固定 variant 常量) 或手写引理解决; 这对应 item (1) 的 in-bounds 目标。
- §9.4 的 Exo-式 "有硬件指令/特殊内存的 IR + 语义用 interaction trees" 与我们"cooperative matrix 指令"的建模方向相近, 但只是设想, 没有结果; 不能当现成工作。
- 其余内容请读 22 号 (正式论文) 更省时; 如果只想要 im2col/gather 例子, 22 号 §8 与本论文 §7 等价。

## 值得细读的章节
- 第 8 章 (Consistency and Shape; Access Safety)。
- 第 9 章 9.3-9.4 (未来的 lowering 验证和低层 IR 规划)。
- (跳过/略读: 第 3-7 章, 与 POPL 版重合。)

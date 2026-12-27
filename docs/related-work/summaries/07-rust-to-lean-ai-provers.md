# 07 — A Rust-to-Lean Verification Pipeline with AI Provers: An Experience Report

## Citation
Natalia Klaus, Juan Conejero, Palina Tolmach (Runtime Verification, Inc.). "A Rust-to-Lean Verification Pipeline with AI Provers: An Experience Report." May 2026; arXiv:2605.30106v2 [cs.LO], 2 Jul 2026. 14 页。

## 一句话
Runtime Verification 把 Charon+Aeneas(或 Hax)提取的 Lean 4 代码、ArkLib/CompPoly 规格库和 AI prover(Aristotle、Aleph)串成一条流水线,用在 Plonky3 / RISC Zero 的密码学原语上。结论是 AI 只能帮忙关掉结构性、线性算术类的小引理,规格设计和循环不变式仍然靠人。

## 问题与动机
- 目标是生产级 Rust 密码学代码(FRI folding、Mersenne31/KoalaBear 域运算、Horner 求值、Merkle inclusion),一个 bug 会让所有 zkVM 证明失效。
- 动机是传统形式化验证(seL4、CompCert)人年成本太高。作者认为三件事同时成熟了:Rust→证明助手的翻译器、能关 Lean 证明目标的 AI prover、Lean 4 的形式化库(Mathlib4、CSLib、ArkLib、CompPoly)。
- 项目背景是 Ethereum Foundation 的 zkEVM Verification Project。

## 方法
四阶段流水线(Section 3):
1. **Rust→Lean**:Aeneas 路线是 Charon(Rust→LLBC)再 Aeneas(LLBC→Lean 4,产出 Types.lean / Funs.lean);Hax 路线是用 `#[hax::contract]` 标注后 `cargo hax into lean`。输出是纯函数式 Lean。Rust 循环变成递归函数并带终止性义务,算术包进 monad(Aeneas 是 `Result α`,构造子 ok/fail/div;Hax 是 `RustM`),溢出和 panic 变成显式失败分支。
2. **规格**:简单目标手写(对 N 或 Z/pZ 的纯函数加前置条件,例如 p² ≤ 2⁶⁴−1、输入都 < p);有现成抽象的就从 ArkLib/CompPoly 导入定义,证明"Rust 输出 = 该定义"。主定理形式:在前置条件下,提取出的函数返回值与规格一致。
3. **证明**:人工和 AI 混用,同一个 Lean 文件里没有区别。自动化包括 Aeneas 专用 tactic(`progress` 逐个走 monadic bind 并用上下文里的前置条件证明"操作不会失败";`scalar_tac` 处理整数界限)以及 Lean/Mathlib 的 `omega`、`nlinarith`、`ring`、`simp`、`decide`、`bv_decide`。
4. **重检**:Lean kernel 重新检查所有证明,是信任边界;AI 输出不可能破坏 soundness。

运行例子(Section 4):Plonky3 的 `compute_log_arity_for_round`(两处 `usize` 减法加两个 min 式 if)。Aleph 在 2026-02-23/24 的两个 PR 里证明了 `arity_respects_max_bound` 和 `arity_respects_target_distance`,做法是先写小的辅助引理(`RustM_bind_eq_ok`、`RustM_ok_ite_decide_lt_le_left/right`),再逐层剥 monadic bind、case split。注意这个例子是 Hax 提取的,不是 Aeneas。

## 支持的 Rust 子集与限制
本文不是语言子集的正式定义,只是经验清单。

- **循环**:`while` 循环被翻译成递归函数,必须给显式终止度量;循环不变式要人工找,AI prover 没有绕过这个难点(Section 5、7)。文中验证的目标多数是"bounded-loop 纯函数"(Hax 部分明确说限定在这个片段)。
- **数组/切片/Vec**:本文没有讨论。8 个目标里没有明显的数组下标/重排证明,我没有找到这方面的数据。
- **整数溢出语义**:提取后每个 checked 运算(`+ - *`)都是可失败的 monadic 运算,溢出就是 `fail`。证明"不溢出"就是证明 `.ok`。fold_step 的例子里有 13 个 u64 checked 运算,在前置条件 p² ≤ 2⁶⁴−1 且输入 < p 下全部证明不溢出。转宽类型(u128)的运算会让 `progress` 产生 `omega` 关不掉的副条件,要 `nlinarith`。
- **trait**:带 trait bound 的泛型函数(如 `F: Field + TwoAdicField`)不能直接提取,Aeneas 需要单态化的具体类型。作者的绕法是手写一个单态模型(Plonky3 `fold_matrix` 重写成只用 u64 的 `fold_step`)。
- **闭包**:本文没有讨论。
- **unsafe**:流水线不覆盖。建议"安全核心用 Aeneas/Hax 证,unsafe 部分用 cargo-anneal 之类的工具"。
- **浮点**:本文没有讨论(密码学场景无浮点)。
- **外部 crate**:`byteorder`、`std::io::Read/Write` 之类不能提取,因为 Charon 看不到 workspace 之外 crate 的 MIR。
- **并行迭代器、深层泛型**:列为 Aeneas 处理不了的模式,要"提取模型"。
- **工具链问题**:Aeneas、Hax、ArkLib、CompPoly、Mathlib4 各自 pin 不同的 Lean 版本,一开始无法在一个 Lake 项目里同时导入;最后对齐到 Lean 4.26.0(Hax 工作)和 4.28.0(Aeneas 工作)。另有 `BitVec.toNat_pow` 名字冲突,上游修了(aeneas#832)。
- Hax 的 Lean 后端仍在积极开发;文中引用一篇独立分析(Symbolic Software 博客,[23])指出 Hax 提取与 Rust 原语义在某些模式上有语义差距。

## 证明了什么 / 可信基
- 证明了:提取出的 Lean 函数在前置条件下的函数性质、界限、不溢出,以及与 ArkLib 的 `foldNth 2 f β` 求值一致(fold_step)。
- 可信基:Lean kernel;Charon/Aeneas(或 Hax)的翻译本身(没有被机械验证,文中没有给 soundness 论证);规格本身是否正确(文中明确说"只对工程师写下的性质证明");外部接口的公理。AI prover 不在可信基内。
- 总体上是"信任翻译器,信任规格"这条老路,Rust 本身的语义由翻译器定义。

## 结果
- 8 个验证目标(Table 1):FRI 轮调度(6 个定理)、arity-2 FRI fold、Mersenne31 加法和乘法、Mersenne31/KoalaBear 提取、Horner 求值(Hax+CompPoly)、一步 FRI folding、RISC Zero Merkle inclusion、32 位 ADC(`bv_decide`)。
- `compute_log_arity_for_round`:6 个界限/边界定理,Aleph 关了 2 个(PR #1、PR #3),另外 4 个在公开仓库里仍是 `sorry`。
- fold_step:13 个 u64 checked 运算,证明无溢出、结果在 [0,p)、代数式与闭式一致(`ring`)。
- **没有 AI 成功率的统计数字。** 作者自己说数据集很小:2 个 Aleph 关掉的定理加一些邻近引理上的非正式实验。没有报告证明行数、人天或代码行数。引用的是 Aleph 在 PutnamBench 上 99.4%(厂商宣称),与本文工作无关。
- AI 擅长:控制流和结构性引理(monad inversion、if 界限、enum case split)、带轻微副条件的线性算术(`omega`/`nlinarith`)、围绕提取代码的 `simp` 样板。
- 仍需人:要选对 Mathlib 引理的代数恒等式(fold_step ↔ foldNth)、递归函数的循环不变式、需要对外部接口公理化的义务。
- 没有报告发现了 bug。

## 局限
- 样本极小,结论是定性的;没有成功率、耗时、成本。
- 目标是小型纯函数;没有大型数据结构、没有数组重排类证明。
- 许多生产代码要先改写成"模型"才能提取,模型与生产代码的等价性是靠人声明的(文中说"semantically equivalent",没有给出形式证明)。
- 4 个定理仍是 `sorry`;Hax 的语义差距;Lean 版本漂移。
- 厂商宣称的 AI 指标未独立验证。

## 对我们项目的意义
- **可行性**:
  - (2) pack/unpack 双射:本文没有任何同类证明,最近的是 u64 的有限域算术和 `bv_decide` 的位向量证明。我们的索引排列是 u32 算术加数组下标,需要看 Aeneas 对数组/切片的支持(见 08/09 的评注)才能判断。本文只能说明"小纯函数 + 溢出界限"这类目标是现实的。
  - (6) 选择规则的 sound/total:和 `compute_log_arity_for_round` 同型,都是几个 checked 减法加 if/match 的纯函数,性质是界限类。这正是 AI 最擅长关掉的一类(Aleph 两个 PR)。可行性最高。
  - (7) SPIR-V→Lean 目标生成器:本文不涉及。
- **Rust 代码应该长什么样**:单态(不用 trait bound 泛型)、纯函数、不依赖外部 crate、循环有明确界(能写成有终止度量的递归)、算术全部是 checked。生产代码如果不满足,就像作者那样拆出一个独立的、非泛型的 crate 作为"模型",再用差分测试把它和 C++ 绑在一起(这正是我们已经有的计划)。
- **预期证明工作量**:本文没有给人天数,不能推算。定性判断:(6) 这类小函数大多可由 `progress`+`omega`/AI 关掉;(2) 里的排列双射需要人工选引理和不变式,AI 在这类上没有证据。
- **u32 索引溢出的呈现方式**:每个 `+`、`-`、`*` 变成 `Result` 里可失败的 `U32` 运算;证明里要为每一步给出"不溢出"的前置条件(像 fold_step 的 p² ≤ 2⁶⁴−1)。结果是定理形如"若 shape 满足 X,则返回 `.ok` 且值等于规格"。减法下溢是 `fail`,不是回绕。作者的 `USize64.toNat_sub_of_le'` 之类引理就是处理这个。如果 C++ 原代码依赖 u32 回绕,Rust 重写必须显式用 wrapping 运算,否则语义就不同了。

## 值得细读的章节
- Section 5(AI 擅长/不擅长的分类)和 Section 7(提取限制、三种绕法)。
- Section 4(运行例子,完整给出 Lean 辅助引理,可以当作"选择规则类证明长什么样"的模板)。
- Case study 1(fold_step 的前置条件写法和 13 步 checked 算术)。

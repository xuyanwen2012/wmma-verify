# 08 — Aeneas: Rust Verification by Functional Translation

## Citation
Son Ho (Inria, France), Jonathan Protzenko (Microsoft Research, USA). "Aeneas: Rust Verification by Functional Translation." Proc. ACM Program. Lang. 6, ICFP (2022), 711–741. 这份 PDF 是 arXiv:2206.07185v2 [cs.PL], 28 Sep 2022(43 页,含附录式的长版内容)。

读法说明:Section 1、2、5、6、7 和 8 仔细读了;Section 3(操作语义)和 Section 4(symbolic semantics、region abstraction、Figure 13 的翻译规则)只略读,没有检查形式元理论。这份论文**没有**元理论证明(soundness 被列为 future work)。

**重要的时间差**:这是 2022 年的论文,后端是 F*,当时不支持循环、trait、闭包。现在的 Aeneas(07 号论文使用的)输出 Lean 4,支持更多特性。下面标"背景知识"的内容不是出自这三篇论文,是我对后续版本的记忆,使用前要对照当前 Aeneas 文档核实。

## 一句话
Aeneas 利用 Rust 的所有权和借用纪律,把"不含 unsafe、不含内部可变性"的安全 Rust 翻译成不依赖内存模型的纯函数程序(借用通过 forward/backward 函数表达),验证者直接在 F*(后来是 Coq/Lean)里证函数性质,无需做内存推理。

## 问题与动机
- 现有 Rust 验证器(Prusti/Viper、Creusot/Why、Verus/SMT、RustHorn 的 prophecy 变量)要引入注解语言或预言变量,且多为 intrinsic、自动化风格。
- 借用的难点是非局部性:结束一个借用要把更新传回被借用的变量。
- Aeneas 的洞察:引用在大多数程序里只是性能/内存布局的实现细节,线性类型纪律保证程序本质上是函数式的,因此可以直接翻成纯 lambda 项;证明者专心证函数性质,不被 separation logic/modifies 子句拖累。

## 方法
- **LLBC(Low-Level Borrow Calculus)**:Rust MIR 的一个子集,操作语义是值导向、所有权导向的,没有内存、地址、指针算术。环境把变量映射到值,值里带 `loan`/`borrow` 标记(Section 3:mutable/shared borrows、reborrow、borrow 的惰性终止)。借用的健全性用"loan 的语义准则"保证,而不依赖 Rust 的 lifetime 检查(所以 Aeneas 本身是一个借用检查器,甚至接受 rustc/Polonius 拒绝的少数程序)。
- **符号语义与 region abstraction**(Section 4):把函数调用对所有权图的影响抽象成 region abstraction,调用是不透明的、只依赖签名,翻译是模块化的。
- **函数式翻译**:每个函数产生一个 forward 函数,以及对每个返回借用的 region 产生一个 backward 函数。例子:`ref_incr(x: &mut i32)` 翻成 `ref_incr_fwd (x: i32): result i32`(`i32_add` 在溢出时返回 Fail);`choose` 得到 `choose_fwd` 和 `choose_back`;`list_nth_mut` 得到 `_fwd` 和 `_back`,后者重建列表。backward 函数类似 lens 的 put。
- 所有可能失败的运算(整数溢出、断言、panic)都在 error monad `result` 里:`Fail | Return x`。
- 实现(Section 5):Charon(Rust 编译器插件,9.5 kLoC)生成 LLBC 的 JSON,Aeneas(OCaml,13.5 kLoC,其中 6 kLoC 是解释器、4 kLoC 是翻译和抽取)做翻译;同一个解释器有具体和符号两种模式。每应用一条规则都检查大量不变量(环境良类型、借用一致、shared 值不含 mutable loan 等)。输出是可执行的纯程序。
- 其他机制:递归函数自动加 `decreases` 注解并引用用户维护的 `Foo.Lemmas.fst` 里的终止性引理;可把模块标 `opaque`,生成只有声明没有定义的接口,由用户写假设引理;可把 monad 升级成"外部世界 + 错误"的 state-error monad,得到轻量 effect 系统;外部依赖同样按需生成接口。证明风格是 extrinsic(对已翻译函数证引理),不是在 Rust 源里加注解。

## 支持的 Rust 子集与限制
这里的内容是 2022 年的状态,出自论文。

- **总体范围**:safe Rust,不含 unsafe,不含内部可变性(`Cell`/`RefCell`)。unsafe 部分建议用 RustBelt 补充。
- **循环**:**当时不支持**。具体语义(concrete semantics)支持循环,但符号语义不支持;只支持递归函数。Section 7 说循环和控制流 disjunction 是最先要做的工作。控制流中的分支还要求处于尾位置(需要复制 continuation)。
- **数组/切片/Vec**:论文里没有讨论数组或切片。案例里的数据结构是链表(`Box<List<T>>`)和哈希表的槽位(`Vec` 在哈希表里被使用,"slots vectors"),没有专门讲 Vec/数组的语义模型。
- **整数溢出**:每个算术运算是带检查的原语(`i32_add`、`u32_sub`),溢出时返回 `Fail`,即 Rust debug 语义下的 panic;**没有回绕语义的讨论**。哈希表案例明确指出算术前置条件会出现在规格里(例如"insert 失败当且仅当 key 不存在且 size 达到 usize_max"),并有手动防溢出检查(`capacity <= usize::MAX / 2 / ...`)。
- **trait**:**当时不支持**("once we support traits");泛型有(参数多态),但 key 类型固定为 usize,以后再泛化。
- **闭包/函数指针**:当时不支持,作者认为"自然契合",只是工程问题。
- **借用的限制**(Section 4):函数签名里不允许嵌套借用;不能用含借用的类型实例化多态函数;类型声明里不能含借用;借用覆盖(borrow overwrite)在嵌套可变借用下会让符号解释器卡住。函数体内部可以任意嵌套借用。
- **unsafe**:不支持(设计选择)。
- **浮点**:论文完全没有提及。
- **外部世界**:通过 opaque 模块和 state monad。
- **背景知识(未在论文中,须核实)**:后续版本输出 Lean 4/Coq/HOL4/F*;支持循环(用 fixed-point 组合子,循环体翻成递归,需用户给终止度量或用 partial fixpoint)、trait(07 号论文说泛型 + trait bound 需要单态实例,但一般的 trait 支持已经有)、闭包、`Vec`/数组/切片的标准库模型,整数用有界标量类型(如 `U32`)带 checked 运算;浮点我印象中没有可用模型。07 号论文佐证了其中几点:Lean 后端、Rust `while` 变递归并带终止义务、`progress` 和 `scalar_tac` 这两个 tactic。

## 证明了什么 / 可信基
- 论文**没有**证明翻译的 soundness。Section 7 只说"下一步是对 soundness 的证明,可能针对 Stacked Borrows 和/或 RustBelt"。Section 3、4 是形式化的定义与规则,不是机械化的元定理。
- 因此可信基包括:Charon(MIR→LLBC)、Aeneas 的 OCaml 实现("The implementation is, naturally, trusted";作者用大量运行时不变量检查增加可信度)、Rust 编译器(MIR 的语义)、证明助手本身。
- Aeneas 把借用检查换成语义检查,因此可信度不依赖 rustc 的借用检查器。

## 结果
- 工具规模:Rust 部分(Charon)9.5 kLoC,OCaml 13.5 kLoC(摘要里写 "10,000 和 14,000 行"),另有 6 kLoC 注释。
- **主案例:可扩容哈希表**(insert/get/get_mut/remove,桶是链表,按阈值自动扩容),证明它"在函数意义上表现为一个 map"。证明了 `insert_no_resize` 正确(新键映射到新值,其他键不变)以及 `try_resize` 在函数意义上是恒等;不变量有两个(每槽内键两两不同;每槽内所有键哈希正确)。
- **工作量:4 人天,201 行 Rust(不含空行与注释)**。作者给出的对比:VST 的不扩容哈希表练习,学生约 3 天;CFML 验证 OCaml 哈希表约 1 周;Low* 的命令式 map 要数周全职。这些是询问专家估计,不是实测对比。
- F* 的缺点:SMT 驱动,没有交互式证明上下文,不适合 extrinsic 函数式证明;作者期待 Coq 这类 tactic 后端。
- 另有 B-epsilon 树(正在进行)、`get_suffix_at_x` 这类被 rustc 拒绝而 Aeneas 接受的程序、序列化到磁盘的 opaque 模块例子。
- 没有报告发现 Rust 程序里的 bug。

## 局限
- 论文自己承认的:无循环、无 trait、无闭包、嵌套借用限制、含借用的 ADT 不支持、尾位置分支、没有 soundness 证明、F* 后端的体验。
- 评估只有一个中等规模案例(201 行)加若干微基准。
- "生产力提升"的比较基于第三方估计。
- 不适用于 unsafe 或内部可变性的代码。
- 这是 2022 年的快照,很多限制后来已被工程解决(背景知识)。

## 对我们项目的意义
- **可行性**:
  - (2) 权重 pack/unpack 双射:这是典型的"整数索引变换 + 数组读写"。Aeneas 的强项是消除内存推理,而我们的代码本来就是纯函数(索引映射),没有别名,所以不会触碰借用的复杂部分。关键问题不是 Aeneas 的借用机制,而是循环和数组的支持程度(2022 论文里都没有)以及证明双射本身的数学难度。建议把"索引映射函数 `f: 逻辑坐标 → 物理偏移`"写成无循环的纯函数,双射定理针对这个函数及其逆函数证明(例如 `inv(f(x)) = x` 在界内加 `f` 的值域),再用一个薄的循环壳循环调用它。单元素函数的证明与循环无关。
  - (6) 选择规则 sound/total:一条有序规则表加 first-match,是链式 if / match 的纯函数,无借用,几乎是 Aeneas 最容易的情形。有关的性质(资源上限成立、总函数)是纯算术,07 号论文的同类例子可以直接参考。
  - (7) SPIR-V 解析器:`rspirv` 是外部 crate,会触及不支持/不透明的边界。可行的做法是把 rspirv 视为不可信输入,验证 "目标生成函数" 而不是解析器;或者承认它是可信基,用差分测试和输出可检的 Lean 目标来兜底。这是我的判断,不是论文结论。
- **Rust 代码应该长什么样**(综合 08/09/07):
  - 纯函数、不使用 `unsafe`、不使用 `Cell/RefCell`、不使用 `dyn`。
  - 入参和返回值尽量传值或共享引用;避免可变借用,尤其避免嵌套可变借用和含借用的结构体、含借用的泛型实例。
  - 单态,不带 trait bound 的泛型。
  - 循环写成小的、有明确界的函数,或者直接写成递归;每个循环单独成函数,方便写不变式。
  - 所有算术用 checked(默认),需要回绕的地方显式用 `wrapping_*` 并且先确认 Aeneas 对它有模型(需核实,2022 论文没有)。
  - 数据用 `[u32; N]`/`Vec<u32>`/切片之前,先查当前 Aeneas 的标准库模型(背景知识)。
  - 避免浮点;FP16 的数值内容留在 shader 一侧,本项目 (2)/(6) 都是整数。
- **预期证明工作量**:论文唯一的量化数据是"201 行 4 人天"(F* 后端、有经验的作者本人、链表式哈希表)。不能直接外推到 Lean 和我们的问题。定性:(6) 小,(2) 中等(取决于排列的数学结构),并且前期有工具链安装/版本固定的固定成本(07 号论文的 Lean 版本漂移经验)。
- **u32 溢出的呈现**:每个 u32 加减乘对应一个可失败的原语(`u32_add`、`u32_sub`、`u32_mul`),溢出返回 `Fail`。所以每条定理都要写前置条件(例如各维度乘积 < 2³²)才能得到 `Return`;反过来,总函数性/不失败也是一个要证明的性质,正好对应 C++ 里"u32 索引不能溢出"的隐含假设。定理应写成:"若输入满足 P,则函数返回 `Return v` 且 `v = spec`"。如果 C++ 依赖 u32 回绕,Rust 版本不能直接用普通运算符,要用显式回绕运算并确认其模型。

## 值得细读的章节
- Section 2(通过例子理解 forward/backward 翻译,15 分钟就能读完)。
- Section 5("Supported Aeneas Features":opaque 模块、decreases 引理、state-error monad,以及实现规模和可信性说明)。
- Section 6(哈希表案例:怎么写规格,算术前置条件怎么出现)。
- Section 7(局限的完整清单)。
- Section 3、4(语义与翻译规则)可以先略过,只在需要理解为什么 Aeneas 不需要内存推理时回看。

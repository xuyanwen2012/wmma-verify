# 12-faial-cav21.pdf

## Citation
- 标题: **Checking Data-Race Freedom of GPU Kernels, Compositionally**
- 作者: Tiago Cogumbreiro (UMass Boston), Julien Lange (Royal Holloway, University of London), Dennis Liew Zhen Rong, Hannah Zicarelli (UMass Boston)
- 出处: PDF 上没有印出会议名或 arXiv 号; 这是**匿名化的投稿稿**(工具名写作 "Faial (anonymized name)", 正文残留一条审稿备注 "TCnoteR1: what is the unsupported kernel by our tool?"), 文件名提示 CAV 2021。论文第 13 篇自述它是 "our CAV 2021 paper [17]" 的前身。
- 页数: 28 页(正文 21 页 + 参考文献 + 附录 A 的 Faial 演示)。已读全文。图 8 的曲线数值无法从文本提取, 只看了作者的文字结论。

## 一句话
提出 "access memory protocols"(只记录"哪个线程在哪个下标读/写"的行为类型), 通过 barrier aligning + splitting 把 GPU kernel 的 data-race freedom 精确归约为 SMT 公式, 理论在 Coq 里机械化, 工具 Faial 在 227 个真实 kernel 上验证出 217 个。

## 问题与动机
- 现有 DRF 工具: 符号执行(GKLEE/SESA)展开循环、超时; Hoare 逻辑(GPUVerify)需要循环不变量且误报多; SMT 展开(PUG)**不健全**(漏掉同步循环里跨迭代的竞争)。
- 例: NVIDIA 矩阵转置教程里 `transposeDiagonal` 在外层 `r` 循环里, 第 r+1 轮对 tile 的写与第 r 轮对 tile 的读之间没有 barrier, 存在跨迭代竞争(r=1, N=2 触发)。GPUVerify 误报, PUG 漏报。

## 方法
- **Protocol 语言**: 每个共享数组一个 protocol; 未同步片段 `u`(skip、`rd/wr[n]`、序列、`forU`)与已同步片段 `p`(`u;sync`、序列、`forS`)在语法上区分。语义: 每个线程把 `tid` 代入得到访问集合, 并发线程的访问在一个 phase(两次 barrier 之间)里取并; `sync` 切分 phase; 一个 phase 内只要有两个不同线程访问同一下标且至少一个是写就是 race。
- **Well-formed**: `forS` 至少含一个 sync、至少迭代一次、界不依赖 `tid`(即 barrier 不在线程分歧的控制流里)。
- **Barrier aligning (§4.1)**: 把 `u1; forS x in n..m {p; u2}` 改写成"前缀 + 对齐循环(循环体以 sync 结尾) + 末次迭代尾部", 使循环不再把访问"漏"到下一轮; 定理 1: 对齐保持并反映 DRF。**Compositionality (定理 2)**: 对齐后各 sync 之间的片段可独立分析。
- **Splitting (§4.2)**: 对齐协议拆成符号 trace: 引入两个符号线程 `t1,t2`(`1≤t1<|T|`, `0≤t2<t1`), 把 `forU` 当作 `var x in n..m` 绑定变量, 定理 3: splitting 保持并反映 DRF。这是"两线程抽象"(GPUVerify 用纸笔证明过)的机械化证明。
- **SMT 编码 (§5)**: 每个 trace 变成无存在量词的公式("下标相等且至少一写"是否可满足), 全称变量提到最前, 用 Z3; 循环用全称量词表示, 不展开。
- **推断 (§5)**: libclang 解析 CUDA, SSA、代码切片, 为每个共享数组抽 protocol; 循环规范化(步长 s 变 1 + 整除条件, 幂次循环用 `powerof`); 同步的条件语句内联成两份程序。

## 证明了什么 / 可信基 (trusted base)
- Coq 机械化: align / split / seq 三步各自"保持并反映 DRF", 即(在 protocol 层)不漏报也不误报; 论文称这是该领域首个 GPU DRF 分析的机械化证明。
- 可信基(论文自述 "the only source of approximation ... stems from the inference of protocols from CUDA kernels"): CUDA -> protocol 的推断(libclang、SSA、切片、循环规范化)**未验证**; SMT 编码(protocol 语义 -> 公式)与 Z3; 以及 protocol 对真实 GPU 语义的充分性(见局限)。
- 抽象掉了数据值: protocol 只看"在哪", 不看"读到什么", 所以依赖数组内容做下标的 kernel 会误报(Test 5 `read-index`)。

## 结果
- Claim 1(5 个刁钻 kernel, 每个有 racy/DRF 两版): 通过 4/5; GPUVerify 1/5; PUG 0/5; GKLEE 0/5; SESA 0/5。Faial 唯一失败是 Test 5(2 个误报, 因数据抽象)。
- Claim 2(合成基准, 250 个 DRF kernel, 5 类构造, 重复 1 到 50 次, 超时 90 s): 5 类里 4 类增长最慢、全部用例 ≤0.46 s; 最大规模下 access/conditional/unsync-loop 最快, barrier 第 2, sync-loop 第 3; 嵌套同步循环 >17 层才超时(真实 kernel 最多 3 层)。其它工具在 5 类实验里均指数增长。
- Claim 3(227 个真实 DRF kernel: NVIDIA SDK 2.0 的 8 个、SDK 5.0 的 166 个、C++ AMP 的 20 个、gpgpu-sim 的 33 个): Faial 正确 96.0%(图 9a 为 218 个), 误报 4.0%(9 个); GPUVerify 67.4% 正确、20.7% 误报、11.5% 超时(60 s); PUG 34.8% 正确、62.6% 不支持。**文内数字不一致**: 摘要/引言写 "217 out of 227"、"1.41×/1.42×", 图 9a 却是 218(96.0%), 结论写 229 个真实 + 258 个合成(与 227/250 不符); 引用时请用图 9 的数字并注明。
- 评估前对数据集有预处理: 去掉 GPUVerify 注解(含 64 个循环不变量), 22 个 kernel 内联数组函数调用, 8 个简化控制流。

## 局限
- 作者自述: 只实现了 group(workgroup)级 barrier, 不支持 warp 同步和 atomics(称 "mostly engineering effort"); 不支持嵌在同步循环里的同步条件语句; 不支持递归、别名在循环里; 假设各数组互不相交; `split` 对同步循环嵌套深度指数膨胀。
- 我的看法: (1) 误报来源是"忽略数据值"; (2) 定义的 race 把良性 race 也算在内; (3) 语义是 SC + barrier 分 phase(源自 GPUVerify 的 SDV 语义), **没有 GPU 内存模型**——phase 内"同下标且一写"才是 race, 默认 barrier 提供全体可见性, 这个假设在 Vulkan memory model 下需要单独论证; (4) 跨 workgroup 的竞争只说"是 intra-group 的特例", 没有展开。

## 对我们项目的意义
- **子项目 8 (共享内存竞争 + barrier 正确性) —— 最贴近的技术路线**:
  - protocol 语言极小(几个构造), 在 **Lean 4** 里重做成本低: 语法、big-step 语义、`align`、`split`/`seq`、"保持并反映 DRF"定理, 三步引理链(各自是对"访问对 ϕ"的包含关系的归纳)可平移。Lean 内可用 `omega` 直接处理 QF_LIA 的 Y 公式, 无需 Z3 进入可信基。
  - 对 GLSL: `shared` 数组 + `barrier()`(workgroup 级) 与 CUDA `__shared__` + `__syncthreads` 对应; `gl_LocalInvocationID`(含 2D/3D) 对应多维 tid; shared 数组带 `[a][b]` 下标或展平下标都是 protocol 的 `rd/wr[n]`。我们的 shader(分块 GEMM/im2col 暂存 tile)正是 Faial 擅长的 "写 tile -> barrier -> 读 tile" 的结构, 而且 workgroup 大小与循环界是**具体常数**, 公式甚至可由 `decide`/`omega` 对每个变体直接闭合, 不需要符号 |T|。
  - 必须改动/补充: (a) barrier 要对应 SPIR-V `OpControlBarrier`, 语义取决于 execution/memory scope 与 semantics 位(workgroup 内存要 AcquireRelease|WorkgroupMemory); 需要一条"phase 模型 ⇐ Vulkan memory model 的 happens-before"的适配性引理(这些论文均没有); (b) **coopmat**: `coopMatLoad/Store/MulAdd` 是 subgroup 作用域的集体操作, fragment 元素与调用的对应实现定义, 所以不能按"每个线程写下标"建模, 应把一次 coopMatStore 到 shared 的整块 tile 区域当作"整个 subgroup 的一个原子访问足迹", 并加"uniform control flow"的良构条件(类似它的"sync 循环界不依赖 tid"); (c) subgroup 级同步/`subgroupBarrier`/atomics 论文未覆盖(自述), 需扩展; (d) 若 shader 用 `if (gl_LocalInvocationID...)` 分歧后再 barrier, 就违反 well-formedness, 需要检查。
- **子项目 7**: protocol 可由 Rust(rspirv)从 SPIR-V 提取("按数组一个 protocol"), 比抽 CUDA 源码更可靠(SSA 已有, 循环结构化), 把"推断"这个未验证环节缩小到 SPIR-V 解析。
- **子项目 1**: protocol 里的下标表达式即我们的索引数学, 竞争公式是"两线程下标不同"的单射性检查, 与 05 的双射判据同源。
- **子项目 3 (split-K)**: 若多个 split-K 切片 workgroup 写同一输出, 则属于跨 workgroup 竞争, 本文不涵盖; 但"各切片写不相交的 partial buffer 区间"是同类公式。

## 值得细读的章节
- §2 (p.3-7): 竞争实例与 protocol 例子, Listing 2.3 的 aligning。
- §3 Fig. 2 (p.8): 语法/语义/well-formedness/race 定义(全文核心, 一页纸)。
- §4 Fig. 3-4 (p.10-11): `align`、`split` 的定义与定理 1-3。
- §5 (p.12-14): 推断、循环规范化、SMT 编码(Example 2)。
- §6 Table 1 + Fig. 5-6 (p.15-16): 刁钻用例, 其中 Test 5 展示数据抽象的代价。

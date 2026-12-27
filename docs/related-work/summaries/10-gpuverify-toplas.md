# 10-gpuverify-toplas.pdf

## Citation
Adam Betts, Nathan Chong, Alastair F. Donaldson, Jeroen Ketema, Shaz Qadeer, Paul Thomson, John Wickerson. "The Design and Implementation of a Verification Technique for GPU Kernels". ACM Trans. Program. Lang. Syst. 0, 0, Article 0 (December 2014), 49 pages. DOI 以 "0000000.0000000" 占位 (预印版式)。这是 OOPSLA'12 论文 (11 号文档) 的修订扩展版。

阅读范围: 摘要、引言、Sec. 2 (背景)、Sec. 3 (语义)、Sec. 4 (两线程归约及完整证明)、Sec. 5.1-5.3 (实现) 都读了; Sec. 6 评估和 Sec. 7 相关工作较仔细读; Sec. 5.3 的候选不变量规则列表与参考文献只略读 (与 OOPSLA 版基本相同); Fig. 4-6 的各条规则形式只读了正文说明, 没有逐条核对。页码 = PDF 页码 = 文中 "0:N"。

## 一句话
在 OOPSLA'12 版基础上补全了多 workgroup 语义 (inter-group race)、两线程归约的**完整 soundness 证明** (equality 与 adversarial 两种抽象, 部分用 Isabelle 机械化) 以及更大规模的新评估 (162 kernel, 全部验证)。

## 问题与动机
同 11 号文档: 在不依赖 sub-group 大小的前提下证明 data race freedom 与 barrier divergence freedom, 且避免线程交错与量词。新增动机: 单 group 模型不够, 需要 inter-group race; 原论文只有 proof sketch, 但 PUG 等也用同样的归约, 需要严格证明 (p.3-4 "Contributions in Relation to Prior Work")。

## 方法
- **Sec. 2 (p.4-9)**: GPU 架构、sub-group、谓词化执行、barrier、race 与 divergence 的非形式定义; Fig. 2 litmus (同 OOPSLA Fig. 4)。
- **Sec. 3 SDV 语义 (p.9-18)**:
  - 开头 (p.9-10) 说明为何 divergence 假设 "整个 group = 一个 sub-group" (举例 AMD 64, Nvidia 32, ARM 1), 而 race 假设线程完全异步; 并明确 "SDV 语义不试图直接刻画真实 GPU 的执行 (真实 GPU 是同步与交错的混合), 而是作为证明 race/divergence freedom 的基础"。
  - KPL (Fig. 3, p.11): 现在带 `groups: n` 与 `threads: n`; 只有一个 shared/global 数组 `sh` (论文论证 shared memory 可视作 global 的一部分, 地址里带 group id)。
  - 状态与规则: 线程状态 (lid, l, sh, R, W), group 状态, kernel 状态 (Fig. 4-6, p.14-16); inter-group race 规则 K-INTER-GROUP-RACE: `kernel_race(κ) = ∃ i≠j ∈ G. fst(κ(i).W) ∩ fst(κ(j).R ∪ κ(j).W) ≠ ∅`, group 级的 R/W 集合不在 barrier 清空 (barrier 不能同步不同 group)。
  - 3.3 (p.18): 所有定义在 Isabelle 中形式化, 发表在 Archive of Formal Proofs (Wickerson 2014)。
- **Sec. 4 两线程归约 (p.18-24)**:
  - 论证 race 与 divergence 是 "成对" 性质; 把 (G,T) 限制到恰好两个线程的所有 (G', T') 上检查; 实现里用符号常量代表两个任意线程。
  - Fig. 7 (p.20): G-SYNC-EQ (barrier 处 shared state 设为任意但各线程一致的值), 以及 adversarial 的 T-READ-ADV / T-WRITE-ADV / G-SYNC-ADV (读得到任意值, 写把 shared state 设任意值)。
  - **Theorem 4.1 (equality 抽象的 soundness)**, **Theorem 4.2 (adversarial)** (p.21-23): 若 P 在任一 (G',T') 的抽象执行下都不到 error, 则不存在到 error 的具体执行。证明: 反证; 从具体执行中取出出错的两线程 s,t, 定义投影 `proj_{s,t}` 与映射 E(ρ), 对其他线程导致的 loop 额外迭代, 当 s,t 都已退出循环时用 K-DONE 提前退出 (用 dropUntil)。需要 R/W 集合带线程 id 标签, 才能投影 (这是 Isabelle 里证不下去时发现的, p.23)。
  - **不完备性 (Sec. 4.1 末, p.23)**: 抽象允许更多行为, 可能在真实不可达代码 (被其他线程造成的无限循环挡住) 里报 race。例: `while (lid = 0) continue; sh[42] := lid`。
  - 4.2 (p.23-24) Isabelle 的使用: 定义全部形式化; Theorem 4.1 的证明只机械化了 "outline" ("partial mechanization"); 原因 KernelStates 类型复杂、规则多、"fresh" 变量需要绑定器处理 (引用 Urban & Narboux 的 "binders, renaming, capture-avoiding substitution is very often a major problem"); 即使不做证明, 严格类型也发现并修复了若干定义歧义。
- **Sec. 5 实现 (p.24-32)**: Clang/LLVM -> Boogie (文中提到后来用 Bugle, 基于 LLVM IR 的前端取代 Clang AST 前端); 浮点用 uninterpreted function (理由: 浮点算子不用于数组下标或同步相关控制流); 指针 (base, offset) 编码 + Steensgaard 分析; 两线程谓词化变换 (Fig. 8-9, p.26, 28), 带 `assume` 限制 gid/lid 范围及 "同 group 时 lid 不同"; 访问集合用 `WR/RD_exists/elem` 非确定性编码; **inter- vs intra-group 区分** (p.30): 若两线程同 group, 这些变量扮演线程级 R/W 集合, barrier 清空 (assume exists 为假); 若不同 group, 扮演 group 级集合, barrier 不清空。5.3 Houdini + 候选规则 (同 OOPSLA, 规则加了 id 可以是 local id 或 global id)。

## 证明了什么 / 可信基
- 证明了 (纸面): 两线程归约在 equality 与 adversarial 抽象下对 SDV 语义可靠 (Thm 4.1/4.2); 工具是否正确依赖于前端翻译 + Boogie + Z3。
- Isabelle: 全部语义定义机械类型检查; soundness 证明只部分机械化 (outline)。因此 "完整证明" 是手工纸面证明。
- 可信基: SDV 语义对真实 GPU 的忠实度 (只作为证明基础, 未与硬件对照); 前端 (Clang -> Boogie, 其中指针模型/浮点抽象); Boogie/Z3; 候选不变量无需信任 (Houdini 丢弃不归纳者)。
- 性质范围: 仅 data race (intra 与 inter group) 与 barrier divergence; 不含功能正确性、数值正确性、atomics、弱内存模型。

## 结果 (具体数字)
- 基准: 162 个 kernel (AMD SDK 71, CUDA SDK 20, C++ AMP 20, Basemark CL 51); 注意 TOPLAS 版 Basemark 比 OOPSLA 少 1 个 (脚注 16: 因一个已报告给 Rightware 的问题而丢弃), 评估集因此为 70 (OOPSLA 为 71)。同样剔除了 7 个 atomics 与 12 个二重间接 kernel。
- 6.1 对旧评估的总结 (p.34-36): 评估集 49/70 (69%) 全自动; 其中 48 个 <=10 秒, 最长 17 秒; PUG 对比同 OOPSLA (3 个误报, 6 个超时 5 分钟, 7 个漏报 = 1 divergence + 6 race, GPUVerify 无漏报)。
- 6.2 新评估 (p.36-39): 对失败的 benchmark 手工加不变量或增强推断, 然后打开 inter-group race 检查并继续, 最终全部 162 个验证通过。三个 kernel 做了小的简化: 两个 binary search 加 `assume` (输入严格有序); 一个 quasi random sequence kernel 含故意的良性 read-write race, 通过插入 barrier 消除。还有若干需修改的: histogram 的非原子自增 (良性 race, 改为写不相交位置); Floyd-Warshall 一步的加法可能溢出导致 race, AMD 联系人认为是误报, 用 "假设不溢出" 的加法抑制; 发现 AMD SDK DwtHaar1D 里一个非良性 race (下标表达式错, AMD 后来独立修复)。
  - 实验机: 1.15GHz AMD Phenom, 5.8GB, Ubuntu 64 位, GPUVerify nightly 2013-08-08, Z3 v4.3.1; 10 次平均; 超时 1800 秒。
  - **性能**: 162 个中 132 个 <10 秒; 最长 1643 秒, 是 AMD SDK 里无循环的 FFT (耗时全在 race 检查, 与不变量推断无关)。
  - **inter-group 开销** (Fig. 11): 除两个例外, 开启 inter-group 检查后时间相差不大或变慢; 两个反常: CUDA SDK 的 histogram 在只查 intra-group 时反而慢 3.4x, AMD SDK 的 bitonic sort 慢 1.5x; 换 CVC4 后 histogram 不再反常, bitonic sort 仍有 1.3x。作者归因于求解器 "quirks"。
  - **adversarial vs equality** (Fig. 12): 155/162 在全部强制 adversarial 时即能验证; 其中污点分析 (taint analysis, 找出能影响控制流的数组) 在 130 个里让所有数组都用 adversarial, 25 个里不必要地用了 equality; 需要 equality 的 7 个里污点分析选对 3 个, 4 个选错导致误报 (两个 binary search, 一个 Floyd-Warshall pass, 一个带良性 race 的 parallel scan)。强制 equality 时有 4 个超时 (30 分钟); 多数 benchmark adversarial 更快; 5 个离群点 equality 至少快 2 倍, 最坏 adversarial 比 equality 慢 5.3x (Sec. 6.2.3 原文: "in the worst case verification is 5.3x slower")。
- 6.3 (p.40): CUDA SDK 2.3 N-body 的 write-write race 确认并在 3.0 修复。
- **6.4 两线程归约的有效性 (p.41-42, Fig. 13-14)**: 以树形归约 kernel (`for d = N/2; d>0; d/=2 { if (lid<d) A[lid]+=A[lid+d]; barrier(); }`) 为例, 用 Python 脚本生成显式 N 线程 Boogie 程序; 两边都手写必要不变量并关掉推断。GPUVerify 的验证时间几乎不随线程数变化; 显式建模时间近似指数增长, 128 线程时超过 30 分钟超时; SMT query 大小: 显式建模随线程数**二次增长** (需要二次个约束保证线程 id 互不相同), 两线程归约则固定大小 (只是一个位向量常量不同)。线程数范围 2 到 128。

## 局限
- 论文自述: "improving the automatic invariant inference ... to lower the rate of false positives ... key for industrial uptake" (Sec. 8)。全部 162 个能验证是靠手工加不变量/改 kernel/覆盖污点分析, 并非全自动。
- 抽象不完备 (Sec. 4.1); 无 atomics (有原型 Bardsley & Donaldson 2014), 无 warp 级同步 (有选项), 无弱内存模型 (相关工作里提到 Alglave 等 ASPLOS'15 的弱行为: "Neither GPUVerify nor GKLEE provides the necessary support ..."); 一个 group 在两个线程内的 Thm 只对结构化 (if/while) kernel, 非结构化 CFG 见 Collingbourne 等 2013 (现行实现基于该扩展)。
- 间接下标 `A[B[lid]]` 需要 barrier invariants (Chong 等 2013, 需用户手写)。
- 浮点抽象; 前置条件缺失导致误报 (32 位溢出)。
- 机械化只覆盖定义, 没有覆盖证明; 工具链 (Clang/Boogie/Z3) 不在证明范围内。

## 对我们项目的意义
- **子项目 8 (race 与 barrier)**: 这是正式的基础文献。我们可以在 Lean 里定义一个 KPL 风格的 SDV 语义 (加上 SPIR-V 的 `OpControlBarrier` 与 shared storage class), 并把 Thm 4.1 在 Lean 中重新证明 (Isabelle 没完成, 但论文给出了完整纸面证明和 "R/W 需带线程 id" 的关键提示 p.23)。可定位为一个有价值的 Lean 副产品。
- **子项目 1 (索引/越界)**: inter-group race 要求不同 workgroup 写入集合不相交, 这在 conv2d 的输出 tile 划分上就是 "tile 索引到输出地址是单射" 的 omega 证明; 候选规则 (`lid + C`, 步长模 SZ, 连续块) 的模式同我们 weight/tile 加载的访问模式。
- **子项目 3 (split-K 分割与求和)**: split-K 的各 K-slice 写各自 partial buffer (不重叠) 就是 inter-group race freedom 的一个实例; merge shader 的逐元素求和是 "每个线程写唯一元素" 的情形。论文对 inter-group 的处理 (集合不在 barrier 清空) 是现成的形式化。
- **子项目 5 (coopmat 语义)**: SDV 语义的 "每线程 shadow copy + barrier 合并" 及 adversarial/equality 抽象的思路可以平移: fragment 元素的布局用 "任意固定的映射" (adversarial) 来抽象, 证明与布局无关。但 GPUVerify 完全没有 subgroup 级矩阵操作, 需要自己扩展: coopmat 的 load/store 要求 "All invocations in the scope must be active" (28 号文档 Slide 6), 在该模型下恰好是 "谓词在 subgroup 内一致" 的检查, 可复用 barrier divergence 的规则形式。
- **子项目 7 (translation validation)**: 论文的流水线 (前端翻译 + 谓词化 + 不变量推断 + SMT) 是 SPIR-V 到 Lean 目标生成的参考; 同时他们的后续工作 Bugle 基于 LLVM IR, 说明应在编译器 IR 层 (我们对应 SPIR-V) 而非源码层做, 才能抓到编译器引入的问题。浮点用 uninterpreted function 的做法对我们的 race/索引证明足够。
- **子项目 4 (误差界)**: 无直接帮助 (浮点被抽象掉)。但 "浮点不得参与下标与同步控制流" 的前提可作为我们 shader 的一条结构性性质先证明。
- **子项目 6 (选择规则)**: 无。
- 对评估设计: 6.4 的 "显式 N 线程 vs 两线程" 对比实验 (query 大小二次增长) 可以在我们的 Lean/bv_decide 路径复现, 用来论证为何要做两线程归约。

## 值得细读的章节
- Sec. 3 开头 (p.9-10): 为什么 divergence 与 race 取相反方向的保守假设。
- Fig. 4-6 + 对应正文 (p.14-17): SDV 全部规则, 尤其 K-INTER-GROUP-RACE。
- Sec. 4 全部 (p.18-24): 两线程归约、Thm 4.1/4.2、不完备性例子、Isabelle 经验 (p.23 的 "R/W 须带线程 id")。
- Sec. 5.2 (p.26-31): 两线程谓词化变换、inter/intra 区别 (p.30)。
- Sec. 6.2.3 (p.38-40): adversarial vs equality 抽象的精度与开销数据。
- Sec. 6.4 (p.41-42): 两线程归约的规模论证。
- Sec. 7 (p.42-46): 相关工作, 含 Blom 等 2014 的 permission-based separation logic (论文未命名工具; 很可能与 VerCors 路线相关, 但此处文中未写) 与 CMP 协议验证的两进程归约的类比。
- 可略读: Sec. 2 (与 OOPSLA 重复), Sec. 5.1 的指针编码, Sec. 5.3 的候选规则细节。

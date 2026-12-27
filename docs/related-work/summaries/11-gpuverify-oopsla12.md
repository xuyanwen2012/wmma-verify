# 11-gpuverify-oopsla12.pdf

## Citation
Adam Betts, Nathan Chong, Alastair F. Donaldson, Shaz Qadeer, Paul Thomson. "GPUVerify: A Verifier for GPU Kernels". OOPSLA'12, October 19-26, 2012, Tucson, Arizona, USA. ACM 978-1-4503-1561-6/12/10. 19 页 (全文通读)。

## 一句话
给 GPU kernel 定义了 "synchronous, delayed visibility (SDV)" 谓词化操作语义, 把 data race 与 barrier divergence 的验证归约为对 "两个任意线程" 的顺序程序验证 (Boogie + Z3), 并用 Houdini 自动推断循环不变量。

## 问题与动机
- 两类使 GPU kernel 难写的 bug: data race 与 barrier divergence (Sec. 1, 2)。Race 概念清楚, 但 barrier divergence 在带循环的代码上没有形式定义。
- Sec. 2.2 Figure 4/5 的 litmus test (4 线程、嵌套循环里放 barrier) 在不同硬件上的最终 `A` 全都不同:
  - NVIDIA Tesla C2050: {{0,1,0,1},{1,0,1,0}}
  - AMD Tahiti: {{0,1,2,3},{1,2,3,0}}
  - ARM Mali-T600: {{0,1,2,3},{3,0,1,2}}
  - Intel Xeon X5650: {{*,*,*,1},{3,0,1,2}} (有些元素不同线程看到的值不同, 作者归因于 cache 效应)
  - 论文说 "the test result does not agree between any two vendors"; NVIDIA 的结果来自谓词化执行 (PTX `bar.sync` 在 warp 内只要有线程到达就视同全体到达), Mali 不做谓词化执行故得到 "直觉" 结果。
- 需求: 可移植的正确性要求不能依赖 sub-group 大小。

## 方法
1. **KPL 语言 + SDV 语义 (Sec. 3, Fig. 6-8)**: 结构化语言 (if/while/break/continue/return/call/barrier)。线程执行被谓词化 (`if` 展开为 `p`/`¬p` 谓词语句; `while` 在 "存在线程使条件为真" 时继续)。每个线程有 shared memory 的 shadow copy, 记录 read/write 集合; 写对其他线程的可见性延迟到 barrier。
   - 关键规则: G-DIVERGENCE (barrier 处谓词在线程间不一致 => error); G-RACE (全部线程活跃到达 barrier, 且存在 i≠j 使 (R_i ∪ W_i) ∩ W_j ≠ ∅ => error); G-SYNC (无 race 时用 `merge` 合并写集合并清空 R/W)。
   - 假设选择 (Sec. 3 开头): 查 divergence 时假设整个 group 是一个 sub-group (最保守); 查 race 时假设线程间完全异步 (每个 sub-group 一个线程)。因此证明成立后对任意 sub-group 大小可移植。
2. **两线程归约 (Sec. 4.2, Fig. 10)**: 显式建模所有线程需要量词, 导致 Z3 判定不了 (micro kernel 需分钟, 大 kernel 内存耗尽)。改为对一对任意不同线程 (符号常量 `lidX1, lidX2...`) 建模, `while(∃t. t.p)` 变为 `LC1 || LC2`。需要对 shared state 抽象:
   - adversarial abstraction: shared state 删除, 读变成非确定赋值;
   - equality abstraction: 两线程各有 shadow copy, barrier 处设为任意但相等的值。
   - 按数组选择: 过程间控制依赖分析找出可能影响控制流的数组用 equality, 其余用 adversarial。
   - 证明草图 (Sec. 4.2 末): 两种抽象都是原语义的过近似 (保留所有无 race/无 divergence 的状态, 且保留所有 race/divergence); 两个符号线程可模拟任意两个真实线程直到出错。
3. **Race 编码**: 每个 shared array 引入 `WR_exists/WR_elem/RD_exists/RD_elem` 四个变量, 用非确定性 "猜" 一个被访问元素来代替完整集合; 在 `LOG_WR_A` 内立即断言 `!(WR_exists_A1 && WR_exists_A2 && WR_elem_A1 == WR_elem_A2)`; barrier 处 `assume` 这些 exists 为假。Benign write-write race: equality 抽象下附加 "写入值不相等" 才报错。
4. **前端**: 基于 Clang/LLVM 把 OpenCL/CUDA 翻译为 Boogie。浮点用 uninterpreted function 建模; 指针用 (base, offset) 对加 Steensgaard 指向分析, 不匹配任何 base 则 `assert(false)`, 因此指向分析的 bug 不会导致不可靠 (Sec. 4.1)。
5. **Houdini 不变量推断 (Sec. 4.3)**: 区间/多面体抽象对这类程序无效, 改用 Houdini (从候选集合出发不断丢弃不归纳的候选直到不动点)。启发式候选规则包括: `A[lid + C]` => `WR_exists_A ==> WR_elem_A - C == lid`; `A[lid + i*SZ + C]` => `((WR_elem_A - C) % SZ) == lid`; strength reduction 版本; 连续区间 `lid*C <= WR_elem_A < (lid+1)*C`; "变量为 0 或 2 的幂" 规则 (`i&(i-1)==0, i<1, i<2, i<4, ..., i<D`) 用于树形归约。候选错误不影响可靠性。

## 证明了什么 / 可信基
- 证明目标: 对任意 sub-group 划分, 在 SDV 语义下无 intra-group data race 且无 barrier divergence (本文只做单 group 与 intra-group)。
- 可信基: SDV 语义本身 (是对硬件的抽象, 不是硬件模型; 论文也承认只是 "basis for proving"), 两线程归约的证明 (本文仅 sketch; TOPLAS 版给出完整证明), Clang/LLVM 前端到 Boogie 的翻译, Boogie, Z3, 指针/浮点的建模。**没有机械化证明** (TOPLAS 版才用 Isabelle 检查定义)。
- 不完备: 过近似, 会有误报 (如依赖具体浮点输入值、依赖 shared array 内容的间接下标)。

## 结果 (具体数字)
- 基准: 163 个 kernel (AMD SDK 2.6: 71 个 OpenCL; CUDA SDK 2.0: 20 个; C++ AMP: 20 个 (翻译为 CUDA); Basemark CL 1.1: 52 个商用 OpenCL); 事先剔除用 atomic 的 7 个和写 shared state 时二重间接寻址的 12 个。
- 训练集 92 个 (CUDA SDK + C++ AMP + Basemark), 评估集 71 个 (AMD SDK), 评估集事先对作者团队未知。每个 benchmark 超时 5 分钟; 平均 3 次; Core i7-2600 3.4GHz, 8GB, Windows 7, Boogie rev 2490, Z3 3.3。
- 训练集: 85/92 在 10 秒内验证; 最长 105 秒 (CUDA PrefixSum, 含复杂 bespoke 不变量); 无超时; 仅查 divergence 时全部在 10 秒内证明。训练集里仍有若干需要手工加不变量 (2 个 bespoke, 其余是树形归约所需的 offset 与 d 的关系不变量)。
- 评估集: **49/71 (69%) 全自动验证**, 其中 48 个 <=10 秒, 最长 17 秒; 仅查 divergence 时全部自动证明且每个 <10 秒; 终止 (成功或失败) 的 71 个中 68 个 <10 秒, 70 个 <59 秒; 1 个超时 (无循环的 FFT, 576 ELOC, 展开后 Boogie 近 10,000 行)。
- 候选不变量命中率: 所有成功验证中 81% 的候选不变量为真。
- 22 个失败的原因 (Fig. 14 + 正文): 13 个可通过更好的推断解决 (访问模式的细微变化 7, 向量分量作下标 3, 树形归约 3); 1 个需复杂 bespoke 不变量; 5 个缺少 kernel 参数的前置条件 (例: 依赖 `a+b >= a`, 32 位整数溢出时不成立); 1 个良性 read-write race; 1 个浮点输入派生下标的误报; 1 个 FFT 超时。
- 对比 PUG (CUDA SDK + C++ AMP 共 40 个; 两边都支持的 37 个): PUG 对 3 个正确 kernel 误报 (依赖线程对 shared 内容的一致看法, 需要 equality 抽象); PUG 平均更快, 但 6 个超时 5 分钟, GPUVerify 无超时; 对注入变异的 buggy 版本: GPUVerify 一般在约 5 秒内失败, PUG 约半秒, 但 PUG 有 7 个漏报 (1 个 divergence, 6 个 race), GPUVerify 无漏报。变异由脚本随机建议、人工确认并实施。
- 发现 CUDA SDK 2.3 N-body 例子的真实 write-write race, NVIDIA 的 Lars Nyland 确认 "It was a real bug", SDK 3.0 修复。

## 局限
- 只查 intra-group race 与 barrier divergence (单 group)。无 atomics, 无 warp 级同步依赖 (不能验证依赖隐式 warp 同步的 kernel; 论文对比 GKLEE 时明确这点), 无 shared 间接下标的精细抽象 (如 `A[B[lid]] = ...` 要求 `B` 的单射性, 前缀和后再索引这类 kernel 验证不了; 12 个 kernel 因此被剔除)。
- 浮点被抽象为 uninterpreted function, 不能证数值性质; 只在 "浮点不参与下标和同步控制流" 时有效。
- 2 线程归约不完备 (只在 TOPLAS 版明确讨论); 不变量推断依赖手工设计的启发式, 评估集 31% 失败。
- 评估基准都很老 (OpenCL 1.x/CUDA SDK 2.0 级别), 没有 tensor core/cooperative matrix。

## 对我们项目的意义
- **子项目 8 (shared memory race freedom/barrier)**: 最直接的前人工作。SDV 语义 + 两线程归约是我们在 Lean 里表达 "barrier 内无 race" 的蓝本; `barrier divergence` 的定义 (谓词在 group 内一致) 与 Khronos coopmat 对 "All invocations in the scope must be active" 的要求同构 (见 28 号文档), 可直接复用 "uniformly enabled" 的定义。
- **子项目 1 (索引/越界, omega/bv_decide)**: Houdini 规则中的访问模式 (`lid + C`, `lid + i*SZ + C`, `lid*C + i`, 2 的幂) 就是 GEMM/conv tile 加载代码里的模式; Lean 里可用 omega 直接证明这类线性/取模不变量, 不需要 Houdini 的启发式。位宽重要: 论文强调 32 位整数溢出会改变结论 (失败原因之一), 我们应使用 `bv_decide` 在 32 位上证, 并把 "参数范围" 作为显式前置条件。
- **子项目 3 (split-K)**: split-K 的 workgroup 间不重叠写 (inter-group race) 在本文版本中不覆盖, 需要看 TOPLAS 版 (10 号文档)。
- **子项目 4 (误差界)**: 本文把浮点抽象掉, 因此不提供帮助; 但提示了 "把浮点语义隔离出控制流与索引" 的架构: 先证明索引/同步与数值无关, 再单独证数值。
- **子项目 5 (coopmat 语义)**: 两种 shared-state 抽象 (adversarial / equality) 提供了 "对实现定义行为做过近似" 的范式: 把 fragment 元素到 invocation 的映射当作 "任意但固定" 的量, 证明的性质对所有映射成立 (类似 adversarial), 必要时加 "所有 invocation 看到同样值" 约束 (类似 equality)。
- **子项目 7**: Boogie 翻译思路 (谓词化、指针 (base, offset) 编码、失败即 `assert false` 的安全兜底) 可借鉴到 SPIR-V -> Lean 目标的生成。
- 评估方法学 (训练/评估集盲测、变异注入测漏报) 可直接借用于评估我们的自动化。

## 值得细读的章节
- Sec. 2.2 与 Fig. 4-5 (barrier divergence 的跨厂商 litmus), PDF p.3-4: 说明 "实现定义" 在 GPU 上的真实含义。
- Sec. 3.2 Fig. 7-8 (G-DIVERGENCE, G-RACE, G-SYNC, 以及 while 的 G-OPEN/G-ITER/G-DONE 规则), PDF p.6-7。
- Sec. 4.2 (两线程归约、两种抽象、race 编码), PDF p.9-11, Fig. 10 在 p.10。
- Sec. 4.3 (候选不变量规则), PDF p.11-12。
- Sec. 5 评估, PDF p.13-17; Sec. 5.1 与 Fig. 14 (失败原因分类) 在 p.15-16; PUG 对比 Sec. 5.2 在 p.16-17。
- 全文比较短, 建议整体读; 完整的 soundness 证明在 10 号文档。

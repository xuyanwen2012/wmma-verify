# 28-khronos-coopmat-overview.pdf

## Citation
"Cooperative Matrix Multiply", Pierre Boudier, May 2022, 17 页 (PDF 元数据标题为 "Khronos Template 2015"; 每页页脚为 "© Copyright NVIDIA Corporation 2019 - Page N", 下文的 "Slide N" 即该页脚 Page N, 与 PDF 页码一致)。

重要说明: 这份 deck 讲的是 **NVIDIA 厂商扩展** `VK_NV_cooperative_matrix` / `GL_NV_cooperative_matrix` / `SPV_NV_cooperative_matrix` (类型 `fcoopmatNV`, 指令 `OpCooperativeMatrix*NV`), 不是我们实际使用的 `VK_KHR_cooperative_matrix`。它是 KHR 扩展的前身, 语义的核心 (opaque 存储、实现定义的 element-to-invocation 映射、实现定义的运算顺序/精度) 与 KHR 一致, 但 KHR 的细节 (A/B/Accumulator 的 Use 标记、MulAdd 的 operand 标志、subgroup scope 之外的 scope、饱和累加等) 这份 deck 完全没有覆盖, 必须再读 KHR 规范本身 (SPV_KHR_cooperative_matrix 与 Vulkan 规范相应章节) 确认。

## 一句话
NVIDIA 的 12 分钟级讲解: 为什么要把 "subgroup 范围内的中等尺寸矩阵乘" 暴露为一等原语, 其类型/load-store/MulAdd 接口, 以及从标量循环到 tiled + shared memory staging 的性能阶梯 (RTX 2070 上 0.232 到 49.0 TFLOPS)。

## 问题与动机
- Slide 2 "Goal / Motivation": 目标是加速机器学习, 关键操作是大型低精度矩阵乘; "SIMT was never the right model for large matrix multiplies"; shader 作者 "over-prescribes how to perform the multiply", 被拆成微小的数学操作, "dominated by shepherding data between lanes or reading from shared memory", 且这种分解 "is optimized for a particular HW platform"。
- 新功能: "Subgroup-wide matrix multiply", "All invocations in a (complete) subgroup cooperate to compute the result", "Matrix is stored opaquely, spread across the subgroup", "Shaders can build larger GEMMs out of it"。

## 方法
这是接口讲解而非研究论文。内容顺序:
1. 术语 (Slide 3): D = A*B + C; MxNxK 中 A=MxK, B=KxN, C,D=MxN; 支持的尺寸通过 Vulkan 扩展查询。
2. 类型 (Slides 4-5): GLSL `u/i/fcoopmatNV<bits, scope, rows, cols>`; SPIR-V `OpTypeCooperativeMatrixNV %componenttype %scope %rows %cols`; scope/rows/cols 可以是 specialization constant。
3. Load/Store (Slide 6), MulAdd (Slide 7), 其他逐元素运算 (Slide 8), 作为复合类型的访问 (Slide 9), Vulkan 查询接口 (Slide 10)。
4. 性能阶梯 (Slides 11-17): 标量循环, 简单 coopmat, tiled 标量, tiled coopmat, shared memory staging。

## 证明了什么 / 可信基
无形式化证明, 无形式语义。deck 本身就是 "informal spec 的二手转述"。作为可信基的参考价值只在于它清楚地声明了哪些东西是实现定义的 (见下)。

## 结果 (具体数字, 均来自 slides)
同一 GEMM 的 TFLOPS 阶梯 (RTX 2070 / RTX TITAN):
- Slide 12 标量循环 ("Example of what NOT to do"): 0.232 / 0.528
- Slide 13 简单 cooperative multiply: 2.00 / 3.70
- Slide 14 tiled 标量: 1.45 / 2.79
- Slide 15 tiled cooperative ("Effectively 32x the register file", "112x112x16 multiply per outer loop iter"): 21.8 / 42.1
- Slide 16 shared memory staging, FP16: 49.0 / ~100; INT8: 66.0 / ~130 TOPS
- Slide 16 的 staging 配置: FP16 为 8 个 subgroup 把 256x256 tile 切成 8 个 128x64 tile (K=32); INT8 为 8 个 subgroup 把 128x256 tile 切成 8 个 64x64 tile (K=64), 累加器 INT32 需要 2x 寄存器。
- Slide 10: NVIDIA 实现支持 fp16 的 16x16x16、16x8x16、16x8x8 (C=D 为 fp16 或 fp32), u8 的 16x16x32、16x8x32、8x8x32 (C=D 为 u32), 有符号同理, scope 均为 Subgroup。

## 局限
- 非研究工作, 无形式语义; 只是 NV 扩展, 不是 KHR。
- 代码片段不能当规范: Slide 13 的循环里写 `coopMatMulAddNV(matA, matB, matO)` (`matO` 未声明, 应是 `matC`); Slide 15 的 `coopMatLoadNV(matA[i], ...)` 位于 for 循环的花括号之外。这些是 slide 排版/笔误, 但提醒我们不要从它里面抄语义。
- 没有说明: 部分 subgroup 或发散控制流之外的行为是 UB 还是报错, 精度下界, 溢出/舍入模式, NaN 处理, 累加顺序的任何约束。

## 对我们项目的意义
### 与验证相关的语义陈述 (逐条抽取, 带 slide 编号)

**A. 实现定义 (implementation-defined) 的东西**
- 运算顺序与精度: Slide 7: "Precision and order of operations is implementation-dependent"。
- 元素到 invocation 的布局: Slide 9: "Cooperative matrices act as Composite Types ... As if they were vectors with an implementation-dependent component count"; "Mapping of (InvocationID, index) -> (row, column) is implementation-dependent"。
- 每个 invocation 持有的元素个数: Slide 9 "Query number of components per invocation: GLSL `m.length()`; SPIR-V `OpCooperativeMatrixLengthNV`" (即在 shader 里是个运行时/特化期才知道的量)。
- 支持的 MxNxK 与类型组合: Slide 3 "Supported sizes queried from VK extension"; Slide 7 "Dimensions/types must form an MxNxK multiply that is supported by the implementation"; Slide 10 "Just advertises capabilities" (`vkGetPhysicalDeviceCooperativeMatrixPropertiesNV`)。
- 类型合法组合的约束几乎都留给环境规范: Slide 4 "GLSL and SPIR-V have very few constraints on valid combinations, mostly leaving it to the SPIR-V environment spec"。
- 累加器精度: Slide 3 "NVIDIA supports A=B=fp16, C=D={fp16 or fp32} (precision of C and D must match)" (这是 NV 实现的陈述, 不是通用规则)。

**B. 一致性 / 控制流要求 (uniformity)**
- Slide 2: 所有 invocation 在 "(complete) subgroup" 中协作; Slide 3: 概念定义为 "storage for and computations performed on the matrix are spread across a set of invocations such as a subgroup"。
- Slide 6 (Load/Store): "All parameters must be equal across the whole scope" 以及 "All invocations in the scope must be active"。这是 load/store 的 uniform-control-flow 与 uniform-argument 前提。
- Slide 6: "colMajor must be constant boolean expression"。
- Slide 6: `buf` 必须在 "buffer or shared storage"; `element` 是矩阵起始的数组下标; "Frontend compiler computes %pointer = OpAccessChain(buf, element)"。stride 作为参数传入。
- 这份 deck 没有显式写 MulAdd 的 control-flow 要求; 按语义推断应同样要求整个 scope 活跃, 但这是推断, 需查 KHR 规范。

**C. 布局 (layout)**
- 仅有的 "布局" 陈述在 load/store 里: `colMajor` 参数 + stride (Slide 6)。矩阵在寄存器里的布局完全不透明 (Slide 2 "stored opaquely")。
- 逐元素访问: Slide 9 "Opaque indexing within an invocation": `m[i]` (可作 lvalue), `OpCompositeExtract/Insert/AccessChain`; "Can be used to do element-wise tensor ops"。因为 (invocation,index)->(row,col) 实现定义, 只有 "与行列无关的逐元素运算" 才可移植。
- Slide 9: 从标量构造: GLSL `fcoopmat<...>(float)`, SPIR-V `OpCompositeConstruct/OpConstantComposite` 单标量操作数 (即 splat)。
- Slide 8: 逐元素算术 (GLSL `+ - * /`; SPIR-V `OpFAdd`, `OpFNegate/OpFSub`, `OpMatrixTimesScalar`, `OpFDiv`); 构造不同 component 类型但同尺寸的矩阵: GLSL 构造函数 / SPIR-V `OpFConvert`。

**D. MulAdd**
- Slide 7: `OpCooperativeMatrixMulAddNV %result %A %B %C`; "GLSL return type is derived from type of 'C'"。

**E. shared memory staging 的同步约定** (Slides 16-17)
- 伪代码: `barrier()` 等待上一轮 shared memory load 完成, 把 tile k 从寄存器拷到 shared memory, `barrier()` 等待 shared memory store 完成, 取 tile k+1 到寄存器, 然后 `coopMatLoadNV` 从 shared memory 读并 MulAdd。这是 sub-project 8 要建模的典型 "两 barrier per K-iteration" 流水。
- 参考源码: `github.com/jeffbolznv/vk_cooperative_matrix_perf` (`tiled.comp`, `shmem.comp`); 按规则我们没有访问它。

### 映射到子项目
- **5 (vendor-agnostic coopmat 语义)**: 最直接。Slides 7, 9 给出了建模骨架: fragment 是不透明值, 只能通过 (load, store, MulAdd, 逐元素, convert, length/extract) 观察; 布局是存在量化的 (对每个实现存在一个 bijection layout: invocation x index -> (row,col)), 运算顺序/精度是存在量化的; load/store 需要 subgroup 一致的参数与全活跃。语义里只有 load/store 的 stride/colMajor 是实际规定的。
- **4 (误差界)**: 唯一的规范性陈述是 "Precision and order of operations is implementation-dependent"。所以误差界必须是对 "任意求和顺序 + 任意中间精度 (在 spec 允许范围内)" 的参数化界, 且 slide 没给出任何下界; 需要查 KHR 规范与厂商文档。
- **1 (索引/越界)**: Slide 6 的 `element`/`stride`/`colMajor` 以及 tile 起点 (Slide 13/15 里的 `sA*aRow+aCol`) 正是需要 `omega` 证明的 in-bounds 对象; 也包括 buf 与 shared 两类存储。
- **3 (split-K)**: 逐元素 add (Slide 8) 在 C 片段上合并部分和时, 只要不依赖布局就可移植; 但部分和的求和顺序在不同 fragment 之间本来就实现定义。
- **7 (SPIR-V 翻译验证)**: 要处理 `OpTypeCooperativeMatrix*` 与 `OpCooperativeMatrixLength*`、`OpCompositeExtract/Insert/AccessChain` 这一族; 若我们的 shader 用了 `m[i]` 的逐元素访问并且下标依赖 `gl_LocalInvocationID`, 就落入实现定义地带, 验证应该把它列为 "不可移植" 的 side condition。
- **8 (race/barrier)**: Slide 17 的双 barrier 模式; 以及 Slide 6 "All invocations in the scope must be active" 与 GPUVerify 的 barrier divergence 概念 (uniform predicate) 相呼应。
- **6 (选择规则)**: Slide 10 说明可用组合通过 device query 得到, 所以 "此 variant 是否适用于此设备" 是个运行时的 host 判定, 选择规则的正确性需要以该 query 结果为前提。

## 值得细读的章节
- Slides 6-9 (Load/Store, MulAdd, 其他运算, Composite 访问): 全部语义陈述都在这里, 共 4 页。
- Slides 16-17 (shared memory staging 与伪代码)。
- Slide 10 (实现支持的组合)。
- 其余 (Slides 11-15) 只是性能背景。

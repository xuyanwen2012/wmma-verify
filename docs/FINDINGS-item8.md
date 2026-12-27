# Item 8 findings: the barriers of the shipped SPIR-V under the Vulkan memory model

Written 2026-12-15 on branch `topic/item7`. Mechanical evidence:
- `tv barriers` (output `tv/results/2026-12-15/barriers.txt`);
- `tests/item7.rs::barriers_static`;
- `removed_barrier_is_a_race`;
- the event comparison of item 7 (`docs/FINDINGS-item7.md`).

The Lean side is `Races.lean` (`races`) and `Events.lean` (`ctrlBarrier`, `memBarrierShared`,
`ctrlBarrier_orders`).

Spec references are to the Vulkan specification on docs.vulkan.org:
- the Memory Model appendix, https://docs.vulkan.org/spec/latest/appendices/memorymodel.html,
  cited as "MM, <section heading>";
- the Shaders chapter, https://docs.vulkan.org/spec/latest/chapters/shaders.html, cited as
  "Shaders, Scope";
- the SPIR-V environment appendix, https://docs.vulkan.org/spec/latest/appendices/spirvenv.html,
  cited by VUID;
- GL_KHR_memory_scope_semantics,
  https://docs.vulkan.org/glslext/latest/glslext/khr/GL_KHR_memory_scope_semantics.html;
- the SPIR-V specification, for OpControlBarrier.

## Summary

- Each conv module has 4 `OpControlBarrier` and 4 `OpMemoryBarrier`; the pack module has
  none. Each `OpControlBarrier` has the operands (Workgroup, Workgroup,
  AcquireRelease | WorkgroupMemory). Each `OpMemoryBarrier` has the operands (QueueFamily,
  AcquireRelease | WorkgroupMemory) and immediately precedes its control barrier. The
  memory model is `Vulkan`.
- These are exactly the barriers of the Lean model:
  - the same count and order per invocation (`barrierTrace`);
  - the same position relative to every shared access, interval by interval;
  - the same scopes and semantics (`ctrlBarrier`, `memBarrierShared`).

  The SPIR-V ↔ source pairing is the same bijection for all three variants:
  s1=G:483, s2=G:491, s3=G:395, s4=G:409, m1..m4 = G:482, G:490, G:394, G:408.
- Every conflicting pair of `Races.lean` (part 1) is in different barrier intervals, and under
  the Vulkan memory model it is ordered by happens-before and location-ordered (argument
  below). Two things do that work:
  - the control barrier's own AcquireRelease | WorkgroupMemory semantics;
  - the per-access `MakePointerAvailable` / `MakePointerVisible` at Workgroup scope that every
    Workgroup access carries.
- The uniform-control-flow requirement holds. In Lean, `races` parts 2 and 3: every
  invocation executes the same barrier sequence. In the SPIR-V, statically, the barrier blocks
  are control-dependent only on work-group-uniform branches. Dynamically, all invocations
  reached the same barrier instruction in every interval of every case.
- **Finding 1 (stronger than needed):** the 4 `OpMemoryBarrier` (from `memoryBarrierShared()`,
  G:394, G:408, G:482, G:490) are not required by the memory model. The control barrier
  already orders Workgroup memory, and their QueueFamily scope is wider than any agent that
  can access Workgroup memory. They are harmless. The source says they are a driver
  workaround (G:480-481).
- **Finding 2: no availability or visibility operation is missing.** The barriers carry no
  `MakeAvailable` / `MakeVisible`, which is fine because each access performs its own. This
  dependence is recorded, and `barriers_static` fails if any Workgroup access loses its
  operands.

## Inventory (`tv/results/2026-12-15/barriers.txt`)

| Module | Memory model | Barriers (word: instruction (operands)) | Storage classes accessed |
|---|---|---|---|
| vAmd `…k32g21s32f32a` | Logical Vulkan | 3458 OpMemoryBarrier (QueueFamily, 0x108); 3461 OpControlBarrier (Workgroup, Workgroup, 0x108); 5542 / 5545; 5831 / 5834; 5941 / 5944 (same operands) | Workgroup (`sh`, one variable %639); StorageBuffer (`t_weight_packed`, read); Image via UniformConstant handles (`t_in`, `t_bias`, `t_scale`, `t_residual` read, `t_out` written); Uniform (2 UBOs); PushConstant; Input (built-ins) |
| vAmdU `…k32g21s32f32au` | Logical Vulkan | 2631 / 2634; 4019 / 4022; 4308 / 4311; 4418 / 4421 (same operands) | as vAmd (`sh` = %583) |
| vXe2 `…k16g42s16m8flf32au` | Logical Vulkan | 1714 / 1717; 2364 / 2367; 2507 / 2510; 2573 / 2576 (same operands) | as vAmd (`sh` = %580) |
| pack | Logical GLSL450 | none | StorageBuffer (`t_weight_src` read, `t_weight_packed` written); PushConstant; Input |

0x108 = AcquireRelease (0x8) | WorkgroupMemory (0x100).

Each Workgroup access has the memory operands below. That is 33 accesses in vAmd and in vAmdU
(12 `OpStore`, 16 `OpCooperativeMatrixLoadKHR`, 4 `OpCooperativeMatrixStoreKHR`, 1 `OpLoad`)
and 13 in vXe2 (4, 6, 2, 1).
- `OpStore` and `OpCooperativeMatrixStoreKHR`: `MakePointerAvailable | NonPrivatePointer`,
  scope Workgroup.
- `OpLoad` and `OpCooperativeMatrixLoadKHR`: `MakePointerVisible | NonPrivatePointer`, scope
  Workgroup.

This is the expected lowering. GL_KHR_memory_scope_semantics:
- "In compute shaders, barrier() is equivalent to controlBarrier() with execution and memory
  scope equal to gl_ScopeWorkgroup, storage semantics equal to gl_StorageSemanticsShared, and
  sem equal to gl_SemanticsAcquireRelease";
- `memoryBarrierShared()` is "memoryBarrier(gl_ScopeQueueFamily, gl_StorageSemanticsShared,
  gl_SemanticsAcquireRelease)";
- "Shared variables are implicitly workgroupcoherent", where workgroupcoherent maps to
  "NonPrivate{Pointer,Texel}KHR + Make{Pointer,Texel}{Available,Visible}KHR with scope =
  Workgroup".

The modules pass `spirv-val --target-env vulkan1.3`.

## Mechanical match with the Lean model

1. **Event comparison (item 7).** The interpreter logs every `OpControlBarrier` and
   `OpMemoryBarrier` an invocation executes, as `bar` (ex, mem, sem) and `membar` (mem, sem)
   events in its barrier interval. `tvgen` emits, per invocation, `barrierTrace` (with
   `memoryBarrierShared()` before each barrier), using the operands `ctrlBarrier` = (2, 2,
   0x108) and `memBarrierShared` = (5, 0x108). The comparison is a multiset per interval over
   41 cases and 95 work groups, including early-return work groups (no barriers) and 1 to 27
   K steps. So it checks:
   - the count per invocation;
   - the order;
   - the operands;
   - the position of each barrier relative to every shared store and load, coopMatLoad and
     coopMatStore.

   The pairing of SPIR-V barriers to source lines must be one bijection per variant; it is
   the one in the summary. The mutant `no-bar491` (drop G:491 from `kProgram`) is caught with
   166 failures (`tv/results/2026-12-15/mutants.txt`).
   **The shared accesses `races` quantifies over (review round 2).** `tvgen races` prints
   `Variant.events nk` itself, the list of `Races.lean` that part 1 of `races` is a statement
   about (stores `storeEvs`, coopMatLoad footprints `mmaEvs`, coopMatStore footprints
   `poolEvs`, drain reads `drainEvs`, with `footprint` and the intervals of `kProgram`), as
   (interval, agent, uvec4, read or write), and `tv` compares this set, for every work group
   (95), with the set of Workgroup accesses the interpreter performed, by invocation for
   scalar accesses and by subgroup for coopMatLoad / coopMatStore. They are equal, except for
   reads in drain's interval that only the model has (it drops the output guard m < M && n4 <
   N4, G:422; 32,745 reads over the 95 work groups), which only adds conflicts. So the
   separation of conflicting accesses that `races` proves is a statement about the accesses
   the shipped module makes, not about a re-derived list. The mutant `races-stride` (row
   stride `stride + 1` in `footprint`) breaks two proofs of `Races.lean` and is caught by this
   comparison (see `docs/FINDINGS-item7.md`, mutants).
2. **Static check** (`tv barriers`, `barriers_static`), which asserts all of the following:
   - each conv module has exactly 4 + 4 barriers with the operands above, each memory barrier
     immediately before a control barrier;
   - the memory model is Vulkan;
   - every Workgroup access has `NonPrivatePointer` and the Make{Available,Visible} operand at
     Workgroup scope;
   - the blocks containing barriers are control-dependent only on branches whose condition
     is work-group uniform. The uniformity analysis is a fixpoint over the SSA graph, with
     post-dominator control dependence. Inputs: gl_WorkGroupID, gl_NumWorkGroups, spec
     constants, UBOs and push constants are uniform; gl_LocalInvocationID is varying;
     gl_SubgroupID is subgroup-uniform. The controlling branches are the early return
     (vAmd `%1022` at word 1084) and the K loop (`%1095` at 3452), and likewise in vAmdU
     (1052, 2625) and vXe2 (1016, 1708);
   - every cooperative-matrix load and store is in control flow that is at least
     subgroup-uniform, with a subgroup-uniform pointer and stride. The report shows that the
     control flow is in fact work-group uniform for all of them.
3. **Race check in the interpreter**, per interval. Its agents are stricter than `Races.lean`:
   each dynamic coopMatLoad/Store instance is its own agent, see below. No race was found in
   any case. Replacing any one barrier pair by `OpNop` produces races in every variant
   (`removed_barrier_is_a_race`), so the check is live.

## Why each conflicting pair is ordered

Setting:
- `Races.lean` part 1 gives, for every num_k_steps, that two accesses to the same uvec4 of
  `sh` by different agents, at least one a write, lie in different barrier intervals.
- Let X be in interval i and Y in interval j > i, so the barrier closing interval i, call it
  C, lies between them.
- All accesses are to the one Workgroup variable `sh`.

1. **Same reference, non-private.** For non-block Workgroup variables the reference is "the
   variable itself" (MM, Reference), so X and Y use the same reference. Both are non-private:
   "Memory operations with the NonPrivatePointer … bit set are treated as non-private" (MM,
   Private vs. Non-Private).
2. **One dynamic instance of C for the whole work group.** The SPIR-V specification
   (OpControlBarrier) says: "When Execution is Workgroup or larger, behavior is undefined
   unless all invocations within Execution execute the same dynamic instance of this
   instruction." Three facts give this:
   - `races` part 2: `barrierTrace` does not depend on the invocation;
   - `races` part 3: it is the sequence that delimits the intervals;
   - the static and dynamic checks above, which show it holds in the binary.

   So the k-th barrier of every invocation is the same dynamic instance C. A work group that
   returns early does so before any barrier and as a whole, since the condition is
   work-group uniform.
3. **Who performs a cooperative access.** "For each dynamic instance of a cooperative matrix
   load instruction …, some implementation-dependent invocation(s) within the instance of the
   matrix's scope perform a non-atomic load from each memory location …". For stores: "a
   single implementation-dependent invocation within the instance of the matrix's scope
   performs a non-atomic store to that memory location" (MM, Cooperative Matrix Memory
   Access). So coopMatLoad / coopMatStore from Workgroup memory are ordinary non-atomic
   accesses.
   - The matrix scope is Subgroup, and every invocation of the subgroup executes the
     instruction before C in program order (uniform control flow, check 2 above). Whichever
     invocation performs the access, it is program-ordered before its own instance of C.
     Symmetrically, accesses after C are program-ordered after it.
   - The cooperative instructions carry the same per-access memory operands as scalar ones.
4. **Happens-before.** C has semantics AcquireRelease, so it is "both a release and acquire
   barrier" (MM, Memory Semantics). Let A be C as executed by the agent of X, and B be C as
   executed by the agent of Y.
   - MM, Synchronizes-With: "If A is a release barrier, B is an acquire barrier, and C is a
     control barrier (where A can equal C, and B can equal C), then A synchronizes-with B if
     … A and B are in the instance of each other's memory scopes; A and B are in the instance
     of C's execution scope". Memory scope and execution scope are both Workgroup, and both
     agents are in the same work group, so A synchronizes-with B.
   - With SC = {WorkgroupMemory} (MM, Happens-Before): X is an operation on Workgroup memory
     program-ordered before the release barrier A, whose semantics include WorkgroupMemory,
     so X inter-thread-happens-before A. A synchronizes-with B, both with WorkgroupMemory.
     B is an acquire barrier program-ordered before Y. By transitivity, X
     inter-thread-happens-before Y, so X happens-before Y.
   - `ctrlBarrier_orders` (Events.lean) records exactly the operand facts used here:
     execution scope Workgroup, a memory scope covering the work group, acquire and release,
     the WorkgroupMemory bit.
5. **Availability and visibility (MM, Location-Ordered; Availability and Visibility
   Semantics).**
   - The per-access operands perform the operations. "A memory write instruction that
     includes MakePointerAvailable … performs an availability operation … The implicit
     availability operation is program-ordered between the write and all other operations
     program-ordered after the write." Reads with MakePointerVisible perform a visibility
     operation program-ordered before the read.
   - Their scope is Workgroup, which selects the workgroup instance domain. "Availability,
     memory domain, and visibility operations are treated like other non-atomic memory
     accesses for the purpose of memory semantics", so the chain in step 4 orders them too:
     AV(X) happens-before VIS(Y).
   - The location-ordered cases then hold with single-element chains (no need for
     `vulkanMemoryModelAvailabilityVisibilityChains`). Both agents access the common
     workgroup instance domain, X and Y are non-private, and RX == RY:
     - X read, Y write: "X is a read, both X and Y are non-private, and X→Y".
     - X write, Y read: "X →rcpo AVC(AX,RX,D,L) → VISC(AY,RY,D,L) →rcpo Y".
     - X write, Y write: "X →rcpo AVC(AX,RX,D,L) → Y".
6. **No data race, reads see the right write.** Every pair of conflicting accesses is
   location-ordered:
   - pairs in different intervals, by steps 1-5;
   - pairs in the same interval: none conflict (`races` part 1, and the stricter per-instance
     check below).

   So there is no data race (MM, Data Race), and a read sees the last write before it in
   location order (MM, Visible-To). This is what `Glue.lean`'s sequential model assumes: the
   interval order is the happens-before order of conflicting accesses.

**Per-instance cooperative agents.** Step 3 means two cooperative instructions of the same
subgroup may be performed by different invocations, whereas `Races.lean` treats the subgroup
as one agent. This is still race-free:
- in the mma intervals every cooperative access is a read (`mmaSlice`, `events_kind`);
- in the pool interval the coopMatStores of a work group write pairwise disjoint fp32
  elements: `poolAddrs` decodes every stored element back to its (subgroup, block, row,
  column), so the store addresses are injective;
- the same interval holds no other access to those elements (`poolOwner`, `events_kind`).

The interpreter checks this directly with one agent per dynamic cooperative instruction and
found no race.

**Scopes.**
- The control barrier's memory scope, Workgroup, is the narrowest that works. "A local
  workgroup is a set of invocations that can synchronize and share data with each other using
  memory in the Workgroup storage class" (Shaders, Scope, Workgroup), and the workgroup
  instance domain "is accessible by shader agents in the same workgroup" (MM, Availability
  and Visibility).
- The execution scope, Workgroup, is needed: invocations of different subgroups exchange data
  through `sh`.
- Both are allowed in compute shaders: VUID-StandaloneSpirv-None-04636 ("Scope for execution
  must be limited to Workgroup or Subgroup"), VUID-StandaloneSpirv-None-04637 and
  VUID-StandaloneSpirv-None-07321 (Workgroup scope only in task, mesh, tessellation control
  or compute).

**Other resources.** No other resource needs ordering inside a dispatch:
- `t_in`, `t_weight_packed`, the bias, scale and residual textures and the UBOs are only read;
- `t_out` is only written, each texel by exactly one invocation of the dispatch (item 1 F3,
  `storeAt_inj`; up to the uint32 wrap of `ce5` after a resize, item 6);
- the pack shader writes each element of `t_weight_packed` once (`pack_inj`) and reads only
  `t_weight_src`.

Ordering the pack dispatch before the conv dispatch is the host's job (a pipeline barrier)
and outside `ref/` shader code.

## Uniform control flow

- **Requirement.**
  - OpControlBarrier, quoted in step 2.
  - The Vulkan spec states the uniform-control-flow requirement for Workgroup execution scope
    only for the split barriers (VUID-RuntimeSpirv-OpControlBarrierArriveEXT-13558).
  - For cooperative matrices, SPV_KHR_cooperative_matrix requires the operations to be
    executed uniformly by the invocations of the matrix's scope (Subgroup here). Its text is
    not in the indexed documentation corpus, so it is not quoted here.
  - VUID-RuntimeSpirv-OpTypeCooperativeMatrixKHR-10770 requires full subgroups (pipeline
    flag or SPIR-V 1.6). That is a host/pipeline property, outside the shader.
- **Lean.** `races` part 2: `∀ w ln1 ln2, barrierTrace w ln1 = barrierTrace w ln2`; the early
  return (G:448-450) and num_k_steps (G:454) depend only on work-group inputs. Part 3: for a
  work group that does not return early, that trace is `kProgram`'s barrier sequence. The
  mutants R7 and R8 (per-invocation early return, subgroup-dependent
  trip count) break part 2.
- **SPIR-V, static.** As listed above: barrier blocks depend only on `%1022`/`%1095` (vAmd),
  `%968`/`%1041` (vAmdU) and `%998`/`%1071` (vXe2), all work-group uniform. Every
  cooperative-matrix instruction is in work-group-uniform control flow with a subgroup-uniform
  pointer and stride.
- **SPIR-V, dynamic.** In every interval of every case, all invocations that did not return
  stopped at the same `OpControlBarrier`. Early-return work groups returned as a whole before
  the first barrier.

## Findings

1. **`memoryBarrierShared()` before each `barrier()` is not required by the memory model**
   (G:394, G:408, G:482, G:490; words above). The OpControlBarrier has semantics
   AcquireRelease | WorkgroupMemory at Workgroup scope, which gives the release-acquire
   synchronization of step 4 by itself. The extra OpMemoryBarrier adds a release-acquire
   barrier at QueueFamily scope with the same storage class. For Workgroup memory that scope
   is wider than any agent that can access it, so it is stronger than needed and changes no
   ordering the argument relies on.
   - Removing it would not create a race. `removed_barrier_is_a_race` deletes both together;
     the control barrier alone keeps the intervals.
   - G:480-481 says it works around drivers on which "barrier() alone does not order shared
     stores against a following coopMatLoad". Under the memory model a Workgroup coopMatLoad
     is an ordinary non-atomic load (step 3), so that behaviour would be a driver defect.
   - The workaround is harmless for correctness. Whether to keep it is a judgement about
     drivers, not about the specification.
   - QueueFamily memory scope needs the `vulkanMemoryModel` feature
     (VUID-RuntimeSpirv-vulkanMemoryModel-06266), which the `Vulkan` memory model of these
     modules needs anyway.
2. **No missing availability or visibility operation, but the dependence is worth stating.**
   The barrier semantics do not include MakeAvailable (0x2000) or MakeVisible (0x4000).
   Correctness relies on every Workgroup access carrying `NonPrivatePointer` and
   `MakePointer{Available,Visible}` at Workgroup scope, which glslang emits because shared
   variables are implicitly workgroupcoherent.
   - A build that dropped them, for example a Workgroup access through a path compiled as
     private, would need the barriers to make the writes available and visible.
   - `barriers_static` checks all 33 / 33 / 13 accesses and fails otherwise.
3. **Scopes are not stronger than needed on the control barrier.** Workgroup execution and
   memory scope are the minimum that covers `sh`'s sharers.

## Trusted here

- The memory-model reasoning above is on paper. Lean checks:
  - the barrier-interval separation (`races` part 1);
  - uniformity at the source level (parts 2 and 3);
  - the operand facts (`ctrlBarrier_orders`).

  The interpreter and the static analysis check that the binary has those barriers, operands
  and memory operands, and that its shared accesses are those of `Variant.events` (up to the
  guard-dropped drain reads). The happens-before / location-ordered derivation from the spec rules
  is not formalized.
- The uniformity analysis and the lockstep execution are `tv` code (item 7's trusted base).
- Full subgroups and the `vulkanMemoryModel` feature are host and pipeline properties, not
  checked here.

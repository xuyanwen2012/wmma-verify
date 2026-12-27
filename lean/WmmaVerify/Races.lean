/-
Scope item 8 at barrier granularity: the shared-memory accesses of one work group of
`conv2d_wmma.glsl` that conflict are separated by a barrier, and every barrier is reached in
uniform control flow.

Model.
- Shared memory `sh` is addressed in uvec4 elements (G:186). An access touching any part of a
  uvec4 counts as an access to the whole uvec4, which can only add conflicts.
- An event is (interval, agent, uvec4 index, read/write). The agent is the invocation
  (gl_LocalInvocationID.x) for the scalar accesses, store_ab's stores (G:339, G:345) and
  drain's read (G:428), and the subgroup (gl_SubgroupID = sy * SG_GRID_X + sx, G:439) for the
  cooperative ones, coopMatLoad (G:360-375) and coopMatStore (G:400-405), whose footprint is
  rows r < R of uvec4 offset + r * stride + c, c < row width (row-major, as in `Glue.lean`).
  An invocation and a subgroup are always different agents, even when the invocation belongs
  to the subgroup.
- `kProgram nk` is main() from the prologue store to drain's read as a straight-line list of
  operations and barriers, with num_k_steps = nk (G:472-494): store_ab(0) (G:474); per
  iteration of `for (step = 0; step + 1 < nk; ++step)` the barrier of G:483, mma_step(step % 2)
  and store_ab((step + 1) % 2) (G:487-488); the barrier of G:491 and the final mma_step
  (G:492); in drain the barrier of G:395, the accumulator stores, the barrier of G:409 and the
  output reads. The interval of an operation is the number of barriers before it. The global
  loads (load_a, load_b) and the texture and image accesses do not touch `sh`.
- Uniformity: `barrierTrace` is the list of barrier() calls one invocation executes, as a
  function of its work-group inputs (`WgIn`: gl_WorkGroupID, gl_NumWorkGroups.y, the shape,
  which comes from spec constants, UBOs and push constants) and its own inputs (`LaneIn`:
  gl_LocalInvocationID.x, gl_SubgroupID). The early return (G:448-450) and the trip count of
  the K loop (num_k_steps, G:444, G:454) are transcribed from the shader; store_ab, load_a,
  load_b, mma_step and drain's output loop (G:412-435) contain no barrier, so their
  invocation-dependent branches (G:338, G:344, G:412, G:422) do not enter the trace.

What `races` gives, for each of the three variants and every nk:
- any two accesses to the same uvec4 by different agents, at least one of them a write, lie in
  different barrier intervals (`Variant.raceFree_of`, from the decided facts `storeOwner`,
  `mmaSlice`, `poolOwner`);
- every invocation of a work group executes the same sequence of barriers, empty if the work
  group returns early, and that sequence is the one delimiting the intervals of `kProgram`
  (`program_barriers`).

What it does not give:
- It is not a memory-model proof. That accesses in different intervals are ordered relies on
  each barrier() being paired with memoryBarrierShared() (G:394, G:408, G:482, G:490), i.e.
  on workgroup-scope acquire/release semantics for workgroup memory at the
  OpControlBarrier, and on the Vulkan memory model's DRF-SC guarantee (a program without data
  races behaves sequentially consistently). Both are assumptions; checking them against the
  memory model is out of scope. Under them, the sequential order of `Glue.lean` (each
  interval's accesses as one step, intervals in program order) is a valid account of the
  parallel execution, since within an interval no two agents touch the same element with a
  write and so the order inside an interval does not matter.
- Races between work groups are not considered (`sh` is per work group); neither are
  accesses to the input, weight and output resources (item 1 F3 shows each output texel is
  stored once).
- The program text is a hand transcription (item 7 closes that gap), and the control flow
  below main() is taken from the cited lines, not derived.
-/
import WmmaVerify.Glue

namespace Wmma

/-- Who performs a shared-memory access. -/
inductive Agent where
  /-- invocation gl_LocalInvocationID.x -/
  | inv (tid : Nat)
  /-- subgroup gl_SubgroupID -/
  | sg (id : Nat)
  deriving DecidableEq, Repr

/-- One access to uvec4 `addr` of `sh`, in barrier interval `iv`. -/
structure Ev where
  iv : Nat
  agent : Agent
  addr : Nat
  write : Bool
  deriving DecidableEq, Repr

/-- Two accesses conflict if different agents touch the same element and one writes. -/
def Conflict (e1 e2 : Ev) : Prop :=
  e1.agent ≠ e2.agent ∧ (e1.write = true ∨ e2.write = true) ∧ e1.addr = e2.addr

/-- Operations of main() that touch `sh`, and barriers tagged with their source line. -/
inductive Op where
  | bar (line : Nat)
  | storeAB (slice : Nat)
  | mma (slice : Nat)
  | poolStore
  | drainRead
  deriving DecidableEq, Repr

def Op.bars : Op → Nat
  | .bar _ => 1
  | _ => 0

def Op.barLine : Op → Option Nat
  | .bar l => some l
  | _ => none

/-- The first n iterations of the K loop (step = 0 .. n-1), G:479-489. -/
def loopOps : Nat → List Op
  | 0 => []
  | n + 1 => loopOps n ++ [.bar 483, .mma (n % 2), .storeAB ((n + 1) % 2)]

/-- main() from the prologue store to drain's read, num_k_steps = nk (G:474-494, G:394-428):
the loop runs nk - 1 times and leaves step = nk - 1. -/
def kProgram (nk : Nat) : List Op :=
  .storeAB 0 :: (loopOps (nk - 1) ++
    [.bar 491, .mma ((nk - 1) % 2), .bar 395, .poolStore, .bar 409, .drainRead])

/-- Each operation tagged with its barrier interval (the number of barriers before it). -/
def tag : Nat → List Op → List (Nat × Op)
  | _, [] => []
  | iv, op :: ops => (iv, op) :: tag (iv + op.bars) ops

def nbars : List Op → Nat
  | [] => 0
  | op :: ops => op.bars + nbars ops

/-- Row-major coopMatLoad / coopMatStore footprint in uvec4: rows r < rows, uvec4 c < width. -/
def footprint (off stride rows width : Nat) : List Nat :=
  (List.range rows).flatMap fun r => (List.range width).map fun c => off + r * stride + c

namespace Variant

variable (v : Variant)

/-- gl_SubgroupID of the subgroup at grid position (sy, sx) (G:439). -/
def sgId (sy sx : Nat) : Nat := sy * v.sgX + sx

/-- store_ab (G:331-349): invocation tid stores the uvec4 of A item aItemOf p tid if the guard
of G:338 holds, and of B item bItemOf p tid if the guard of G:344 holds. -/
def storeEvs (iv slice : Nat) : List Ev :=
  (List.range v.wgSize).flatMap fun tid =>
    ((List.range v.aPasses).flatMap fun p =>
      if v.aLive p tid then [⟨iv, .inv tid, v.aIdx slice (v.aItemOf p tid), true⟩] else []) ++
    ((List.range v.bPasses).flatMap fun p =>
      if v.bLive p tid then [⟨iv, .inv tid, v.bIdx slice (v.bItemOf p tid), true⟩] else [])

/-- mma_step (G:351-381) of every subgroup: per MMA K step kk, the coopMatLoads of the
MMA_M x MMA_K A fragments (G:360-365) and the MMA_K x MMA_N B fragments (G:370-375). -/
def mmaEvs (iv slice : Nat) : List Ev :=
  (List.range v.sgY).flatMap fun sy => (List.range v.sgX).flatMap fun sx =>
  (List.range (v.tileK / v.mmaK)).flatMap fun kk =>
    (((List.range v.mmasPerSgM).flatMap fun i =>
        footprint (v.aLoadOff slice sy i kk) v.aStride v.mmaM (v.mmaK / 8)) ++
     ((List.range v.mmasPerSgN).flatMap fun j =>
        footprint (v.bLoadOff slice sx j kk) v.bStride v.mmaK (v.mmaN / 8))).map
      fun a => ⟨iv, .sg (v.sgId sy sx), a, false⟩

/-- drain's coopMatStores (G:396-407) of the MMA_M x MMA_N fp32 accumulators. -/
def poolEvs (iv : Nat) : List Ev :=
  (List.range v.sgY).flatMap fun sy => (List.range v.sgX).flatMap fun sx =>
  (List.range v.mmasPerSgM).flatMap fun g => (List.range v.mmasPerSgN).flatMap fun j =>
    (footprint (v.cStoreOff sy sx g j) v.cRowVec4 v.mmaM (v.mmaN / 4)).map
      fun a => ⟨iv, .sg (v.sgId sy sx), a, true⟩

/-- drain's output loop (G:412-428): invocation tid reads sh[h / 4] at
t = tid, tid + WG_SIZE, ... while t < WG_TILE_M * WG_TILE_N / 4. The guard m < M && n4 < N4
(G:422) is dropped, which only adds reads. -/
def drainEvs (iv : Nat) : List Ev :=
  (List.range v.wgSize).flatMap fun tid =>
    (List.range (v.tileM * (v.tileN / 4))).filterMap fun it =>
      if tid + it * v.wgSize < v.tileM * (v.tileN / 4) then
        some ⟨iv, .inv tid,
          v.drainIdx ((tid + it * v.wgSize) / (v.tileN / 4)) ((tid + it * v.wgSize) % (v.tileN / 4)),
          false⟩
      else none

def evsOf (iv : Nat) : Op → List Ev
  | .bar _ => []
  | .storeAB s => v.storeEvs iv s
  | .mma s => v.mmaEvs iv s
  | .poolStore => v.poolEvs iv
  | .drainRead => v.drainEvs iv

/-- All shared-memory accesses of one work group with num_k_steps = nk. -/
def events (nk : Nat) : List Ev := (tag 0 (kProgram nk)).flatMap fun x => v.evsOf x.1 x.2

/-! ### Owners and slices of shared-memory elements (decided) -/

/-- The A/B slice a staging uvec4 belongs to. -/
def sliceOf (a : Nat) : Nat :=
  if a < v.bshBase then a / v.ashSlice else (a - v.bshBase) / v.bshSlice

/-- The invocation whose store_ab writes staging uvec4 `a` (inverse of the staging maps). -/
def stOwner (a : Nat) : Nat :=
  if a < v.bshBase then
    ((v.aShDecode (a % v.ashSlice)).2 * v.tileM + (v.aShDecode (a % v.ashSlice)).1) % v.wgSize
  else
    v.bStageItem (v.bShDecode ((a - v.bshBase) % v.bshSlice)).1
      (v.bShDecode ((a - v.bshBase) % v.bshSlice)).2 % v.wgSize

/-- The subgroup whose coopMatStore writes pool uvec4 `a`. -/
def poolOwner (a : Nat) : Nat :=
  v.sgId (a / v.cRowVec4 % v.bandRows / v.mmaM) (a % v.cRowVec4 * 4 / v.sgTileN)

/-- Every uvec4 store_ab writes is owned by the invocation that writes it and lies in the
slice it stores. -/
def StoreOwner : Prop :=
  (∀ slice, slice < 2 → ∀ tid, tid < v.wgSize → ∀ p, p < v.aPasses → v.aLive p tid →
    v.stOwner (v.aIdx slice (v.aItemOf p tid)) = tid ∧
    v.sliceOf (v.aIdx slice (v.aItemOf p tid)) = slice) ∧
  (∀ slice, slice < 2 → ∀ tid, tid < v.wgSize → ∀ p, p < v.bPasses → v.bLive p tid →
    v.stOwner (v.bIdx slice (v.bItemOf p tid)) = tid ∧
    v.sliceOf (v.bIdx slice (v.bItemOf p tid)) = slice)

/-- Every uvec4 mma_step reads lies in the slice it computes on. -/
def MmaSlice : Prop :=
  (∀ slice, slice < 2 → ∀ sy, sy < v.sgY → ∀ i, i < v.mmasPerSgM → ∀ kk, kk < v.tileK / v.mmaK →
    ∀ r, r < v.mmaM → ∀ c, c < v.mmaK / 8 →
      v.sliceOf (v.aLoadOff slice sy i kk + r * v.aStride + c) = slice) ∧
  (∀ slice, slice < 2 → ∀ sx, sx < v.sgX → ∀ j, j < v.mmasPerSgN → ∀ kk, kk < v.tileK / v.mmaK →
    ∀ r, r < v.mmaK → ∀ c, c < v.mmaN / 8 →
      v.sliceOf (v.bLoadOff slice sx j kk + r * v.bStride + c) = slice)

/-- Every pool uvec4 a subgroup's coopMatStore writes is owned by that subgroup. -/
def PoolOwner : Prop :=
  ∀ sy, sy < v.sgY → ∀ sx, sx < v.sgX → ∀ g, g < v.mmasPerSgM → ∀ j, j < v.mmasPerSgN →
    ∀ r, r < v.mmaM → ∀ c, c < v.mmaN / 4 →
      v.poolOwner (v.cStoreOff sy sx g j + r * v.cRowVec4 + c) = v.sgId sy sx

end Variant

set_option maxRecDepth 100000
set_option synthInstance.maxSize 65536
set_option synthInstance.maxHeartbeats 4000000

theorem storeOwner : ∀ v ∈ variants, v.StoreOwner := by
  unfold Variant.StoreOwner; decide +kernel
theorem mmaSlice : ∀ v ∈ variants, v.MmaSlice := by
  unfold Variant.MmaSlice; decide +kernel
theorem poolOwner : ∀ v ∈ variants, v.PoolOwner := by
  unfold Variant.PoolOwner; decide +kernel

/-! ### Program structure -/

theorem nbars_append (xs ys : List Op) : nbars (xs ++ ys) = nbars xs + nbars ys := by
  induction xs with
  | nil => simp [nbars]
  | cons x xs ih => simp only [List.cons_append, nbars, ih]; omega

theorem tag_append (iv : Nat) (xs ys : List Op) :
    tag iv (xs ++ ys) = tag iv xs ++ tag (iv + nbars xs) ys := by
  induction xs generalizing iv with
  | nil => simp [tag, nbars]
  | cons x xs ih => simp only [List.cons_append, tag, ih, nbars, Nat.add_assoc]

theorem nbars_loop (n : Nat) : nbars (loopOps n) = n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [loopOps, nbars_append, ih, nbars, Op.bars]

/-- Iteration `s` of the K loop: its barrier closes interval iv + s, its mma_step and
store_ab lie in interval iv + s + 1. -/
theorem tag_loop (iv n : Nat) (x : Nat × Op) (hx : x ∈ tag iv (loopOps n)) :
    ∃ s, s < n ∧ (x = (iv + s, .bar 483) ∨ x = (iv + s + 1, .mma (s % 2)) ∨
      x = (iv + s + 1, .storeAB ((s + 1) % 2))) := by
  induction n with
  | zero => simp [loopOps, tag] at hx
  | succ n ih =>
    rw [loopOps, tag_append, nbars_loop, List.mem_append] at hx
    rcases hx with hx | hx
    · obtain ⟨s, hs, h⟩ := ih hx
      exact ⟨s, by omega, h⟩
    · refine ⟨n, by omega, ?_⟩
      simpa [tag, Op.bars] using hx

namespace Variant

variable (v : Variant)

/-! ### What each operation accesses -/

def IsStore (e : Ev) (s : Nat) : Prop :=
  e.write = true ∧ e.agent = .inv (v.stOwner e.addr) ∧ v.sliceOf e.addr = s
def IsMma (e : Ev) (s : Nat) : Prop := e.write = false ∧ v.sliceOf e.addr = s
def IsPool (e : Ev) : Prop := e.write = true ∧ e.agent = .sg (v.poolOwner e.addr)

theorem storeEvs_mem (hO : v.StoreOwner) {iv slice : Nat} (hs : slice < 2) {e : Ev}
    (he : e ∈ v.storeEvs iv slice) : e.iv = iv ∧ v.IsStore e slice := by
  simp only [storeEvs, List.mem_flatMap, List.mem_append, List.mem_range] at he
  obtain ⟨tid, htid, ⟨p, hp, he⟩ | ⟨p, hp, he⟩⟩ := he
  · split at he
    · rename_i hl
      rw [List.mem_singleton] at he
      subst he
      obtain ⟨h1, h2⟩ := hO.1 slice hs tid htid p hp hl
      exact ⟨rfl, rfl, by simp only [h1], h2⟩
    · cases he
  · split at he
    · rename_i hl
      rw [List.mem_singleton] at he
      subst he
      obtain ⟨h1, h2⟩ := hO.2 slice hs tid htid p hp hl
      exact ⟨rfl, rfl, by simp only [h1], h2⟩
    · cases he

theorem mmaEvs_mem (hM : v.MmaSlice) {iv slice : Nat} (hs : slice < 2) {e : Ev}
    (he : e ∈ v.mmaEvs iv slice) : e.iv = iv ∧ v.IsMma e slice := by
  simp only [mmaEvs, footprint, List.mem_flatMap, List.mem_append, List.mem_range,
    List.mem_map] at he
  obtain ⟨sy, hsy, sx, hsx, kk, hkk, a, ha, rfl⟩ := he
  refine ⟨rfl, rfl, ?_⟩
  rcases ha with ⟨i, hi, r, hr, c, hc, rfl⟩ | ⟨j, hj, r, hr, c, hc, rfl⟩
  · exact hM.1 slice hs sy hsy i hi kk hkk r hr c hc
  · exact hM.2 slice hs sx hsx j hj kk hkk r hr c hc

theorem poolEvs_mem (hP : v.PoolOwner) {iv : Nat} {e : Ev} (he : e ∈ v.poolEvs iv) :
    e.iv = iv ∧ v.IsPool e := by
  simp only [poolEvs, footprint, List.mem_flatMap, List.mem_range, List.mem_map] at he
  obtain ⟨sy, hsy, sx, hsx, g, hg, j, hj, a, ⟨r, hr, c, hc, rfl⟩, rfl⟩ := he
  exact ⟨rfl, rfl, by simp only [hP sy hsy sx hsx g hg j hj r hr c hc]⟩

theorem drainEvs_mem {iv : Nat} {e : Ev} (he : e ∈ v.drainEvs iv) : e.iv = iv ∧ e.write = false := by
  simp only [drainEvs, List.mem_flatMap, List.mem_range, List.mem_filterMap] at he
  obtain ⟨tid, -, it, -, he⟩ := he
  split at he
  · cases he; exact ⟨rfl, rfl⟩
  · cases he

/-- The access kinds of each barrier interval of `kProgram nk`: interval 0 is the prologue
store, interval s + 1 (s < nk - 1) iteration s, then the final mma_step, the pool stores and
drain's reads. -/
theorem events_kind (hO : v.StoreOwner) (hM : v.MmaSlice) (hP : v.PoolOwner) (nk : Nat) (e : Ev)
    (he : e ∈ v.events nk) :
    (e.iv = 0 ∧ v.IsStore e 0) ∨
    (∃ s, s < nk - 1 ∧ e.iv = s + 1 ∧ (v.IsMma e (s % 2) ∨ v.IsStore e ((s + 1) % 2))) ∨
    (e.iv = nk - 1 + 1 ∧ v.IsMma e ((nk - 1) % 2)) ∨
    (e.iv = nk - 1 + 2 ∧ v.IsPool e) ∨
    (e.iv = nk - 1 + 3 ∧ e.write = false) := by
  have h2 : ∀ n, n % 2 < 2 := fun n => Nat.mod_lt _ (by decide)
  unfold events at he
  rw [List.mem_flatMap] at he
  obtain ⟨⟨i, op⟩, hx, he⟩ := he
  simp only [kProgram, tag, Op.bars, Nat.add_zero, List.mem_cons] at hx
  rcases hx with hx | hx
  · simp only [Prod.mk.injEq] at hx
    obtain ⟨rfl, rfl⟩ := hx
    exact Or.inl (v.storeEvs_mem hO (by decide) he)
  rw [tag_append, List.mem_append, nbars_loop] at hx
  rcases hx with hx | hx
  · obtain ⟨s, hs, h | h | h⟩ := tag_loop _ _ _ hx <;> simp only [Prod.mk.injEq] at h <;>
      obtain ⟨rfl, rfl⟩ := h
    · simp [evsOf] at he
    · obtain ⟨h1, h3⟩ := v.mmaEvs_mem hM (h2 s) he
      exact Or.inr (Or.inl ⟨s, hs, by omega, Or.inl h3⟩)
    · obtain ⟨h1, h3⟩ := v.storeEvs_mem hO (h2 _) he
      exact Or.inr (Or.inl ⟨s, hs, by omega, Or.inr h3⟩)
  · simp only [tag, Op.bars, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at hx
    rcases hx with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
    · simp [evsOf] at he
    · obtain ⟨h1, h3⟩ := v.mmaEvs_mem hM (h2 _) he
      exact Or.inr (Or.inr (Or.inl ⟨by omega, h3⟩))
    · simp [evsOf] at he
    · obtain ⟨h1, h3⟩ := v.poolEvs_mem hP he
      exact Or.inr (Or.inr (Or.inr (Or.inl ⟨by omega, h3⟩)))
    · simp [evsOf] at he
    · obtain ⟨h1, h3⟩ := v.drainEvs_mem he
      exact Or.inr (Or.inr (Or.inr (Or.inr ⟨by omega, h3⟩)))

/-- Conflicting accesses lie in different barrier intervals, for every num_k_steps. -/
theorem raceFree_of (hO : v.StoreOwner) (hM : v.MmaSlice) (hP : v.PoolOwner) (nk : Nat) :
    ∀ e1 ∈ v.events nk, ∀ e2 ∈ v.events nk, Conflict e1 e2 → e1.iv ≠ e2.iv := by
  intro e1 h1 e2 h2 hc heq
  obtain ⟨ha, hw, hd⟩ := hc
  have k1 := v.events_kind hO hM hP nk e1 h1
  have k2 := v.events_kind hO hM hP nk e2 h2
  simp only [IsStore, IsMma, IsPool] at k1 k2
  rcases k1 with ⟨i1, w1, a1, s1⟩ | ⟨s, hs, i1, ⟨w1, s1⟩ | ⟨w1, a1, s1⟩⟩ | ⟨i1, w1, s1⟩ |
      ⟨i1, w1, a1⟩ | ⟨i1, w1⟩ <;>
    rcases k2 with ⟨i2, w2, a2, s2⟩ | ⟨s', hs', i2, ⟨w2, s2⟩ | ⟨w2, a2, s2⟩⟩ | ⟨i2, w2, s2⟩ |
      ⟨i2, w2, a2⟩ | ⟨i2, w2⟩ <;>
    first
    | omega
    | exact ha (by rw [a1, a2, hd])
    | (rw [w1, w2] at hw; simp at hw; done)
    | (rw [hd] at s1; omega)

end Variant

/-! ### Uniform control flow -/

/-- Inputs shared by the invocations of one work group: gl_WorkGroupID, gl_NumWorkGroups.y
and the shape (spec constants, UBOs, push constants). -/
structure WgIn where
  wgX : Nat
  wgY : Nat
  wgZ : Nat
  numY : Nat
  s : Shape

/-- Inputs of one invocation: gl_LocalInvocationID.x and gl_SubgroupID. -/
structure LaneIn where
  lid : Nat
  sgid : Nat

namespace Variant

variable (v : Variant)

/-- The early return, G:448-450: tile_m = gl_WorkGroupID.y + gl_WorkGroupID.z *
gl_NumWorkGroups.y; return if tile_m * WG_TILE_M >= M (M = W_out * H_out, G:441-442).
Computed over natural numbers: it equals the shader's uint32 test only when tile_m,
tile_m * WG_TILE_M and M do not wrap, which `Wmma.no_wrap` (with `Shape.Ok`, `VOk` and
`InGrid`) and `Shape.Ok.pix_le` give for the host's dispatch; for arbitrary `WgIn` it is an
assumption. -/
def earlyReturn (w : WgIn) (_ln : LaneIn) : Bool :=
  decide (w.s.M ≤ (w.wgY + w.wgZ * w.numY) * v.tileM)

/-- num_k_steps, G:454, with K4 = TAPS * C4 from spec constants (G:147-148, G:444).
Computed over natural numbers. It equals the shader's uint32 value when `w.s` passes the
host checks: `kAxis_no_wrap` (under `Shape.Ok` and `VOk`) shows in_channels + 3, C4, TAPS,
K4, 4 * K4 + WG_TILE_K and num_k_steps fit uint32. `Shape.Ok` alone does not imply it, and
`WgIn` here is arbitrary, so for shapes outside the host checks the match is an assumption.
The uniformity part of `races` holds either way (the value does not depend on the
invocation); that `barrierTrace` is the shader's trace needs these no-wrap conditions
together with those of `earlyReturn`. -/
def kStepsOf (w : WgIn) (_ln : LaneIn) : Nat := numKSteps v w.s

/-- The barrier() calls one invocation executes, by source line, in order: none after the
early return; otherwise G:483 once per iteration of `for (step = 0; step + 1 < num_k_steps;
++step)` (G:479), then G:491, and G:395, G:409 in drain (called at G:494). -/
def barrierTrace (w : WgIn) (ln : LaneIn) : List Nat :=
  if v.earlyReturn w ln then [] else List.replicate (v.kStepsOf w ln - 1) 483 ++ [491, 395, 409]

end Variant

theorem loop_barriers (n : Nat) : (loopOps n).filterMap Op.barLine = List.replicate n 483 := by
  induction n with
  | zero => rfl
  | succ n ih => simp [loopOps, List.filterMap_append, ih, Op.barLine, List.replicate_succ']

/-- The barriers delimiting the intervals of `kProgram nk`, in order. -/
theorem program_barriers (nk : Nat) :
    (kProgram nk).filterMap Op.barLine = List.replicate (nk - 1) 483 ++ [491, 395, 409] := by
  simp only [kProgram, List.filterMap_cons, Op.barLine, List.filterMap_append, loop_barriers,
    List.filterMap_nil]

/-- **Item 8 at barrier granularity**, for each of the three variants:
1. for every num_k_steps nk, any two accesses of the work group to the same uvec4 of `sh` by
   different agents (invocations for scalar accesses, subgroups for cooperative-matrix
   accesses), at least one a write, lie in different barrier intervals of `kProgram nk`;
2. all invocations of a work group execute the same sequence of barriers (the early return
   and the K-loop bound depend only on work-group inputs);
3. for a work group that does not return early, that sequence is exactly the barriers that
   delimit the intervals in 1, with nk = num_k_steps.
What this does and does not justify is stated in the file header: the sequential model of
`Glue.lean` under the Vulkan memory model's DRF-SC guarantee, assuming each barrier() with
its memoryBarrierShared() orders workgroup memory at workgroup scope. -/
theorem races : ∀ v ∈ variants,
    (∀ nk, ∀ e1 ∈ v.events nk, ∀ e2 ∈ v.events nk, Conflict e1 e2 → e1.iv ≠ e2.iv) ∧
    (∀ w ln1 ln2, v.barrierTrace w ln1 = v.barrierTrace w ln2) ∧
    (∀ w ln, v.earlyReturn w ln = false →
      (kProgram (v.kStepsOf w ln)).filterMap Op.barLine = v.barrierTrace w ln) := by
  intro v hv
  refine ⟨v.raceFree_of (storeOwner v hv) (mmaSlice v hv) (poolOwner v hv), ?_, ?_⟩
  · intro w ln1 ln2
    rfl
  · intro w ln h
    rw [program_barriers, Variant.barrierTrace, h]
    rfl

end Wmma

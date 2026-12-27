/-
The glue between the constant index maps (`Shared.lean`) and the value-level statement
(`Conv.lean`): one work group of `conv2d_wmma.glsl` run in program order, with

- shared memory `sh` as a function from element addresses to values (fp16 elements, 8 per
  uvec4, for the A/B tiles; fp32 elements, 4 per uvec4, for the result pool);
- store_ab (G:331-349) and the accumulator stores of drain (G:396-407) as lists of writes;
- coopMatLoad / coopMatStore row-major (G:360-375, G:400-405): element (r, c) at
  (offset + r * stride) * (elements per uvec4) + c, offset and stride in uvec4;
- coopMatMulAdd as exact D = C + A * B.

The work group runs sequentially: the invocations' store_ab one after the other (invocation
order does not matter, every write to an address carries the same value, `applyW_consistent`),
then each subgroup's mma_step, in the K-loop order of G:472-492, then drain's accumulator
stores (G:396-407) and its read (G:428).

Assumptions, each owned by another item:
- program order: the barriers of G:476-492 and G:394-409 make the parallel work group behave
  like this sequential order (race freedom, item 8: `Races.lean` proves that conflicting
  accesses are in different barrier intervals and that the barriers are reached in uniform
  control flow; the memory-model step from there to this order is assumed);
- coopmat semantics: exact arithmetic (numerics, item 4) and the load/store element mapping
  above (GL_KHR_cooperative_matrix; checked on hardware by the item 2 probes);
- lane l of a uvec4 written by pack_f16x8 / read as vec4 is element 8*i+l / 4*i+l (item 2);
- the pool phase reuses `sh` with fp32 element addresses; what drain reads does not depend on
  anything stored before the pool stores (the theorem holds for every initial memory).

All address facts are decided for the three variants; the rest is generic.
-/
import WmmaVerify.Shared
import WmmaVerify.Conv
import Std.Data.HashMap

namespace Wmma

abbrev Mem := Nat → Int
/-- Accumulators of one subgroup over a value type `R`: `acc g j r c` is element (r, c) of
`result[g][j]` (G:200-201). The program pieces below are written for any `R` with 0, + and *
so that item 7 (`Events.lean`) can evaluate the very same definitions on symbolic values
(`Poly`, `String` labels); at `R = Int` they are the exact-arithmetic model the proofs use. -/
abbrev AccG (R : Type) := Nat → Nat → Nat → Nat → R
abbrev Acc := AccG Int

/-- Apply a list of writes (address, value) in order. -/
def applyW {α : Type} (ws : List (Nat × α)) (sh : Nat → α) : Nat → α :=
  ws.foldl (fun m w => fun b => if b = w.1 then w.2 else m b) sh

/-- `applyW` through a hash table of the writes (a later write to an address replaces an earlier
one), the lookup falling back to `sh`: the form `storeAllFast` (below) evaluates. -/
theorem applyW_tbl {α : Type} (ws : List (Nat × α)) (sh : Nat → α) :
    (fun b => match (ws.foldl (fun m w => m.insert w.1 w.2) ({} : Std.HashMap Nat α))[b]? with
      | some x => x
      | none => sh b) = applyW ws sh := by
  have key : ∀ (ws : List (Nat × α)) (m : Std.HashMap Nat α),
      (fun b => match (ws.foldl (fun m w => m.insert w.1 w.2) m)[b]? with
        | some x => x
        | none => sh b) =
      ws.foldl (fun m w => fun b => if b = w.1 then w.2 else m b)
        (fun b => match m[b]? with | some x => x | none => sh b) := by
    intro ws
    induction ws with
    | nil => intro m; rfl
    | cons w ws ih =>
      intro m
      simp only [List.foldl_cons]
      rw [ih]
      congr 1
      funext b
      rw [Std.HashMap.getElem?_insert]
      by_cases h : w.1 = b
      · simp [h]
      · have h' : b ≠ w.1 := fun e => h e.symm
        simp [h, h']
  have := key ws {}
  simp only [Std.HashMap.getElem?_empty] at this
  exact this

theorem applyW_cons {α : Type} (w : Nat × α) (ws : List (Nat × α)) (sh : Nat → α) :
    applyW (w :: ws) sh = applyW ws (fun b => if b = w.1 then w.2 else sh b) := rfl

theorem applyW_untouched {α : Type} (ws : List (Nat × α)) (sh : Nat → α) (a : Nat)
    (h : ∀ w ∈ ws, w.1 ≠ a) : applyW ws sh a = sh a := by
  induction ws generalizing sh with
  | nil => rfl
  | cons w ws ih =>
    rw [applyW_cons, ih _ (fun w' hw' => h w' (List.mem_cons_of_mem _ hw'))]
    have := h w (List.mem_cons_self ..)
    simp [show a ≠ w.1 from fun e => this e.symm]

/-- If every write to `a` writes `x`, and one does, `a` holds `x` afterwards, whatever the
order of the writes and the memory before. -/
theorem applyW_consistent {α : Type} (ws : List (Nat × α)) (sh : Nat → α) (a : Nat) (x : α)
    (hm : (a, x) ∈ ws) (hc : ∀ w ∈ ws, w.1 = a → w.2 = x) : applyW ws sh a = x := by
  induction ws generalizing sh with
  | nil => cases hm
  | cons w ws ih =>
    rw [applyW_cons]
    by_cases h : (a, x) ∈ ws
    · exact ih _ h (fun w' hw' => hc w' (List.mem_cons_of_mem _ hw'))
    · have hw : w = (a, x) := by
        rcases List.mem_cons.1 hm with h' | h'
        · exact h'.symm
        · exact absurd h' h
      rw [applyW_untouched]
      · simp [hw]
      · intro w' hw' he
        apply h
        have hx := hc w' (List.mem_cons_of_mem _ hw') he
        have : w' = (a, x) := by cases w'; simp_all
        exact this ▸ hw'

/-- State of the work group: shared memory and the accumulators of subgroup (sy, sx)
(sg = (gl_SubgroupID % SG_GRID_X, gl_SubgroupID / SG_GRID_X), G:439). -/
structure WGg (R : Type) where
  sh : Nat → R
  acc : Nat → Nat → AccG R

abbrev WG := WGg Int

/-- Staged values of K step `st`: lane l of A item `item`, lane l of B item `item`. -/
abbrev StageG (R : Type) := Nat → (Nat → Nat → R) × (Nat → Nat → R)
abbrev Stage := StageG Int

namespace Variant

variable (v : Variant)

/-! ### Addresses (fp16 elements for A/B, fp32 elements for the pool) -/

/-- Element (row m, K column t) of the A tile in slice `slice` (A_SH_IDX, G:161-171). -/
def aAddr (slice m t : Nat) : Nat := (slice * v.ashSlice + v.aShIdx m (t / 8)) * 8 + t % 8
/-- Element (K row t, column n) of the B tile in slice `slice` (B_SH_IDX, G:163-172). -/
def bAddr (slice t n : Nat) : Nat :=
  (v.bshBase + slice * v.bshSlice + v.bShIdx t (n / 8)) * 8 + n % 8

/-- uvec4 offset of the A fragment coopMatLoad reads at G:360-365: a_base = slice *
ASH_SLICE (G:352) plus A_SH_IDX(row, k_start / 8), row = MMA_M * (MMAS_PER_SG_M * sg.y + i)
(G:359), k_start = MMA_K * kk (G:355); its stride is A_STRIDE_VEC4 (G:364). -/
def aLoadOff (slice sy g kk : Nat) : Nat := slice * v.ashSlice + v.aShIdx (v.aFragRow sy g) (v.kStepC0 kk)
/-- uvec4 offset of the B fragment coopMatLoad reads at G:370-375: b_base = BSH_BASE + slice *
BSH_SLICE (G:353) plus B_SH_IDX(k_start, col), col = MMA_N * (MMAS_PER_SG_N * sg.x + j) / 8
(G:369); its stride is B_STRIDE_VEC4 (G:374). -/
def bLoadOff (slice sx j kk : Nat) : Nat :=
  v.bshBase + slice * v.bshSlice + v.bShIdx (v.mmaK * kk) (v.bFragCol sx j)

/-- Element (r, k) of that A fragment (row-major, 8 fp16 per uvec4). -/
def aLoadAddr (slice sy g kk r k : Nat) : Nat := (v.aLoadOff slice sy g kk + r * v.aStride) * 8 + k
/-- Element (k, c) of that B fragment. -/
def bLoadAddr (slice sx j kk k c : Nat) : Nat := (v.bLoadOff slice sx j kk + k * v.bStride) * 8 + c

/-- The uvec4 store_ab writes for A item `item` (G:339; a_m = item % WG_TILE_M,
a_col = item / WG_TILE_M, G:235-236) and B item `item` (G:345, G:245-248). -/
def aIdx (slice item : Nat) : Nat := slice * v.ashSlice + v.aShIdx (item % v.tileM) (item / v.tileM)
def bIdx (slice item : Nat) : Nat :=
  v.bshBase + slice * v.bshSlice + v.bShIdx (v.bStageK item) (v.bStageCol item)
/-- Its fp16 lane l. -/
def aItemAddr (slice item l : Nat) : Nat := v.aIdx slice item * 8 + l
def bItemAddr (slice item l : Nat) : Nat := v.bIdx slice item * 8 + l

/-- Decoders used to show the item addresses are distinct. -/
def decA (slice a : Nat) : Nat × Nat :=
  ((v.aShDecode (a / 8 - slice * v.ashSlice)).2 * v.tileM + (v.aShDecode (a / 8 - slice * v.ashSlice)).1,
   a % 8)
def decB (slice a : Nat) : Nat × Nat :=
  (v.bStageItem (v.bShDecode (a / 8 - v.bshBase - slice * v.bshSlice)).1
     (v.bShDecode (a / 8 - v.bshBase - slice * v.bshSlice)).2, a % 8)

/-- uvec4 offset of coopMatStore of block (g, j) of subgroup (sy, sx): c_off / ACC_PER_VEC4
(G:398-403); its stride is C_ROW_VEC4 (G:404). -/
def cStoreOff (sy sx g j : Nat) : Nat := v.cOff g sy sx j / 4
/-- fp32 element coopMatStore writes for accumulator element (r, c) of that block. -/
def cStoreAddr (sy sx g j r c : Nat) : Nat := (v.cStoreOff sy sx g j + r * v.cRowVec4) * 4 + c
/-- uvec4 drain reads for pool row cr, texel lc4: sh[h / ACC_PER_VEC4],
h = cr * WG_TILE_N + lc4 * 4 (G:423, G:428). -/
def drainIdx (cr lc4 : Nat) : Nat := (cr * v.tileN + lc4 * 4) / 4
/-- Its fp32 lane q. -/
def drainAddr (cr lc4 q : Nat) : Nat := v.drainIdx cr lc4 * 4 + q

/-- Owner of a pool element: (sy, sx, g, j, r, c). -/
def decC (a : Nat) : Nat × Nat × Nat × Nat × Nat × Nat :=
  let prow := a / v.tileN
  let col := a % v.tileN
  (prow % v.bandRows / v.mmaM, col / v.sgTileN, prow / v.bandRows, col % v.sgTileN / v.mmaN,
   prow % v.mmaM, col % v.mmaN)

/-- The accumulator element that holds tile row `lr` / tile column `col` (inverse of
`accRow` / `accCol`, `accTiling`). -/
def rowSy (lr : Nat) : Nat := lr / v.sgTileM
def rowG (lr : Nat) : Nat := lr % v.sgTileM / v.mmaM
def rowR (lr : Nat) : Nat := lr % v.mmaM
def colSx (col : Nat) : Nat := col / v.sgTileN
def colJ (col : Nat) : Nat := col % v.sgTileN / v.mmaN
def colC (col : Nat) : Nat := col % v.mmaN

/-! ### Decided address facts -/

/-- coopMatLoad of A / B reads tile element (accRow, kk * MMA_K + k) / (kk * MMA_K + k, accCol)
of the slice, inside the tile. -/
def LoadAddrs : Prop :=
  (∀ slice, slice < 2 → ∀ sy, sy < v.sgY → ∀ g, g < v.mmasPerSgM → ∀ kk, kk < v.tileK / v.mmaK →
    ∀ r, r < v.mmaM → ∀ k, k < v.mmaK →
      v.aLoadAddr slice sy g kk r k = v.aAddr slice (v.accRow sy g r) (kk * v.mmaK + k) ∧
      v.accRow sy g r < v.tileM ∧ kk * v.mmaK + k < v.tileK) ∧
  (∀ slice, slice < 2 → ∀ sx, sx < v.sgX → ∀ j, j < v.mmasPerSgN → ∀ kk, kk < v.tileK / v.mmaK →
    ∀ k, k < v.mmaK → ∀ c, c < v.mmaN →
      v.bLoadAddr slice sx j kk k c = v.bAddr slice (kk * v.mmaK + k) (v.accCol sx j c) ∧
      v.accCol sx j c < v.tileN ∧ kk * v.mmaK + k < v.tileK) ∧
  v.tileK / v.mmaK * v.mmaK = v.tileK

/-- Every A tile element is lane t % 8 of A item t / 8 * WG_TILE_M + m; distinct A items
and lanes have distinct addresses, all below the B region. -/
def StoreAddrsA : Prop :=
  (∀ slice, slice < 2 → ∀ m, m < v.tileM → ∀ t, t < v.tileK →
    v.aAddr slice m t = v.aItemAddr slice (t / 8 * v.tileM + m) (t % 8) ∧
    t / 8 * v.tileM + m < v.aItems ∧
    (t / 8 * v.tileM + m) % v.tileM = m ∧ (t / 8 * v.tileM + m) / v.tileM = t / 8) ∧
  (∀ slice, slice < 2 → ∀ item, item < v.aItems → ∀ l, l < 8 →
    v.decA slice (v.aItemAddr slice item l) = (item, l) ∧
    v.aItemAddr slice item l < 8 * v.bshBase)

/-- Same for B: element (t, n) is lane n % 8 of B item bStageItem t (n / 8). -/
def StoreAddrsB : Prop :=
  (∀ slice, slice < 2 → ∀ t, t < v.tileK → ∀ n, n < v.tileN →
    v.bAddr slice t n = v.bItemAddr slice (v.bStageItem t (n / 8)) (n % 8) ∧
    v.bStageItem t (n / 8) < v.bItems ∧
    v.bStageK (v.bStageItem t (n / 8)) = t ∧ v.bStageCol (v.bStageItem t (n / 8)) = n / 8) ∧
  (∀ slice, slice < 2 → ∀ item, item < v.bItems → ∀ l, l < 8 →
    v.decB slice (v.bItemAddr slice item l) = (item, l) ∧
    8 * v.bshBase ≤ v.bItemAddr slice item l)

/-- The staging passes cover the items (G:195, G:198). -/
def Counts : Prop :=
  0 < v.wgSize ∧ 0 < v.aItems ∧ v.aItems ≤ v.aPasses * v.wgSize ∧
  0 < v.bItems ∧ v.bItems ≤ v.bPasses * v.wgSize

/-- The coopMatStore addresses of distinct accumulator elements differ (decoded by `decC`),
and drain's read of (cr, lc4, q) is the store address of the element holding tile row
drainRow cr, column 4 * lc4 + q. -/
def PoolAddrs : Prop :=
  (∀ sy, sy < v.sgY → ∀ sx, sx < v.sgX → ∀ g, g < v.mmasPerSgM → ∀ j, j < v.mmasPerSgN →
    ∀ r, r < v.mmaM → ∀ c, c < v.mmaN →
      v.decC (v.cStoreAddr sy sx g j r c) = (sy, sx, g, j, r, c)) ∧
  (∀ cr, cr < v.tileM → ∀ lc4, lc4 < v.tileN / 4 → ∀ q, q < 4 →
    v.rowSy (v.drainRow cr) < v.sgY ∧ v.colSx (4 * lc4 + q) < v.sgX ∧
    v.rowG (v.drainRow cr) < v.mmasPerSgM ∧ v.colJ (4 * lc4 + q) < v.mmasPerSgN ∧
    v.rowR (v.drainRow cr) < v.mmaM ∧ v.colC (4 * lc4 + q) < v.mmaN ∧
    v.drainAddr cr lc4 q =
      v.cStoreAddr (v.rowSy (v.drainRow cr)) (v.colSx (4 * lc4 + q)) (v.rowG (v.drainRow cr))
        (v.colJ (4 * lc4 + q)) (v.rowR (v.drainRow cr)) (v.colC (4 * lc4 + q)) ∧
    v.accRow (v.rowSy (v.drainRow cr)) (v.rowG (v.drainRow cr)) (v.rowR (v.drainRow cr)) =
      v.drainRow cr ∧
    v.accCol (v.colSx (4 * lc4 + q)) (v.colJ (4 * lc4 + q)) (v.colC (4 * lc4 + q)) = 4 * lc4 + q)

/-! ### Program pieces -/

/-- `sumTo` over any type with 0 and + (the same recursion; `sumToG_int`). -/
def sumToG {R : Type} [OfNat R 0] [Add R] : Nat → (Nat → R) → R
  | 0, _ => 0
  | n + 1, f => sumToG n f + f n

theorem sumToG_int (n : Nat) (f : Nat → Int) : sumToG n f = sumTo n f := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [sumToG, sumTo, ih]

/-- coopMatMulAdd (G:377), exact at `R = Int`: for every block (g, j), D = C + A * B with
A, B the fragments coopMatLoad reads for MMA K step kk (G:360-375). -/
def mulAdd {R : Type} [OfNat R 0] [Add R] [Mul R] (sh : Nat → R) (slice sy sx kk : Nat)
    (acc : AccG R) : AccG R := fun g j r c =>
  acc g j r c + sumToG v.mmaK fun k =>
    sh (v.aLoadAddr slice sy g kk r k) * sh (v.bLoadAddr slice sx j kk k c)

/-- The first n MMA K steps of mma_step (G:354), in order. -/
def mmaLoop {R : Type} [OfNat R 0] [Add R] [Mul R] (sh : Nat → R) (slice sy sx : Nat) :
    Nat → AccG R → AccG R
  | 0, acc => acc
  | kk + 1, acc => v.mulAdd sh slice sy sx kk (mmaLoop sh slice sy sx kk acc)

/-- mma_step (G:351-381) of subgroup (sy, sx) on slice `slice`. -/
def mmaStep {R : Type} [OfNat R 0] [Add R] [Mul R] (sh : Nat → R) (slice sy sx : Nat)
    (acc : AccG R) : AccG R :=
  v.mmaLoop sh slice sy sx (v.tileK / v.mmaK) acc

/-- The store guards of store_ab: G:338 (a_row_ok, G:238) and G:344. -/
abbrev aLive (p tid : Nat) : Prop := v.aItems % v.wgSize = 0 ∨ p * v.wgSize + tid < v.aItems
abbrev bLive (p tid : Nat) : Prop := v.bItems % v.wgSize = 0 ∨ p * v.wgSize + tid < v.bItems

/-- The item of pass p of invocation tid (G:234, G:244). -/
def aItemOf (p tid : Nat) : Nat := min (p * v.wgSize + tid) (v.aItems - 1)
def bItemOf (p tid : Nat) : Nat := min (p * v.wgSize + tid) (v.bItems - 1)

/-- The A store of pass p of invocation tid (G:338-341; a_row_ok, G:238): the 8 fp16 lanes of
item `aItemOf p tid`; `av item l` is lane l of temp_a[p] & g_a_mask[p]. -/
def aWrites {α : Type} (slice : Nat) (av : Nat → Nat → α) (p tid : Nat) : List (Nat × α) :=
  if v.aLive p tid then
    (List.range 8).map fun l => (v.aItemAddr slice (v.aItemOf p tid) l, av (v.aItemOf p tid) l)
  else []

/-- The B store of pass p of invocation tid (G:344-347). -/
def bWrites {α : Type} (slice : Nat) (bv : Nat → Nat → α) (p tid : Nat) : List (Nat × α) :=
  if v.bLive p tid then
    (List.range 8).map fun l => (v.bItemAddr slice (v.bItemOf p tid) l, bv (v.bItemOf p tid) l)
  else []

/-- store_ab (G:331-349) of invocation `tid`: its A passes, then its B passes. -/
def storeABTid {α : Type} (slice : Nat) (av bv : Nat → Nat → α) (tid : Nat) : List (Nat × α) :=
  ((List.range v.aPasses).flatMap fun p => v.aWrites slice av p tid) ++
  ((List.range v.bPasses).flatMap fun p => v.bWrites slice bv p tid)

/-- store_ab (G:331-349) of the whole work group: each invocation's writes, invocations in
order (any order gives the same memory, see the header). -/
def storeAB {α : Type} (slice : Nat) (av bv : Nat → Nat → α) : List (Nat × α) :=
  (List.range v.wgSize).flatMap fun tid => v.storeABTid slice av bv tid

/-- mma_step of every subgroup. -/
def mmaAll {R : Type} [OfNat R 0] [Add R] [Mul R] (slice : Nat) (st : WGg R) : WGg R :=
  { st with acc := fun sy sx => v.mmaStep st.sh slice sy sx (st.acc sy sx) }

/-- store_ab of the whole work group with the values of one K step. -/
def storeAllFast {α : Type} (slice : Nat) (vals : (Nat → Nat → α) × (Nat → Nat → α)) (st : WGg α) :
    WGg α :=
  let tbl : Std.HashMap Nat α := (v.storeAB slice vals.1 vals.2).foldl (fun m w => m.insert w.1 w.2) {}
  { st with sh := fun b => match tbl[b]? with
      | some x => x
      | none => st.sh b }

/-- Evaluation strategy only (item 7: `tvgen` evaluates `mainK` on every accumulator element,
which reads shared memory millions of times through the chain of writes of every K step): the
compiler uses `storeAllFast` for `storeAll` (`implemented_by`), which builds each K step's
writes into a hash table once; `storeAllFast_eq` proves it is the function `storeAll` defines;
the kernel and every proof use the definition of `storeAll`. -/
@[implemented_by storeAllFast]
def storeAll {α : Type} (slice : Nat) (vals : (Nat → Nat → α) × (Nat → Nat → α)) (st : WGg α) :
    WGg α :=
  { st with sh := applyW (v.storeAB slice vals.1 vals.2) st.sh }

theorem storeAllFast_eq {α : Type} (slice : Nat) (vals : (Nat → Nat → α) × (Nat → Nat → α))
    (st : WGg α) : v.storeAllFast slice vals st = v.storeAll slice vals st := by
  unfold storeAllFast storeAll
  rw [← applyW_tbl]

/-! The control structure of main() is written once, over an abstract state `S` and the two
operations `store k slice` (store_ab of K step k into `slice`) and `mma slice` (mma_step of
every subgroup on `slice`), so that item 7 can run the very same schedule with a recording
state (`Events.lean`); `kBody`, `kLoop` and `mainK` are its instances on the work-group state. -/

/-- Body of the K loop for `step` (G:479-489): mma_step(step % 2), then store_ab((step+1) % 2)
of the values load_a / load_b fetched for K step step + 1 (k_next, G:484-486). -/
def kBodyT {S : Type} (store : Nat → Nat → S → S) (mma : Nat → S → S) (step : Nat) (st : S) : S :=
  store (step + 1) ((step + 1) % 2) (mma (step % 2) st)

/-- The first n iterations of a K loop with body `body` (step = 0 .. n-1). -/
def kLoopT {S : Type} (body : Nat → S → S) : Nat → S → S
  | 0, st => st
  | n + 1, st => body n (kLoopT body n st)

/-- main() from the prologue store to the final mma_step (G:472-492) with num_k_steps = nk:
prologue store of K step 0 into slice 0 (G:472-474), the loop
`for (step = 0; step + 1 < nk; ++step)` (G:479), which runs nk - 1 times and leaves
step = nk - 1 (0 if nk = 0, as in Nat), and the final mma_step(step % 2) (G:492). -/
def mainKT {S : Type} (store : Nat → Nat → S → S) (mma : Nat → S → S) (nk : Nat) (st : S) : S :=
  mma ((nk - 1) % 2) (kLoopT (kBodyT store mma) (nk - 1) (store 0 0 st))

/-- Body of the K loop on the work-group state. -/
def kBody {R : Type} [OfNat R 0] [Add R] [Mul R] (stage : StageG R) (step : Nat) (st : WGg R) :
    WGg R :=
  kBodyT (fun k sl => v.storeAll sl (stage k)) v.mmaAll step st

/-- The first n iterations of the K loop (step = 0 .. n-1). -/
def kLoop {R : Type} [OfNat R 0] [Add R] [Mul R] (stage : StageG R) (n : Nat) (st : WGg R) :
    WGg R := kLoopT (v.kBody stage) n st

/-- main() from the accumulator init to drain's first barrier (G:456-492) with
num_k_steps = nk: zero accumulators (G:456-465), then `mainKT`. -/
def mainK {R : Type} [OfNat R 0] [Add R] [Mul R] (stage : StageG R) (nk : Nat) (sh0 : Nat → R) :
    WGg R :=
  mainKT (fun k sl => v.storeAll sl (stage k)) v.mmaAll nk ⟨sh0, fun _ _ _ _ _ _ => 0⟩

theorem kLoop_zero (stage : Stage) (st : WG) : v.kLoop stage 0 st = st := rfl
theorem kLoop_succ (stage : Stage) (n : Nat) (st : WG) :
    v.kLoop stage (n + 1) st = v.storeAll ((n + 1) % 2) (stage (n + 1)) (v.mmaAll (n % 2) (v.kLoop stage n st)) := rfl
theorem mainK_eq (stage : Stage) (nk : Nat) (sh0 : Mem) :
    v.mainK stage nk sh0 =
      v.mmaAll ((nk - 1) % 2)
        (v.kLoop stage (nk - 1) (v.storeAll 0 (stage 0) ⟨sh0, fun _ _ _ _ _ _ => 0⟩)) := rfl

/-- drain's accumulator stores (G:396-407), all subgroups. -/
def poolW {R : Type} (accOf : Nat → Nat → AccG R) : List (Nat × R) :=
  (List.range v.sgY).flatMap fun sy => (List.range v.sgX).flatMap fun sx =>
  (List.range v.mmasPerSgM).flatMap fun g => (List.range v.mmasPerSgN).flatMap fun j =>
  (List.range v.mmaM).flatMap fun r => (List.range v.mmaN).map fun c =>
    (v.cStoreAddr sy sx g j r c, accOf sy sx g j r c)

/-- What drain reads (G:428, before the bias) for pool row cr, texel lc4, lane q, after the
pool stores on top of the state at its first barrier. -/
def poolRead {R : Type} (st : WGg R) (cr lc4 q : Nat) : R :=
  applyW (v.poolW st.acc) st.sh (v.drainAddr cr lc4 q)

end Variant

/-! ### Decided facts -/

set_option maxRecDepth 100000
set_option synthInstance.maxSize 65536
set_option synthInstance.maxHeartbeats 4000000

theorem loadAddrs : ∀ v ∈ variants, v.LoadAddrs := by
  unfold Variant.LoadAddrs; decide +kernel
theorem storeAddrsA : ∀ v ∈ variants, v.StoreAddrsA := by
  unfold Variant.StoreAddrsA; decide +kernel
theorem storeAddrsB : ∀ v ∈ variants, v.StoreAddrsB := by
  unfold Variant.StoreAddrsB; decide +kernel
theorem counts : ∀ v ∈ variants, v.Counts := by
  unfold Variant.Counts; decide +kernel
theorem poolAddrs : ∀ v ∈ variants, v.PoolAddrs := by
  unfold Variant.PoolAddrs; decide +kernel
/-- The B items fill the staging passes exactly in all three variants, so the store guard
`bLive` (G:344) is always true for them: a change to `bLive` alone cannot change a shipped
variant's stores (item 7 cannot, and need not, see it). `aLive` is not vacuous for `vXe2`. -/
theorem bLive_always : ∀ v ∈ variants, v.bItems % v.wgSize = 0 := by decide +kernel

/-! ### Generic part: what each phase leaves in memory and the accumulators -/

namespace Variant

variable (v : Variant)

/-- Tile element (m, t) of A and (t, n) of B as the item values hold them (the inverse of the
staging maps, `StoreAddrsA` / `StoreAddrsB`). -/
def tileA (av : Nat → Nat → Int) (m t : Nat) : Int := av (t / 8 * v.tileM + m) (t % 8)
def tileB (bv : Nat → Nat → Int) (t n : Nat) : Int := bv (v.bStageItem t (n / 8)) (n % 8)

/-- Slice `slice` of `sh` holds the A tile `A` and the B tile `B`. -/
def Holds (sh : Mem) (slice : Nat) (A B : Nat → Nat → Int) : Prop :=
  (∀ m, m < v.tileM → ∀ t, t < v.tileK → sh (v.aAddr slice m t) = A m t) ∧
  (∀ t, t < v.tileK → ∀ n, n < v.tileN → sh (v.bAddr slice t n) = B t n)

/-- Every write of store_ab is lane l < 8 of an A item or a B item. -/
theorem mem_storeAB {slice : Nat} {av bv : Nat → Nat → Int} {w : Nat × Int} (hc : v.Counts)
    (hw : w ∈ v.storeAB slice av bv) :
    (∃ item, item < v.aItems ∧ ∃ l, l < 8 ∧ w = (v.aItemAddr slice item l, av item l)) ∨
    (∃ item, item < v.bItems ∧ ∃ l, l < 8 ∧ w = (v.bItemAddr slice item l, bv item l)) := by
  obtain ⟨-, ha, -, hb, -⟩ := hc
  simp only [storeAB, storeABTid, List.mem_flatMap, List.mem_append, List.mem_range] at hw
  obtain ⟨tid, -, ⟨p, -, hw⟩ | ⟨p, -, hw⟩⟩ := hw
  · left
    unfold aWrites at hw
    split at hw
    · simp only [List.mem_map, List.mem_range] at hw
      obtain ⟨l, hl, rfl⟩ := hw
      exact ⟨_, by unfold aItemOf; omega, l, hl, rfl⟩
    · cases hw
  · right
    unfold bWrites at hw
    split at hw
    · simp only [List.mem_map, List.mem_range] at hw
      obtain ⟨l, hl, rfl⟩ := hw
      exact ⟨_, by unfold bItemOf; omega, l, hl, rfl⟩
    · cases hw

/-- Every A item is written by pass item / WG_SIZE of invocation item % WG_SIZE. -/
theorem aWrite_mem (hc : v.Counts) (slice : Nat) (av bv : Nat → Nat → Int) (item l : Nat)
    (hi : item < v.aItems) (hl : l < 8) :
    (v.aItemAddr slice item l, av item l) ∈ v.storeAB slice av bv := by
  obtain ⟨hw, -, hA, -, -⟩ := hc
  have hp : item / v.wgSize < v.aPasses := (Nat.div_lt_iff_lt_mul hw).2 (by omega)
  have he : item / v.wgSize * v.wgSize + item % v.wgSize = item := Nat.div_add_mod' _ _
  simp only [storeAB, storeABTid, List.mem_flatMap, List.mem_append, List.mem_range]
  refine ⟨item % v.wgSize, Nat.mod_lt _ hw, Or.inl ⟨item / v.wgSize, hp, ?_⟩⟩
  unfold aWrites aItemOf
  rw [ite_eq_left (Or.inr (by rw [he]; exact hi)), he,
    show min item (v.aItems - 1) = item by omega]
  exact List.mem_map.2 ⟨l, List.mem_range.2 hl, rfl⟩

/-- Every B item is written by pass item / WG_SIZE of invocation item % WG_SIZE. -/
theorem bWrite_mem (hc : v.Counts) (slice : Nat) (av bv : Nat → Nat → Int) (item l : Nat)
    (hi : item < v.bItems) (hl : l < 8) :
    (v.bItemAddr slice item l, bv item l) ∈ v.storeAB slice av bv := by
  obtain ⟨hw, -, -, -, hB⟩ := hc
  have hp : item / v.wgSize < v.bPasses := (Nat.div_lt_iff_lt_mul hw).2 (by omega)
  have he : item / v.wgSize * v.wgSize + item % v.wgSize = item := Nat.div_add_mod' _ _
  simp only [storeAB, storeABTid, List.mem_flatMap, List.mem_append, List.mem_range]
  refine ⟨item % v.wgSize, Nat.mod_lt _ hw, Or.inr ⟨item / v.wgSize, hp, ?_⟩⟩
  unfold bWrites bItemOf
  rw [ite_eq_left (Or.inr (by rw [he]; exact hi)), he,
    show min item (v.bItems - 1) = item by omega]
  exact List.mem_map.2 ⟨l, List.mem_range.2 hl, rfl⟩

/-- B3: after store_ab, the slice holds the A and B tiles of the stored values, whatever it
held before. -/
theorem storeAB_holds (hA : v.StoreAddrsA) (hB : v.StoreAddrsB) (hc : v.Counts) (slice : Nat)
    (hs : slice < 2) (av bv : Nat → Nat → Int) (sh : Mem) :
    v.Holds (applyW (v.storeAB slice av bv) sh) slice (v.tileA av) (v.tileB bv) := by
  have h8 : ∀ t, t % 8 < 8 := fun t => Nat.mod_lt _ (by decide)
  constructor
  · intro m hm t ht
    obtain ⟨ea, hi, -, -⟩ := hA.1 slice hs m hm t ht
    rw [ea]
    apply applyW_consistent _ _ _ _ (v.aWrite_mem hc slice av bv _ _ hi (h8 t))
    intro w hw he
    have d2 := hA.2 slice hs _ hi (t % 8) (h8 t)
    rcases v.mem_storeAB hc hw with ⟨i, hi', l, hl, rfl⟩ | ⟨i, hi', l, hl, rfl⟩
    · have d1 := (hA.2 slice hs i hi' l hl).1
      simp only at he
      rw [he, d2.1] at d1
      obtain ⟨rfl, rfl⟩ := Prod.mk.inj d1
      rfl
    · have := (hB.2 slice hs i hi' l hl).2
      simp only at he
      omega
  · intro t ht n hn
    obtain ⟨eb, hi, -, -⟩ := hB.1 slice hs t ht n hn
    rw [eb]
    apply applyW_consistent _ _ _ _ (v.bWrite_mem hc slice av bv _ _ hi (h8 n))
    intro w hw he
    have d2 := hB.2 slice hs _ hi (n % 8) (h8 n)
    rcases v.mem_storeAB hc hw with ⟨i, hi', l, hl, rfl⟩ | ⟨i, hi', l, hl, rfl⟩
    · have := (hA.2 slice hs i hi' l hl).2
      simp only at he
      omega
    · have d1 := (hB.2 slice hs i hi' l hl).1
      simp only at he
      rw [he, d2.1] at d1
      obtain ⟨rfl, rfl⟩ := Prod.mk.inj d1
      rfl

theorem mmaLoop_eq (sh : Mem) (slice sy sx n : Nat) (acc : Acc) (g j r c : Nat) :
    v.mmaLoop sh slice sy sx n acc g j r c = acc g j r c + sumTo n (fun kk => sumTo v.mmaK fun k =>
      sh (v.aLoadAddr slice sy g kk r k) * sh (v.bLoadAddr slice sx j kk k c)) := by
  induction n with
  | zero => simp [mmaLoop]
  | succ n ih => simp only [mmaLoop, mulAdd, sumToG_int, ih, sumTo_succ, Int.add_assoc]

/-- mma_step on a slice holding tiles A, B adds row accRow of A times column accCol of B. -/
theorem mmaStep_eq (hL : v.LoadAddrs) (sh : Mem) (slice : Nat) (hs : slice < 2)
    (A B : Nat → Nat → Int) (hh : v.Holds sh slice A B) (sy sx g j r c : Nat)
    (hsy : sy < v.sgY) (hsx : sx < v.sgX) (hg : g < v.mmasPerSgM) (hj : j < v.mmasPerSgN)
    (hr : r < v.mmaM) (hc : c < v.mmaN) (acc : Acc) :
    v.mmaStep sh slice sy sx acc g j r c =
      acc g j r c + sumTo v.tileK (fun t => A (v.accRow sy g r) t * B t (v.accCol sx j c)) := by
  unfold mmaStep
  rw [mmaLoop_eq]
  congr 1
  have hm := sumTo_mul (v.tileK / v.mmaK) v.mmaK
    (fun t => A (v.accRow sy g r) t * B t (v.accCol sx j c))
  rw [hL.2.2] at hm
  rw [hm]
  apply sumTo_congr; intro kk hkk
  apply sumTo_congr; intro k hk
  obtain ⟨ea, hrow, hkt⟩ := hL.1 slice hs sy hsy g hg kk hkk r hr k hk
  obtain ⟨eb, hcol, -⟩ := hL.2.1 slice hs sx hsx j hj kk hkk k hk c hc
  rw [ea, eb, hh.1 _ hrow _ hkt, hh.2 _ hkt _ hcol]

/-- Contribution of K step `st` to element (r, c) of block (g, j) of subgroup (sy, sx). -/
def stepSum (stage : Stage) (st sy sx g j r c : Nat) : Int :=
  sumTo v.tileK fun t =>
    v.tileA (stage st).1 (v.accRow sy g r) t * v.tileB (stage st).2 t (v.accCol sx j c)

def AccIn (sy sx g j r c : Nat) : Prop :=
  sy < v.sgY ∧ sx < v.sgX ∧ g < v.mmasPerSgM ∧ j < v.mmasPerSgN ∧ r < v.mmaM ∧ c < v.mmaN

/-- Loop invariant before mma_step of K step n: slice n % 2 holds step n's tiles and the
accumulators hold the sum over steps 0 .. n-1. -/
def Inv (stage : Stage) (n : Nat) (st : WG) : Prop :=
  v.Holds st.sh (n % 2) (v.tileA (stage n).1) (v.tileB (stage n).2) ∧
  ∀ sy sx g j r c, v.AccIn sy sx g j r c →
    st.acc sy sx g j r c = sumTo n fun k => v.stepSum stage k sy sx g j r c

theorem mmaAll_acc (hL : v.LoadAddrs) (stage : Stage) (n : Nat) (st : WG)
    (hi : v.Inv stage n st) (sy sx g j r c : Nat) (h : v.AccIn sy sx g j r c) :
    (v.mmaAll (n % 2) st).acc sy sx g j r c = sumTo (n + 1) fun k => v.stepSum stage k sy sx g j r c := by
  obtain ⟨hsy, hsx, hg, hj, hr, hc⟩ := h
  show v.mmaStep st.sh (n % 2) sy sx (st.acc sy sx) g j r c = _
  rw [v.mmaStep_eq hL _ _ (Nat.mod_lt _ (by decide)) _ _ hi.1 sy sx g j r c hsy hsx hg hj hr hc,
    hi.2 _ _ _ _ _ _ ⟨hsy, hsx, hg, hj, hr, hc⟩, sumTo_succ]
  rfl

theorem kLoop_inv (hL : v.LoadAddrs) (hA : v.StoreAddrsA) (hB : v.StoreAddrsB) (hc : v.Counts)
    (stage : Stage) (sh0 : Mem) :
    ∀ n, v.Inv stage n (v.kLoop stage n (v.storeAll 0 (stage 0) ⟨sh0, fun _ _ _ _ _ _ => 0⟩))
  | 0 => ⟨v.storeAB_holds hA hB hc 0 (by decide) _ _ _, fun _ _ _ _ _ _ _ => rfl⟩
  | n + 1 => ⟨v.storeAB_holds hA hB hc _ (Nat.mod_lt _ (by decide)) _ _ _,
      fun sy sx g j r c h => v.mmaAll_acc hL stage n _ (kLoop_inv hL hA hB hc stage sh0 n) sy sx g j r c h⟩

/-- After the final mma_step, the accumulators hold the sum over all nk K steps. -/
theorem mainK_acc (hL : v.LoadAddrs) (hA : v.StoreAddrsA) (hB : v.StoreAddrsB) (hc : v.Counts)
    (stage : Stage) (nk : Nat) (sh0 : Mem) (hnk : 1 ≤ nk) (sy sx g j r c : Nat)
    (h : v.AccIn sy sx g j r c) :
    (v.mainK stage nk sh0).acc sy sx g j r c = sumTo nk fun k => v.stepSum stage k sy sx g j r c := by
  rw [mainK_eq, v.mmaAll_acc hL stage (nk - 1) _ (v.kLoop_inv hL hA hB hc stage sh0 (nk - 1)) _ _ _ _ _ _ h,
    Nat.sub_add_cancel hnk]

/-- F1 at value level: drain reads back the accumulator element that holds tile row
drainRow cr, column 4 * lc4 + q, whatever the memory held before the pool stores. -/
theorem poolRead_eq (hP : v.PoolAddrs) (st : WG) (cr lc4 q : Nat) (hcr : cr < v.tileM)
    (hlc : lc4 < v.tileN / 4) (hq : q < 4) :
    v.poolRead st cr lc4 q =
      st.acc (v.rowSy (v.drainRow cr)) (v.colSx (4 * lc4 + q)) (v.rowG (v.drainRow cr))
        (v.colJ (4 * lc4 + q)) (v.rowR (v.drainRow cr)) (v.colC (4 * lc4 + q)) := by
  obtain ⟨h1, h2, h3, h4, h5, h6, ea, -, -⟩ := hP.2 cr hcr lc4 hlc q hq
  unfold poolRead
  rw [ea]
  apply applyW_consistent
  · simp only [poolW, List.mem_flatMap, List.mem_range, List.mem_map]
    exact ⟨_, h1, _, h2, _, h3, _, h4, _, h5, _, h6, rfl⟩
  · intro w hw he
    simp only [poolW, List.mem_flatMap, List.mem_range, List.mem_map] at hw
    obtain ⟨sy, hsy, sx, hsx, g, hg, j, hj, r, hr, c, hc, rfl⟩ := hw
    have d1 := hP.1 sy hsy sx hsx g hg j hj r hr c hc
    have d2 := hP.1 _ h1 _ h2 _ h3 _ h4 _ h5 _ h6
    simp only at he
    rw [he, d2] at d1
    simp only [Prod.mk.injEq] at d1
    obtain ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩ := d1
    rfl

end Variant

/-! ### The staged values and the main theorem -/

namespace Shape

variable (s : Shape) (inp : Int → Int → Nat → Int) (w : Nat → Nat → Nat → Int)

/-- Lane l of A item `item` at K step st, as store_ab writes it (temp_a[p] & g_a_mask[p],
G:340): the gather of tile row a_m = item % WG_TILE_M, K column 8 * a_col + l with
a_col = item / WG_TILE_M (G:235-236), load_a at k_start = st * WG_TILE_K (G:472, G:484-485).
Written once for any way `lab` reads the gathered element (`none` = 0): at `valA inp` it is the
value `stageA` that `wg_conv` stores. Item 7 (`Events.lean`) evaluates `Shape.stage`, which
contains this definition, on integer-coded element labels, so the labels carried by the shared
stores are those of the term `wg_conv` passes to `mainK`, not of a copy of it. -/
def stageAG {R : Type} (lab : Option (Int × Int × Nat) → R) (v : Variant)
    (tileMStart st item l : Nat) : R :=
  lab (s.shaderA v tileMStart (item % v.tileM) st (8 * (item / v.tileM) + l))

def stageA (v : Variant) (tileMStart st item l : Nat) : Int :=
  s.stageAG (valA inp) v tileMStart st item l

/-- Lane l of B item `item` at K step st (G:325-327): pack_f16x8(fetch_w(k, n4),
fetch_w(k, n4 + 1)) with k = st * WG_TILE_K + b_k, n4 = n4_start + 2 * b_col (G:247-248):
lanes 0-3 from texel n4, lanes 4-7 from texel n4 + 1. Generic in `lab` like `stageAG`. -/
def stageBG {R : Type} (lab : Option (Nat × Nat × Nat) → R) (v : Variant)
    (n4Start st item l : Nat) : R :=
  if l < 4 then lab (s.shaderB v (n4Start + 2 * v.bStageCol item) l st (v.bStageK item))
  else lab (s.shaderB v (n4Start + 2 * v.bStageCol item + 1) (l - 4) st (v.bStageK item))

def stageB (v : Variant) (n4Start st item l : Nat) : Int :=
  s.stageBG (valB w) v n4Start st item l

/-- The values of every K step for the work group at (tile_m_start, n4_start). -/
def stage (v : Variant) (tileMStart n4Start : Nat) : Stage :=
  fun st => (s.stageA inp v tileMStart st, s.stageB w v n4Start st)

end Shape

/-- K-axis no-wrap (G:147-148, G:444, G:454): under the host checks, in_channels + 3, C4,
TAPS, K4, 4 * K4 + WG_TILE_K (the sum of G:454 before its subtraction) and num_k_steps all fit
uint32. Follows from F:227 (`packed_bound`) and K4 <= packed_k4 (`kSteps_eq`); `Shape.Ok`
alone does not suffice (`Shape.mk 65536 65536 4 1 1 8 65536 65536 1 1 0 0 1 1` has
TAPS = 2^32). -/
theorem kAxis_no_wrap (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok)
    (hv' : VOk v s) :
    s.cin + 3 ≤ U32max ∧ s.c4n ≤ U32max ∧ s.taps ≤ U32max ∧ s.k4 ≤ U32max ∧
    4 * s.k4 + v.tileK ≤ U32max ∧ numKSteps v s ≤ U32max := by
  have hb := packed_bound v s hs hv'
  have hn := n4_pos s hs
  have hp : packedK4 v s * 16 ≤ packedK4 v s * s.n4 * 16 :=
    Nat.mul_le_mul_right 16 (Nat.le_mul_of_pos_right _ (by omega))
  have hk := (kSteps_eq v hv s).2
  have hc := s.c4n_pos hs
  have ht : 0 < s.taps := Nat.mul_pos (by have := hs.kh_pos; omega) (by have := hs.kw_pos; omega)
  have h1 : s.taps ≤ s.k4 := by unfold Shape.k4; exact Nat.le_mul_of_pos_right _ hc
  have h2 : s.c4n ≤ s.k4 := by unfold Shape.k4; exact Nat.le_mul_of_pos_left _ ht
  obtain ⟨-, -, hT, -⟩ := variants_tile v hv
  unfold Shape.c4n at hc h2 ⊢
  unfold numKSteps U32max
  unfold I32max at hb
  rcases hT with h | h <;> rw [h] <;> omega

/-- **One work group of conv2d_wmma computes conv2d** (exact arithmetic).

For each of the three variants, every shape the host accepts (`Shape.Ok`, `VOk`), every tile
start (tile_m_start, n4_start) and every initial shared memory `sh0`: run main() of
`conv2d_wmma.glsl` from the accumulator init to drain's first barrier with num_k_steps =
`numKSteps v s` (G:454-492; `Variant.mainK`), with store_ab writing at K step st the gathered
A values `shaderA` and the packed-weight B values `shaderB` (`Shape.stage`); then drain's
coopMatStores (G:396-407). For every pool row cr, texel lc4 and lane q whose output element is
stored (m = tile_m_start + drainRow cr < M, channel 4 * (n4_start + lc4) + q < C_out, the guard
of G:422 with C_out <= 4 * N4), the fp32 value drain reads at G:428 (before the bias) is
conv2d at (m, channel).

Modelling assumptions (see the file header):
1. Program order: the work group executes as the sequential order of `mainK` (all
   invocations' store_ab, then all subgroups' mma_step, per K step) followed by the pool stores;
   justified by the barriers: `races` (Races.lean) shows conflicting accesses lie in
   different barrier intervals and all invocations execute the same barriers; that this
   yields the sequential order assumes the Vulkan memory model's DRF-SC guarantee and
   workgroup-scope ordering of `sh` by barrier() with memoryBarrierShared().
2. coopMatLoad / coopMatStore with gl_CooperativeMatrixLayoutRowMajor access element (r, c) at
   (offset + r * stride) * (elements per uvec4) + c of `sh` (GL_KHR_cooperative_matrix).
3. coopMatMulAdd is exact: D = C + A * B over Int (numerics and fp32 rounding are item 4);
   the accumulators start at exactly 0 (G:456-465).
4. pack_f16x8 / uintBitsToFloat lane order: fp16 lane l of a uvec4 is element 8 * i + l, fp32
   lane q is element 4 * i + q (item 2), and the mask words of store_ab zero exactly the lanes
   `shaderA` gives as `none` (`Gather.lean` header).
5. The values of the input texture and of the packed weight buffer are `inp` and the pack
   shader's output (`Weights.lean`).
6. The shader's 32-bit `uint` / `int` arithmetic equals the natural-number arithmetic of the
   model, i.e. nothing wraps. Proven bounds cover only part of it: `pos_range` / `aPos_range`
   (C3, under `Shape.Ok`, for pixels m < M and live taps) for the gather positions;
   `weight_reads_inBounds` (D3, under `Shape.Ok` and `VOk`) for the fetch_w index;
   `src_inBounds` (D1, same) for the pack shader; `kAxis_no_wrap` (under `Shape.Ok` and
   `VOk`, i.e. this theorem's hypotheses) for in_channels + 3, C4, TAPS, K4,
   4 * K4 + WG_TILE_K and num_k_steps (G:147-148, G:444, G:454); and `Wmma.no_wrap` (F5,
   under `Shape.Ok`, `VOk` and `InGrid`) for tile_m, its start, m, n4 and the global size.
   `Shape.Ok` alone does not exclude wrap: `Shape.mk 65536 65536 4 1 1 8 65536 65536 1 1 0 0
   1 1` satisfies it with TAPS = 2^32 (`VOk` rules it out). This theorem quantifies over
   arbitrary natural tile starts; it describes a shader execution only for tile starts the dispatch produces
   (tile_m_start = WG_TILE_M * tile_m, n4_start = WG_TILE_N * gl_WorkGroupID.x / 4, G:452-453)
   and when the no-wrap conditions above hold for them. `Wmma.no_wrap` supplies the
   output-stage bounds (tile_m, its start, m, n4, the global size) for work-group ids in the
   grid (`InGrid`); the correspondence of any arithmetic outside the bounds listed above
   still rests on this assumption. -/
theorem wg_conv (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok) (hv' : VOk v s)
    (inp : Int → Int → Nat → Int) (w : Nat → Nat → Nat → Int) (tileMStart n4Start : Nat)
    (sh0 : Mem) (cr lc4 q : Nat) (hcr : cr < v.tileM) (hlc : lc4 < v.tileN / 4) (hq : q < 4)
    (hm : tileMStart + v.drainRow cr < s.M) (hn : 4 * (n4Start + lc4) + q < s.cout) :
    v.poolRead (v.mainK (s.stage inp w v tileMStart n4Start) (numKSteps v s) sh0) cr lc4 q =
      s.conv inp w (tileMStart + v.drainRow cr) (4 * (n4Start + lc4) + q) := by
  have hL := loadAddrs v hv
  have hA := storeAddrsA v hv
  have hB := storeAddrsB v hv
  have hc := counts v hv
  obtain ⟨h1, h2, h3, h4, h5, h6, -, hrow, hcol⟩ := (poolAddrs v hv).2 cr hcr lc4 hlc q hq
  have hlr : v.drainRow cr < v.tileM := (drainRowsCorrect v hv).2.1 cr hcr
  have hcol' : 4 * lc4 + q < v.tileN := by omega
  have hnk : 1 ≤ numKSteps v s := by
    obtain ⟨he, hle⟩ := kSteps_eq v hv s
    have := k4_pos s hs
    rcases Nat.eq_zero_or_pos (numKSteps v s) with h | h
    · rw [h, Nat.zero_mul] at he; omega
    · exact h
  rw [v.poolRead_eq (poolAddrs v hv) _ cr lc4 q hcr hlc hq,
    v.mainK_acc hL hA hB hc _ _ _ hnk _ _ _ _ _ _ ⟨h1, h2, h3, h4, h5, h6⟩,
    ← s.end_to_end inp w v hv hs hv' tileMStart (v.drainRow cr) (n4Start + lc4) q hm hn]
  apply sumTo_congr; intro st _
  unfold Variant.stepSum
  rw [hrow, hcol]
  apply sumTo_congr; intro t ht
  congr 1
  · obtain ⟨-, -, e1, e2⟩ := hA.1 0 (by decide) _ hlr t ht
    unfold Variant.tileA Shape.stage Shape.stageA Shape.stageAG
    simp only [e1, e2]
    rw [show 8 * (t / 8) + t % 8 = t by omega]
  · obtain ⟨-, -, e1, e2⟩ := hB.1 0 (by decide) t ht _ hcol'
    unfold Variant.tileB Shape.stage Shape.stageB Shape.stageBG
    simp only [e1, e2]
    split
    · rw [show 2 * ((4 * lc4 + q) / 8) = lc4 by omega, show (4 * lc4 + q) % 8 = q by omega]
    · rw [show n4Start + 2 * ((4 * lc4 + q) / 8) + 1 = n4Start + lc4 by omega,
        show (4 * lc4 + q) % 8 - 4 = q by omega]

end Wmma

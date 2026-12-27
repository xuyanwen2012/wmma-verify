/-
Scope items A1-A3, B1-B2 and F1 of docs/SCOPE-item1-index.md: the constant index maps of
`conv2d_wmma.glsl`. All goals are closed by evaluation (`decide`) for each of the three
variants; nothing here depends on the runtime shape.

coopMatLoad / coopMatStore are modelled only by the set of array elements they touch:
element (r, c) of a row-major matrix loaded at `off` with stride `s` (both in array elements,
here uvec4) is element `off + r * s + c` of `sh`, where `c` counts uvec4 along the row.
-/
import WmmaVerify.Variant

namespace Wmma
namespace Variant

variable (v : Variant)

/-- A1: the geometry the shader's integer divisions rely on (G:126-144, G:49-50). -/
def WellFormed : Prop :=
  0 < v.mmaM ∧ 0 < v.mmaN ∧ 0 < v.mmaK ∧ 0 < v.sgX ∧ 0 < v.sgY ∧ 0 < v.sgSize ∧
  v.tileM % v.sgY = 0 ∧ v.tileN % v.sgX = 0 ∧
  v.sgTileM % v.mmaM = 0 ∧ v.sgTileN % v.mmaN = 0 ∧ 0 < v.mmasPerSgM ∧ 0 < v.mmasPerSgN ∧
  v.tileK % v.mmaK = 0 ∧ v.tileK % 8 = 0 ∧ v.tileN % 8 = 0 ∧
  v.mmaK % 8 = 0 ∧ v.mmaN % 8 = 0 ∧ v.tileN % 4 = 0 ∧
  (v.fragLayout = true → v.mmaK = 16 ∧ v.mmaN = 16)

instance : Decidable v.WellFormed := by unfold WellFormed; infer_instance

/-- Logical row of accumulator block `i` of subgroup row `sy`, element row `r` (G:359). -/
def accRow (sy i r : Nat) : Nat := v.mmaM * (v.mmasPerSgM * sy + i) + r
/-- Logical column of accumulator block `j` of subgroup column `sx`, element column `c` (G:369, G:399). -/
def accCol (sx j c : Nat) : Nat := v.mmaN * (v.mmasPerSgN * sx + j) + c

/-- First row of A fragment `i` of subgroup row `sy` (G:359). -/
def aFragRow (sy i : Nat) : Nat := v.mmaM * (v.mmasPerSgM * sy + i)
/-- uvec4 column of the start of MMA K step `kk` within the A tile (G:355, G:363). -/
def kStepC0 (kk : Nat) : Nat := v.mmaK * kk / fp16PerVec4
/-- uvec4 column of B fragment `j` of subgroup column `sx` (G:369). -/
def bFragCol (sx j : Nat) : Nat := v.mmaN * (v.mmasPerSgN * sx + j) / fp16PerVec4
/-- `c_off` of coopMatStore, in fp32 elements (G:398-399). -/
def cOff (g sy sx j : Nat) : Nat :=
  (g * v.sgY + sy) * v.mmaM * v.tileN + v.mmaN * (v.mmasPerSgN * sx + j)

/-- Pool row that coopMatStore gives block `g` of subgroup row `sy`, element row `r` (G:398). -/
def poolRow (g sy r : Nat) : Nat := (g * v.sgY + sy) * v.mmaM + r

/-- The row map of drain(), G:414-419: pool row `cr` -> logical tile row. -/
def drainRow (cr : Nat) : Nat :=
  (cr % v.bandRows / v.mmaM) * v.sgTileM + (cr / v.bandRows) * v.mmaM + cr % v.bandRows % v.mmaM

/-- Inverse of `aShIdx` on the A tile, used to show the stores never collide. -/
def aShDecode (idx : Nat) : Nat × Nat :=
  if v.fragLayout then
    let blk := idx / fragRowVec4
    (blk % v.tileM, (blk / v.tileM) * fragRowVec4 + idx % fragRowVec4)
  else (idx / v.aStride, idx % v.aStride)

def bShDecode (idx : Nat) : Nat × Nat :=
  if v.fragLayout then
    let blk := idx / fragRowVec4
    (blk % v.tileK, (blk / v.tileK) * fragRowVec4 + idx % fragRowVec4)
  else (idx / v.bStride, idx % v.bStride)

/-- A2: the shader's pool is exactly the size the host checks against the device limit. -/
def PoolMatchesHost : Prop := 16 * v.poolSize = v.hostSharedBytes

/-- A3a: A and B staging addresses stay inside their slice and are injective on the tile. -/
def StagingAddrs : Prop :=
  (∀ m, m < v.tileM → ∀ c, c < v.aCols →
      v.aShIdx m c < v.ashSlice ∧ v.aShDecode (v.aShIdx m c) = (m, c)) ∧
  (∀ k, k < v.tileK → ∀ c, c < v.bCols →
      v.bShIdx k c < v.bshSlice ∧ v.bShDecode (v.bShIdx k c) = (k, c)) ∧
  v.bshBase + 2 * v.bshSlice ≤ v.poolSize

/-- A3b: each coopMatLoad of A (G:358-366) touches exactly the A elements of its fragment:
rows `row .. row + MMA_M - 1`, uvec4 columns `k_start/8 .. k_start/8 + MMA_K/8 - 1`. -/
def ALoadFootprint : Prop :=
  ∀ sy, sy < v.sgY → ∀ i, i < v.mmasPerSgM → ∀ kk, kk < v.tileK / v.mmaK →
  ∀ r, r < v.mmaM → ∀ c, c < v.mmaK / 8 →
    v.aShIdx (v.aFragRow sy i) (v.kStepC0 kk) + r * v.aStride + c =
      v.aShIdx (v.aFragRow sy i + r) (v.kStepC0 kk + c) ∧
    v.aFragRow sy i + r < v.tileM ∧ v.kStepC0 kk + c < v.aCols

/-- A3c: each coopMatLoad of B (G:367-375) touches exactly the B elements of its fragment. -/
def BLoadFootprint : Prop :=
  ∀ sx, sx < v.sgX → ∀ j, j < v.mmasPerSgN → ∀ kk, kk < v.tileK / v.mmaK →
  ∀ r, r < v.mmaK → ∀ c, c < v.mmaN / 8 →
    v.bShIdx (v.mmaK * kk) (v.bFragCol sx j) + r * v.bStride + c =
      v.bShIdx (v.mmaK * kk + r) (v.bFragCol sx j + c) ∧
    v.mmaK * kk + r < v.tileK ∧ v.bFragCol sx j + c < v.bCols

/-- A3d: each coopMatStore of an accumulator (G:396-407) writes pool row `poolRow g sy r`,
uvec4 columns `accCol sx j 0 / 4 ..`, inside the result tile; drain's read (G:423-428) of
pool row `cr`, texel `lc4` is element `cr * C_ROW_VEC4 + lc4`. -/
def CStoreFootprint : Prop :=
  (∀ g, g < v.mmasPerSgM → ∀ sy, sy < v.sgY → ∀ sx, sx < v.sgX → ∀ j, j < v.mmasPerSgN →
   ∀ r, r < v.mmaM → ∀ c, c < v.mmaN / 4 →
    v.cOff g sy sx j % 4 = 0 ∧
    v.cOff g sy sx j / 4 + r * v.cRowVec4 + c = v.poolRow g sy r * v.cRowVec4 + v.accCol sx j 0 / 4 + c ∧
    v.poolRow g sy r < v.tileM ∧ v.accCol sx j 0 / 4 + c < v.cRowVec4) ∧
  (∀ cr, cr < v.tileM → ∀ lc4, lc4 < v.tileN / 4 →
    (cr * v.tileN + lc4 * 4) / 4 = cr * v.cRowVec4 + lc4) ∧
  v.poolC ≤ v.poolSize

/-- B1: A staging (G:232-238) maps the live (pass, invocation) pairs one-to-one onto the
A tile, and the passes cover every item. -/
def AStagingBijective : Prop :=
  v.aItems ≤ v.aPasses * v.wgSize ∧
  (∀ item, item < v.aItems →
    item % v.tileM < v.tileM ∧ item / v.tileM < v.aCols ∧
    (item / v.tileM) * v.tileM + item % v.tileM = item) ∧
  (∀ m, m < v.tileM → ∀ c, c < v.aCols →
    c * v.tileM + m < v.aItems ∧ (c * v.tileM + m) % v.tileM = m ∧ (c * v.tileM + m) / v.tileM = c)

def bStageK (item : Nat) : Nat := (item / 4 / v.bCols) * 4 + item % 4
def bStageCol (item : Nat) : Nat := item / 4 % v.bCols
def bStageItem (k c : Nat) : Nat := ((k / 4) * v.bCols + c) * 4 + k % 4

/-- B2: B staging (G:243-249) maps the live items one-to-one onto the B tile. -/
def BStagingBijective : Prop :=
  v.bItems ≤ v.bPasses * v.wgSize ∧
  (∀ item, item < v.bItems →
    v.bStageK item < v.tileK ∧ v.bStageCol item < v.bCols ∧
    v.bStageItem (v.bStageK item) (v.bStageCol item) = item) ∧
  (∀ k, k < v.tileK → ∀ c, c < v.bCols →
    v.bStageItem k c < v.bItems ∧
    v.bStageK (v.bStageItem k c) = k ∧ v.bStageCol (v.bStageItem k c) = c)

/-- F1: drain's row map undoes the pool layout of coopMatStore, so pool row
`poolRow g sy r` is written to logical row `accRow sy g r`, and it is a permutation of the tile rows. -/
def DrainRowsCorrect : Prop :=
  (∀ g, g < v.mmasPerSgM → ∀ sy, sy < v.sgY → ∀ r, r < v.mmaM →
    v.drainRow (v.poolRow g sy r) = v.accRow sy g r) ∧
  (∀ cr, cr < v.tileM → v.drainRow cr < v.tileM) ∧
  (∀ a, a < v.tileM → ∀ b, b < v.tileM → v.drainRow a = v.drainRow b → a = b)

/-- F0: the accumulator blocks of all subgroups tile the work-group tile exactly once. -/
def AccTiling : Prop :=
  (∀ row, row < v.tileM →
    row / v.sgTileM < v.sgY ∧ row % v.sgTileM / v.mmaM < v.mmasPerSgM ∧
    v.accRow (row / v.sgTileM) (row % v.sgTileM / v.mmaM) (row % v.mmaM) = row) ∧
  (∀ sy, sy < v.sgY → ∀ i, i < v.mmasPerSgM → ∀ r, r < v.mmaM →
    v.accRow sy i r < v.tileM ∧ v.accRow sy i r / v.sgTileM = sy ∧
    v.accRow sy i r % v.sgTileM / v.mmaM = i ∧ v.accRow sy i r % v.mmaM = r) ∧
  (∀ col, col < v.tileN →
    col / v.sgTileN < v.sgX ∧ col % v.sgTileN / v.mmaN < v.mmasPerSgN ∧
    v.accCol (col / v.sgTileN) (col % v.sgTileN / v.mmaN) (col % v.mmaN) = col) ∧
  (∀ sx, sx < v.sgX → ∀ j, j < v.mmasPerSgN → ∀ c, c < v.mmaN →
    v.accCol sx j c < v.tileN ∧ v.accCol sx j c / v.sgTileN = sx ∧
    v.accCol sx j c % v.sgTileN / v.mmaN = j ∧ v.accCol sx j c % v.mmaN = c)

end Variant

/-! Each property, checked for all three variants by evaluation in the kernel. -/

set_option maxRecDepth 100000
set_option synthInstance.maxSize 4096
set_option synthInstance.maxHeartbeats 1000000

theorem wellFormed : ∀ v ∈ variants, v.WellFormed := by decide +kernel

theorem poolMatchesHost : ∀ v ∈ variants, v.PoolMatchesHost := by
  unfold Variant.PoolMatchesHost; decide +kernel

theorem stagingAddrs : ∀ v ∈ variants, v.StagingAddrs := by
  unfold Variant.StagingAddrs; decide +kernel

theorem aLoadFootprint : ∀ v ∈ variants, v.ALoadFootprint := by
  unfold Variant.ALoadFootprint; decide +kernel

theorem bLoadFootprint : ∀ v ∈ variants, v.BLoadFootprint := by
  unfold Variant.BLoadFootprint; decide +kernel

theorem cStoreFootprint : ∀ v ∈ variants, v.CStoreFootprint := by
  unfold Variant.CStoreFootprint; decide +kernel

theorem aStagingBijective : ∀ v ∈ variants, v.AStagingBijective := by
  unfold Variant.AStagingBijective; decide +kernel

theorem bStagingBijective : ∀ v ∈ variants, v.BStagingBijective := by
  unfold Variant.BStagingBijective; decide +kernel

theorem drainRowsCorrect : ∀ v ∈ variants, v.DrainRowsCorrect := by
  unfold Variant.DrainRowsCorrect; decide +kernel

theorem accTiling : ∀ v ∈ variants, v.AccTiling := by
  unfold Variant.AccTiling; decide +kernel

end Wmma

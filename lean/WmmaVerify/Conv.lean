/-
Scope item E1 and the end-to-end statement of docs/SCOPE-item1-index.md.

Values: `inp x y c` is the input tensor, `w n c tap` the weight (tap = ty * K_w + tx), both
over `Int` as a stand-in for exact arithmetic (the argument is pure reindexing and works in
any commutative ring; numerics are item 4).
-/
import WmmaVerify.Weights
import WmmaVerify.Sum

namespace Wmma
namespace Shape

variable (s : Shape) (inp : Int → Int → Nat → Int) (w : Nat → Nat → Nat → Int)

def valA : Option (Int × Int × Nat) → Int
  | none => 0
  | some (x, y, c) => inp x y c

def valB : Option (Nat × Nat × Nat) → Int
  | none => 0
  | some (n, c, tap) => w n c tap

/-- conv2d, batch 1, groups 1, zero padding, textbook form: output pixel m (row-major),
output channel n. -/
def conv (m n : Nat) : Int :=
  sumTo s.kh fun ty => sumTo s.kw fun tx => sumTo s.cin fun c =>
    (let ix : Int := (m % s.wout : Nat) * (s.sw : Int) - s.pw + (tx : Int) * s.dw
     let iy : Int := (m / s.wout : Nat) * (s.sh : Int) - s.ph + (ty : Int) * s.dh
     if 0 ≤ ix ∧ ix < s.inW ∧ 0 ≤ iy ∧ iy < s.inH then inp ix iy c else 0) * w n c (ty * s.kw + tx)

/-- One GEMM term at k = tap * C4 * 4 + c, tap = ty * K_w + tx, is the conv2d term. -/
theorem term_eq (hs : s.Ok) (m n ty tx c : Nat) (hty : ty < s.kh) (htx : tx < s.kw)
    (hc : c < s.cin) :
    valA inp (s.specA m ((ty * s.kw + tx) * s.c4n * 4 + c)) *
      valB w (s.specB ((ty * s.kw + tx) * s.c4n * 4 + c) n) =
    (let ix : Int := (m % s.wout : Nat) * (s.sw : Int) - s.pw + (tx : Int) * s.dw
     let iy : Int := (m / s.wout : Nat) * (s.sh : Int) - s.ph + (ty : Int) * s.dh
     if 0 ≤ ix ∧ ix < s.inW ∧ 0 ≤ iy ∧ iy < s.inH then inp ix iy c else 0) *
      (if n < s.cout then w n c (ty * s.kw + tx) else 0) := by
  have hC := s.c4n_pos hs
  have hcC : c / 4 < s.c4n := by unfold c4n; omega
  generalize hT : ty * s.kw + tx = tap
  have h1 : ((tap * s.c4n * 4 + c) / 4) = tap * s.c4n + c / 4 := by omega
  have h2 : (tap * s.c4n * 4 + c) % 4 = c % 4 := by omega
  have h3 : (tap * s.c4n + c / 4) / s.c4n = tap := by
    rw [Nat.add_comm, Nat.add_mul_div_right _ _ hC, Nat.div_eq_of_lt hcC, Nat.zero_add]
  have h4 : (tap * s.c4n + c / 4) % s.c4n = c / 4 := by
    rw [Nat.add_comm, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt hcC]
  have h5 : 4 * (c / 4) + c % 4 = c := by omega
  have hkw : 0 < s.kw := by omega
  have h6 : tap % s.kw = tx := by
    rw [← hT, Nat.add_comm, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt htx]
  have h7 : tap / s.kw = ty := by
    rw [← hT, Nat.add_comm, Nat.add_mul_div_right _ _ hkw, Nat.div_eq_of_lt htx, Nat.zero_add]
  have h8 : tap < s.kh * s.kw := by
    rw [← hT]
    have := Nat.mul_le_mul_right s.kw (show ty + 1 ≤ s.kh by omega)
    rw [Nat.succ_mul] at this; omega
  unfold specA specB
  simp only [h1, h2, h3, h4, h5, h6, h7, h8, hc, true_and, and_true]
  by_cases hn : n < s.cout
  · simp only [hn, ite_true]
    split <;> rfl
  · simp only [hn, ite_false, Int.mul_zero]
    exact Int.mul_zero _

/-- E1: the GEMM sum over the padded K axis (any number of packed rows P >= K4, which the
shader's K loop covers exactly, `kSteps_eq`) equals the conv2d sum. -/
theorem gemm_eq_conv (hs : s.Ok) (m n P : Nat) (hn : n < s.cout) (hP : s.k4 ≤ P) :
    sumTo (4 * P) (fun k => valA inp (s.specA m k) * valB w (s.specB k n)) =
      s.conv inp w m n := by
  have hC := s.c4n_pos hs
  -- k >= 4 * K4: past the last tap, B is 0
  have htail := sumTo_tail_zero (s.k4 * 4) (4 * P)
    (fun k => valA inp (s.specA m k) * valB w (s.specB k n)) (by omega) (by
      intro k hk1 _
      have : s.taps ≤ k / 4 / s.c4n := by
        rw [Nat.le_div_iff_mul_le hC]; unfold k4 at hk1; omega
      unfold specB taps at *
      simp only [show ¬ k / 4 / s.c4n < s.kh * s.kw by omega, and_false, ite_false]
      unfold valB; exact Int.mul_zero _)
  rw [htail]
  -- k = k4 * 4 + j, k4 = tap * C4 + c4, tap = ty * K_w + tx
  rw [sumTo_mul]
  unfold k4 taps
  rw [sumTo_mul, sumTo_mul]
  unfold conv
  apply sumTo_congr; intro ty hty
  apply sumTo_congr; intro tx htx
  -- the channel sum: c = c4 * 4 + j, zero for c >= C_in
  have hfold := sumTo_mul s.c4n 4
    (fun c => valA inp (s.specA m ((ty * s.kw + tx) * s.c4n * 4 + c)) *
      valB w (s.specB ((ty * s.kw + tx) * s.c4n * 4 + c) n))
  have hre : ∀ c4 j, ((ty * s.kw + tx) * s.c4n + c4) * 4 + j =
      (ty * s.kw + tx) * s.c4n * 4 + (c4 * 4 + j) := by intro c4 j; rw [Nat.add_mul]; omega
  simp only [hre]
  rw [← hfold, sumTo_tail_zero s.cin (s.c4n * 4) _ (by unfold c4n; omega)]
  · apply sumTo_congr; intro c hc
    rw [s.term_eq inp w hs m n ty tx c hty htx hc]
    simp only [hn, ite_true]
  · intro c hc1 hc2
    have hcC : c / 4 < s.c4n := by omega
    have : ¬ 4 * (((ty * s.kw + tx) * s.c4n * 4 + c) / 4 % s.c4n) +
        ((ty * s.kw + tx) * s.c4n * 4 + c) % 4 < s.cin := by
      have h1 : ((ty * s.kw + tx) * s.c4n * 4 + c) / 4 = (ty * s.kw + tx) * s.c4n + c / 4 := by
        omega
      have h4 : ((ty * s.kw + tx) * s.c4n + c / 4) % s.c4n = c / 4 := by
        rw [Nat.add_comm, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt hcC]
      rw [h1, h4]
      omega
    unfold specB
    simp only [this, false_and, and_false, ite_false]
    unfold valB; exact Int.mul_zero _

/-! ### End to end -/

/-- What the shader stages as A[row of tile row aM][kk] at K step `st` (G:296-314): the
TAP_UNIFORM or the general gather, by variant. Column kk is fp16 kk % 8 of item column kk / 8. -/
def shaderA (v : Variant) (tileMStart aM st kk : Nat) : Option (Int × Int × Nat) :=
  if v.tapUniform then s.loadAU (s.aPos tileMStart aM) (st * v.tileK) (kk / 8) (kk % 8)
  else s.loadA (s.aPos tileMStart aM) (st * v.tileK) (kk / 8) (kk % 8)

/-- What the shader stages as B[kk][lane j of texel n4] at K step `st` (G:318-328): lane j
of the packed element fetch_w reads, as the pack shader wrote it. -/
def shaderB (v : Variant) (n4 j st kk : Nat) : Option (Nat × Nat × Nat) :=
  s.packLane (min n4 (s.n4 - 1)) ((st * v.tileK + kk) / 4) ((st * v.tileK + kk) % 4) j

/-- The element fetch_w reads at every (st, kk) of the K loop was written by an in-range pack
invocation (D1-D3), so `shaderB` is what the buffer holds there. -/
theorem shaderB_written (v : Variant) (hv : v ∈ variants) (hs : s.Ok) (n4 st kk : Nat)
    (hst : st < numKSteps v s) (hkk : kk < v.tileK) :
    min n4 (s.n4 - 1) < s.n4 ∧ (st * v.tileK + kk) / 4 < packedK4 v s ∧
    s.packIdx (min n4 (s.n4 - 1)) ((st * v.tileK + kk) / 4) ((st * v.tileK + kk) % 4) =
      fetchWIdx (st * v.tileK + kk) n4 s.n4 := by
  have hN := n4_pos s hs
  obtain ⟨hks, -⟩ := kSteps_eq v hv s
  refine ⟨by omega, ?_, (s.fetchW_reads _ n4 0).1⟩
  have := Nat.mul_le_mul_right v.tileK (show st + 1 ≤ numKSteps v s by omega)
  rw [Nat.succ_mul] at this
  omega

/-- End to end (exact arithmetic): for every output element the shader stores
(pixel m = tileMStart + aM < M, channel 4 * n4 + j < C_out), the sum over the K loop of
(staged A) * (staged B), which the coopmat MMAs accumulate in fp32, is the conv2d value.
Composes C1/C2 (gather), D2 (weights), D3 (K extent) and E1 (reindexing). -/
theorem end_to_end (v : Variant) (hv : v ∈ variants) (hs : s.Ok) (hv' : VOk v s)
    (tileMStart aM n4 j : Nat) (hm : tileMStart + aM < s.M) (hn : 4 * n4 + j < s.cout) :
    sumTo (numKSteps v s) (fun st => sumTo v.tileK (fun kk =>
        valA inp (s.shaderA v tileMStart aM st kk) * valB w (s.shaderB v n4 j st kk))) =
      s.conv inp w (tileMStart + aM) (4 * n4 + j) := by
  obtain ⟨-, -, hT, -⟩ := variants_tile v hv
  obtain ⟨hks, hkP⟩ := kSteps_eq v hv s
  have hmin : min n4 (s.n4 - 1) = n4 := by unfold Shape.n4; omega
  have hclamp : min (tileMStart + aM) (s.M - 1) = tileMStart + aM := by omega
  rw [← s.gemm_eq_conv inp w hs (tileMStart + aM) (4 * n4 + j) (packedK4 v s) hn hkP, ← hks,
    sumTo_mul]
  apply sumTo_congr; intro st _
  apply sumTo_congr; intro kk hkk
  have hk8 : st * v.tileK + 8 * (kk / 8) + kk % 8 = st * v.tileK + kk := by omega
  congr 1
  · unfold shaderA
    split
    · rename_i hu
      have hC := hv'.tapUniform hu
      have h8 : v.tileK % 8 = 0 := by rcases hT with h | h <;> rw [h]
      have ha : kk / 8 < v.tileK / 8 := by rcases hT with h | h <;> rw [h] at hkk ⊢ <;> omega
      rw [s.gather_tapUniform hs v.tileK tileMStart aM (st * v.tileK) (kk / 8) (kk % 8) h8 hC
        (Nat.mul_mod_left _ _) ha (Nat.mod_lt _ (by decide)), hclamp, hk8]
    · have h4 : st * v.tileK % 4 = 0 := by rcases hT with h | h <;> rw [h] <;> omega
      rw [s.gather_general hs tileMStart aM (st * v.tileK) (kk / 8) (kk % 8) h4, hclamp, hk8]
  · unfold shaderB
    rw [(s.fetchW_reads (st * v.tileK + kk) n4 j).2, hmin]

end Shape
end Wmma

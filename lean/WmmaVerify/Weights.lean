/-
Scope items D1-D2 of docs/SCOPE-item1-index.md: the weight prepack (pack_conv2d_wmma_weight,
P:line) and what fetch_w (G:276-279) reads from it.

Model of a weight value: `some (n, c, tap)` is element W[n][c][tap] of the serialized
[C_out, C_in, K_h, K_w] weight (tap = ty * K_w + tx), `none` is 0.
-/
import WmmaVerify.Dispatch

namespace Wmma
namespace Shape

variable (s : Shape)

/-- B[k][n] in the GEMM view of conv2d (G:14-28): W[n][c][tap] with k / 4 = tap * C4 + c4,
c = 4 * c4 + k % 4; 0 for channels >= C_in, n >= C_out and taps >= K_h * K_w. -/
def specB (k n : Nat) : Option (Nat × Nat × Nat) :=
  let tap := k / 4 / s.c4n
  let c := 4 * (k / 4 % s.c4n) + k % 4
  if n < s.cout ∧ c < s.cin ∧ tap < s.kh * s.kw then some (n, c, tap) else none

/-- load_weight, P:47-52. -/
def loadWeight (n ci tap : Nat) : Option (Nat × Nat × Nat) :=
  if n ≥ s.cout ∨ ci ≥ s.cin ∨ tap ≥ s.kh * s.kw then none else some (n, ci, tap)

/-- The serialized source index load_weight reads, P:51. -/
def srcIdx (n ci tap : Nat) : Nat := (n * s.cin + ci) * s.kh * s.kw + tap

/-- Element of `t_weight_packed` that pack invocation (n4, k4), iteration dk writes (P:70). -/
def packIdx (n4 k4 dk : Nat) : Nat := (k4 * s.n4 + n4) * 4 + dk

/-- Lane j of what that invocation writes (P:65-74). -/
def packLane (n4 k4 dk j : Nat) : Option (Nat × Nat × Nat) :=
  let tap := k4 / s.c4n
  let c4 := k4 - tap * s.c4n
  s.loadWeight (n4 * 4 + j) (c4 * 4 + dk) tap

/-- P:48 for lane 0 of a pack invocation that does not return (P:61-63): n = 4 * n4 < C_out,
and at dk = 0 also ci = 4 * c4 < C_in (c4 = k4 - tap * C4 < C4). So the guard's
`n >= C_OUT` is false for lane 0 and `ci >= C_IN` is false at dk = 0: the corresponding
branch sides of the shipped pack module are dead (item 7 coverage). -/
theorem pack_guard_dead (n4 c4 : Nat) (hn : n4 < s.n4) (hc : c4 < s.c4n) :
    n4 * 4 < s.cout ∧ c4 * 4 < s.cin := by
  unfold Shape.n4 at hn; unfold Shape.c4n at hc; omega

/-- D1 (onto): the pack invocations that do not return (P:61-63: n4 < N4, k4 < packed_k4)
write every element of the packed buffer (packed_k4 * N4 * 4 f16vec4). -/
theorem pack_onto (hs : s.Ok) (P e : Nat) (he : e < P * s.n4 * 4) :
    ∃ n4 k4 dk, n4 < s.n4 ∧ k4 < P ∧ dk < 4 ∧ s.packIdx n4 k4 dk = e := by
  have hN : 0 < s.n4 := n4_pos s hs
  refine ⟨e / 4 % s.n4, e / 4 / s.n4, e % 4, Nat.mod_lt _ hN, ?_, Nat.mod_lt _ (by decide), ?_⟩
  · rw [Nat.div_lt_iff_lt_mul hN]; rw [Nat.mul_comm P] at he
    have : e / 4 < s.n4 * P := by omega
    rw [Nat.mul_comm]; exact this
  · unfold packIdx
    have := Nat.div_add_mod (e / 4) s.n4
    rw [Nat.mul_comm] at this
    omega

/-- D1 (once): no element is written twice. -/
theorem pack_inj (n4 k4 dk n4' k4' dk' : Nat) (hn : n4 < s.n4) (hn' : n4' < s.n4)
    (hd : dk < 4) (hd' : dk' < 4) (h : s.packIdx n4 k4 dk = s.packIdx n4' k4' dk') :
    n4 = n4' ∧ k4 = k4' ∧ dk = dk' := by
  unfold packIdx at h
  have e1 : k4 * s.n4 + n4 = k4' * s.n4 + n4' := by omega
  have hN : 0 < s.n4 := by omega
  have a : (k4 * s.n4 + n4) / s.n4 = k4 := by
    rw [Nat.add_comm, Nat.add_mul_div_right _ _ hN, Nat.div_eq_of_lt hn, Nat.zero_add]
  have b : (k4' * s.n4 + n4') / s.n4 = k4' := by
    rw [Nat.add_comm, Nat.add_mul_div_right _ _ hN, Nat.div_eq_of_lt hn', Nat.zero_add]
  rw [e1] at a
  have : k4 = k4' := by omega
  subst this
  omega

/-- D1 (sources): load_weight reads only inside the serialized weight, and its int32 index
arithmetic (P:51) does not overflow under the host's F:227 bound. -/
theorem src_inBounds (v : Variant) (hv : v ∈ variants) (hs : s.Ok) (hv' : VOk v s)
    (n ci tap : Nat) (hn : n < s.cout) (hc : ci < s.cin) (ht : tap < s.kh * s.kw) :
    s.srcIdx n ci tap < s.cout * s.cin * s.kh * s.kw ∧
    s.cout * s.cin * s.kh * s.kw ≤ I32max := by
  have hb := packed_bound v s hs hv'
  have hk := (kSteps_eq v hv s).2
  constructor
  · unfold srcIdx
    have h1 : n * s.cin + ci + 1 ≤ s.cout * s.cin := by
      have := Nat.mul_le_mul_right s.cin (show n + 1 ≤ s.cout by omega)
      rw [Nat.succ_mul] at this; omega
    have h2 := Nat.mul_le_mul_right (s.kh * s.kw) h1
    rw [Nat.succ_mul] at h2
    simp only [Nat.mul_assoc] at h2 ⊢
    omega
  · -- cout <= 4 N4, cin <= 4 C4, taps * C4 = K4 <= packed_k4
    have hco : s.cout ≤ 4 * s.n4 := by unfold n4; omega
    have hci : s.cin ≤ 4 * s.c4n := by unfold c4n; omega
    have e : s.cout * s.cin * s.kh * s.kw ≤ (4 * s.n4) * (4 * s.c4n) * (s.kh * s.kw) := by
      rw [Nat.mul_assoc (s.cout * s.cin)]
      exact Nat.mul_le_mul_right _ (Nat.mul_le_mul hco hci)
    have e2 : (4 * s.n4) * (4 * s.c4n) * (s.kh * s.kw) = 16 * (s.n4 * s.k4) := by
      unfold k4 taps
      simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
      rw [show 4 * (4 * (s.c4n * s.n4)) = 16 * (s.c4n * s.n4) by omega]
    have e3 : s.n4 * s.k4 ≤ s.n4 * packedK4 v s := Nat.mul_le_mul_left _ hk
    rw [Nat.mul_comm s.n4 (packedK4 v s)] at e3
    omega

/-- D2: fetch_w(k, n4) (G:278) reads the element written by pack invocation
(min(n4, N4-1), k / 4), iteration k % 4, whenever row k / 4 is a packed row (D3 shows every
k of the K loop is), and its lane j is B[k][4 * min(n4, N4-1) + j]. With `pack_inj` that writer
is the only one. -/
theorem fetchW_reads (k n4 j : Nat) :
    s.packIdx (min n4 (s.n4 - 1)) (k / 4) (k % 4) = fetchWIdx k n4 s.n4 ∧
    s.packLane (min n4 (s.n4 - 1)) (k / 4) (k % 4) j = s.specB k (4 * min n4 (s.n4 - 1) + j) := by
  constructor
  · unfold packIdx fetchWIdx
    have e1 : k >>> 2 = k / 4 := by rw [Nat.shiftRight_eq_div_pow]
    have e2 : k &&& 3 = k % 4 := by
      have := Nat.and_two_pow_sub_one_eq_mod k 2; simpa using this
    rw [e1, e2]
  · unfold packLane loadWeight specB
    simp only [sub_div_mul]
    generalize min n4 (s.n4 - 1) = q
    have e3 : q * 4 + j = 4 * q + j := by omega
    have e4 : k / 4 % s.c4n * 4 + k % 4 = 4 * (k / 4 % s.c4n) + k % 4 := by omega
    rw [e3, e4]
    split <;> split <;> first | rfl | (exfalso; omega)

end Shape
end Wmma

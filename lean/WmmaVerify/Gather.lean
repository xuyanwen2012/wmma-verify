/-
Scope items C1-C4 of docs/SCOPE-item1-index.md: the A gather of `conv2d_wmma.glsl` equals
the GEMM view of conv2d (`Shape.specA`) for every runtime shape the host accepts.

Model of a gathered value: a lane is described by the input element it holds,
`some (x, y, c)`, or `none` when store_ab's mask zeroes it. That the texel read at
(x, y, c4) holds channels 4*c4 .. 4*c4+3 in its lanes is the channels-packed layout (H1).
That fp16 lane i of the packed uvec4 and its mask bits line up (pack_f16x8, G:206-212, and
the mask words of G:269 / G:306) is taken as given here (bit-level packing is item 2).
-/
import WmmaVerify.Shape

namespace Wmma
namespace Shape

variable (s : Shape)

/-- make_staging_map, A part (G:237-241): input position of tap 0 of tile row `aM`; rows past
the last pixel use the last pixel. `ivec2(uvec)` is exact (theorem `aPos_range`). -/
def aPos (tileMStart aM : Nat) : Int × Int :=
  let m := min (tileMStart + aM) (s.M - 1)
  ((m % s.wout : Nat) * (s.sw : Int) - s.pw, (m / s.wout : Nat) * (s.sh : Int) - s.ph)

/-- fetch_in (G:257-272) and the mask store_ab applies, lane `j` of texel `k4`. The tap offset
is computed in uint (G:262) and converted to int. -/
def fetchIn (origin : Int × Int) (k4 j : Nat) : Option (Int × Int × Nat) :=
  let tap := k4 / s.c4n
  let c4 := k4 - tap * s.c4n
  let ty := tap / s.kw
  let px : Int := origin.1 + (((tap - ty * s.kw) * s.dw : Nat) : Int)
  let py : Int := origin.2 + ((ty * s.dh : Nat) : Int)
  if (tap < s.taps ∧ toU px < s.inW ∧ toU py < s.inH) ∧ 4 * c4 + j < s.cin then
    some (px, py, 4 * c4 + j)
  else none

/-- Texel coordinate fetch_in reads (G:271): the position if inside, else (0, 0, 0). -/
def fetchInTexel (origin : Int × Int) (k4 : Nat) : Int × Int × Nat :=
  let tap := k4 / s.c4n
  let c4 := k4 - tap * s.c4n
  let ty := tap / s.kw
  let px : Int := origin.1 + (((tap - ty * s.kw) * s.dw : Nat) : Int)
  let py : Int := origin.2 + ((ty * s.dh : Nat) : Int)
  if tap < s.taps ∧ toU px < s.inW ∧ toU py < s.inH then (px, py, c4) else (0, 0, 0)

/-- load_a, general path (G:308-313): fp16 `i` (< 8) of the item in column `aCol`. -/
def loadA (origin : Int × Int) (kStart aCol i : Nat) : Option (Int × Int × Nat) :=
  s.fetchIn origin (kStart / 4 + 2 * aCol + i / 4) (i % 4)

/-- load_a, TAP_UNIFORM path (G:288-306): one tap per K step, mask all-or-nothing. -/
def loadAU (origin : Int × Int) (kStart aCol i : Nat) : Option (Int × Int × Nat) :=
  let tuK4 := kStart / 4
  let tuTap := tuK4 / s.c4n
  let tuC4 := tuK4 - tuTap * s.c4n
  let tuTy := tuTap / s.kw
  let px : Int := origin.1 + (((tuTap - tuTy * s.kw) * s.dw : Nat) : Int)
  let py : Int := origin.2 + ((tuTy * s.dh : Nat) : Int)
  let c4 := tuC4 + 2 * aCol + i / 4
  if tuTap < s.taps ∧ toU px < s.inW ∧ toU py < s.inH then some (px, py, 4 * c4 + i % 4)
  else none

/-- The two texel coordinates load_a reads on the TAP_UNIFORM path (G:301-305). -/
def loadAUTexels (origin : Int × Int) (kStart aCol : Nat) : List (Int × Int × Nat) :=
  let tuK4 := kStart / 4
  let tuTap := tuK4 / s.c4n
  let tuC4 := tuK4 - tuTap * s.c4n
  let tuTy := tuTap / s.kw
  let px : Int := origin.1 + (((tuTap - tuTy * s.kw) * s.dw : Nat) : Int)
  let py : Int := origin.2 + ((tuTy * s.dh : Nat) : Int)
  let inside := tuTap < s.taps ∧ toU px < s.inW ∧ toU py < s.inH
  let q : Int × Int := if inside then (px, py) else (0, 0)
  let c4 := tuC4 + 2 * aCol
  [(q.1, q.2, c4), (q.1, q.2, c4 + 1)]

/-! ### Arithmetic facts -/

theorem wout_pos (hs : s.Ok) : 0 < s.wout := by
  have := hs.pix_pos
  rcases Nat.eq_zero_or_pos s.wout with h | h
  · simp [h] at this
  · exact h

theorem c4n_pos (hs : s.Ok) : 0 < s.c4n := by
  have := hs.cin_pos; unfold c4n; omega

theorem M_pos (hs : s.Ok) : 1 ≤ s.M := hs.pix_pos

theorem sub_div_mul (a b : Nat) : a - a / b * b = a % b := by
  have := Nat.div_add_mod a b
  rw [Nat.mul_comm] at this
  omega

/-- C3 (G:239-241, G:261-262, G:292-293): for a pixel m < M and a live tap, the position of
the tap and every int / uint intermediate of its computation fit int32. -/
theorem pos_range (hs : s.Ok) (m tap : Nat) (hm : m < s.M) (ht : tap < s.taps) :
    (m % s.wout) * s.sw ≤ I32max ∧ (m / s.wout) * s.sh ≤ I32max ∧
    (tap % s.kw) * s.dw ≤ I32max ∧ (tap / s.kw) * s.dh ≤ I32max ∧
    (m % s.wout) * s.sw + (tap % s.kw) * s.dw ≤ I32max ∧
    (m / s.wout) * s.sh + (tap / s.kw) * s.dh ≤ I32max := by
  have hw := s.wout_pos hs
  have hkw := hs.kw_pos
  have hox : m % s.wout ≤ s.wout - 1 := by have := Nat.mod_lt m hw; omega
  have hoy : m / s.wout ≤ s.hout - 1 := by
    have : m / s.wout < s.hout := by
      rw [Nat.div_lt_iff_lt_mul hw]; unfold M at hm; rw [Nat.mul_comm] at hm; exact hm
    omega
  have htx : tap % s.kw ≤ s.kw - 1 := by have := Nat.mod_lt tap (by omega : 0 < s.kw); omega
  have hty : tap / s.kw ≤ s.kh - 1 := by
    have : tap / s.kw < s.kh := by
      rw [Nat.div_lt_iff_lt_mul (by omega)]; exact ht
    omega
  have a := Nat.mul_le_mul_right s.sw hox
  have b := Nat.mul_le_mul_right s.sh hoy
  have c := Nat.mul_le_mul_right s.dw htx
  have d := Nat.mul_le_mul_right s.dh hty
  have := hs.posw_le; have := hs.posh_le; have := hs.tapw_le; have := hs.taph_le
  omega

/-- C3 for `aPos` alone (G:239-241): the components are in [-I32max, I32max]. -/
theorem aPos_range (hs : s.Ok) (m : Nat) (hm : m < s.M) :
    (m % s.wout) * s.sw ≤ I32max ∧ (m / s.wout) * s.sh ≤ I32max ∧
    m % s.wout < 2 ^ 31 ∧ m / s.wout < 2 ^ 31 := by
  have h := s.pos_range hs m 0 hm (by have := hs.kh_pos; have := hs.kw_pos; unfold taps
                                      exact Nat.mul_pos (by omega) (by omega))
  have := Nat.mod_le m s.wout; have := Nat.div_le_self m s.wout
  have := hs.pix_le; unfold M at hm; unfold I32max at *
  omega

theorem clamp_lt (hs : s.Ok) (a : Nat) : min a (s.M - 1) < s.M := by
  have := s.M_pos hs; omega

/-! ### C1: general path -/

/-- C1 (G:232-241, G:257-272, G:308-313): fp16 `i` of the A item (tile row `aM`, column
`aCol`) staged at K offset `kStart` (a multiple of 4) is A[min(row, M-1)][kStart + 8*aCol + i], including the
zeros outside the input, past the last tap and in channels >= in_channels. -/
theorem gather_general (hs : s.Ok) (tileMStart aM kStart aCol i : Nat)
    (hk : kStart % 4 = 0) :
    s.loadA (s.aPos tileMStart aM) kStart aCol i =
      s.specA (min (tileMStart + aM) (s.M - 1)) (kStart + 8 * aCol + i) := by
  have hk4 : (kStart + 8 * aCol + i) / 4 = kStart / 4 + 2 * aCol + i / 4 := by omega
  have hj : (kStart + 8 * aCol + i) % 4 = i % 4 := by omega
  have hm := s.clamp_lt hs (tileMStart + aM)
  unfold loadA fetchIn specA aPos
  simp only [hk4, hj]
  generalize kStart / 4 + 2 * aCol + i / 4 = k4
  generalize min (tileMStart + aM) (s.M - 1) = m at hm ⊢
  rw [sub_div_mul, sub_div_mul]
  generalize hT : k4 / s.c4n = tap
  unfold taps
  simp only [← Int.natCast_mul]
  by_cases ht : tap < s.kh * s.kw
  · have r := s.pos_range hs m tap hm ht
    have := hs.pw_le; have := hs.ph_le; have hW := hs.inW_lt; have hH := hs.inH_lt
    unfold I32max at *
    simp (disch := omega) only [toU_lt_iff, ht, true_and, and_assoc]
  · simp [ht]

/-! ### C2: TAP_UNIFORM path -/

/-- If `d` divides `r` and `n` and `r < n`, then `r + d <= n`. -/
theorem add_dvd_le {d r n : Nat} (hr : d ∣ r) (hn : d ∣ n) (h : r < n) : r + d ≤ n := by
  obtain ⟨a, rfl⟩ := hr
  obtain ⟨b, rfl⟩ := hn
  have : a < b := Nat.lt_of_mul_lt_mul_left h
  have := Nat.mul_le_mul_left d (show a + 1 ≤ b by omega)
  rw [Nat.mul_add, Nat.mul_one] at this
  exact this

/-- Under H3 (in_channels % WG_TILE_K == 0, F:219) and with a K step starting at a multiple of
WG_TILE_K, the step lies in one tap: the channel texel of item column `aCol`, fp16 `i`, is the
step's first texel plus 2*aCol + i/4, and stays below C4. -/
theorem tapUniform_k4 (hs : s.Ok) (T kStart aCol i : Nat) (hT8 : T % 8 = 0)
    (hC : s.cin % T = 0) (hk : kStart % T = 0) (ha : aCol < T / 8) (hi : i < 8) :
    (kStart / 4 + 2 * aCol + i / 4) / s.c4n = kStart / 4 / s.c4n ∧
    (kStart / 4 + 2 * aCol + i / 4) % s.c4n = kStart / 4 % s.c4n + 2 * aCol + i / 4 ∧
    kStart / 4 % s.c4n + 2 * aCol + i / 4 + 1 < s.c4n + 1 ∧
    kStart / 4 % s.c4n + 2 * aCol + 1 < s.c4n ∧
    4 * s.c4n = s.cin := by
  have hC4 := s.c4n_pos hs
  obtain ⟨e, he⟩ : ∃ e, T = 8 * e := ⟨T / 8, by omega⟩
  subst he
  have he : aCol < e := by rw [Nat.mul_div_cancel_left _ (by decide)] at ha; exact ha
  obtain ⟨a, ha'⟩ := Nat.dvd_of_mod_eq_zero hk
  obtain ⟨b, hb'⟩ := Nat.dvd_of_mod_eq_zero hC
  rw [Nat.mul_assoc] at ha' hb'
  have hq : kStart / 4 = 2 * (e * a) := by rw [ha']; omega
  have hc4 : s.c4n = 2 * (e * b) := by unfold c4n; rw [hb']; omega
  have hdq : 2 * e ∣ kStart / 4 := ⟨a, by rw [hq, Nat.mul_assoc]⟩
  have hdc : 2 * e ∣ s.c4n := ⟨b, by rw [hc4, Nat.mul_assoc]⟩
  have hr : 2 * e ∣ kStart / 4 % s.c4n := (Nat.dvd_mod_iff hdc).2 hdq
  have hlt := add_dvd_le hr hdc (Nat.mod_lt _ hC4)
  have hx : kStart / 4 % s.c4n + 2 * aCol + i / 4 < s.c4n := by omega
  have hsplit := Nat.div_add_mod (kStart / 4) s.c4n
  refine ⟨?_, ?_, by omega, by omega, ?_⟩
  · conv => lhs; rw [← hsplit]
    rw [Nat.add_assoc, Nat.add_assoc, Nat.add_comm, Nat.add_mul_div_left _ _ hC4,
      Nat.div_eq_of_lt (by omega), Nat.zero_add]
  · conv => lhs; rw [← hsplit]
    rw [Nat.add_assoc, Nat.add_assoc, Nat.add_comm, Nat.add_mul_mod_self_left,
      Nat.mod_eq_of_lt (by omega), Nat.add_assoc]
  · unfold c4n; omega

/-- C2 (G:285-306): under H3, the TAP_UNIFORM gather equals the conv2d spec, as the general
path does. `T` is WG_TILE_K; K steps start at multiples of it (G:472, G:484). -/
theorem gather_tapUniform (hs : s.Ok) (T tileMStart aM kStart aCol i : Nat) (hT8 : T % 8 = 0)
    (hC : s.cin % T = 0) (hk : kStart % T = 0) (ha : aCol < T / 8) (hi : i < 8) :
    s.loadAU (s.aPos tileMStart aM) kStart aCol i =
      s.specA (min (tileMStart + aM) (s.M - 1)) (kStart + 8 * aCol + i) := by
  obtain ⟨hdiv, hmod, -, -, hcin⟩ := s.tapUniform_k4 hs T kStart aCol i hT8 hC hk ha hi
  have hk0 : kStart % 4 = 0 := Nat.mod_eq_zero_of_dvd
    (Nat.dvd_trans (Nat.dvd_trans (by decide : 4 ∣ 8) (Nat.dvd_of_mod_eq_zero hT8))
      (Nat.dvd_of_mod_eq_zero hk))
  have hk4 : (kStart + 8 * aCol + i) / 4 = kStart / 4 + 2 * aCol + i / 4 := by omega
  have hj : (kStart + 8 * aCol + i) % 4 = i % 4 := by omega
  have hlane : 4 * (kStart / 4 % s.c4n + 2 * aCol + i / 4) + i % 4 < s.cin := by
    have := Nat.mod_lt (kStart / 4 + 2 * aCol + i / 4) (s.c4n_pos hs)
    omega
  have hm := s.clamp_lt hs (tileMStart + aM)
  unfold loadAU specA aPos
  simp only [hk4, hj, hdiv, hmod, sub_div_mul]
  generalize kStart / 4 / s.c4n = tap at hlane ⊢
  generalize min (tileMStart + aM) (s.M - 1) = m at hm ⊢
  unfold taps
  simp only [← Int.natCast_mul]
  by_cases ht : tap < s.kh * s.kw
  · have r := s.pos_range hs m tap hm ht
    have := hs.pw_le; have := hs.ph_le; have hW := hs.inW_lt; have hH := hs.inH_lt
    unfold I32max at *
    simp (disch := omega) only [toU_lt_iff, ht, hlane, true_and, and_true, and_assoc]
  · simp [ht]

/-! ### C4: every texel read is inside the input texture -/

/-- In bounds of the input texture (W x H x C4 texels, channels packed, H1). -/
def InTex (p : Int × Int × Nat) : Prop :=
  0 ≤ p.1 ∧ p.1 < s.inW ∧ 0 ≤ p.2.1 ∧ p.2.1 < s.inH ∧ p.2.2 < s.c4n

/-- C4, general path (G:271): the texel fetch_in reads is in bounds for every k4, including
padded K steps and taps outside the input. -/
theorem fetchIn_texel_inBounds (hs : s.Ok) (tileMStart aM k4 : Nat) :
    s.InTex (s.fetchInTexel (s.aPos tileMStart aM) k4) := by
  have hm := s.clamp_lt hs (tileMStart + aM)
  have hC4 := s.c4n_pos hs
  have := hs.inW_pos; have := hs.inH_pos
  unfold fetchInTexel aPos InTex
  simp only [sub_div_mul]
  have hc := Nat.mod_lt k4 hC4
  generalize k4 / s.c4n = tap
  generalize min (tileMStart + aM) (s.M - 1) = m at hm ⊢
  unfold taps
  simp only [← Int.natCast_mul]
  by_cases ht : tap < s.kh * s.kw
  · have r := s.pos_range hs m tap hm ht
    have := hs.pw_le; have := hs.ph_le; have hW := hs.inW_lt; have hH := hs.inH_lt
    unfold I32max at *
    simp (disch := omega) only [toU_lt_iff, ht, true_and]
    split <;> simp_all <;> omega
  · simp [ht]; omega

/-- C4, TAP_UNIFORM path (G:301-305): both texels read per item are in bounds under H3; the
channel texel is not masked by `inside`, so this needs the K step to stay in one tap. -/
theorem loadAU_texels_inBounds (hs : s.Ok) (T tileMStart aM kStart aCol : Nat)
    (hT8 : T % 8 = 0) (hC : s.cin % T = 0) (hk : kStart % T = 0) (ha : aCol < T / 8) :
    ∀ p ∈ s.loadAUTexels (s.aPos tileMStart aM) kStart aCol, s.InTex p := by
  obtain ⟨-, -, -, hc, -⟩ := s.tapUniform_k4 hs T kStart aCol 0 hT8 hC hk ha (by omega)
  have hm := s.clamp_lt hs (tileMStart + aM)
  have := hs.inW_pos; have := hs.inH_pos
  unfold loadAUTexels aPos InTex
  simp only [sub_div_mul]
  generalize kStart / 4 / s.c4n = tap
  generalize min (tileMStart + aM) (s.M - 1) = m at hm ⊢
  unfold taps
  simp only [← Int.natCast_mul]
  intro p hp
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hp
  by_cases ht : tap < s.kh * s.kw
  · have r := s.pos_range hs m tap hm ht
    have := hs.pw_le; have := hs.ph_le; have hW := hs.inW_lt; have hH := hs.inH_lt
    unfold I32max at *
    simp (disch := omega) only [toU_lt_iff, ht, true_and] at hp
    split at hp <;> rcases hp with rfl | rfl <;> simp_all <;> omega
  · simp [ht] at hp
    rcases hp with rfl | rfl <;> simp <;> omega

/-! ### F4 (gather side) -/

/-- F4: for a stored row (m < M) the clamp of G:237 is the identity. -/
theorem clamp_stored (m : Nat) (hm : m < s.M) : min m (s.M - 1) = m := by omega

end Shape
end Wmma

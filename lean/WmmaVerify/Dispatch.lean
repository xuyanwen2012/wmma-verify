/-
Scope items D3, F3, F4 (output side) and F5 of docs/SCOPE-item1-index.md, for every runtime
shape the host accepts:
- D3: every weight read of fetch_w (G:276-279) is inside the packed weight buffer, and the K
  loop runs exactly over the packed K extent.
- F3: across the dispatch of `conv2d_wmma_wg_count` (F:178-193), the output stage stores each
  (m, n4) with m < M, n4 < N4 exactly once and nothing else.
- F5: no uint32 wrap in the dispatch and output index arithmetic (G:448-453, G:420-421), nor
  in the host's global work size (D:171).
-/
import WmmaVerify.Gather

namespace Wmma

/-! ### D3: weights -/

/-- The index fetch_w reads in `t_weight_packed` (G:278), in f16vec4 elements. -/
def fetchWIdx (k n4 nn4 : Nat) : Nat := ((k >>> 2) * nn4 + min n4 (nn4 - 1)) * 4 + (k &&& 3)

theorem variants_tile : ∀ v ∈ variants,
    v.tileM = 32 ∧ v.tileN = 64 ∧ (v.tileK = 32 ∨ v.tileK = 16) ∧ v.wgSize ≤ 128 := by
  decide

theorem n4_pos (s : Shape) (hs : s.Ok) : 1 ≤ s.n4 := by
  have := hs.cout_pos; unfold Shape.n4; omega

theorem k4_pos (s : Shape) (hs : s.Ok) : 1 ≤ s.k4 := by
  have := s.c4n_pos hs; have := hs.kh_pos; have := hs.kw_pos
  unfold Shape.k4 Shape.taps
  exact Nat.mul_pos (Nat.mul_pos (by omega) (by omega)) (by omega)

/-- G:454 vs F:169-176: the shader's K loop covers exactly the host's packed K extent
(needs 4 | WG_TILE_K). -/
theorem kSteps_eq (v : Variant) (hv : v ∈ variants) (s : Shape) :
    numKSteps v s * v.tileK = 4 * packedK4 v s ∧ s.k4 ≤ packedK4 v s := by
  obtain ⟨-, -, hK, -⟩ := variants_tile v hv
  unfold numKSteps packedK4
  rcases hK with h | h <;> rw [h] <;> omega

/-- G:294: on the TAP_UNIFORM path `tu_live` holds at every K step the loop stages (the tap of
the step's first K entry is a real tap, because the step starts below 4 * K4), so the false
side of `tu_live` in the shipped `*au` modules is dead code (item 7: the two uncovered
OpBranchConditional of each such module test it). Needs only 1 ≤ C_in, K_h, K_w. -/
theorem tuLive_always (v : Variant) (s : Shape) (hs : s.Ok) (st : Nat)
    (hst : st < numKSteps v s) :
    st * v.tileK / 4 / s.c4n < s.taps := by
  have hc := s.c4n_pos hs
  have hk : st * v.tileK / 4 < s.k4 := by
    unfold numKSteps at hst
    have hT : 0 < v.tileK := by
      rcases Nat.eq_zero_or_pos v.tileK with h | h
      · simp [h] at hst
      · exact h
    have h1 := (Nat.le_div_iff_mul_le hT).1 (show st + 1 ≤ (4 * s.k4 + v.tileK - 1) / v.tileK by omega)
    rw [Nat.succ_mul] at h1
    omega
  unfold Shape.k4 at hk
  exact (Nat.div_lt_iff_lt_mul hc).2 hk

/-- The host's int32 bound on the packed weight (F:227) in product form. -/
theorem packed_bound (v : Variant) (s : Shape) (hs : s.Ok) (hv' : VOk v s) :
    packedK4 v s * s.n4 * 16 ≤ I32max := by
  have h := (Nat.le_div_iff_mul_le (n4_pos s hs)).1 hv'.packed_le
  have := Nat.div_mul_le_self I32max 16
  have := (Nat.le_div_iff_mul_le (by decide : 0 < 16)).1 h
  exact this

/-- D3: for every K step of the loop, every K entry `bk < WG_TILE_K` of the step (the B staging
map produces only those, `bStagingBijective`) and every output-channel texel `n4` (clamped by
fetch_w), the weight read is inside the packed buffer of packed_k4 * N4 * 4 f16vec4, and the
index fits int32. -/
theorem weight_reads_inBounds (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok)
    (hv' : VOk v s) (step bk n4 : Nat) (hstep : step < numKSteps v s) (hbk : bk < v.tileK) :
    fetchWIdx (step * v.tileK + bk) n4 s.n4 < packedK4 v s * s.n4 * 4 ∧
    packedK4 v s * s.n4 * 4 ≤ I32max := by
  obtain ⟨hks, -⟩ := kSteps_eq v hv s
  have hb := packed_bound v s hs hv'
  have hN := n4_pos s hs
  have hk : (step * v.tileK + bk) / 4 < packedK4 v s := by
    have := Nat.mul_le_mul_right v.tileK (show step + 1 ≤ numKSteps v s by omega)
    rw [Nat.succ_mul] at this
    omega
  have h2 := Nat.mul_le_mul_right s.n4 (show (step * v.tileK + bk) / 4 + 1 ≤ packedK4 v s by omega)
  rw [Nat.succ_mul] at h2
  unfold fetchWIdx
  have e1 : (step * v.tileK + bk) >>> 2 = (step * v.tileK + bk) / 4 := by
    rw [Nat.shiftRight_eq_div_pow]
  have e2 : (step * v.tileK + bk) &&& 3 = (step * v.tileK + bk) % 4 := by
    have := Nat.and_two_pow_sub_one_eq_mod (step * v.tileK + bk) 2; simpa using this
  rw [e1, e2]
  unfold I32max at *
  constructor <;> omega

/-! ### F3, F5: dispatch and output -/

section
variable (v : Variant) (s : Shape) (maxY : Nat)

/-- F:183-187 -/
def mTiles : Nat := (s.M + v.tileM - 1) / v.tileM
def nTiles : Nat := (s.cout + v.tileN - 1) / v.tileN
def wgY : Nat := max (min (mTiles v s) maxY) 1
def wgZ : Nat := (mTiles v s + wgY v s maxY - 1) / wgY v s maxY

/-- `conv2d_wmma_wg_count`, F:188-192 (the casts to uint32 are capped at its maximum). -/
def wgCount : Nat × Nat × Nat :=
  (min (nTiles v s) U32max, wgY v s maxY, min (wgZ v s maxY) U32max)

/-- A work group id and a tile element (row `lr`, channel texel `lc4`) of the output stage;
F1/F2 (`drainRowsCorrect`) show each (lr, lc4) of a tile is handled once in a work group. -/
def InGrid (gx gy gz lr lc4 : Nat) : Prop :=
  gx < (wgCount v s maxY).1 ∧ gy < (wgCount v s maxY).2.1 ∧ gz < (wgCount v s maxY).2.2 ∧
  lr < v.tileM ∧ lc4 < v.tileN / 4

/-- The texel (m, n4) the output stage stores for (gx, gy, gz, lr, lc4), if any: G:448-453
(pixel tile, early return, tile starts) and G:420-422 (the store guard). -/
def storeAt (gx gy gz lr lc4 : Nat) : Option (Nat × Nat) :=
  if s.M ≤ (gy + gz * wgY v s maxY) * v.tileM then none
  else if v.tileM * (gy + gz * wgY v s maxY) + lr < s.M ∧ v.tileN * gx / 4 + lc4 < s.n4 then
    some (v.tileM * (gy + gz * wgY v s maxY) + lr, v.tileN * gx / 4 + lc4)
  else none
end

/-- Facts about the y / z split of the pixel tiles (F:185-187). -/
theorem yz_facts (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok) (maxY : Nat) :
    1 ≤ wgY v s maxY ∧ wgY v s maxY ≤ mTiles v s ∧
    wgZ v s maxY * wgY v s maxY ≤ mTiles v s + wgY v s maxY - 1 ∧
    mTiles v s ≤ wgZ v s maxY * wgY v s maxY ∧ wgZ v s maxY ≤ mTiles v s ∧
    1 ≤ mTiles v s ∧ mTiles v s ≤ 2 ^ 26 := by
  obtain ⟨hM, -, -, -⟩ := variants_tile v hv
  have hMp := s.M_pos hs
  have hMl := hs.pix_le
  have hmt1 : 1 ≤ mTiles v s ∧ mTiles v s ≤ 2 ^ 26 := by
    unfold mTiles; rw [hM]; unfold Shape.M at hMp; unfold Shape.M I32max at *; omega
  have hy1 : 1 ≤ wgY v s maxY := by unfold wgY; omega
  have hy2 : wgY v s maxY ≤ mTiles v s := by unfold wgY; omega
  have hz1 := Nat.div_mul_le_self (mTiles v s + wgY v s maxY - 1) (wgY v s maxY)
  have hz2 := Nat.div_add_mod (mTiles v s + wgY v s maxY - 1) (wgY v s maxY)
  have hz3 := Nat.mod_lt (mTiles v s + wgY v s maxY - 1) (show 0 < wgY v s maxY by omega)
  rw [Nat.mul_comm] at hz2
  have hz4 : mTiles v s ≤ wgZ v s maxY * wgY v s maxY := by unfold wgZ; omega
  have hz5 : wgZ v s maxY ≤ mTiles v s := by
    apply Nat.le_of_not_lt
    intro h
    have := Nat.mul_le_mul_right (wgY v s maxY) (show mTiles v s + 1 ≤ wgZ v s maxY by omega)
    rw [Nat.succ_mul] at this
    have := Nat.le_mul_of_pos_right (mTiles v s) (show 0 < wgY v s maxY by omega)
    unfold wgZ at *
    omega
  exact ⟨hy1, hy2, hz1, hz4, hz5, hmt1⟩

theorem nTiles_le (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok) (hv' : VOk v s) :
    nTiles v s ≤ 2 ^ 23 := by
  obtain ⟨-, hN, -, -⟩ := variants_tile v hv
  have hb := packed_bound v s hs hv'
  have hp : 1 ≤ packedK4 v s := Nat.le_trans (k4_pos s hs) (kSteps_eq v hv s).2
  have := Nat.le_mul_of_pos_left s.n4 (show 0 < packedK4 v s by omega)
  unfold nTiles; rw [hN]; unfold Shape.n4 at *; unfold I32max at hb
  omega

/-- F3 (range): only texels of the output are stored. -/
theorem storeAt_range (v : Variant) (s : Shape) (maxY gx gy gz lr lc4 m n4 : Nat)
    (h : storeAt v s maxY gx gy gz lr lc4 = some (m, n4)) : m < s.M ∧ n4 < s.n4 := by
  unfold storeAt at h
  split at h
  · cases h
  · split at h
    · cases h; assumption
    · cases h

/-- F3 (onto): every output texel is stored by some invocation of the dispatch. -/
theorem storeAt_onto (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok) (hv' : VOk v s)
    (maxY m n4 : Nat) (hm : m < s.M) (hn : n4 < s.n4) :
    ∃ gx gy gz lr lc4, InGrid v s maxY gx gy gz lr lc4 ∧
      storeAt v s maxY gx gy gz lr lc4 = some (m, n4) := by
  obtain ⟨hM, hN, -, -⟩ := variants_tile v hv
  obtain ⟨hy1, -, -, hz4, hz5, -, hmt⟩ := yz_facts v hv s hs maxY
  have hnt := nTiles_le v hv s hs hv'
  generalize hy : wgY v s maxY = y at *
  generalize hz : wgZ v s maxY = z at *
  have ht : m / 32 < mTiles v s := by unfold mTiles; rw [hM]; omega
  have hgz : m / 32 / y < z := by
    rw [Nat.div_lt_iff_lt_mul (by omega)]; omega
  have hsplit := Nat.mod_add_div (m / 32) y
  rw [Nat.mul_comm] at hsplit
  refine ⟨n4 / 16, m / 32 % y, m / 32 / y, m % 32, n4 % 16, ?_, ?_⟩
  · dsimp only [InGrid, wgCount]
    rw [hy, hz, hM, hN]
    refine ⟨?_, Nat.mod_lt _ (by omega), ?_, Nat.mod_lt _ (by decide), by omega⟩
    · have : n4 / 16 < nTiles v s := by
        unfold nTiles; rw [hN]; unfold Shape.n4 at hn; omega
      unfold U32max; omega
    · unfold U32max; omega
  · unfold storeAt
    rw [hy, hM, hN, hsplit]
    split
    · exfalso; omega
    · split
      · congr 2 <;> omega
      · exfalso; omega

/-- F3 (once): no output texel is stored by two different invocations / iterations. -/
theorem storeAt_inj (v : Variant) (hv : v ∈ variants) (s : Shape) (maxY : Nat)
    (gx gy gz lr lc4 gx' gy' gz' lr' lc4' : Nat) (p : Nat × Nat)
    (ha : InGrid v s maxY gx gy gz lr lc4) (hb : InGrid v s maxY gx' gy' gz' lr' lc4')
    (h1 : storeAt v s maxY gx gy gz lr lc4 = some p)
    (h2 : storeAt v s maxY gx' gy' gz' lr' lc4' = some p) :
    gx = gx' ∧ gy = gy' ∧ gz = gz' ∧ lr = lr' ∧ lc4 = lc4' := by
  obtain ⟨hM, hN, -, -⟩ := variants_tile v hv
  dsimp only [InGrid, wgCount] at ha hb
  unfold storeAt at h1 h2
  simp only [hM, hN] at ha hb h1 h2
  generalize wgY v s maxY = y at *
  split at h1 <;> try cases h1
  split at h1 <;> try cases h1
  split at h2 <;> try cases h2
  split at h2 <;> try cases h2
  simp only [Option.some.injEq, Prod.mk.injEq] at h2
  obtain ⟨e1, e2⟩ := h2
  obtain ⟨_, hgy, _, hlr, hlc⟩ := ha
  obtain ⟨_, hgy', _, hlr', hlc'⟩ := hb
  have et : gy + gz * y = gy' + gz' * y := by omega
  have ez : gz = gz' := by
    have a := Nat.add_mul_div_right gy gz (show 0 < y by omega)
    have b := Nat.add_mul_div_right gy' gz' (show 0 < y by omega)
    rw [Nat.div_eq_of_lt hgy] at a; rw [Nat.div_eq_of_lt hgy'] at b
    rw [et] at a; omega
  subst ez
  refine ⟨by omega, by omega, rfl, by omega, by omega⟩

/-- F5: no uint32 wrap in the output-stage index arithmetic (G:448-453, G:420-421; the tile
start is computed in G:449 before the early return, so it must not wrap either), and the
host's global size x = wg_count.x * wg_size (D:171) fits uint32. -/
theorem no_wrap (v : Variant) (hv : v ∈ variants) (s : Shape) (hs : s.Ok) (hv' : VOk v s)
    (maxY gx gy gz lr lc4 : Nat) (hg : InGrid v s maxY gx gy gz lr lc4) :
    gz * wgY v s maxY ≤ U32max ∧ gy + gz * wgY v s maxY ≤ U32max ∧
    (gy + gz * wgY v s maxY) * v.tileM ≤ U32max ∧
    v.tileM * (gy + gz * wgY v s maxY) + lr ≤ U32max ∧
    v.tileN * gx ≤ U32max ∧ v.tileN * gx / 4 + lc4 ≤ U32max ∧
    (wgCount v s maxY).1 * v.wgSize ≤ U32max := by
  dsimp only [wgCount]
  obtain ⟨hM, hN, -, hW⟩ := variants_tile v hv
  obtain ⟨hy1, hy2, hz1, -, -, -, hmt⟩ := yz_facts v hv s hs maxY
  have hnt := nTiles_le v hv s hs hv'
  dsimp only [InGrid, wgCount] at hg
  obtain ⟨hgx, hgy, hgz, hlr, hlc⟩ := hg
  have hgz' : gz < wgZ v s maxY := by omega
  generalize wgY v s maxY = y at *
  generalize wgZ v s maxY = z at *
  have := Nat.mul_le_mul_right y (show gz + 1 ≤ z by omega)
  rw [Nat.succ_mul] at this
  have := Nat.mul_le_mul_right v.wgSize (show min (nTiles v s) U32max ≤ 2 ^ 23 by omega)
  have := Nat.mul_le_mul_left (min (nTiles v s) U32max) hW
  rw [hM, hN] at *
  unfold U32max at *
  omega

end Wmma

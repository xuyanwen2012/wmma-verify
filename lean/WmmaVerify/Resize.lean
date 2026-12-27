/-
Item 6, dynamic shapes. `resize_conv2d_wmma_node` (D:189-225) recomputes the output size from
a new input size and `pick_conv2d_wmma_gwg` (D:156-174) recomputes the dispatch, but
`conv2d_wmma_shape` and `conv2d_wmma_variant_fits` ran once, on the build-time sizes. This file
says which preconditions survive a resize (`resize_vok`, `resize_ok_iff`, `resize_sound`) and
checks concrete resizes that break the others (`ce*`), plus the counterexamples showing that
the environment assumptions E3 / E4 of `Host.Env` are needed.

Model of the resize, outside `ref/` (trust points):
- `calc_out_sizes_hw` (Convolution.cpp) is the conv2d output size
  (in + 2p - d(k-1) - 1) / s + 1 with C++ truncating division (`calcOut`); every concrete
  resize below has a numerator >= 0, or a divisor 1, where truncating and flooring agree, so
  the counterexamples do not depend on the rounding;
- the push constants, spec constants and the packed weight are not touched by a resize; the
  UBOs hold the new sizes; the dispatch is recomputed by pick_conv2d_wmma_gwg (`relaunch`);
- `virtual_resize` is not modelled. It rejects an output that needs a larger texture than the
  one allocated at build time (`vTensor::check_sizes`), and `calc_out_sizes_hw` rejects an
  extent below 1; both read in the ExecuTorch source on 2026-12-26. That is the invariant
  `resize_sound` assumes, so the `ce*` resizes below cannot be reached through a graph: they
  show that the invariant is needed.
-/
import WmmaVerify.Host

namespace Wmma
namespace Host

/-! ### The resize, D:189-225 -/

/-- One output extent of `calc_out_sizes_hw` (outside `ref/`, see the header). -/
def calcOut (i k s p d : Int) : Int := Int.tdiv (i + 2 * p - d * (k - 1) - 1) s + 1

/-- `resize_conv2d_wmma_node`, D:200-221: the new output sizes, or `none` where VK_CHECK_COND
(D:204-207) throws. stride / padding / dilation `.at(0)` is the H axis. -/
def resizeOut (g : Graph) (newIn : List Int) : Option (List Int) :=
  match newIn, g.wSizes with
  | [n, c, h, w], [wO, wI, wH, wW] =>
    if n == 1 && c == wI then
      some [n, wO,
        calcOut h wH (g.stride.getD 0 0) (g.padding.getD 0 0) (g.dilation.getD 0 0),
        calcOut w wW (g.stride.getD 1 0) (g.padding.getD 1 0) (g.dilation.getD 1 0)]
    else none
  | _, _ => none

/-- The arguments after a resize: new UBOs and the dispatch of pick_conv2d_wmma_gwg on the new
output (D:164-171); push constants, spec constants and the prepack are those of the build. -/
def relaunch (l : Launch) (v : HVariant) (newIn newOut : List Int) (maxY : Nat) : Launch :=
  let wc := wgCountH v (newOut.getD 1 0) (mul (newOut.getD 2 0) (newOut.getD 3 0)) maxY
  { l with inUbo := sizesUbo newIn, outUbo := sizesUbo newOut, wgCount := wc,
           grid := ((wc.1 * v.wgSize) % 4294967296, wc.2.1, wc.2.2) }

/-- What the shader reads after a resize: the build-time shape with new input and output
extents. (The output channels are `weight_sizes.at(0)` again, D:210.) -/
theorem relaunch_shape (l : Launch) (v : HVariant) (newIn newOut : List Int) (maxY : Nat) :
    (relaunch l v newIn newOut maxY).shape =
      { l.shape with inW := toU (sizesUbo newIn).1, inH := toU (sizesUbo newIn).2.1,
                     wout := toU (sizesUbo newOut).1, hout := toU (sizesUbo newOut).2.1,
                     cout := toU (sizesUbo newOut).2.2.1 } := rfl

/-! ### What survives a resize -/

/-- `VOk` depends only on in_channels, out_channels and the kernel, which a resize keeps. -/
theorem resize_vok (v : Variant) (s : Shape) (hv : VOk v s) (inW inH wout hout : Nat) :
    VOk v { s with inW := inW, inH := inH, wout := wout, hout := hout } := by
  obtain ⟨h1, h2⟩ := hv
  exact ⟨h1, h2⟩

/-- After a resize with input extents in [1, 2^31), `Shape.Ok` holds exactly when the four
output-size checks hold again: out_pixels >= 1 (F:215), out_pixels <= INT32_MAX (F:227) and
the two position bounds of D:124-131. Every other field is a property of the weight, stride,
padding and dilation and carries over. -/
theorem resize_ok_iff (s : Shape) (hs : s.Ok) (inW inH wout hout : Nat)
    (hin : 1 ≤ inW ∧ inW < 2 ^ 31 ∧ 1 ≤ inH ∧ inH < 2 ^ 31) :
    ({ s with inW := inW, inH := inH, wout := wout, hout := hout } : Shape).Ok ↔
      1 ≤ wout * hout ∧ wout * hout ≤ I32max ∧
      (wout - 1) * s.sw + (s.kw - 1) * s.dw ≤ I32max ∧
      (hout - 1) * s.sh + (s.kh - 1) * s.dh ≤ I32max := by
  constructor
  · intro h; exact ⟨h.pix_pos, h.pix_le, h.posw_le, h.posh_le⟩
  · intro ⟨h1, h2, h3, h4⟩
    exact ⟨hs.cin_pos, hs.cout_pos, h1, hs.kh_pos, hs.kw_pos, hs.sw_pos, hs.sh_pos, hs.dw_pos,
      hs.dh_pos, hs.pw_le, hs.ph_le, hs.tapw_le, hs.taph_le, h3, h4, h2, hin.1, hin.2.2.1,
      hin.2.1, hin.2.2.2⟩

/-- Under the invariant that a resize does not grow the output texture (each new output
extent at most the build-time one, and at least 1), every precondition is preserved, and the
dispatch of pick_conv2d_wmma_gwg stays within the limits F:235-238 checked at build time. -/
theorem resize_sound (v : Variant) (hvm : v ∈ variants) (s : Shape) (hs : s.Ok) (hv : VOk v s)
    (inW inH wout hout maxY : Nat) (hin : 1 ≤ inW ∧ inW < 2 ^ 31 ∧ 1 ≤ inH ∧ inH < 2 ^ 31)
    (hw : 1 ≤ wout ∧ wout ≤ s.wout) (hh : 1 ≤ hout ∧ hout ≤ s.hout) :
    let s' : Shape := { s with inW := inW, inH := inH, wout := wout, hout := hout }
    s'.Ok ∧ VOk v s' ∧ (wgCount v s' maxY).1 = (wgCount v s maxY).1 ∧
      (wgCount v s' maxY).2.2 ≤ (wgCount v s maxY).2.2 := by
  intro s'
  have hM : wout * hout ≤ s.wout * s.hout := Nat.mul_le_mul hw.2 hh.2
  have hM1 : 1 ≤ wout * hout := Nat.mul_le_mul hw.1 hh.1
  have a := Nat.mul_le_mul_right s.sw (show wout - 1 ≤ s.wout - 1 by omega)
  have b := Nat.mul_le_mul_right s.sh (show hout - 1 ≤ s.hout - 1 by omega)
  have hpw := hs.posw_le; have hph := hs.posh_le; have hpl := hs.pix_le
  refine ⟨(resize_ok_iff s hs inW inH wout hout hin).2 ⟨hM1, by omega, by omega, by omega⟩,
    resize_vok v s hv inW inH wout hout, rfl, ?_⟩
  -- z = ceil(m_tiles / y) is monotone in the pixel count
  obtain ⟨hT, -, -, -⟩ := variants_tile v hvm
  have hmt : mTiles v s' ≤ mTiles v s := by
    unfold mTiles; simp only [Shape.M, s']; rw [hT]; unfold Shape.M at *
    exact Nat.div_le_div_right (by omega)
  have h1 := yz_facts v hvm s' ((resize_ok_iff s hs inW inH wout hout hin).2
    ⟨hM1, by omega, by omega, by omega⟩) maxY
  have h2 := yz_facts v hvm s hs maxY
  simp only [wgCount]
  unfold wgZ wgY at *
  generalize mTiles v s' = a' at *
  generalize mTiles v s = b' at *
  -- (a + y - 1) / y with y = max (min a maxY) 1, monotone in a
  rcases Nat.lt_or_ge a' maxY with h | h <;> rcases Nat.lt_or_ge b' maxY with h' | h'
  · have e1 : max (min a' maxY) 1 = a' := by omega
    have e2 : max (min b' maxY) 1 = b' := by omega
    rw [e1, e2, show (a' + a' - 1) / a' = 1 by
      rw [Nat.div_eq_iff (by omega)]; constructor <;> omega,
      show (b' + b' - 1) / b' = 1 by rw [Nat.div_eq_iff (by omega)]; constructor <;> omega]
    exact Nat.le_refl _
  · have e1 : max (min a' maxY) 1 = a' := by omega
    rw [e1, show (a' + a' - 1) / a' = 1 by
      rw [Nat.div_eq_iff (by omega)]; constructor <;> omega]
    obtain ⟨-, -, -, hz, -⟩ := h2
    generalize (b' + max (min b' maxY) 1 - 1) / max (min b' maxY) 1 = z at *
    rcases Nat.eq_zero_or_pos z with h0 | h0
    · subst h0; omega
    · unfold U32max; omega
  · have e1 : max (min a' maxY) 1 = max maxY 1 := by omega
    have e2 : max (min b' maxY) 1 = max maxY 1 := by omega
    rw [e1, e2]
    have := Nat.div_le_div_right (c := max maxY 1)
      (show a' + max maxY 1 - 1 ≤ b' + max maxY 1 - 1 by omega)
    omega
  · have e1 : max (min a' maxY) 1 = max maxY 1 := by omega
    have e2 : max (min b' maxY) 1 = max maxY 1 := by omega
    rw [e1, e2]
    have := Nat.div_le_div_right (c := max maxY 1)
      (show a' + max maxY 1 - 1 ≤ b' + max maxY 1 - 1 by omega)
    omega

/-- F:235-238 after any resize, on a device meeting Vulkan's required minimum
maxComputeWorkGroupCount[1] >= 65535: as long as the output has at most 2^32 pixels (each
extent <= 2^16), the z count is at most 2049, below the required minimum 65535 of
maxComputeWorkGroupCount[2]. (The x count does not change.) -/
theorem wgZ_small (v : Variant) (hvm : v ∈ variants) (s : Shape) (maxY : Nat)
    (hY : 65535 ≤ maxY) (hM : s.M ≤ 2 ^ 32) : (wgCount v s maxY).2.2 ≤ 2049 := by
  obtain ⟨hT, -, -, -⟩ := variants_tile v hvm
  simp only [wgCount, wgZ, wgY]
  have hmt : mTiles v s ≤ 2 ^ 27 := by unfold mTiles; rw [hT]; omega
  generalize mTiles v s = a at *
  apply Nat.le_trans (Nat.min_le_left _ _)
  rcases Nat.lt_or_ge a maxY with h | h
  · rcases Nat.eq_zero_or_pos a with h0 | h0
    · subst h0; simp
    · rw [show max (min a maxY) 1 = a by omega]
      have : (a + a - 1) / a ≤ 1 := by
        rw [Nat.div_le_iff_le_mul_add_pred h0]; omega
      omega
  · rw [show max (min a maxY) 1 = maxY by omega]
    have : (a + maxY - 1) / maxY < 2050 := by
      rw [Nat.div_lt_iff_lt_mul (by omega)]; omega
    omega

/-- Why the D:124-131 bound is not needed for correct masking after a resize whose output
size is given by the conv2d formula: the shader computes a tap position x modulo 2^32 (int32
wrap) and tests uint(x) < in_size. Every position of a pixel ox <= out - 1 and tap tx <= k - 1
lies in [-p, in + p - 1] when (out - 1) * s <= in + 2p - d(k-1) - 1 (the formula), and with
p, in < 2^31 that interval contains no value other than [0, in) whose residue lies in
[0, in). So the mask (and the texel fetched when inside) is the one of the exact position. -/
theorem mask_wide (i p s d ox tx k out : Int) (hi : 0 ≤ i) (hi' : i < 2 ^ 31) (hp : 0 ≤ p)
    (hp' : p < 2 ^ 31) (hox : 0 ≤ ox ∧ ox ≤ out - 1) (htx : 0 ≤ tx ∧ tx ≤ k - 1)
    (hs : 1 ≤ s) (hd : 1 ≤ d)
    (hform : (out - 1) * s ≤ i + 2 * p - d * (k - 1) - 1) :
    (toU (ox * s - p + tx * d) < i.toNat ↔ 0 ≤ ox * s - p + tx * d ∧ ox * s - p + tx * d < i) := by
  have h1 : ox * s ≤ (out - 1) * s := Int.mul_le_mul_of_nonneg_right hox.2 (by omega)
  have h2 : tx * d ≤ (k - 1) * d := Int.mul_le_mul_of_nonneg_right htx.2 (by omega)
  have h3 : 0 ≤ ox * s := Int.mul_nonneg hox.1 (by omega)
  have h4 : 0 ≤ tx * d := Int.mul_nonneg htx.1 (by omega)
  have h5 : d * (k - 1) = (k - 1) * d := Int.mul_comm _ _
  unfold toU; omega

/-- `toU` depends only on the residue mod 2^32, so a position computed with int32 wrap at
every step (OpIMul / OpIAdd / OpISub are modular) has the `toU` of the exact position. -/
theorem toU_mod (x : Int) : toU (x % 4294967296) = toU x := by
  unfold toU; rw [Int.emod_emod_of_dvd _ (by decide)]

/-! ### Rule selection (F:62-104, F:256-272), to show the counterexamples are selected -/

inductive Kind | pointwise | other
  deriving DecidableEq, Repr

/-- `Conv2dWmmaRule`, F.h:153-164 (min <= value < max). -/
structure Rule where
  kind : Kind
  kMin : Int
  kMax : Int
  nMin : Int
  nMax : Int
  mMin : Int
  mMax : Int
  divisor : Int
  dilation1Only : Bool
  variant : HVariant

def vSg32 : HVariant := hostVariants[0]
def vSg32U : HVariant := hostVariants[1]

/-- `amd_rules`, F:70-78. -/
def amdRules : List Rule :=
  [ ⟨.pointwise, 32, 3072, 24, 1536, 0, 1536, 32, false, vSg32U⟩,
    ⟨.pointwise, 32, 3072, 24, 768, 0, 1024, 1, false, vSg32⟩,
    ⟨.other, 128, 12288, 48, 1536, 24, 65536, 32, false, vSg32U⟩,
    ⟨.other, 128, 1536, 64, 256, 512, 16384, 1, false, vSg32⟩ ]

/-- `rule_matches`, F:97-104, with `Conv2dWmmaShape::K/N/M/pointwise`, F.h:98-109. -/
def ruleMatches (r : Rule) (s : HShape) : Bool :=
  let K := mul (mul s.inChannels s.kernelH) s.kernelW
  let pointwise := s.kernelH == 1 && s.kernelW == 1 && s.stride1Padding0
  (r.kind == .pointwise) == pointwise && decide (K ≥ r.kMin) && decide (K < r.kMax) &&
    decide (s.outChannels ≥ r.nMin) && decide (s.outChannels < r.nMax) &&
    decide (s.outPixels ≥ r.mMin) && decide (s.outPixels < r.mMax) &&
    Int.tmod s.inChannels r.divisor == 0 && (!r.dilation1Only || s.dilation1)

/-- `select_conv2d_wmma_variant`, F:256-272. -/
def selectVariant (rules : List Rule) (d : Device) (lim : Limits) (s : HShape) :
    Option HVariant :=
  (rules.find? fun r => ruleMatches r s && variantFits d lim s r.variant).map (·.variant)

/-! ### Counterexamples (all decided) -/

/-- A device of the AMD family's signature (F:110-114) with limits at the Vulkan minimum for
the work-group count. -/
def devAmd : Device :=
  { shapes := [⟨16, 16, 16, .fp16, .fp32⟩], coopmat := true, subgroupSizeControl := true,
    computeRequiredSubgroupSize := true, fullSubgroups := true, vulkanMemoryModel := true,
    minSubgroupSize := 32, maxSubgroupSize := 64, maxSharedBytes := 65536 }

def limMin : Limits :=
  { maxWgInvocations := 1024, maxWgSizeX := 1024, maxWgSubgroups := 32,
    maxWgCount := (65535, 65535, 65535), maxBufferBytes := 2147483648 }

/-- A graph with the given sizes, stride, padding, dilation; fp16, groups 1, no bias. -/
def mkGraph (inS outS wS st pd dl : List Int) : Graph :=
  { fp16Buffers := true, weightTref := true, inHalf := true, outHalf := true,
    weightHalf := true, transposed := false, groups := 1, inTex := true, outTex := true,
    inSizes := inS, outSizes := outS, wSizes := wS, biasPresent := false, biasTref := false,
    biasHalf := false, biasSizes := [], stride := st, padding := pd, dilation := dl }

/-- Accepted at build time: Env holds, the shape is `some`, the AMD rules select `v`, and
add_conv2d_wmma_node does not throw. -/
def accepted (g : Graph) (v : HVariant) : Bool :=
  match conv2dWmmaShape g with
  | some sh => selectVariant amdRules devAmd limMin sh == some v &&
      variantFits devAmd limMin sh v && (launch g v 65535).isSome
  | none => false

/-- The shape the shader reads after resizing the input of `g` to `newIn`. -/
def shapeAfter (g : Graph) (v : HVariant) (newIn : List Int) : Option Shape := do
  let l ← launch g v 65535
  let o ← resizeOut g newIn
  pure (relaunch l v newIn o 65535).shape

/-- The four output-size preconditions of `resize_ok_iff`. -/
def outChecks (s : Shape) : Bool × Bool × Bool × Bool :=
  (decide (1 ≤ s.wout * s.hout), decide (s.wout * s.hout ≤ I32max),
   decide ((s.wout - 1) * s.sw + (s.kw - 1) * s.dw ≤ I32max),
   decide ((s.hout - 1) * s.sh + (s.kh - 1) * s.dh ≤ I32max))

theorem not_ok_of_outChecks (s : Shape) (h : outChecks s ≠ (true, true, true, true)) :
    ¬ s.Ok := by
  intro hs; apply h
  simp [outChecks, hs.pix_pos, hs.pix_le, hs.posw_le, hs.posh_le]

theorem envOf (g : Graph) (h1 : ∀ x ∈ g.inSizes, 0 ≤ x ∧ x ≤ I32maxI)
    (h2 : ∀ x ∈ g.outSizes, 0 ≤ x ∧ x ≤ I32maxI) (h3 : 1 ≤ g.inSizes.getD 2 0)
    (h4 : 1 ≤ g.inSizes.getD 3 0) (h5 : ∀ x ∈ g.wSizes, 0 ≤ x ∧ x < 4294967296)
    (h6 : g.wSizes.foldr (· * ·) 1 ≤ 4611686018427387904) : Env g :=
  ⟨h1, h2, fun n c h w e => by rw [e] at h3 h4; exact ⟨h3, h4⟩, h5, h6⟩

/-- CE1 (D:124-131 after a resize). Build: input 1 x 128 x 12 x 1, output 1 x 64 x 12 x 2,
weight 64 x 128 x 1 x 1, stride (1, 2^30), padding (0, 2^30 - 1), dilation (1, 1): the output
is the conv2d size of the input, the host accepts (AMD rule 3, vSg32U), and the width bound is
(2 - 1) * 2^30 <= INT32_MAX. Resize the input width to 3: the output width becomes 3 and
(3 - 1) * 2^30 = 2^31 > INT32_MAX, so `posw_le` fails. Consequence: the int32 product
ox * stride_w (G:240) wraps for ox = 2, but by `mask_wide` the mask is still that of the exact
position (2^30 + 1, outside the input): no wrong output, only the proofs' precondition. -/
def g1 : Graph := mkGraph [1, 128, 12, 1] [1, 64, 12, 2] [64, 128, 1, 1]
  [1, 1073741824] [0, 1073741823] [1, 1]

theorem ce1 :
    Env g1 ∧ accepted g1 vSg32U = true ∧
    calcOut 1 1 1073741824 1073741823 1 = 2 ∧ calcOut 12 1 1 0 1 = 12 ∧
    resizeOut g1 [1, 128, 12, 3] = some [1, 64, 12, 3] ∧
    ((shapeAfter g1 vSg32U [1, 128, 12, 3]).map outChecks) = some (true, true, false, true) ∧
    2 * 1073741824 > I32maxI ∧ toU (2 * 1073741824 - 1073741823) = 1073741825 := by
  refine ⟨envOf _ (by decide) (by decide) (by decide) (by decide) (by decide) (by decide), ?_⟩
  decide

/-- CE2 (F:227 out_pixels <= INT32_MAX after a resize). Build: pointwise conv, input
1 x 128 x 12 x 2, output 1 x 64 x 12 x 2 (AMD rule 1, vSg32U). Resize the input to
46341 x 46341: the output has 46341^2 = 2147488281 > INT32_MAX pixels, `pix_le` fails.
Consequence: none in the shader: M = W_out * H_out fits uint32 with room for the last tile,
and the padded tile range of the dispatch, z * y = 1025 * 65535, stays below 2^27
(`ce2_no_tile_wrap`, `tile_wrap_iff`), so tile_m * 32 does not wrap; only `Wmma.no_wrap`'s
precondition. (Closer to 2^32 it does wrap: CE5.) -/
def g2 : Graph := mkGraph [1, 128, 12, 2] [1, 64, 12, 2] [64, 128, 1, 1] [1, 1] [0, 0] [1, 1]

theorem ce2 :
    Env g2 ∧ accepted g2 vSg32U = true ∧
    resizeOut g2 [1, 128, 46341, 46341] = some [1, 64, 46341, 46341] ∧
    ((shapeAfter g2 vSg32U [1, 128, 46341, 46341]).map outChecks) =
      some (true, false, true, true) ∧
    46341 * 46341 + 32 < 2 ^ 32 := by
  refine ⟨envOf _ (by decide) (by decide) (by decide) (by decide) (by decide) (by decide), ?_⟩
  decide

/-- CE2b (the same, wrong output). Resize the input of `g2` to 65536 x 65536: the shader's
M = W_out * uint(out_sizes.y) (G:442) wraps to 0, every work group returns early (G:449), the
output is not written. The host's dispatch is (1, 65535, 2049), within the limits. -/
theorem ce2b :
    resizeOut g2 [1, 128, 65536, 65536] = some [1, 64, 65536, 65536] ∧
    ((shapeAfter g2 vSg32U [1, 128, 65536, 65536]).map outChecks) =
      some (true, false, true, true) ∧
    (65536 * 65536) % 2 ^ 32 = 0 ∧
    wgCountH vSg32U 64 (65536 * 65536) 65535 = (1, 65535, 2049) := by
  decide

/-- CE3 (F:235-238 after a resize). Resize the input of `g2` to 524288 x 524288 (2^19): the
dispatch of pick_conv2d_wmma_gwg has z = 131075 > 65535 = maxComputeWorkGroupCount[2] of
`limMin`, an invalid vkCmdDispatch (and M wraps to 0 in the shader as in CE2b). By
`wgZ_small` this needs more than 2^32 output pixels. -/
theorem ce3 :
    resizeOut g2 [1, 128, 524288, 524288] = some [1, 64, 524288, 524288] ∧
    wgCountH vSg32U 64 (524288 * 524288) 65535 = (1, 65535, 131075) ∧
    131075 > limMin.maxWgCount.2.2 := by
  decide

/-- CE4 (F:215 out_pixels >= 1 after a resize). Build: kernel 1 x 3, input 1 x 128 x 64 x 4,
output 1 x 64 x 64 x 2 (AMD rule 3, vSg32U). Resize the input width to 2: output width
(2 - 2 - 1) / 1 + 1 = 0, `pix_pos` fails, and the dispatch has z = 0: nothing runs, nothing
to write (benign). Resize the width to 1: output width -1 (both are rejected by the size check
in calc_out_sizes_hw, outside `ref/`; this is what would follow without it): out_pixels = -64, m_tiles = -1, and
pick_conv2d_wmma_gwg dispatches z = 2^32 - 1 work groups (invalid dispatch); the shader reads
W_out = uint(-1) = 2^32 - 1. -/
def g4 : Graph := mkGraph [1, 128, 64, 4] [1, 64, 64, 2] [64, 128, 1, 3] [1, 1] [0, 0] [1, 1]

theorem ce4 :
    Env g4 ∧ accepted g4 vSg32U = true ∧
    resizeOut g4 [1, 128, 64, 2] = some [1, 64, 64, 0] ∧
    ((shapeAfter g4 vSg32U [1, 128, 64, 2]).map outChecks) = some (false, true, true, true) ∧
    wgCountH vSg32U 64 0 65535 = (1, 1, 0) ∧
    resizeOut g4 [1, 128, 64, 1] = some [1, 64, 64, -1] ∧
    wgCountH vSg32U 64 (mul 64 (-1)) 65535 = (1, 1, 4294967295) ∧
    toU (-1) = 4294967295 := by
  refine ⟨envOf _ (by decide) (by decide) (by decide) (by decide) (by decide) (by decide), ?_⟩
  decide

/-! ### The padded tile range after a resize (G:448-453 in uint32)

The y / z split of F:185-187 dispatches z * y >= m_tiles pixel tiles; the shader computes
tile_m = gl_WorkGroupID.y + gl_WorkGroupID.z * gl_NumWorkGroups.y (G:448) and
tile_m * WG_TILE_M (G:449, G:452) in uint32. Under `Shape.Ok` (pix_le) `Wmma.no_wrap` shows
nothing wraps. After a resize with INT32_MAX < M < 2^32 the padding tiles beyond m_tiles can
reach 2^27, where tile_m * 32 wraps, and such a work group does not return early. -/

/-- uint32 wrap. -/
def u32m (x : Nat) : Nat := x % 4294967296

/-- The output stage of one invocation in uint32 arithmetic: G:441-443 (`W_out`, `M`, `N4`
given as the uint values the shader reads), G:448-453 (tile index, early return, tile
starts), G:420-422 (texel and store guard). `y` is gl_NumWorkGroups.y. Same shape as
`Wmma.storeAt`, which is its unbounded model. -/
def storeAtU (v : Variant) (wout hout n4 y gx gy gz lr lc4 : Nat) : Option (Nat × Nat) :=
  let M := u32m (wout * hout)
  let tile := u32m (gy + u32m (gz * y))
  if M ≤ u32m (tile * v.tileM) then none
  else
    let m := u32m (u32m (v.tileM * tile) + lr)
    let n := u32m (u32m (v.tileN * gx) / 4 + lc4)
    if m < M ∧ n < n4 then some (m, n) else none

/-- The largest tile index of the dispatch, (z - 1) * y + (y - 1) = z * y - 1, has
tile * 32 < 2^32 iff z * y <= 2^27; so the padded dispatch wraps iff z * y > 2^27. -/
theorem tile_wrap_iff (y z : Nat) (hy : 1 ≤ y) (hz : 1 ≤ z) :
    (∀ gy gz, gy < y → gz < z → (gy + gz * y) * 32 < 4294967296) ↔ z * y ≤ 2 ^ 27 := by
  constructor
  · intro h
    have := h (y - 1) (z - 1) (by omega) (by omega)
    have e : y - 1 + (z - 1) * y = z * y - 1 := by
      rw [Nat.sub_mul, Nat.one_mul]
      have := Nat.le_mul_of_pos_left y (show 0 < z by omega)
      omega
    rw [e] at this; omega
  · intro h gy gz hgy hgz
    have := Nat.mul_le_mul_right y (show gz + 1 ≤ z by omega)
    rw [Nat.succ_mul] at this
    omega

/-- A work group whose tile index t is in [2^27, 2^28) behaves exactly like the work group
with tile index t - 2^27: tile_m * 32 and the tile start agree mod 2^32, so both store the
same texels (the second one is a different work group of the same dispatch when
t - 2^27 < z * y). -/
theorem storeAtU_shift (v : Variant) (hv : v ∈ variants) (wout hout n4 y gx gy gz gy' gz' lr lc4 : Nat)
    (ht : u32m (gy + u32m (gz * y)) = u32m (gy' + u32m (gz' * y)) + 2 ^ 27) :
    storeAtU v wout hout n4 y gx gy gz lr lc4 = storeAtU v wout hout n4 y gx gy' gz' lr lc4 := by
  obtain ⟨hM, -, -, -⟩ := variants_tile v hv
  unfold storeAtU
  rw [ht, hM]
  generalize u32m (gy' + u32m (gz' * y)) = t
  have e1 : u32m ((t + 2 ^ 27) * 32) = u32m (t * 32) := by unfold u32m; omega
  have e2 : u32m (32 * (t + 2 ^ 27)) = u32m (32 * t) := by unfold u32m; omega
  dsimp only
  rw [e1, e2]

/-- Without the wrap (z * y <= 2^27) and for M < 2^32, the uint32 output stage is the
unbounded `Wmma.storeAt` on every invocation of the dispatch, whether or not `Shape.Ok` holds
(output channels below 2^31, as E1 gives). -/
theorem storeAtU_eq (v : Variant) (hv : v ∈ variants) (s : Shape) (maxY gx gy gz lr lc4 : Nat)
    (hM : s.M < 2 ^ 32) (hc : s.cout < 2 ^ 31) (hzy : wgZ v s maxY * wgY v s maxY ≤ 2 ^ 27)
    (hg : InGrid v s maxY gx gy gz lr lc4) :
    storeAtU v s.wout s.hout s.n4 (wgY v s maxY) gx gy gz lr lc4 = storeAt v s maxY gx gy gz lr lc4 := by
  obtain ⟨hT, hN, -, -⟩ := variants_tile v hv
  dsimp only [InGrid, wgCount] at hg
  obtain ⟨hgx, hgy, hgz, hlr, hlc⟩ := hg
  have hgz' : gz < wgZ v s maxY := by unfold U32max at hgz; omega
  have hnt : gx < (s.cout + 64 - 1) / 64 := by unfold nTiles at hgx; rw [hN] at hgx; omega
  unfold storeAtU storeAt Shape.M at *
  generalize wgY v s maxY = y at *
  generalize wgZ v s maxY = z at *
  have h1 := Nat.mul_le_mul_right y (show gz + 1 ≤ z by omega)
  rw [Nat.succ_mul] at h1
  rw [hT, hN]
  have e1 : u32m (gz * y) = gz * y := Nat.mod_eq_of_lt (by omega)
  rw [e1]
  have e2 : u32m (gy + gz * y) = gy + gz * y := Nat.mod_eq_of_lt (by omega)
  rw [e2]
  have e3 : u32m ((gy + gz * y) * 32) = (gy + gz * y) * 32 := Nat.mod_eq_of_lt (by omega)
  have e4 : u32m (32 * (gy + gz * y)) = 32 * (gy + gz * y) := Nat.mod_eq_of_lt (by omega)
  have e5 : u32m (32 * (gy + gz * y) + lr) = 32 * (gy + gz * y) + lr := Nat.mod_eq_of_lt (by omega)
  have e6 : u32m (64 * gx) = 64 * gx := Nat.mod_eq_of_lt (by omega)
  have e7 : u32m (64 * gx / 4 + lc4) = 64 * gx / 4 + lc4 := Nat.mod_eq_of_lt (by omega)
  have e8 : u32m (s.wout * s.hout) = s.wout * s.hout := Nat.mod_eq_of_lt hM
  dsimp only
  rw [e3, e4, e5, e6, e7, e8]

/-- So after any resize with M < 2^32 and z * y <= 2^27, each texel is still stored by at most
one invocation (F3 "once", `Wmma.storeAt_inj`, which does not assume `Shape.Ok`) and only
texels of the output (`Wmma.storeAt_range`). CE5 shows the bound z * y <= 2^27 is needed. -/
theorem storeAtU_once (v : Variant) (hv : v ∈ variants) (s : Shape) (maxY : Nat)
    (hM : s.M < 2 ^ 32) (hc : s.cout < 2 ^ 31) (hzy : wgZ v s maxY * wgY v s maxY ≤ 2 ^ 27)
    (gx gy gz lr lc4 gx' gy' gz' lr' lc4' : Nat) (p : Nat × Nat)
    (ha : InGrid v s maxY gx gy gz lr lc4) (hb : InGrid v s maxY gx' gy' gz' lr' lc4')
    (h1 : storeAtU v s.wout s.hout s.n4 (wgY v s maxY) gx gy gz lr lc4 = some p)
    (h2 : storeAtU v s.wout s.hout s.n4 (wgY v s maxY) gx' gy' gz' lr' lc4' = some p) :
    (gx = gx' ∧ gy = gy' ∧ gz = gz' ∧ lr = lr' ∧ lc4 = lc4') ∧ p.1 < s.M ∧ p.2 < s.n4 := by
  rw [storeAtU_eq v hv s maxY gx gy gz lr lc4 hM hc hzy ha] at h1
  rw [storeAtU_eq v hv s maxY gx' gy' gz' lr' lc4' hM hc hzy hb] at h2
  exact ⟨storeAt_inj v hv s maxY gx gy gz lr lc4 gx' gy' gz' lr' lc4' p ha hb h1 h2,
    storeAt_range v s maxY gx gy gz lr lc4 p.1 p.2 h1⟩

/-- CE5 (the padded dispatch wraps the tile index, with M < 2^32). Resize the input of `g2`
(pointwise, built at 12 x 2) to 65408 x 65664 (H x W): the output has
M = 65664 * 65408 = 2^32 - 16384 pixels (fits uint32; > INT32_MAX, so `pix_le` fails),
m_tiles = 134217216, and pick_conv2d_wmma_gwg dispatches (1, 65535, 2049), a valid dispatch
on `limMin`: z * y = 134281215 > 2^27 tiles. Work group (0, 2048, 2048) has
tile_m = 2^27, tile_m * 32 wraps to 0 < M, so it does not return and computes tile 0 again;
its invocation (lr, lc4) = (0, 0) stores texel (0, 0), as does that of work group (0, 0, 0).
In general the 63487 work groups (per x) with tile_m in [2^27, z * y) repeat tiles
0 .. 63486 (`storeAtU_shift`): a second, unsynchronized store of each of those texels by
another work group, breaking F3 (`Wmma.storeAt_inj`: each texel stored once). (Item 8 is
about shared memory inside one work group and is not affected.) Both stores are
computed from the same inputs by the same instructions, so the stored values are the same;
the output is right unless the device's races corrupt a texel. -/
theorem ce5 :
    resizeOut g2 [1, 128, 65408, 65664] = some [1, 64, 65408, 65664] ∧
    ((shapeAfter g2 vSg32U [1, 128, 65408, 65664]).map outChecks) =
      some (true, false, true, true) ∧
    ((shapeAfter g2 vSg32U [1, 128, 65408, 65664]).map fun s => (s.wout, s.hout, s.n4)) =
      some (65664, 65408, 16) ∧
    65664 * 65408 = 2 ^ 32 - 16384 ∧
    wgCountH vSg32U 64 (65408 * 65664) 65535 = (1, 65535, 2049) ∧
    2049 ≤ limMin.maxWgCount.2.2 ∧ 2049 * 65535 > 2 ^ 27 ∧ 2049 * 65535 - 2 ^ 27 = 63487 ∧
    2048 + 2048 * 65535 = 2 ^ 27 ∧ u32m ((2048 + 2048 * 65535) * 32) = 0 ∧
    storeAtU vAmdU 65664 65408 16 65535 0 2048 2048 0 0 = some (0, 0) ∧
    storeAtU vAmdU 65664 65408 16 65535 0 0 0 0 0 = some (0, 0) := by
  decide

/-- CE2 does not wrap: there z * y = 1025 * 65535 <= 2^27. -/
theorem ce2_no_tile_wrap :
    wgCountH vSg32U 64 (46341 * 46341) 65535 = (1, 65535, 1025) ∧ 1025 * 65535 ≤ 2 ^ 27 := by
  decide

/-- At maxComputeWorkGroupCount[1] = 65535 (the Vulkan minimum, and `limMin`), for any output
below 2^32 pixels the padded dispatch reaches tile 2^27 (`tile_wrap_iff`) exactly when
M > 4294901760 = 65536 * 65535. With `wgCountH_eq` this is the host's own dispatch of
pick_conv2d_wmma_gwg (no int64 wrap for M < 2^32). -/
theorem wrap_iff_M (v : Variant) (hv : v ∈ variants) (s : Shape) (hM : s.M < 2 ^ 32) :
    2 ^ 27 < wgZ v s 65535 * wgY v s 65535 ↔ 4294901760 < s.M := by
  obtain ⟨hT, -, -, -⟩ := variants_tile v hv
  unfold wgZ wgY mTiles
  rw [hT]
  generalize s.M = M at *
  rcases Nat.lt_or_ge ((M + 32 - 1) / 32) 65535 with h | h
  · rcases Nat.eq_zero_or_pos ((M + 32 - 1) / 32) with h0 | h0
    · rw [h0]; simp; omega
    · rw [show max (min ((M + 32 - 1) / 32) 65535) 1 = (M + 32 - 1) / 32 by omega]
      generalize hm : (M + 32 - 1) / 32 = a at *
      have : (a + a - 1) / a = 1 := by
        rw [Nat.div_eq_iff (by omega)]; constructor <;> omega
      rw [this]; omega
  · rw [show max (min ((M + 32 - 1) / 32) 65535) 1 = 65535 by omega]
    omega

/-- The smallest output with this wrap at maxComputeWorkGroupCount[1] = 65535: z * y > 2^27
needs z = 2049, i.e. m_tiles > 2048 * 65535, i.e. M > 32 * 2048 * 65535 = 4294901760
(= 65536 * 65535, which itself does not wrap). -/
theorem ce5_threshold :
    wgCountH vSg32U 64 4294901760 65535 = (1, 65535, 2048) ∧ 2048 * 65535 ≤ 2 ^ 27 ∧
    wgCountH vSg32U 64 4294901761 65535 = (1, 65535, 2049) ∧ 2049 * 65535 > 2 ^ 27 := by
  decide

/-- E4 is needed. Weight 4 x 64 x 2^30 x 2^30 (2^68 elements, which cannot exist), input
1 x 64 x 1 x 1, output 1 x 4 x 1 x 1: E1-E3 hold, E4 does not. kernel_h * kernel_w * C4 =
2^64 wraps to 0 in F:173, packed_k4 = 0, and the host accepts (variant_fits, every
safe_downcast); the shader's shape violates `VOk.packed_le`. -/
def gE4 : Graph := mkGraph [1, 64, 1, 1] [1, 4, 1, 1] [4, 64, 1073741824, 1073741824]
  [1, 1] [0, 0] [1, 1]

theorem ceE4 :
    ¬ (gE4.wSizes.foldr (· * ·) 1 ≤ 4611686018427387904) ∧
    (match conv2dWmmaShape gE4 with
     | some sh => variantFits devAmd limMin sh vSg32U && packedK4H vSg32U sh == 0
     | none => false) = true ∧
    ((launch gE4 vSg32U 65535).map fun l =>
      decide (packedK4 vSg32U.toVariant l.shape ≤ I32max / 16 / l.shape.n4)) = some false := by
  decide

/-- What E2 (input H, W >= 1) excludes. Input 1 x 128 x 12 x 0 (no columns), output
1 x 64 x 12 x 2, 1 x 1 kernel, padding (0, 1): nothing in `ref/` checks the input extents,
and the host accepts (AMD rule 3, vSg32U); the shader reads inW = 0, so `inW_pos` fails.
Consequence: every tap fails `uvec2(pos) < in_sizes.xy`, the output is the bias, which is the
conv2d of an input with no columns; the masked fetch reads texel (0, 0, c4), in bounds of any
image that exists (a Vulkan image has extents >= 1). Whether ExecuTorch can hold a tensor with
a 0 extent, and which image it then binds, is outside `ref/`. -/
def gE2 : Graph := mkGraph [1, 128, 12, 0] [1, 64, 12, 2] [64, 128, 1, 1] [1, 1] [0, 1] [1, 1]

theorem ceE2 :
    accepted gE2 vSg32U = true ∧ ((launch gE2 vSg32U 65535).map fun l => l.shape.inW) = some 0 := by
  decide

/-- E3 is needed for D:125 not to overflow (undefined behaviour in C++): with kernel_h = 2^33
(and E4 satisfiable, e.g. weight 2 x 1 x 2^33 x 1) and dilation INT32_MAX the product
(2^33 - 1) * (2^31 - 1) exceeds INT64_MAX; under wrap it is negative and the D:124-131 test
passes. F:227 then rejects the shape (packed_k4 >= 2^33), so this is UB, not acceptance:
graph `gE3` (input 1 x 1 x 1 x 1, output 1 x 2 x 1 x 1, weight 2 x 1 x 2^33 x 1, dilation
(INT32_MAX, 1)) satisfies E4 but not E3, `conv2d_wmma_shape` returns a shape (the wrapped
test passes), and no variant fits. -/
def gE3 : Graph := mkGraph [1, 1, 1, 1] [1, 2, 1, 1] [2, 1, 8589934592, 1] [1, 1] [0, 0]
  [2147483647, 1]

theorem ceE3 :
    (2 ^ 33 - 1) * (2 ^ 31 - 1) > (2 ^ 63 - 1 : Int) ∧
    tapBad (2 ^ 33) 1 1 (2 ^ 31 - 1) = false ∧
    gE3.wSizes.foldr (· * ·) 1 ≤ 4611686018427387904 ∧
    (match conv2dWmmaShape gE3 with
     | some sh => sh.kernelH == 8589934592 && hostVariants.all (fun v => !variantFits devAmd limMin sh v)
     | none => false) = true := by
  decide

/-- E4 does not cover `Conv2dWmmaShape::K()` (F.h:98-100) when the weight is empty. With
weight[0] = 0 the weight has 0 elements, so E4 holds whatever the other three sizes are, and
`select_conv2d_wmma_variant` (D:377, F:262) evaluates `in_channels * kernel_h * kernel_w` in
`rule_matches` (F:99) before `variant_fits` rejects out_channels < 1 (F:215). Weight
0 x 4 x 2^31 x 2^31, input 1 x 4 x 1 x 1, output 1 x 0 x 1 x 1: E1-E4 hold, `conv2d_wmma_shape`
returns a shape (D:124-131: last tap 2^31 - 1, output 1 x 1), K = 2^64 overflows int64 (UB in
C++; 0 under wrap) in the kOther rules (the kPw rules short-circuit on `pointwise()` first),
and no variant fits, so nothing is accepted. Like `ceE3`: UB on a path the host rejects. -/
def gK : Graph := mkGraph [1, 4, 1, 1] [1, 0, 1, 1] [0, 4, 2147483648, 2147483648]
  [1, 1] [0, 0] [1, 1]

theorem ceK :
    Env gK ∧
    (match conv2dWmmaShape gK with
     | some sh =>
        decide (sh.inChannels * sh.kernelH * sh.kernelW > 9223372036854775807) &&
        mul (mul sh.inChannels sh.kernelH) sh.kernelW == 0 &&
        (amdRules.map fun r => r.kind == .other) == [false, false, true, true] &&
        hostVariants.all (fun v => !variantFits devAmd limMin sh v) &&
        selectVariant amdRules devAmd limMin sh == none
     | none => false) = true := by
  refine ⟨envOf _ (by decide) (by decide) (by decide) (by decide) (by decide) (by decide), ?_⟩
  decide

end Host
end Wmma

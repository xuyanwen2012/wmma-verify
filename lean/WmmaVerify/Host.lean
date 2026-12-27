/-
Item 6: the host checks of the conv2d_wmma path, transcribed from
`ref/a6ac00794b/Conv2dWmma.cpp` (D:line) and `Conv2dWmmaFamily.cpp` / `.h` (F:line), and
their soundness for the preconditions the shader proofs assume (`Shape.Ok`, `VOk`).

Arithmetic model.
- C++ `int64_t` arithmetic is modelled with two's complement wrap after every operation
  (`w64`; the semantics of -fwrapv; without it an overflow is undefined behaviour). The
  soundness theorem proves that no operation it relies on wraps under `Env`, so the wrap
  model and the mathematical value agree there; `Resize.lean` uses the wrap model to show
  that one assumption of `Env` (`w_numel`) is needed.
- `/` and `%` on int64 truncate toward zero (`Int.tdiv`, `Int.tmod`).
- `static_cast<uint32_t>` / `<uint64_t>` of an int64 is reduction mod 2^32 / 2^64 (`u32`,
  `u64`); uint32 / uint64 products wrap the same way.
- `utils::safe_downcast<T>` throws when the value is outside T (`i32?`, `u32?`: `none`).
- The graph accessors (`sizes_of`, `get_int_list`, dtype and storage queries) are inputs: a
  `Graph` record holds their results. `sizes_of` is NCHW. `graph.sizes_ubo(t)` is the ivec4
  of the sizes in WHCN order (`sizesUbo`); that and `utils::div_up_4(x) = (x + 3) / 4` are
  ExecuTorch code outside `ref/` (trust points).
- `.at(i)` after a size check is a pattern match on the list (the size check and the access
  together); a list of another length takes the `none` branch exactly as the C++ does.

The shader side: `Launch.shape` is the `Shape` the shader reads from what the host passes
(`in_sizes.xy`, `out_sizes.xyz` UBOs, the push constants stride_h, stride_w, padding_h,
padding_w of G:101-104, the spec constants in_channels, kernel_h, kernel_w, dilation_h,
dilation_w of G:117-121). That the five epilogue spec constants come first in both lists
(D:323, G:112-116) is `append_conv2d_epilogue_spec_vars`, outside `ref/` (trust point).
-/
import WmmaVerify.Dispatch

namespace Wmma
namespace Host

/-! ### Fixed-width integers -/

def I32maxI : Int := 2147483647
/-- int64 two's complement wrap of a mathematical value (2^64 = 18446744073709551616). -/
def w64 (x : Int) : Int :=
  let r := x % 18446744073709551616
  if r < 9223372036854775808 then r else r - 18446744073709551616
def mul (a b : Int) : Int := w64 (a * b)
def add (a b : Int) : Int := w64 (a + b)
def sub (a b : Int) : Int := w64 (a - b)
/-- int64 `/` (truncating). -/
def div (a b : Int) : Int := w64 (Int.tdiv a b)
/-- `static_cast<uint32_t>` of an int64. -/
def u32 (x : Int) : Nat := (x % 4294967296).toNat
/-- `static_cast<uint64_t>` of an int64. -/
def u64 (x : Int) : Nat := (x % 18446744073709551616).toNat
/-- `utils::safe_downcast<int32_t>` (throws outside int32: `none`). -/
def i32? (x : Int) : Option Int := if -2147483648 ≤ x ∧ x ≤ 2147483647 then some x else none
/-- `utils::safe_downcast<uint32_t>`. -/
def u32? (x : Int) : Option Nat := if 0 ≤ x ∧ x ≤ 4294967295 then some x.toNat else none

theorem w64_id {x : Int} (h1 : -9223372036854775808 ≤ x) (h2 : x < 9223372036854775808) :
    w64 x = x := by
  unfold w64; simp only; split <;> omega

/-! ### Graph inputs -/

/-- What `conv2d_wmma_shape` and `add_conv2d_wmma_node` read from the graph. -/
structure Graph where
  /-- `graph.float16_buffers_enabled()` (D:80) -/
  fp16Buffers : Bool
  /-- `graph.val_is_tref(weight_data)` (D:80) -/
  weightTref : Bool
  /-- `dtype_of(in / out / weight_data) == kHalf` (D:81-83) -/
  inHalf : Bool
  outHalf : Bool
  weightHalf : Bool
  /-- `get_bool(args.at(6))`, transposed (D:86) -/
  transposed : Bool
  /-- `get_int(args.at(8))`, groups (D:86) -/
  groups : Int
  /-- `storage_type_of == kTexture3D && is_standard_channels_packed_texture_tensor` (D:89-94) -/
  inTex : Bool
  outTex : Bool
  /-- `sizes_of(in / out / weight_data)`, NCHW (D:95-97) -/
  inSizes : List Int
  outSizes : List Int
  wSizes : List Int
  /-- `val_is_not_none(bias)`, `val_is_tref(bias)`, `dtype_of(bias) == kHalf`,
  `sizes_of(bias)` (D:109-113) -/
  biasPresent : Bool
  biasTref : Bool
  biasHalf : Bool
  biasSizes : List Int
  /-- `get_int_list(args.at(3) / (4) / (5))`: stride, padding, dilation (D:115-117, D:311-313) -/
  stride : List Int
  padding : List Int
  dilation : List Int
  deriving Repr

/-- `Conv2dWmmaShape`, F.h:88-110. -/
structure HShape where
  inChannels : Int
  outChannels : Int
  kernelH : Int
  kernelW : Int
  outPixels : Int
  stride1Padding0 : Bool
  dilation1 : Bool
  deriving Repr, DecidableEq

/-- `int_pair`, D:56-68: both values in [min, INT32_MAX]. -/
def intPair (l : List Int) (min : Int) : Option (Int × Int) :=
  match l with
  | [a, b] => if [a, b].any (fun v => decide (v < min) || decide (v > I32maxI)) then none
              else some (a, b)
  | _ => none

/-- One iteration of the loop D:124-131 (true: reject). `k`, `o` are weight_sizes.at(2 + d),
out_sizes.at(2 + d); `s`, `dl` are stride->at(d), dilation->at(d). -/
def tapBad (k o s dl : Int) : Bool :=
  let lastTap := mul (sub k 1) dl
  decide (lastTap > I32maxI) || decide (add (mul (sub o 1) s) lastTap > I32maxI)

/-- `conv2d_wmma_shape`, D:72-143. -/
def conv2dWmmaShape (g : Graph) : Option HShape :=
  -- D:80-85
  if !g.fp16Buffers || !g.weightTref || !g.inHalf || !g.outHalf || !g.weightHalf then none
  -- D:86-88
  else if g.transposed || g.groups != 1 then none
  -- D:89-94
  else if !g.inTex || !g.outTex then none
  else
  -- D:95-103 (sizes 4, in batch 1, C_in and C_out of the weight)
  match g.inSizes, g.outSizes, g.wSizes with
  | [inN, inC, _inH, _inW], [_outN, outC, outH, outW], [wO, wI, wH, wW] =>
    if inN != 1 || wI != inC || wO != outC then none
    -- D:106-108
    else if wO == 1 && wI == 1 then none
    -- D:109-113
    else if g.biasPresent && (!g.biasTref || !g.biasHalf || g.biasSizes != [wO]) then none
    else
    -- D:115-120
    match intPair g.stride 1, intPair g.padding 0, intPair g.dilation 1 with
    | some st, some pd, some dl =>
      -- D:124-131, d = 0 then d = 1
      if [(wH, outH, st.1, dl.1), (wW, outW, st.2, dl.2)].any
          (fun (k, o, s, d) => tapBad k o s d) then none
      else
      -- D:133-142
      some { inChannels := wI, outChannels := wO, kernelH := wH, kernelW := wW,
             outPixels := mul outH outW,
             stride1Padding0 := st == (1, 1) && pd == (0, 0),
             dilation1 := dl == (1, 1) }
    | _, _, _ => none
  | _, _, _ => none

/-! ### Variants and device -/

/-- `Conv2dWmmaVariant`, F.h:61-80 (the uint32 fields as `Nat`). -/
structure HVariant where
  name : String
  mmaM : Nat
  mmaN : Nat
  mmaK : Nat
  tileM : Nat
  tileN : Nat
  tileK : Nat
  sgX : Nat
  sgY : Nat
  sgSize : Nat
  fragLayout : Bool
  tapUniform : Bool
  deriving Repr, DecidableEq

namespace HVariant
variable (v : HVariant)
/-- F.h:75-77 (uint32) -/
def wgSize : Nat := (v.sgX * v.sgY * v.sgSize) % 4294967296
/-- F:144-154 (uint32; the constants of the three variants are small, see `sharedBytes_eq`) -/
def sharedBytes : Nat :=
  let aSlice := if v.fragLayout then v.tileM * (v.tileK / 8) else v.tileM * ((v.tileK + 8) / 8)
  let bSlice := if v.fragLayout then v.tileK * (v.tileN / 8) else v.tileK * ((v.tileN + 8) / 8)
  (16 * max (2 * aSlice + 2 * bSlice) (v.tileM * v.tileN / 4)) % 4294967296
def toVariant : Variant :=
  { mmaM := v.mmaM, mmaN := v.mmaN, mmaK := v.mmaK, tileM := v.tileM, tileN := v.tileN,
    tileK := v.tileK, sgX := v.sgX, sgY := v.sgY, sgSize := v.sgSize,
    fragLayout := v.fragLayout, tapUniform := v.tapUniform }
end HVariant

/-- The variant table, F:53-60. -/
def hostVariants : List HVariant :=
  [ ⟨"conv2d_wmma_t32x64k32g21s32f32a", 16, 16, 16, 32, 64, 32, 2, 1, 32, false, false⟩,
    ⟨"conv2d_wmma_t32x64k32g21s32f32au", 16, 16, 16, 32, 64, 32, 2, 1, 32, false, true⟩,
    ⟨"conv2d_wmma_t32x64k16g42s16m8flf32au", 8, 16, 16, 32, 64, 16, 4, 2, 16, true, true⟩ ]

/-- The C++ table is the one the shader proofs use (`variants`, from the yaml). -/
theorem hostVariants_eq : hostVariants.map HVariant.toVariant = variants := by decide

theorem toVariant_mem (v : HVariant) (hv : v ∈ hostVariants) : v.toVariant ∈ variants := by
  rw [← hostVariants_eq]; exact List.mem_map_of_mem hv

/-- The host's wg_size and shared_bytes are the shader's (no uint32 wrap). -/
theorem sharedBytes_eq : ∀ v ∈ hostVariants,
    v.wgSize = v.toVariant.wgSize ∧ v.sharedBytes = v.toVariant.hostSharedBytes := by decide

inductive CType | fp16 | fp32 | other
  deriving Repr, DecidableEq

/-- `CoopmatShape` (CoopmatFamily.h, outside `ref/`; the fields F:25-26 reads). -/
structure CoopShape where
  m : Nat
  n : Nat
  k : Nat
  ab : CType
  result : CType
  deriving Repr, DecidableEq

/-- The fields of `CoopmatDeviceKey` that F:18-42 and F:212 read. -/
structure Device where
  shapes : List CoopShape
  coopmat : Bool
  subgroupSizeControl : Bool
  computeRequiredSubgroupSize : Bool
  fullSubgroups : Bool
  vulkanMemoryModel : Bool
  minSubgroupSize : Nat
  maxSubgroupSize : Nat
  maxSharedBytes : Nat
  deriving Repr

/-- `Conv2dWmmaLimits`, F.h:114-120 (filled by D:42-52). -/
structure Limits where
  maxWgInvocations : Nat
  maxWgSizeX : Nat
  maxWgSubgroups : Nat
  maxWgCount : Nat × Nat × Nat
  maxBufferBytes : Nat
  deriving Repr

/-- `has_fp16_shape`, F:18-31. -/
def hasFp16Shape (d : Device) (m n k : Nat) (result : CType) : Bool :=
  d.shapes.any fun s => s.m == m && s.n == n && s.k == k && s.ab == .fp16 && s.result == result

/-- `subgroup_size_available`, F:35-42. -/
def subgroupSizeAvailable (d : Device) (size : Nat) : Bool :=
  d.coopmat && d.subgroupSizeControl && d.computeRequiredSubgroupSize && d.fullSubgroups &&
    d.vulkanMemoryModel && decide (size ≥ d.minSubgroupSize) && decide (size ≤ d.maxSubgroupSize)

/-- `conv2d_wmma_packed_k4`, F:169-176 (`tile_k / 4` is uint32, then int64). -/
def packedK4H (v : HVariant) (s : HShape) : Int :=
  let k4 := mul (mul s.kernelH s.kernelW) (div (add s.inChannels 3) 4)
  let stepK4 : Int := ((v.tileK / 4 : Nat) : Int)
  mul (div (sub (add k4 stepK4) 1) stepK4) stepK4

/-- `conv2d_wmma_wg_count`, F:178-193. -/
def wgCountH (v : HVariant) (outChannels outPixels : Int) (maxY : Nat) : Nat × Nat × Nat :=
  let nTiles := div (sub (add outChannels v.tileN) 1) v.tileN
  let mTiles := div (sub (add outPixels v.tileM) 1) v.tileM
  let y : Int := max (min mTiles maxY) 1
  let z := div (sub (add mTiles y) 1) y
  let mx : Int := 4294967295
  (u32 (min nTiles mx), u32 y, u32 (min z mx))

/-- `conv2d_wmma_variant_fits`, F:195-239. -/
def variantFits (d : Device) (lim : Limits) (s : HShape) (v : HVariant) : Bool :=
  -- F:200-208
  if !hasFp16Shape d v.mmaM v.mmaN v.mmaK .fp32 || !subgroupSizeAvailable d v.sgSize then false
  -- F:209-214
  else if decide (v.wgSize > lim.maxWgInvocations) || decide (v.wgSize > lim.maxWgSizeX) ||
      decide ((v.sgX * v.sgY) % 4294967296 > lim.maxWgSubgroups) ||
      decide (v.sharedBytes > d.maxSharedBytes) then false
  -- F:215-218
  else if decide (s.inChannels < 1) || decide (s.outChannels < 1) || decide (s.outPixels < 1) ||
      decide (s.kernelH < 1) || decide (s.kernelW < 1) then false
  -- F:219-221
  else if v.tapUniform && Int.tmod s.inChannels v.tileK != 0 then false
  else
  -- F:224-230
  let n4 := div (add s.outChannels 3) 4
  let packedK4 := packedK4H v s
  if decide (packedK4 > div (div I32maxI 16) n4) || decide (s.outPixels > I32maxI) ||
      decide ((u64 (mul packedK4 n4) * 32) % 18446744073709551616 > lim.maxBufferBytes) then false
  -- F:232-234
  else if decide (n4 > (lim.maxWgCount.1 : Int)) || decide (packedK4 > (lim.maxWgCount.2.1 : Int))
    then false
  -- F:235-238
  else
  let wc := wgCountH v s.outChannels s.outPixels lim.maxWgCount.2.1
  decide (wc.1 ≤ lim.maxWgCount.1) && decide (wc.2.2 ≤ lim.maxWgCount.2.2)

/-! ### What the host passes to the shaders -/

/-- `graph.sizes_ubo(t)` of a 4-D tensor: ivec4 (W, H, C, N) (outside `ref/`). -/
def sizesUbo : List Int → Int × Int × Int × Int
  | [n, c, h, w] => (w, h, c, n)
  | _ => (0, 0, 0, 0)

/-- The arguments of the two dispatches `add_conv2d_wmma_node` creates. -/
structure Launch where
  /-- `in_sizes`, `out_sizes` UBOs (D:352) -/
  inUbo : Int × Int × Int × Int
  outUbo : Int × Int × Int × Int
  /-- push constant `stride_padding` (D:314-318), read as stride_h, stride_w, padding_h,
  padding_w (G:101-104) -/
  push : Int × Int × Int × Int
  /-- spec constants in_channels, kernel_h, kernel_w, dilation_h, dilation_w (D:324-333,
  G:117-121) -/
  spec : Nat × Nat × Nat × Nat × Nat
  /-- prepack: push constants dims0, dims1.x (D:245-250, P:26-35) and its global grid
  (D:239-243) -/
  packDims0 : Int × Int × Int × Int
  packDims1 : Int
  packGrid : Nat × Nat × Nat
  /-- main dispatch: global grid (D:170-171) and work-group count (D:164-168) -/
  grid : Nat × Nat × Nat
  wgCount : Nat × Nat × Nat
  deriving Repr

/-- `add_conv2d_wmma_node` (D:281-362) with `prepack_conv2d_wmma_weight` (D:229-264) and
`pick_conv2d_wmma_gwg` (D:156-174) on the build-time sizes; `none` if conv2d_wmma_shape is
`none` (VK_CHECK_COND, D:295) or a safe_downcast throws. `maxY` is
`max_compute_workgroup_count()[1]` (D:168; the same value as `limits.max_wg_count[1]`, D:44-49). -/
def launch (g : Graph) (v : HVariant) (maxY : Nat) : Option Launch := do
  let shape ← conv2dWmmaShape g
  let packedK4 := packedK4H v shape
  -- prepack, D:233-250
  let w0 := g.wSizes.getD 0 0
  let n4 := div (add w0 3) 4
  let gx ← u32? n4
  let gy ← u32? packedK4
  let a ← i32? w0
  let b ← i32? (g.wSizes.getD 1 0)
  let c ← i32? (g.wSizes.getD 2 0)
  let e ← i32? (g.wSizes.getD 3 0)
  let p ← i32? packedK4
  -- D:311-318
  let s0 ← i32? (g.stride.getD 0 0)
  let s1 ← i32? (g.stride.getD 1 0)
  let p0 ← i32? (g.padding.getD 0 0)
  let p1 ← i32? (g.padding.getD 1 0)
  -- D:324-333
  let ic ← u32? shape.inChannels
  let kh ← u32? shape.kernelH
  let kw ← u32? shape.kernelW
  let dh ← u32? (g.dilation.getD 0 0)
  let dw ← u32? (g.dilation.getD 1 0)
  -- pick_conv2d_wmma_gwg, D:164-171: size_at(-3) = C, size_at(-2) * size_at(-1) = H * W
  let wc := wgCountH v (g.outSizes.getD 1 0) (mul (g.outSizes.getD 2 0) (g.outSizes.getD 3 0)) maxY
  pure { inUbo := sizesUbo g.inSizes, outUbo := sizesUbo g.outSizes,
         push := (s0, s1, p0, p1), spec := (ic, kh, kw, dh, dw),
         packDims0 := (a, b, c, e), packDims1 := p, packGrid := (gx, gy, 1),
         grid := ((wc.1 * v.wgSize) % 4294967296, wc.2.1, wc.2.2), wgCount := wc }

/-- The shape the shader reads (G:441-444 `uint(out_sizes.x)`, `uint(out_sizes.y)`,
`div_up_4(out_sizes.z)`; G:265 / G:300 `uvec2(in_sizes.xy)`; the int push constants and
the uint spec constants). `toU` is the int -> uint reinterpretation. -/
def Launch.shape (l : Launch) : Shape :=
  { inW := toU l.inUbo.1, inH := toU l.inUbo.2.1, cin := l.spec.1,
    wout := toU l.outUbo.1, hout := toU l.outUbo.2.1, cout := toU l.outUbo.2.2.1,
    kh := l.spec.2.1, kw := l.spec.2.2.1,
    sw := toU l.push.2.1, sh := toU l.push.1, pw := toU l.push.2.2.2, ph := toU l.push.2.2.1,
    dw := l.spec.2.2.2.2, dh := l.spec.2.2.2.1 }

/-! ### Environment assumptions -/

/-- What the soundness theorem assumes beyond the host's own checks (each is used; see
`docs/FINDINGS-item6.md` for where it comes from and what breaks without it). -/
structure Env (g : Graph) : Prop where
  /-- E1: input and output sizes fit the int32 sizes UBOs and are not negative. -/
  in_sizes : ∀ x ∈ g.inSizes, 0 ≤ x ∧ x ≤ I32maxI
  out_sizes : ∀ x ∈ g.outSizes, 0 ≤ x ∧ x ≤ I32maxI
  /-- E2: the input has width and height >= 1 (an assumption on ExecuTorch tensors, outside
  `ref/`; Vulkan's image-extent rule bounds the image, not the sizes UBO; `ceE2`). -/
  in_hw : ∀ n c h w, g.inSizes = [n, c, h, w] → 1 ≤ h ∧ 1 ≤ w
  /-- E3: every weight size is in [0, 2^32) (no int64 overflow in D:125). -/
  w_sizes : ∀ x ∈ g.wSizes, 0 ≤ x ∧ x < 4294967296
  /-- E4: the weight has at most 2^62 elements (no int64 overflow in F:172-173). -/
  w_numel : g.wSizes.foldr (· * ·) 1 ≤ 4611686018427387904

/-! ### No int64 overflow, and the transcription in mathematical form -/

theorem i32?_of {x : Int} (h1 : -2147483648 ≤ x) (h2 : x ≤ 2147483647) : i32? x = some x := by
  unfold i32?; simp [h1, h2]

theorem u32?_of (n : Nat) (h : n ≤ 4294967295) : u32? (n : Int) = some n := by
  unfold u32?; simp; omega

theorem u32_nat (n : Nat) (h : n ≤ 4294967295) : u32 (n : Int) = n := by
  unfold u32; omega

theorem toU_nat (n : Nat) (h : n ≤ 4294967295) : toU (n : Int) = n := by
  unfold toU; omega

theorem intPair_some {l : List Int} {mn : Int} {p : Int × Int} (h : intPair l mn = some p) :
    l = [p.1, p.2] ∧ mn ≤ p.1 ∧ p.1 ≤ I32maxI ∧ mn ≤ p.2 ∧ p.2 ≤ I32maxI := by
  unfold intPair at h
  split at h
  · split at h
    · cases h
    · rename_i a b _ hb
      cases h
      simp [I32maxI] at hb ⊢
      omega
  · cases h

/-- The loop body of D:124-131 does not overflow int64 for sizes in the `Env` ranges: the wrap
model equals the mathematical value of the C++ test. (The sum of D:127 is evaluated only when
the first test is false; it does not overflow then either, `a5`.) -/
theorem tapBad_eq (k o s d : Nat) (hk : k < 4294967296) (ho : o ≤ 2147483647)
    (hs : 1 ≤ s ∧ s ≤ 2147483647) (hd : 1 ≤ d ∧ d ≤ 2147483647) :
    tapBad k o s d =
      (decide (((k : Int) - 1) * d > I32maxI) ||
        decide (((o : Int) - 1) * s + ((k : Int) - 1) * d > I32maxI)) := by
  have hkd := Nat.mul_le_mul (show k ≤ 4294967295 by omega) hd.2
  have hos := Nat.mul_le_mul ho hs.2
  have e1 : ((k : Int) - 1) * d = ((k * d : Nat) : Int) - d := by
    rw [Int.sub_mul, Int.one_mul, Int.natCast_mul]
  have e2 : ((o : Int) - 1) * s = ((o * s : Nat) : Int) - s := by
    rw [Int.sub_mul, Int.one_mul, Int.natCast_mul]
  have a1 : w64 ((k : Int) - 1) = (k : Int) - 1 := w64_id (by omega) (by omega)
  have a2 : w64 (((k : Int) - 1) * d) = ((k : Int) - 1) * d :=
    w64_id (by rw [e1]; omega) (by rw [e1]; omega)
  have a3 : w64 ((o : Int) - 1) = (o : Int) - 1 := w64_id (by omega) (by omega)
  have a4 : w64 (((o : Int) - 1) * s) = ((o : Int) - 1) * s :=
    w64_id (by rw [e2]; omega) (by rw [e2]; omega)
  unfold tapBad mul sub add
  simp only [a1, a2, a3, a4]
  by_cases h : ((k : Int) - 1) * d > I32maxI
  · simp [h]
  · have a5 : w64 (((o : Int) - 1) * s + ((k : Int) - 1) * d) =
        ((o : Int) - 1) * s + ((k : Int) - 1) * d := by
      unfold I32maxI at h; rw [e1, e2] at *; exact w64_id (by omega) (by omega)
    rw [a5]

/-- D:138 does not overflow: out_pixels = H * W. -/
theorem mul_pix (h w : Nat) (hh : h ≤ 2147483647) (hw : w ≤ 2147483647) :
    mul (h : Int) w = ((h * w : Nat) : Int) := by
  have := Nat.mul_le_mul hh hw
  unfold mul; rw [← Int.natCast_mul]; exact w64_id (by omega) (by omega)

/-- What `conv2d_wmma_shape` returning `some` gives, for a graph in `Env`: the sizes are
natural numbers, the stride / padding / dilation lists passed `int_pair`, and both iterations
of D:124-131 passed. -/
theorem shape_decode (g : Graph) (E : Env g) (sh : HShape) (hs : conv2dWmmaShape g = some sh) :
    ∃ inC inH inW outN outC outH outW kh kw : Nat, ∃ st pd dl : Int × Int,
      g.inSizes = [1, (inC : Int), inH, inW] ∧ g.outSizes = [(outN : Int), outC, outH, outW] ∧
      g.wSizes = [(outC : Int), inC, kh, kw] ∧
      intPair g.stride 1 = some st ∧ intPair g.padding 0 = some pd ∧
      intPair g.dilation 1 = some dl ∧
      tapBad kh outH st.1 dl.1 = false ∧ tapBad kw outW st.2 dl.2 = false ∧
      sh.inChannels = inC ∧ sh.outChannels = outC ∧ sh.kernelH = kh ∧ sh.kernelW = kw ∧
      sh.outPixels = mul outH outW := by
  unfold conv2dWmmaShape at hs
  split at hs; · cases hs
  split at hs; · cases hs
  split at hs; · cases hs
  split at hs
  · rename_i inN inC inH inW outN outC outH outW wO wI wH wW hi ho hw
    split at hs; · cases hs
    rename_i h1
    split at hs; · cases hs
    split at hs; · cases hs
    split at hs
    · rename_i st pd dl hst hpd hdl
      split at hs; · cases hs
      rename_i htap
      cases hs
      have Ei := E.in_sizes; have Eo := E.out_sizes; have Ew := E.w_sizes
      rw [hi] at Ei; rw [ho] at Eo; rw [hw] at Ew
      simp only [List.mem_cons, List.mem_nil_iff, forall_eq_or_imp, or_false, forall_eq] at Ei Eo Ew
      simp only [bne_iff_ne, ne_eq, Bool.or_eq_true, not_or, Decidable.not_not] at h1
      obtain ⟨⟨rfl, rfl⟩, rfl⟩ := h1
      obtain ⟨inC', rfl⟩ := Int.eq_ofNat_of_zero_le Ei.2.1.1
      obtain ⟨inH', rfl⟩ := Int.eq_ofNat_of_zero_le Ei.2.2.1.1
      obtain ⟨inW', rfl⟩ := Int.eq_ofNat_of_zero_le Ei.2.2.2.1
      obtain ⟨outN', rfl⟩ := Int.eq_ofNat_of_zero_le Eo.1.1
      obtain ⟨outC', rfl⟩ := Int.eq_ofNat_of_zero_le Eo.2.1.1
      obtain ⟨outH', rfl⟩ := Int.eq_ofNat_of_zero_le Eo.2.2.1.1
      obtain ⟨outW', rfl⟩ := Int.eq_ofNat_of_zero_le Eo.2.2.2.1
      obtain ⟨kh, rfl⟩ := Int.eq_ofNat_of_zero_le Ew.2.2.1.1
      obtain ⟨kw, rfl⟩ := Int.eq_ofNat_of_zero_le Ew.2.2.2.1
      simp only [List.any_cons, List.any_nil, Bool.or_false, Bool.or_eq_true, not_or,
        Bool.not_eq_true] at htap
      refine ⟨inC', inH', inW', outN', outC', outH', outW', kh, kw, st, pd, dl, hi, ho, hw,
        hst, hpd, hdl, htap.1, htap.2, ?_, ?_, ?_, ?_, ?_⟩ <;> dsimp only
    · cases hs
  · cases hs

/-- `tile_k / 4` of the three variants. -/
theorem step_cases : ∀ v ∈ hostVariants, v.tileK / 4 = 8 ∨ v.tileK / 4 = 4 := by decide

/-- A natural number below 2^63 does not wrap. -/
theorem w64_nat (n : Nat) (h : n < 9223372036854775808) : w64 (n : Int) = n :=
  w64_id (by omega) (by omega)

/-- F:169-176 does not overflow int64 (given D:124-131, F:215 and E4) and equals `packedK4`
of `Shape.lean`. -/
theorem packedK4H_eq (v : HVariant) (hv : v ∈ hostVariants) (sh : HShape) (inC kh kw : Nat)
    (hc : sh.inChannels = inC) (hkh : sh.kernelH = kh) (hkw : sh.kernelW = kw)
    (hc1 : 1 ≤ inC) (hkh1 : 1 ≤ kh) (hkw1 : 1 ≤ kw) (hkh2 : kh ≤ 2147483648)
    (hkw2 : kw ≤ 2147483648) (hn : kh * kw * inC ≤ 4611686018427387904) :
    packedK4H v sh =
      (((kh * kw * ((inC + 3) / 4) + v.tileK / 4 - 1) / (v.tileK / 4) * (v.tileK / 4) : Nat) : Int) := by
  have hst := step_cases v hv
  unfold packedK4H mul div add sub
  rw [hc, hkh, hkw]
  simp only []
  generalize v.tileK / 4 = st at *
  clear hv hc hkh hkw
  have hkk := Nat.mul_le_mul hkh2 hkw2
  have hk1 : 1 ≤ kh * kw := Nat.mul_le_mul hkh1 hkw1
  have hcn : inC ≤ 4611686018427387904 := by
    have := Nat.le_mul_of_pos_left inC hk1; omega
  have hc4 : kh * kw * ((inC + 3) / 4) ≤ kh * kw * inC := Nat.mul_le_mul_left _ (by omega)
  generalize hX : kh * kw * ((inC + 3) / 4) = X at hc4
  have hX' : X ≤ 4611686018427387904 := by omega
  have hq := Nat.div_mul_le_self (X + st - 1) st
  have hd := Nat.div_le_self (X + st - 1) st
  rw [show ((inC : Int) + 3) = ((inC + 3 : Nat) : Int) by omega, w64_nat _ (by omega),
    show ((inC + 3 : Nat) : Int).tdiv 4 = ((inC + 3) / 4 : Nat) by
      rw [Int.tdiv_eq_ediv_of_nonneg (by omega)]; omega, w64_nat _ (by omega), ← Int.natCast_mul,
    w64_nat _ (by omega), ← Int.natCast_mul, hX, w64_nat _ (by omega), ← Int.natCast_add,
    w64_nat _ (by omega), show ((X + st : Nat) : Int) - 1 = ((X + st - 1 : Nat) : Int) by omega,
    w64_nat _ (by omega), ← Int.ofNat_tdiv, w64_nat _ (by omega), ← Int.natCast_mul,
    w64_nat _ (by omega)]

/-- What `conv2d_wmma_variant_fits` returning true gives about the shape (F:215-238). -/
theorem fits_decode (d : Device) (lim : Limits) (sh : HShape) (v : HVariant)
    (h : variantFits d lim sh v = true) :
    1 ≤ sh.inChannels ∧ 1 ≤ sh.outChannels ∧ 1 ≤ sh.outPixels ∧ 1 ≤ sh.kernelH ∧
    1 ≤ sh.kernelW ∧ (v.tapUniform = true → Int.tmod sh.inChannels v.tileK = 0) ∧
    packedK4H v sh ≤ div (div I32maxI 16) (div (add sh.outChannels 3) 4) ∧
    sh.outPixels ≤ I32maxI ∧
    (wgCountH v sh.outChannels sh.outPixels lim.maxWgCount.2.1).1 ≤ lim.maxWgCount.1 ∧
    (wgCountH v sh.outChannels sh.outPixels lim.maxWgCount.2.1).2.2 ≤ lim.maxWgCount.2.2 := by
  unfold variantFits at h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  rename_i h3
  split at h; · cases h
  rename_i h4
  simp only [] at h
  split at h; · cases h
  rename_i h5
  split at h; · cases h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, Int.not_lt] at h3 h5
  simp only [Bool.and_eq_true, bne_iff_ne, ne_eq, not_and, Decidable.not_not] at h4
  simp only [gt_iff_lt] at h5
  exact ⟨h3.1.1.1.1, h3.1.1.1.2, h3.1.1.2, h3.1.2, h3.2, h4, h5.1.1, h5.1.2, h.1, h.2⟩

/-- `(a + b - 1) / b` in int64 (F:175, F:183, F:184, F:187) does not wrap for a + b < 2^63. -/
theorem divUp_eq (a b : Nat) (hb : 0 < b) (h : a + b ≤ 9223372036854775807) :
    div (sub (add (a : Int) (b : Int)) 1) (b : Int) = (((a + b - 1) / b : Nat) : Int) := by
  have := Nat.div_le_self (a + b - 1) b
  unfold div sub add
  rw [← Int.natCast_add, w64_nat _ (by omega),
    show ((a + b : Nat) : Int) - 1 = ((a + b - 1 : Nat) : Int) by omega, w64_nat _ (by omega),
    ← Int.ofNat_tdiv, w64_nat _ (by omega)]

/-- F:178-193 does not wrap for the sizes of an accepted shape (and for any pixel count below
2^32, as after a resize), and is `wgCount` of `Dispatch.lean` (the uint32 casts are exact). -/
theorem wgCountH_eq (v : HVariant) (hv : v ∈ hostVariants) (c m maxY : Nat)
    (hc : c ≤ 2147483647) (hm : m ≤ 4294967295) (hY : maxY ≤ U32max) (s : Shape)
    (hsc : s.cout = c) (hsm : s.M = m) :
    wgCountH v c m maxY = wgCount v.toVariant s maxY := by
  have hT : v.tileN = 64 ∧ v.tileM = 32 := by
    simp only [hostVariants, List.mem_cons, List.mem_nil_iff, or_false] at hv
    rcases hv with rfl | rfl | rfl <;> decide
  unfold wgCountH wgCount wgZ wgY mTiles nTiles
  simp only [HVariant.toVariant, hsc, hsm]
  rw [divUp_eq c v.tileN (by omega) (by omega), divUp_eq m v.tileM (by omega) (by omega)]
  have hmt := Nat.div_le_self (m + v.tileM - 1) v.tileM
  have hnt := Nat.div_le_self (c + v.tileN - 1) v.tileN
  generalize (m + v.tileM - 1) / v.tileM = mt at *
  generalize (c + v.tileN - 1) / v.tileN = nt at *
  have hy : (max (min (mt : Int) (maxY : Int)) 1 : Int) = ((max (min mt maxY) 1 : Nat) : Int) := by
    omega
  rw [hy, divUp_eq mt _ (by omega) (by unfold U32max at hY; omega)]
  have hyU : max (min mt maxY) 1 ≤ U32max := by unfold U32max at *; omega
  generalize max (min mt maxY) 1 = y at *
  have hz := Nat.div_le_self (mt + y - 1) y
  generalize (mt + y - 1) / y = z at *
  unfold U32max at *
  simp only [Prod.mk.injEq]
  refine ⟨?_, ?_, ?_⟩ <;> unfold u32 <;> omega

/-- The field correspondence: for each `Shape` field, the graph value (NCHW `sizes_of`, the
int lists) it is, and how the shader reads it; and the arguments of the two dispatches in the
terms of `Shape.lean` / `Dispatch.lean`. -/
structure Corresponds (g : Graph) (v : HVariant) (maxY : Nat) (l : Launch) : Prop where
  inW : (l.shape.inW : Int) = g.inSizes.getD 3 0 ∧ l.inUbo.1 = l.shape.inW
  inH : (l.shape.inH : Int) = g.inSizes.getD 2 0 ∧ l.inUbo.2.1 = l.shape.inH
  cin : (l.shape.cin : Int) = g.wSizes.getD 1 0 ∧ (l.shape.cin : Int) = g.inSizes.getD 1 0
  wout : (l.shape.wout : Int) = g.outSizes.getD 3 0 ∧ l.outUbo.1 = l.shape.wout
  hout : (l.shape.hout : Int) = g.outSizes.getD 2 0 ∧ l.outUbo.2.1 = l.shape.hout
  cout : (l.shape.cout : Int) = g.outSizes.getD 1 0 ∧ (l.shape.cout : Int) = g.wSizes.getD 0 0 ∧
    l.outUbo.2.2.1 = l.shape.cout
  kh : (l.shape.kh : Int) = g.wSizes.getD 2 0
  kw : (l.shape.kw : Int) = g.wSizes.getD 3 0
  sh : (l.shape.sh : Int) = g.stride.getD 0 0 ∧ l.push.1 = l.shape.sh
  sw : (l.shape.sw : Int) = g.stride.getD 1 0 ∧ l.push.2.1 = l.shape.sw
  ph : (l.shape.ph : Int) = g.padding.getD 0 0 ∧ l.push.2.2.1 = l.shape.ph
  pw : (l.shape.pw : Int) = g.padding.getD 1 0 ∧ l.push.2.2.2 = l.shape.pw
  dh : (l.shape.dh : Int) = g.dilation.getD 0 0
  dw : (l.shape.dw : Int) = g.dilation.getD 1 0
  pack : l.packDims0 = ((l.shape.cout : Int), (l.shape.cin : Int), (l.shape.kh : Int),
      (l.shape.kw : Int)) ∧
    l.packDims1 = packedK4 v.toVariant l.shape ∧
    l.packGrid = (l.shape.n4, packedK4 v.toVariant l.shape, 1)
  wg : l.wgCount = wgCount v.toVariant l.shape maxY ∧
    l.grid = ((wgCount v.toVariant l.shape maxY).1 * v.toVariant.wgSize,
      (wgCount v.toVariant l.shape maxY).2.1, (wgCount v.toVariant l.shape maxY).2.2)

/-- (k - 1) * d with k >= 1, in Int and in Nat. -/
theorem sub1_mul (k d : Nat) (hk : 1 ≤ k) : ((k : Int) - 1) * d = (((k - 1) * d : Nat) : Int) := by
  rw [show (k : Int) - 1 = ((k - 1 : Nat) : Int) by omega, Int.natCast_mul]

/-- Soundness of the host checks (item 6). For a graph in `Env`, one of the three variants,
and a device whose `max_wg_count[1]` is a uint32: if `conv2d_wmma_shape` returns a shape and
`conv2d_wmma_variant_fits` accepts it, then `add_conv2d_wmma_node` does not throw in a
safe_downcast, the shape the shader reads satisfies `Shape.Ok` and `VOk` (the hypotheses of
`wg_conv`, `races`, `no_wrap`, `weight_reads_inBounds`, `src_inBounds`, `kAxis_no_wrap`), and
`Corresponds` relates each of its fields to the graph and the two dispatches to
`packedK4` / `wgCount`. No int64 operation used on the way wraps. -/
theorem host_sound (g : Graph) (d : Device) (lim : Limits) (v : HVariant)
    (hv : v ∈ hostVariants) (E : Env g) (hY : lim.maxWgCount.2.1 ≤ U32max) (sh : HShape)
    (hs : conv2dWmmaShape g = some sh) (hf : variantFits d lim sh v = true) :
    ∃ l, launch g v lim.maxWgCount.2.1 = some l ∧ Corresponds g v lim.maxWgCount.2.1 l ∧
      l.shape.Ok ∧ VOk v.toVariant l.shape := by
  obtain ⟨inC, inH, inW, outN, outC, outH, outW, kh, kw, ⟨s0, s1⟩, ⟨p0, p1⟩, ⟨d0, d1⟩,
    hi, ho, hw, hst, hpd, hdl, ht0, ht1, e1, e2, e3, e4, e5⟩ := shape_decode g E sh hs
  obtain ⟨hstl, hs0, hs0', hs1, hs1'⟩ := intPair_some hst
  obtain ⟨hpdl, hp0, hp0', hp1, hp1'⟩ := intPair_some hpd
  obtain ⟨hdll, hd0, hd0', hd1, hd1'⟩ := intPair_some hdl
  dsimp only at *
  obtain ⟨s0, rfl⟩ := Int.eq_ofNat_of_zero_le (show 0 ≤ s0 by omega)
  obtain ⟨s1, rfl⟩ := Int.eq_ofNat_of_zero_le (show 0 ≤ s1 by omega)
  obtain ⟨p0, rfl⟩ := Int.eq_ofNat_of_zero_le hp0
  obtain ⟨p1, rfl⟩ := Int.eq_ofNat_of_zero_le hp1
  obtain ⟨d0, rfl⟩ := Int.eq_ofNat_of_zero_le (show 0 ≤ d0 by omega)
  obtain ⟨d1, rfl⟩ := Int.eq_ofNat_of_zero_le (show 0 ≤ d1 by omega)
  unfold I32maxI at *
  -- Env
  have Ei := E.in_sizes; have Eo := E.out_sizes; have Ew := E.w_sizes; have En := E.w_numel
  have Ehw := E.in_hw _ _ _ _ hi
  rw [hi] at Ei; rw [ho] at Eo; rw [hw] at Ew En
  simp only [List.mem_cons, List.mem_nil_iff, forall_eq_or_imp, or_false, forall_eq,
    List.foldr_cons, List.foldr_nil, Int.mul_one] at Ei Eo Ew En
  unfold I32maxI at Ei Eo
  -- variant_fits
  obtain ⟨f1, f2, f3, f4, f5, f6, f7, f8, f9, f10⟩ := fits_decode d lim sh v hf
  rw [e5, mul_pix outH outW (by omega) (by omega)] at f3 f8 f9 f10
  simp only [e1, e2, e3, e4] at f1 f2 f4 f5 f6 f7 f9 f10
  unfold I32maxI at f8
  -- D:124-131
  rw [tapBad_eq kh outH s0 d0 (by omega) (by omega) (by omega) (by omega)] at ht0
  rw [tapBad_eq kw outW s1 d1 (by omega) (by omega) (by omega) (by omega)] at ht1
  simp only [Bool.or_eq_false_iff, decide_eq_false_iff_not, Int.not_lt, gt_iff_lt] at ht0 ht1
  simp only [I32maxI] at ht0 ht1 f7
  have hkh1 : 1 ≤ kh := by omega
  have hkw1 : 1 ≤ kw := by omega
  have hoh1 : 1 ≤ outH ∧ 1 ≤ outW := by
    have : 1 ≤ outH * outW := by omega
    exact ⟨Nat.pos_of_mul_pos_right this, Nat.pos_of_mul_pos_left this⟩
  rw [sub1_mul kh d0 hkh1, sub1_mul outH s0 hoh1.1] at ht0
  rw [sub1_mul kw d1 hkw1, sub1_mul outW s1 hoh1.2] at ht1
  have hkh2 : kh - 1 ≤ (kh - 1) * d0 := Nat.le_mul_of_pos_right _ (by omega)
  have hkw2 : kw - 1 ≤ (kw - 1) * d1 := Nat.le_mul_of_pos_right _ (by omega)
  -- E4
  have hnum : kh * kw * inC ≤ 4611686018427387904 := by
    have : kh * kw * inC ≤ outC * (inC * (kh * kw)) := by
      rw [Nat.mul_comm (kh * kw) inC]; exact Nat.le_mul_of_pos_left _ (by omega)
    have h' : ((outC * (inC * (kh * kw)) : Nat) : Int) ≤ 4611686018427387904 := by
      simp only [Int.natCast_mul] at En ⊢; exact En
    omega
  -- F:169-176 and F:227
  have hP := packedK4H_eq v hv sh inC kh kw e1 e3 e4 (by omega) hkh1 hkw1 (by omega) (by omega) hnum
  have hn4 : div (add (outC : Int) 3) 4 = (((outC + 3) / 4 : Nat) : Int) := by
    unfold div add
    rw [show (outC : Int) + 3 = ((outC + 3 : Nat) : Int) by omega, w64_nat _ (by omega),
      show ((outC + 3 : Nat) : Int).tdiv 4 = ((outC + 3) / 4 : Nat) by
        rw [Int.tdiv_eq_ediv_of_nonneg (by omega)]; omega, w64_nat _ (by omega)]
  have hlim : ∀ n : Nat, div (div 2147483647 16) (n : Int) = ((134217727 / n : Nat) : Int) := by
    intro n
    have : div 2147483647 16 = ((134217727 : Nat) : Int) := by decide
    rw [this]; unfold div; rw [← Int.ofNat_tdiv]
    have := Nat.div_le_self 134217727 n
    exact w64_nat _ (by omega)
  rw [hP, hn4, hlim] at f7
  have f7' : (kh * kw * ((inC + 3) / 4) + v.tileK / 4 - 1) / (v.tileK / 4) * (v.tileK / 4) ≤
      134217727 / ((outC + 3) / 4) := by omega
  have hX1 : kh ≤ kh * kw * ((inC + 3) / 4) :=
    Nat.le_trans (Nat.le_mul_of_pos_right kh (by omega)) (Nat.le_mul_of_pos_right _ (by omega))
  have hX2 : kh * kw * ((inC + 3) / 4) ≤
      (kh * kw * ((inC + 3) / 4) + v.tileK / 4 - 1) / (v.tileK / 4) * (v.tileK / 4) := by
    rcases step_cases v hv with h | h <;> rw [h] <;> omega
  have hX3 : kw ≤ kh * kw * ((inC + 3) / 4) :=
    Nat.le_trans (Nat.le_mul_of_pos_left kw (by omega)) (Nat.le_mul_of_pos_right _ (by omega))
  have hX4 := Nat.div_le_self 134217727 ((outC + 3) / 4)
  -- the launch
  unfold launch
  simp only [hs, Option.pure_def, Option.bind_eq_bind, Option.bind, hP, hw, hi, ho, hstl,
    hpdl, hdll, e1, e3, e4, List.getD_cons_zero, List.getD_cons_succ, hn4,
    mul_pix outH outW (by omega) (by omega)]
  simp (disch := omega) only [i32?_of, u32?_of]
  refine ⟨_, rfl, ?_⟩
  simp (disch := omega) only [Launch.shape, sizesUbo, toU_nat]
  have hcomm := Nat.mul_comm outH outW
  have hOk : (Shape.mk inW inH inC outW outH outC kh kw s1 s0 p1 p0 d1 d0).Ok := by
    constructor <;> simp only [I32max] <;> omega
  have hVOk : VOk v.toVariant (Shape.mk inW inH inC outW outH outC kh kw s1 s0 p1 p0 d1 d0) := by
    constructor
    · intro hu
      have h6 := f6 hu
      rw [Int.tmod_eq_emod_of_nonneg (by omega), ← Int.natCast_emod] at h6
      simp only [HVariant.toVariant]; omega
    · simp only [packedK4, Shape.k4, Shape.taps, Shape.c4n, Shape.n4, HVariant.toVariant,
        show I32max / 16 = 134217727 by decide]
      exact f7'
  refine ⟨?_, hOk, hVOk⟩
  have hvm := toVariant_mem v hv
  have hwg := wgCountH_eq v hv outC (outH * outW) lim.maxWgCount.2.1 (by omega) (by omega) hY
    (Shape.mk inW inH inC outW outH outC kh kw s1 s0 p1 p0 d1 d0) rfl (by simp only [Shape.M]; omega)
  have hnt := nTiles_le v.toVariant hvm _ hOk hVOk
  obtain ⟨-, -, -, hW⟩ := variants_tile v.toVariant hvm
  have hwgs := (sharedBytes_eq v hv).1
  rw [hwg]
  refine ⟨⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_⟩, ⟨?_, ?_, ?_⟩, ?_, ?_, ⟨?_, ?_⟩, ⟨?_, ?_⟩,
    ⟨?_, ?_⟩, ⟨?_, ?_⟩, ?_, ?_, ⟨?_, ?_, ?_⟩, ⟨?_, ?_⟩⟩ <;>
    simp (disch := omega) only [Launch.shape, toU_nat, hi, ho, hw, hstl, hpdl, hdll,
      List.getD_cons_zero, List.getD_cons_succ]
  · rfl
  · rfl
  · rw [hwgs]
    have : (wgCount v.toVariant (Shape.mk inW inH inC outW outH outC kh kw s1 s0 p1 p0 d1 d0)
        lim.maxWgCount.2.1).1 * v.toVariant.wgSize ≤ 2 ^ 23 * 128 := by
      apply Nat.mul_le_mul _ hW; unfold wgCount; simp only; omega
    rw [Nat.mod_eq_of_lt (by omega)]

end Host
end Wmma

/-
Runtime shape of a conv2d dispatch, the host checks it passed (scope H1-H8), and the
specification the gather is checked against: the GEMM view of conv2d (G:14-28).

32-bit model: shader `uint` and `int` values are modelled as `Nat` and `Int`. The theorems
of `Gather.lean` and `Dispatch.lean` show that every intermediate the shader computes stays
inside its 32-bit range under these checks, so the unbounded model equals the 32-bit one.
The one place where wrap-around is relied on, `uint(int)` of a possibly negative position
(G:265, G:300), is modelled exactly by `toU`.
-/
import WmmaVerify.Variant

namespace Wmma

def I32max : Nat := 2 ^ 31 - 1
def U32max : Nat := 2 ^ 32 - 1

/-- `uint(x)` of an `int`: two's complement reinterpretation. -/
def toU (x : Int) : Nat := (x % 2 ^ 32).toNat

/-- The key fact about the shader's `lessThan(uvec2(pos), uvec2(in_sizes.xy))` test: on an
int32 position it is exactly `0 <= pos < size`, since a negative position becomes >= 2^31. -/
theorem toU_lt_iff (x : Int) (w : Nat) (h1 : -2 ^ 31 ≤ x) (h2 : x < 2 ^ 31) (hw : w < 2 ^ 31) :
    toU x < w ↔ 0 ≤ x ∧ x < w := by
  unfold toU; omega

/-- Shape values of one conv2d (batch 1, groups 1; H1). Sizes in elements. `inW`/`inH` are
`in_sizes.xy`, `wout`/`hout` are `out_sizes.xy`. -/
structure Shape where
  inW : Nat
  inH : Nat
  cin : Nat
  wout : Nat
  hout : Nat
  cout : Nat
  kh : Nat
  kw : Nat
  sw : Nat
  sh : Nat
  pw : Nat
  ph : Nat
  dw : Nat
  dh : Nat
  deriving Repr

namespace Shape

variable (s : Shape)

/-- G:147 -/
def c4n : Nat := (s.cin + 3) / 4
/-- G:148 -/
def taps : Nat := s.kh * s.kw
/-- G:442 -/
def M : Nat := s.wout * s.hout
/-- G:443 (`div_up_4(out_sizes.z)`, with `out_sizes.z = cout`, H1) -/
def n4 : Nat := (s.cout + 3) / 4
/-- G:444 -/
def k4 : Nat := s.taps * s.c4n

/-- Host checks that do not depend on the variant (D:86-131, F:215; H1, H2, H4, H5). -/
structure Ok : Prop where
  /-- F:215 -/
  cin_pos : 1 ≤ s.cin
  cout_pos : 1 ≤ s.cout
  pix_pos : 1 ≤ s.wout * s.hout
  kh_pos : 1 ≤ s.kh
  kw_pos : 1 ≤ s.kw
  /-- D:115-117 (`int_pair` minimum and int32 maximum) -/
  sw_pos : 1 ≤ s.sw
  sh_pos : 1 ≤ s.sh
  dw_pos : 1 ≤ s.dw
  dh_pos : 1 ≤ s.dh
  pw_le : s.pw ≤ I32max
  ph_le : s.ph ≤ I32max
  /-- D:124-131: the last tap and the last output position fit int32, per axis. -/
  tapw_le : (s.kw - 1) * s.dw ≤ I32max
  taph_le : (s.kh - 1) * s.dh ≤ I32max
  posw_le : (s.wout - 1) * s.sw + (s.kw - 1) * s.dw ≤ I32max
  posh_le : (s.hout - 1) * s.sh + (s.kh - 1) * s.dh ≤ I32max
  /-- F:227 -/
  pix_le : s.wout * s.hout ≤ I32max
  /-- `in_sizes` is an `ivec4`; a Vulkan image has extents >= 1. -/
  inW_pos : 1 ≤ s.inW
  inH_pos : 1 ≤ s.inH
  inW_lt : s.inW < 2 ^ 31
  inH_lt : s.inH < 2 ^ 31

/-- Source of A[m][k] in the GEMM view of conv2d (G:14-28): `some (x, y, c)` means input
element (x, y, c), `none` means 0. k / 4 = tap * C4 + c4, c = 4 * c4 + k % 4, tap row-major
over kernel_h x kernel_w, m row-major over the output plane. -/
def specA (m k : Nat) : Option (Int × Int × Nat) :=
  let tap := k / 4 / s.c4n
  let c := 4 * (k / 4 % s.c4n) + k % 4
  let ix : Int := (m % s.wout : Nat) * (s.sw : Int) - s.pw + (tap % s.kw : Nat) * (s.dw : Int)
  let iy : Int := (m / s.wout : Nat) * (s.sh : Int) - s.ph + (tap / s.kw : Nat) * (s.dh : Int)
  if tap < s.kh * s.kw ∧ 0 ≤ ix ∧ ix < s.inW ∧ 0 ≤ iy ∧ iy < s.inH ∧ c < s.cin then
    some (ix, iy, c)
  else none

end Shape

/-! Variant-dependent quantities and host checks. -/

/-- `conv2d_wmma_packed_k4`, F:169-176 -/
def packedK4 (v : Variant) (s : Shape) : Nat :=
  (s.k4 + v.tileK / 4 - 1) / (v.tileK / 4) * (v.tileK / 4)

/-- `num_k_steps`, G:454 -/
def numKSteps (v : Variant) (s : Shape) : Nat := (4 * s.k4 + v.tileK - 1) / v.tileK

/-- Host checks that depend on the variant (F:219, F:227; H3, H5). -/
structure VOk (v : Variant) (s : Shape) : Prop where
  tapUniform : v.tapUniform = true → s.cin % v.tileK = 0
  packed_le : packedK4 v s ≤ I32max / 16 / s.n4

end Wmma

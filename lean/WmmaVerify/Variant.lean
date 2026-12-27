/-
Tile geometry of `conv2d_wmma.glsl` (ref/a6ac00794b, G:125-198) and its three variants
(conv2d_wmma.yaml). Every constant is a transcription of the shader's `const uint` of the
same name; units follow the shader (shared memory in uvec4 = 8 fp16 or 4 fp32).
-/

namespace Wmma

structure Variant where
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

namespace Variant

variable (v : Variant)

/-- G:138-144 -/
def numSubgroups : Nat := v.sgX * v.sgY
def wgSize : Nat := v.numSubgroups * v.sgSize
def sgTileM : Nat := v.tileM / v.sgY
def sgTileN : Nat := v.tileN / v.sgX
def mmasPerSgM : Nat := v.sgTileM / v.mmaM
def mmasPerSgN : Nat := v.sgTileN / v.mmaN

/-- G:151 -/
def fp16PerVec4 : Nat := 8

/-- G:153-173: strides and slice sizes of the A and B staging tiles. -/
def fragRowVec4 : Nat := 16 / fp16PerVec4
def aStride : Nat := if v.fragLayout then fragRowVec4 else (v.tileK + fp16PerVec4) / fp16PerVec4
def bStride : Nat := if v.fragLayout then fragRowVec4 else (v.tileN + fp16PerVec4) / fp16PerVec4
def ashSlice : Nat :=
  if v.fragLayout then v.tileM * (v.tileK / fp16PerVec4) else v.tileM * v.aStride
def bshSlice : Nat :=
  if v.fragLayout then v.tileK * (v.tileN / fp16PerVec4) else v.tileK * v.bStride

/-- `A_SH_IDX(m, c)`, G:161-162 / G:171. `c` counts uvec4 (8 fp16) along K. -/
def aShIdx (m c : Nat) : Nat :=
  if v.fragLayout then
    ((c / fragRowVec4) * v.tileM + m) * fragRowVec4 + c % fragRowVec4
  else m * v.aStride + c

/-- `B_SH_IDX(k, c)`, G:163-164 / G:172. `c` counts uvec4 (8 fp16) along N. -/
def bShIdx (k c : Nat) : Nat :=
  if v.fragLayout then
    ((c / fragRowVec4) * v.tileK + k) * fragRowVec4 + c % fragRowVec4
  else k * v.bStride + c

/-- G:180-186: the shared pool. -/
def accPerVec4 : Nat := 4
def bandRows : Nat := v.sgY * v.mmaM
def cRowVec4 : Nat := v.tileN / accPerVec4
def bshBase : Nat := 2 * v.ashSlice
def poolAB : Nat := 2 * v.ashSlice + 2 * v.bshSlice
def poolC : Nat := v.tileM * v.cRowVec4
def poolSize : Nat := max v.poolAB v.poolC

/-- G:193-198: staging work items. -/
def aCols : Nat := v.tileK / fp16PerVec4
def aItems : Nat := v.tileM * v.aCols
def aPasses : Nat := (v.aItems + v.wgSize - 1) / v.wgSize
def bCols : Nat := v.tileN / fp16PerVec4
def bItems : Nat := v.tileK * v.bCols
def bPasses : Nat := (v.bItems + v.wgSize - 1) / v.wgSize

/-- Conv2dWmmaVariant::shared_bytes(), F:144-153 (host side, C++). -/
def hostSharedBytes : Nat :=
  let aSlice := if v.fragLayout then v.tileM * (v.tileK / 8) else v.tileM * ((v.tileK + 8) / 8)
  let bSlice := if v.fragLayout then v.tileK * (v.tileN / 8) else v.tileK * ((v.tileN + 8) / 8)
  16 * max (2 * aSlice + 2 * bSlice) (v.tileM * v.tileN / 4)

end Variant

/-- `conv2d_wmma_t32x64k32g21s32f32a` -/
def vAmd : Variant :=
  { mmaM := 16, mmaN := 16, mmaK := 16, tileM := 32, tileN := 64, tileK := 32,
    sgX := 2, sgY := 1, sgSize := 32, fragLayout := false, tapUniform := false }

/-- `conv2d_wmma_t32x64k32g21s32f32au` -/
def vAmdU : Variant := { vAmd with tapUniform := true }

/-- `conv2d_wmma_t32x64k16g42s16m8flf32au` -/
def vXe2 : Variant :=
  { mmaM := 8, mmaN := 16, mmaK := 16, tileM := 32, tileN := 64, tileK := 16,
    sgX := 4, sgY := 2, sgSize := 16, fragLayout := true, tapUniform := true }

def variants : List Variant := [vAmd, vAmdU, vXe2]

end Wmma

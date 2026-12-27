/-
Item 7 (translation validation): the memory events of one work group of `conv2d_wmma.glsl`
and of the weight-pack shader, generated from the definitions the proofs reason about, for
the event-by-event comparison with the shipped SPIR-V in `tv/` (a SPIR-V interpreter).

Every event below is computed by the transcribed definition named next to it; nothing here
re-derives an index. What this file adds is only the plumbing that the proofs leave implicit:
which invocation or subgroup performs an access, in which barrier interval (from
`tag 0 (kProgram nk)` of `Races.lean`), and how a value is printed.

Event format (one JSON object per line, keys in this order; `tv` prints the same):
- `{"iv":I,"inv":T,"k":"fetch","img":N,"at":[x,y(,z)]}`: texelFetch of image N;
- `{"iv":I,"inv":T,"k":"bufld","buf":N,"at":i}`: load of element i of storage buffer N;
- `{"iv":I,"inv":T,"k":"shst","at":a,"val":[8 halves]}`: store of uvec4 a of `sh`; each half is
  `in(x,y,c)` (input element), `w(n,c,tap)` (weight element) or `0`;
- `{"iv":I,"inv":T,"k":"shld","at":a,"val":[4 words]}`: load of uvec4 a of `sh`; each fp32 word
  is `acc(sg,off,r,c)`, element (r, c) of the accumulator subgroup sg stored at uvec4 off;
- `{"iv":I,"sg":S,"k":"cmld","use":U,"at":a,"stride":s,"layout":0,"rows":R,"cols":C}`:
  coopMatLoad (U = A or B) of subgroup S;
- `{"iv":I,"sg":S,"k":"cmst","at":a,"stride":s,"layout":0,"rows":R,"cols":C,"acc":X}`:
  coopMatStore; X is the accumulator: its initial value, then `+A<iv>.<off>*B<iv>.<off>` for
  each coopMatMulAdd, in order, naming the fragments by the interval and offset of their loads;
  `"res"` is the FNV-1a 64 digest of the probe elements of the accumulator as `Variant.mainK`
  (run on element labels, `Wg.mainRes`) gives them: per element `r,c:` and `a*b;` per product;
- `{"iv":I,"inv":T,"k":"imst","img":"t_out","at":[x,y,z],"val":[4 lanes]}`: imageStore;
  each lane is the sorted set of atoms the stored value depends on, joined by `+`;
- `{"iv":I,"inv":T,"k":"membar"|"bar",...}` and `{"iv":I,"inv":T,"k":"ret"}`: barriers (with
  their SPIR-V scopes and semantics, `ctrlBarrier`, `memBarrierShared`) and the return.
The interval `iv` of an event is the number of control barriers the agent executed before it.
-/
import WmmaVerify.Races
import Std.Data.HashSet

namespace Wmma

namespace Tv

/-! ### Barriers: the SPIR-V operands the model assumes (item 8) -/

/-- SPIR-V `Scope` encodings (SPIR-V spec, section 3.27). -/
def scopeCrossDevice : Nat := 0
def scopeDevice : Nat := 1
def scopeWorkgroup : Nat := 2
def scopeQueueFamily : Nat := 5
/-- SPIR-V `Memory Semantics` bits (section 3.25). -/
def semAcquire : Nat := 0x2
def semRelease : Nat := 0x4
def semAcquireRelease : Nat := 0x8
def semWorkgroupMemory : Nat := 0x100

/-- A control barrier: execution scope, memory scope, semantics. -/
structure CtrlBar where
  ex : Nat
  mem : Nat
  sem : Nat
  deriving DecidableEq, Repr

/-- `barrier()` under `GL_KHR_memory_scope_semantics` (G:63) with the Vulkan memory model:
`controlBarrier(gl_ScopeWorkgroup, gl_ScopeWorkgroup, gl_StorageSemanticsShared,
gl_SemanticsAcquireRelease)`, i.e. OpControlBarrier(Workgroup, Workgroup,
AcquireRelease | WorkgroupMemory). Used at G:395, G:409, G:483, G:491. -/
def ctrlBarrier : CtrlBar := ⟨scopeWorkgroup, scopeWorkgroup, semAcquireRelease + semWorkgroupMemory⟩

/-- `memoryBarrierShared()` (G:394, G:408, G:482, G:490): OpMemoryBarrier with memory scope
QueueFamily (the Vulkan-memory-model form of Device scope) and semantics
AcquireRelease | WorkgroupMemory. -/
def memBarrierShared : Nat × Nat := (scopeQueueFamily, semAcquireRelease + semWorkgroupMemory)

/-- Memory scopes that include the work group (Workgroup, QueueFamily, Device, CrossDevice). -/
def coversWorkgroup (sc : Nat) : Bool :=
  sc == scopeWorkgroup || sc == scopeQueueFamily || sc == scopeDevice || sc == scopeCrossDevice

/-- What `Races.lean` needs of each barrier that delimits its intervals: all invocations of the
work group wait for each other (execution scope Workgroup), and the barrier releases and
acquires Workgroup memory at a scope that includes the work group. -/
def CtrlBar.Orders (b : CtrlBar) : Prop :=
  b.ex = scopeWorkgroup ∧ coversWorkgroup b.mem = true ∧
  ((b.sem &&& semAcquireRelease ≠ 0) ∨ (b.sem &&& semAcquire ≠ 0 ∧ b.sem &&& semRelease ≠ 0)) ∧
  b.sem &&& semWorkgroupMemory ≠ 0

instance (b : CtrlBar) : Decidable b.Orders := by unfold CtrlBar.Orders; infer_instance

theorem ctrlBarrier_orders : ctrlBarrier.Orders := by decide

/-! ### Printing -/

def q (s : String) : String := "\"" ++ s ++ "\""
def arr (xs : List String) : String := "[" ++ ",".intercalate xs ++ "]"
def ints (xs : List Int) : String := arr (xs.map toString)
def ev (iv : Nat) (agent body : String) : String :=
  "{\"iv\":" ++ toString iv ++ "," ++ agent ++ "," ++ body ++ "}"
def invAg (t : Nat) : String := "\"inv\":" ++ toString t
def sgAg (s : Nat) : String := "\"sg\":" ++ toString s

def inLabel : Option (Int × Int × Nat) → String
  | none => "0"
  | some (x, y, c) => s!"in({x},{y},{c})"
def wLabel : Option (Nat × Nat × Nat) → String
  | none => "0"
  | some (n, c, t) => s!"w({n},{c},{t})"

def fetchB (img : String) (at_ : List Int) : String :=
  "\"k\":\"fetch\",\"img\":" ++ q img ++ ",\"at\":" ++ ints at_
def bufldB (buf : String) (i : Nat) : String :=
  "\"k\":\"bufld\",\"buf\":" ++ q buf ++ ",\"at\":" ++ toString i
def bufstB (buf : String) (i : Nat) (val : List String) : String :=
  "\"k\":\"bufst\",\"buf\":" ++ q buf ++ ",\"at\":" ++ toString i ++ ",\"val\":" ++ arr (val.map q)
def shstB (a : Nat) (val : List String) : String :=
  "\"k\":\"shst\",\"at\":" ++ toString a ++ ",\"val\":" ++ arr (val.map q)
def shldB (a : Nat) (val : List String) : String :=
  "\"k\":\"shld\",\"at\":" ++ toString a ++ ",\"val\":" ++ arr (val.map q)
def cmldB (u : String) (a stride rows cols : Nat) : String :=
  "\"k\":\"cmld\",\"use\":" ++ q u ++ ",\"at\":" ++ toString a ++ ",\"stride\":" ++ toString stride ++
    ",\"layout\":0,\"rows\":" ++ toString rows ++ ",\"cols\":" ++ toString cols
def cmstB (a stride rows cols : Nat) (acc : String) (res resp : UInt64) : String :=
  "\"k\":\"cmst\",\"at\":" ++ toString a ++ ",\"stride\":" ++ toString stride ++
    ",\"layout\":0,\"rows\":" ++ toString rows ++ ",\"cols\":" ++ toString cols ++ ",\"acc\":" ++ q acc ++
    ",\"res\":" ++ toString res ++ ",\"resp\":" ++ toString resp
def imstB (at_ : List Int) (val : List String) : String :=
  "\"k\":\"imst\",\"img\":\"t_out\",\"at\":" ++ ints at_ ++ ",\"val\":" ++ arr (val.map q)
def barB (line : Nat) : String :=
  "\"k\":\"bar\",\"b\":\"G" ++ toString line ++ "\",\"ex\":" ++ toString ctrlBarrier.ex ++
    ",\"mem\":" ++ toString ctrlBarrier.mem ++ ",\"sem\":" ++ toString ctrlBarrier.sem
def membarB (line : Nat) : String :=
  "\"k\":\"membar\",\"b\":\"G" ++ toString line ++ "\",\"mem\":" ++ toString memBarrierShared.1 ++
    ",\"sem\":" ++ toString memBarrierShared.2
def retB : String := "\"k\":\"ret\""

/-- Insertion sort on strings (atom sets are tiny). -/
def sortStr : List String → List String
  | [] => []
  | x :: xs =>
    let rest := sortStr xs
    (rest.filter (· < x)) ++ [x] ++ (rest.filter (fun y => ¬ y < x))

/-! ### Symbolic carriers: the glue definitions evaluated on symbolic values

The shared-memory stores, the coopMatLoad footprints and the accumulator history below are not
re-derived: they are read off by evaluating the definitions of `Glue.lean` that `wg_conv` is
about (`storeABTid` / `storeAB` / `storeAll`, `mmaStep` / `mmaAll`, `mainKT` / `mainK`,
`poolW`), which are written for any value type (`Glue.lean`, `AccG`, `WGg`, `StageG`). -/

/-- A sum of products of tokens. A token is (index of the mma step whose shared-memory read
produced it, element address read). `Add` is concatenation, `Mul` the product of the sums, so
evaluating `mmaStep` on it lists, in order, the (A address, B address) pairs of every product
the accumulator element gets. -/
structure Poly where
  terms : List (List (Nat × Nat))

instance : OfNat Poly 0 := ⟨⟨[]⟩⟩
instance : Add Poly := ⟨fun p q => ⟨p.terms ++ q.terms⟩⟩
instance : Mul Poly := ⟨fun p q => ⟨p.terms.flatMap fun m => q.terms.map fun n => m ++ n⟩⟩

/-- A sum of products of element labels (`in(x,y,c)`, `w(n,c,tap)`): `Add` is concatenation,
`Mul` the product of the sums, the label `0` is the empty sum. Running `Variant.mainK` (the
definition `wg_conv` states its result about) on it, with the staged A and B items of K step k
given by their labels, lists for every accumulator element, in order, the products of the
staged A element and staged B element it receives; which operand is A and which is B is the
position in the product (`mulAdd` multiplies the A read first). -/
structure SPoly where
  terms : List (List String)

instance : OfNat SPoly 0 := ⟨⟨[]⟩⟩
instance : Add SPoly := ⟨fun p q => ⟨p.terms ++ q.terms⟩⟩
instance : Mul SPoly := ⟨fun p q => ⟨p.terms.flatMap fun m => q.terms.map fun n => m ++ n⟩⟩

def SPoly.ofLabel (l : String) : SPoly := if l == "0" then ⟨[]⟩ else ⟨[[l]]⟩

/-- The label an `SPoly` of at most one atom carries (`0` for the empty sum; `?` for anything
else, which no staged value is). -/
def SPoly.label : SPoly → String
  | ⟨[]⟩ => "0"
  | ⟨[[l]]⟩ => l
  | _ => "?"

/-- FNV-1a, 64 bits (the same function is `fnv1a` in `tv/src/value.rs`). -/
def fnv1a (h : UInt64) (s : String) : UInt64 :=
  s.foldl (fun h c => (h ^^^ c.toNat.toUInt64) * 1099511628211) h

/-- The probe elements of an accumulator with `n` rows or columns (`probes` in `value.rs`). -/
def probes (n : Nat) : List Nat :=
  ([0, 1, 7, n - 1].filter (· < n)).eraseDups.mergeSort

/-- The content of an accumulator element: `a*b;` per product (`elem_body` in `value.rs`). -/
def SPoly.body (p : SPoly) : String := String.join (p.terms.map fun t => "*".intercalate t ++ ";")

/-- The canonical string of accumulator element (r, c): `r,c:`, its content, `|`. -/
def SPoly.canon (r c : Nat) (p : SPoly) : String := s!"{r},{c}:" ++ p.body ++ "|"

/-- The offset basis of `fnv1a`. -/
def fnvBasis : UInt64 := 14695981039346656037

/-- The operations `mainKT` performs, in order: store_ab of K step k into a slice, mma_step
number j on a slice. -/
inductive TOp where
  | store (k slice : Nat)
  | mma (j slice : Nat)
  deriving DecidableEq, Repr

/-- State of the recording run of `mainKT`: accumulators over `Poly`, number of mma steps done,
operations done. -/
structure TS where
  wg : WGg Poly
  j : Nat
  ops : List TOp

/-- `mainKT` (the control structure of main(), `Glue.lean`) with store_ab recorded and
mma_step run through `mmaAll` on shared memory whose element a holds the token (j, a) at the
j-th mma step. -/
def traceK (v : Variant) (nk : Nat) : TS :=
  Variant.mainKT (S := TS) (fun k sl ts => { ts with ops := ts.ops ++ [.store k sl] })
    (fun sl ts =>
      { wg := v.mmaAll sl ⟨fun a => ⟨[[(ts.j, a)]]⟩, ts.wg.acc⟩, j := ts.j + 1,
        ops := ts.ops ++ [.mma ts.j sl] })
    nk ⟨⟨fun _ => 0, fun _ _ _ _ _ _ => 0⟩, 0, []⟩

/-- The operations of a program (`kProgram`, tagged) in the form `TOp`. -/
def progTOps : Nat → Nat → List (Nat × Op) → List TOp
  | _, _, [] => []
  | ks, js, (_, .storeAB s) :: r => .store ks s :: progTOps (ks + 1) js r
  | ks, js, (_, .mma s) :: r => .mma js s :: progTOps ks (js + 1) r
  | ks, js, _ :: r => progTOps ks js r

/-- A row-major fragment access: element (r, k) at address (off + r * stride) * elt + k.
Reads off (off, stride) from f 0 0 and f 1 0 and requires every f r k, r in `rs`, k in `ks`,
to agree. -/
def decodeRM (elt : Nat) (rs ks : List Nat) (f : Nat → Nat → Option Nat) : Option (Nat × Nat) :=
  match f 0 0, f 1 0 with
  | some a0, some a1 =>
    if a0 % elt = 0 ∧ a0 < a1 ∧ (a1 - a0) % elt = 0 then
      let off := a0 / elt
      let stride := (a1 - a0) / elt
      if rs.all (fun r => ks.all fun k => f r k == some ((off + r * stride) * elt + k))
      then some (off, stride) else none
    else none
  | _, _ => none

/-- Address token `which` (0: A, 1: B) of term `idx` of accumulator element (g, jc, r, c) of
subgroup (sy, sx), required to come from mma step `jj`. -/
def tokAddr (ts : TS) (sy sx g jc r c idx jj which : Nat) : Option Nat :=
  match (ts.wg.acc sy sx g jc r c).terms[idx]? with
  | some [ta, tb] => if ta.1 = jj ∧ tb.1 = jj then some (if which = 0 then ta.2 else tb.2) else none
  | _ => none

/-- The A fragment of mma step jj, block row g, MMA K step kk: (offset, stride) in uvec4 as
`mmaStep` reads it: term kk * MMA_K + k of accumulator element (g, jc, r, c) reads
A element (r, k), for the probes `rs` of r and `cfgs` of (jc, c) (A must not depend on jc, c). -/
def fragA (v : Variant) (ts : TS) (sy sx jj g kk : Nat) (rs : List Nat) (cfgs : List (Nat × Nat)) :
    Option (Nat × Nat) :=
  let KK := v.tileK / v.mmaK
  let one := fun (cfg : Nat × Nat) => decodeRM 8 rs (List.range v.mmaK) fun r k =>
    tokAddr ts sy sx g cfg.1 r cfg.2 (jj * (KK * v.mmaK) + kk * v.mmaK + k) jj 0
  match cfgs with
  | [] => none
  | c0 :: cs => (one c0).bind fun d => if cs.all (fun c => one c == some d) then some d else none

/-- The B fragment of mma step jj, block column jc, MMA K step kk: term kk * MMA_K + k of
accumulator element (g, jc, r, c) reads B element (k, c), for the probes `cs` of c and `cfgs`
of (g, r). -/
def fragB (v : Variant) (ts : TS) (sy sx jj jc kk : Nat) (cs : List Nat) (cfgs : List (Nat × Nat)) :
    Option (Nat × Nat) :=
  let KK := v.tileK / v.mmaK
  let one := fun (cfg : Nat × Nat) => decodeRM 8 (List.range v.mmaK) cs fun k c =>
    tokAddr ts sy sx cfg.1 jc cfg.2 c (jj * (KK * v.mmaK) + kk * v.mmaK + k) jj 1
  match cfgs with
  | [] => none
  | c0 :: cs' => (one c0).bind fun d => if cs'.all (fun c => one c == some d) then some d else none

def paramB (src : String) (at_ : List Nat) (val : String) : String :=
  "\"k\":\"param\",\"src\":" ++ q src ++ ",\"at\":" ++ arr (at_.map toString) ++ ",\"val\":" ++ val

/-! ### One work group of conv2d_wmma -/

/-- Spec constants of the epilogue (G:112-116). -/
structure Epi where
  hasAct : Bool
  actOp : Nat
  hasRes : Bool
  hasScale : Bool
  resOp : Nat

/-- A work group of a dispatch: variant, shape, the host's maxComputeWorkGroupCount[1]
(`maxY`, which fixes gl_NumWorkGroups.y = `wgY`, F:185-187), gl_WorkGroupID. -/
structure Wg where
  v : Variant
  s : Shape
  maxY : Nat
  gx : Nat
  gy : Nat
  gz : Nat
  epi : Epi

namespace Wg

variable (g : Wg)

def numY : Nat := wgY g.v g.s g.maxY
/-- The inputs `Races.lean` takes (gl_WorkGroupID, gl_NumWorkGroups.y, the shape). -/
def win : WgIn := ⟨g.gx, g.gy, g.gz, g.numY, g.s⟩
def lane (tid : Nat) : LaneIn := ⟨tid, tid / g.v.sgSize⟩
/-- tile_m_start = WG_TILE_M * tile_m, tile_m = gl_WorkGroupID.y + gl_WorkGroupID.z *
gl_NumWorkGroups.y (G:448, G:452), as in `storeAt`. -/
def tileMStart : Nat := g.v.tileM * (g.gy + g.gz * g.numY)
/-- n4_start = WG_TILE_N * gl_WorkGroupID.x / 4 (G:453), as in `storeAt`. -/
def n4Start : Nat := g.v.tileN * g.gx / 4

/-- load_a at K step `st` (k_start = st * WG_TILE_K, G:472, G:484-485) of invocation `tid`:
the texels fetch_in reads (G:308-311, `fetchInTexel`) or the TAP_UNIFORM path reads
(G:298-305, `loadAUTexels`), for every pass (the fetches are not guarded, G:296). -/
def loadAEvs (tid st : Nat) : List String :=
  let v := g.v
  let s := g.s
  let kStart := st * v.tileK
  (List.range v.aPasses).flatMap fun p =>
    let item := v.aItemOf p tid
    let origin := s.aPos g.tileMStart (item % v.tileM)
    let aCol := item / v.tileM
    let texels :=
      if v.tapUniform then s.loadAUTexels origin kStart aCol
      else [s.fetchInTexel origin (kStart / 4 + 2 * aCol), s.fetchInTexel origin (kStart / 4 + 2 * aCol + 1)]
    texels.map fun (x, y, c4) => fetchB "t_in" [x, y, (c4 : Int)]

/-- load_b at K step `st` (G:324-327): fetch_w(k, n4) and fetch_w(k, n4 + 1), `fetchWIdx`. -/
def loadBEvs (tid st : Nat) : List String :=
  let v := g.v
  (List.range v.bPasses).flatMap fun p =>
    let item := v.bItemOf p tid
    let k := st * v.tileK + v.bStageK item
    let n4 := g.n4Start + 2 * v.bStageCol item
    [bufldB "t_weight_packed" (fetchWIdx k n4 g.s.n4), bufldB "t_weight_packed" (fetchWIdx k (n4 + 1) g.s.n4)]

/-- A failed evaluation of a definition (decoding, consistency): an event the SPIR-V side
never has, so the comparison fails. -/
def failB (what : String) : String := "\"k\":\"lean-fail\",\"what\":" ++ q what

/-- The writes of `storeABTid` regrouped into uvec4 stores: eight consecutive element writes
at 8 * a + l, l < 8 (else a `lean-fail`). -/
def chunkStores : Nat → List (Nat × String) → List String
  | 0, _ => []
  | _, [] => []
  | n + 1, ws =>
    let c := ws.take 8
    let a0 := (c.headD (0, "")).1
    (if a0 % 8 = 0 ∧ c.length = 8 ∧ (List.range 8).all (fun l => (c.getD l (0, "")).1 == a0 + l)
     then shstB (a0 / 8) (c.map (·.2)) else failB "store_ab writes are not whole uvec4s") ::
      chunkStores n (ws.drop 8)

/-- The labels of the input and weight elements as integers, so that `Shape.stage` itself (the
function `wg_conv` passes to `mainK`, typed on `Int` values) can be run on them: `inCode x y c`
is what the input `inp x y c` is, `wCode n c t` what the weight `w n c t` is; both are at least
1 (`valA` / `valB` give 0 for the elements the gather leaves out) and injective. -/
def inCode (x y : Int) (c : Nat) : Int := (((x + 2 ^ 40) * 2 ^ 41 + (y + 2 ^ 40)) * 2 ^ 20 + (c : Int)) + 1
def wCode (n c t : Nat) : Int := (((n * 2 ^ 20 + c) * 2 ^ 20 + t : Nat) : Int) + 1

/-- Inverse of `inCode` (`0` for 0; a value that no element has is printed as a label of its own,
so a stage value that is not an element of the input fails the comparison). -/
def inDecode (z : Int) : String :=
  if z ≤ 0 then "0" else
  let n := (z - 1).toNat
  let r := n / 2 ^ 20
  s!"in({((r / 2 ^ 41 : Nat) : Int) - 2 ^ 40},{((r % 2 ^ 41 : Nat) : Int) - 2 ^ 40},{n % 2 ^ 20})"

/-- Inverse of `wCode`. -/
def wDecode (z : Int) : String :=
  if z ≤ 0 then "0" else
  let n := (z - 1).toNat
  s!"w({n / 2 ^ 20 / 2 ^ 20},{n / 2 ^ 20 % 2 ^ 20},{n % 2 ^ 20})"

/-- The staged A item lane and B item lane of K step k as labels, in the form `Variant.mainK`
takes. It is `Shape.stage` itself, the very term `wg_conv` passes to `mainK`, applied to
`inp := inCode` and `w := wCode` (the element labels as integers), then read back with
`inDecode` / `wDecode`: no composition of `stageAG` / `stageBG` is rebuilt here, so a change to
`Shape.stage` (which tile start it hands to which half, which step) changes the labels. -/
def stageLab : StageG SPoly := fun k =>
  let st := g.s.stage inCode wCode g.v g.tileMStart g.n4Start k
  (fun item l => SPoly.ofLabel (inDecode (st.1 item l)), fun item l => SPoly.ofLabel (wDecode (st.2 item l)))

/-- The staged values `Variant.mainK` itself stores for K step `k`: `mainK` run (the definition
`wg_conv` states its result about) with the labels of `stageLab`, for `k + 1` K steps; its
shared memory then holds K step k in slice k % 2 (the last store_ab it runs is that of step k,
and `mma_step` does not write `sh`). The table lists the label of every fp16 element `a` of the
A/B region (`a < 8 * poolAB`) of that memory (`?` outside). -/
def stagedSh (k : Nat) : Array String :=
  let st := g.v.mainK g.stageLab (k + 1) (fun _ => 0)
  (Array.range (8 * g.v.poolAB)).map fun a => (st.sh a).label

/-- store_ab(slice) of invocation `tid` for K step `st` (G:331-349): *which* elements the
invocation writes is `Variant.storeABTid` (= `aWrites` / `bWrites` of `Glue.lean`, evaluated on
unit values: the addresses); *what* it writes is the content of shared memory after the run of
`Variant.mainK` itself (`stagedSh`, `sh`), so a change to what `mainK` stages (not only to
`storeABTid`) changes the carried labels. -/
def storeEvs (tid slice : Nat) (sh : Array String) : List String :=
  let ws := g.v.storeABTid slice (fun _ _ => ()) (fun _ _ => ()) tid
  chunkStores (ws.length + 1) (ws.map fun w => (w.1, sh.getD w.1 "?"))

/-- Accumulator element (sy, sx, gi, j, r, c) as an integer code, so that `Glue.lean`'s own
`poolW` / `applyW` (the pool stores and what a later read sees) can be evaluated. -/
def accCode (sy sx gi j r c : Nat) : Int :=
  1 + (((((sy * 64 + sx) * 64 + gi) * 64 + j) * 64 + r) * 64 + c : Nat)

def poolLabel (x : Int) : String :=
  if x ≤ 0 then "notpool" else
  let n := (x - 1).toNat
  let c := n % 64
  let r := n / 64 % 64
  let j := n / 64 / 64 % 64
  let gi := n / 64 / 64 / 64 % 64
  let sx := n / 64 / 64 / 64 / 64 % 64
  let sy := n / 64 / 64 / 64 / 64 / 64
  "acc(" ++ toString (g.v.sgId sy sx) ++ "," ++ toString (g.v.cStoreOff sy sx gi j) ++ "," ++
    toString r ++ "," ++ toString c ++ ")"

/-- Inputs of the epilogue other than the conv value and the bias: the residual texel when
has_residual, multiplied by the scale texel when also has_scale (read off the SPIR-V; the source
conv2d_epilogue.glslh is not in ref/, so this is a description, not a transcription). -/
def epiAtoms (m n4 qq : Nat) : List String :=
  let s := g.s
  if g.epi.hasRes then
    [s!"res({m % s.wout},{m / s.wout},{4 * n4 + qq})"] ++ (if g.epi.hasScale then [s!"scale({n4},0,{qq})"] else [])
  else []

/-- Epilogue parameters read as floats (`activation_a`, `activation_b`, `residual_alpha`) by an
invocation that stores a texel (drain, G:420-433): which
of them the epilogue reads for an (activation_op, residual_op) pair was read off the SPIR-V of
the shape set (conv2d_epilogue.glslh is not in ref/): activation op 15 reads a, op 3 reads a
and b, op 20 none; residual op 0 or 1 reads alpha, op 2 none. -/
def epiFloats (e : Epi) : List String :=
  (if e.hasAct && (e.actOp == 15 || e.actOp == 3) then ["activation_a"] else []) ++
  (if e.hasAct && e.actOp == 3 then ["activation_b"] else []) ++
  (if e.hasRes && (e.resOp == 0 || e.resOp == 1) then ["residual_alpha"] else [])

/-- The label of accumulator element (r, c) of block (gi, j) of subgroup (sy, sx) as the
SPIR-V side names the atom its coopMatStore writes: `acc(sg, uvec4 offset, r, c)`. -/
def accLabel (sy sx gi j r c : Nat) : String :=
  "acc(" ++ toString (g.v.sgId sy sx) ++ "," ++ toString (g.v.cStoreOff sy sx gi j) ++ "," ++
    toString r ++ "," ++ toString c ++ ")"

/-- Every element of the accumulators of `st` (`Variant.mainK`'s result on labels), evaluated once
and kept in a table, as a state with the same shared memory and an accumulator function that
reads the table. `poolRead` of this state is `poolRead` of the result: the table holds exactly
the values `st.acc` gives at every (sy, sx, g, j, r, c) in range (the only arguments `poolW`
passes). -/
def memoAcc (st : WGg SPoly) : WGg SPoly :=
  let v := g.v
  let ix := fun (sy sx gi j r c : Nat) =>
    ((((sy * v.sgX + sx) * v.mmasPerSgM + gi) * v.mmasPerSgN + j) * v.mmaM + r) * v.mmaN + c
  let tbl : Array SPoly := Id.run do
    let mut t : Array SPoly := #[]
    for sy in List.range v.sgY do
      for sx in List.range v.sgX do
        for gi in List.range v.mmasPerSgM do
          for j in List.range v.mmasPerSgN do
            for r in List.range v.mmaM do
              for c in List.range v.mmaN do
                t := t.push (st.acc sy sx gi j r c)
    return t
  ⟨st.sh, fun sy sx gi j r c => tbl.getD (ix sy sx gi j r c) 0⟩

/-- The (pool row, texel) pairs invocation `tid` handles in drain's output loop (G:411-435):
t = tid, tid + WG_SIZE, ... below WG_TILE_M * WG_TILE_N / 4, cr = t / (WG_TILE_N / 4),
lc4 = t % (WG_TILE_N / 4), whose texel is stored (`storeAt`, the guard of G:420-422). -/
def drainTexels (tid : Nat) : List (Nat × Nat × Nat × Nat) :=
  let v := g.v
  let tpr := v.tileN / 4
  (List.range (v.tileM * tpr)).filterMap fun it =>
    let t := tid + it * v.wgSize
    if t < v.tileM * tpr then
      (storeAt v g.s g.maxY g.gx g.gy g.gz (v.drainRow (t / tpr)) (t % tpr)).map fun (m, n4) =>
        (t / tpr, t % tpr, m, n4)
    else none

/-- drain's output loop for invocation `tid` (G:411-435), per stored texel (`drainTexels`): the
stored texel and the guard of G:420-422 from `storeAt`; the uvec4 read at `drainIdx` (G:423,
G:428) whose four fp32 lanes are what `Variant.poolRead` of `wg_conv` itself reads after the pool
stores `poolW` (evaluated on the accumulator labels `accLabel`; shared memory outside the pool
stores holds `notpool`: its address, provenance and lane are those `poolRead` reads, not
re-derived here); the bias texel (n4, 0) (G:429), the scale texel (G:430-431), the output
position (m % W_out, m / W_out, n4) (G:432). Epilogue (G:433, conv2d_epilogue.glslh, not in
ref/): the residual texel at that position if has_residual, the stored value's dependence on
residual and scale (see `epiAtoms`). The epilogue parameter reads are `drainParams`. -/
def drainEvs (res : WGg SPoly) (tid : Nat) : List String :=
  let v := g.v
  let s := g.s
  let pool : WGg String := ⟨fun _ => "notpool", fun sy sx gi j r c => g.accLabel sy sx gi j r c⟩
  (g.drainTexels tid).flatMap fun (cr, lc4, m, n4) =>
    let pos : List Int := [((m % s.wout : Nat) : Int), ((m / s.wout : Nat) : Int), (n4 : Int)]
    -- each fp32 lane: the name of the element `poolRead` reads (on the labels) and the digest of
    -- its content (the same `poolRead` on the actual result of `mainK`, `memoAcc`)
    let lanes := (List.range 4).map fun qq =>
      v.poolRead pool cr lc4 qq ++ "#" ++ toString (fnv1a fnvBasis (v.poolRead res cr lc4 qq).body)
    [shldB (v.drainIdx cr lc4) lanes, fetchB "t_bias" [(n4 : Int), 0]] ++
    (if g.epi.hasScale then [fetchB "t_scale" [(n4 : Int), 0]] else []) ++
    (if g.epi.hasRes then [fetchB "t_residual" pos] else []) ++
    [imstB pos ((List.range 4).map fun qq =>
        "+".intercalate (sortStr ([lanes.getD qq "?", s!"bias({n4},0,{qq})"] ++ g.epiAtoms m n4 qq)))]

/-- The epilogue parameters an invocation reads in drain: once (the model states each use of a
field once per interval, `paramEvs`), if it stores any texel. -/
def drainParams (tid : Nat) : List String :=
  if (g.drainTexels tid).isEmpty then [] else (epiFloats g.epi).map fun n => paramB n [] "\"opaque\""

/-- Decode a pool element code (inverse of `accCode`). -/
def decodeCode (x : Int) : Option (Nat × Nat × Nat × Nat × Nat × Nat) :=
  if x ≤ 0 then none else
  let n := (x - 1).toNat
  some (n / 64 / 64 / 64 / 64 / 64, n / 64 / 64 / 64 / 64 % 64, n / 64 / 64 / 64 % 64,
    n / 64 / 64 % 64, n / 64 % 64, n % 64)

/-- The coopMatStore of block (gi, j) of subgroup (sy, sx), (offset, stride) in uvec4, as
`poolW` (drain's stores G:396-407, the writes `poolRead` of `wg_conv` reads back) evaluates:
element (r, c) is written at (off + r * stride) * 4 + c. -/
def poolFrag (ws : List (Nat × Int)) (sy sx gi j : Nat) : Option (Nat × Nat) :=
  let v := g.v
  let blk := ws.filter fun w => (decodeCode w.2).any fun (a, b, c, d, _, _) => a == sy && b == sx && c == gi && d == j
  let at_ := fun (r c : Nat) =>
    (blk.find? fun w => (decodeCode w.2).any fun (_, _, _, _, r', c') => r' == r && c' == c).map (·.1)
  if blk.length = v.mmaM * v.mmaN then
    decodeRM 4 (List.range v.mmaM) (List.range v.mmaN) at_
  else none

def nk : Nat := g.v.kStepsOf g.win (g.lane 0)

/-- The program of one work group: `kProgram nk` with intervals. -/
def prog : List (Nat × Op) := tag 0 (kProgram g.nk)

/-- The recording run of `mainKT` for this work group. -/
def trace : TS := traceK g.v g.nk

/-- `Variant.mainK` itself (not `mainKT` with a recording callback), the definition `wg_conv`
states its result about, on this work group: the staged A item lane and B item lane of K step k
are the labels of `stageAG` / `stageBG` as `SPoly` tokens, shared memory starts empty
(zero). The accumulator elements are sums of products of those labels. -/
def mainRes : WGg SPoly :=
  g.v.mainK g.stageLab g.nk (fun _ => 0)

/-- Digest of block (gi, j) of subgroup (sy, sx) of `mainRes` over the probe elements. -/
def resDigest (st : WGg SPoly) (sy sx gi j : Nat) : UInt64 :=
  let v := g.v
  (probes v.mmaM).foldl (fun h r => (probes v.mmaN).foldl (fun h c =>
    fnv1a h (SPoly.canon r c (st.acc sy sx gi j r c))) h) 14695981039346656037

/-- Digest of block (gi, j) of subgroup (sy, sx) over *every* element (r, c): the products of
element (r, c) are the (A address, B address) tokens of `ts` (the recording run of `mainKT`
with `mmaAll`, `traceK`), each token (jj, a) named by the label `shs jj` (`stagedSh`, from
`Variant.mainK`) gives the shared-memory element a at mma step jj; products with a zero operand
are left out (as `SPoly` does). Same canonical string and hash as `resDigest`. -/
def resDigestAll (ts : TS) (shs : Array (Array String)) (sy sx gi j : Nat) : UInt64 :=
  let v := g.v
  let lab := fun (t : Nat × Nat) => (shs.getD t.1 #[]).getD t.2 "?"
  (List.range v.mmaM).foldl (fun h r => (List.range v.mmaN).foldl (fun h c =>
    let prods := ((ts.wg.acc sy sx gi j r c).terms.filterMap fun t => match t with
      | [ta, tb] =>
        let la := lab ta
        let lb := lab tb
        if la == "0" || lb == "0" then none else some (la ++ "*" ++ lb ++ ";")
      | _ => some "?;")
    fnv1a h (s!"{r},{c}:" ++ String.join prods ++ "|")) h) 14695981039346656037

/-- Intervals of the mma steps, in order. -/
def mmaIvs : List Nat :=
  g.prog.filterMap fun (iv, o) => match o with | .mma _ => some iv | _ => none

/-- The coopMatLoads of mma step `jj` (on `slice`, interval iv) of subgroup (sy, sx), read off
`mmaStep`'s accesses: the A fragment of each (g, kk) and the B fragment of each (j, kk). -/
def mmaEvsOf (jj sy sx : Nat) : List String :=
  let v := g.v
  let ts := g.trace
  (List.range (v.tileK / v.mmaK)).flatMap fun kk =>
    ((List.range v.mmasPerSgM).map fun gi =>
      match fragA v ts sy sx jj gi kk [0, 1] [(0, 0)] with
      | some (off, stride) => cmldB "A" off stride v.mmaM v.mmaK
      | none => failB s!"A fragment {jj}.{gi}.{kk} of subgroup ({sy},{sx}) is not row-major")  ++
    ((List.range v.mmasPerSgN).map fun j =>
      match fragB v ts sy sx jj j kk [0, 1] [(0, 0)] with
      | some (off, stride) => cmldB "B" off stride v.mmaK v.mmaN
      | none => failB s!"B fragment {jj}.{j}.{kk} of subgroup ({sy},{sx}) is not row-major")

/-- result[gi][j] of subgroup (sy, sx) after all mma steps: 0, then per step jj (interval
`ivs[jj]`) and MMA K step kk the product of the A and B fragments the evaluation of `mmaStep`
reads (named by interval and offset). -/
def accStr (sy sx gi j : Nat) : Option String := do
  let v := g.v
  let ts := g.trace
  let parts ← (List.range (g.mmaIvs.length)).mapM fun jj =>
    (List.range (v.tileK / v.mmaK)).mapM fun kk => do
      let (oa, _) ← fragA v ts sy sx jj gi kk [0, 1] [(0, 0)]
      let (ob, _) ← fragB v ts sy sx jj j kk [0, 1] [(0, 0)]
      let iv := g.mmaIvs.getD jj 0
      pure ("+A" ++ toString iv ++ "." ++ toString oa ++ "*B" ++ toString iv ++ "." ++ toString ob)
  pure ("0" ++ String.join parts.flatten)

/-- drain's coopMatStores (G:396-407) of subgroup (sy, sx): from `poolW`, with the
accumulator history of `accStr`. -/
def poolEvsOf (st : WGg SPoly) (shs : Array (Array String)) (sy sx : Nat) : List String :=
  let v := g.v
  let ts := g.trace
  let ws := v.poolW fun sy sx gi j r c => accCode sy sx gi j r c
  (List.range v.mmasPerSgM).flatMap fun gi => (List.range v.mmasPerSgN).map fun j =>
    match g.poolFrag ws sy sx gi j, g.accStr sy sx gi j with
    | some (off, stride), some acc =>
      cmstB off stride v.mmaM v.mmaN acc (g.resDigestAll ts shs sy sx gi j) (g.resDigest st sy sx gi j)
    | _, _ => failB s!"pool block ({sy},{sx},{gi},{j}) not decodable"

/-- The `in_sizes` read of `load_a` / `store_ab` (G:298, G:333): the compiled module loads the
UBO field once in every barrier interval in which an invocation stages a K step (the model
emits it in each interval of a `storeAB`). -/
def inSizesEv : String :=
  paramB "in_sizes" [] (arr [toString g.s.inW, toString g.s.inH, toString g.s.cin, "1"])

/-- gl_LocalInvocationID.x is read in place by every `store_ab` (G:336, once per K step stored) and
by drain's output loop (G:412): in each interval of such an operation, besides interval 0 (the
gather map, G:231, which `paramEvs` states). -/
def tidEv (tid : Nat) : String := paramB "LocalInvocationId" [0] (toString tid)

/-- The built-in, UBO and push-constant reads of invocation `tid` in interval 0 (`param`
events, compared per barrier interval as multisets like every other event, `tv/src/compare.rs`;
`in_sizes` is read again per staging interval, `inSizesEv`).
Values are the fields of `Shape` that `Host.lean` (`Corresponds`) equates with the host's
`in_sizes` = (W, H, C, 1), `out_sizes` = (W_out, H_out, C_out, 1) and push constants
(stride_h, stride_w, padding_h, padding_w); the early return (G:448-450) reads only the work
group id's y and z, gl_NumWorkGroups.y, out_sizes and gl_SubgroupID (G:470-481); the rest
(gl_WorkGroupID.x G:486, gl_LocalInvocationID.x, the push constants of `aPos`) only after it. -/
def paramEvs (tid : Nat) (early : Bool) : List String :=
  let s := g.s
  [paramB "SubgroupId" [] (toString (g.lane tid).sgid),
   paramB "WorkgroupId" [1] (toString g.gy), paramB "WorkgroupId" [2] (toString g.gz),
   paramB "NumWorkgroups" [1] (toString g.numY),
   paramB "out_sizes" [0] (toString s.wout), paramB "out_sizes" [1] (toString s.hout),
   paramB "out_sizes" [2] (toString s.cout)] ++
  (if early then [] else
    [paramB "WorkgroupId" [0] (toString g.gx), tidEv tid,
     paramB "stride_h" [] (toString s.sh), paramB "stride_w" [] (toString s.sw),
     paramB "padding_h" [] (toString s.ph), paramB "padding_w" [] (toString s.pw)])

/-- All events of the work group. Per invocation: its barriers from `barrierTrace` (with the
memoryBarrierShared() before each), its return, its parameter reads and, unless it returns
early (`earlyReturn`, G:448-450), its accesses from walking `tag 0 (kProgram nk)`
(nk = `kStepsOf`, G:454): the k-th `storeAB` stores K step k (`storeEvs`, slice from the
`mainKT` recording `trace`) and is preceded in its interval by the load_a / load_b of that
step (G:472-474, G:484-488). Per subgroup (that of invocation sgId * SUBGROUP_SIZE): the
coopMatLoads of each `mma` (`mmaEvsOf`) and the coopMatStores of `poolStore` (`poolEvsOf`).
If the schedule of `mainKT` differs from `kProgram` (`progTOps`), a `lean-fail` event is added. -/
def events : List String := Id.run do
  let v := g.v
  let w := g.win
  let ts := g.trace
  let mut out : Array String := #[]
  let stores := ts.ops.filterMap fun o => match o with | .store k sl => some (k, sl) | _ => none
  -- what `Variant.mainK` stages, per K step (one run of `mainK` each)
  let shs : Array (Array String) := (List.range g.nk).toArray.map g.stagedSh
  -- the actual result of `Variant.mainK`, every accumulator element evaluated once (`memoAcc`)
  let resMemo : WGg SPoly := if v.earlyReturn w (g.lane 0) then g.mainRes else g.memoAcc g.mainRes
  for tid in List.range v.wgSize do
    let ln := g.lane tid
    let tr := v.barrierTrace w ln
    for (k, line) in (List.range tr.length).zip tr do
      out := out.push (ev k (invAg tid) (membarB (line - 1)))
      out := out.push (ev k (invAg tid) (barB line))
    out := out.push (ev tr.length (invAg tid) retB)
    for e in g.paramEvs tid (v.earlyReturn w ln) do
      out := out.push (ev 0 (invAg tid) e)
    if !(v.earlyReturn w ln) then
      let mut st := 0
      for (iv, o) in g.prog do
        match o with
        | .storeAB _ =>
          let slice := ((stores[st]?).getD (0, 0)).2
          for e in g.inSizesEv :: (g.loadAEvs tid st ++ g.loadBEvs tid st ++
              g.storeEvs tid slice (shs.getD st #[])) ++ (if iv = 0 then [] else [tidEv tid]) do
            out := out.push (ev iv (invAg tid) e)
          st := st + 1
        | .drainRead =>
          for e in tidEv tid :: (g.drainParams tid ++ g.drainEvs resMemo tid) do
            out := out.push (ev iv (invAg tid) e)
        | _ => pure ()
  if !(v.earlyReturn w (g.lane 0)) then
    if progTOps 0 0 g.prog != ts.ops then
      out := out.push (ev 0 (invAg 0) (failB "mainKT schedule differs from kProgram"))
    let res := g.mainRes
    for sy in List.range v.sgY do
      for sx in List.range v.sgX do
        let sgid := v.sgId sy sx
        let mut jj := 0
        for (iv, o) in g.prog do
          match o with
          | .mma _ =>
            for e in g.mmaEvsOf jj sy sx do
              out := out.push (ev iv (sgAg sgid) e)
            jj := jj + 1
          | .poolStore =>
            for e in g.poolEvsOf res shs sy sx do
              out := out.push (ev iv (sgAg sgid) e)
          | _ => pure ()
  return out.toList

end Wg

/-! ### The weight-pack shader -/

/-- Events of pack invocation gl_GlobalInvocationID = (x, y) (P:54-76) for packed K rows
`P` (dims1.x): the return of P:61-63 (n4 >= N4 or k4 >= PACKED_K4), otherwise per dk the
source reads of the four `load_weight` calls whose guard (P:48) passes (`packLane` is
`loadWeight` of P:71-74, its argument triple is what P:51 indexes, `srcIdx`) and the store
of element `packIdx` (P:70) with the lanes `packLane`. -/
def packEvents (s : Shape) (P x y : Nat) : List String :=
  let ag := "\"g\":[" ++ toString x ++ "," ++ toString y ++ "]"
  let ret := x ≥ s.n4 ∨ y ≥ P
  -- parameter reads (P:54-63, P:41-45): gl_GlobalInvocationID.xy, C_OUT and C_IN (N4, C4) before
  -- the guard, PACKED_K4 only if n4 < N4 (the `||` short-circuits), K_H and K_W after it
  [ev 0 ag (paramB "GlobalInvocationId" [0] (toString x)), ev 0 ag (paramB "GlobalInvocationId" [1] (toString y)),
   ev 0 ag (paramB "dims0" [0] (toString s.cout)), ev 0 ag (paramB "dims0" [1] (toString s.cin))] ++
  (if x < s.n4 then [ev 0 ag (paramB "dims1" [0] (toString P))] else []) ++
  (if ret then [ev 0 ag retB] else
  [ev 0 ag (paramB "dims0" [2] (toString s.kh)), ev 0 ag (paramB "dims0" [3] (toString s.kw))] ++
  ((List.range 4).flatMap fun dk =>
    ((List.range 4).filterMap fun j => (s.packLane x y dk j).map fun (n, ci, t) =>
        ev 0 ag (bufldB "t_weight_src" (s.srcIdx n ci t))) ++
    [ev 0 ag (bufstB "t_weight_packed" (s.packIdx x y dk) ((List.range 4).map fun j => wLabel (s.packLane x y dk j)))]) ++
  [ev 0 ag retB])

/-! ### Checks of the definitions themselves (independent of the shape)

`tvgen defs V` runs these once per variant; `tv check` fails if any fails. They evaluate, on
symbolic values, the very definitions `wg_conv` uses, over every probe point rather than the
corner probes the per-work-group events use. -/

/-- Failures (empty = all checks pass) of:
1. `mmaAll` / `mmaStep` / `mulAdd`, run by `mainKT` for two steps (both slices): every
   accumulator element of every subgroup has exactly `2 * (tileK / mmaK) * mmaK` products, each
   read from its own step, and for every fragment (g, kk) / (j, kk) the reads of all elements
   (r, c) of the block are the row-major coopMatLoad of one (offset, stride), independent of the
   other block coordinate;
2. `storeAll` (and with it `applyW` and `storeAB`) agrees at every address below the end of
   the A/B region with the writes `storeABTid` of all invocations, for both slices;
3. `poolW`: the stores of every block (sy, sx, g, j) are the row-major coopMatStore of one
   (offset, stride), all elements present;
4. `mainK` itself (not only `mainKT`), on symbolic staged values for three K steps: every
   product the accumulators get at step j multiplies elements stored for K step j (no stale
   or missing slice);
5. the definitions that name *which* element something is, which the per-work-group events
   cannot see because both sides agree on addresses only: `poolRead` returns, for every pool
   position, the accumulator element `poolRead_eq` states (`rowSy`, `colSx`, `drainRow`, ...);
   every product of every accumulator element multiplies the A and B tile elements `accRow` /
   `accCol` name, at the `aAddr` / `bAddr` addresses; every store of `storeABTid` is at the
   `aAddr` / `bAddr` address of the tile element of its item and lane. -/
def defsCheck (v : Variant) : List String := Id.run do
  let mut bad : Array String := #[]
  let KK := v.tileK / v.mmaK
  let ts := traceK v 2
  let cfgsA := (List.range v.mmasPerSgN).flatMap fun jc => (List.range v.mmaN).map fun c => (jc, c)
  let cfgsB := (List.range v.mmasPerSgM).flatMap fun g => (List.range v.mmaM).map fun r => (g, r)
  if ts.ops.length != 4 then bad := bad.push "mainKT with nk = 2 does not run 2 stores and 2 mma steps"
  for sy in List.range v.sgY do
    for sx in List.range v.sgX do
      for g in List.range v.mmasPerSgM do
        for jc in List.range v.mmasPerSgN do
          for r in List.range v.mmaM do
            for c in List.range v.mmaN do
              if (ts.wg.acc sy sx g jc r c).terms.length != 2 * KK * v.mmaK then
                bad := bad.push s!"element ({sy},{sx},{g},{jc},{r},{c}) has the wrong number of products"
      for jj in [0, 1] do
        for kk in List.range KK do
          for g in List.range v.mmasPerSgM do
            if (fragA v ts sy sx jj g kk (List.range v.mmaM) cfgsA).isNone then
              bad := bad.push s!"A fragment step {jj} block {g} kk {kk} of subgroup ({sy},{sx}) is not one row-major load"
          for jc in List.range v.mmasPerSgN do
            if (fragB v ts sy sx jj jc kk (List.range v.mmaN) cfgsB).isNone then
              bad := bad.push s!"B fragment step {jj} block {jc} kk {kk} of subgroup ({sy},{sx}) is not one row-major load"
  -- store_ab
  for slice in [0, 1] do
    let av : Nat → Nat → String := fun item l => s!"a{item}.{l}"
    let bv : Nat → Nat → String := fun item l => s!"b{item}.{l}"
    let lhs := (v.storeAll slice (av, bv) ⟨fun _ => "init", fun _ _ _ _ _ _ => ""⟩).sh
    let rhs := applyW ((List.range v.wgSize).flatMap fun tid => v.storeABTid slice av bv tid) (fun _ => "init")
    if !(List.range (8 * v.poolAB + 8)).all (fun a => lhs a == rhs a) then
      bad := bad.push s!"storeAll differs from the writes of storeABTid (slice {slice})"
  -- pool
  let ws := v.poolW fun sy sx gi j r c => Wg.accCode sy sx gi j r c
  for sy in List.range v.sgY do
    for sx in List.range v.sgX do
      for gi in List.range v.mmasPerSgM do
        for j in List.range v.mmasPerSgN do
          let blk := ws.filter fun w => (Wg.decodeCode w.2).any fun (a, b, c, d, _, _) =>
            a == sy && b == sx && c == gi && d == j
          let at_ := fun (r c : Nat) =>
            (blk.find? fun w => (Wg.decodeCode w.2).any fun (_, _, _, _, r', c') => r' == r && c' == c).map (·.1)
          if blk.length != v.mmaM * v.mmaN ||
              (decodeRM 4 (List.range v.mmaM) (List.range v.mmaN) at_).isNone then
            bad := bad.push s!"pool block ({sy},{sx},{gi},{j}) is not one row-major store"
  -- drain's read is the accumulator element `poolRead_eq` names, for every (cr, lc4, q)
  let pool : WGg String := ⟨fun _ => "notpool", fun sy sx gi j r c => s!"{sy},{sx},{gi},{j},{r},{c}"⟩
  for cr in List.range v.tileM do
    for lc4 in List.range (v.tileN / 4) do
      for q in List.range 4 do
        let want := s!"{v.rowSy (v.drainRow cr)},{v.colSx (4 * lc4 + q)},{v.rowG (v.drainRow cr)}," ++
          s!"{v.colJ (4 * lc4 + q)},{v.rowR (v.drainRow cr)},{v.colC (4 * lc4 + q)}"
        if v.poolRead pool cr lc4 q != want then
          bad := bad.push s!"poolRead ({cr},{lc4},{q}) is not the accumulator element of poolRead_eq"
  -- every product of accumulator element (r, c) multiplies tile element (accRow, t) of A by
  -- (t, accCol) of B, at the addresses of A_SH_IDX / B_SH_IDX of the slice of its mma step
  for sy in List.range v.sgY do
    for sx in List.range v.sgX do
      for g in List.range v.mmasPerSgM do
        for jc in List.range v.mmasPerSgN do
          for r in List.range v.mmaM do
            for c in List.range v.mmaN do
              let terms := (ts.wg.acc sy sx g jc r c).terms
              let ok := (List.range terms.length).all fun i => match terms[i]? with
                | some [ta, tb] =>
                  let t := i % (KK * v.mmaK)
                  ta.2 == v.aAddr (ta.1 % 2) (v.accRow sy g r) t &&
                    tb.2 == v.bAddr (tb.1 % 2) t (v.accCol sx jc c)
                | _ => false
              if !ok then bad := bad.push s!"element ({sy},{sx},{g},{jc},{r},{c}) does not multiply the tile elements accRow / accCol name"
  -- store_ab writes A item lane l at the address of tile element (item % tileM, 8 * (item / tileM) + l),
  -- B item lane l at that of (bStageK item, 8 * bStageCol item + l)
  for slice in [0, 1] do
    for tid in List.range v.wgSize do
      for p in List.range v.aPasses do
        for w in v.aWrites slice (fun item l => (item, l)) p tid do
          if w.1 != v.aAddr slice (w.2.1 % v.tileM) (8 * (w.2.1 / v.tileM) + w.2.2) then
            bad := bad.push s!"A store of invocation {tid} is not at the A_SH_IDX address of its tile element"
      for p in List.range v.bPasses do
        for w in v.bWrites slice (fun item l => (item, l)) p tid do
          if w.1 != v.bAddr slice (v.bStageK w.2.1) (8 * v.bStageCol w.2.1 + w.2.2) then
            bad := bad.push s!"B store of invocation {tid} is not at the B_SH_IDX address of its tile element"
  -- mainK on symbolic staged values
  let stage : StageG Poly := fun k => (fun item l => ⟨[[(k, item * 8 + l)]]⟩, fun item l => ⟨[[(k, item * 8 + l)]]⟩)
  let st := v.mainK stage 3 (fun _ => 0)
  for sy in List.range v.sgY do
    for sx in List.range v.sgX do
      for g in List.range v.mmasPerSgM do
        for jc in List.range v.mmasPerSgN do
          let ts := (st.acc sy sx g jc 0 0).terms
          let ok := ts.length == 3 * KK * v.mmaK &&
            (List.range ts.length).all fun t => match ts[t]? with
              | some [ta, tb] => ta.1 == t / (KK * v.mmaK) && tb.1 == t / (KK * v.mmaK)
              | _ => false
          if !ok then bad := bad.push s!"mainK block ({sy},{sx},{g},{jc}): products not from their own K step"
  return bad.toList

/-- `Variant.events nk` (the shared-memory accesses `races` is about), one JSON line per
distinct access: interval, agent (`iN` invocation, `sN` subgroup), uvec4 index, write flag. -/
def racesLines (v : Variant) (nk : Nat) : List String := Id.run do
  let mut seen : Std.HashSet String := {}
  let mut out : Array String := #[]
  for e in v.events nk do
    let ag := match e.agent with | .inv t => "i" ++ toString t | .sg i => "s" ++ toString i
    let l := "{\"iv\":" ++ toString e.iv ++ ",\"ag\":" ++ q ag ++ ",\"addr\":" ++ toString e.addr ++
      ",\"w\":" ++ (if e.write then "1" else "0") ++ "}"
    if !seen.contains l then
      seen := seen.insert l
      out := out.push l
  return out.toList

/-! ### Dispatch facts the driver needs -/

def variantByName : String → Option Variant
  | "vAmd" => some vAmd
  | "vAmdU" => some vAmdU
  | "vXe2" => some vXe2
  | _ => none

/-- One line of facts about a dispatch: work-group and subgroup size, tile sizes, N4,
packed_k4 (F:169-176), num_k_steps (G:454), M, the m tiles and the grid (`wgCount`). -/
def metaLine (v : Variant) (s : Shape) (maxY : Nat) : String :=
  let gc := wgCount v s maxY
  "{\"wg\":" ++ toString v.wgSize ++ ",\"sg\":" ++ toString v.sgSize ++ ",\"tileM\":" ++ toString v.tileM ++
  ",\"tileN\":" ++ toString v.tileN ++ ",\"n4\":" ++ toString s.n4 ++ ",\"P\":" ++ toString (packedK4 v s) ++
  ",\"nk\":" ++ toString (numKSteps v s) ++ ",\"M\":" ++ toString s.M ++ ",\"mtiles\":" ++ toString (mTiles v s) ++
  ",\"grid\":" ++ arr [toString gc.1, toString gc.2.1, toString gc.2.2] ++ "}"

end Tv
end Wmma

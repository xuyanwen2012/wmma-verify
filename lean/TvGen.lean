/-
`tvgen`: prints the events the Lean model gives for one work group of conv2d_wmma, or for the
weight-pack shader, as JSON lines (see `WmmaVerify/Events.lean`); `tv/` compares them with the
interpreted SPIR-V. Usage:
  tvgen meta V <shape> MAXY
  tvgen conv V <shape> MAXY GX GY GZ HAS_ACT ACT_OP HAS_RES HAS_SCALE RES_OP
  tvgen pack V <shape> X0 X1 LY
  tvgen races V <shape> MAXY GX GY GZ
  tvgen defs V
  tvgen convdef <shape>
where V is vAmd | vAmdU | vXe2 and <shape> is the 14 fields of `Shape` in order:
inW inH cin wout hout cout kh kw sw sh pw ph dw dh. `pack` prints the invocations
gl_GlobalInvocationID = (x, y) with X0 <= x < X1 and y below packed_k4 rounded up to LY.
`convdef` prints the products of `Shape.conv` for every output element (item 10, see `convDef`).
-/
import WmmaVerify

open Wmma Wmma.Tv

def parseShape (a : List String) : Option Shape :=
  match a.map String.toNat? with
  | [some a1, some a2, some a3, some a4, some a5, some a6, some a7, some a8, some a9, some a10,
     some a11, some a12, some a13, some a14] =>
    some ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14⟩
  | _ => none

def nat! (s : String) : Nat := s.toNat?.getD 0

/-- The products `Shape.conv` adds up for every output element of a (small) shape, read off the
value of `Shape.conv` itself: with N_i input elements and N_w weight elements, `inp` is
2^(8 * i * N_w) for input element number i and `w` is 2^(8 * j) for weight element number j, so
the base-256 digit number i * N_w + j of `conv` is the number of times the sum contains the
product of the two (exact as long as no product occurs 256 times). `inp` outside the input is a
digit past all of these, reported as `out`. One line per output element:
`m n : i,j,count ...`. -/
def convDef (s : Shape) : List String :=
  let nW := s.cout * s.cin * s.taps
  let nI := s.inW * s.inH * s.cin
  let inp : Int → Int → Nat → Int := fun x y c =>
    if 0 ≤ x ∧ x < s.inW ∧ 0 ≤ y ∧ y < s.inH ∧ c < s.cin then
      (2 ^ (8 * (((y.toNat * s.inW + x.toNat) * s.cin + c) * nW)) : Nat)
    else (2 ^ (8 * (nI * nW)) : Nat)
  let w : Nat → Nat → Nat → Int := fun n c tap =>
    if n < s.cout ∧ c < s.cin ∧ tap < s.taps then (2 ^ (8 * ((n * s.cin + c) * s.taps + tap)) : Nat)
    else (2 ^ (8 * (nI * nW)) : Nat)
  (List.range s.M).flatMap fun m => (List.range s.cout).map fun n => Id.run do
    let v := (s.conv inp w m n).toNat
    let mut out := s!"{m} {n} :"
    for i in [0:nI] do
      let d := (v >>> (8 * (i * nW))) % 2 ^ (8 * nW)
      if d != 0 then
        for j in [0:nW] do
          let k := (d >>> (8 * j)) % 256
          if k != 0 then out := out ++ s!" {i},{j},{k}"
    if v >>> (8 * (nI * nW)) != 0 then out := out ++ " out"
    return out

def main (args : List String) : IO UInt32 := do
  let out ← IO.getStdout
  match args with
  | "meta" :: vn :: rest =>
    match variantByName vn, parseShape (rest.take 14), rest.drop 14 with
    | some v, some s, [my] => out.putStrLn (metaLine v s (nat! my)); return 0
    | _, _, _ => IO.eprintln "bad arguments"; return 2
  | "conv" :: vn :: rest =>
    match variantByName vn, parseShape (rest.take 14), rest.drop 14 with
    | some v, some s, [my, gx, gy, gz, ha, ao, hr, hs, ro] =>
      let g : Wg := ⟨v, s, nat! my, nat! gx, nat! gy, nat! gz,
        ⟨ha == "1", nat! ao, hr == "1", hs == "1", nat! ro⟩⟩
      for e in g.events do out.putStrLn e
      return 0
    | _, _, _ => IO.eprintln "bad arguments"; return 2
  | "pack" :: vn :: rest =>
    match variantByName vn, parseShape (rest.take 14), rest.drop 14 with
    | some v, some s, [x0, x1, ly] =>
      let P := packedK4 v s
      let ly := max (nat! ly) 1
      let yEnd := (P + ly - 1) / ly * ly
      for x in List.range' (nat! x0) (nat! x1 - nat! x0) do
        for y in List.range yEnd do
          for e in packEvents s P x y do out.putStrLn e
      return 0
    | _, _, _ => IO.eprintln "bad arguments"; return 2
  | "races" :: vn :: rest =>
    match variantByName vn, parseShape (rest.take 14), rest.drop 14 with
    | some v, some s, [my, gx, gy, gz] =>
      let g : Wg := ⟨v, s, nat! my, nat! gx, nat! gy, nat! gz, ⟨false, 0, false, false, 0⟩⟩
      if !(v.earlyReturn g.win (g.lane 0)) then
        for l in racesLines v g.nk do out.putStrLn l
      return 0
    | _, _, _ => IO.eprintln "bad arguments"; return 2
  | "convdef" :: rest =>
    match parseShape rest with
    | some s => for l in convDef s do out.putStrLn l
                return 0
    | none => IO.eprintln "bad arguments"; return 2
  | "defs" :: [vn] =>
    match variantByName vn with
    | some v =>
      let bad := defsCheck v
      if bad.isEmpty then out.putStrLn "{\"defs\":\"ok\"}"
      else for b in bad.take 20 do out.putStrLn ("{\"defs\":\"FAIL\",\"what\":\"" ++ b ++ "\"}")
      return 0
    | none => IO.eprintln "bad arguments"; return 2
  | _ => IO.eprintln "usage: tvgen meta|conv|pack|races|defs|convdef ..."; return 2

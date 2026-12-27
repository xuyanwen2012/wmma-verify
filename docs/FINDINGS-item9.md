# Item 9 findings: translation validation of the 780M ISA against the shipped SPIR-V

Run 2026-12-16 on branch `topic/item9`. Device: Radeon 780M (RDNA3, gfx1103) on amd-host,
RADV, Mesa 26.1.1. Tools: `probes isadump` (pipeline creation and the RADV dump, on the device),
the Rust crate `isa/` (no GPU: parser, interpreter, comparison, static checks, mutants) and `tv`
(item 7's SPIR-V interpreter, whose event log is the SPIR-V side). All results are in
`isa/results/780m/2026-12-16/`.

Reproduce (no GPU, from a clean clone; `lake build` first, since tv's cases run `tvgen`):
```
cd isa && CARGO_HOME=$PWD/.cargo-home cargo test --locked --release
./target/release/isa check                   # item 3, tv's 27 vAmd/vAmdU cases -> tv-compare/summary.txt, differences.txt
ISA_THREADS=4 ./target/release/isa check --kmatch   # item 3 extension, 49 reduced kmatch shapes (14 min; peak 24 GB resident with 4 threads)
./target/release/isa kmatch                  # item 4, 56 kmatch cases, every work group
./target/release/isa static                  # item 5, all 71 ISAs -> static-checks.txt
./target/release/isa mutants                 # item 6 -> mutants.txt, mutant-differences/
```
`isa static` reads `tv-compare/barrier-pairs*.txt` and `tv-compare/isa-facts*.txt`, which the two
`isa check` runs write; run those first after a change.

## Result

| Done-when item | Result | Raw output |
|---|---|---|
| 1. ISA dumps | 85 pipelines (27 tv cases, 56 kmatch cases, pack 8x8 and 8x4), **71 distinct ISAs** (69 conv, 2 pack); Mesa 26.1.1; SPIR-V sha256 = `ref/a6ac00794b/build/README.md` for all 3 modules | `cases.txt`, `isa/*.s`, `README-dump.txt`, `spirv-check.txt`, `abi.txt`, `isadump-identity.txt`, `RUNS.txt` |
| 2. Interpreter | `isa/src/{asm,machine,exec,setup}.rs`; 127 mnemonics in `exec.rs` `CITE`: 126 with their ISA guide section and page, `s_waitcnt_depctr` (not in the guide) with LLVM / Mesa sources and only its two cited encodings (section 2); anything else is an error | - |
| 3. vs SPIR-V | 27 cases, 63 work groups: **0 failures**, including the data every read moves (each datum's cardinality checked, overlapping reads must agree) and the values as numbers (rule N: 112,640 accumulator elements bit-equal, 6,490 image stores inside tv's permitted sets); extension over 49 reduced kmatch shapes (one per conv ISA tv's cases do not reach): **0 failures**; every one of the 69 conv ISAs and the pack-8x4 ISA is compared | `tv-compare/summary.txt`, `tv-compare/kmatch-shapes.txt`, `tv-compare/differences*.txt` |
| 4. Output equality | 56 of 56 kmatch cases, **every work group of every case**: 359,432 output lanes equal item 4's emulator bit for bit, 56 of 56 output digests equal the saved device digests | `kmatch-isa-run.txt` |
| 5. Static checks | 71 ISAs x (a)-(d): **0 failures** ((c), (d) do not apply to the 2 pack ISAs); path-sensitive under the specialization: (a) barrier words with their repetition counts and the work-group condition of each (early return); (c) per path end, every WMMA operand slot lane by lane, accumulator versions, each final part stored once, in the coopMatStores' barrier interval, at its coopMatStore byte and still there after every later LDS write of every wave; (d) EXEC refinement only with proven provenance, EXEC an exact lane mask through every EXEC write; every path proven to end; every instruction, on any path, one the interpreter has semantics for | `static-checks.txt` |
| 6. Mutants | **84 of 84 ISA mutants caught**; 30 of 30 perturbations of tv's log fail check 3, and the one control that rule H admits is admitted | `mutants.txt`, `mutant-differences/` (`isa/mutants.txt` lists the mutants) |

## 1. ISA dumps

- `probes isadump` (`probes/src/isadump.rs`) creates each pipeline through the same code path as
  item 4's `kernel.rs`, which follows Conv2dWmma.cpp: the same SPIR-V files, the same
  specialization constants (`cases.txt` column 4), required subgroup size 32 and full subgroups
  for the conv pipelines, none for the pack (as in the C++). It creates pipelines only (no
  dispatch). Run with `RADV_DEBUG=shaders` and `MESA_SHADER_CACHE_DISABLE=true` under the GPU
  lock (`RUNS.txt`). `isa/tools/extract.py` cuts the per-pipeline disassembly out of stderr (the
  probes binary prints a marker line before and after each pipeline), dedups by sha256 of the
  disassembly text, and writes `isa/<first 16 hex digits>.s`. The table case -> SPIR-V ->
  spec constants -> ISA sha256 is `cases.txt`. `abi.txt` holds the driver facts taken from the
  same dump (workgroup size, wave size, shared size, the ACO `p_startpgm` argument list).
- The run was repeated with the validation layer on (`isadump-validate.txt`, 0 validation
  errors or warnings). That run and an earlier trial run both give the same case -> ISA table
  and the same 71 `.s` files (`isadump-identity.txt`).
- SPIR-V: the sha256 the device run recorded, the README's and the file's agree for all three
  modules (`spirv-check.txt`, 0 mismatches).
- Sources on the host: the trial run used the worktree as committed in 6d09dc3; the final runs
  (dump, validated dump, kmatch) used 366532a (rsynced right after that commit, binary sha256
  `713f9d784f9e83b4`).
- Item 4's kmatch cases were run again on the device (`kmatch.txt`, under the lock, with
  validation: 56 cases, 0 mismatches against item 4's emulator). Its per-case output digests
  are the "saved device digests" of section 4. The ISAs of these cases come from the dump run.

## 2. The interpreter

- `asm.rs` parses the RADV disassembly text (labels, operands, modifiers, `s_clause`
  repetitions). `machine.rs` holds the state of one work group: every wave (wave32) with its
  SGPRs, VGPRs (16-bit halves addressable), EXEC, VCC, SCC, PC, and LDS. `exec.rs` holds the
  semantics. `setup.rs` sets up the RADV ABI (user SGPRs, descriptor sets, push constants,
  work-group ids, `tg_size`, local ids in v0) from the facts in `abi.txt`.
- Every executed mnemonic is in the `CITE` table: 126 of the 127 with the ISA guide section
  and page whose pseudo-code `exec.rs` follows (RDNA3 ISA reference guide, February 2023). A
  mnemonic outside the table, or an operand form not handled, stops the run with an error;
  nothing is skipped.
- The exception is `s_waitcnt_depctr` (page 0 in `CITE`). The guide's opcode tables do not
  list it; section 5.2 names it only in the clause rules, without dependency semantics. Its
  public sources are LLVM's `AMDGPUAsmUtils.cpp` (`DepCtrInfo`, the fields of the immediate:
  va_vdst 15:12, va_sdst 11:9, va_ssrc 8, hold_cnt 7, vm_vsrc 4:2, va_vcc 1, sa_sdst 0; a field
  at its maximum does not wait) and Mesa 26.1.1 `aco_ir.cpp` `parse_depctr_wait` (lines
  1590-1597). ACO emits it to resolve GFX11 VALU hazards (`aco_insert_NOPs.cpp`, e.g. lines
  1475, 1482, 1507-1522), and the 71 `.s` files hold two encodings: `0x0fff` (va_vdst = 0: wait until
  every VALU instruction in flight has written its VGPR result; 79 times) and `0xfffd` (va_vcc
  = 0: wait for in-flight VALU writes of VCC; once). The interpreter completes every
  instruction's writes before the next instruction starts, so no VALU write is ever in flight
  and both waits are satisfied at once: they have no observable effect in this serial model.
  Any other encoding is an error (test `depctr_only_cited_encodings`).
- Memory counters (5.6): a load writes its destination at issue, and the destination may be
  read (or overwritten) only after an `s_waitcnt` that covers the load. VMcnt and LDS complete
  in issue order, scalar loads out of order. An earlier read is an error (the VCC that
  `v_dual_cndmask_b32` selects by included, which its text does not show; close-out), and so is an
  `s_barrier` with an LDS operation outstanding, or an LDS byte written by one wave and
  accessed by another in the same barrier interval (a race the barriers should prevent).
- `s_barrier` (5.5): each wave runs until a barrier or the end; a barrier releases when all
  waves that have not ended wait at one.
- `v_wmma_f32_16x16x16_f16` (7.9) is computed with item 4's fitted 780M model
  (`probes::fitted::rdna3`). The interpreter also checks the wave32 operand layout (lanes 16-31
  of A and B replicate lanes 0-15).
- Two value modes. Concrete (item 4): actual f16 data, results compared bit for bit. Symbolic
  (item 3): every input, weight, bias, scale and residual element gets an index-coded f16 value
  (distinct normal values, exponents taken outward from 1.0, at most 61,440 labels per run).
  Shadow labels follow the data through moves, packs, conversions and LDS. A WMMA's result
  carries the products it summed, so an accumulator's content can be compared with tv's.

## 3. Comparison with tv's SPIR-V log

For every vAmd / vAmdU case of `tv/shapes.txt`, the work groups tv runs (`pick_wgs` or the
case's list) run on both sides. The SPIR-V side is tv's log, as `tv::kernel::run_conv` /
`run_pack` write it, never re-derived. The rules are in `isa/src/compare.rs`; the reasons are
below. **Anything not covered by a rule is a failure.**

- **L, LDS layout.** `sh[u]` (uvec4) is LDS bytes `[base + stride*u, +16)`. Base and stride are
  derived per work group from the pairs (SPIR-V `shst` element, ISA LDS write with the same
  data labels), and must agree across work groups and cases. Derived: base 0, stride 16, in
  all 27 + 49 cases. The A matrices occupy bytes [0, 5104) and the B matrices [5120, 14320) of
  the 14,336-byte allocation (`abi.txt` shared_size). Reason: SPIR-V does not fix the offset of a
  Workgroup variable; ACO chose it.
- **F, byte footprints.** Accesses are compared as sets of bytes, so access widths may differ
  (SPIR-V uvec4 / coopmat element / f16vec4 / float16_t vs ISA b128 / b64 / 2addr b32 / u16
  accesses). LDS footprints are compared per (interval, wave): a cooperative-matrix access
  belongs to its subgroup. LDS data writes and buffer and image reads are compared per
  (interval, invocation). Reason: the compiler splits and merges accesses; the bytes and the
  data are what the program observes.
- **H, hoisted reads.** A read of a resource nothing writes during the dispatch (t_in, t_bias,
  t_residual, t_scale, t_weight_packed; t_weight_src in the pack) may be issued in an earlier
  interval than in the SPIR-V. Per (invocation, resource, byte or texel), the k-th ISA read
  must come no later than the k-th SPIR-V read, and the number of reads must be equal. Reason:
  such a read returns the same value wherever it is issued, so moving it earlier is
  unobservable. A later read, a missing read or an extra read is a failure. Counted: 684,032
  buffer bytes and 42,752 texels issued earlier (tv cases).
- **D, dead reads.** An image read that the ISA does not perform at all is admitted when none
  of the four atoms of its texel occurs in any value of tv's log (image stores, LDS data,
  accumulator products). Found only in aepi4 and uepi4 (`has_scale`=1, `has_residual`=0): the
  SPIR-V fetches `t_scale` but the value reaches no store, and ACO drops the fetch. Their ISA is
  the same as that of abasic / ubasic. Reason: reads have no side effects, and the value is
  provably unused (it occurs in no event). Counted: 64.
- **M, memory barriers.** OpMemoryBarrier events are not compared: no ISA instruction of their
  own. The waits they imply are static check 5(a). Counted: 21,248.
- **P, parameters.** Built-in, UBO and push-constant reads are reported per case (SPIR-V fields
  read, UBO dwords the ISA loads), not compared per event. The ISA has them in SGPRs from the
  dispatch setup.
- **Values.** LDS data writes are compared by their f16 labels. Accumulator stores (`cmst`) are
  compared by tv's `res`/`resp` digests, recomputed from the ISA's WMMA products. LDS reads of
  the f32 pool and image stores are compared by their atom sets, with the ISA's accumulator
  atoms renamed to tv's `acc(sg,at,r,c)` through the cmst footprints. Atom sets alone do not
  see the operation (review blocker 1: `add` -> `mul` in the epilogue kept them), so the values
  are also compared as numbers (rule N).
- **Data moved by reads.** tv's log now records the data each read moves (`"data"`: the
  labels of the texel's four channels, of a buffer read's halves, of a coopMatLoad's
  elements; `tv/src/interp.rs`). The k-th ISA read of a texel or buffer half by an invocation
  must return the labels of tv's k-th read of it by that invocation (rule H's pairing), and an
  ISA LDS read of a byte of a coopMatLoad footprint in the same (interval, wave) must return
  that element's label.
- **Cardinality and overlaps (review round 2).** Every logged datum must have the size its
  event implies, else it is a failure, never a skipped comparison: 4 labels per fetch, one per
  2 bytes of a buffer read (one per pack read), rows x cols per coopMatLoad, 8 halves per LDS
  data write, 4 words per LDS read of the pool, and rows x cols non-empty numeric candidate sets
  per accumulator store (4 per image store and pool read). Before the byte footprints are
  normalized, overlapping coopMatLoads of one (interval, subgroup) must log the same label for
  every byte they share, and two ISA reads of one pool dword by one invocation in one interval
  must agree; a conflict is reported. Previously an earlier coopMatLoad's label was overwritten
  by a later one and an empty numeric list compared vacuously (perturbations t24, t25).
  Since review round 3 the `data` of every read event (fetch, buffer read, coopMatLoad, pack
  read) is checked for presence, type (a list of labels) and length on its own, before and
  independently of any pairing or rule: a read that rule D admits (aepi4's dead `t_scale`
  fetch, whose missing data used to pass) or that no ISA read pairs with is checked too. A
  malformed entry is a failure and is paired as placeholder labels, so the later reads keep
  their k-th-read pairing (an empty pack read used to panic). Perturbations t27-t29.
- **Event shape (review round 4).** Before anything reads tv's log, every event is checked for
  its kind (one this log may hold), the agent that kind belongs to, and every other field the
  comparison uses with its type (`well_formed` in `compare.rs`). A malformed event is a failure
  and is left out of the comparison. Before, a missing field other than `data` stopped the run
  with a panic (t30), and an event logged by the wrong kind of agent was compared by no rule and
  passed (t31).
- **N, numbers.** tv runs every work group a second time in a numeric mode (`tv/src/num.rs`):
  the inputs are the index codes as f16 values (the same values the ISA run reads), and each
  value is the set of results the Vulkan precision rules permit (appendix "Precision and
  Operation of SPIR-V Instructions"): FAdd, FSub, FMul and conversions are correctly rounded
  with either neighbour allowed; denormals may be flushed; without NoContraction a multiply
  feeding an add may be fused; on overflow, infinity or the largest finite value; FMin, FMax,
  FClamp, FAbs and RoundEven exact. coopMatMulAdd's order and precision are left to the
  implementation; item 4's fitted 780M model stands in for it (as in the interpreter). Its
  `num` fields are merged into the symbolic log (`tv::kernel::merge_num`, which checks that the
  two logs have the same events). Accumulator stores and LDS reads of the pool must equal tv's
  value bit for bit, and every image-store channel must be one of tv's permitted f16 values.
- **Push-constant ABI (a harness bug the numbers found).** The interpreter used to pass the
  first push-constant dwords as the inlined user SGPRs. RADV inlines exactly the dwords the
  final shader loads, in dword order (Mesa 26.1.1 `radv_shader_info.c`
  `gather_push_constant_info`, `radv_shader_args.c` `allocate_inline_push_consts`). For aepi1 /
  uepi1 these are stride, padding, `activation_a` and `residual_alpha`, for aepi2 / uepi2
  stride, padding and `residual_alpha`: not a prefix of the block, so the ISA run read a wrong
  alpha. The atom sets could not see this; the numbers did. The harness now
  derives the inlined dwords from the push members tv's log reads (`isa/src/tvcheck.rs`; the
  count must equal the user SGPRs left; the report lists them per case).
- **Barriers** per wave and interval, and returns, are compared. Each `s_barrier` instruction
  must pair with exactly one SPIR-V OpControlBarrier over all runs (`barrier-pairs*.txt`).
- Out-of-bounds diagnostics must be the same set on both sides; they are expected only in
  unoh3.
- **Reports.** Each work group's block in the report shows at most 10 failures. The complete
  list, one difference per line (one event, or one byte range per (interval, agent) for
  footprints), goes to `tv-compare/differences.txt` / `differences-kmatch.txt`, and for the
  mutants and perturbations to `mutant-differences/<id>.txt` (gzip above 1 MB).

Totals (tv cases, `summary.txt`): compared LDS data values 85,248, LDS data writes 1,363,968
bytes, LDS read footprint 1,922,464 bytes, LDS write footprint 1,814,528 bytes, accumulator
stores 440, accumulator values 112,640, barriers 664, buffer reads 909,312, buffer read data
454,656 halves, coopMatLoad data 909,312 bytes, image reads 63,642, image read data 63,642,
image stores 6,490, image store values 6,490, LDS read values 6,490, LDS read numbers 6,490,
pack reads 142,486, pack read data 71,243, pack stores 85,888. **FAILURES: 0**
(`differences.txt`: 0 lines). On the 49 reduced kmatch shapes (2x2 output, C_out 4, or 1 when
K > 10000, so that the labels suffice, with the same spec constants, stride and padding as the
item-4 case), the result is also 0 failures, with 100,352 accumulator values and 198 image store values
compared as numbers (`kmatch-shapes.txt`). The pack-8x8 ISA (item 4's local size) is not
in tv's runs; it is covered by checks 4 and 5.

## 4. Output equality with item 4

`isa kmatch` runs item 4's 56 780M kmatch cases: the same seeds and data (`probes::conv::gen_data`),
the pack-8x8 ISA, then the case's conv ISA, **every work group**. Every image store is compared
bit for bit with item 4's emulator. The digest of the whole output image (unwritten texels =
probes' sentinel) is compared with the device digest in `kmatch.txt`. Result: 56 / 56 cases,
359,432 lanes, 0 differences, 56 digests equal. No case needed a subset of work groups.

FP16 subnormals: 11 of the 56 cases produce f16 subnormal results in the ISA's conversions (k31:
26; `kmatch-isa-run.txt`, "denormal f32/f16 results"). Their digests equal the device's, so the
device keeps f16 subnormals there, as the interpreter does. No f32 subnormal result occurs.

## 5. Static checks

`isa/src/statics.rs` and `isa/src/paths.rs` (header comments: the exact definitions). Rewritten
in review round 2 (section 12): (a) now compares the work-group condition of each barrier word,
(c) the element identity of every WMMA operand slot and stored accumulator dword per path, and
(d) refines by an EXEC mask only with proven provenance. Review round 3 (section 13): EXEC is
tracked as an exact lane mask, (a) proves that every path ends (bounded barrier-free loops),
and (c) checks that the stored accumulator data survive every later store of the wave and of
the other waves.

- Values. A value analysis tracks every integer register as a small set of exact values, an
  interval, or (VGPRs) one exact value per lane of the wave32. Lane l of wave w starts with
  v0 = 32w + l, and the last SGPR argument (`tg_size`) is the wave's constant. Lane-wise
  operations stay exact, and anything that mixes lanes falls back to a set or interval.
  The analysis is EXEC-aware: a VGPR written under a partial EXEC keeps its old values in the
  other lanes. Shift counts are masked to 5 bits as in the hardware (review round 1). 64-bit
  `s_mov_b64` / `s_bfm_b64` of known values are exact; ACO sets the K-loop counter pair with
  them (an EXEC destination is never taken by that shortcut: it is an EXEC write, below).
- EXEC mask (review round 3). For the wave32 lane model, EXEC is also tracked as an exact
  32-bit mask when known (all ones at entry). Every EXEC write updates it: an EXEC destination
  of `s_mov` / `s_and` / `s_or` / `s_xor` / `s_nor` / `s_and_not1` (32- or 64-bit; wave32 uses
  the low dword) from exact operands, `v_cmpx` (old mask & the lanes where the compare holds,
  from lane-exact operands; ISA guide 16.9) and `s_and_saveexec` (D = old EXEC, EXEC = S0 & old;
  16.3); anything else, or an inexact operand, makes the mask unknown. The EXEC writes that are
  not modelled exactly (an EXEC destination not computed above, e.g. `v_cmp_*_e64 exec_lo` or
  `v_readfirstlane_b32 exec_lo`; the other saveexec forms; the wrexec forms; `s_movreld`, whose
  destination is M0-relative) also end the full-EXEC state and widen the active-lane values to
  all lanes (round 3, found after blocker 1: `s_or_saveexec_b32 s21, -1` made the mask unknown
  but left the narrowed lanes, as the 64-bit move did). Under a known mask a VGPR
  write is merged lane by lane (the active lanes get the new value, the others keep theirs), so
  lane-exact values stay exact through ACO's per-lane loops. `exec_lo` read as an operand is the
  mask, and `s_cbranch_execz` / `execnz` are decided by it when it is known. `null` reads as 0
  whatever was written to it, a 64-bit EXEC write makes EXEC_HI unknown, and
  `v_readfirstlane_b32` reads the all-lane values unless EXEC is known to be nonzero (under
  EXEC = 0 it reads lane 0, which is not active). Only an SGPR below `null` can hold a saved full
  EXEC (close-out).
- Control flow. The CFG has `s_branch`, the `s_cbranch_*` forms (both successors unless
  decided) and `s_endpgm`. Since round 3 a control transfer it does not model (`s_setpc`,
  `s_swappc`, `s_call`, `s_rfe`, `s_trap`, `s_sethalt`, the other `s_endpgm_*` forms) is an
  error instead of falling through (test `check5_unmodelled_control_transfer`).
- EXEC refinement. ACO bounds the drain loop without a branch: `s_mov_b32 sX, exec_lo`,
  `v_cmpx_le_u32 0x200, v`, `s_and_not1_b32 sA, sX, exec_lo`, `s_mov_b32 exec_lo, sA`. The
  lanes then active are those that were active and failed the compare, so v < 0x200 in them.
  The analysis narrows v only when sX is a proven copy of the EXEC from right before the
  v_cmpx (an `s_mov_b32 sX, exec_lo` with neither EXEC nor sX written in between), sA lies below
  VCC, and neither sA nor v has been written by any instruction since. Without that, the new
  EXEC may enable lanes nothing was compared in, and nothing is narrowed (review round 2,
  blocker 1).
- Work-group symbols (`paths.rs`). Values that depend on the work group are tracked as
  polynomials over Z/2^32 in `wg0..2`, `nwg0..2` (WorkgroupId, NumWorkgroups), `pc<d>`
  (push-constant dword d) and `ubo<b>.<d>` (dword d of the uniform buffer at binding b). ISA
  side: the conv ABI of `setup.rs` (the inlined push dwords, then NumWorkgroups, then
  WorkgroupId in SGPRs; which push dwords: the `push` fact of tv's log), scalar loads from the
  descriptor set and `s_buffer_load` from a uniform-buffer descriptor. SPIR-V side: loads of the
  built-ins, the push-constant block and the uniform blocks (Offset / ArrayStride), and 32-bit
  integer arithmetic. A comparison of two such values is a literal (`a <u b`, `a <s b` or
  `d == 0`, with a polarity, in one canonical form).
- (u) Instructions (close-out, section 15). Every instruction of the program, on any path, must be
  in the interpreter's table (`CITE`), with only modifiers its semantics read and with those they
  need. One table (`modifiers` in `exec.rs`, applied by `check_mods`) lists them per mnemonic, for
  the interpreter and for (u), so a modifier that the parser keeps and nothing reads cannot pass:
  scalar loads take none (no immediate offset next to the offset operand), buffer operations need
  `offen`, images `dmask`, `dim` and `unorm`, and only `v_add_nc_u32_e64` may have `clamp`.
  The element values of `op_sel`, `op_sel_hi`, `neg_lo` and `neg_hi` are checked too: each is 0 or 1;
  `v_pack_b32_f16` has a destination bit of 0 (7.2); `v_pk_*` has no element beyond its sources, and
  0 in `op_sel` and `op_sel_hi` for a constant source (7.5; a missing `op_sel_hi` means all ones);
  `v_fma_mix_f32` has one element per source. No instruction of that table writes a
  register besides its first operand, SCC and the EXEC writes above; the registers it reads
  without naming them are listed under (b). Any other mnemonic might write a second register, EXEC
  or LDS, or branch.
  The interpreter's other limits hold on every path too: `s_waitcnt_depctr` only in its two cited
  encodings, and `s_sendmsg` only as MSG_DEALLOC_VGPRS with `s_endpgm` right after it (the VGPRs
  are undefined from there on). Forms whose effect is undefined fail too: a WMMA whose D overlaps
  its A or B, or a part of its C (7.9); a VOPD whose halves write one VGPR, or any VOPD in a wave64,
  which skips it (7.6); a scalar load into anything but aligned SGPRs or VCC, so never into EXEC,
  M0 or `null` (8.1, 8.4); input modifiers
  on scalar, integer, 16-bit move or memory operations (7.2.2.1). One interpreter rule has no
  counterpart here because (c) implies it: a WMMA that reads the D of the WMMA right before it as
  A or B reads accumulator data there, and (c) admits only LDS halves.
  All 126 mnemonics the 71 ISAs use are in the table.
- (a) Barriers, path-sensitive under the specialization. Both sides are explored path by
  path. A branch on a literal the path's condition (a conjunction of literals) decides takes
  one successor; otherwise both, each with the literal or its negation added. A branch on
  anything else takes both successors with the same condition. States are keyed by (program
  point, barrier word so far, path condition, and on the ISA side the path's observation log
  for (c)) and joined only when all agree, so a loop whose trip count the specialization fixes
  (the K loop: `num_k_steps` is an OpSpecConstantOp, and ACO compares its counter with an
  immediate) is unrolled exactly. Termination (review round 3): every infinite path either
  executes barriers without end (its word outgrows every SPIR-V word: a failure) or ends in a
  cycle without an s_barrier, and every such cycle contains a backward edge (i -> t, t <= i,
  with t reaching i without passing an s_barrier). Each ISA path counts the backward edges of
  barrier-free cycles it takes, and the count is part of its state key, so these loops are
  unrolled, never joined into a fixed point; a path that takes more than 4,096 (`MAXITER`) is a
  failure ("termination not proven"). A path is therefore never dropped because revisiting a
  state adds nothing (the hole of review round 3, blocker 2): every path the exploration keeps
  reaches s_endpgm, a barrier word longer than every SPIR-V word, or the iteration bound. Each
  conv ISA has exactly one barrier-free cycle, the drain loop (`v0 += 64` per iteration until
  every lane has v0 >= 0x200; 8 iterations per wave), which the exact EXEC mask unrolls to a
  decided exit. The pack ISAs are not explored path by path; they must have no reachable loop at
  all, so every path ends (review round 4; before, a pack ISA was only checked for having no
  barrier, LDS or WMMA). Per side, each barrier word (each s_barrier named by the SPIR-V
  barrier it executed as in check 3) gets the disjunction of the conditions of the paths that
  end with it, simplified. Required: on each side the conditions of different words are
  disjoint (which word a work group takes is decided by tracked literals, not by an untracked
  branch), and every wave of the ISA has the same words with the same conditions as the SPIR-V.
  So for every value of the symbols, the ISA executes the barrier word the SPIR-V does, which
  fixes the order, the repetition count and the early return. The SPIR-V words of all 69 conv
  ISAs are `() [if 32*nwg1*wg2 + 32*wg1 >=u ubo7.0*ubo7.1] | W [if 32*nwg1*wg2 + 32*wg1 <u
  ubo7.0*ubo7.1]` with W = `s1^n s2 s3 s4` (52 ISAs, n = 2 to 575 K steps), `s1 s2 s3 s4` (7) or
  `s2 s3 s4` (10); `()` is the early return (`ubo7.0 * ubo7.1` = `out_sizes.x * out_sizes.y`
  = M, G:441-442; binding 7 is `out_sizes`). The two pack ISAs have no barrier. A dropped back edge, a skipped barrier, one
  K step too many or too few (m38, m43, m26) changes a word; the inverted early-return branch
  (m17) keeps both words but swaps their conditions, and fails (a).
  Waits (all paths): no LDS operation is outstanding at any s_barrier, and no global load is
  outstanding when its data is stored to LDS.
- (b) Memory counters (all paths, conditions not evaluated). A state-set analysis of the
  outstanding-load queues (per counter, in order as in 5.6): no register of an outstanding load
  is read or overwritten before a covering `s_waitcnt`, on any path. Of the registers the table's
  instructions read without naming them (VCC, EXEC, M0, SCC), only the VCC_LO of
  `v_dual_cndmask_b32` can be the destination of a load, and it counts as a read here and in the
  interpreter (close-out; (u) rejects loads into EXEC and M0, no load writes SCC, and
  `v_cndmask_b32_e32` prints its VCC).
- (c) WMMA. Every WMMA is `v_wmma_f32_16x16x16_f16`, and the SPIR-V MulAdds are f16 x f16 +
  f32 on 16x16 row-major fragments (any other shape or layout in tv's log is an error).
  Identity, along the same paths as (a), with ordered provenance: each VGPR half carries a tag,
  either the 16-bit half an LDS load of barrier interval iv returned, with the byte address it
  read in each lane, or part k of version v of an accumulator chain. A WMMA with C = 0 starts a
  chain, and one whose C is parts 0..7 of version v of one chain writes version v + 1. Tags move
  through `v_mov_b32` (half by half), `v_mov_b16` and `v_pack_b32_f16`; D16 loads write only
  their half; anything else gives `Other`, and so does a source modifier (`-v24.l`), a pack of an
  accumulator part, or a 16-bit move of one between different halves (close-out). Each path keeps an ordered log of its WMMAs (the tag
  of each of the 16 A and 16 B operand slots, slot 2j + h = VGPR j bits 16h..16h+15) and, from
  its first store of accumulator data on, of every LDS store (per stored dword: the tag and the
  per-lane byte address; the exact EXEC mask if known; the byte range when an address is not
  known lane by lane). Paths with different logs are not joined, so execution counts are per
  path. Per path end,
  against the SPIR-V accumulators of the subgroup (tv's log, `mul` / `accst` facts in
  `isa-facts*.txt`, which now give each fragment's `at` and stride and the layout base and
  stride):
  - a chain's WMMAs appear in version order 1, 2, ... (a restarted chain or a WMMA reading a
    stale version fails), with EXEC all ones at every WMMA;
  - each chain matches exactly one unused SPIR-V accumulator with the same number of MulAdds:
    for MulAdd t, every lane l and every slot k, A slot k holds the LDS half of interval iv(A_t)
    at the byte of A_t's element (row l % 16, column k), and B slot k the byte of B_t's element
    (row k, column l % 16) (RDNA3 WMMA operand layout, ISA guide 7.9; element addresses as in
    compare.rs);
  - every stored accumulator dword is part p of the chain's final version, stored in lane l at
    the byte of the coopMatStore element (row 2p + l / 16, column l % 16); each part of each
    chain is stored exactly once on the path, with EXEC all ones;
  - interval (review round 4): each of those stores is in the barrier interval of the SPIR-V's
    coopMatStores on the same barrier word. That interval comes from the exploration of the
    SPIR-V module in (a), which records where each path runs its coopMatStores; they must all be
    in one interval, else (c) fails. Without this a part stored after the barrier that publishes
    it passed (c): only its address and count were checked;
  - survival (review round 3): replaying the logged stores of the path in order, lane l of part
    p of each matched chain's final version is still at its coopMatStore byte at the end of the
    path. A lane of a known mask writes its dword; a lane EXEC may or may not enable, and any
    byte of a store whose address is not known lane by lane, may overwrite; a dword written at
    another byte that overlaps the part's dword overwrites part of it (LDS addresses need not
    be dword aligned; m52's zeros stored 2 bytes past wave 0's parts were seen before only
    where its last lane spills into wave 1's data, by the cross-wave rule below). Every DS
    operation that may write LDS is logged: a form the checks do not model (an atomic, an
    exchange, a 2addr form but `ds_store_2addr_stride64_b32`, ...) is a store with no address
    and an unbounded range (before, only `ds_store*` forms were logged, and m53's `ds_add_u32`
    failed (d) only). This is stronger
    than "until the barrier that publishes the pool": no LDS store follows the pool stores in
    the shipped ISAs;
  - across waves (review round 3): over all paths of every wave, per barrier interval, the
    dwords any LDS store may write (the lanes of a known mask, else all; a store with addresses
    not known lane by lane by its byte range from (d)). No other wave may store to a dword
    holding a wave's accumulator data in the interval of that store or any later one;
  - a path whose barrier word runs no cooperative-matrix operation on the SPIR-V side (the
    early return) runs no WMMA and stores no accumulator.

  The facts come from the runs of check 3 that took the non-returning word (`accword`). The
  result block of each ISA lists the chains per wave and how many path ends were checked (276
  path ends, 2 per wave: the two barrier words).
- (d) LDS bounds. Every LDS access, from the same value analysis over all paths, lies in
  [0, shared size), and its address is a multiple of the access size in every active lane on every
  path of (a) (the interpreter models no alignment mode, and stops on a misaligned access). Highest bound over the 69 conv ISAs: byte 14,320 of 14,336. The bytes per
  address come from a list of the DS loads and stores the checks model (`ds_size` in
  statics.rs: the `ds_load_*` / `ds_store_*` forms of 1 to 16 bytes and
  `ds_store_2addr_stride64_b32`); any other DS operation gets an unbounded range and fails (before
  round 3 any unlisted form counted 2 bytes, and an exchange such as `ds_storexchg_rtn_b32` was
  addressed through its destination register; the five forms the 71 ISAs use were all listed).
  Tests:
  `check5_masked_shift_lds_bound` (round 1), `check5_exec_refinement_needs_provenance` (the
  reviewer's round-2 reproducer: EXEC = lane 0, compare, `-1 & ~EXEC`; lane 14 reaches
  [14336, 14344), and (d) now fails it) and `check5_exec_refinement_stale_facts` (the fact
  outlived a 64-bit move of its SGPR before round 2's last fix; also `s_and_saveexec`),
  `check5_exec_b64_write` (round 3: `s_mov_b64 exec, -1` after the refined EXEC took the 64-bit
  shortcut and left the narrowed lanes in place; (d) reported a bound of 8 while lane 14 reaches
  [14336, 14344)), `check5_exec_implicit_writes` (round 3: the same with `s_or_saveexec_b32`,
  `s_and_not1_wrexec_b32`, `s_movreld_b32` and `v_cmp_ne_u32_e64 exec_lo`) and
  `check5_partial_and_unmodelled_lds_writes` (round 3: `ds_add_u32` and `ds_storexchg_rtn_b32`
  fail (d) and (c)).

Result: all 71 ISAs pass (a) and (b), and all 69 conv ISAs pass (c) and (d)
(`static-checks.txt`, one block per ISA and a table; 34,084 ISA blocks explored, at most 3,546
for one ISA; 37 s; two runs give the same file).

Inputs taken from check 3: the barrier pairing, the LDS layout, the inlined push dwords, and tv's
facts per ISA (per accumulator: the A/B fragments and intervals of each MulAdd, the
coopMatStore). They are SPIR-V-side facts (tv's log) or the observed correspondence; the runs
must agree on them (one `lay`, `push` and `accword` fact per ISA, else an error). The analysis
then covers every ISA path the specialization allows, including paths no run took.
Over-approximation can give a false alarm, never a missed path. The limits never produce a pass:
a barrier word longer than every SPIR-V word, more than 20,000,000 explored blocks, more than
1,024 outstanding memory operations or 2,000,000 counter states is a failure, a path
condition holds at most 8 literals (`MAXLIT`; a dropped literal is reported as a failure), and
a path takes at most 4,096 iterations of barrier-free loops (`MAXITER`; more is a failure).

## 6. Mutants

`isa/mutants.txt`: 84 mutants of 9 ISAs (52 one-line, m44 two lines, m48-m75 and m77-m79 lines inserted): the K-unrolled 1cfd5c4b, the B-fragment
assembly of 25c86de5, the K loops of 3c2396c4 and 0433aedd, abasic's d0ff06fc with padding, the
epilogues of e021c177 (aepi1) and 1cdc23cb (aepi2), and both pack ISAs. Each mutant runs
through check 3 (the first tv case of the ISA), check 4 (its first kmatch case) and check 5.
"FAIL n" is the number of failures the check reports (check 4 lists at most 10 lanes); the
complete check-3 differences of every failing mutant and perturbation are in
`mutant-differences/<id>.txt` (gzip above 1 MB). "ERROR" means the interpreter stopped with a
hard error, quoted in `mutants.txt`: a read before its covering `s_waitcnt`, an `s_barrier` with
LDS outstanding, an LDS race, a buffer, image or LDS access out of bounds, or the WMMA lane
layout.

| Mutant | Class | Check 3 | Check 4 | Check 5 | Caught by |
|---|---|---|---|---|---|
| m01 | drop `s_waitcnt vmcnt(0)` before an LDS store of a global load | ERROR (read before wait) | ERROR | FAIL 10: (a) 2, (b) 8 | 3 4 5 |
| m02 | weaken `vmcnt(9)` -> `vmcnt(10)` | ERROR | ERROR | FAIL 4: (b) | 3 4 5 |
| m03 | weaken `lgkmcnt(56)` -> `lgkmcnt(60)` before a WMMA | ERROR | ERROR | FAIL 8: (b) | 3 4 5 |
| m04 | drop `s_waitcnt lgkmcnt(0)` before `s_barrier` | ERROR (barrier with LDS outstanding) | ERROR | FAIL 6: (a) | 3 4 5 |
| m05 | remove `s_barrier` (after LDS fill) | ERROR (LDS race) | ERROR | FAIL 2: (a) | 3 4 5 |
| m06 | remove `s_barrier` (between K steps) | ERROR | ERROR | FAIL 2: (a) | 3 4 5 |
| m07 | swap WMMA A/B | FAIL 168 | FAIL 12 | FAIL 2: (c) | 3 4 5 |
| m08 | wrong accumulator (other tile's C) | FAIL 168 | FAIL 12 | FAIL 38: (c) | 3 4 5 |
| m09 | chain broken (C = 0) | FAIL 168 | FAIL 12 | FAIL 22: (c) | 3 4 5 |
| m10 | drop a WMMA | FAIL 168 | FAIL 12 | FAIL 2: (c) | 3 4 5 |
| m11 | LDS store offset (B tile) | FAIL 897 | FAIL 12 | pass | 3 4 |
| m12 | LDS load offset (A fragment) | FAIL 186 | FAIL 12 | FAIL 4: (c) | 3 4 5 |
| m13 | accumulator store, two elements swapped | FAIL 60 | FAIL 12 | FAIL 6: (c) | 3 4 5 |
| m14 | buffer load offset (packed weights) | FAIL 5078 | FAIL 12 | pass | 3 4 |
| m15 | image load coordinate x/y swapped | FAIL 2488 | FAIL 12 | pass | 3 4 |
| m16 | drop padding select (input coordinates, abasic) | FAIL 26 (out-of-bounds fetches) | n/a | pass | 3 |
| m17 | flip branch (work-group range test) | FAIL 13218 | FAIL 2 | FAIL 2: (a) | 3 4 5 |
| m18 | EXEC op `s_and` -> `s_or` (epilogue bounds mask) | ERROR (store out of bounds) | pass | FAIL 2: (d) | 3 5 |
| m19 | EXEC op: drain loop bound `0x200` -> `0x100` | FAIL 126 | FAIL 2 | pass | 3 4 |
| m20 | image store coordinate x/y swapped | ERROR (store out of bounds) | FAIL 12 | pass | 3 4 |
| m21 | drop an LDS store (A tile) | FAIL 3813 | FAIL 12 | pass | 3 4 |
| m22 | `ds_load_u16_d16_hi` -> `_d16` (B fragment) | FAIL 324 | ERROR (WMMA lane layout) | FAIL 4: (c) | 3 4 5 |
| m23 | B fragment halves swapped (`v_pack_b32_f16`) | FAIL 8 | FAIL 12 | FAIL 4: (c) | 3 4 5 |
| m24 | B fragment half from the wrong source (`v_mov_b16`) | FAIL 8 | FAIL 12 | FAIL 4: (c) | 3 4 5 |
| m25 | flip the K loop back edge | FAIL 56460 | FAIL 12 | FAIL 2: (a) | 3 4 5 |
| m26 | K loop trip count 18 -> 17 | FAIL 3952 | FAIL 12 | FAIL 2: (a) | 3 4 5 |
| m27 | drop `s_waitcnt lgkmcnt(0)` before the loop's `s_barrier` | ERROR | ERROR | FAIL 12: (a) | 3 4 5 |
| m28 | remove `s_barrier` in the K loop | ERROR (LDS race) | ERROR | FAIL 2: (a) | 3 4 5 |
| m29 | weaken `lgkmcnt(6)` -> `lgkmcnt(10)` in the K loop | ERROR | ERROR | FAIL 8: (b) | 3 4 5 |
| m30 | swap WMMA A/B (abasic) | FAIL 4 | n/a | FAIL 2: (c) | 3 5 |
| m31 | LDS store at offset 14336 (outside `sh`) | ERROR (LDS out of bounds) | n/a | FAIL 2: (d) | 3 5 |
| m32 | pack: drop `s_waitcnt vmcnt(0)` before the store | ERROR | n/a | FAIL 44: (b) | 3 5 |
| m33 | pack: EXEC op `s_and` -> `s_or` (bounds mask) | FAIL 1340 | n/a | pass | 3 |
| m34 | pack-8x8: buffer store offset | n/a | FAIL 12 (512 halves unwritten) | pass | 4 |
| m35 | drop padding select (input data mask, abasic) | FAIL 98 | n/a | pass | 3 |
| m36 | epilogue bias add -> mul (aepi1; review blocker 1) | FAIL 32 (image store values) | n/a | pass | 3 |
| m37 | epilogue ReLU max -> min (aepi2; review blocker 1) | FAIL 32 (image store values) | n/a | pass | 3 |
| m38 | drop the K loop back edge (`s_nop`; review blocker 2) | FAIL 56460 | FAIL 12 | FAIL 2: (a) | 3 4 5 |
| m39 | WMMA A fragment of the other row block (review blocker 3) | FAIL 168 | FAIL 12 | FAIL 2: (c) | 3 4 5 |
| m40 | WMMA D redirected, the stale accumulator stored (review blocker 3) | FAIL 12 | FAIL 12 | FAIL 26: (c) | 3 4 5 |
| m41 | WMMA C of the other accumulator (crossed chains) | FAIL 168 | FAIL 12 | FAIL 38: (c) | 3 4 5 |
| m42 | WMMA B fragment of the other column block | pass | FAIL 12 | FAIL 2: (c) | 4 5 |
| m43 | one K loop iteration too many (k04) | ERROR (weight read past the buffer) | ERROR | FAIL 2: (a) | 3 4 5 |
| m44 | two A fragment loads exchanged, same byte hull (review round 2) | FAIL 142 | FAIL 12 | FAIL 4: (c) | 3 4 5 |
| m45 | final accumulator parts 0 and 1 exchanged in their store (review round 2) | FAIL 60 | FAIL 12 | FAIL 6: (c) | 3 4 5 |
| m46 | two accumulator parts stored to one address inside the footprint | FAIL 66 | FAIL 12 | FAIL 4: (c) | 3 4 5 |
| m47 | A fragment read from a hole inside the A footprint | FAIL 186 | FAIL 12 | FAIL 4: (c) | 3 4 5 |
| m48 | EXEC = 0 before the first WMMAs (line inserted) | ERROR (WMMA with EXEC not all ones) | ERROR | FAIL 128: (c) | 3 4 5 |
| m49 | EXEC = 0, `s_cbranch_execz` into a loop that never ends (review round 3) | ERROR (instruction budget exhausted) | ERROR | FAIL 4: (a) | 3 4 5 |
| m50 | a final accumulator part overwritten with 0 before the barrier (review round 3) | FAIL 204 | FAIL 12 | FAIL 2: (c) | 3 4 5 |
| m51 | drain loop: `s_mov_b64 exec, -1` after the bounds mask (review round 3) | pass | pass | FAIL 4: (d) | 5 |
| m52 | zeros stored 2 bytes past two final parts (unaligned) | ERROR (misaligned LDS access, not modelled) | ERROR | FAIL 6: (c) 4, (d) 2 | 3 4 5 |
| m53 | `ds_add_u32` on a final part before the barrier | ERROR (no semantics for `ds_add_u32`) | ERROR | FAIL 12: (c) 10, (d) 1, (u) 1 | 3 4 5 |
| m54 | two final parts stored after the barrier that publishes them (review round 4) | ERROR (LDS race) | ERROR (LDS race) | FAIL 2: (c) | 3 4 5 |
| m55 | EXEC = the high half of its 64-bit copy (0), then a loop that never ends (review round 4) | ERROR (instruction budget exhausted) | ERROR | FAIL 2: (a) | 3 4 5 |
| m56 | pack: `s_endpgm` replaced by a loop that never ends (review round 4) | ERROR (instruction budget exhausted) | n/a | FAIL 1: (a) | 3 5 |
| m57 | untested branch: EXEC = 0 as the carry-out of `v_add_co_u32_e64` | pass | pass | FAIL 1: (u) | 5 |
| m58 | untested branch: a final part replaced by `v_swap_b32` (its second operand) | pass | pass | FAIL 1: (u) | 5 |
| m59 | untested branch: the halves of a final part exchanged (`v_pack_b32_f16`) | pass | pass | FAIL 6: (c) | 5 |
| m60 | untested branch: a B element negated by a source modifier | pass | pass | FAIL 4: (c) | 5 |
| m61 | untested branch: EXEC = `null` after a write to `null` | pass | pass | FAIL 46: (a) 2, (c) 40, (d) 4 | 5 |
| m62 | untested branch: EXEC = EXEC_HI after a 64-bit write of EXEC = 0 | pass | pass | FAIL 46: (a) 2, (c) 40, (d) 4 | 5 |
| m63 | untested branch: WMMA with `neg_lo` | pass | pass | FAIL 1: (u) | 5 |
| m64 | untested branch: LDS address from `v_readfirstlane_b32` under EXEC = 0 | pass | pass | FAIL 3: (d) | 5 |
| m65 | untested branch: LDS address from a saturating add | pass | pass | FAIL 3: (d) | 5 |
| m66 | untested branch: EXEC = `null` after a copy of the full EXEC to `null` | pass | pass | FAIL 46: (a) 2, (c) 40, (d) 4 | 5 |
| m67 | untested branch: EXEC = 0 copied to itself after a copy of the full EXEC to itself | pass | pass | FAIL 46: (a) 2, (c) 40, (d) 4 | 5 |
| m68 | untested branch: EXEC = EXEC_HI (0) after a copy of the full EXEC to EXEC_HI | pass | pass | FAIL 46: (a) 2, (c) 40, (d) 4 | 5 |
| m69 | untested branch: EXEC = `null` after `s_and_saveexec_b32 null, 0` | pass | pass | FAIL 46: (a) 2, (c) 40, (d) 4 | 5 |
| m70 | untested branch: the VGPRs deallocated before two final parts are stored | pass | pass | FAIL 1: (u) | 5 |
| m71 | untested branch: a WMMA whose D overlaps its A | pass | pass | FAIL 1: (u) | 5 |
| m72 | untested branch: both halves of a VOPD write a final part | pass | pass | FAIL 1: (u) | 5 |
| m73 | untested branch: A elements loaded by a misaligned 8-byte LDS read | pass | pass | FAIL 2: (d) | 5 |
| m74 | `v_dual_cndmask_b32` reads VCC before the `s_waitcnt` of the load that writes it | ERROR (read before wait) | ERROR | FAIL 1: (b) | 3 4 5 |
| m75 | untested branch: a VALU instruction under an EXEC a scalar load still writes | pass | pass | FAIL 1: (u) | 5 |
| m76 | pack-8x8: a live `v_lshlrev_b32` as half of a VOPD in this wave64 ISA | n/a | ERROR (VOPD in a wave64) | FAIL 1: (u) | 4 5 |
| m77 | scalar load with an SGPR and an immediate offset: a uniform buffer | ERROR (modifier not modelled) | ERROR | FAIL 1: (u) | 3 4 5 |
| m78 | the same: the extents that decide the early return | ERROR | ERROR | FAIL 1: (u) | 3 4 5 |
| m79 | the same: descriptors | ERROR | ERROR | FAIL 1: (u) | 3 4 5 |
| m80 | `image_load` without `unorm` | ERROR (not modelled) | ERROR | FAIL 1: (u) | 3 4 5 |
| m81 | `image_store` without `unorm` | ERROR (not modelled) | ERROR | FAIL 1: (u) | 3 4 5 |
| m82 | pack-8x8: `op_sel` destination bit set on the 32-bit result of `v_pack_b32_f16` | n/a | ERROR (breaks 7.2) | FAIL 1: (u) | 4 5 |
| m83 | `v_pk_max_f16` with `op_sel` = 1 for its constant source | ERROR (breaks 7.5) | n/a | FAIL 1: (u) | 3 5 |
| m84 | the same with `op_sel_hi` left out (all ones) | ERROR (breaks 7.5) | n/a | FAIL 1: (u) | 3 5 |

Notes:
- m18 passes check 4 on k02: in that case every lane of the epilogue is in bounds, so the OR'd
  mask changes nothing. On uearly32 it stores out of bounds, and (d) finds an unbounded LDS
  address in the now-unmasked lanes.
- m42 passes check 3 on uearly32: there the B fragment it substitutes (the other column block
  of the same K step) carries the same labels as the one it replaces, so every event, digest
  and number is the same; a mutant can only be caught by check 3 on inputs where it changes
  something. Checks 4 (other data) and 5 (operand identity) catch it.
- The static checks are not meant to catch data or address mutants in general (m11, m14-m16,
  m19-m21, m33-m37). Those are what checks 3 and 4 are for. Since review round 2, (c) does
  catch the mutants that change which LDS bytes reach a WMMA operand slot or where a final
  accumulator part is stored (m12, m13, m22-m24, m44-m47), because it compares those per lane
  and slot.
- Before review round 1, m36 and m37 passed check 3 (atom sets do not see the operation), and
  m38 to m42 passed check 5. They are the review's regressions (m38 to m40 as given by the
  reviewer, m41 to m43 added). Tests: `check3_epilogue_value_mutants_caught`,
  `check5_shipped_ok_and_mutants_caught`, and `check5_crossed_accumulator_chains` (the
  reviewer's two-line variant of m41: lines 375 and 376 exchange their C operands).
- During the first round, the first mutant run "caught" m17 and m25 only because
  `s_cbranch_scc1` was not implemented. It is now implemented (16.5) and both mutants fail on
  their merits.
- Review round 2: m17 (the inverted early return) passed check 5 because (a) compared only the
  sets of barrier words; it now fails (a), the words' work-group conditions being swapped.
  m44-m48 are the reviewer's round-2 mutations (`.scratch/review2`), each of which passed all of
  check 5 before. m48 is also an interpreter error in checks 3 and 4: the interpreter does not
  model a WMMA under a partial EXEC and stops. Test `check5_shipped_ok_and_mutants_caught`
  requires (a) for m17 and (c) for m44-m48. The check-5 counts of other mutants changed with the
  rewrite of (a) and (c) (e.g. m08 6 -> 38, m22 44 -> 4, m25 10 -> 2); every one still fails
  the same check.
- Review round 3: m49-m51 are the reviewer's three round-3 reproducers as mutants (blockers 2,
  3 and 1), each of which passed check 5 before; m52 and m53 cover the two holes found next to
  blocker 3 (section 13). m51 passes checks 3 and 4: the lanes it enables again have already
  left the drain loop's range (v0 >= 0x200), and on uearly32 and k02 the extra work changes no
  output. Over all shapes, (d) can bound their LDS reads only by byte 16,391 (of 14,336) and
  fails.
  The interpreter refuses m52's misaligned LDS access and has no `ds_add_u32` (m53); both are
  errors, not differences. Test `check5_shipped_ok_and_mutants_caught` requires (a) for m49,
  (c) for m50, m52, m53 and (d) for m51. The check-5 counts of five older mutants changed
  (m13 4 -> 6, m40 24 -> 26, m45 4 -> 6, m46 2 -> 4: survival reports the parts the mutant
  leaves out of place; m48 160 -> 128: with EXEC known to be 0 its stores write nothing); each
  still fails (c) only. Check 4 now lists the differing lanes in output order; before, the ten
  example lanes in `mutants.txt` came in hash order and changed between runs (two runs now give
  the same file).
- Close-out: m57-m73 and m75 are wrong only where WorkgroupId.x = 1234, which no work group of checks 3
  and 4 has, so only check 5 can catch them. At the mutated lines s10 holds 16 * WorkgroupId.x
  (1cfd5c4b lines 117 and 120), so their guard compares s10 with 0x4d20 = 16 * 1234. (Until the
  close-out's review m57-m70 compared it with 1234, which s10 never is: their faults were dead
  code.) Test `untested_branch_mutants_are_reachable` runs every one on work group [1234, 0, 0]
  of ulim3, where the shipped ISA has 0 differences and each mutant differs or stops the
  interpreter (`closeout/reachability.txt`). All 18 passed checks 3, 4 and 5 before their fix
  (`closeout/mutants-before.txt`; section 15). m74 and m76-m84 are on paths that run, and passed
  every check that applies too (m76, m82: checks 4 and 5; no check-3 case has the pack-8x8 ISA; m83,
  m84: checks 3 and 5; no kmatch case has theirs). m75 had 0 differences even
  on work group [1234, 0, 0]: its descriptor is valid there, and the interpreter did not see the load
  into EXEC. m53's `ds_add_u32` now also fails (u), and m52's
  unaligned store (d).

Perturbations of tv's log (case uearly32 unless named, shipped ISA; `isa/src/mutants.rs`): an `shst`,
`shld`, `cmst` or barrier moved to the next interval, a `cmld`, `imst`, `fetch` moved to the
previous one, two `shst` / `imst` / `shld` values or two `cmst` result digests swapped, a fetch
or image-store coordinate or a buffer index changed, a buffer read or a barrier removed, and
(new in review round 1) the data of two fetches, two buffer reads or two coopMatLoads swapped
and the numeric values of two image stores, two accumulator stores or two LDS reads swapped,
and (new in review round 2) a conflicting copy of the first coopMatLoad or of the first LDS
data write inserted before it (t24, t26) and the numeric values of the first accumulator store
emptied (t25), and (new in review round 3) the data of aepi4's first `t_scale` fetch removed
(t27: a dead fetch rule D admits), the data of the first pack read emptied (t28: the pack log,
which used to panic) and the first coopMatLoad's data made a list of numbers (t29), and (new in review round 4) the
`val` of the first LDS data read removed (t30) and a copy of the first image store logged by a
subgroup added (t31):
**30 of 30 fail check 3.** t24 and t25 passed before round 2 (the reviewer's
`.scratch/review2` reproducer `review_log.rs`; its third variant, t26, already failed). The buffer-data swap (t19) first passed: the data comparison kept
only the last SPIR-V read of each byte, and uearly32 reads each weight twice. It now pairs the
k-th ISA read with the k-th SPIR-V read, as rule H does. Control: a fetch moved to a later
interval is admitted, as rule H states (the ISA's read is then earlier than the SPIR-V's).

## 7. Compiler-output findings (ACO, Mesa 26.1.1, these spec constants)

- **K loop.** 31 of the 69 conv ISAs keep a K loop with a back edge (a branch back to a
  block that contains a WMMA); the other 38 are fully unrolled. In 21 of the loop ISAs, the
  two LDS buffer offsets are swapped each iteration with three `s_xor_b32` (an xor swap, e.g.
  70389404 lines 393-396).
- **Hoisting.** Global loads (input fetches, packed weights) are issued intervals ahead of the
  SPIR-V reads: rule H's counts above. The LDS tiles are double-buffered.
- **WMMAs across barriers.** WMMAs are issued after the next `s_barrier` (e.g. 1cfd5c4b lines
  373-378 after the barrier at 372, with operands loaded before it). This is legal: a WMMA
  touches registers only.
- **Accumulator registers move.** The destination is not always C's registers (1cfd5c4b line
  373 writes the B fragment's registers v[24:31]). B fragments are assembled from 16-bit LDS
  loads with `v_pack_b32_f16` / `v_mov_b16` / `v_mov_b32` (25c86de5).
- **Dead fetch.** aepi4 / uepi4 (`has_scale` without `has_residual`): the `t_scale` fetch is
  dropped, and the ISA is identical to abasic's / ubasic's (rule D).
- **LDS layout** base 0, stride 16 bytes per uvec4. The drain loop is bounded by
  `v_cmpx_le_u32 0x200, v0` + `s_and_not1_b32` on EXEC. The padding selects are VALU selects or
  AND masks on the coordinates and data.
- No compiler bug found. Every observed difference from the SPIR-V is covered by rules L, F, H,
  D, M, P, and all of them are unobservable by the Vulkan memory model for this program
  (reads of read-only resources; LDS accesses ordered by the same barriers).

## 8. Measured vs inferred

Measured (saved raw output): the ISA text per pipeline and its sha256; Mesa version; SPIR-V
sha256; the device digests (`kmatch.txt`). Computed from those by `isa` (reproducible without
GPU): every comparison, digest and static-check result above.
Inferred: that the disassembly text is the code the GPU executes, and that the guide's
pseudo-code describes the hardware (both trusted, below). The "unobservable" argument for rules
H and D is a reasoning step (stated with each rule), not a measurement.

## 9. What remains trusted

- RADV's disassembler text (`RADV_DEBUG=shaders`) as a faithful rendering of the binary. The
  encodings are in the dump, but the parser reads the mnemonics.
- The RDNA3 ISA guide's semantics, as transcribed in `exec.rs`, and the memory-counter rules
  of 5.6.
- Item 4's fitted WMMA model. Check 4 compares with the device only through the digests of the
  56 cases.
- The driver's runtime setup as modeled in `setup.rs` (user SGPRs, descriptor layout,
  `tg_size`, v0 local ids), taken from `abi.txt` and checked only by the agreement of checks 3
  and 4.
- `tv` (item 7) as the SPIR-V semantics, and the shipped SPIR-V files by sha256. Its numeric
  mode (`tv/src/num.rs`, rule N) is this work's reading of the Vulkan precision rules; the
  set of permitted results is capped at 64 candidates per value (a larger set is an error,
  none occurred), and coopMatMulAdd uses item 4's fitted model on both sides, so check 3 does
  not test the WMMA arithmetic itself (check 4 does, against the device digests).
- Timing hazards of the hardware beyond the memory counters: a missing `s_waitcnt_depctr`, or a
  wait-state rule ACO must respect, is not checked (the interpreter is serial).
- That the instructions are encodable and legal beyond the forms (u) lists. The guide has more
  restrictions (for a VOPD: the VGPR banks of its sources, the number of SGPRs and literals, 7.6);
  the compiler is trusted to keep them, and neither the interpreter nor check 5 looks at them.
  Also accepted: a 16-bit operand whose `.l` / `.h` suffix contradicts its `op_sel` bit; both sides
  follow the suffix. No encoding prints as such a text (`llvm-mc -mcpu=gfx1103` follows the suffix
  too or rejects it, and the disassembler prints both from the same bit; `closeout/modifiers.txt`).
- ISA texts built to slip past the checks, for example one keyed to a single work group, lane or
  tile, or to a shape outside the tested set. The mutants stand for plausible mistakes; a pass is no
  claim about such a text beyond what (a)-(d) and (u) prove on every path.
- The RADV push-constant inlining rule as read from the Mesa 26.1.1 source (section 3); checks
  3 and 4 agree with it, and the epilogue values match only with it.
- Paths no run takes. Checks 3 and 4 see only the work groups they run. On a path none of them
  takes, only check 5 applies, and it proves (a)-(d): the barriers, the waits, the WMMA operands
  and accumulator stores, the LDS bounds. It does not check there which data is stored to the A
  and B tiles, buffer and image addresses, or the epilogue's arithmetic. The conditions that
  separate the barrier words are the early return only (section 5 (a)).
- Coverage: ACO output for exactly these spec constants and this GPU, Mesa 26.1.1. Another
  Mesa version, another GPU or other spec constants need a new dump. Intel (B580) ISA is a
  possible follow-up; NVIDIA is out of scope.

## 10. Rules followed, and one rule broken

**Rule violation (cannot be undone).** The first reachability check on amd-host
(2026-12-16T11:58:31Z, `RUNS.txt` lines 5-10) ran `vulkaninfo --summary` **without the GPU lock
and without `MESA_SHADER_CACHE_DISABLE=true`**. `vulkaninfo` is a GPU process (it creates a
Vulkan instance and enumerates the device; no pipeline, no dispatch), so the task's rule that
every GPU process runs under the lock with `MESA_SHADER_CACHE_DISABLE=true` was broken once.
The same check also ran `flock -n <lock> true` once to see whether the lock was free (takes
and drops the lock, no GPU work). The deviation is kept in `RUNS.txt` as it happened. No result
depends on that process: the ISA texts come from the later dump runs under the lock, and
another GPU run cannot repair the deviation.

**Owner decision: accepted (2026-12-16, about 12:35 PST).** The task makes a broken host rule a review
blocker, and the reviews of rounds 2 and 3 kept it as one because only the owner could accept the
recorded deviation. The owner has accepted it: the one unlocked `vulkaninfo --summary` (device
enumeration only, no pipeline, no dispatch, no result depends on it) is not a blocker. The record
in `RUNS.txt` stays as it happened.

Every later GPU process on amd-host ran under the lock with `MESA_SHADER_CACHE_DISABLE=true`
and, for the dumps, `RADV_DEBUG=shaders` as the only other driver variable (`RUNS.txt`). Writes
on the host: `~/wmma-verify-probes/item9/` only. Local scratch: `.scratch/` in the worktree
(ignored). No device runs after the dumps; checks 3-6 need no GPU.

## 11. Review round 1

| Blocker | Fix | Evidence |
|---|---|---|
| 1. Check 3 compared image stores by atom sets only; reads logged coordinates only | tv logs the data every fetch, buffer read and coopMatLoad moves, and runs a numeric pass (rule N); check 3 compares both (section 3). The numbers exposed a harness bug, the push-constant ABI of the epilogue cases, now fixed | m36, m37 caught; t18-t23; `differences*.txt`, `mutant-differences/` hold every difference |
| 2. (a) accepted a dropped K-loop back edge | (a) compares the sets of barrier words, repetition counts included, of the ISA and of the SPIR-V under the same specialization (section 5) | m38 (the reviewer's), m43 caught by (a) |
| 3. (c) lost operand-tile and accumulator-version identity | (c) matches every accumulator chain step by step to one SPIR-V accumulator: A/B fragment hulls per MulAdd, C the current version, the final version stored over the coopMatStore hull (section 5) | m39, m40 (the reviewer's), m41, m42 caught by (c) |
| 4. (d) clamped shift counts | the interval transfer masks the count to 5 bits | test `check5_masked_shift_lds_bound` |
| 5. `s_waitcnt_depctr` without a source; blanket citation claim | LLVM / Mesa sources, the two cited encodings only, any other an error; claim corrected (section 2) | test `depctr_only_cited_encodings` |
| 6. Blanket rules statement despite the unlocked `vulkaninfo` | section 10 states the violation; `RUNS.txt` keeps it as it happened | - |

## 12. Review round 2

| Blocker | Fix | Evidence |
|---|---|---|
| 1. (d) narrowed the active lanes after `s_and_not1_b32 sA, sX, exec_lo` without knowing sX | the refinement needs sX to be a proven copy of the EXEC from right before the v_cmpx, and dies when sA, the compared VGPR or (implicitly) EXEC is written by any instruction (section 5) | tests `check5_exec_refinement_needs_provenance` (the reviewer's reproducer), `check5_exec_refinement_stale_facts` (found while fixing: the fact outlived a 64-bit move of its SGPR) |
| 2. (c) unioned LDS origins over operand slots, checked hulls, and merged observations across paths | each VGPR half carries the per-lane byte address it was read from; every WMMA A/B slot is compared lane by lane with the element the WMMA layout puts there; each final part is bound to its store address lane by lane and must be stored exactly once; paths with different observation logs are never joined, so each path end is checked on its own (section 5) | m44, m45 (the reviewer's), m46-m48 (the reviewer's other mutations) fail (c); m12, m13, m22-m24 now also fail (c) |
| 3. (a) compared only the sets of barrier words | work-group-uniform values are tracked as polynomials over the work-group, push-constant and uniform-buffer symbols; each barrier word carries the condition of its paths, which must be disjoint per side and equal between the ISA and the SPIR-V (section 5) | m17 fails (a); the SPIR-V and ISA conditions of all 69 conv ISAs are in `static-checks.txt` |
| 4. check 3 overwrote earlier `cmld` data and accepted an empty `num` list | every datum's cardinality is checked; overlapping coopMatLoads and repeated pool reads must agree before the footprints are normalized (section 3) | t24, t25 (the reviewer's perturbations) and t26 fail check 3 |
| 5. the recorded host-rule violation | kept as recorded; the owner's decision is still pending (section 10) | `RUNS.txt` lines 5-10 |

Regenerated with the final code: check 3 on the 27 tv cases and the 49 reduced kmatch shapes
(0 failures; `summary.txt` and `differences*.txt` unchanged; `isa-facts*.txt` now also hold the
layout, the inlined push dwords, each fragment's position and stride, and the barrier word of
the accumulator facts), check 4 (`kmatch-isa-run.txt` unchanged), check 5 (`static-checks.txt`:
0 failures) and the mutants (`mutants.txt`: 48 of 48, 25 of 25 perturbations). The shipped ISAs
needed no change of verdict: every finding of this round was a hole in the checker, not a
difference in ACO's output.

## 13. Review round 3

| Blocker | Fix | Evidence |
|---|---|---|
| 1. (d): `s_mov_b64 exec, -1` took the exact 64-bit shortcut and left the narrowed lanes | an EXEC destination (of any width) never takes that shortcut; EXEC is an exact lane mask through every EXEC write, and a write that makes it all ones restores the full-EXEC state with all-lane values. Found next to it: the other saveexec forms, the wrexec forms and `s_movreld` made the mask unknown but kept the narrowed lanes; they now widen them too (section 5) | tests `check5_exec_b64_write` (the reviewer's reproducer, (d) asserted), `check5_exec_implicit_writes`; m51 fails (d) |
| 2. (a): a path into a loop that never ends was dropped (the revisited state added nothing) | every ISA path counts its iterations of barrier-free cycles, which is part of its state key, so no such loop is closed by joining; more than 4,096 is a failure. A known EXEC mask decides `s_cbranch_execz` / `execnz`. A control transfer the CFG does not model is an error (section 5) | test `check5_nonterminating_path` (the reviewer's reproducer with EXEC = 0, and with EXEC unknown; (a) asserted), `check5_unmodelled_control_transfer`; m49 fails (a) |
| 3. (c): only stores of accumulator data were logged, so an overwrite disappeared | from a path's first store of accumulator data on, every LDS store is logged and replayed; each part must still be at its byte at the end of the path. Across waves, no other wave may store to a dword holding a wave's parts in that interval or later. Found next to it: a store at an unaligned, overlapping byte, and DS forms the checks do not model (atomics, exchanges), were not seen as overwrites; both now are, and those forms are unbounded for (d) (section 5) | tests `check5_clobbered_accumulator_parts` (the reviewer's reproducer, (c) asserted; and a store by the other wave only), `check5_partial_and_unmodelled_lds_writes`; m50, m52, m53 fail (c) |
| 4. check 3 skipped read data that was missing or malformed, and the pack code panicked on an empty list | the `data` of every fetch, buffer read, coopMatLoad and pack read is checked for presence, type and length on its own, whether or not a rule admits the read; a malformed entry is a failure and keeps the later reads' pairing (section 3) | t27 (the reviewer's: aepi4's dead `t_scale` fetch without data), t28 (an empty pack read), t29 fail check 3; test `check3_uearly32_matches_and_perturbations_fail` |
| 5. the recorded host-rule violation | kept as recorded; the owner's decision is still pending (section 10) | `RUNS.txt` lines 5-10 |

The reviewer's reproduction program (`.scratch/reviewer/src/main.rs`) now reports, against the
final code: (d) bound 31,752 > 14,336 for the 64-bit EXEC write (the interpreter: lane 14 at
[14336, 14344)); (a) "termination not proven" for the endless loop (the interpreter: budget
exhausted); (c) "part 6, lane 0 ... overwritten by line 396" for the clobbered final parts
(check 3: 204 differences); 1 failure for the dead fetch without data.

Regenerated with the final code (no GPU): check 3 on the 27 tv cases and the 49 reduced kmatch
shapes (0 failures; every file in `tv-compare/` unchanged), check 4 (`kmatch-isa-run.txt`
unchanged), check 5 (`static-checks.txt`: 0 failures, only the explored-block counts changed:
34,084 instead of 32,566, at most 3,546 for one ISA) and the mutants (`mutants.txt`: 53 of 53;
28 of 28 perturbations fail and the control is admitted). Tests: `cargo test --locked
--release` in `isa/` (19), `tv/` (13) and `probes/` (18) pass, and `lake build` succeeds. As in
round 2, every finding was a hole in the checker; no shipped ISA changed verdict.

## 14. Review round 4

Round 4 was stopped before a verdict was written. What it left is a reproduction program
(`.scratch/review-round4/src/main.rs`) with five probes. Each was run again here.

| Probe | Result before | Fix | Evidence |
|---|---|---|---|
| 1. a pack ISA that branches into an endless loop | check 5 passed | a pack ISA must have no reachable loop (section 5 (a)) | m56 fails (a) |
| 2. `s_mov_b64 s[20:21], exec`, then EXEC = s21 (EXEC_HI, which is 0 in wave32), `s_cbranch_execz` into an endless loop | check 5 passed: both halves of the 64-bit copy counted as copies of a full EXEC | only the low dword does (`s_mov_b64` and `s_and_saveexec_b64`) | m55 fails (a) |
| 3. two final accumulator parts stored after the barrier that publishes them | check 5 passed | (c) compares the barrier interval of each part's store with the SPIR-V's coopMatStores (section 5) | m54 fails (c) |
| 4. an `shld` event without `val` | check 3 panicked | the shape of every event is checked first (section 3) | t30, t31 fail check 3 |
| 5. probe 3 through check 3 | 0 failures | not a hole in check 3: the program replaced the ISA text on a context that had already parsed the shipped one, and the catalog served the old program. With the text really replaced, check 3 stops on an LDS race. The catalog now parses a replaced text again | m54 (check 3: ERROR), test `replaced_text_is_parsed_again` |

The mutant runs of section 6 were not affected by the stale program: they use a new context per
mutant. The table of section 6 had kept the round-2 check-5 counts of m13, m40, m45 and m46; it
now has those of `mutants.txt`.

Run again with the final code (no GPU): check 3 on the 27 tv cases (0 failures; every file in
`tv-compare/` unchanged), check 4 (`kmatch-isa-run.txt` unchanged), check 5 (`static-checks.txt`:
0 failures; the only new lines are the pack ISAs' loop check), the mutants (56 of 56; 30 of 30
perturbations fail and the control is admitted), both review programs, and `cargo test --locked
--release` in `isa/` (20 pass).
**Not run again in round 4** (run in the close-out, section 15): 8 of the 49 reduced kmatch shapes of check 3, the deep-K ones k20-k23 and
k41-k44 (4 to 6 minutes each). The other 41 were, with 0 failures and the same text as
`kmatch-shapes.txt`. That file is round 3's run of all 49; since then check 3 changed only by the
event-shape check. The close-out ran all 49 with the final code, and the 8 deep-K ones a second time with
their memory recorded: 0 failures (section 15). `tv/`, `probes/` and `lean/` are unchanged since their round-3 tests and were
not tested again.

## 15. Close-out (2026-12-26)

The diff of rounds 3 and 4 (`0514d98..404a538`) was read against one question: can a wrong ISA pass
checks 3, 4 and 5 through this code? No gap was found in the comparison code of check 3
(`compare.rs`, `tvcheck.rs`, `run.rs`) or check 4 (`kmatch.rs`). Check 5 had 28
(one per mutant), and the interpreter that checks 3 and 4 share (`exec.rs`) had the last eleven of
them too. The first 17
(m57-m73) need a branch that no work group of checks 3 and 4 takes; on a path that runs, the
interpreter executes the real effect or stops. That is not so for the last eleven (m74-m84): all but m75 are
on a path that runs and still passed every check that applies. m80 is a form the interpreter does not model, not
a proven wrong result: the guide says that image operations without a sampler are not affected by
`unorm`, but that a store must set it (10.1, table 48), which m81 breaks. m82-m84
also break a rule of the guide and are not proven wrong results. Each gap is now a mutant
(m57-m84), and all 28 passed before (`closeout/mutants-before.txt`).
m71-m73 come from the close-out's first review, which found m71; every other point where the
interpreter stops was then compared with check 5, which gave m72 and m73. m74 and m75 are the second
review's. The whole table of instructions was then read for register reads that the text does not
show, which gave m76: in a wave64 `v_dual_cndmask_b32` would also read VCC_HI, but a wave64 skips
every VOPD. m77-m81 are the third review's: the parser kept modifiers that nothing read.
m82-m84 are the fourth review's: the same for the elements of the list modifiers.

| Gap in check 5 (the last six rows: in the interpreter too) | Fix | Mutants |
|---|---|---|
| An instruction outside the interpreter's table was taken to write its first operand only: EXEC as a carry-out, `v_swap_b32` | (u): every instruction on every path must be in the table (section 5) | m57, m58 |
| Operand modifiers of a WMMA were not looked at | (u) | m63 |
| An accumulator part's tag did not tell its halves apart, and `v_pack_b32_f16` ignored source modifiers | such moves give `Other` | m59, m60 |
| `null` kept the value written to it; EXEC_HI kept its value after a 64-bit write of EXEC | `null` reads as 0; EXEC_HI is unknown after such a write | m61, m62, m69 |
| A full EXEC copied to `null`, EXEC or EXEC_HI stayed a "saved full EXEC" when that register changed | only SGPRs below `null` can hold one | m66, m67, m68 |
| `v_readfirstlane_b32` under EXEC = 0 was given an active lane's value | the all-lane values, unless EXEC is known to be nonzero | m64 |
| A saturating add (`clamp`) was computed as a wrapping one | unknown when the sum may exceed 32 bits | m65 |
| `s_sendmsg` MSG_DEALLOC_VGPRS had no effect, so VGPRs could be used after it (found in the second pass over the close-out's own changes) | (u): only right before `s_endpgm`; other messages and `depctr` encodings are rejected | m70 |
| A WMMA whose D overlaps its A or B was taken to compute the same product | (u) | m71 |
| The two halves of a VOPD writing one VGPR were taken to write in order | (u) | m72 |
| A misaligned LDS access was taken to read the bytes at its address | (d): aligned in every active lane, on every path | m73 |
| `v_dual_cndmask_b32` reads VCC_LO, which is not among its operands: a load still writing VCC was not seen | (b) counts it as a read; the interpreter checks that it is not pending | m74 |
| A scalar load into EXEC was accepted, and nothing checks that EXEC is ready; the guide forbids EXEC, M0 and `null` as destinations, and unaligned SGPRs (8.1, 8.4) | (u); an error in the interpreter | m75 |
| A VOPD was executed in a wave64, which skips it (7.6) | (u); an error in the interpreter | m76 |
| The immediate offset of a scalar load that also has an SGPR offset was ignored (8.1.1 adds both), so the uniform-buffer symbols of (a) could be wrong too | (u) and the interpreter share one table of the modifiers each instruction's semantics read; any other is an error | m77, m78, m79 |
| `unorm` was ignored | the same table: images must have it | m80, m81 |
| The element values of the list modifiers were not checked: a destination bit of `op_sel` that nothing read (7.2), `op_sel` or `op_sel_hi` = 1 for a constant source (7.5) | `check_mods` checks the values, for the interpreter and (u) | m82, m83, m84 |

To look for more of this kind, the value analysis is now tested against the interpreter: random
programs of EXEC, scalar and integer VALU instructions, with `null`, M0, VCC and EXEC among the
operands. After each program every fact of the analysis (register values, the EXEC mask, full,
saved and copied EXEC, SCC) must hold of the interpreter's wave. 200,000 programs run in `cargo
test` (`value_analysis_contains_the_interpreter`); 2,000,000 with another seed passed. With any one
of the six fixes to these rules undone, the test fails (`closeout/random-programs.txt`). It covers
straight-line programs only: not the tags of (c), nor joins of paths.

Run with the final code (0fbc555, no GPU), except the 49 kmatch shapes, which were run at 4cae000 and
cac41cb, and the tests of `tv/`, `probes/` and `lean/`, run at 6494e56 and unchanged since. From the
kmatch runs, 0fbc555 differs in check 5 (`statics.rs`, `paths.rs`), the tests, `mutants.txt`, a list
of the modifiers present (`asm.rs`), and errors added to the interpreter (`exec.rs`, the last six rows above).
They need no rerun: the change can only turn a run into an error, and only on a load into VCC still
pending, a scalar load into something else than aligned SGPRs or VCC, a VOPD in a wave64, or a
modifier that is not in the table, is missing or has an element value the guide rules out. The 71 ISA texts have none of these: all 527 scalar loads go to aligned SGPRs, none to VCC, EXEC, M0 or
`null`, and the one wave64 ISA, pack-8x8, has no VOPD (`closeout/scalar-loads.txt`);
no scalar load has an `offset:`, every modifier in them is in the table, and every element value keeps
the rules (`closeout/modifiers.txt`).
- check 3 on the 27 tv cases: 0 failures; check 4: 56 of 56; check 5: 0 failures on 71 ISAs. Every
  file these write is unchanged.
- check 3 on all 49 reduced kmatch shapes, the 8 deep-K ones (k20-k23, k41-k44) included:
  0 failures, one shape at a time (`closeout/kmatch-run.txt`; the output equals round 3's
  `kmatch-shapes.txt`, which has one added line saying so). The deep-K shapes took 5 to 9
  minutes each. Available memory was sampled only until 10:13, during k20 (lowest 5,130 MB;
  the run's own peak until then 6,038 MB): the sampling script was frozen after that (the
  supervisor of the session leaves a detached script stopped at its next fork), so for the later
  shapes of that run there is no record that 4 GB stayed available.
- the 8 deep-K shapes again, one at a time with `ISA_THREADS=1` and memory read every second
  (longest gap 2 s): 0 failures, 479 to 688 s each on a loaded machine; each output equals its block of
  `kmatch-shapes.txt`, and its barrier pairing `barrier-pairs-kmatch.txt`. Available memory never fell below
  9,443 MB; the largest process used 6,477 MB (`closeout/deepk-memory.txt`, with the outputs).
- mutants: 84 of 84 caught; 30 of 30 perturbations fail and the control is admitted
  (`mutants.txt`).
- `cargo test --locked --release`: `isa/` 24, `tv/` 13 and `probes/` 18 tests pass; `lake build`
  succeeds (`closeout/tests.txt`).

No shipped ISA changed verdict. What remains trusted is in section 9.

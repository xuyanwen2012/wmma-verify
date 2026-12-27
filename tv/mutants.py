#!/usr/bin/env python3
"""Mutation check of the item-7 comparison: python3 tv/mutants.py [-j N] [OUT_DIR] [NAME ...]

Each mutant changes one Lean definition the event generator (Events.lean, TvGen.lean) uses,
in a copy of lean/ under .scratch/mutants/<name>. Proofs the change breaks are replaced by
`sorry` in the copy (the theorems that break are listed: they catch the mutant too), tvgen is
rebuilt, and `tv check --lean <copy>/.lake/build/bin/tvgen` runs the shape set against the
shipped SPIR-V. A mutant is caught when that check reports failures. Nothing outside
.scratch/ and OUT_DIR is written; lean/ itself is never modified.
"""
import os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LEAN_BIN = os.path.expanduser('~/tools/elan/toolchains/leanprover--lean4---v4.37.0/bin')
TV = os.path.join(ROOT, 'tv/target/release/tv')

# name: (file, old, new, occurrence (0-based) of `old` in the file, description)
MUTANTS = {
    'pad-sign': ('WmmaVerify/Gather.lean', '(s.sw : Int) - s.pw', '(s.sw : Int) + s.pw', 0,
                 'aPos (G:237-241): padding added instead of subtracted on x'),
    'w-clamp': ('WmmaVerify/Dispatch.lean', 'min n4 (nn4 - 1)', 'n4', 0,
                'fetchWIdx (G:278): the min(n4, N4 - 1) clamp dropped'),
    'src-khkw': ('WmmaVerify/Weights.lean', '(n * s.cin + ci) * s.kh * s.kw + tap',
                 '(n * s.cin + ci) * s.kw * s.kw + tap', 0,
                 'srcIdx (P:51): K_h * K_w written as K_w * K_w'),
    'dil-y': ('WmmaVerify/Gather.lean', '((ty * s.dh : Nat) : Int)', '((ty * s.dw : Nat) : Int)', 1,
              'fetchInTexel (G:262-264): dilation_w used for the y tap offset'),
    'no-bar491': ('WmmaVerify/Races.lean', '[.bar 491, .mma ((nk - 1) % 2)', '[.mma ((nk - 1) % 2)', 0,
                  'kProgram (G:491): the barrier before the last MMA dropped'),
    'b-frag': ('WmmaVerify/Glue.lean', 'v.bShIdx (v.mmaK * kk) (v.bFragCol sx j)',
               'v.bShIdx (v.mmaK * kk) (v.bFragCol j sx)', 0,
               'bLoadOff (G:369): subgroup column and fragment index swapped'),
    'store-guard': ('WmmaVerify/Dispatch.lean', 'v.tileN * gx / 4 + lc4 < s.n4 then',
                    'v.tileN * gx / 4 + lc4 ≤ s.n4 then', 0,
                    'storeAt (G:420-422): channel-texel guard < N4 relaxed to <= N4'),
    'early-lt': ('WmmaVerify/Races.lean', 'decide (w.s.M ≤ (w.wgY + w.wgZ * w.numY) * v.tileM)',
                 'decide (w.s.M < (w.wgY + w.wgZ * w.numY) * v.tileM)', 0,
                 'earlyReturn (G:448-450): M <= tile start written as M < tile start'),
    'store-a-slice': ('WmmaVerify/Glue.lean', '((List.range v.aPasses).flatMap fun p => v.aWrites slice av p tid) ++',
                      '((List.range v.aPasses).flatMap fun p => v.aWrites (1 - slice) av p tid) ++', 0,
                      'storeABTid (G:331-341): the A tile written to the opposite slice (reviewer mutant)'),
    'storeab-slice': ('WmmaVerify/Glue.lean', '(List.range v.wgSize).flatMap fun tid => v.storeABTid slice av bv tid',
                      '(List.range v.wgSize).flatMap fun tid => v.storeABTid (1 - slice) av bv tid', 0,
                      'storeAB (G:331-349): every write of the work group to the opposite slice'),
    'mma-slice': ('WmmaVerify/Glue.lean', 'v.mmaLoop sh slice sy sx (v.tileK / v.mmaK) acc',
                  'v.mmaLoop sh (1 - slice) sy sx (v.tileK / v.mmaK) acc', 0,
                  'mmaStep (G:351-381): reads the opposite slice (reviewer mutant)'),
    'mainkt-final': ('WmmaVerify/Glue.lean', '  mma ((nk - 1) % 2) (kLoopT (kBodyT store mma) (nk - 1) (store 0 0 st))',
                     '  mma (nk % 2) (kLoopT (kBodyT store mma) (nk - 1) (store 0 0 st))', 0,
                     'mainKT (G:492): the final mma_step on slice nk % 2 instead of (nk - 1) % 2'),
    'races-stride': ('WmmaVerify/Races.lean', 'fun c => off + r * stride + c', 'fun c => off + r * (stride + 1) + c', 0,
                     'footprint (G:360-375, G:400-405): row stride + 1 in the model of `races` (reviewer mutant)'),
    'pool-off': ('WmmaVerify/Glue.lean', 'def cStoreOff (sy sx g j : Nat) : Nat := v.cOff g sy sx j / 4',
                 'def cStoreOff (sy sx g j : Nat) : Nat := v.cOff g sy sx j / 4 + 1', 0,
                 'cStoreOff (G:398-403): coopMatStore offset one uvec4 too high'),
    'mainK-ab-swap': ('WmmaVerify/Glue.lean', '  mainKT (fun k sl => v.storeAll sl (stage k)) v.mmaAll nk',
                      '  mainKT (fun k sl => v.storeAll sl ((stage k).2, (stage k).1)) v.mmaAll nk', 0,
                      'mainK (G:472-492): the staged A and B values swapped (reviewer round 3; mainKT and mmaAll untouched)'),
    'mainK-stage-step': ('WmmaVerify/Glue.lean', '  mainKT (fun k sl => v.storeAll sl (stage k)) v.mmaAll nk',
                         '  mainKT (fun k sl => v.storeAll sl (stage (k + 1))) v.mmaAll nk', 0,
                         'mainK: store_ab of K step k + 1 where K step k is due'),
    'mma-c-dropped': ('WmmaVerify/Glue.lean', '  acc g j r c + sumToG v.mmaK fun k =>',
                      '  (0 : R) + sumToG v.mmaK fun k =>', 0,
                      'mulAdd (G:377): D = A * B, the accumulator C dropped'),
    'mma-ab-order': ('WmmaVerify/Glue.lean', '    sh (v.aLoadAddr slice sy g kk r k) * sh (v.bLoadAddr slice sx j kk k c)',
                     '    sh (v.bLoadAddr slice sx j kk k c) * sh (v.aLoadAddr slice sy g kk r k)', 0,
                     'mulAdd (G:377): the operands in the roles B * A'),
    'mma-b-transposed': ('WmmaVerify/Glue.lean', 'sh (v.bLoadAddr slice sx j kk k c)',
                         'sh (v.bLoadAddr slice sx j kk c k)', 0,
                         'mulAdd (G:377): the B fragment read transposed'),
    'param-iv': ('WmmaVerify/Events.lean', '    for e in g.paramEvs tid (v.earlyReturn w ln) do\n      out := out.push (ev 0 (invAg tid) e)',
                 '    for e in g.paramEvs tid (v.earlyReturn w ln) do\n      out := out.push (ev 999 (invAg tid) e)', 0,
                 'interval-0 parameter events of the model moved to interval 999 (reviewer round 3)'),
    'param-value': ('WmmaVerify/Events.lean', 'paramB "stride_h" [] (toString s.sh)', 'paramB "stride_h" [] (toString s.sw)', 0,
                    'parameter event: stride_h given the value of stride_w'),
    'param-field': ('WmmaVerify/Events.lean', 'paramB "padding_h" [] (toString s.ph)', 'paramB "padding_h" [1] (toString s.ph)', 0,
                    'parameter event: wrong component path'),
    'param-insizes': ('WmmaVerify/Events.lean', 'for e in g.inSizesEv :: (g.loadAEvs tid st ++ g.loadBEvs tid st ++\n              g.storeEvs tid slice (shs.getD st #[])) ++',
                      'for e in (g.loadAEvs tid st ++ g.loadBEvs tid st ++\n              g.storeEvs tid slice (shs.getD st #[])) ++', 0,
                      'parameter event: the in_sizes reads of the staging intervals dropped from the model'),
    # round 4: the reviewer's three round-3 mutants
    'maink-a-row': ('WmmaVerify/Glue.lean', '  mainKT (fun k sl => v.storeAll sl (stage k)) v.mmaAll nk',
                    '  let store := fun k sl =>\n    let (a, b) := stage k\n    v.storeAll sl (fun item l => a (if item % v.tileM == 2 then item + 1 else item) l, b)\n  mainKT store v.mmaAll nk', 0,
                    'mainK (G:472-492): A staged from tile row 3 into row 2 (reviewer round 3; only mainK_eq admitted)'),
    'params-duplicate': ('WmmaVerify/Events.lean', '    for e in g.paramEvs tid (v.earlyReturn w ln) do',
                         '    let ps := g.paramEvs tid (v.earlyReturn w ln)\n    for e in ps ++ ps do', 0,
                         'every invocation\'s interval-0 parameter events doubled in the model (reviewer round 3)'),
    'poolread-offset': ('WmmaVerify/Glue.lean', 'applyW (v.poolW st.acc) st.sh (v.drainAddr cr lc4 q)',
                        'applyW (v.poolW st.acc) st.sh (v.drainAddr cr lc4 q + 4)', 0,
                        'poolRead (G:428): the address read +4 fp32 words (reviewer round 3; only poolRead_eq admitted)'),
    # round 4: staging
    'a-item-addr': ('WmmaVerify/Glue.lean', 'def aItemAddr (slice item l : Nat) : Nat := v.aIdx slice item * 8 + l',
                    'def aItemAddr (slice item l : Nat) : Nat := v.aIdx slice item * 8 + (l + 1) % 8', 0,
                    'aItemAddr (G:339): the fp16 lane of an A store rotated by one'),
    'b-item-addr': ('WmmaVerify/Glue.lean', 'def bItemAddr (slice item l : Nat) : Nat := v.bIdx slice item * 8 + l',
                    'def bItemAddr (slice item l : Nat) : Nat := v.bIdx slice item * 8 + (l + 1) % 8', 0,
                    'bItemAddr (G:345): the fp16 lane of a B store rotated by one'),
    'a-idx-swap': ('WmmaVerify/Glue.lean', 'v.aShIdx (item % v.tileM) (item / v.tileM)', 'v.aShIdx (item / v.tileM) (item % v.tileM)', 0,
                   'aIdx (G:339): A_SH_IDX arguments (row, uvec4 column) swapped'),
    'b-idx-swap': ('WmmaVerify/Glue.lean', 'v.bShIdx (v.bStageK item) (v.bStageCol item)', 'v.bShIdx (v.bStageCol item) (v.bStageK item)', 0,
                   'bIdx (G:345): B_SH_IDX arguments (K row, uvec4 column) swapped'),
    'a-live': ('WmmaVerify/Glue.lean', 'abbrev aLive (p tid : Nat) : Prop := v.aItems % v.wgSize = 0 ∨ p * v.wgSize + tid < v.aItems',
               'abbrev aLive (p tid : Nat) : Prop := v.aItems % v.wgSize = 0 ∨ p * v.wgSize + tid ≤ v.aItems', 0,
               'aLive (G:238, G:338): the store guard relaxed to <= (live only for a variant whose A items do not fill the passes)'),
    'a-itemof-clamp': ('WmmaVerify/Glue.lean', 'def aItemOf (p tid : Nat) : Nat := min (p * v.wgSize + tid) (v.aItems - 1)',
                       'def aItemOf (p tid : Nat) : Nat := p * v.wgSize + tid', 0,
                       'aItemOf (G:234): the clamp to the last item dropped (dead lanes still fetch)'),
    'a-stride-pad': ('WmmaVerify/Variant.lean', 'else (v.tileK + fp16PerVec4) / fp16PerVec4\ndef bStride', 'else v.tileK / fp16PerVec4\ndef bStride', 0,
                     'aStride (G:153-157): the bank-conflict padding column dropped'),
    'b-shidx-frag': ('WmmaVerify/Variant.lean', '((c / fragRowVec4) * v.tileK + k) * fragRowVec4 + c % fragRowVec4',
                     '((c / fragRowVec4) * v.tileM + k) * fragRowVec4 + c % fragRowVec4', 0,
                     'bShIdx (G:163-172, fragment layout): the column-block pitch tileM instead of tileK'),
    # round 4: mma
    'a-load-stride': ('WmmaVerify/Glue.lean', '(v.aLoadOff slice sy g kk + r * v.aStride) * 8 + k', '(v.aLoadOff slice sy g kk + r * v.bStride) * 8 + k', 0,
                      'aLoadAddr (G:364): the A fragment read with the B stride'),
    'a-load-off': ('WmmaVerify/Glue.lean', 'v.aShIdx (v.aFragRow sy g) (v.kStepC0 kk)', 'v.aShIdx (v.aFragRow g sy) (v.kStepC0 kk)', 0,
                   'aLoadOff (G:359): subgroup row and fragment index swapped'),
    'b-load-stride': ('WmmaVerify/Glue.lean', '(v.bLoadOff slice sx j kk + k * v.bStride) * 8 + c', '(v.bLoadOff slice sx j kk + k * v.aStride) * 8 + c', 0,
                      'bLoadAddr (G:374): the B fragment read with the A stride'),
    'a-load-row5': ('WmmaVerify/Glue.lean', '(v.aLoadOff slice sy g kk + r * v.aStride) * 8 + k',
                    '(v.aLoadOff slice sy g kk + (if r = 5 then 6 else r) * v.aStride) * 8 + k', 0,
                    'aLoadAddr: the A element of fragment row 5 (not a probe row) read from row 6'),
    'b-load-col5': ('WmmaVerify/Glue.lean', '(v.bLoadOff slice sx j kk + k * v.bStride) * 8 + c',
                    '(v.bLoadOff slice sx j kk + k * v.bStride) * 8 + (if c = 5 then 6 else c)', 0,
                    'bLoadAddr: the B element of fragment column 5 (not a probe column) read from column 6'),
    'mma-k-range': ('WmmaVerify/Glue.lean', '  acc g j r c + sumToG v.mmaK fun k =>', '  acc g j r c + sumToG (v.mmaK - 1) fun k =>', 0,
                    'mulAdd (G:377): the last K element of the fragment product dropped'),
    'mmaloop-kk': ('WmmaVerify/Glue.lean', '  | kk + 1, acc => v.mulAdd sh slice sy sx kk (mmaLoop sh slice sy sx kk acc)',
                   '  | kk + 1, acc => v.mulAdd sh slice sy sx (kk + 1) (mmaLoop sh slice sy sx kk acc)', 0,
                   'mmaLoop (G:354-379): MMA K step kk + 1 loaded where kk is due'),
    'mmaall-sg-swap': ('WmmaVerify/Glue.lean', 'v.mmaStep st.sh slice sy sx (st.acc sy sx)', 'v.mmaStep st.sh slice sx sy (st.acc sy sx)', 0,
                       'mmaAll (G:439): subgroup row and column swapped'),
    'mmastep-count': ('WmmaVerify/Glue.lean', '  v.mmaLoop sh slice sy sx (v.tileK / v.mmaK) acc', '  v.mmaLoop sh slice sy sx (v.tileK / v.mmaK - 1) acc', 0,
                      'mmaStep (G:354): one MMA K step too few'),
    'kstepc0': ('WmmaVerify/Shared.lean', 'def kStepC0 (kk : Nat) : Nat := v.mmaK * kk / fp16PerVec4', 'def kStepC0 (kk : Nat) : Nat := (v.mmaK * kk + 8) / fp16PerVec4', 0,
                'kStepC0 (G:355, G:363): the A fragment column offset one uvec4 too high'),
    # round 4: pool and drain
    'cstore-addr': ('WmmaVerify/Glue.lean', '(v.cStoreOff sy sx g j + r * v.cRowVec4) * 4 + c', '(v.cStoreOff sy sx g j + r * (v.cRowVec4 + 1)) * 4 + c', 0,
                    'cStoreAddr (G:404): the coopMatStore stride one uvec4 too high'),
    'drain-lane': ('WmmaVerify/Glue.lean', 'def drainAddr (cr lc4 q : Nat) : Nat := v.drainIdx cr lc4 * 4 + q',
                   'def drainAddr (cr lc4 q : Nat) : Nat := v.drainIdx cr lc4 * 4 + (q + 1) % 4', 0,
                   'drainAddr (G:428): the fp32 lane read rotated by one'),
    'drain-idx': ('WmmaVerify/Glue.lean', 'def drainIdx (cr lc4 : Nat) : Nat := (cr * v.tileN + lc4 * 4) / 4',
                  'def drainIdx (cr lc4 : Nat) : Nat := (cr * v.tileN + lc4 * 4) / 4 + 1', 0,
                  'drainIdx (G:423, G:428): the uvec4 read one too high'),
    'poolw-value': ('WmmaVerify/Glue.lean', '(v.cStoreAddr sy sx g j r c, accOf sy sx g j r c)', '(v.cStoreAddr sy sx g j r c, accOf sy sx g j c r)', 0,
                    'poolW (G:396-407): the accumulator element (c, r) stored at the address of (r, c)'),
    'poolw-addr': ('WmmaVerify/Glue.lean', '(v.cStoreAddr sy sx g j r c, accOf sy sx g j r c)', '(v.cStoreAddr sy sx g j c r, accOf sy sx g j r c)', 0,
                   'poolW (G:396-407): element (r, c) stored at the address of (c, r)'),
    'drain-row': ('WmmaVerify/Shared.lean', '(cr % v.bandRows / v.mmaM) * v.sgTileM + (cr / v.bandRows) * v.mmaM',
                  '(cr % v.bandRows / v.mmaM) * v.mmaM + (cr / v.bandRows) * v.mmaM', 0,
                  'drainRow (G:414-419): the subgroup-row pitch sgTileM replaced by mmaM'),
    'c-off': ('WmmaVerify/Shared.lean', '(g * v.sgY + sy) * v.mmaM * v.tileN + v.mmaN * (v.mmasPerSgN * sx + j)',
              '(g * v.sgY + sy) * v.mmaM * v.tileN + v.mmaN * (v.mmasPerSgN * sx + j) + 4', 0,
              'cOff (G:398-399): the coopMatStore element offset four fp32 too high'),
    # round 4: dispatch, shape
    'store-at-n4': ('WmmaVerify/Dispatch.lean', 'some (v.tileM * (gy + gz * wgY v s maxY) + lr, v.tileN * gx / 4 + lc4)',
                    'some (v.tileM * (gy + gz * wgY v s maxY) + lr, v.tileN * gx / 4 + lc4 + 1)', 0,
                    'storeAt (G:432): the channel texel stored one too high'),
    'store-at-tile': ('WmmaVerify/Dispatch.lean', 'some (v.tileM * (gy + gz * wgY v s maxY) + lr, v.tileN * gx / 4 + lc4)',
                      'some (v.tileM * (gy + gz * wgY v s maxY) + lr + 1, v.tileN * gx / 4 + lc4)', 0,
                      'storeAt (G:432): the pixel row stored one too high'),
    'nk-ceil': ('WmmaVerify/Shape.lean', 'def numKSteps (v : Variant) (s : Shape) : Nat := (4 * s.k4 + v.tileK - 1) / v.tileK',
                'def numKSteps (v : Variant) (s : Shape) : Nat := (4 * s.k4 + v.tileK) / v.tileK', 0,
                'numKSteps (G:454): ceil written as floor + 1'),
    'c4n': ('WmmaVerify/Shape.lean', 'def c4n : Nat := (s.cin + 3) / 4', 'def c4n : Nat := s.cin / 4 + 1', 0,
            'C4 (G:147): ceil(C_in / 4) written as floor + 1'),
    'n4': ('WmmaVerify/Shape.lean', 'def n4 : Nat := (s.cout + 3) / 4', 'def n4 : Nat := s.cout / 4', 0,
           'N4 (F:169): ceil(C_out / 4) written as floor'),
    'pad-sign-y': ('WmmaVerify/Gather.lean', '(m / s.wout : Nat) * (s.sh : Int) - s.ph)', '(m / s.wout : Nat) * (s.sh : Int) + s.ph)', 0,
                   'aPos (G:237-241): padding added instead of subtracted on y'),
    'loadau-c4': ('WmmaVerify/Gather.lean', '  let c4 := tuC4 + 2 * aCol\n  [(q.1, q.2, c4), (q.1, q.2, c4 + 1)]', '  let c4 := tuC4 + 2 * aCol\n  [(q.1, q.2, c4), (q.1, q.2, c4 + 2)]', 0,
                  'loadAUTexels (G:301-305): the second texel two channel texels on'),
    'fetchin-lane': ('WmmaVerify/Gather.lean', '    some (px, py, 4 * c4 + j)\n  else none\n\n/-- Texel coordinate fetch_in', '    some (px, py, 4 * c4 + (j + 1) % 4)\n  else none\n\n/-- Texel coordinate fetch_in', 0,
                     'fetchIn (G:257-272): the lane label of the staged element rotated (the fetched texel is unchanged)'),
    'pack-idx': ('WmmaVerify/Weights.lean', 'def packIdx (n4 k4 dk : Nat) : Nat := (k4 * s.n4 + n4) * 4 + dk', 'def packIdx (n4 k4 dk : Nat) : Nat := (k4 * s.n4 + n4) * 4 + (dk + 1) % 4', 0,
                 'packIdx (P:70): the packed element written at a rotated lane'),
    'pack-lane': ('WmmaVerify/Weights.lean', '  s.loadWeight (n4 * 4 + j) (c4 * 4 + dk) tap', '  s.loadWeight (n4 * 4 + dk) (c4 * 4 + j) tap', 0,
                  'packLane (P:65-74): the lane (j) and the channel offset (dk) of a pack element swapped'),
    'packed-k4': ('WmmaVerify/Shape.lean', '(s.k4 + v.tileK / 4 - 1) / (v.tileK / 4) * (v.tileK / 4)', 's.k4', 0,
                  'packedK4 (F:169-176): the rounding up to a K step dropped'),
    # round 4: barriers and the races footprint
    'trace-count': ('WmmaVerify/Races.lean', 'List.replicate (v.kStepsOf w ln - 1) 483 ++ [491, 395, 409]', 'List.replicate (v.kStepsOf w ln) 483 ++ [491, 395, 409]', 0,
                    'barrierTrace (G:479-483): one K-loop barrier too many'),
    'ctrl-sem': ('WmmaVerify/Events.lean', '⟨scopeWorkgroup, scopeWorkgroup, semAcquireRelease + semWorkgroupMemory⟩', '⟨scopeWorkgroup, scopeWorkgroup, semAcquire + semWorkgroupMemory⟩', 0,
                 'ctrlBarrier (G:63): Acquire instead of AcquireRelease semantics'),
    'membar-scope': ('WmmaVerify/Events.lean', 'def memBarrierShared : Nat × Nat := (scopeQueueFamily,', 'def memBarrierShared : Nat × Nat := (scopeWorkgroup,', 0,
                     'memBarrierShared (G:394 ...): Workgroup scope instead of QueueFamily'),
    'races-store-b': ('WmmaVerify/Races.lean', '[⟨iv, .inv tid, v.bIdx slice (v.bItemOf p tid), true⟩]', '[⟨iv, .inv tid, v.bIdx slice (v.bItemOf p tid) + 1, true⟩]', 0,
                      'races storeEvs: the B store footprint one uvec4 too high'),
    'races-mma-b': ('WmmaVerify/Races.lean', 'footprint (v.bLoadOff slice sx j kk) v.bStride v.mmaK (v.mmaN / 8)', 'footprint (v.bLoadOff slice sx j kk) v.bStride v.mmaK (v.mmaN / 8 + 1)', 0,
                    'races mmaEvs: the B fragment footprint one uvec4 too wide'),
    'races-pool': ('WmmaVerify/Races.lean', 'footprint (v.cStoreOff sy sx g j) v.cRowVec4 v.mmaM (v.mmaN / 4)', 'footprint (v.cStoreOff sy sx g j) v.cRowVec4 (v.mmaM - 1) (v.mmaN / 4)', 0,
                   'races poolEvs: the last accumulator row missing from the pool store footprint'),
    'races-drain': ('WmmaVerify/Races.lean', '        some ⟨iv, .inv tid,\n          v.drainIdx', '        some ⟨iv + 1, .inv tid,\n          v.drainIdx', 0,
                    'races drainEvs: the drain reads in the next interval'),
    # round 4: tvgen's own event plumbing
    'epi-floats': ('WmmaVerify/Events.lean', '(if e.hasAct && e.actOp == 3 then ["activation_b"] else [])', '(if e.hasAct && e.actOp == 15 then ["activation_b"] else [])', 0,
                   'epiFloats: activation_b attributed to the wrong activation op'),
    'epi-atoms': ('WmmaVerify/Events.lean', '(if g.epi.hasScale then [s!"scale({n4},0,{qq})"] else [])', '(if g.epi.hasScale then [s!"scale({n4},1,{qq})"] else [])', 0,
                  'epiAtoms: the scale texel coordinate'),
    'bias-coord': ('WmmaVerify/Events.lean', 'fetchB "t_bias" [(n4 : Int), 0]]', 'fetchB "t_bias" [(n4 : Int) + 1, 0]]', 0,
                   'drainEvs (G:429): the bias texel one channel texel on'),
    'loada-col': ('WmmaVerify/Events.lean', '(kStart / 4 + 2 * aCol + 1)]', '(kStart / 4 + 2 * aCol + 2)]', 0,
                  'loadAEvs (G:308-311): the second fetch_in texel of an A item two texels on'),
    'loadb-n4': ('WmmaVerify/Events.lean', 'bufldB "t_weight_packed" (fetchWIdx k (n4 + 1) g.s.n4)]', 'bufldB "t_weight_packed" (fetchWIdx k (n4 + 2) g.s.n4)]', 0,
                 'loadBEvs (G:324-327): the second fetch_w texel two on'),
    'chunk-addr': ('WmmaVerify/Events.lean', 'then shstB (a0 / 8) (c.map (·.2))', 'then shstB (a0 / 8 + 1) (c.map (·.2))', 0,
                   'chunkStores: the uvec4 index of a shared store one too high'),
    'param-early': ('WmmaVerify/Events.lean', '  (if early then [] else', '  (if false then [] else', 0,
                    'paramEvs: the reads after the early return made unconditionally'),
    # round 4, gap hunt: definitions that name which element something is, twins of what tv evaluates
    'acc-row': ('WmmaVerify/Shared.lean', 'def accRow (sy i r : Nat) : Nat := v.mmaM * (v.mmasPerSgM * sy + i) + r',
                'def accRow (sy i r : Nat) : Nat := v.mmaM * (v.mmasPerSgM * sy + i) + r + 1', 0,
                'accRow (G:359): the tile row an accumulator row stands for, one too high (spec side of mmaStep_eq)'),
    'row-sy': ('WmmaVerify/Glue.lean', 'def rowSy (lr : Nat) : Nat := lr / v.sgTileM', 'def rowSy (lr : Nat) : Nat := lr % v.sgTileM', 0,
               'rowSy: the subgroup row of a tile row (spec side of poolRead_eq)'),
    'col-j': ('WmmaVerify/Glue.lean', 'def colJ (col : Nat) : Nat := col % v.sgTileN / v.mmaN', 'def colJ (col : Nat) : Nat := col % v.sgTileN % v.mmaN', 0,
              'colJ: the block column of a tile column (spec side of poolRead_eq)'),
    'a-addr': ('WmmaVerify/Glue.lean', '(slice * v.ashSlice + v.aShIdx m (t / 8)) * 8 + t % 8', '(slice * v.ashSlice + v.aShIdx m (t / 8)) * 8 + (t + 1) % 8', 0,
               'aAddr (A_SH_IDX, G:161-171): the lane of A tile element (m, t) rotated (spec side of Holds)'),
    'b-addr': ('WmmaVerify/Glue.lean', '(v.bshBase + slice * v.bshSlice + v.bShIdx t (n / 8)) * 8 + n % 8', '(v.bshBase + slice * v.bshSlice + v.bShIdx t (n / 8)) * 8 + (n + 1) % 8', 0,
               'bAddr (B_SH_IDX, G:163-172): the lane of B tile element (t, n) rotated (spec side of Holds)'),
    'stage-a-lane': ('WmmaVerify/Glue.lean', 'lab (s.shaderA v tileMStart (item % v.tileM) st (8 * (item / v.tileM) + l))',
                     'lab (s.shaderA v tileMStart (item % v.tileM) st (8 * (item / v.tileM) + (l + 1) % 8))', 0,
                     'stageAG (G:235-236, G:340): lane l of an A item takes the gather of lane l + 1 (only stageA_eq-style lemmas could tie a copy)'),
    'stage-b-half': ('WmmaVerify/Glue.lean', 'else lab (s.shaderB v (n4Start + 2 * v.bStageCol item + 1) (l - 4) st (v.bStageK item))',
                     'else lab (s.shaderB v (n4Start + 2 * v.bStageCol item + 2) (l - 4) st (v.bStageK item))', 0,
                     'stageBG (G:325-327): lanes 4-7 of a B item from texel n4 + 2'),
    'shader-a-lane': ('WmmaVerify/Conv.lean', 'else s.loadA (s.aPos tileMStart aM) (st * v.tileK) (kk / 8) (kk % 8)', 'else s.loadA (s.aPos tileMStart aM) (st * v.tileK) (kk / 8) ((kk + 1) % 8)', 0,
                       'shaderA (G:296-314): the general path takes lane kk + 1 for column kk'),
    'shader-b-j': ('WmmaVerify/Conv.lean', '((st * v.tileK + kk) / 4) ((st * v.tileK + kk) % 4) j', '((st * v.tileK + kk) / 4) ((st * v.tileK + kk) % 4) ((j + 1) % 4)', 0,
                   'shaderB (G:318-328): lane j of the packed element rotated'),
    # the executable is `storeAllFast` (implemented_by, proved equal to the definition), so a
    # mutant of the definition removes the attribute as well: it then evaluates the mutated body
    'storeall-swap': ('WmmaVerify/Glue.lean', '@[implemented_by storeAllFast]\ndef storeAll {α : Type} (slice : Nat) (vals : (Nat → Nat → α) × (Nat → Nat → α)) (st : WGg α) :\n    WGg α :=\n  { st with sh := applyW (v.storeAB slice vals.1 vals.2) st.sh }', 'def storeAll {α : Type} (slice : Nat) (vals : (Nat → Nat → α) × (Nat → Nat → α)) (st : WGg α) :\n    WGg α :=\n  { st with sh := applyW (v.storeAB slice vals.2 vals.1) st.sh }', 0,
                      'storeAll (executed without implemented_by): the A and B values of a K step stored in each other\'s roles'),
    'kbody-order': ('WmmaVerify/Glue.lean', '  store (step + 1) ((step + 1) % 2) (mma (step % 2) st)', '  mma (step % 2) (store (step + 1) ((step + 1) % 2) st)', 0,
                    'kBodyT (G:479-489): store_ab of the next K step before the mma_step of this one'),
    'mainkt-prologue': ('WmmaVerify/Glue.lean', '(nk - 1) (store 0 0 st))', '(nk - 1) (store 0 1 st))', 0,
                        'mainKT (G:472-474): the prologue store into slice 1'),
    'applyw-addr': ('WmmaVerify/Glue.lean', 'ws.foldl (fun m w => fun b => if b = w.1 then w.2 else m b) sh', 'ws.foldl (fun m w => fun b => if b = w.1 + 1 then w.2 else m b) sh', 0,
                    'applyW: a write lands one element above its address'),
    'sumtog-order': ('WmmaVerify/Glue.lean', '  | n + 1, f => sumToG n f + f n', '  | n + 1, f => f n + sumToG n f', 0,
                     'sumToG (G:377): the products of a fragment summed in the opposite order'),
    'bsh-base': ('WmmaVerify/Variant.lean', 'def bshBase : Nat := 2 * v.ashSlice', 'def bshBase : Nat := 2 * v.ashSlice + 1', 0,
                 'BSH_BASE (G:180-186): the B region one uvec4 too high'),
    'a-passes': ('WmmaVerify/Variant.lean', 'def aPasses : Nat := (v.aItems + v.wgSize - 1) / v.wgSize', 'def aPasses : Nat := v.aItems / v.wgSize', 0,
                 'aPasses (G:195): ceil written as floor'),
    'tile-m-start': ('WmmaVerify/Events.lean', 'def tileMStart : Nat := g.v.tileM * (g.gy + g.gz * g.numY)', 'def tileMStart : Nat := g.v.tileM * (g.gy + g.gz * (g.numY + 1))', 0,
                     'tile_m_start (G:448, G:452): gl_NumWorkGroups.y + 1 in the tile index'),
    'n4-start': ('WmmaVerify/Events.lean', 'def n4Start : Nat := g.v.tileN * g.gx / 4', 'def n4Start : Nat := g.v.tileN * g.gx / 8', 0,
                 'n4_start (G:453): wrong divisor'),
    'lane-sg': ('WmmaVerify/Events.lean', 'def lane (tid : Nat) : LaneIn := ⟨tid, tid / g.v.sgSize⟩', 'def lane (tid : Nat) : LaneIn := ⟨tid, tid % g.v.numSubgroups⟩', 0,
                'gl_SubgroupID (G:439): tid / SUBGROUP_SIZE written as tid % numSubgroups'),
    'decode-stride': ('WmmaVerify/Events.lean', '      let stride := (a1 - a0) / elt\n', '      let stride := (a1 - a0) / elt + 1\n', 0,
                      'decodeRM: the stride read off two rows one too high'),
    'probes-list': ('WmmaVerify/Events.lean', '([0, 1, 7, n - 1].filter (· < n)).eraseDups.mergeSort', '([0, 1, 6, n - 1].filter (· < n)).eraseDups.mergeSort', 0,
                    'probes: the probe element 7 changed to 6 (the digest of the probe elements, `resp`)'),
    'fnv-prime': ('WmmaVerify/Events.lean', '* 1099511628211)', '* 1099511628213)', 0, 'fnv1a: the prime'),
    'staged-sh-step': ('WmmaVerify/Events.lean', 'let st := g.v.mainK g.stageLab (k + 1) (fun _ => 0)', 'let st := g.v.mainK g.stageLab (k + 3) (fun _ => 0)', 0,
                       'stagedSh: the memory read after k + 3 K steps instead of k + 1'),
    'drain-params': ('WmmaVerify/Events.lean', '  if (g.drainTexels tid).isEmpty then [] else (epiFloats g.epi)', '  if false then [] else (epiFloats g.epi)', 0,
                     'drainParams: the epilogue parameters read by an invocation that stores no texel as well'),
    'sg-id': ('WmmaVerify/Races.lean', 'def sgId (sy sx : Nat) : Nat := sy * v.sgX + sx', 'def sgId (sy sx : Nat) : Nat := sx * v.sgY + sy', 0,
              'sgId (G:439): gl_SubgroupID of subgroup (sy, sx) transposed'),
    'b-stride-pad': ('WmmaVerify/Variant.lean', 'else (v.tileN + fp16PerVec4) / fp16PerVec4\ndef ashSlice', 'else v.tileN / fp16PerVec4\ndef ashSlice', 0,
                     'bStride (G:153-157): the bank-conflict padding column dropped'),
    'frag-row-vec4': ('WmmaVerify/Variant.lean', 'def fragRowVec4 : Nat := 16 / fp16PerVec4', 'def fragRowVec4 : Nat := 8 / fp16PerVec4', 0,
                      'fragRowVec4 (G:153): the fragment row width of the fragment layout'),
    'c-row-vec4': ('WmmaVerify/Variant.lean', 'def cRowVec4 : Nat := v.tileN / accPerVec4', 'def cRowVec4 : Nat := v.tileN / accPerVec4 + 1', 0,
                   'C_ROW_VEC4 (G:180-186): the pool row one uvec4 too wide'),
    'ash-slice': ('WmmaVerify/Variant.lean', 'else v.tileM * v.aStride\ndef bshSlice', 'else v.tileM * (v.aStride + 1)\ndef bshSlice', 0,
                  'ASH_SLICE (G:165-168): the A slice one row too long'),
    # round 5: the reviewer's round-4 mutants
    'shape-stage-n4': ('WmmaVerify/Glue.lean', '  fun st => (s.stageA inp v tileMStart st, s.stageB w v n4Start st)',
                       '  fun st => (s.stageA inp v tileMStart st, s.stageB w v (n4Start + 1) st)', 0,
                       'Shape.stage (G:472-492, what wg_conv passes to mainK): the B half staged from n4_start + 1 (reviewer round 4; only wg_conv admitted)'),
    'param-extra-drain': ('WmmaVerify/Events.lean', '          for e in tidEv tid :: (g.drainParams tid ++ g.drainEvs resMemo tid) do',
                          '          for e in g.inSizesEv :: tidEv tid :: (g.drainParams tid ++ g.drainEvs resMemo tid) do', 0,
                          'in_sizes read added to every invocation\'s drain interval of the model (reviewer round 4)'),
    'maink-acc-row': ('WmmaVerify/Glue.lean', '  mainKT (fun k sl => v.storeAll sl (stage k)) v.mmaAll nk ⟨sh0, fun _ _ _ _ _ _ => 0⟩',
                      '  let st := mainKT (fun k sl => v.storeAll sl (stage k)) v.mmaAll nk ⟨sh0, fun _ _ _ _ _ _ => 0⟩\n  { st with acc := fun sy sx g j r c => st.acc sy sx g j (if r = 2 then 3 else r) c }', 0,
                      'mainK (G:456-492): accumulator row 2 of every block reads row 3 of the result (reviewer round 4; only mainK_eq admitted)'),
    # round 6: the reviewer's round-5 mutant
    'wgid-extra-drain': ('WmmaVerify/Events.lean', '          for e in tidEv tid :: (g.drainParams tid ++ g.drainEvs resMemo tid) do',
                         '          for e in paramB "WorkgroupId" [0] (toString g.gx) :: tidEv tid :: (g.drainParams tid ++ g.drainEvs resMemo tid) do', 0,
                         'WorkgroupId[0] read added to every invocation\'s drain interval of the model; the source reads it once into n4_start (reviewer round 5)'),
    # round 5, gap hunt: one definition or argument on the path from wg_conv to the events at a time
    'a-frag-row': ('WmmaVerify/Shared.lean', 'def aFragRow (sy i : Nat) : Nat := v.mmaM * (v.mmasPerSgM * sy + i)',
                   'def aFragRow (sy i : Nat) : Nat := v.mmaN * (v.mmasPerSgM * sy + i)', 0,
                   'aFragRow (G:359): the fragment row pitch mmaN instead of mmaM'),
    'b-frag-col': ('WmmaVerify/Shared.lean', 'def bFragCol (sx j : Nat) : Nat := v.mmaN * (v.mmasPerSgN * sx + j) / fp16PerVec4',
                   'def bFragCol (sx j : Nat) : Nat := v.mmaN * (v.sgX * sx + j) / fp16PerVec4', 0,
                   'bFragCol (G:369): the subgroup column pitch sgX instead of mmasPerSgN'),
    'b-stage-k': ('WmmaVerify/Shared.lean', 'def bStageK (item : Nat) : Nat := (item / 4 / v.bCols) * 4 + item % 4',
                  'def bStageK (item : Nat) : Nat := (item / 4 / v.bCols) * 4 + item % 2', 0,
                  'bStageK (G:247-248): the K row of a B item, low bits mod 2'),
    'b-stage-col': ('WmmaVerify/Shared.lean', 'def bStageCol (item : Nat) : Nat := item / 4 % v.bCols',
                    'def bStageCol (item : Nat) : Nat := (item / 4 + 1) % v.bCols', 0,
                    'bStageCol (G:247-248): the column of a B item rotated'),
    'sg-tile-n': ('WmmaVerify/Variant.lean', 'def sgTileN : Nat := v.tileN / v.sgX', 'def sgTileN : Nat := v.tileN / v.sgY', 0,
                  'SG_TILE_N (G:138-144): the tile width divided by sgY'),
    'a-cols': ('WmmaVerify/Variant.lean', 'def aCols : Nat := v.tileK / fp16PerVec4', 'def aCols : Nat := (v.tileK + 8) / fp16PerVec4', 0,
               'aCols (G:193): one uvec4 column too many'),
    'c-off-g': ('WmmaVerify/Shared.lean', '  (g * v.sgY + sy) * v.mmaM * v.tileN + v.mmaN * (v.mmasPerSgN * sx + j)',
                '  (sy * v.mmasPerSgM + g) * v.mmaM * v.tileN + v.mmaN * (v.mmasPerSgN * sx + j)', 0,
                'cOff (G:398-399): the block row (g, sy) order swapped'),
    'drain-row-band': ('WmmaVerify/Shared.lean', '(cr / v.bandRows) * v.mmaM + cr % v.bandRows % v.mmaM', '(cr / v.bandRows) * v.sgTileM + cr % v.bandRows % v.mmaM', 0,
                       'drainRow (G:414-419): the band pitch sgTileM instead of mmaM'),
    'fetchin-mask': ('WmmaVerify/Gather.lean', '4 * c4 + j < s.cin then\n    some (px, py, 4 * c4 + j)', '4 * c4 + j ≤ s.cin then\n    some (px, py, 4 * c4 + j)', 0,
                     'fetchIn (G:257-272): the channel mask < C_in relaxed to <='),
    'fetchin-px': ('WmmaVerify/Gather.lean', '  let px : Int := origin.1 + (((tap - ty * s.kw) * s.dw : Nat) : Int)\n  let py : Int := origin.2 + ((ty * s.dh : Nat) : Int)\n  if (tap < s.taps',
                   '  let px : Int := origin.1 + (((tap - ty * s.kw) * s.dh : Nat) : Int)\n  let py : Int := origin.2 + ((ty * s.dh : Nat) : Int)\n  if (tap < s.taps', 0,
                   'fetchIn (G:262-264): dilation_h used for the x tap offset (the labels of the staged values; the fetch coordinates come from fetchInTexel)'),
    'fetchintexel-zero': ('WmmaVerify/Gather.lean', 'then (px, py, c4) else (0, 0, 0)', 'then (px, py, c4) else (0, 0, 1)', 0,
                          'fetchInTexel (G:271): the texel read for a masked tap is (0, 0, 1)'),
    'loadau-mask': ('WmmaVerify/Gather.lean', 'if tuTap < s.taps ∧ toU px < s.inW ∧ toU py < s.inH then some (px, py, 4 * c4 + i % 4)',
                    'if tuTap < s.taps ∧ toU px ≤ s.inW ∧ toU py < s.inH then some (px, py, 4 * c4 + i % 4)', 0,
                    'loadAU (G:288-306): the x bound of the tap mask relaxed'),
    'apos-clamp': ('WmmaVerify/Gather.lean', '  let m := min (tileMStart + aM) (s.M - 1)\n  ((m % s.wout', '  let m := tileMStart + aM\n  ((m % s.wout', 0,
                   'aPos (G:237-241): the clamp of rows past the last pixel dropped'),
    'apos-x': ('WmmaVerify/Gather.lean', '((m % s.wout : Nat) * (s.sw : Int) - s.pw,', '((m % s.wout : Nat) * (s.sh : Int) - s.pw,', 0,
               'aPos (G:237-241): stride_h used for the x position'),
    'loadweight-guard': ('WmmaVerify/Weights.lean', 'if n ≥ s.cout ∨ ci ≥ s.cin ∨ tap ≥ s.kh * s.kw then none', 'if n ≥ s.cout ∨ ci > s.cin ∨ tap ≥ s.kh * s.kw then none', 0,
                         'loadWeight (P:48): the C_in guard relaxed'),
    'fetchw-low': ('WmmaVerify/Dispatch.lean', ' * 4 + (k &&& 3)', ' * 4 + (k &&& 1)', 0,
                   'fetchWIdx (G:278): the f16vec4 component of k masked with 1'),
    'in-sizes-val': ('WmmaVerify/Events.lean', 'arr [toString g.s.inW, toString g.s.inH, toString g.s.cin, "1"]', 'arr [toString g.s.inH, toString g.s.inW, toString g.s.cin, "1"]', 0,
                     'inSizesEv: the width and height of in_sizes swapped'),
    'param-out-sizes': ('WmmaVerify/Events.lean', 'paramB "out_sizes" [1] (toString s.hout)', 'paramB "out_sizes" [1] (toString s.wout)', 0,
                        'paramEvs: out_sizes.y given the value of out_sizes.x'),
    'loadb-k': ('WmmaVerify/Events.lean', '    let k := st * v.tileK + v.bStageK item\n    let n4 := g.n4Start', '    let k := st * v.tileK + v.bStageK item + 1\n    let n4 := g.n4Start', 0,
                'loadBEvs (G:324-327): the K row of fetch_w one too high'),
    'loada-origin': ('WmmaVerify/Events.lean', '    let origin := s.aPos g.tileMStart (item % v.tileM)', '    let origin := s.aPos g.tileMStart (item % v.tileM + 1)', 0,
                     'loadAEvs (G:308-311): the tile row of the gather one too high'),
    'drain-t': ('WmmaVerify/Events.lean', '    let t := tid + it * v.wgSize', '    let t := tid + it * v.sgSize', 0,
                'drainTexels (G:411-435): the loop stride SUBGROUP_SIZE instead of WG_SIZE'),
    'drain-tpr': ('WmmaVerify/Events.lean', '  let tpr := v.tileN / 4\n  (List.range (v.tileM * tpr))', '  let tpr := v.tileN / 8\n  (List.range (v.tileM * tpr))', 0,
                  'drainTexels (G:411-435): texels per row WG_TILE_N / 8'),
    'imst-pos': ('WmmaVerify/Events.lean', '[((m % s.wout : Nat) : Int), ((m / s.wout : Nat) : Int), (n4 : Int)]', '[((m % s.wout : Nat) : Int), ((m / s.hout : Nat) : Int), (n4 : Int)]', 0,
                 'drainEvs (G:432): the output row m / H_out instead of m / W_out'),
    'ret-iv': ('WmmaVerify/Events.lean', 'out := out.push (ev tr.length (invAg tid) retB)', 'out := out.push (ev (tr.length + 1) (invAg tid) retB)', 0,
               'events: the return reported one interval late'),
    'memo-acc-col': ('WmmaVerify/Events.lean', '  ⟨st.sh, fun sy sx gi j r c => tbl.getD (ix sy sx gi j r c) 0⟩', '  ⟨st.sh, fun sy sx gi j r c => tbl.getD (ix sy sx gi j c r) 0⟩', 0,
                     'memoAcc: the table of the mainK result read at (c, r) instead of (r, c)'),
    'poolread-sh': ('WmmaVerify/Glue.lean', 'applyW (v.poolW st.acc) st.sh (v.drainAddr cr lc4 q)', 'applyW (v.poolW st.acc) st.sh (v.drainAddr cr lc4 (q + 1) % 4 + 4 * (v.drainIdx cr lc4))', 0,
                    'poolRead (G:428): the lane read q + 1 (only poolRead_eq admitted)'),
    'kprogram-mma': ('WmmaVerify/Races.lean', '[.bar 491, .mma ((nk - 1) % 2)', '[.bar 491, .mma (nk % 2)', 0,
                     'kProgram (G:492): the final mma_step of the races program on slice nk % 2'),
    'vala-swap': ('WmmaVerify/Conv.lean', '  | some (x, y, c) => inp x y c', '  | some (x, y, c) => inp y x c', 0,
                  'valA (G:296-314 fetch result): the input element read at (y, x) (what Shape.stage hands to mainK)'),
    'valb-swap': ('WmmaVerify/Conv.lean', '  | some (n, c, tap) => w n c tap', '  | some (n, c, tap) => w c n tap', 0,
                  'valB: the weight element read at (c, n) (what Shape.stage hands to mainK)'),
    'xe2-mmam': ('WmmaVerify/Variant.lean', '{ mmaM := 8, mmaN := 16, mmaK := 16, tileM := 32, tileN := 64, tileK := 16,', '{ mmaM := 16, mmaN := 16, mmaK := 16, tileM := 32, tileN := 64, tileK := 16,', 0,
                 'vXe2: MMA_M 16 instead of 8'),
    'amd-sg': ('WmmaVerify/Variant.lean', 'sgX := 2, sgY := 1, sgSize := 32, fragLayout := false', 'sgX := 1, sgY := 2, sgSize := 32, fragLayout := false', 0,
               'vAmd: the subgroup grid 1 x 2 instead of 2 x 1'),
    'xe2-frag': ('WmmaVerify/Variant.lean', 'sgX := 4, sgY := 2, sgSize := 16, fragLayout := true, tapUniform := true }', 'sgX := 4, sgY := 2, sgSize := 16, fragLayout := false, tapUniform := true }', 0,
                 'vXe2: the row-major staging layout instead of the fragment layout'),
    'loopops-order': ('WmmaVerify/Races.lean', '[.bar 483, .mma (n % 2), .storeAB ((n + 1) % 2)]', '[.bar 483, .storeAB ((n + 1) % 2), .mma (n % 2)]', 0,
                      'loopOps (G:479-489): store_ab before mma_step in the races program'),
    'pack-ret': ('WmmaVerify/Events.lean', '  let ret := x ≥ s.n4 ∨ y ≥ P', '  let ret := x > s.n4 ∨ y ≥ P', 0,
                 'packEvents (P:61-63): the return for n4 > N4 instead of n4 >= N4'),
    'pack-dims1': ('WmmaVerify/Events.lean', '(if x < s.n4 then [ev 0 ag (paramB "dims1"', '(if x ≤ s.n4 then [ev 0 ag (paramB "dims1"', 0,
                   'packEvents (P:54-63): the dims1 read for n4 <= N4'),
    'num-y': ('WmmaVerify/Events.lean', 'def numY : Nat := wgY g.v g.s g.maxY', 'def numY : Nat := wgY g.v g.s g.maxY + 1', 0,
              'gl_NumWorkGroups.y of the model one too high'),
    'epi-resop': ('WmmaVerify/Events.lean', '(if e.hasRes && (e.resOp == 0 || e.resOp == 1) then ["residual_alpha"] else [])', '(if e.hasRes && (e.resOp == 0) then ["residual_alpha"] else [])', 0,
                  'epiFloats: residual_alpha read for residual op 0 only'),
    'tid-drain': ('WmmaVerify/Events.lean', '          for e in tidEv tid :: (g.drainParams tid ++ g.drainEvs resMemo tid) do', '          for e in g.drainParams tid ++ g.drainEvs resMemo tid do', 0,
                  'the gl_LocalInvocationID.x read of drain\'s output loop (G:412) dropped from the model'),
    'tid-store': ('WmmaVerify/Events.lean', ' ++ (if iv = 0 then [] else [tidEv tid]) do', ' ++ ([] : List String) do', 0,
                  'the gl_LocalInvocationID.x read of store_ab (G:336) dropped from the model in the loop intervals'),
    'bsh-slice': ('WmmaVerify/Variant.lean', 'else v.tileK * v.bStride\n', 'else v.tileK * (v.bStride + 1)\n', 0,
                  'BSH_SLICE (G:165-168): the B slice one row too long'),
}

DECL = re.compile(r'^(private |protected )?(theorem|lemma) ')


def run(cmd, cwd, env=None):
    return subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True)


def theorem_start(lines, line):
    """0-based index of the header of the theorem containing 1-based `line`, or None."""
    i = line - 1
    if lines[i].startswith('/-'):  # an error reported at the doc comment of a declaration
        while i < len(lines) and not DECL.match(lines[i]) and not lines[i].startswith(('def ', 'abbrev ', 'structure ')):
            i += 1
        if i >= len(lines):
            return None
    while i >= 0 and not DECL.match(lines[i]):
        if lines[i] and not lines[i][0].isspace() and not lines[i].startswith(('--', '/-', '-/')):
            return None  # a top-level line that is not a theorem: the error is in a definition
        i -= 1
    return i if i >= 0 else None


def sorry_theorems(path, err_lines):
    """Replace by sorry the proofs of the theorems containing the 1-based `err_lines`.
    Returns their names, or None when an error lies outside a theorem."""
    lines = open(path).read().split('\n')
    starts = set()
    for l in err_lines:
        st = theorem_start(lines, l)
        if st is None:
            return None
        starts.add(st)
    names = []
    for start in sorted(starts, reverse=True):
        hdr = lines[start].split()
        names.append(hdr[2] if hdr[0] in ('private', 'protected') else hdr[1])
        end = start + 1
        while end < len(lines) and not (lines[end] and not lines[end][0].isspace()):
            end += 1
        body = '\n'.join(lines[start:end])
        m = re.search(r':=\s*by\b', body)
        if not m:
            m = re.search(r'\n  \| ', body)  # a proof by pattern matching: cut at its first alternative
            if m:
                lines[start:end] = (body[:m.start()] + ' := by sorry\n').split('\n')
                continue
            m = re.search(r':=\s*$|:=\s', body, re.M)
        if not m:
            return None
        lines[start:end] = (body[:m.start()] + ':= by sorry\n').split('\n')
    open(path, 'w').write('\n'.join(lines))
    return names


def build_mutant(name, work):
    f, old, new, occ, _ = MUTANTS[name]
    lean = os.path.join(work, 'lean')
    if os.path.exists(work):
        shutil.rmtree(work)
    os.makedirs(work)
    shutil.copytree(os.path.join(ROOT, 'lean'), lean, symlinks=True)
    p = os.path.join(lean, f)
    s = open(p).read()
    idx = -1
    for _ in range(occ + 1):
        idx = s.find(old, idx + 1)
        if idx < 0:
            raise SystemExit(f'{name}: occurrence {occ} of {old!r} not found in {f}')
    open(p, 'w').write(s[:idx] + new + s[idx + len(old):])
    env = dict(os.environ, PATH=LEAN_BIN + ':' + os.environ['PATH'])
    sorried = []
    for _ in range(200):
        r = run(['lake', 'build', 'tvgen'], lean, env)
        if r.returncode == 0:
            return lean, sorried
        errs = sorted({(m.group(1), int(m.group(2)))
                       for m in re.finditer(r'error: (WmmaVerify/[\w/]+\.lean|\w+\.lean):(\d+):\d+:', r.stdout + r.stderr)},
                      key=lambda e: (e[0], -e[1]))
        if not errs:
            raise SystemExit(f'{name}: build failed without a located error:\n{r.stdout[-3000:]}{r.stderr[-2000:]}')
        byfile = {}
        for (ef, el) in errs:
            byfile.setdefault(ef, []).append(el)
        for ef, els in byfile.items():
            names = sorry_theorems(os.path.join(lean, ef), els)
            if names is None:
                raise SystemExit(f'{name}: error outside a theorem in {ef} at {els}:\n{r.stdout[-3000:]}')
            short = ef.removeprefix('WmmaVerify/').removesuffix('.lean')
            sorried += [f'{short}.{t}' for t in names]
    raise SystemExit(f'{name}: too many rebuilds')


def one(name, out):
    res = os.path.join(out, name, 'result.txt')
    if os.path.exists(res):  # resumable: a finished mutant of an interrupted run
        t = open(res).read()
        return (t.startswith('CAUGHT'), t[len('CAUGHT\n') if t.startswith('CAUGHT') else len('MISSED\n'):])
    try:
        caught, text = one_run(name, out)
    except SystemExit as e:
        caught, text = False, f"{name:12} BUILD-ERROR  {e}"
    os.makedirs(os.path.join(out, name), exist_ok=True)
    open(res, 'w').write(('CAUGHT' if caught else 'MISSED') + '\n' + text)
    return caught, text


def one_run(name, out):
    work = os.path.join(ROOT, '.scratch/mutants', name)
    lean, sorried = build_mutant(name, work)
    exe = os.path.join(lean, '.lake/build/bin/tvgen')
    d = os.path.join(out, name)
    os.makedirs(d, exist_ok=True)
    only = ['--only', os.environ['TV_ONLY']] if os.environ.get('TV_ONLY') else []  # a quick run on one case
    r = run([TV, 'check', '--lean', exe, '--out', d] + only, ROOT)
    open(os.path.join(d, 'report.txt'), 'w').write(r.stdout)
    m = re.search(r'failures: (\d+)', r.stdout)
    fails = int(m.group(1)) if m else -1
    bad = [l for l in r.stdout.split('\n') if 'MISMATCH' in l or 'NOT A BIJECTION' in l or 'diagnostics' in l]
    diffs = [l.strip() for l in r.stdout.split('\n') if l.strip().startswith(('spv  only', 'lean only'))][:2]
    caught = fails > 0  # an error of the tool (no number of failures) is not a catch
    shutil.rmtree(work, ignore_errors=True)
    return (caught, f"{name:12} {'CAUGHT' if caught else 'MISSED'}  failures {fails}  ({MUTANTS[name][4]})\n"
            f"  first failing lines: {bad[:2]}\n  first differing events: {diffs}\n"
            f"  proofs replaced by sorry in the mutant copy: {', '.join(sorried) or 'none'}"
            + (f"\n  tv exit {r.returncode}: {r.stderr.strip()[-300:]}" if r.returncode not in (0, 1) else ''))


def main():
    args = sys.argv[1:]
    jobs = 1
    if args[:1] == ['-j']:
        jobs = int(args[1])
        args = args[2:]
    out = args[0] if args else os.path.join(ROOT, '.scratch/mutants/out')
    names = args[1:] or list(MUTANTS)
    os.makedirs(out, exist_ok=True)
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        results = list(ex.map(lambda n: one(n, out), names))
    for caught, text in results:
        print(text, flush=True)
    summary = [t for _, t in results]
    open(os.path.join(out, 'summary.txt'), 'w').write('\n'.join(summary) + '\n')
    print(f"caught {sum(1 for c, _ in results if c)}/{len(results)}")
    return 0 if all(c for c, _ in results) else 1


if __name__ == '__main__':
    sys.exit(main())

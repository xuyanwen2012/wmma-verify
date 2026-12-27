//! The case lists of item 4's bit-exact comparison (`kmatch`), moved here from kernel.rs so that
//! item 9's `isa/` (through the library target, lib.rs) runs the same cases without the Vulkan
//! harness. Unchanged otherwise.
use crate::conv::*;

/// One bit-exact case.
#[derive(Clone, Copy, Debug)]
pub struct KCase { pub s: Shape, pub v: Var, pub dist: Dist, pub bias: bool }

pub fn sh(cin: usize, cout: usize, k: (usize, usize), hw: (usize, usize), st: (usize, usize), p: (usize, usize), dl: (usize, usize)) -> Shape {
    Shape { cin, cout, kh: k.0, kw: k.1, h: hw.0, w: hw.1, stride: st, pad: p, dil: dl }
}
/// The shape set of the bit-exact comparison. 780M: the general variant (f32a) on any C_in,
/// the TAP_UNIFORM variant (f32au) where C_in % 32 == 0 (F:231), some shapes on both.
/// B580: its only variant, TAP_UNIFORM with C_in % 16 == 0.
pub fn kmatch_cases(amd: bool) -> Vec<KCase> {
    use Dist::*;
    let o = (1, 1); let z = (0, 0);
    let mut v: Vec<(Shape, Dist)> = vec![];
    if amd {
        v.extend([
            (sh(7, 24, (1, 1), (5, 7), o, z, o), Normal),           // 1x1, C_in % 4 != 0, C_out % 64 != 0, M = 35
            (sh(32, 64, (1, 1), (8, 8), o, z, o), Wide),            // pointwise, both variants below
            (sh(13, 40, (3, 3), (9, 9), o, o, o), Sub),             // 3x3 pad 1
            (sh(33, 72, (3, 3), (10, 9), (2, 2), o, o), Cancel),     // stride 2, C_in % 32 = 1
            (sh(5, 8, (3, 3), (11, 11), o, (2, 2), (2, 2)), CancelX), // dilation 2
            (sh(40, 100, (5, 5), (12, 12), o, (2, 2), o), Normal),   // 5x5
            (sh(3, 64, (7, 7), (20, 20), (2, 2), (3, 3), o), Wide),  // 7x7 stride 2 (stem-like), C_in 3
            (sh(64, 130, (3, 3), (7, 7), o, o, (2, 2)), Sub),        // C_out % 64 = 2, dil 2
            (sh(96, 64, (3, 3), (9, 11), (2, 1), (1, 0), o), Cancel), // mixed stride and padding
            (sh(1, 4, (2, 3), (6, 5), o, (1, 2), o), Normal),        // C_in 1, odd kernel
            (sh(2, 61, (1, 1), (3, 3), (2, 2), (1, 1), o), Wide),    // 1x1 with stride and padding (not pointwise)
            (sh(31, 33, (3, 1), (8, 6), o, (1, 0), (3, 1)), CancelX),
            (sh(128, 192, (1, 1), (14, 14), o, z, o), Normal),       // pointwise, M = 196
            (sh(48, 24, (3, 3), (17, 15), (2, 2), (1, 1), o), Sub),
            (sh(256, 64, (3, 3), (8, 8), o, o, o), Normal),           // K 2304
            (sh(2048, 72, (3, 3), (6, 6), o, o, o), Normal),          // K 18432 > 2^14
            (sh(1820, 40, (3, 3), (5, 5), o, o, o), Wide),            // K 16380, C_in % 4 = 0, % 32 != 0
            (sh(1023, 16, (4, 4), (5, 5), o, z, o), Sub),             // K 16368
            (sh(9, 3, (5, 5), (13, 9), (1, 2), (2, 1), (2, 1)), Cancel),
            (sh(64, 64, (2, 2), (9, 9), (2, 2), z, o), CancelX),
            (sh(160, 96, (3, 3), (9, 9), o, z, (2, 2)), Wide),
            (sh(6, 250, (3, 3), (6, 6), o, o, o), Normal),           // 4 channel tiles
            (sh(32, 32, (3, 3), (40, 40), (2, 2), o, o), Sub),       // M = 400
            (sh(512, 128, (1, 1), (7, 7), o, z, o), Cancel),
            (sh(11, 17, (1, 1), (33, 1), o, z, o), Normal),          // W 1
            // large products cancelling across K steps (the K-order-sensitive class)
            (sh(64, 64, (3, 3), (8, 8), o, o, o), CancelFar),
            (sh(37, 40, (3, 3), (9, 7), (2, 1), (1, 1), o), CancelFar),
            (sh(256, 72, (1, 1), (6, 6), o, z, o), CancelFar),
            (sh(18, 24, (5, 5), (10, 10), o, (2, 2), (2, 2)), CancelFar),
            (sh(1024, 16, (3, 3), (4, 4), o, o, o), CancelFar),      // K 9216
            (sh(4000, 8, (2, 2), (3, 3), o, z, o), CancelFar),       // K 16000
            // large products cancelling inside one coopMatMulAdd
            (sh(64, 64, (3, 3), (8, 8), o, o, o), CancelStep),
            (sh(32, 40, (1, 1), (9, 9), o, z, o), CancelStep),
            (sh(48, 24, (3, 3), (7, 9), (1, 2), (1, 1), (2, 1)), CancelStep),
            (sh(512, 16, (3, 3), (5, 5), o, o, o), CancelStep),      // K 4608
            // shapes the rules give to the general variant (F:67-74 rows 1 and 3)
            (sh(40, 48, (1, 1), (16, 16), o, z, o), Normal),         // pointwise, rule 1
            (sh(100, 200, (1, 1), (10, 12), o, z, o), Wide),         // pointwise, rule 1
            (sh(24, 96, (3, 3), (24, 24), o, o, o), Cancel),         // M 576, rule 3
            (sh(50, 64, (3, 3), (30, 24), o, o, (2, 2)), Sub),       // dilation 2, M 616, rule 3
        ]);
        let mut out = vec![];
        for (i, (s, d)) in v.into_iter().enumerate() {
            let bias = i % 2 == 0;
            out.push(KCase { s, v: AMD, dist: d, bias });
            if s.cin % 32 == 0 { out.push(KCase { s, v: AMDU, dist: d, bias: !bias }); }
        }
        out
    } else {
        v.extend([
            (sh(16, 24, (1, 1), (5, 7), o, z, o), Normal),
            (sh(32, 64, (1, 1), (8, 8), o, z, o), Wide),
            (sh(16, 40, (3, 3), (9, 9), o, o, o), Sub),
            (sh(48, 72, (3, 3), (10, 9), (2, 2), o, o), Cancel),
            (sh(16, 8, (3, 3), (11, 11), o, (2, 2), (2, 2)), CancelX),
            (sh(32, 100, (5, 5), (12, 12), o, (2, 2), o), Normal),
            (sh(16, 64, (7, 7), (20, 20), (2, 2), (3, 3), o), Wide),
            (sh(64, 130, (3, 3), (7, 7), o, o, (2, 2)), Sub),
            (sh(96, 64, (3, 3), (9, 11), (2, 1), (1, 0), o), Cancel),
            (sh(16, 4, (2, 3), (6, 5), o, (1, 2), o), Normal),
            (sh(16, 61, (1, 1), (3, 3), (2, 2), (1, 1), o), Wide),
            (sh(48, 33, (3, 1), (8, 6), o, (1, 0), (3, 1)), CancelX),
            (sh(128, 192, (1, 1), (14, 14), o, z, o), Normal),
            (sh(48, 24, (3, 3), (17, 15), (2, 2), (1, 1), o), Sub),
            (sh(256, 64, (3, 3), (8, 8), o, o, o), Normal),
            (sh(2048, 72, (3, 3), (6, 6), o, o, o), Normal),
            (sh(1824, 40, (3, 3), (5, 5), o, o, o), Wide),           // K 16416
            (sh(1024, 16, (4, 4), (5, 5), o, z, o), Sub),            // K 16384
            (sh(16, 3, (5, 5), (13, 9), (1, 2), (2, 1), (2, 1)), Cancel),
            (sh(64, 64, (2, 2), (9, 9), (2, 2), z, o), CancelX),
            (sh(160, 96, (3, 3), (9, 9), o, z, (2, 2)), Wide),
            (sh(16, 250, (3, 3), (6, 6), o, o, o), Normal),
            (sh(32, 32, (3, 3), (40, 40), (2, 2), o, o), Sub),
            (sh(512, 128, (1, 1), (7, 7), o, z, o), Cancel),
            (sh(16, 17, (1, 1), (33, 1), o, z, o), Normal),
            (sh(80, 48, (3, 3), (12, 12), o, o, o), Normal),
            (sh(16, 16, (3, 3), (6, 6), o, o, o), CancelX),
            (sh(32, 200, (1, 1), (10, 10), o, z, o), Sub),
            (sh(64, 40, (5, 5), (9, 9), (2, 2), (2, 2), o), Cancel),
            (sh(208, 64, (3, 3), (5, 7), o, o, (1, 2)), Wide),
            (sh(16, 5, (7, 7), (9, 9), o, (3, 3), o), Normal),
            (sh(4096, 8, (2, 2), (3, 3), o, z, o), Normal),         // K 16384, C4 1024
            // large products cancelling across K steps (the K-order-sensitive class)
            (sh(64, 64, (3, 3), (8, 8), o, o, o), CancelFar),
            (sh(48, 40, (3, 3), (9, 7), (2, 1), (1, 1), o), CancelFar),
            (sh(256, 72, (1, 1), (6, 6), o, z, o), CancelFar),
            (sh(32, 24, (5, 5), (10, 10), o, (2, 2), (2, 2)), CancelFar),
            (sh(1024, 16, (3, 3), (4, 4), o, o, o), CancelFar),     // K 9216
            (sh(4000, 8, (2, 2), (3, 3), o, z, o), CancelFar),      // K 16000
            // large products cancelling inside one coopMatMulAdd
            (sh(64, 64, (3, 3), (8, 8), o, o, o), CancelStep),
            (sh(32, 40, (1, 1), (9, 9), o, z, o), CancelStep),
            (sh(48, 24, (3, 3), (7, 9), (1, 2), (1, 1), (2, 1)), CancelStep),
            (sh(512, 16, (3, 3), (5, 5), o, o, o), CancelStep),     // K 4608
        ]);
        v.into_iter().enumerate().map(|(i, (s, d))| KCase { s, v: XE2, dist: d, bias: i % 2 == 0 }).collect()
    }
}

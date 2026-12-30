//! `tv conv2d`: ExecuTorch's kernels and own ones as if somebody else had written them.

use std::path::PathBuf;

use tv::check::repo_root;
use tv::spec::foreign_cli::{main, shipped};
use tv::spirv::sha256;

fn own(name: &str) -> PathBuf {
    repo_root().join(format!("tv/conv2d/kernel/{name}.spv"))
}
fn layers(route: &str) -> String {
    repo_root().join(format!("tv/conv2d/kernel/shapes_{route}.txt")).display().to_string()
}
fn count(t: &str, x: &str) -> usize {
    t.matches(x).count()
}

/// Exit code and JSON. `out` names the file, one per test.
fn ask(out: &str, kernel: PathBuf, options: &str, more: &[&str]) -> (i32, String) {
    let out = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("conv2d-{out}.json"));
    let _ = std::fs::remove_file(&out);
    let mut a: Vec<String> = options.split_whitespace().chain(more.iter().copied()).map(String::from).collect();
    a.extend(["--kernel".into(), kernel.display().to_string(), "--json".into(), out.display().to_string()]);
    (main(&a), std::fs::read_to_string(&out).unwrap_or_default())
}

const COOPMAT: &str = "--tile 32,32 --local 64,1,1 --sg 32 --shared 32768";

#[test]
fn modules_are_the_shipped_ones() {
    let readme = std::fs::read_to_string(shipped().join("../README.md")).unwrap();
    let mut n = 0;
    for l in readme.lines().filter(|l| l.contains(".spv | ")) {
        let v: Vec<&str> = l.split('|').map(str::trim).collect();
        assert_eq!(sha256(&std::fs::read(shipped().join(v[1])).unwrap()), v[2], "{}", v[1]);
        n += 1;
    }
    assert_eq!(n, 17);
}

/// The conv2d modules of ref/ compute conv2d, in the work groups that ExecuTorch dispatches.
#[test]
fn shipped_kernels_are_accepted() {
    let wide = "--tile 64,32 --block 2,2 --pixels-on x --local 16,4,1 --sg 64 --shared 32768 --fp16-sums";
    let narrow = "--tile 16,32 --block 2,1 --local 8,8,1 --sg 64 --shared 32768 --fp16-sums";
    let tile = "--tile 16,16,4 --local 8,8,1 --sg 64 --shared 32768 --fp16-sums";
    let pixel = "--tile 8,8,4 --local 8,8,1 --sg 64 --shared 32768 --fp16-sums";
    for (name, options, route, weight) in [
        ("conv2d_pw_tiled_4x8_bufw_half", wide, "pw", "buffer"),
        ("conv2d_pw_tiled_4x8_half", wide, "pw", "texture2d"),
        ("conv2d_pw_tiled_bufw_half", narrow, "pw", "buffer"),
        ("conv2d_pw_tiled_half", narrow, "pw", "texture2d"),
        ("conv2d_2x2x4_half", tile, "direct", "texture2d"),
        ("conv2d_2x2x4_buffer_half", tile, "direct", "buffer"),
        ("conv2d_1x1x4_half", pixel, "direct", "texture2d"),
        ("conv2d_1x1x4_buffer_half", pixel, "direct", "buffer"),
    ] {
        let text: String = std::fs::read_to_string(layers(route)).unwrap().lines().filter(|l| !l.starts_with('#')).map(|l| format!("{l} weight={weight}\n")).collect();
        let list = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("{name}.txt"));
        std::fs::write(&list, text).unwrap();
        let (code, t) = ask("shipped", shipped().join(format!("{name}.spv")), options, &["--shapes", list.to_str().unwrap()]);
        // conv2d_1x1x4 divides negative numbers when the taps are dilated, and corrects the quotient afterwards
        let rounds = name.contains("1x1x4") as usize;
        assert!(code == 3 * rounds as i32 && count(&t, "the rounding of the OpSDiv") == rounds, "{name}: {t}");
        // nothing in them depends on subgroups; they add up in fp16
        assert!(count(&t, "\"verdict\": \"accept\"") + rounds == 5 + (rounds == 0) as usize, "{name}: {t}");
        assert!(count(&t, "\"assumes\": [\"fp16-sums\"]") + rounds == 5 && count(&t, "\"numberings_run\": 1,") == 5, "{name}: {t}");
    }
}

/// ExecuTorch's kernels that leave the padding to the sampler of the input.
#[test]
fn shipped_border_kernels() {
    let text = std::fs::read_to_string(layers("direct")).unwrap();
    for (name, tile, weight) in [
        ("conv2d_2x2x8_border_half", "16,16,8", "texture2d"),
        ("conv2d_2x2x4_border_half", "16,16,4", "texture2d"),
        ("conv2d_2x1x4_border_half", "16,8,4", "texture2d"),
        ("conv2d_2x2x8_border_buffer_half", "16,16,8", "buffer"),
        ("conv2d_2x2x8_border_buffer_offset_half", "16,16,8", "buffer"),
    ] {
        let list = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(format!("{name}.txt"));
        std::fs::write(&list, text.lines().filter(|l| !l.starts_with('#')).map(|l| format!("{l} weight={weight}\n")).collect::<String>()).unwrap();
        let options = format!("--tile {tile} --local 8,8,1 --sg 64 --shared 32768 --fp16-sums");
        let (code, t) = ask("border", shipped().join(format!("{name}.spv")), &options, &["--shapes", list.to_str().unwrap()]);
        // `_offset` reads neighbours of one texel, which are the next pixels only at stride 1, and takes the kernel as
        // square: the host does not use it for `odd`, `seven` and `row`
        let wrong = if name.contains("offset") { 3 } else { 0 };
        assert!(code == (wrong > 0) as i32 && count(&t, "\"verdict\": \"accept\"") == 5 - wrong + (wrong == 0) as usize, "{name}: {t}");
        assert!(count(&t, "\"zero-border\"]") >= 5 - wrong && count(&t, "\"verdict\": \"unknown\"") == 0, "{name}: {t}");
        for l in t.lines().filter(|l| wrong > 0 && l.contains("\"verdict\": \"accept\"")) {
            assert!(l.contains("\"three\"") || l.contains("\"dilated\""), "{name}: {l}");
        }
    }
}

/// Own kernels that leave the padding to the sampler.
#[test]
fn own_border_kernels() {
    let ask = |name: &str| ask("own-border", own(name), COOPMAT, &["--shapes", &layers("direct")]);
    let (code, t) = ask("direct-border");
    assert!(code == 0 && count(&t, "\"assumes\": [\"zero-border\"]") == 5, "{t}");
    // no sampler, but the size of the image
    let (code, t) = ask("direct-image-size");
    assert!(code == 0 && count(&t, "\"assumes\": [\"zero-border\"]") == 5, "{t}");
    // at the corner of a texel instead of its center: the device decides which texel that is
    let (code, t) = ask("direct-border-corner");
    assert!(code == 3 && count(&t, "too close to the edge of a texel") == 5, "{t}");
    // the next four channels
    let (code, t) = ask("direct-border-slice");
    assert!(code == 1 && count(&t, "\"verdict\": \"reject\"") == 6 && t.contains("\"kind\": \"value\", \"shader\": \"conv2d\""), "{t}");
}

/// Kernels with cooperative matrices, `tv/conv2d/kernel/conv2d.comp`.
#[test]
fn own_kernels() {
    let ask = |name: &str, more: &[&str]| {
        let l = layers(name.split('-').next().unwrap());
        ask("own", own(name), COOPMAT, &[&["--shapes", &l], more].concat())
    };
    for route in ["pw", "direct"] {
        let (code, t) = ask(&format!("{route}-right"), &[]);
        assert!(code == 0 && count(&t, "\"assumes\": []") == 5 && count(&t, "\"numberings_run\": 3,") == 5, "{t}");
        let (code, t) = ask(&format!("{route}-half"), &[]);
        assert!(code == 3 && count(&t, "computed in fp16") == 5, "{t}");
        let (code, t) = ask(&format!("{route}-half"), &["--fp16-sums"]);
        assert!(code == 0 && count(&t, "\"assumes\": [\"fp16-sums\"]") == 5, "{t}");
    }
    // faults, and the layers that show them
    for (name, kind, layers) in [("pw-block-order", "value", 5), ("pw-no-barrier", "race", 3), ("pw-sub-is-add", "value", 1), ("direct-no-padding", "value", 5)] {
        let (code, t) = ask(name, &[]);
        assert!(code == 1 && count(&t, "\"verdict\": \"reject\"") == layers + 1 && count(&t, "\"verdict\": \"accept\"") == 5 - layers, "{name}: {t}");
        assert!(t.contains(&format!("\"kind\": \"{kind}\", \"shader\": \"conv2d\"")), "{name}: {t}");
    }
}

/// Which elements of a cooperative matrix an invocation holds is up to the device.
#[test]
fn single_elements() {
    let ask = |name: &str| ask("elements", own(name), COOPMAT, &["--shapes", &layers("pw")]);
    let (code, t) = ask("pw-elements");
    assert!(code == 0 && count(&t, "\"verdict\": \"accept\"") == 6, "{t}");
    for name in ["pw-row-major", "pw-counted"] {
        let (code, t) = ask(name);
        assert!(code == 1 && count(&t, "\"verdict\": \"reject\"") == 6 && t.contains("which elements of a cooperative matrix each invocation holds"), "{t}");
    }
}

/// Wrong dispatches, and questions that have no answer.
/// Operations over the subgroup, small integers, bits and `.length()`: right, and with one fault each.
#[test]
fn what_else_kernels_use() {
    let list = layers("pw");
    let run = |name: &str| ask(name, own(name), COOPMAT, &["--shapes", &list]);
    let (code, t) = run("more-right");
    assert!(code == 0 && count(&t, "\"verdict\": \"accept\"") == 6, "{t}");
    for (n, code, why) in [
        (1, 1, "wrong lanes"),
        (2, 1, "with interleaved subgroup numbers"),
        (3, 1, "wrong lanes"),
        (4, 1, "with interleaved subgroup numbers"),
        (5, 1, "with a buffer bound with 65536 bytes past its end"),
        (6, 1, "index -126 of"),
        (7, 1, "race on"),
        (8, 3, "is executed by a part of the subgroup"),
        (9, 3, "conversion of undefined"),
        (10, 1, "wrong lanes"),
    ] {
        let (c, t) = run(&format!("more-f{n}"));
        // (without a bias, a wrong one is no fault)
        let accepted = count(&t, "\"verdict\": \"accept\"");
        assert!(c == code && t.contains(why) && accepted == if matches!(n, 4 | 10) { 2 } else { 0 }, "{n}: {t}");
    }
}

#[test]
fn wrong_questions() {
    let shapes = layers("pw");
    let one = |options: &str| ask("wrong", own("pw-right"), options, &["--shapes", &shapes, "--only", "plain"]);
    // too few work groups; pixels and channels exchanged
    for o in ["--tile 64,32", "--tile 32,64", "--tile 32,32 --pixels-on x"] {
        let (code, t) = one(&format!("{o} --local 64,1,1 --sg 32 --shared 32768"));
        assert!(code == 1 && t.contains("\"kind\": \"ownership\""), "{o}: {t}");
    }
    for (o, why) in [
        ("--tile 32,32 --local 64,1,1 --sg 32 --shared 1024", "bytes of shared memory"),
        ("--tile 32,32 --local 48,1,1 --sg 32 --shared 32768", "subgroup size"),
        ("--tile 32,32 --local 64,1,1 --sg 32 --shared 32768 --constant 9=1", "--constant 9"),
    ] {
        let (code, t) = one(o);
        assert!(code == 3 && t.contains(why) && t.contains("\"verdict\": \"unknown\""), "{o}: {t}");
    }
    let sized = ask("wrong", repo_root().join("tv/linear/kernel/own-size.spv"), COOPMAT, &["--shapes", &shapes]);
    assert!(sized.0 == 3 && count(&sized.1, "work-group size from the constants") == 5, "{}", sized.1);
    for o in ["--tile 32 --local 64,1,1 --sg 32 --shared 1", "--tile 3,32 --block 2,2 --local 64,1,1 --sg 32 --shared 1", "--tile 1,1,1 --block 2,2 --local 64,1,1 --sg 32 --shared 1", "--tile 32,32"] {
        assert_eq!(one(o), (2, String::new()), "{o}");
    }
}

/// A module with one bit changed gives an answer, not a panic.
#[test]
fn damaged_modules() {
    let good = std::fs::read(own("pw-right")).unwrap();
    let file = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join("damaged.spv");
    let mut seed = 7u64;
    for _ in 0..60 {
        seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        let mut bad = good.clone();
        bad[(seed >> 20) as usize % good.len()] ^= 1 << (seed >> 60);
        std::fs::write(&file, bad).unwrap();
        let (code, t) = ask("damaged", file.clone(), COOPMAT, &["--layer", "a 16 32 1 1 1 1 0 0 1 1 4 4 bias"]);
        assert!([0, 1, 3].contains(&code) && !t.is_empty(), "{code}");
    }
}

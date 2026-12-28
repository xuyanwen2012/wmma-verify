//! `tv attn --kernel`: the shaders of tv/attn/kernel, the shipped ones under another name, and what has no answer.
use std::path::PathBuf;
use std::process::Command;

use tv::check::repo_root;

const OWN: [&str; 8] = ["--tile", "32,16", "--local", "32,1,1", "--sg", "32", "--shared", "32768"];

fn tv_attn(args: &[&str]) -> (i32, String, String) {
    let o = Command::new(env!("CARGO_BIN_EXE_tv")).arg("attn").args(args).output().unwrap();
    let text = |b| String::from_utf8(b).unwrap();
    (o.status.code().expect("a signal"), text(o.stdout), text(o.stderr))
}

fn path(p: &str) -> String {
    repo_root().join(p).display().to_string()
}

fn own(name: &str) -> String {
    path(&format!("tv/attn/kernel/{name}.spv"))
}

/// A file for this test process only, inside the build directory.
fn scratch(name: &str) -> String {
    PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join(name).display().to_string()
}

/// Exit code, output and JSON of a run of `kernel` on the layers of tv/attn/kernel/shapes.txt.
fn run(kernel: &str, options: &[&str], json: &str) -> (i32, String, String) {
    let (json, shapes) = (scratch(json), path("tv/attn/kernel/shapes.txt"));
    let (code, out, err) = tv_attn(&[&["--kernel", kernel, "--shapes", &shapes, "--json", &json], options].concat());
    assert!(code < 2 || code == 3, "{err}");
    (code, out, std::fs::read_to_string(json).unwrap())
}

#[test]
fn right_kernel() {
    let (code, out, json) = run(&own("right"), &OWN, "attn-right.json");
    assert_eq!(code, 0, "{out}");
    for x in [
        "\"schema\": \"wmma_verify.check.v1\"", "\"tool\": \"tv attn\"", "\"numberings\": [\"shuffled\"]",
        "\"head_dim\": 64, \"rows\": 53, \"query_heads\": 2, \"kv_heads\": 1, \"input_pos\": 40, \"context_max\": 100",
        "\"workgroups_run\": 4, \"workgroups\": 4, \"numberings_run\": 1, \"orders_run\": 9, \"outputs_compared\": 61056",
    ] {
        assert!(json.contains(x), "{x} is not in {json}");
    }
    assert_eq!(json.matches("\"verdict\": \"accept\"").count(), 4);
    assert_eq!(json.matches("\"blocks_never_run\": []").count(), 3);
}

/// Its own constant 6 is D.
#[test]
fn constant() {
    let kernel = own("right");
    let base = [&["--kernel", &kernel, "--layer", "a 128 35 1 1 3 40"], &OWN[..]].concat();
    let (code, out, _) = tv_attn(&base);
    assert_eq!(code, 1, "{out}");
    let (code, out, _) = tv_attn(&[&base[..], &["--constant", "6=128"]].concat());
    assert_eq!(code, 0, "{out}");
    let (code, out, _) = tv_attn(&[&base[..], &["--constant", "6=128", "--constant", "7=1"]].concat());
    assert!(code == 3 && out.contains("no such constant"), "{out}");
}

#[test]
fn faults() {
    for (name, kind, rejected) in [("mask", "value", 3), ("no-barrier", "race", 3), ("last-rows", "bounds", 2)] {
        let (code, out, json) = run(&own(name), &OWN, &format!("attn-{name}.json"));
        assert_eq!(code, 1, "{out}");
        // the file and its layers
        assert_eq!(json.matches("\"verdict\": \"reject\"").count(), 1 + rejected, "{name}: {json}");
        assert!(json.matches(&format!("\"faults\": [{{\"kind\": \"{kind}\", \"shader\": \"attn\"")).count() == rejected, "{name}: {json}");
    }
}

#[test]
fn shipped_kernels() {
    for commit in ["8c3479b140", "cb889d560e"] {
        for (name, tile, layers) in [
            ("d64_t32x32s32", "32,32", ["a 64 53 2 1 40 100", "b 64 32 1 1 0 32"]),
            ("d128_t16x64s32", "16,64", ["a 128 21 2 1 70 130", "b 128 16 4 2 64 128"]),
        ] {
            let file = path(&format!("ref/sdpa-{commit}/build/sdpa_coopmat_prefill_{name}_buffer_half.spv"));
            for layer in layers {
                let (code, out, _) = tv_attn(&["--kernel", &file, "--tile", tile, "--local", "32,1,1", "--sg", "32", "--shared", "32768", "--layer", layer]);
                assert_eq!(code, 0, "{commit} {name}: {out}");
            }
        }
    }
}

#[test]
fn unknown() {
    let with = |k: usize, v: &'static str| {
        let mut o = OWN;
        o[k] = v;
        o
    };
    let long = scratch("attn-words.spv");
    std::fs::write(&long, [0u8; 40]).unwrap();
    for (kernel, options, why) in [
        (own("own-size"), OWN, "does not come from the constants 0 to 2"),
        (own("right"), with(7, "1024"), "2048 bytes of shared memory"),
        (own("right"), with(5, "64"), "not full subgroups"),
        (own("right"), with(3, "64,1,1"), "not one subgroup"),
        (long, OWN, "spirv-val"),
    ] {
        let (code, out, json) = run(&kernel, &options, "attn-unknown.json");
        assert!(code == 3 && out.contains(why), "{why}: {out}");
        assert!(json.contains("\"workgroups_run\": 0"), "{json}");
    }
}

#[test]
fn usage() {
    let kernel = own("right");
    let base = [&["--kernel", &kernel], &OWN[..]].concat();
    for more in [
        &[][..], &["--layer", "a 64 32 1 1 0"], &["--layer", "a 60 32 1 1 0 32"], &["--layer", "a 64 32 3 2 0 32"], &["--layer", "a 64 32 1 1 1 32"],
        &["--layer", "a 64 32 1 1 0 32", "--constant", "4=1"], &["--layer", "a 64 32 1 1 0 32", "--sg", "32"], &["--layer", "a 64 32 1 1 0 32", "--orders", "flat"],
        &["--layer", "a 64 0 1 1 0 32"], &["--layer", "a 64 32 1 1 0 32", "--plan", "--json", "x"],
    ] {
        let (code, out, err) = tv_attn(&[&base[..], more].concat());
        assert!(code == 2 && out.is_empty() && !err.is_empty(), "{more:?}: {code} {out}");
    }
    let (code, out, _) = tv_attn(&[&base[..], &["--layer", "a 64 53 2 1 40 100", "--plan"]].concat());
    assert!(code == 0 && out.contains("4=128,5=128,3=scale work groups [1, 2, 2]"), "{out}");
}

/// A module with one wrong word has an answer, never a panic.
#[test]
fn wrong_words() {
    let bytes = std::fs::read(own("right")).unwrap();
    let mut x = 1u64;
    for k in 0..150 {
        x = x.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        let (at, bit) = (5 + (x >> 33) as usize % (bytes.len() / 4 - 5), (x >> 20) as usize % 8);
        let mut b = bytes.clone();
        b[4 * at] ^= 1 << bit;
        let file = scratch("attn-wrong-word.spv");
        std::fs::write(&file, b).unwrap();
        let (code, out, err) = tv_attn(&[&["--kernel", &file, "--layer", "a 64 33 1 1 3 40"], &OWN[..]].concat());
        assert!([0, 1, 3].contains(&code) && !err.contains("panicked"), "change {k} of word {at}: {code} {out} {err}");
    }
}

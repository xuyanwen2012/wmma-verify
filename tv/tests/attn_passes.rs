//! `tv attn --passes`: ExecuTorch's three shaders, its hand-written pair with cooperative matrices, and faults.
use std::path::PathBuf;
use std::process::Command;

use tv::check::repo_root;

const RIGHT: &str = include_str!("../attn/passes/right.plan");

/// Exit code, output and JSON for a plan, whose files are those of tv/attn/passes.
fn run(name: &str, plan: &str) -> (i32, String, String) {
    let folder = PathBuf::from(env!("CARGO_TARGET_TMPDIR"));
    let (file, json) = (folder.join(format!("{name}.plan")), folder.join(format!("{name}.json")));
    let shaders = repo_root().join("tv/attn/passes");
    let plan = ["scores", "softmax", "output", "race", "groups", "clustered", "parts", "parts-mixed", "parts-race", "parts-narrow"].iter().fold(plan.to_string(), |t, s| t.replace(&format!(" {s}.spv"), &format!(" {}/{s}.spv", shaders.display())));
    std::fs::write(&file, plan).unwrap();
    let _ = std::fs::remove_file(&json);
    let o = Command::new(env!("CARGO_BIN_EXE_tv")).args(["attn", "--shared", "65536", "--passes"]).arg(&file).arg("--json").arg(&json).output().unwrap();
    let text = String::from_utf8(o.stdout).unwrap() + &String::from_utf8(o.stderr).unwrap();
    (o.status.code().expect("a signal"), text, std::fs::read_to_string(json).unwrap_or_default())
}

#[test]
fn the_shaders_of_executorch() {
    let (code, out, json) = run("right", RIGHT);
    assert_eq!(code, 0, "{out}");
    for x in ["\"interface\": \"passes\"", "\"verdict\": \"accept\"", "\"workgroups_run\": 48, \"workgroups\": 48", "\"outputs_compared\": 2688"] {
        assert!(json.contains(x), "{x} is not in {json}");
    }
    // a context that is full, and more rows
    let full = RIGHT.replace("64 21 2 1 10 40", "64 32 2 1 0 32").replace("1,21,2", "1,32,2");
    assert_eq!(run("full", &full).0, 0);
}

#[test]
fn faults() {
    let cases = [
        ("race", RIGHT.replace("softmax.spv", "race.spv"), "[race] softmax: "),
        // the softmax leaves the last row out, so the output reads what nobody wrote
        ("scratch", RIGHT.replace("1,21,2", "1,20,2"), "[value] dense inputs: output [s=20]"),
        ("rows", RIGHT.replace("2,1,2 output", "1,1,2 output"), "[ownership] output [s=0][h=0][d=32] is never written"),
        ("input", RIGHT.replace("weights_b,weights_a", "q,weights_a"), "[ownership] softmax: q[0] is an input and is written"),
        ("other", RIGHT.replace("output,weights_b,v", "output,weights_b,k"), "[value] "),
    ];
    for (name, plan, text) in cases {
        let (code, out, json) = run(name, &plan);
        assert_eq!(code, 1, "{name}: {out}");
        assert!(out.contains(text), "{name}: {out}");
        assert!(json.contains("\"verdict\": \"reject\""), "{name}");
    }
}

/// A pass that copies the scores and spoils them if an operation over the subgroup is wrong.
fn with_groups() -> String {
    RIGHT
        .replace("pass softmax softmax.spv 64 1,21,2 weights_b,weights_a", "pass groups groups.spv 64 24,1,1 weights_b,weights_a\npass softmax softmax.spv 64 1,21,2 weights_a,weights_b")
        .replace("output,weights_b,v", "output,weights_a,v")
}

#[test]
fn operations_over_the_subgroup() {
    let (code, out, _) = run("groups", &with_groups());
    assert_eq!(code, 0, "{out}");
}

/// The same with two subgroups in a work group, which bring the scores through shared memory with cooperative matrices.
#[test]
fn several_subgroups() {
    let plan = |shader: &str| with_groups().replace("groups.spv 64 24,1,1", &format!("{shader}.spv 32 3,1,1"));
    let (code, out, _) = run("parts", &plan("parts"));
    assert_eq!(code, 0, "{out}");
    for (shader, code, text) in [
        ("parts-mixed", 1, "differs between invocations"),
        ("parts-race", 1, "in the same barrier interval"),
        ("parts-narrow", 3, "a barrier of the subgroup in a work group of several"),
    ] {
        let (got, out, json) = run(shader, &plan(shader));
        assert!(got == code && (out.clone() + &json).contains(text), "{shader}: {out}");
    }
}

/// The judge that asks has to tell the author why, so this is no wrong question.
#[test]
fn what_the_tool_cannot_run_has_no_verdict() {
    let (code, out, json) = run("clustered", &with_groups().replace("groups.spv", "clustered.spv"));
    assert!(code == 3 && json.contains("\"reason\": \"groups: a reduction over clusters or a partition is not supported"), "{out}");
    // subgroups that are not full
    let (code, out, json) = run("part", &with_groups().replace("groups.spv 64", "groups.spv 48"));
    assert!(code == 3 && json.contains("SIZE x 1 x 1"), "{out}");
}

#[test]
fn wrong_questions() {
    for (name, plan) in [
        ("twice", RIGHT.replace("weights_b,weights_a", "weights_a,weights_a")),
        ("resource", RIGHT.replace("weights_b,v,", "weights_b,w,")),
        ("layer", RIGHT.replace("layer small 64 21 2 1 10 40", "")),
        ("context", RIGHT.replace("10 40", "20 40")),
    ] {
        let (code, out, json) = run(name, &plan);
        assert!(code == 2 && json.is_empty(), "{name}: {out}");
    }
}

/// Bound in one pass and not used by the shader's own declaration: no verdict.
#[test]
fn a_missing_binding_has_no_verdict() {
    let (code, out, _) = run("missing", &RIGHT.replace("output,weights_b,v,q_sizes,kv_sizes,input_pos", "output,weights_b,v,q_sizes,kv_sizes"));
    assert!(code == 3 && out.contains("not bound"), "{out}");
}

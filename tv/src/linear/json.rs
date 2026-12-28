//! The answers of `tv linear` as JSON, `wmma_verify.check.v1`. docs/JSON.md describes it for the reader.

use std::path::PathBuf;

use super::cli::{plan_of, Case, Modules};
use super::def::Kind;
use super::exec::Numbering;
use super::host::{fp_weight, Custom};
use super::Answer;
use crate::spec::{Verdict, Violation};
use crate::spirv::sha256;

pub const SCHEMA: &str = "wmma_verify.check.v1";

pub fn quote(s: &str) -> String {
    let mut t = String::from("\"");
    for c in s.chars() {
        match c {
            '"' => t += "\\\"",
            '\\' => t += "\\\\",
            c if (c as u32) < 0x20 || c == '\u{7f}' => t += &format!("\\u{:04x}", c as u32),
            c => t.push(c),
        }
    }
    t + "\""
}

fn list(items: impl IntoIterator<Item = String>) -> String {
    format!("[{}]", items.into_iter().collect::<Vec<_>>().join(", "))
}

fn object(items: &[(&str, String)]) -> String {
    format!("{{{}}}", items.iter().map(|(k, v)| format!("{}: {v}", quote(k))).collect::<Vec<_>>().join(", "))
}

/// The shader a fault is in: ExecuTorch's pack or quantize shader, which run first, or the linear one.
fn shader(text: &str) -> &'static str {
    ["pack", "quantize"].into_iter().find(|s| text.strip_prefix(s).is_some_and(|t| t.starts_with(" shader"))).unwrap_or("linear")
}

/// "accept", "reject" or "unknown"; the faults of a reject; the reason of an unknown.
fn verdict(v: &Verdict) -> (&'static str, String, String) {
    let none = || "null".to_string();
    match v {
        Verdict::Accept => ("accept", list([]), none()),
        Verdict::Reject(l) => {
            let fault = |x: &Violation| object(&[("kind", quote(x.kind.name())), ("shader", quote(shader(&x.text))), ("text", quote(&x.text))]);
            ("reject", list(l.iter().map(fault)), none())
        }
        Verdict::Unknown(e) => ("unknown", list([]), quote(e)),
    }
}

pub fn result(
    ms: &Modules,
    cs: &[Case],
    custom: Option<&(PathBuf, Custom)>,
    numberings: &[Numbering],
    answers: &[Result<Answer, String>],
) -> Result<String, String> {
    let mut layers = vec![];
    let mut all = vec![];
    for (c, a) in cs.iter().zip(answers) {
        let (l, s) = (&c.layer, &c.layer.s);
        let mut o = vec![
            ("name", quote(&c.name)),
            ("op", quote(s.kind.name())),
            ("M", s.m.to_string()),
            ("N", s.n.to_string()),
            ("K", s.k.to_string()),
        ];
        if s.kind != Kind::Fp16 {
            o.push(("group_size", s.g.to_string()));
        }
        o.push(("storage", quote(l.io.name())));
        if s.kind == Kind::Fp16 {
            o.push(("weight_layout", quote(fp_weight(l).name())));
        }
        if s.kind == Kind::Da8W4 {
            o.push(("zero_point", quote(l.zp.name())));
        }
        let (word, faults, reason, st) = match a {
            Ok(a) => {
                let (w, f, r) = verdict(&a.verdict);
                (w, f, r, a.stats.clone())
            }
            Err(e) => ("unknown", list([]), quote(&format!("not selected by the host: {e}")), Default::default()),
        };
        all.push(word);
        let shader = plan_of(c, custom.map(|c| &c.1)).map(|(p, _)| p.linear.shader);
        let sha = shader.as_ref().ok().and_then(|n| std::fs::read(ms.path(n)).ok()).map(|b| sha256(&b));
        o.extend([
            ("sha256", sha.map_or("null".into(), |s| quote(&s))),
            ("verdict", quote(word)),
            ("faults", faults),
            ("reason", reason),
            ("assumes", list(st.halved.then(|| quote("fp16-sums")))),
            ("workgroups_run", st.linear.to_string()),
            ("workgroups", st.groups.to_string()),
            ("numberings_run", st.numberings.to_string()),
            ("outputs_compared", st.elements.to_string()),
            ("seconds", format!("{:.3}", st.seconds)),
            ("blocks", st.blocks.to_string()),
            ("blocks_never_run", list(st.never.iter().map(|(id, what)| object(&[("label", id.to_string()), ("holds", quote(what))])))),
        ]);
        layers.push(format!("\n    {}", object(&o)));
    }
    // no layer is no evidence
    let word = if all.contains(&"reject") {
        "reject"
    } else if all.is_empty() || all.contains(&"unknown") {
        "unknown"
    } else {
        "accept"
    };
    Ok(format!(
        "{{\n  \"schema\": {},\n  \"tool\": \"tv linear\",\n  \"verdict\": {},\n  \"numberings\": {},\n  \"layers\": {}\n}}\n",
        quote(SCHEMA),
        quote(word),
        list(numberings.iter().map(|n| quote(n.name()))),
        list(layers),
    ))
}

#[cfg(test)]
mod tests {
    #[test]
    fn quoting() {
        assert_eq!(super::quote("a\"b\\c\n"), "\"a\\\"b\\\\c\\u000a\"");
    }
}

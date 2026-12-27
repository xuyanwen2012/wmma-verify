//! Minimal JSON reader for tv's one-line events (objects of numbers, strings and arrays).

use std::collections::BTreeMap;

#[derive(Clone, Debug, PartialEq)]
pub enum J {
    N(i128),
    S(String),
    A(Vec<J>),
    O(BTreeMap<String, J>),
}

impl J {
    pub fn get(&self, k: &str) -> Option<&J> {
        match self {
            J::O(m) => m.get(k),
            _ => None,
        }
    }
    pub fn num(&self, k: &str) -> Option<i128> {
        match self.get(k)? {
            J::N(n) => Some(*n),
            _ => None,
        }
    }
    pub fn str(&self, k: &str) -> Option<&str> {
        match self.get(k)? {
            J::S(s) => Some(s),
            _ => None,
        }
    }
    pub fn nums(&self, k: &str) -> Option<Vec<i64>> {
        match self.get(k)? {
            J::A(v) => v.iter().map(|x| if let J::N(n) = x { Some(*n as i64) } else { None }).collect(),
            _ => None,
        }
    }
    pub fn strs(&self, k: &str) -> Option<Vec<String>> {
        match self.get(k)? {
            J::A(v) => v.iter().map(|x| if let J::S(s) = x { Some(s.clone()) } else { None }).collect(),
            _ => None,
        }
    }
}

/// A numeric-pass value of tv's log (`tv::num::json`): hex bits, or a list of permitted bits.
pub fn cands(j: &J) -> Option<Vec<u32>> {
    match j {
        J::S(s) => u32::from_str_radix(s, 16).ok().map(|x| vec![x]),
        J::A(v) => v.iter().map(|x| if let J::S(s) = x { u32::from_str_radix(s, 16).ok() } else { None }).collect(),
        _ => None,
    }
}

impl J {
    /// `"k":[v, v, ..]` of numeric-pass values (each hex bits or a list of them).
    pub fn cands_list(&self, k: &str) -> Option<Vec<Vec<u32>>> {
        match self.get(k)? {
            J::A(v) => v.iter().map(cands).collect(),
            _ => None,
        }
    }
}

pub fn parse(s: &str) -> Result<J, String> {
    let b = s.as_bytes();
    let mut i = 0;
    let v = val(b, &mut i)?;
    Ok(v)
}

fn ws(b: &[u8], i: &mut usize) {
    while *i < b.len() && (b[*i] as char).is_whitespace() {
        *i += 1;
    }
}

fn val(b: &[u8], i: &mut usize) -> Result<J, String> {
    ws(b, i);
    match b.get(*i) {
        Some(b'{') => {
            *i += 1;
            let mut m = BTreeMap::new();
            loop {
                ws(b, i);
                if b.get(*i) == Some(&b'}') {
                    *i += 1;
                    return Ok(J::O(m));
                }
                let k = match val(b, i)? {
                    J::S(s) => s,
                    _ => return Err("object key".into()),
                };
                ws(b, i);
                if b.get(*i) != Some(&b':') {
                    return Err("expected :".into());
                }
                *i += 1;
                let v = val(b, i)?;
                m.insert(k, v);
                ws(b, i);
                if b.get(*i) == Some(&b',') {
                    *i += 1;
                }
            }
        }
        Some(b'[') => {
            *i += 1;
            let mut v = Vec::new();
            loop {
                ws(b, i);
                if b.get(*i) == Some(&b']') {
                    *i += 1;
                    return Ok(J::A(v));
                }
                v.push(val(b, i)?);
                ws(b, i);
                if b.get(*i) == Some(&b',') {
                    *i += 1;
                }
            }
        }
        Some(b'"') => {
            *i += 1;
            let st = *i;
            while *i < b.len() && b[*i] != b'"' {
                if b[*i] == b'\\' {
                    return Err("escapes not supported".into());
                }
                *i += 1;
            }
            let s = String::from_utf8_lossy(&b[st..*i]).to_string();
            *i += 1;
            Ok(J::S(s))
        }
        Some(c) if c.is_ascii_digit() || *c == b'-' => {
            let st = *i;
            *i += 1;
            while *i < b.len() && b[*i].is_ascii_digit() {
                *i += 1;
            }
            std::str::from_utf8(&b[st..*i]).unwrap().parse::<i128>().map(J::N).map_err(|e| e.to_string())
        }
        _ => Err(format!("unexpected input at {i}")),
    }
}

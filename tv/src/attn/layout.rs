//! Where the numbers of a type lie in memory: as the module says it (ArrayStride, Offset), else each number behind the
//! one before, in the order of the type. For shared memory without a layout the second is a way to name memory locations
//! only: no shader can tell.

use std::collections::HashMap;

use super::exec::R;
use crate::interp::{Prog, Ty};
use crate::spirv::{op, Id};

const ARRAY_STRIDE: u32 = 6;
const OFFSET: u32 = 35;

#[derive(Clone, Debug)]
pub struct Lay {
    /// Bytes; of a runtime array those of one element.
    pub size: u64,
    /// Bytes of the largest and of the smallest number in it.
    pub widest: u32,
    pub narrowest: u32,
    /// Of an array.
    pub stride: u64,
    /// Of the members of a struct.
    pub at: Vec<u64>,
}

/// The layouts of all types that have one. A bool takes 4 bytes.
pub fn all(p: &Prog) -> R<HashMap<Id, Lay>> {
    let mut offsets: HashMap<(Id, u32), u32> = HashMap::new();
    let mut out: HashMap<Id, Lay> = HashMap::new();
    for i in p.m.insts.iter().filter(|i| i.op == op::MEMBER_DECORATE && i.w[2] == OFFSET) {
        offsets.insert((i.w[0], i.w[1]), i.w[3]);
    }
    // a type stands behind those that it is made of
    for i in &p.m.insts {
        if !matches!(i.op, op::TYPE_BOOL | op::TYPE_INT | op::TYPE_FLOAT | op::TYPE_VECTOR | op::TYPE_ARRAY | op::TYPE_RUNTIME_ARRAY | op::TYPE_STRUCT) {
            continue;
        }
        let t = i.w[0];
        let scalar = |bytes: u32| Lay { size: bytes as u64, widest: bytes, narrowest: bytes, stride: 0, at: vec![] };
        let l = match p.ty(t) {
            Ty::Bool => scalar(4),
            Ty::Int { w, .. } | Ty::Float { w } => scalar(w / 8),
            Ty::Vec { e, n } => {
                let Some(e) = out.get(e) else { continue };
                Lay { size: e.size * *n as u64, stride: e.size, ..e.clone() }
            }
            Ty::Arr { e, .. } | Ty::RtArr { e } => {
                let Some(e) = out.get(e) else { continue };
                let stride = p.m.decoration(t, ARRAY_STRIDE).map_or(e.size, |v| v[0] as u64);
                if stride < e.size {
                    return Err(format!("array type %{t} with a stride of {stride} bytes for elements of {}", e.size));
                }
                let n = if let Ty::Arr { len, .. } = p.ty(t) { p.const_u32(*len)? as u64 } else { 1 };
                let size = (n.max(1) - 1).checked_mul(stride).and_then(|x| x.checked_add(e.size)).filter(|x| *x < 1 << 40).ok_or("an array that is too large")?;
                Lay { size, stride, at: vec![], ..e.clone() }
            }
            Ty::Struct(ms) => {
                let mut l = Lay { size: 0, widest: 1, narrowest: 4, stride: 0, at: vec![] };
                let mut whole = true;
                for (k, m) in ms.iter().enumerate() {
                    let Some(m) = out.get(m) else {
                        whole = false;
                        break;
                    };
                    let at = offsets.get(&(t, k as u32)).map_or(l.size.next_multiple_of(m.widest as u64), |o| *o as u64);
                    l.at.push(at);
                    (l.size, l.widest, l.narrowest) = (l.size.max(at + m.size), l.widest.max(m.widest), l.narrowest.min(m.narrowest));
                }
                if !whole {
                    continue;
                }
                if !offsets.contains_key(&(t, 0)) {
                    l.size = l.size.next_multiple_of(l.widest as u64); // the next one in an array lies as this one does
                }
                l
            }
            _ => continue,
        };
        out.insert(t, l);
    }
    Ok(out)
}

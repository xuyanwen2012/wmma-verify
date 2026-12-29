//! Translation validation of the Lean model of conv2d_wmma against the shipped SPIR-V
//! (item 7) and the barrier / memory-model checks of item 8. See `docs/FINDINGS-item7.md`.
pub mod analysis;
pub mod attn;
pub mod check;
pub mod groups;
pub mod compare;
pub mod interp;
pub mod kernel;
pub mod linear;
pub mod num;
pub mod rules;
pub mod conv2d;
pub mod spec;
pub mod variant_events;
pub mod spirv;
pub mod value;

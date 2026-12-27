//! Item 9: translation validation of the 780M ISA (RADV/ACO, Mesa 26.1.1) of conv2d_wmma against
//! the shipped SPIR-V (tv's event log) and item 4's emulator.

pub mod asm;
pub mod exec;
pub mod machine;
pub mod run;
pub mod setup;
pub mod smoke;
pub mod compare;
pub mod json;
pub mod tvcheck;
pub mod kmatch;
pub mod mutants;
pub mod paths;
pub mod statics;

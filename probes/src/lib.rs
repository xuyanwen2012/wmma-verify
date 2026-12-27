//! The CPU-only parts of the item-2 / item-4 harness as a library: the fitted models
//! (`model`, `fitted`, `wide`), the conv2d emulator and data generator (`conv`), item 4's case
//! lists (`cases`) and sha256. The `probes` binary (main.rs) uses them from here; item 9's `isa/`
//! depends on this library for the WMMA model, the emulator and the kmatch cases.
pub mod cases;
pub mod conv;
pub mod fitted;
pub mod model;
pub mod sha256;
pub mod wide;

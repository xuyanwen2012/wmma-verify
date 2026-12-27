use std::process::exit;

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let r = match args.first().map(|s| s.as_str()) {
        Some("smoke") => isa::smoke::smoke(&args[1..]),
        Some("check") => isa::tvcheck::check(&args[1..]),
        Some("kmatch") => isa::kmatch::kmatch(&args[1..]),
        Some("static") => isa::statics::statics(&args[1..]),
        Some("mutants") => isa::mutants::mutants(&args[1..]),
        _ => Err("usage: isa smoke CASE | isa check [CASE] | isa kmatch [kNN ..] | isa static [ISA] | isa mutants [mNN ..] [--perturb]".into()),
    };
    if let Err(e) = r {
        eprintln!("error: {e}");
        exit(2);
    }
}

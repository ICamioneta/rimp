fn main() {
    // Use LALRPOP's canonical LR(1) table construction instead of its default
    // lane-table algorithm, which merges states this grammar needs kept apart
    // (see the comment above `grammar;` in src/grammar.lalrpop).
    // Safety: the build script is single-threaded at this point.
    unsafe { std::env::set_var("LALRPOP_LANE_TABLE", "disabled") };
    lalrpop::process_src().unwrap();
}

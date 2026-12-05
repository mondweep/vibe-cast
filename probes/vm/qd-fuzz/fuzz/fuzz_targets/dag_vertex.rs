#![no_main]
use libfuzzer_sys::fuzz_target;
fuzz_target!(|d: &[u8]| { let _ = bincode::deserialize::<qudag_dag::Vertex>(d); });

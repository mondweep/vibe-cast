#![no_main]
use libfuzzer_sys::fuzz_target;
fuzz_target!(|d: &[u8]| { if let Ok(e) = bincode::deserialize::<qudag_network::MessageEnvelope>(d) { let _ = e.verify(); let _ = e.verify_signature(&d[..d.len().min(32)]); } });

#![no_main]
use libfuzzer_sys::fuzz_target;
fuzz_target!(|d: &[u8]| { if let Ok(m) = qudag_protocol::Message::from_bytes(d) { let _ = m.validate(); let _ = m.to_bytes(); } });

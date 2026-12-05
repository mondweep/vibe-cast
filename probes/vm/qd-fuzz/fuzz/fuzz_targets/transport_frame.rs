#![no_main]
use libfuzzer_sys::fuzz_target;
fuzz_target!(|d: &[u8]| { let _ = qudag_network::transport::SecureFrame::from_bytes(d); });

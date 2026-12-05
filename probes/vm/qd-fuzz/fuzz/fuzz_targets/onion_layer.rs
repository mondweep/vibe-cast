#![no_main]
use libfuzzer_sys::fuzz_target;
fuzz_target!(|d: &[u8]| { let _ = bincode::deserialize::<qudag_network::onion::OnionLayer>(d); let _ = bincode::deserialize::<qudag_network::onion::MixMessage>(d); });

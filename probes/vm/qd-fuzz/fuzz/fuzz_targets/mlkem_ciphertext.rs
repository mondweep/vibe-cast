#![no_main]
use libfuzzer_sys::fuzz_target;
use qudag_crypto::kem::{Ciphertext, SecretKey};
use qudag_crypto::MlKem768;
use std::sync::OnceLock;
static SK: OnceLock<Vec<u8>> = OnceLock::new();
fuzz_target!(|d: &[u8]| {
    let sk = SK.get_or_init(|| { let (_pk, sk) = MlKem768::keygen().unwrap(); sk.as_bytes().to_vec() });
    if let Ok(ct) = Ciphertext::from_bytes(d) { let _ = MlKem768::decapsulate(&SecretKey::from_bytes(sk).unwrap(), &ct); }
    // also arbitrary secret-key bytes (wrong length / garbage)
    if let (Ok(sk2), Ok(ct2)) = (SecretKey::from_bytes(d), Ciphertext::from_bytes(&d[..d.len().min(1088)])) { let _ = MlKem768::decapsulate(&sk2, &ct2); }
});

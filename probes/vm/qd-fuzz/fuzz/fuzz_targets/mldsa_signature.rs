#![no_main]
use libfuzzer_sys::fuzz_target;
use qudag_crypto::ml_dsa::{MlDsaKeyPair, MlDsaPublicKey};
use std::sync::OnceLock;
static PK: OnceLock<Vec<u8>> = OnceLock::new();
fuzz_target!(|d: &[u8]| {
    let pk = PK.get_or_init(|| MlDsaKeyPair::generate(&mut rand::thread_rng()).unwrap().public_key().to_vec());
    let k = MlDsaPublicKey::from_bytes(pk).unwrap();
    // valid sigs are vanishingly unlikely; any VALID here is a forgery
    if k.verify(b"fuzz", d).is_ok() { panic!("ML-DSA verify accepted fuzzer-generated signature"); }
    if d.len() >= 1952 { let _ = MlDsaPublicKey::from_bytes(&d[..1952]).map(|p| p.verify(b"m", &d[1952..])); }
});

//! CLI shim over qudag-crypto for cross-implementation interop tests.
use qudag_crypto::kem::{Ciphertext, PublicKey, SecretKey};
use qudag_crypto::ml_dsa::{MlDsaKeyPair, MlDsaPublicKey};
use qudag_crypto::MlKem768;
fn h(s: &str) -> Vec<u8> { hex::decode(s.trim()).unwrap() }
fn main() {
    let a: Vec<String> = std::env::args().collect();
    match a[1].as_str() {
        "kem-keygen" => { let (pk, sk) = MlKem768::keygen().unwrap(); println!("{}\n{}", hex::encode(pk.as_bytes()), hex::encode(sk.as_bytes())); }
        "kem-encaps" => match MlKem768::encapsulate(&PublicKey::from_bytes(&h(&a[2])).unwrap()) {
            Ok((ct, ss)) => println!("{}\n{}", hex::encode(ct.as_bytes()), hex::encode(ss.as_bytes())),
            Err(e) => println!("ERR {e:?}") },
        "kem-decaps" => match MlKem768::decapsulate(&SecretKey::from_bytes(&h(&a[2])).unwrap(), &Ciphertext::from_bytes(&h(&a[3])).unwrap()) {
            Ok(ss) => println!("{}", hex::encode(ss.as_bytes())), Err(e) => println!("ERR {e:?}") },
        "dsa-keygen" => { let kp = MlDsaKeyPair::generate(&mut rand::thread_rng()).unwrap(); println!("{}\n{}", hex::encode(kp.public_key()), hex::encode(kp.secret_key())); }
        "dsa-sign" => { // regenerate keypair is not possible from sk alone in this API; sign with fresh key, print pk+sig
            let kp = MlDsaKeyPair::generate(&mut rand::thread_rng()).unwrap();
            let sig = kp.sign(&h(&a[2]), &mut rand::thread_rng()).unwrap();
            println!("{}\n{}", hex::encode(kp.public_key()), hex::encode(sig)); }
        "dsa-verify" => { let pk = MlDsaPublicKey::from_bytes(&h(&a[2])).unwrap();
            println!("{}", match pk.verify(&h(&a[3]), &h(&a[4])) { Ok(()) => "VALID".into(), Err(e) => format!("INVALID {e:?}") }); }
        _ => panic!("unknown"),
    }
}

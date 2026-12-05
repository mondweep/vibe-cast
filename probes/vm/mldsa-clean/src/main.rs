//! Oracle: pqcrypto-mldsa ML-DSA-65 verify (QuDAG's production backend), built without (default) or with avx2.
//! stdin lines: "<pk hex> <msg hex|-> <sig hex> <ctx hex|->" -> "VALID"/"INVALID"
use pqcrypto_mldsa::mldsa65::{verify_detached_signature_ctx, DetachedSignature, PublicKey};
use pqcrypto_traits::sign::{DetachedSignature as _, PublicKey as _};
use std::io::BufRead;
fn hx(s: Option<&&str>) -> Vec<u8> { match s { Some(&"-") | None => vec![], Some(x) => hex::decode(x).unwrap() } }
fn main() {
    for line in std::io::stdin().lock().lines() {
        let l = line.unwrap(); let p: Vec<&str> = l.split_whitespace().collect();
        let pk = PublicKey::from_bytes(&hex::decode(p[0]).unwrap());
        let msg = hx(p.get(1)); let ctx = hx(p.get(3));
        let sig = DetachedSignature::from_bytes(&hex::decode(p[2]).unwrap());
        let r = match (pk, sig) { (Ok(pk), Ok(sig)) => verify_detached_signature_ctx(&sig, &msg, &ctx, &pk).is_ok(), _ => false };
        println!("{}", if r { "VALID" } else { "INVALID" });
    }
}

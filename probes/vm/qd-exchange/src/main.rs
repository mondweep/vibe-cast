//! QD-16: rUv voucher ledger: does LedgerState::apply_transaction enforce signatures, sender binding,
//! nonces (replay / double-spend) and mint authority? Each line: expected secure behaviour vs observed.
use qudag_exchange_core::{state::LedgerState, types::Nonce, AccountId, Transaction, rUv};
fn bal(s: &LedgerState, a: &AccountId) -> String { format!("{:?}", s.ledger.get_balance(a)) }
fn main() {
    let alice = AccountId::new("alice"); let mallory = AccountId::new("mallory");
    let mut s = LedgerState::genesis(1, vec![(alice.clone(), rUv::new(1_000)), (mallory.clone(), rUv::new(10))]).unwrap();
    println!("genesis: alice={} mallory={}", bal(&s, &alice), bal(&s, &mallory));
    // 1. unsigned transfer from alice, submitted by mallory
    let tx = Transaction::transfer(alice.clone(), mallory.clone(), rUv::new(100), Nonce::new(1), rUv::new(1));
    println!("1 unsigned alice->mallory 100 (must be rejected): {:?}", s.apply_transaction(&tx).map(|_| "ACCEPTED").map_err(|e| e.to_string()));
    // 2. replay the identical transaction (same nonce): double spend
    println!("2 replay same tx/nonce (must be rejected): {:?}", s.apply_transaction(&tx).map(|_| "ACCEPTED").map_err(|e| e.to_string()));
    // 3. signed by mallory's own key but claiming sender alice
    let kp = qudag_crypto::MlDsaKeyPair::generate(&mut rand::thread_rng()).unwrap();
    let mut forged = Transaction::transfer(alice.clone(), mallory.clone(), rUv::new(100), Nonce::new(2), rUv::new(1));
    forged.sign(&kp).unwrap();
    println!("3 signed by mallory key, sender=alice: verify_signature={:?}; apply (must be rejected): {:?}", forged.verify_signature(), s.apply_transaction(&forged).map(|_| "ACCEPTED").map_err(|e| e.to_string()));
    // 4. tampered signature bytes
    let mut t4 = Transaction::transfer(alice.clone(), mallory.clone(), rUv::new(100), Nonce::new(3), rUv::new(1));
    t4.sign(&kp).unwrap(); if let Some(sg) = t4.signature.as_mut() { sg.signature[10] ^= 1; println!("   signature algorithm label: {}", sg.algorithm); }
    println!("4 tampered signature: verify_signature={:?}; apply (must be rejected): {:?}", t4.verify_signature(), s.apply_transaction(&t4).map(|_| "ACCEPTED").map_err(|e| e.to_string()));
    // 5. mint by anyone
    let m = Transaction::mint(mallory.clone(), rUv::new(1_000_000), Nonce::new(4), rUv::new(0));
    println!("5 unauthorised mint 1,000,000 to mallory (must be rejected): {:?}", s.apply_transaction(&m).map(|_| "ACCEPTED").map_err(|e| e.to_string()));
    println!("final: alice={} mallory={}", bal(&s, &alice), bal(&s, &mallory));
    // 6. two independent nodes from the same genesis apply conflicting spends of alice's balance
    let mut n1 = LedgerState::genesis(1, vec![(alice.clone(), rUv::new(150)), (mallory.clone(), rUv::new(0))]).unwrap();
    let mut n2 = n1.clone();
    let bob = AccountId::new("bob");
    let _ = n1.ledger.create_account(bob.clone()); let _ = n2.ledger.create_account(bob.clone());
    let a = Transaction::transfer(alice.clone(), mallory.clone(), rUv::new(100), Nonce::new(1), rUv::new(1));
    let b = Transaction::transfer(alice.clone(), bob.clone(), rUv::new(100), Nonce::new(1), rUv::new(1));
    println!("6 node1 applies alice->mallory: {:?}; node2 applies alice->bob (same nonce): {:?}", n1.apply_transaction(&a).is_ok(), n2.apply_transaction(&b).is_ok());
    println!("   node1 mallory={} bob={} | node2 mallory={} bob={}  (no shared state or conflict detection between nodes)", bal(&n1, &mallory), bal(&n1, &bob), bal(&n2, &mallory), bal(&n2, &bob));
}

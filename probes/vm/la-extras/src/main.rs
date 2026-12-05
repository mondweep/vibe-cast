//! lean-agentic LA-03/04/05/06/07/11 probes.
#![allow(dead_code, unused_imports)]
#[path = "ex_ed25519.rs"] mod ex;     // verbatim copy of examples/ed25519_proof_signing.rs
#[path = "hc16.rs"] mod hc16;         // copy of leanr-theorems/src/hashcons_confluence.rs, hash truncated to 16 bits
use lean_agentic::*;
use lean_agentic::environment::Declaration;
use lean_agentic::level::LevelArena;
use lean_agentic::typechecker::TypeChecker;
use std::time::Instant;
fn main() {
    // ---- LA-03: add_decl does not type-check
    let mut a = Arena::new(); let mut l = LevelArena::new(); let st = SymbolTable::new();
    let z = l.zero(); let s0 = a.mk_sort(z);
    let mut env = Environment::new();
    let fls = st.intern("False");
    let bad = Declaration::def(fls, vec![], s0, s0);                          // False : Sort0 := Sort0   (Sort0 : Sort1, ill-typed)
    println!("LA-03 add_decl(False : Sort0 := Sort0) -> {:?}", env.add_decl(bad.clone()).map_err(|e| e.to_string()));
    println!("LA-03 check_declaration on the same decl -> {:?}", TypeChecker::new().check_declaration(&mut a, &mut l, &env, &bad).map_err(|e| e.to_string()));
    let ax = st.intern("bogus"); let v0 = a.mk_var(0); let falsity = a.mk_pi(Binder::new(ax, s0), v0);
    println!("LA-03 add_decl(axiom bogus : Π(A:Sort0).A) -> {:?}", env.add_decl(Declaration::axiom(ax, vec![], falsity)).map_err(|e| e.to_string()));
    // ---- LA-11: time TypeChecker::check
    let st2 = SymbolTable::new(); let x = st2.intern("x");
    let one = l.succ(z); let s1 = a.mk_sort(one);
    let good = a.mk_lam(Binder::new(x, s0), v0);                           // λ(A:Sort0). A
    let good_ty = a.mk_pi(Binder::new(x, s0), s0);                         // Π(A:Sort0). Sort0
    let env0 = Environment::new(); let ctx = Context::new();
    let idf = { let i = a.mk_lam(Binder::new(x, v0), v0); a.mk_lam(Binder::new(x, s1), i) }; // λ(A:Sort1). λ(x:A). x
    let id_false = a.mk_app(idf, s0);                                      // (λA.λx.x) Sort0 — 7-node proof of False found by la-search2
    for (name, t, ty) in [("λ(A:Sort0).A : Π(A:Sort0).Sort0", good, good_ty), ("(λ(A:Sort1).λ(x:A).x) Sort0 : Π(A:Sort0).A  [False]", id_false, falsity)] {
        let mut tc = TypeChecker::new();
        let ok = tc.check(&mut a, &mut l, &env0, &ctx, t, ty).is_ok();
        let n = 200_000; let t0 = Instant::now();
        for _ in 0..n { let mut tc = TypeChecker::new(); let _ = std::hint::black_box(tc.check(&mut a, &mut l, &env0, &ctx, t, ty)); }
        println!("LA-11 check {name}: accepted={ok}, {:.1} ns per check (fresh checker each time, {n} iters)", t0.elapsed().as_nanos() as f64 / n as f64);
    }
    // ---- LA-04: hash-consed id equality vs structural equality on growing terms
    fn grow(a: &mut Arena, x: SymbolId, s: TermId, depth: usize, salt: u32) -> TermId { let mut t = a.mk_var(salt); for i in 0..depth { let v = a.mk_var(i as u32 % 3); let app = a.mk_app(t, v); t = a.mk_lam(Binder::new(x, s), app); } t }
    fn structural_eq(a: &Arena, p: TermId, q: TermId) -> bool { use lean_agentic::term::TermKind::*; match (a.kind(p), a.kind(q)) {
        (Some(Var(i)), Some(Var(j))) => i == j, (Some(Sort(u)), Some(Sort(v))) => u == v,
        (Some(App(f, x)), Some(App(g, y))) => structural_eq(a, *f, *g) && structural_eq(a, *x, *y),
        (Some(Lam(b, x)), Some(Lam(c, y))) | (Some(Pi(b, x)), Some(Pi(c, y))) => structural_eq(a, b.ty, c.ty) && structural_eq(a, *x, *y), _ => false } }
    for depth in [1usize, 4, 16, 64, 256, 1024] {
        let t1 = grow(&mut a, x, s0, depth, 0); let t2 = grow(&mut a, x, s0, depth, 0);
        let n = 100_000; let t0 = Instant::now(); let mut c = 0; for _ in 0..n { if std::hint::black_box(t1) == std::hint::black_box(t2) { c += 1 } } let id_ns = t0.elapsed().as_nanos() as f64 / n as f64;
        let t0 = Instant::now(); for _ in 0..n { if structural_eq(&a, std::hint::black_box(t1), t2) { c += 1 } } let st_ns = t0.elapsed().as_nanos() as f64 / n as f64;
        println!("LA-04 depth {depth:5} ({} nodes): same TermId={}, id-compare {id_ns:.2} ns, structural {st_ns:.1} ns, ratio {:.0}x  [{c}]", 2 * depth + 1, t1 == t2, st_ns / id_ns.max(0.01));
    }
    // ---- LA-05: intern() overwrites on hash collision (16-bit truncated hash to make collisions reachable)
    let mut ar = hc16::HashConsArena::new(); let mut seen: hashbrown::HashMap<u64, String> = hashbrown::HashMap::new();
    for i in 0..100_000u32 {
        let name = format!("v{i}"); let id = ar.intern(hc16::Term::Var(name.clone()));
        if let Some(prev) = seen.get(&id) { if *prev != name {
            println!("LA-05 collision after {i} interns: Var({prev}) and Var({name}) both got TermId {id}; get({id}) now returns {:?} — Var({prev}) is no longer retrievable", ar.get(id));
            break; } }
        seen.insert(id, name);
    }
    println!("LA-05 64-bit DefaultHasher: 50% collision probability after ~{:.2e} distinct terms (birthday bound 1.1774*2^32)", 1.1774 * 2f64.powi(32));
    // ---- LA-06/07: Ed25519 "proof attestation" and quorum
    let agent = ex::AgentIdentity::new("attacker".into());
    let bogus = ex::ProofTerm { term_id: "t1".into(), type_sig: "False → anything (not a type)".into(), body: "λ this is not a term at all".into() };
    let signed = agent.sign_proof(bogus, "1 = 2".into(), "none".into());
    let r = signed.verify_full(&[agent.verifying_key]);
    println!("LA-06 ill-typed 'proof' of 1 = 2: {r:?}");
    let validators: Vec<_> = (0..5).map(|i| ex::AgentIdentity::new(format!("v{i}"))).collect();
    let q = ex::ProofConsensus::create(signed.clone(), &validators, 3);
    println!("LA-07 quorum on the same bogus proof: reached={} validator_signatures={} verify={}", q.is_some(), q.as_ref().map(|c| c.validators.len()).unwrap_or(0), q.map(|c| c.verify()).unwrap_or(false));
}

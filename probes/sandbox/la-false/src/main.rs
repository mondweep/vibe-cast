//! lean-agentic kernel: a closed proof of False (Π(A:Type). A), accepted by TypeChecker::check.
//! K := λ(A : Sort 1). λ(x : A). λ(y : Sort 0). x
//! Correct type: Π(A:Sort1). Π(x:A). Π(y:Sort0). A   (A is #2 under x,y)
//! Kernel infers:  Π(A:Sort1). Π(x:A). Π(y:Sort0). #0 because Context::type_of does not lift
//! the stored type of x (#0) past the y binder, so it now names y.
//! Then  K (Sort 0) w  : Π(y:Sort0). y  = False, for any w : Sort 0.
use lean_agentic::*;
use lean_agentic::level::LevelArena;
use lean_agentic::typechecker::TypeChecker;
fn main() {
    let mut a = Arena::new(); let mut l = LevelArena::new();
    let env = Environment::new(); let ctx = Context::new();
    let st = SymbolTable::new(); let s = st.intern("x");
    let z = l.zero(); let one = l.succ(z);
    let sort0 = a.mk_sort(z); let sort1 = a.mk_sort(one);
    let v0 = a.mk_var(0); let v1 = a.mk_var(1);
    // K
    let inner = a.mk_lam(Binder::new(s, sort0), v1);          // λ(y:Sort0). x
    let mid = a.mk_lam(Binder::new(s, v0), inner);            // λ(x:A). ...
    let k = a.mk_lam(Binder::new(s, sort1), mid);             // λ(A:Sort1). ...
    let falsity = a.mk_pi(Binder::new(s, sort0), v0);         // Π(A:Sort0). A
    let mut tc = TypeChecker::new();
    println!("infer(K) = {:?}", tc.infer(&mut a, &mut l, &env, &ctx, k).map(|t| format!("{:?}", a.kind(t))));

    // witness 1: the Nat literal 5 (typed as Sort 0 by the literal bug)
    let five = a.mk_nat(5);
    let p1 = { let t = a.mk_app(k, sort0); a.mk_app(t, five) };
    println!("K Sort0 5          : Π(A:Sort0). A  accepted = {}", tc.check(&mut a, &mut l, &env, &ctx, p1, falsity).is_ok());

    // witness 2 (no literal bug): w := Π(P:Sort0). P, which has type Sort(imax 1 0)
    let w = a.mk_pi(Binder::new(s, sort0), v0);
    let p2 = { let t = a.mk_app(k, sort0); a.mk_app(t, w) };
    println!("K Sort0 (ΠP.P)     : Π(A:Sort0). A  accepted = {}", tc.check(&mut a, &mut l, &env, &ctx, p2, falsity).is_ok());
    // witness 3 (no literal bug, no imax): w := λ… we use A := Sort1's inhabitant route instead
    // K' := λ(A:Sort2). λ(x:A). λ(y:Sort0). x ; K' (Sort1) (Sort0)
    let two = l.succ(one); let sort2 = a.mk_sort(two);
    let k2 = { let i = a.mk_lam(Binder::new(s, sort0), v1); let m = a.mk_lam(Binder::new(s, v0), i); a.mk_lam(Binder::new(s, sort2), m) };
    let p3 = { let t = a.mk_app(k2, sort1); a.mk_app(t, sort0) };
    println!("K' Sort1 Sort0     : Π(A:Sort0). A  accepted = {}", tc.check(&mut a, &mut l, &env, &ctx, p3, falsity).is_ok());
}

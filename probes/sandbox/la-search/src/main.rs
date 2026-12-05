//! Exhaustive search for closed terms that lean-agentic's kernel accepts at
//! False := Π(A:Type). A  (an empty type in CIC: any inhabitant = inconsistency).
use lean_agentic::*;
use lean_agentic::level::LevelArena;
use lean_agentic::typechecker::TypeChecker;
use std::panic;

#[derive(Clone, Debug)]
enum T { Ty, V(u32), Lit, Lam(Box<T>, Box<T>), Pi(Box<T>, Box<T>), App(Box<T>, Box<T>) }

fn gen(size: usize, memo: &mut Vec<Vec<T>>) {
    while memo.len() <= size {
        let s = memo.len();
        let mut out = vec![];
        if s == 1 { out.extend([T::Ty, T::V(0), T::V(1), T::V(2), T::Lit]); }
        if s >= 3 {
            for l in 1..s - 1 {
                let r = s - 1 - l;
                for a in memo[l].clone() { for b in memo[r].clone() {
                    out.push(T::Lam(Box::new(a.clone()), Box::new(b.clone())));
                    out.push(T::Pi(Box::new(a.clone()), Box::new(b.clone())));
                    out.push(T::App(Box::new(a.clone()), Box::new(b)));
                }}
            }
        }
        memo.push(out);
    }
}
fn build(t: &T, a: &mut Arena, l: &mut LevelArena, s: SymbolId) -> TermId {
    match t {
        T::Ty => { let z = l.zero(); a.mk_sort(z) }
        T::V(i) => a.mk_var(*i),
        T::Lit => a.mk_nat(5),
        T::Lam(x, b) => { let x = build(x, a, l, s); let b = build(b, a, l, s); a.mk_lam(Binder::new(s, x), b) }
        T::Pi(x, b) => { let x = build(x, a, l, s); let b = build(b, a, l, s); a.mk_pi(Binder::new(s, x), b) }
        T::App(f, x) => { let f = build(f, a, l, s); let x = build(x, a, l, s); a.mk_app(f, x) }
    }
}
fn show(t: &T) -> String { match t {
    T::Ty => "Type".into(), T::V(i) => format!("#{i}"), T::Lit => "5".into(),
    T::Lam(x, b) => format!("(λ:{}. {})", show(x), show(b)),
    T::Pi(x, b) => format!("(Π:{}. {})", show(x), show(b)),
    T::App(f, x) => format!("({} {})", show(f), show(x)) } }

fn main() {
    panic::set_hook(Box::new(|_| {}));
    let max: usize = std::env::args().nth(1).map(|s| s.parse().unwrap()).unwrap_or(7);
    let mut memo = vec![vec![]];
    gen(max, &mut memo);
    let (mut tried, mut found) = (0u64, 0u64);
    for size in 1..=max {
        for t in &memo[size] {
            tried += 1;
            let r = panic::catch_unwind(|| {
                let mut a = Arena::new(); let mut l = LevelArena::new();
                let env = Environment::new(); let ctx = Context::new();
                let st = SymbolTable::new(); let s = st.intern("x");
                let z = l.zero(); let ty0 = a.mk_sort(z); let v0 = a.mk_var(0);
                let falsity = a.mk_pi(Binder::new(s, ty0), v0);
                let term = build(t, &mut a, &mut l, s);
                TypeChecker::new().check(&mut a, &mut l, &env, &ctx, term, falsity).is_ok()
            });
            if matches!(r, Ok(true)) { found += 1; if found <= 10 { println!("ACCEPTED as proof of ∀A:Type. A : {}", show(t)); } }
        }
        println!("size {size}: cumulative {tried} closed terms tried, {found} accepted as proofs of False");
    }
}

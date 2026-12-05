//! Exhaustive search over closed terms with atoms {Sort0, Sort1, Sort2, #0, #1, #2} (no literals),
//! sizes 1..=max (odd sizes), for terms lean-agentic accepts at False := Π(A:Sort0). A.
//! Sizes up to 9 are memoised; size 11 is streamed (left/right subterms from memo) in parallel.
use lean_agentic::*;
use lean_agentic::level::LevelArena;
use lean_agentic::typechecker::TypeChecker;
use rayon::prelude::*;
use std::sync::atomic::{AtomicU64, Ordering};
#[derive(Clone, Debug)]
enum T { S(u8), V(u32), Lam(Box<T>, Box<T>), Pi(Box<T>, Box<T>), App(Box<T>, Box<T>) }
fn build(t: &T, a: &mut Arena, l: &mut LevelArena, s: SymbolId) -> TermId {
    match t {
        T::S(n) => { let mut x = l.zero(); for _ in 0..*n { x = l.succ(x); } a.mk_sort(x) }
        T::V(i) => a.mk_var(*i),
        T::Lam(x, b) => { let x = build(x, a, l, s); let b = build(b, a, l, s); a.mk_lam(Binder::new(s, x), b) }
        T::Pi(x, b) => { let x = build(x, a, l, s); let b = build(b, a, l, s); a.mk_pi(Binder::new(s, x), b) }
        T::App(f, x) => { let f = build(f, a, l, s); let x = build(x, a, l, s); a.mk_app(f, x) }
    }
}
fn show(t: &T) -> String { match t {
    T::S(n) => format!("Sort{n}"), T::V(i) => format!("#{i}"),
    T::Lam(x, b) => format!("(λ:{}. {})", show(x), show(b)),
    T::Pi(x, b) => format!("(Π:{}. {})", show(x), show(b)),
    T::App(f, x) => format!("({} {})", show(f), show(x)) } }
fn accepts(t: &T) -> bool {
    std::panic::catch_unwind(|| {
        let mut a = Arena::new(); let mut l = LevelArena::new();
        let env = Environment::new(); let ctx = Context::new();
        let st = SymbolTable::new(); let s = st.intern("x");
        let z = l.zero(); let ty0 = a.mk_sort(z); let v0 = a.mk_var(0);
        let falsity = a.mk_pi(Binder::new(s, ty0), v0);
        let term = build(t, &mut a, &mut l, s);
        TypeChecker::new().check(&mut a, &mut l, &env, &ctx, term, falsity).is_ok()
    }).unwrap_or(false)
}
fn combos(memo: &Vec<Vec<T>>, s: usize) -> Vec<(usize, usize)> { (1..s - 1).filter(|l| memo.len() > *l && memo.len() > s - 1 - l && !memo[*l].is_empty() && !memo[s - 1 - l].is_empty()).map(|l| (l, s - 1 - l)).collect() }
fn main() {
    std::panic::set_hook(Box::new(|_| {}));
    let max: usize = std::env::args().nth(1).map(|s| s.parse().unwrap()).unwrap_or(11);
    let memo_max = max.min(9);
    let mut memo: Vec<Vec<T>> = vec![vec![]; memo_max + 1];
    memo[1] = vec![T::S(0), T::S(1), T::S(2), T::V(0), T::V(1), T::V(2)];
    for s in 3..=memo_max { let mut out = vec![]; for (l, r) in combos(&memo, s) { for a in &memo[l] { for b in &memo[r] {
        out.push(T::Lam(Box::new(a.clone()), Box::new(b.clone()))); out.push(T::Pi(Box::new(a.clone()), Box::new(b.clone()))); out.push(T::App(Box::new(a.clone()), Box::new(b.clone()))); } } } memo[s] = out; }
    let (tried, found) = (AtomicU64::new(0), AtomicU64::new(0));
    let report = |t: &T| { let n = found.fetch_add(1, Ordering::Relaxed); if n < 15 { println!("ACCEPTED as proof of Π(A:Sort0).A : {}", show(t)); } };
    for s in 1..=memo_max { memo[s].par_iter().for_each(|t| { tried.fetch_add(1, Ordering::Relaxed); if accepts(t) { report(t) } });
        println!("size {s}: cumulative {} tried, {} accepted", tried.load(Ordering::Relaxed), found.load(Ordering::Relaxed)); }
    if max >= 11 { let s = 11; for (l, r) in combos(&memo, s) {
        memo[l].par_iter().for_each(|a| { for b in &memo[r] { for k in 0..3 {
            let t = match k { 0 => T::Lam(Box::new(a.clone()), Box::new(b.clone())), 1 => T::Pi(Box::new(a.clone()), Box::new(b.clone())), _ => T::App(Box::new(a.clone()), Box::new(b.clone())) };
            tried.fetch_add(1, Ordering::Relaxed); if accepts(&t) { report(&t) } } } });
        println!("size 11 split ({l},{r}): cumulative {} tried, {} accepted", tried.load(Ordering::Relaxed), found.load(Ordering::Relaxed)); } }
}

//! Batch harness: reads one s-expression term per stdin line, runs lean-agentic TypeChecker::infer
//! on it (closed, empty env/ctx), prints "OK <type sexpr>" | "ERR" | "PANIC".
//! Grammar: (S n) | (V i) | (L ty body) | (P ty body) | (A f x)
use lean_agentic::*;
use lean_agentic::level::{Level, LevelArena, LevelId};
use lean_agentic::term::TermKind;
use lean_agentic::typechecker::TypeChecker;
use std::io::{BufRead, Write};

#[derive(Debug, Clone)]
enum T { S(u32), V(u32), L(Box<T>, Box<T>), P(Box<T>, Box<T>), A(Box<T>, Box<T>) }
fn parse(toks: &mut std::iter::Peekable<std::vec::IntoIter<String>>) -> T {
    assert_eq!(toks.next().unwrap(), "(");
    let h = toks.next().unwrap();
    let r = match h.as_str() {
        "S" => T::S(toks.next().unwrap().parse().unwrap()),
        "V" => T::V(toks.next().unwrap().parse().unwrap()),
        "L" => { let a = parse(toks); let b = parse(toks); T::L(Box::new(a), Box::new(b)) }
        "P" => { let a = parse(toks); let b = parse(toks); T::P(Box::new(a), Box::new(b)) }
        "A" => { let a = parse(toks); let b = parse(toks); T::A(Box::new(a), Box::new(b)) }
        _ => panic!("bad"),
    };
    assert_eq!(toks.next().unwrap(), ")");
    r
}
fn lvl_const(l: &mut LevelArena, n: u32) -> LevelId { let mut x = l.zero(); for _ in 0..n { x = l.succ(x); } x }
fn build(t: &T, a: &mut Arena, l: &mut LevelArena, s: SymbolId) -> TermId {
    match t {
        T::S(n) => { let lv = lvl_const(l, *n); a.mk_sort(lv) }
        T::V(i) => a.mk_var(*i),
        T::L(x, b) => { let x = build(x, a, l, s); let b = build(b, a, l, s); a.mk_lam(Binder::new(s, x), b) }
        T::P(x, b) => { let x = build(x, a, l, s); let b = build(b, a, l, s); a.mk_pi(Binder::new(s, x), b) }
        T::A(f, x) => { let f = build(f, a, l, s); let x = build(x, a, l, s); a.mk_app(f, x) }
    }
}
fn lvl_eval(l: &LevelArena, id: LevelId) -> Option<i64> {
    match l.get(id)? {
        Level::Zero => Some(0), Level::Const(n) => Some(*n as i64), Level::Succ(x) => Some(lvl_eval(l, *x)? + 1),
        Level::Max(a, b) => Some(lvl_eval(l, *a)?.max(lvl_eval(l, *b)?)),
        Level::IMax(a, b) => { let bb = lvl_eval(l, *b)?; if bb == 0 { Some(0) } else { Some(lvl_eval(l, *a)?.max(bb)) } }
        _ => None,
    }
}
fn show(a: &Arena, l: &LevelArena, t: TermId) -> String {
    match a.kind(t) {
        Some(TermKind::Sort(lv)) => match lvl_eval(l, *lv) { Some(n) => format!("(S {n})"), None => "(S ?)".into() },
        Some(TermKind::Var(i)) => format!("(V {i})"),
        Some(TermKind::Lam(b, x)) => format!("(L {} {})", show(a, l, b.ty), show(a, l, *x)),
        Some(TermKind::Pi(b, x)) => format!("(P {} {})", show(a, l, b.ty), show(a, l, *x)),
        Some(TermKind::App(f, x)) => format!("(A {} {})", show(a, l, *f), show(a, l, *x)),
        other => format!("(X {:?})", other).replace(' ', "_"),
    }
}
fn main() {
    std::panic::set_hook(Box::new(|_| {}));
    let out = std::io::stdout(); let mut out = std::io::BufWriter::new(out.lock());
    for line in std::io::stdin().lock().lines() {
        let line = line.unwrap();
        let toks: Vec<String> = line.replace('(', " ( ").replace(')', " ) ").split_whitespace().map(String::from).collect();
        let t = parse(&mut toks.into_iter().peekable());
        let r = std::panic::catch_unwind(|| {
            let mut a = Arena::new(); let mut l = LevelArena::new();
            let env = Environment::new(); let ctx = Context::new();
            let st = SymbolTable::new(); let s = st.intern("x");
            let term = build(&t, &mut a, &mut l, s);
            match TypeChecker::new().infer(&mut a, &mut l, &env, &ctx, term) {
                Ok(ty) => format!("OK {}", show(&a, &l, ty)), Err(_) => "ERR".to_string() }
        });
        writeln!(out, "{}", r.unwrap_or_else(|_| "PANIC".into())).unwrap();
    }
}

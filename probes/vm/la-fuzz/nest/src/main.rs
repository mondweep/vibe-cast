// LA-10: deep nesting / long inputs. Runs each case in a child process so a stack overflow is recorded, not fatal.
use leanr_syntax::{Lexer, Parser, SourceFile};
use std::time::Instant;
fn case(src: &str) -> String {
    let t = Instant::now();
    let toks = Lexer::new(SourceFile::new(0, "n.lean".into(), src.to_string())).tokenize();
    let r = Parser::new(toks).parse_decls();
    format!("{} in {:?}", if r.is_ok() { "ok" } else { "err" }, t.elapsed())
}
fn main() {
    let a: Vec<String> = std::env::args().collect();
    if a.len() == 3 {
        let n: usize = a[2].parse().unwrap();
        let src = match a[1].as_str() {
            "paren" => format!("def x := {}0{}", "(".repeat(n), ")".repeat(n)),
            "lambda" => format!("def x := {}x", "fun x => ".repeat(n)),
            "arrow" => format!("def x : {}Nat := 0", "Nat -> ".repeat(n)),
            "unclosed" => format!("def x := {}", "(".repeat(n)),
            _ => unreachable!(),
        };
        println!("{} n={} -> {}", a[1], n, case(&src));
        return;
    }
    let me = &a[0];
    for k in ["paren", "lambda", "arrow", "unclosed"] {
        for n in [10usize, 1_000, 10_000, 100_000, 1_000_000] {
            let o = std::process::Command::new(me).args([k, &n.to_string()]).output().unwrap();
            let so = String::from_utf8_lossy(&o.stdout); let se = String::from_utf8_lossy(&o.stderr);
            if o.status.success() { print!("{so}"); } else { println!("{k} n={n} -> CRASH status={:?} {}", o.status, se.lines().filter(|l| l.contains("overflow") || l.contains("panicked")).next().unwrap_or("").chars().take(160).collect::<String>()); }
        }
    }
}

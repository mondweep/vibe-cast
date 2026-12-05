#![no_main]
use libfuzzer_sys::fuzz_target;
use leanr_syntax::{Lexer, Parser, SourceFile};
fuzz_target!(|data: &[u8]| {
    if let Ok(s) = std::str::from_utf8(data) {
        let toks = Lexer::new(SourceFile::new(0, "f.lean".into(), s.to_string())).tokenize();
        let _ = Parser::new(toks).parse_decls();
    }
});

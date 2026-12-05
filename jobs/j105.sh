S=~/assess/src/lean-agentic/leanr-syntax/src
grep -nE "pub fn|pub struct Parser|impl Parser" $S/parser.rs | head -20; sed -n 1,40p $S/lib.rs; grep -n "pub struct SourceFile" -A8 -r $S ~/assess/src/lean-agentic/*/src 2>/dev/null | head -20; grep -n "pub fn new" -r $S/*.rs | head

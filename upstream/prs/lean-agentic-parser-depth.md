title: leanr-syntax: limit expression nesting depth instead of overflowing the stack
---
The recursive-descent parser has no depth limit. 10,000 nested `(`, 10,000 nested `fun x =>`, or 10,000 unclosed `(` overflow the stack and abort the whole process (SIGABRT). A long `A -> A -> ...` chain overflows too, when the result is dropped.

**Changes:**
- `Parser` tracks nesting depth in `parse_expr` and counts arrow chains toward it. Past the limit it returns a `ParseError` ("Expression nested too deeply").
- `DEFAULT_MAX_DEPTH = 128`, adjustable with `Parser::with_max_depth`. In debug builds each level uses about 13 KiB of stack, so 128 fits the 2 MiB test-thread stack. Release builds use far less, if you'd prefer a higher default there.
- 6 tests cover deep parens, unclosed parens, deep lambdas, a 100k arrow chain, moderate nesting that must still parse, and the custom limit.

`cargo test -p leanr-syntax` passes 14 of 14 in debug and release.

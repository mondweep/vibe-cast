title: add_decl skips type checking; agent proof validation is a string match
---
Three related findings at `a8b10e8`. They matter most if lean-agentic is used to vouch for proofs.

1. **`Environment::add_decl` admits declarations without checking them.** It accepted `False : Sort0 := Sort0` and `axiom bogus : Π(A:Sort0). A`. `TypeChecker::check_declaration` correctly rejects the first, but nothing calls it on the way in.

   Suggestion: a checked entry point such as `add_decl_checked(&mut self, tc, arena, levels, decl)` that calls `check_declaration` first. Keep the unchecked version `pub(crate)`, or name it clearly. Axioms could be tracked so that results show which axioms they depend on.
2. **Agent "proof validation" doesn't call the kernel.** `mathematically_valid` comes from `contains("→") && contains("λ")`. An ill-typed "proof" of `1 = 2` was marked valid and trusted.
3. **Multi-agent quorum signing then signs that invalid proof 5 of 5.**

Happy to send a PR for (1) if you tell me which API shape you prefer.

Output: `evidence/lean-agentic/la-extras.txt`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

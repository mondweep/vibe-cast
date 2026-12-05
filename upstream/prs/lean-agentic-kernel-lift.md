title: Fix soundness: lift de Bruijn indices in variable typing, substitution and let unfolding
---
Fixes the proof-of-False issue: `(λ(A:Sort1). λ(x:A). x) Sort0` was accepted at `Π(A:Sort0). A`.

**Changes:**
- Adds `Converter::lift(term, cutoff, amount)`.
- `infer` on `Var(i)` now returns the context type lifted by `i+1`.
- `substitute` now lowers free variables above the eliminated index and lifts the replacement by the number of binders crossed.
- `whnf` lifts let-bound values when unfolding a variable.

**Tests:** three regression tests. Each one fails on `main` and passes with this change:
- `test_rejects_proof_of_false`
- `test_polymorphic_identity_type`
- `test_substitution_lowers_outer_variables`

**Verification:**
- `cargo test -p lean-agentic`: 32 passed.
- Exhaustive search over all closed terms up to size 11 (485M terms) for proofs of False: 0 found. Before the fix, the same search accepted 7.
- Differential test against an independent reference checker, 400,000 random terms: 0 wrong types (was 58), 0 unsound accepts, 0 panics.
- Mutation test: 984 of 984 ill-typed mutants still rejected.

**Not in this PR:** the whnf cache key is `(term, ctx.len())`, so a let-bound variable at the same depth in two different contexts could share a cached result. Keying on the context contents, or clearing the cache per check, would close that.

Scripts: probes/vm/la-search2 and la_diff.py in https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12

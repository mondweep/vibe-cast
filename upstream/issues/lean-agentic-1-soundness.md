title: Kernel accepts a closed proof of False: variable types aren't lifted (fix in PR)
---
Hi, thanks for lean-agentic. The hash-consed arena is a nice design, and the type checker rejected every one of 984 ill-typed mutants we generated.

We did find a soundness bug at `a8b10e8`. This closed 7-node term type-checks against `False := Π(A:Sort0). A`:

```
(λ(A:Sort1). λ(x:A). x) Sort0  :  Π(A:Sort0). A
```

**Cause:** the kernel uses de Bruijn indices but never shifts them.
- `infer` for `Var(i)` returns the type stored in the context without lifting it past the `i+1` binders added since. So `λ(A:Sort0). λ(x:A). x` gets type `Π(A:Sort0). Π(x:A). #0` instead of `#1`.
- `Converter::substitute` doesn't lower variables above the substituted index, and doesn't lift the replacement under binders.
- `whnf` uses let-bound values without lifting them.

**How we found it:** an exhaustive search over small closed terms found 7 accepted proofs of False (sizes 7, 9 and 11). A differential test against an independent reference checker found 58 wrong types in 400,000 random terms.

**Fix:** I've opened a PR that adds `Converter::lift` and uses it in those three places, with regression tests. With the fix:
- the exhaustive search finds 0 proofs of False among 485 million terms up to size 11
- the differential test shows 0 wrong types and 0 unsound accepts in 400,000 terms
- all 32 kernel tests pass

Scripts: `probes/vm/la-search2` and `probes/vm/la_diff.py`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

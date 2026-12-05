title: Enable CI: move ci/check.yml to .github/workflows/
---
Thanks for Slean. We ran an independent check of the library (5 Dec 2026, `f7f57a5`), and everything held up:
- `lake build` on Lean 4.34.1
- only `propext`, `Classical.choice` and `Quot.sound` used
- adversarial false claims rejected
- 84 laws with 0 counterexamples over 129,528 lattices
- the rank-84 completeness claim reproduced
- `lake env leanchecker --fresh Slean` passes

`ci/check.yml` notes it was meant for `.github/workflows/` but couldn't be placed there without the workflow scope. This PR moves it there and drops the two header comments, so the build, regeneration and engine tests run on every push and PR.

**Heads-up:** in our run, regenerating the library with `python -m slean.publish` produced a one-line diff in `Slean/Library/ElementaryConservation.lean`. The workflow's `git diff --exit-code` step may flag it on the first run, and a quick regenerate-and-commit should clear it.

Full report: https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12 (reports/slean-romainsimon.md)

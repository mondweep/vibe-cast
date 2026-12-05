# Slean (romainsimon/slean): verification report (VM run, 5 Dec 2026)

This is `romainsimon/slean` ("Science + Lean", slean.org) at `f7f57a5`. It is **not** the unpublished Lisp-on-Lean language also called Slean; that one has no public code and is UNTESTED.

## Verdict

**Holds up.** The library builds on Lean 4.34.1 with only the three standard axioms, false claims are rejected, mutated laws are rejected, an independent simulator finds no counterexamples, and the completeness claim (84 laws = full rank) checks out. Minor issues: one-line regeneration drift and an inactive CI file.

## Claim register

| ID | Claim | Verdict | Evidence |
|---|---|---|---|
| SL-01 | Builds | PASS: `lake build` ≈19 s on Lean 4.34.1 | `build.log` |
| SL-02 | Only standard axioms | PASS: 217 declarations audited; axioms used are only `propext`, `Classical.choice`, `Quot.sound`; 0 `sorry`/custom axioms | `sl02-axioms-all.txt`, `grep-trust.txt` |
| SL-02b | Rejects false claims | PASS: adversarial must-fail file rejected | `adversarial.txt`, `mustfail.txt` |
| SL-03 | Proved laws are the right laws | PASS: flux mutants 84/84 rejected; density mutants 80/84 rejected, and the 4 accepted (rule 240, a shift) are confirmed true laws by the independent simulator, so not a soundness issue | `sl03-summary.txt`, `sl03-accepted-density-mutants.txt` |
| SL-04 | Laws hold | PASS: 84 claims, 129,528 lattices, 0 counterexamples; rule 184 flux reproduced | `crosscheck.txt` |
| SL-05 | Catalogue is complete | PASS: computed nontrivial conserved-quantity dimension = 84 = library rank; 84 theorems over 66 rules; 0 mismatches (trivial subspace dim 4; configs up to n=14) | `sl05-completeness.txt` |
| SL-06 | Generated files are reproducible | PARTIAL: regenerating gives a one-line diff | `sl06-diff.txt` |
| SL-07 | CI enforces checks | FAIL (minor): no `.github/workflows`; `ci/check.yml` is never run | |
| SL-08 | Python engine tests | PARTIAL: 75 tests, 1 failure + 4 errors, all from bubblewrap `uid map: Permission denied` (Ubuntu AppArmor userns restriction): environmental | `sl08-engine-tests.txt`, `userns-sysctl.txt` |
| SL-09 | Agent sandbox | INFO: Codex refuses to run without bwrap; the profile uses `bwrap --dev-bind / /` plus selected binds, so the "sandbox" exposes the whole filesystem | `sl09-*.txt` |
| SL-10 | Independent kernel replay | PASS: standalone lean4checker is deprecated (its build fails on 4.34.1), but Lean 4.34.1 ships `leanchecker`. `lake env leanchecker --fresh Slean` replayed every declaration through a fresh kernel: rc=0 in 100 s. Negative control `leanchecker Slean.DoesNotExist` → rc=1 | `leanchecker-builtin.txt`, `lean4checker-build*.txt` |

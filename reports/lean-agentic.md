# lean-agentic: verification report (VM run, 5 Dec 2026)

Repo `agenticsorg/lean-agentic` at `a8b10e8` (unchanged since 4 Dec); npm `lean-agentic` 0.3.4. Raw output in `evidence/lean-agentic/`; probes in `probes/vm/la-*`.

## Verdict

**The kernel is unsound.** It accepts a 7-node closed proof of `False` (`Π(A:Sort0). A`). Any theorem "verified" by it carries no guarantee. Declarations can also be added without checking, the "proof validity" check used by the agent layer is a string match, and the speed claims ("150x", "0.03 ns", "nanosecond Lean") don't hold.

## Claim register

| ID | Claim | Verdict | Evidence |
|---|---|---|---|
| LA-01 | Builds | FAIL (partial): kernel crate builds; `leanr-elab` has 31 errors, runtime 5, examples don't compile (rc=101) | `build.log` |
| LA-02 | Sound dependent type checker | FAIL (critical): `(λ(A:Sort1). λ(x:A). x) Sort0` is typed `Π(A:Sort0). A`, i.e. a proof of False, found by exhaustive search of all terms up to 7 nodes. More proofs at sizes 9 and 11. Search: 326M+ terms, 7 accepted proofs of False. Cause: `type_of` doesn't shift/lift de Bruijn indices under binders | `la-search2.txt`, `la-false.txt`, `probes/vm/la-search2` |
| LA-02b | Type inference agrees with a reference | FAIL: differential test against an independent Python CIC checker, 400,000 random terms: 58 wrong types (e.g. `λ(S0).λ(V0).V0` typed `Π(S0).Π(V0).V0` instead of `V1`), 189 incomplete, 0 panics | `la-diff.txt`, `la-diff.json`, `probes/vm/la_diff.py` |
| LA-02c | Rejects ill-typed terms | PASS: mutation test 982/982 mutants rejected | `la-diff.txt` |
| LA-03 | Environment only admits checked declarations | FAIL: `add_decl` accepts `False : Sort0 := Sort0` and `axiom bogus : Π(A:Sort0).A` without checking; `check_declaration` would reject them but isn't called | `la-extras.txt` |
| LA-04 | "150x faster" equality via hash-consing | PARTIAL / misleading: `TermId` compare ≈1.4 ns vs structural 22 ns (3 nodes) to 30.8 µs (2,049 nodes): 16x to 22,247x. "150x" depends entirely on term size | `la-extras.txt` |
| LA-05 | Hash-consing is collision-safe | PARTIAL: with a 16-bit hash, a collision after 442 interns silently overwrote `Var(v328)`. With the real 64-bit hash the birthday bound is ≈5.06e9 terms, so it's a latent bug, not an immediate one: on collision the arena returns the wrong term instead of comparing structure | `la-extras.txt` |
| LA-06 | Agent proof validation | FAIL: an ill-typed "proof" of `1 = 2` is marked `mathematically_valid = true`; the check is `contains("→") && contains("λ")` | `la-extras.txt` |
| LA-07 | Multi-agent quorum signing | FAIL: the quorum auto-signs that invalid proof 5/5 | `la-extras.txt` |
| LA-10 | Parser robustness | FAIL (DoS): `leanr-syntax` recurses without a depth limit. 10,000 nested brackets, 10,000 nested `fun x =>` or 10,000 unclosed `(` overflow the stack and abort the process (SIGABRT, exit 134); 1,000,000 chained arrows also overflow. 1,000 levels parse in ≈1 ms. Coverage-guided fuzzing of `parse_decls` (30 min, 6 workers, ≈76M execs, inputs ≤4 KB): 0 crashes, so the bug needs inputs larger than the fuzzer tried | `la10/nesting.txt`, `la10/fuzz.log`, `probes/vm/la-fuzz` |
| LA-11 | "0.03 ns" / "nanosecond Lean" | FAIL: ≈451 ns per check for a small term, 1,605 ns for the False proof. 0.03 ns is less than one CPU cycle | `la-extras.txt` |
| LA-12 | Used in the Riemann/OpenAI Lean work | FAIL (no evidence): 0 Lean-language files on GitHub reference lean-agentic; 0 references in leanprover-community/riemann-hypothesis, lsernau/grh-lean or CocoSgt/riemann-hypothesis-lean. crates.io reverse deps are 4, all from the same author (leanr-wasm, leanr-rag-gateway, ruvector-verified, conformal-prediction). 110,570 downloads, 33,148 recent | `la12/la12-provenance.txt`, `la12/*.json` |
| LA-13 | Safe Rust | PASS: cargo-geiger 100% safe; 8 `unsafe` blocks in non-kernel code, 202 `unwrap/expect`; semgrep 0 findings | `../static/geiger-lean-agentic.txt` |

npm 0.3.4 exports only `init, LeanDemo, createDemo, quickStart, setDebug, wasm`: a demo wrapper, not a usable checker API.

## Reproduce the proof of False

```
cd probes/vm/la-search2 && cargo run --release -- 7
```

## Phase 4: agent review

INCOMPLETE. A read-only Claude review of lean-agentic was started on the VM alongside the QuDAG and workbench reviews. It hadn't written its report by 2:57 PM, and the Claude session had ended (the SSH window it ran in closed). No agent findings are recorded for lean-agentic. The findings above all come from the scripted checks.

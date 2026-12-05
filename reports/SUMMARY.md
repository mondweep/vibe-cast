# Summary: ruvnet stack verification (5 Dec 2026)

One dedicated VM (GCP c3-standard-22: Xeon 8481C, AVX2 + AVX-512, 86 GB, Ubuntu 24.04), every upstream repo treated as untrusted, no real credentials on the machine, nothing posted upstream. Every verdict below links to a command in `jobs/` and its output in `evidence/`. Environment: `evidence/env.json`.

| Project | Overall | One line |
|---|---|---|
| QuDAG | **Mostly FAIL** | PQ primitives are correct (ACVP + interop pass); consensus, PQ transport, onion routing, `.dark` names, vouchers and the MCP crypto tool are placeholders or mocks |
| lean-agentic | **FAIL (critical)** | Kernel accepts a 7-node proof of False; declarations bypass checking; speed claims don't hold |
| Slean (romainsimon) | **PASS** | Builds, standard axioms only, 0 counterexamples, completeness verified |
| RVM agent workbench | **PASS with caveats** | Offline by default; guest TLS resists a malicious relay; relay sees all destinations; not built on RVM |
| AI Defense | **FAIL on effectiveness** | ≈25% detection on a 924-prompt public corpus; ms not µs; warns rather than blocks by default |
| ruQu | **PARTIAL** | Exact and correct up to 32 qubits (matches Aer to 1e-19); "100 qubits" only via MPS with very large truncation error |
| Slean (Lisp on Lean, from the 4 Dec meeting) | **UNTESTED** | No public code |

## Top 10 findings

1. **lean-agentic kernel is unsound** (critical). `(λ(A:Sort1). λ(x:A). x) Sort0 : Π(A:Sort0). A`. Found by exhaustive search; independent Python checker disagrees on 58 of 400k random terms. `reports/lean-agentic.md` LA-02.
2. **QuDAG MCP `crypto` tool is a mock** (critical). Random signatures verify as valid; "encryption" is base64 of the plaintext. Any agent relying on it is misled. QD-09.
3. **QuDAG voucher ledger has no authentication** (critical). Unsigned, replayed, forged-sender and unauthorised-mint transactions are all accepted. QD-16.
4. **lean-agentic `add_decl` skips checking and agent "proof validation" is a string match** (high). LA-03, LA-06, LA-07.
5. **QuDAG has no consensus, no PQ transport, no onion routing** (high). 5-node cluster: DAG stays at 0 vertices through loss, delay and partition while logs say consensus is active; wire shows only Noise/X25519. QD-04/05/06.
6. **curve25519-dalek AVX-512 advisory (RUSTSEC-2026-0620) and snow handshake advisory in QuDAG** (high). 8 RustSec advisories in total. QD-13.
7. **AI Defense detects ≈1 in 4 injections** (high, for anyone relying on it) with 2.1% false positives; misses Chinese/Hindi and split-turn attacks; CodeQL flags polynomial ReDoS in the detector. AD-01..04.
8. **Unpinned `@latest` MCP install instructions** in QuDAG (medium). QD-17.
9. **ruQu "100-qubit" claim** only holds approximately: state-vector capped at 32 (npm 25); MPS truncation error 64–913 at 100 qubits (medium). RQ-02.
10. **Workbench relay trust**: the relay operator sees every destination; a relay run with `--allow-private` exposes its host's metadata service and private network to the guest (medium, configuration-dependent). WB-05c/d.

## What held up

- QuDAG ML-KEM-768 / ML-DSA-65 (ACVP and cross-implementation interop), vault encryption, Nostr federation signature checks.
- Slean (romainsimon): every check passed.
- Workbench: offline by default; guest rejects a TLS man-in-the-middle via a malicious relay.
- ruQu state-vector accuracy.

## Not run, and why

- **Agent passes (Phase 4)**: `ak run` plans were produced (scanner codex → analyzer claude → fixer codex), but no Claude/Codex credentials were put on the VM, per the ground rules. NOT RUN.
- LA-10 parser fuzzing, LA-12 provenance, WB-06 secrets scan, WB-08 WireGuard: UNTESTED (time).
- lean4checker: no build for Lean 4.34.1.
- QuDAG cheating-node test: impossible, as there is no vote protocol.
- AVX-512 RUSTSEC-2026-0586 (pqcrypto-mldsa avx2): did not reproduce with 400 crafted hint encodings on this CPU.

## Static analysis summary

| Repo | semgrep | CodeQL (JS) | npm audit | Other |
|---|---|---|---|---|
| QuDAG | 50 (38 unsafe, 7 args, 5 current-exe) | n/a (no Rust extractor) | qudag-npm: 1 high | cargo audit 8; deny 2 errors; 75 unsafe blocks, 1,583 unwrap/expect |
| lean-agentic | 0 | n/a | n/a | geiger 100% safe |
| workbench | 0 | 1 missing-rate-limiting | 0 | testssl B |
| midstream / AIMDS | 1 | 2 loop-bound-injection | 1 critical, 8 moderate | |
| claude-flow aidefence | 0 | 2 polynomial-redos | 0 | |
| ruQu | 14 (7 unsafe, 7 args) | n/a | n/a | |

agentic-qe (`aqe`) runs failed: the installed version rejects the `--json` flag the plan used.

## Redaction note

Cloud project name/number, bucket name and the VM's public IP were replaced with placeholders in `evidence/` before publishing. `evidence/MANIFEST.sha256` was regenerated after redaction.

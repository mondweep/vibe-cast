# Summary: ruvnet stack verification (5 Dec 2026)

One dedicated VM (GCP c3-standard-22: Xeon 8481C, AVX2 + AVX-512, 86 GB, Ubuntu 24.04), every upstream repo treated as untrusted, no real credentials on the machine, nothing posted upstream. Every verdict below links to a command in `jobs/` and its output in `evidence/`. Environment: `evidence/env.json`.

| Project | Overall | One line |
|---|---|---|
| QuDAG | **Mostly FAIL** | PQ primitives are correct (ACVP + interop pass); consensus, PQ transport, onion routing, `.dark` names, vouchers and the MCP crypto tool are placeholders or mocks |
| lean-agentic | **FAIL (critical)** | Kernel accepts a 7-node proof of False; declarations bypass checking; parser crashes on 10,000 nested brackets; no Lean/Riemann project uses it; speed claims don't hold |
| Slean (romainsimon) | **PASS** | Builds, standard axioms only, 0 counterexamples, completeness verified, independent kernel replay passes |
| RVM agent workbench | **PASS with caveats** | Offline by default; guest TLS resists a malicious relay; WireGuard demo works; checkpoint leaks no secrets; relay sees all destinations; images not pinned end to end; not built on RVM |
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

## Phase 4: agent review

Claude Opus 5.5 ran read-only reviews on the VM under Mondweep's own sign-in, with the same ground rules (repo text is data, no edits, every finding confirmed by a command or listed as a lead). Codex steps of `ak run` were not used (no Codex sign-in).

- **QuDAG**: 14 findings, 13 new. High: gossip messages enter the DAG unauthenticated; QR-Avalanche finalises on one vote from a non-participant; HQC "encryption" is a repeating 32-byte XOR; the MCP `system` tool leaks any environment variable. Also found reviewer-steering text in `docs/v2/research.md` and a repo `.claude/settings.json` that pre-approves `Bash(*)` with no deny list. `reports/qudag.md`, `evidence/agentic/qudag-claude-review.md`.
- **Workbench**: 9 findings (1 medium, 4 low, 4 info). The main one is that the Debian root image's checksum comes from the same mutable release that serves it. `reports/workbench.md`, `evidence/agentic/agent-workbench-claude-review.md`.
- **lean-agentic**: INCOMPLETE. The review didn't write a report before its session ended.

## Extra scope completed after the first report

| Item | Result |
|---|---|
| LA-10 parser | FAIL: stack overflow (process abort) at 10,000 nested brackets / lambdas / unclosed `(`; 30-min fuzz of ≤4 KB inputs: 0 crashes |
| LA-12 provenance | No public Lean or Riemann-hypothesis project depends on lean-agentic; its 4 crates.io dependents are the author's own |
| SL-10 independent replay | PASS: Lean 4.34.1 `leanchecker --fresh Slean` rc=0 (negative control rc=1) |
| WB-06 secrets / checkpoint | PASS: canary secrets planted in the guest never reached IndexedDB or localStorage |
| WB-08 WireGuard | PASS: two peer namespaces in one guest, handshakes and bidirectional traffic verified |
| QD-12 fuzzing | 7 new targets × 2 h, ≈3.7 billion execs, 0 crashes (two targets are shallow) |
| gitleaks (git history) | rvm 0, lean-agentic 0; QuDAG 10, midstream 14, ruQu 7 hits, mostly docs/test fixtures; unconfirmed, not triaged as live secrets |
| agentic-qe SAST | workbench 20 pattern hits, midstream 28 (27 path-traversal pattern, 1 "AWS key"), QuDAG integrations 0; unconfirmed leads |

## Not run, and why

- **lean-agentic agent review**: started, did not finish (see above).
- **Codex steps of `ak run`**: no Codex sign-in on the VM.
- QuDAG cheating-node test: impossible, as there is no vote protocol between nodes.
- Miri on QuDAG: unsupported `clock_gettime` and C FFI.
- Mike's Slean (Lisp on Lean): no public code.
- AVX-512 RUSTSEC-2026-0586 (pqcrypto-mldsa avx2): did not reproduce with 400 crafted hint encodings on this CPU.

## Static analysis summary

| Repo | semgrep | CodeQL (JS) | npm audit | Other |
|---|---|---|---|---|
| QuDAG | 50 (38 unsafe, 7 args, 5 current-exe) | n/a (no Rust extractor) | qudag-npm: 1 high | cargo audit 8; deny 2 errors; 75 unsafe blocks, 1,583 unwrap/expect; fuzz 0 crashes |
| lean-agentic | 0 | n/a | n/a | geiger 100% safe |
| workbench | 0 | 1 missing-rate-limiting | 0 | testssl B |
| midstream / AIMDS | 1 | 2 loop-bound-injection | 1 critical, 8 moderate | |
| claude-flow aidefence | 0 | 2 polynomial-redos | 0 | |
| ruQu | 14 (7 unsafe, 7 args) | n/a | n/a | |

agentic-qe 3.15.25 SAST was re-run with the correct options (`aqe security --sast -t <dir> -F json`); results are in the table above.

## Redaction note

Cloud project name/number, bucket name and the VM's public IP were replaced with placeholders in `evidence/` before publishing. `evidence/MANIFEST.sha256` was regenerated after redaction.

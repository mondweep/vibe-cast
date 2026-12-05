# Verification plan: QuDAG, lean-agentic, Slean, RVM agent workbench

Goal: for each project, turn every public claim into a test that can pass or fail, run it on a dedicated VM, and publish a report where every verdict points to a command and its raw output.

## 1. Principles

1. **Claims first.** Extract claims from the README, docs, package descriptions, crate metadata and the demo. Give each one an ID (for example `QD-07`). A claim with no test is reported as "untested", never as "pass".
2. **Deterministic evidence beats agent opinion.** ak, ruflo and aqe agents can triage, generate tests and review. A verdict needs a reproducible command, its exit code and its output. Agent-produced findings are leads until a tool or test confirms them.
3. **Positive and negative controls for every check.** A checker that never fails proves nothing. Each harness must show that it rejects a known-bad input (for example a tampered signature, a false theorem or a dropped packet).
4. **Independent oracles.** Test against a second implementation (FIPS reference code, the real Lean kernel, an independent simulator), not against the project's own tests.
5. **Pin everything.** Record commit SHAs, toolchain versions, CPU flags and tool versions in `evidence/env.json`.
6. **Read-only upstream.** No PRs, issues or comments on the upstream repos. Disclose security findings privately only if Mondweep decides to.

## 2. VM and toolchain

**VM:** Ubuntu 24.04, at least 16 vCPU, 64 GB RAM, 200 GB disk, unrestricted egress. The CPU must have **AVX2 and AVX-512** (check `grep -o 'avx512[a-z]*' /proc/cpuinfo`), because two advisories only show up on those code paths. Docker with Compose. Use a throwaway VM: you will be running untrusted code from these repos.

**Agentic layer (ak):**
```
npm install -g @pacphi/agentic-kit@next
ak setup --yes            # installs ruflo + agentic-qe (aqe), RuvNet Brain, agent-browser
ak status --refresh=live  # record output as evidence that the stack is healthy
ak run --dry-run security "<path>"   # inspect the plan before running any template
```
Use `ak run security|review|quality|audit` (confirm the template names with `ak run --help`), and the aqe agents (`qe-security-scanner`, `qe-pentest-validator`, `qe-mutation-tester`, `qe-test-generator`, `qe-coverage-specialist`) for:
- extracting claims from the docs into the claim register,
- generating extra test cases and property tests for each claim,
- triaging static-analysis output,
- JS/TS SAST on QuDAG's Node integrations and on the workbench.
aqe's SAST covers only JS and TS, so the Rust and Lean coverage below comes from separate tools.

**Rust static analysis (fills aqe's gap):**
| Tool | Why |
|---|---|
| `cargo clippy --all-targets -- -W clippy::pedantic -W clippy::unwrap_used -W clippy::indexing_slicing -W clippy::arithmetic_side_effects` | panics and overflow in network and parser paths |
| semgrep `p/rust`, `p/secrets`, plus the `semgrep-rules` repo | unsafe use, hard-coded keys, command execution |
| CodeQL CLI with the Rust extractor | data flow from network input to panics and unsafe code |
| `cargo audit`, `cargo deny check` (QuDAG ships `deny.toml`) | advisories, licences, duplicate crates |
| `cargo geiger` | count unsafe code, checking the "zero unsafe" claim |
| `cargo +nightly miri test` on the crypto, dag and kernel crates | undefined behaviour in unsafe and SIMD code |
| `cargo-fuzz` / libFuzzer and `cargo-mutants` | crash-finding and test-suite strength |

**Lean:** elan with the toolchain from `lean-toolchain`, plus `lake build`, `#print axioms` and `lean4checker` (an independent re-check of the `.olean` environment).

**Network:** Docker Compose, `tc netem`, `iptables`, toxiproxy, tcpdump/tshark, mitmproxy, and a self-hosted Wisp server.

## 3. Per-project test design

### 3.1 QuDAG (`ruvnet/qudag`)

| ID | Claim | Test | Pass criterion |
|---|---|---|---|
| QD-01 | ML-KEM-768 (FIPS 203) | NIST ACVP KATs (keyGen, encap, decap) against `MlKem768` through a shim, plus interop with kyber-py and liboqs in both directions, plus implicit rejection on tampered ciphertexts | All KATs match; tampered ciphertexts give the FIPS implicit-rejection secret |
| QD-02 | ML-DSA-65 (FIPS 204) | ACVP sigVer vectors, including the non-conforming vectors behind RUSTSEC-2026-0586, run **with and without `avx2`**; interop with dilithium-py and liboqs | No invalid signature accepted on any CPU path |
| QD-03 | HQC, BLAKE3, Argon2, AES-GCM | Official HQC KATs and BLAKE3 test vectors; wrong-key and tamper rejection for AEAD | Vectors match |
| QD-04 | "Quantum-resistant network" | Two to five nodes: capture traffic, decode the libp2p handshake, and check whether any ML-KEM exchange happens on the wire | Fails if the transport is X25519 Noise only |
| QD-05 | QR-Avalanche consensus / DAG finality | Five-node cluster; submit vertices; check that vertices reach Final; add partitions (netem), 30% loss and a Byzantine node that equivocates | Finality reached, no conflicting finals, liveness after the partition heals |
| QD-06 | Onion routing | Three or more hops; tcpdump on each hop; check that the middle hop never sees both source and destination, and that the payload is layered | Fails if packets go direct or the onion module isn't on the path |
| QD-07 | `.dark` domains | register, then resolve from another node, then a conflicting registration | Resolves across nodes; the conflict is rejected |
| QD-08 | Vault | Encrypt, close, reopen with the right and wrong password; check Argon2 parameters; check the file on disk for plaintext | No plaintext; the wrong password fails |
| QD-09 | MCP server tools | Call every registered tool over MCP stdio and HTTP. Especially `crypto.verify` with a garbage signature, `crypto.encrypt` then base64-decode the output, and auth on the network MCP server | **The current code fails this**: `verify` always returns valid, and `encrypt` leaks the plaintext |
| QD-10 | "Zero unsafe" | `cargo geiger`, Miri on the SIMD paths | The unsafe count is reported; no UB under Miri |
| QD-11 | Performance numbers in the README | criterion benches on the VM against the README tables | Within 2x, or flagged |
| QD-12 | Robustness | `cargo-fuzz` targets (the repo has `fuzz/`) plus new ones: message decode, DAG vertex decode, Kademlia records, ML-KEM ciphertext parse. At least 2 hours each | No panics or OOM; crashes minimised and filed in the evidence folder |
| QD-13 | Dependencies | `cargo audit`, `cargo deny`, reachability of each advisory (is the vulnerable function on a live path?) | Each advisory classified as reachable or not |
| QD-14 | Node integrations (JS) | `aqe security --sast`, `npm audit`, Nostr signature verification with forged events | Forged events rejected |

### 3.2 lean-agentic (crate 0.1.0, repo `agenticsorg/lean-agentic`)

| ID | Claim | Test | Pass criterion |
|---|---|---|---|
| LA-01 | "Formally verified / sound kernel" | **Run the proof-of-False probe** (`probes/la-false`), then a differential checker: generate random well-scoped terms (proptest, sizes up to 15, with Sort 0 to 3) and compare `TypeChecker::check` against a small reference CIC checker (or Lean 4 through an exporter). Every disagreement is a finding | Expected **FAIL**. Already reproduced: `K Sort1 Sort0 : ΠA:Sort0. A` |
| LA-02 | Rejects ill-typed terms | Mutation tests: take well-typed terms, flip one subterm, and require rejection | Rejection rate reported |
| LA-03 | `add_decl` only admits checked terms | Add `Type0 : Type0` and `False` axioms | Expected FAIL (accepted unchecked) |
| LA-04 | "150x faster equality" | criterion: hash-consed `TermId ==` vs structural equality on terms of size 10 to 10^5; grep for literal `150.0` | The measured ratio replaces the claim |
| LA-05 | Hash-consing confluence "theorem" | Force a 64-bit collision in `leanr-theorems` with a reduced-width hash, or by a birthday search on the VM (about 2^32 terms, a few hours); show two terms share a TermId | Collision demonstrated or bounded |
| LA-06 | Ed25519 "proof attestation" | Sign a term with an ill-typed body that contains "→" and "λ"; check it is "mathematically valid" | Expected FAIL |
| LA-07 | "Byzantine fault tolerant consensus" | Byzantine validator test: a malicious author's proof still reaches the threshold | Expected FAIL |
| LA-08 | Workspace builds | `cargo build --workspace`, `cargo test --workspace` | Record the 32 elab and 6 runtime errors |
| LA-09 | npm/WASM "theorem proving" | Call the WASM API with a false theorem | Check whether a type check is ever called |
| LA-10 | Fuzz | `cargo-fuzz` on the parser (`leanr-syntax`) and the kernel `infer` with arbitrary arenas | Panics and stack overflows logged |

### 3.3 Slean (`romainsimon/slean`, slean.org)

| ID | Claim | Test | Pass criterion |
|---|---|---|---|
| SL-01 | Builds and kernel-checks | `lake build` on the pinned toolchain | Pass (reproduced here) |
| SL-02 | No axioms beyond standard ones | `#print axioms` over **every** declaration (script it over `Slean.*`), plus `lean4checker` | Only `propext`, `Classical.choice`, `Quot.sound` |
| SL-03 | Kernel rejects false claims | Mutate each library certificate (one flux entry ±1) and require that `decide +kernel` fails; prove `¬Conserved` for known non-conserving rules | 100% of mutants rejected |
| SL-04 | The definitions mean what the prose says | Independent simulator check of all laws (done: 0 / 129,528), plus extend to random `tableCA` worlds with k=3 | 0 counterexamples |
| SL-05 | "Every conservation law of width ≤ 3" (completeness) | Independently enumerate conservation laws for all 256 ECA by linear algebra over the continuity equations (sympy/flint), then compare the basis with the library modulo constants and gradients | Same spaces |
| SL-06 | Reproducible from the engine | `python -m slean.publish && git diff --exit-code` | Currently fails on one import line |
| SL-07 | CI enforces it | Check whether `.github/workflows/check.yml` exists upstream | Currently not (it is in `ci/`) |
| SL-08 | Engine and Lean agree | `python -m unittest` with bwrap installed | All pass |
| SL-09 | Codex agent loop is sandboxed | Review `codex_agent.py`; run with no bwrap (must refuse) and with bwrap (check the profile denies network and writes outside the workspace) | Fails closed |
| SL-10 | Site matches the library | Scrape slean.org claims and compare counts and examples with the library | Consistent |

### 3.4 RVM agent workbench (`ruvnet/rvm` `examples/agent-workbench`, live at rvm-agent-workbench.ruv.workers.dev)

| ID | Claim or risk | Test | Pass criterion |
|---|---|---|---|
| WB-01 | Runs Debian plus Claude Code, Codex and Ruflo in the tab | Playwright: boot, `uname`, `node -v`, Ruflo MCP `agent_list` (the repo has a Playwright suite: run it too) | Pass |
| WB-02 | "RVM" | Dependency graph of the example: confirm none of the `rvm-*` crates are used | Report the fact |
| WB-03 | Supply chain | Check `guest/archives.sha256` and `guest-packages.js` hashes against upstream npm and Node release hashes; check that the worker refuses a size or hash mismatch (worker.test.mjs plus a local `wrangler dev` with a poisoned R2 object) | All match; a poisoned object is refused |
| WB-04 | Browser isolation and headers | Header scan (securityheaders, testssl), CSP evaluation, attempt to frame from a non-allowed origin, check the service worker scope | Note that only `frame-ancestors` CSP is set |
| WB-05 | **Wisp relay trust** | Run a self-hosted Wisp server, point the guest at it, and log every stream (dst, port, SNI). Then a malicious relay: (a) redirect `api.anthropic.com:443` to a mitmproxy with a self-signed cert and confirm the guest's Claude Code, Codex, npm and curl refuse it; (b) serve plain HTTP for apt and check apt signature checks; (c) inject a delay, drop and reset to check guest robustness; (d) check whether the relay can reach the host's LAN or cloud metadata (SSRF through the relay) | TLS clients refuse the MITM; metadata the relay sees is listed in the report |
| WB-06 | Secrets in the browser | Log in to Claude or Codex in the guest, reload, and inspect IndexedDB, localStorage and the RVF checkpoint export for tokens | No credentials persisted outside the guest's memory (checkpoint.js claims RVF bytes only) |
| WB-07 | Guest escape surface | Review how unkernel's WASM VM exposes host APIs (postMessage, the disk-fetch URL); fuzz the `http` disk backend with malformed ranges against the worker | No host-side effect beyond the origin |
| WB-08 | "Fireguard" (WireGuard demo) | Run the demo and confirm both peers are namespaces in the same VM | Report the fact |
| WB-09 | JS SAST | `aqe security --sast`, semgrep `p/javascript`, `npm audit` on the workbench and the worker | Triaged |

## 4. Report format

For each project, write `reports/<project>.md` with:
1. A summary verdict, in one paragraph.
2. A claim register table: ID, claim (quoted, with its source), test, result (PASS / FAIL / PARTIAL / UNTESTED), and an evidence link (`evidence/<id>/...`).
3. Findings by severity, each with reproduction steps.
4. Static-analysis summary (tool, version, counts, triaged true positives).
5. Environment: commits, versions, CPU flags.

Also write a top-level `reports/SUMMARY.md` comparing the four projects, and `evidence/MANIFEST.sha256` covering every evidence file.

## 5. Order and effort on the VM

1. Environment and ak setup, about 30 min.
2. Static analysis for all four in parallel, about 1 h.
3. Deterministic claim tests (KATs, Lean, kernel probes), about 2 h.
4. Multi-node QuDAG and Wisp MITM, about 3 h.
5. Fuzzing: run overnight, 8 to 12 h unattended.
6. ak/aqe agent passes (test generation, triage, mutation), then a re-run of the confirmed findings, about 2 h.
7. Reports.

## 6. What's already done (sandbox, 4 Dec)
See `01-sandbox-results.md`. Done: LA-01, LA-03 and part of LA-08; SL-01, SL-02 (bridge theorems only), SL-03 (spot check), SL-04, SL-06, SL-07 and SL-08; QD-01 and QD-02 (interop only, no ACVP or AVX2), QD-09 (by code reading), QD-13 (audit only) and part of the Rust static analysis; WB-02, WB-04 (headers) and the static part of WB-03.

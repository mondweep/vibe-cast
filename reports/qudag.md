# QuDAG: verification report (VM run, 5 Dec 2026)

Repo `ruvnet/QuDAG` at `b534668` (no commits since the 4 Dec sandbox baseline). VM: GCP c3-standard-22 (AVX2 + AVX-512), Ubuntu 24.04, Rust stable + nightly. Job scripts are in `jobs/`, raw output in `evidence/qudag/`.

## Verdict

The **post-quantum primitives are real and correct**: ML-KEM-768 and ML-DSA-65 interoperate with independent implementations and pass NIST ACVP vectors. Almost everything **built on top of them is a placeholder or a mock**: no consensus happens, the onion router is not wired in, `.dark` names don't resolve, the voucher ledger accepts unsigned and forged transfers, and the MCP `crypto` tool returns fake results. The P2P transport is classical Noise, not ML-KEM.

## Claim register

| ID | Claim | Verdict | Evidence |
|---|---|---|---|
| QD-01 | Builds and tests pass | PASS (build, `cargo test` rc=0). clippy fails (rc=101): 7 always-true/false comparisons and 3 `qudag-network` test targets that don't compile | `build.log`, `test.log`, `clippy.log` |
| QD-02 | ML-KEM-768 is standard | PASS: 25/25 interop with kyber-py; ACVP decaps 10/10, encaps-key check 10/10 | `interop.txt`, `acvp.txt` |
| QD-03 | ML-DSA-65 is standard | PASS: 10/10 interop with dilithium-py; ACVP sigVer: QuDAG 1/1 (its API has no context string, so only the empty-context vector applies). The pqclean clean and AVX2 builds and dilithium-py each scored 15/15 with 0 wrongly accepted. 400 crafted non-canonical hint encodings: 0 accepted | `acvp-results.json`, `hint-malleability.txt` |
| QD-04 | Quantum-resistant transport | FAIL: handshake protocol IDs on the wire are only `/multistream` and `/noise` (X25519). No ML-KEM on the wire | `net/` |
| QD-04b | "Quantum darknet over QUIC" | FAIL: `enable_quic` is defined but never read (default false). Dockerfile `CMD qudag start --config` exits rc=2 | `net/` |
| QD-05 | DAG consensus (QR-Avalanche) | FAIL: 5-node docker cluster connects, but nodes subscribe to no gossip topics (`NoPeersSubscribedToTopic` 140/140 publishes). DAG stays at 0 vertices on every node before, during and after 30% loss, 200±50 ms delay and a 2/3 partition. Logs still print "DAG consensus: Active". `consensus.rs` uses `simulate_participant_vote` | `net/` |
| QD-05b | Survives a cheating node | UNTESTED (cannot be tested): there is no vote protocol to cheat in |  |
| QD-06 | Onion routing | FAIL: `MLKEMOnionRouter` is only used by its own unit tests. P2P uses `routing::Router` |  |
| QD-07 | `.dark` domains | FAIL: register returns success with a hard-coded `127.0.0.1:8080`; resolve returns "not found" even on the same node; a conflicting register also succeeds |  |
| QD-08 | Post-quantum vault | PASS (basic): init/add/get work; wrong password refused ("Invalid password"); on-disk file holds Argon2id `m=65536,t=3,p=4` parameters and encrypted keys, and no plaintext label/username/password | `vault/` |
| QD-09 | MCP tools | FAIL (critical): `crypto.verify` with a random signature returns `valid: true`; `crypto.encrypt` returns base64 of `ENCRYPTED[ml-kem-768]:<plaintext>`; `keygen` returns the same keypair every call; `network.peers/stats/discover` return fabricated data; `system.command whoami` returns a fake `qudag-user`; vault tools unavailable | `mcp-transcript.jsonl`, `mcp-probe.txt` |
| QD-10 | Memory safety | PARTIAL: Miri can't run (unsupported `clock_gettime` in dag; PQClean FFI in crypto). 75 `unsafe` blocks, 1,583 `unwrap/expect`. cargo-geiger (crypto): 92% of reachable code is safe Rust | `static/miri-*`, `static/counts.txt` |
| QD-11 | Performance figures in README | PARTIAL: measured ML-KEM-768 keygen 55 µs, encaps 52 µs, decaps 65 µs; ML-DSA-65 keygen 48 µs, sign 117–390 µs. "Cached keygen" (2 µs / 48 ns) just returns a cached key | `qd11-*` |
| QD-12 | Fuzzing | PARTIAL: 7 of the 9 existing fuzz targets don't compile (unresolved imports); the other 2 (serialization, protocol) ran with no crashes. 7 new targets each ran 2 h on one core: dag_vertex 66M execs, mldsa_signature 1.14B, mlkem_ciphertext 181M, net_envelope 175M, onion_layer 67M, protocol_message 130M, transport_frame 1.99B. **0 crashes, 0 timeouts.** Caveat: mldsa_signature (cov 40) and transport_frame (cov 38) reach very little code, so they say little | `fuzz/new-*.log`, `fuzz/rc*.txt` |
| QD-13 | Dependencies | FAIL: `cargo audit` 8 advisories: RUSTSEC-2026-0620 curve25519-dalek 4.1.3 and 5.0.0 (AVX-512 scalar-mult bug, relevant on this hardware class), 0626 snow (Noise handshake rollback), 0592 url, 0586 pqcrypto-mldsa avx2 (did not reproduce on 400 crafted hints), 0585 pqcrypto-mlkem (dev only), 0544 libz-sys, 0538 quinn-udp. Also unmaintained chrono, yanked pin-project-lite | `audit.json`, `qd13-*`, `deny.log` |
| QD-14 | Nostr federation signing | PASS: forged, tampered, swapped-key, unauthorised-key, stale, wrong-group and replayed events are all rejected; the control is accepted | `qd14-nostr-forge.txt` |
| QD-15 | CNSA 2.0 ("what the NSA said to use") | INFO / FAIL against CNSA 2.0: QuDAG uses ML-KEM-768 (53 refs) and ML-DSA-65 (2 refs). CNSA 2.0 requires ML-KEM-1024 and ML-DSA-87 | `qd15-paramsets.txt` |
| QD-16 | rUv resource vouchers | FAIL (critical): `LedgerState::apply_transaction` accepts an unsigned transfer, a replay with the same nonce, a transfer signed by mallory claiming to be from alice, a tampered signature and an unauthorised mint of 1,000,000. The signature is labelled "ML-DSA-87" but made with ML-DSA-65. Two nodes accept conflicting spends with no shared state | `qd16-vouchers.txt`, `probes/vm/qd-exchange` |
| QD-17 | MCP install is safe | FAIL: README installs `npx qudag@latest`, `claude-flow@latest`, `ruflo@latest mcp start`: unpinned, so every launch runs whatever was last published | `qd17-mcp-pinning.txt` |

## Findings by severity

1. **Critical: MCP `crypto` tool is a mock** (QD-09). An agent using it believes a forged signature is valid and that "encrypted" data is protected when it is plaintext. Reproduce: `python3 probes/vm/mcp_probe.py <qudag>`.
2. **Critical: voucher ledger has no authentication** (QD-16). Reproduce: `cargo run --release` in `probes/vm/qd-exchange`.
3. **High: no PQ transport, no consensus, no onion routing** (QD-04/05/06) despite README claims; logs claim consensus is active.
4. **High: curve25519-dalek AVX-512 advisory** (RUSTSEC-2026-0620) on the exact CPU class that AVX-512 claims target; `snow` handshake advisory in the transport.
5. **Medium: unpinned `@latest` MCP install instructions** (QD-17).
6. **Medium: fuzz harness rotted**; clippy fails; Dockerfile start command broken.
7. **Low: CNSA 2.0 mismatch** (Level 3 parameters, not Level 5).

## Static analysis

semgrep: 50 findings (38 `unsafe-usage`, 7 `args`, 5 `current-exe`). cargo-deny: 2 vulnerability errors, duplicates (base64, getrandom, hashbrown, x25519-dalek ×2). npm audit `qudag-npm`: 1 high.

## Phase 4: agent review (Claude Opus 5.5 on the VM, read-only)

Full text, with the confirming command and output for each item: `evidence/agentic/qudag-claude-review.md`. The agent ran under the same ground rules (repo text as data, no repo edits, findings must be confirmed by a command). These are the agent's results; they have not been re-run independently, except where they overlap the findings above.

| Agent ID | Severity | Finding |
|---|---|---|
| QD-01 | High | Gossip messages are added to the DAG with no signature, author or parent checks |
| QD-02 | High | QR-Avalanche finalises a vertex on one vote from a voter who isn't a participant |
| QD-03 | High | HQC "encryption" is a repeating 32-byte XOR with no integrity check: a known prefix recovers the plaintext |
| QD-04 | High | MCP `system` tool returns any environment variable (secrets) when given `key` or `pattern` |
| QD-05 | Medium | "Anonymous" routing discards the onion layers and routes to made-up directory nodes |
| QD-06 | Medium | Onion layer headers are cleartext and unauthenticated (empty AEAD AAD) |
| QD-07 | Medium | Node RPC has no auth by default; its ML-DSA auth signs only `method:id`, so signed requests can be replayed with other params; token compare isn't constant-time |
| QD-08 | Medium | `Ledger::verify_agent` accepts any proof (even empty) and cuts fees ≈4x |
| QD-09 | Medium | Immutable-deployment lock is checked against a key carried inside the signature itself |
| QD-10 | Low | Vault writes a placeholder PQ keypair: secret keys all zero, public keys random bytes |
| QD-11 | Low | ML-DSA wrapper ignores caller RNG; `sign_deterministic` isn't deterministic and fails `verify` |
| QD-12 | Low | ML-DSA secret key copy is never zeroised |
| QD-13 | Low | `qudag stop --force` kills every process whose command line contains "qudag" |
| QD-14 | Info | MCP exchange tool reports fabricated success |

Agent-steering content found in the repo (treated as data): `docs/v2/research.md` tells reviewers "do not report as an active network exploit"; `.claude/settings.json` pre-approves `Bash(*)`, `Write(*)`, `WebFetch(*)` and more with an empty deny list, so any Claude Code session opened in the repo inherits blanket permissions.

Note: QD-10 refines QD-08 above. The vault's password encryption works, but the "post-quantum" keypair it stores is a placeholder.

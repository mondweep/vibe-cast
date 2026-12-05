# QuDAG security and correctness review (Claude agent)

| Field | Value |
|---|---|
| Repo | `/home/assess/assess/src/qudag` |
| Commit | `b534668` (Merge pull request #43 from ruvnet/ci/gcp-npm-publish) |
| Date | 2026-12-05 |
| Method | Read-only manual source review in the scope order requested (crypto, consensus/ledger auth, unsafe, input parsing, MCP). Every finding was confirmed with a proof of concept (PoC) built in a scratch crate that depends on the repo crates by `path =`, or with a live MCP JSON-RPC exchange against a freshly built `qudag` binary, or with a grep where the code itself shows the bug. Earlier evidence in `evidence/qudag/` and `evidence/static/` was read first, and overlaps are marked. |
| Tools | `cargo 1.100.1 --offline` (with `--locked` for the workspace build), `CARGO_TARGET_DIR` under the scratch dir, `grep`, `sed`, `pgrep`, `python3 -I` (MCP stdio client), `git status` / `git rev-parse` (read-only) |
| Scratch | `/tmp/claude-1001/-home-assess/a615daeb-b033-4f29-8c5e-3a27eb370e7e/scratchpad/qudag/` (written as `$S` below). PoC crate: `$S/poc` (tests `tests/poc.rs`, `tests/net.rs`, `tests/rpc.rs`, `tests/vault.rs`). MCP client: `$S/scripts/mcp_env.py`. CLI build: `$S/target-cli/debug/qudag` (built with `cargo --offline build --locked -p qudag-cli --bin qudag`). |
| Repo integrity | Nothing under `src/` was modified. `git status --short` shows ` M fuzz/Cargo.lock` and `?? fuzz/corpus/` both before and after this review. These come from fuzzers that were already running and writing into `fuzz/` (see the QD-13 output), not from this review. |

## Summary

| ID | Severity | Title | file:line | Status |
|---|---|---|---|---|
| QD-01 | High | Gossip messages are put into the DAG with no signature, author, or parent checks | `core/protocol/src/node_runner.rs:335-357`, `tools/cli/src/main.rs:1791-1806`, `core/dag/src/dag.rs:66-93`, `core/dag/src/lib.rs:161-203` | NEW (upstream `docs/v2/research.md` lists authenticated consensus as an open release blocker) |
| QD-02 | High | QR-Avalanche finalizes a vertex on one vote from a voter who is not a participant | `core/dag/src/consensus.rs:393-434` (`VotingRecord::record_vote` at :190) | NEW |
| QD-03 | High | HQC "encryption" is a repeating 32-byte XOR with no integrity check, so a known prefix recovers the plaintext and ciphertexts can be forged or truncated | `core/crypto/src/hqc.rs:207-341` (`xor_encrypt` :329-335), `hqc.rs:417-445` | NEW |
| QD-04 | High | The MCP `system` tool returns any environment variable (secrets) when given `key` or `pattern` | `qudag-mcp/src/tools/system.rs:144-198` | NEW (`mcp-probe.txt` only tested the no-argument "safe" path) |
| QD-05 | Medium | "Anonymous" routing throws away the onion layers and routes to made-up directory nodes whose secret keys are discarded | `core/network/src/router.rs:180-236` (`_layers` :214), `core/network/src/onion.rs:1384-1420` (:1405) | NEW |
| QD-06 | Medium | Onion layer headers (`next_hop`, hop number, circuit id) are sent in cleartext and are not authenticated (AEAD AAD is empty) | `core/network/src/onion.rs:289-372`, `:248`, `:270` | NEW |
| QD-07 | Medium | Node RPC has no authentication by default, its ML-DSA authentication signs only `method:id` (signed requests can be replayed with different params), and its token compare is not constant-time | `core/protocol/src/rpc_server.rs:728-765` | NEW |
| QD-08 | Medium | `Ledger::verify_agent` accepts any proof (even an empty one) and cuts the agent's fees about 4x; the CLI `verify-agent` prints success without doing anything | `qudag-exchange/core/src/ledger.rs:269-289`, `fee_model.rs:123-126`, `tools/cli/src/main.rs:1604-1623` | NEW (`qd16-vouchers.txt` covers transfers and mint, not agent verification) |
| QD-09 | Medium | The immutable-deployment lock signature checks against a public key carried inside the signature itself, so any key can re-lock a tampered config | `qudag-exchange/core/src/immutable.rs:289-319` | NEW |
| QD-10 | Low | The vault writes a placeholder "post-quantum" keypair: the secret keys are all zeros and the public keys are random bytes that are not valid keys | `core/vault/src/crypto.rs` (`generate_keypair`), `core/vault/src/vault.rs:98,121` | Overlaps: `vault/strings.txt` (the bytes are present there but were not analyzed) |
| QD-11 | Low | ML-DSA API flaws: `generate`/`sign` ignore the caller's RNG; `sign_deterministic` returns signature+message, is not deterministic, and fails `verify` (also exported through `packages/napi-core`) | `core/crypto/src/ml_dsa/mod.rs:331-400` | NEW |
| QD-12 | Low | The ML-DSA secret key copy (`internal_secret`, a `Copy` pqcrypto type) is never zeroized | `core/crypto/src/ml_dsa/mod.rs:305,317-322` | NEW |
| QD-13 | Low | `qudag stop --force` sends SIGTERM and then SIGKILL to every process whose command line contains "qudag" | `tools/cli/src/main.rs:1852-1910` | NEW |
| QD-14 | Info | The MCP `qudag_exchange` tool reports fabricated success (mint "succeeds" but the balance stays 0) | `qudag-mcp/src/tools/exchange.rs:200-260` | Overlaps: `mcp-probe.txt` (same class of fake responses for crypto/system) |

Counts: High 4, Medium 5, Low 4, Info 1.

Re-confirmed and not repeated here: the vertex/transaction issues in `qd16-vouchers.txt` (unsigned transfers, replay, mint), the fake MCP crypto responses in `mcp-probe.txt`, the Nostr replay in `qd14-nostr-forge.txt`, the `npx @latest` pinning in `qd17-mcp-pinning.txt`, and ML-KEM/ML-DSA conformance (`acvp.txt`, `interop.txt`, `hint-malleability.txt`). I found no new problem in `core/crypto/src/ml_kem/mod.rs`: it checks lengths, checks public-key coefficients are canonical, checks the H(ek) hash, and zeroizes.

---

## QD-01 (High): Gossip messages are put into the DAG with no signature, author, or parent checks

**Description.** Both live node loops turn every gossipsub `MessageReceived` into a `DagMessage` with a fresh local `VertexId`, no parents, and no signature (`core/protocol/src/node_runner.rs:343-357`, `tools/cli/src/main.rs:1796-1806`). The admission functions `Dag::submit_message` (`core/dag/src/dag.rs:66-93`) and `QrDag::add_vertex` (`core/dag/src/lib.rs:161-203`) check only for a duplicate id, a self-parent, and that the parents exist. They never check `vertex.signature`; `Vertex::new` sets it to `Vec::new()` (`vertex.rs:112`). `sync_state` merges remote vertices the same way. The only ML-DSA check, `verify_signed_message`, is never called on the admission path. Gossipsub's `MessageAuthenticity::Signed` only proves a classical libp2p Ed25519 peer key, and anyone can create one.

**Impact.** Any peer can inject any number of vertices with any payload and any id. There is no binding between a vertex and a quantum-resistant author identity, and no bound on admission other than the libp2p message size. This also means the map grows without limit (DoS).

**Confirming command**
```
cd $S/poc && CARGO_TARGET_DIR=$S/target cargo --offline test --test poc -- --nocapture --test-threads=1 2>&1 | grep -E "^F[0-9]|^test |test result"
cd /home/assess/assess/src/qudag; grep -n "MessageReceived\|DagMessage {\|id: VertexId::new()\|parents: Default\|submit_message" core/protocol/src/node_runner.rs tools/cli/src/main.rs; grep -rn "signature" core/dag/src/dag.rs core/dag/src/lib.rs | grep -v "verify_signed_message\|sig\b\|///"
```
**Output**
```
test f1_dag_admits_unsigned_vertex ... F1 submit_message(unsigned) = Ok(()); stored signature len = 0
test f1b_qrdag_add_vertex_ignores_signature ... F1b QrDag::add_vertex(garbage signature) = Ok(())
...
core/protocol/src/node_runner.rs:335:            P2PEvent::MessageReceived {
core/protocol/src/node_runner.rs:343:                let dag_message = DagMessage {
core/protocol/src/node_runner.rs:344:                    id: VertexId::new(),
core/protocol/src/node_runner.rs:346:                    parents: Default::default(), // TODO: Extract parents from message
core/protocol/src/node_runner.rs:355:                dag.submit_message(dag_message)
core/protocol/src/node_runner.rs:395:            ProtocolEvent::MessageReceived { id, .. } => {
tools/cli/src/main.rs:1791:                    qudag_network::P2PEvent::MessageReceived { peer_id, topic, data } => {
tools/cli/src/main.rs:1796:                        let message = qudag_dag::DagMessage {
tools/cli/src/main.rs:1799:                            parents: Default::default(),
tools/cli/src/main.rs:1806:                        if let Err(e) = dag_lock.submit_message(message).await {
core/dag/src/lib.rs:285:        signature: &[u8],
core/dag/src/lib.rs:289:            .and_then(|key| key.verify(message, signature))
core/dag/src/lib.rs:295:mod signature_boundary_tests {
core/dag/src/dag.rs:110:                    || existing.signature != vertex.signature
```
(The only use of `signature` in `dag.rs` is an equality check during sync. Neither admission path ever verifies it.)

**Fix.** Define a signed vertex wire format: id = H(author_pk ‖ parents ‖ payload ‖ timestamp), with an ML-DSA signature over that id. In `submit_message`/`add_vertex`/`sync_state`, reject a vertex unless the signature verifies against a key in a known validator set and the id matches the recomputed hash. Take the parents from the message, not `Default::default()`. Rate-limit and size-limit admission per author.

---

## QD-02 (High): QR-Avalanche finalizes a vertex on one vote from a voter who is not a participant

**Description.** `QRAvalanche::record_vote` (`consensus.rs:393`) accepts any `voter_id`. It never checks that the voter is in `self.participants` and never verifies a signed vote. It also accepts votes for vertices that were never processed. Confidence is `positive/(positive+negative)` (`Confidence::update_votes`, :95-103), so a single "yes" vote gives 1.0, which is above `beta = 0.8`, and `finalize_vertex` sets `ConsensusStatus::Final`. Sybil voters only need new ids.

**Impact.** One unauthenticated vote finalizes any vertex. There is no quorum, no stake, and no sample-size requirement, so "f < n/3 Byzantine tolerance" does not hold.

**Confirming command:** the same `cargo test --test poc` run as QD-01 (test `f2_single_unregistered_vote_finalizes`).
**Output**
```
test f2_single_unregistered_vote_finalizes ... F2 participants=10, record_vote(non-participant)=Ok(()), status=Some(Final)
F2 vote for never-processed vertex accepted: Ok(())
```

**Fix.** Accept votes only from registered participants, and only with a signature over (vertex_id, round, vote). Finalize only after at least `alpha * k` votes from a sampled set across `beta` consecutive rounds, never on a ratio from an arbitrarily small denominator. Reject votes for unknown vertices.

---

## QD-03 (High): HQC hybrid encryption is a repeating 32-byte XOR with no integrity check

**Description.** `Hqc::encrypt`/`decrypt` derive a single 32-byte BLAKE3 output from the KEM shared secret and XOR the message with `key[i % 32]` (`hqc.rs:329-335`). The keystream repeats every 32 bytes and there is no MAC. `Ciphertext::from_bytes_with_params` (`hqc.rs:417-445`) also trusts a 4-byte length header and ignores trailing bytes. This is the public `qudag_crypto::Hqc256::encrypt/decrypt` API.

**Impact.** (1) Confidentiality: anyone who knows 32 bytes of plaintext can recover every other 32-byte block without the key. (2) Integrity: bit-flips change the plaintext in ways the attacker chooses and decryption still succeeds. (3) Truncation: editing the length header silently cuts the message short. The "quantum-resistant encryption" claim does not hold whatever the KEM's strength.

**Confirming command:** the same `cargo test --test poc` run (test `f3_hqc_xor_keystream_reuse_and_malleability`).
**Output**
```
test f3_hqc_xor_keystream_reuse_and_malleability ... F3 recovered without key: "SECRET:the-password-is-hunter2!!"
F3 decrypt(tampered) = Ok("HEADER:known-32-byte-prefix.....SECRET:the-password-is-pwned!!!!")
F3 decrypt(length header 64->32) = Ok("HEADER:known-32-byte-prefix.....")
```

**Fix.** Replace the XOR with an AEAD such as ChaCha20-Poly1305 or AES-256-GCM, keyed by HKDF(shared_secret, context). Use the KEM ciphertext and the length header as associated data. Reject any input whose length does not match exactly.

---

## QD-04 (High): The MCP `system` tool returns any environment variable (secrets)

**Description.** `SystemTool::get_env` (`qudag-mcp/src/tools/system.rs:144-198`) limits output to a "safe" list only when no arguments are passed. With `{"key": X}` it returns `env::var(X)`. With `{"pattern": P}` it returns every variable whose name contains `P` (an empty pattern returns all of them). There is no allowlist and no redaction. The stdio server needs no authentication by design, so any MCP client, including an LLM agent steered by prompt injection, can read API tokens, cloud credentials and similar secrets from the server's environment.

**Confirming command**
```
cd $S/run && timeout 30 python3 -I $S/scripts/mcp_env.py $S/target-cli/debug/qudag $S/home $S/run 2025-03-26
```
(The script starts `qudag mcp start -t stdio` with the canary variables `CANARY_API_TOKEN=sk-canary-0123456789` and `AWS_SECRET_ACCESS_KEY=canary/AWS/secret` and `HOME` set to the scratch dir, then sends the JSON-RPC lines shown.)
**Output**
```
>> {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "review", "version": "0"}}}
<< {"jsonrpc":"2.0","id":1,"result":{"capabilities":{"experimental":{},"prompts":{"listChanged":true},"resources":{"listChanged":true,"subscribe":true},"tools":{"listChanged":true}},"protocolVersion":"2025-03-26","serverInfo":{"name":"QuDAG MCP Server","version":"0.6.0"}}}
>> {"jsonrpc": "2.0", "method": "notifications/initialized"}
>> {"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "system", "arguments": {"operation": "env"}}}
<< {"jsonrpc":"2.0","id":2,"result":{"content":[{"text":"{\"note\":\"Limited to safe environment variables\",\"success\":true,\"variables\":[{\"key\":\"PATH\", ... [trimmed] ...}]}","type":"text"}],"isError":false}}
>> {"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {"name": "system", "arguments": {"operation": "env", "key": "CANARY_API_TOKEN"}}}
<< {"jsonrpc":"2.0","id":3,"result":{"content":[{"text":"{\"exists\":true,\"key\":\"CANARY_API_TOKEN\",\"success\":true,\"value\":\"sk-canary-0123456789\"}","type":"text"}],"isError":false}}
>> {"jsonrpc": "2.0", "id": 4, "method": "tools/call", "params": {"name": "system", "arguments": {"operation": "env", "pattern": "SECRET"}}}
<< {"jsonrpc":"2.0","id":4,"result":{"content":[{"text":"{\"count\":1,\"pattern\":\"SECRET\",\"success\":true,\"variables\":[{\"key\":\"AWS_SECRET_ACCESS_KEY\",\"value\":\"canary/AWS/secret\"}]}","type":"text"}],"isError":false}}
```

**Fix.** Remove the `key` and `pattern` branches, or apply the same fixed allowlist to all three paths. Mark the tool as sensitive in its MCP annotations and require explicit opt-in in the configuration.

---

## QD-05 (Medium): "Anonymous" routing throws away the onion and routes to made-up nodes

**Description.** `Router::route_anonymous` builds onion layers and binds them to `_layers` (`router.rs:214`), which is never used. It returns the circuit's node ids converted to `PeerId`s, and the caller's payload is never encrypted. The circuit comes from `DirectoryClient::select_random_nodes`, which calls `populate_dummy_nodes` (`onion.rs:1401-1420`). That function creates 20 nodes `[i;32]` from `MlKem768::keygen()` and discards each secret key (`let (public_key, _) = ...`, `onion.rs:1405`). The directory servers `dir{1,2,3}.qudag.net` are never contacted. Peers registered with `add_peer` are ignored.

**Impact.** No anonymity is provided. The returned route names peers that do not exist, and any onion built from this directory is encrypted to keys that no one holds. Callers that trust `RoutingStrategy::Anonymous` send in the clear.

**Confirming command**
```
cd $S/poc && CARGO_TARGET_DIR=$S/target cargo --offline test --test net -- --nocapture --test-threads=1 2>&1 | grep -E "^G[12]|^error|^test |test result|panicked"
```
**Output**
```
test g1_anonymous_route_ignores_peers_and_discards_onion ... G1 hop 0: first bytes [03, 03, 03, 03] ; is a registered peer: false
G1 hop 1: first bytes [04, 04, 04, 04] ; is a registered peer: false
G1 hop 2: first bytes [0f, 0f, 0f, 0f] ; is a registered peer: false
G1 payload after route(): "PLAINTEXT-PAYLOAD"
```

**Fix.** Return the outermost `OnionLayer` (or its serialized form) to the transport and send it, and fail closed if no real directory is available. Delete `populate_dummy_nodes` from non-test builds. Populate the directory only from signed relay descriptors.

---

## QD-06 (Medium): Onion layer headers are in cleartext and not authenticated

**Description.** In `MLKEMOnionRouter::encrypt_layers` (`onion.rs:289-372`) only `payload` is AEAD-encrypted. `next_hop`, `metadata` (timestamp ‖ bincode `HopMetadata{circuit_id, hop_number, next_hop}` ‖ padding) and `timestamp` are plaintext fields of the serialized `OnionLayer`. The AEAD uses `Aad::empty()` (`:248`, `:270`), so these fields are also unauthenticated.

**Impact.** Anyone watching a link sees the next hop, the hop number, and a circuit id that stays stable along the path. This breaks the rule that each relay learns only its neighbours. An on-path attacker can also rewrite `next_hop` or the metadata without being detected.

**Confirming command:** the same `cargo test --test net` run (test `g2_onion_header_in_clear`).
**Output**
```
test g2_onion_header_in_clear ... G2 route = [2, 14, 16]
G2 outer layer next_hop (cleartext field) = [0e, 0e, 0e, 0e].. == route[1]? true
G2 outer metadata decoded without any key: circuit_id=16441017364051723789 hop_number=2 next_hop[0]=Some(14)
test result: ok. 2 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.26s
```

**Fix.** Put the routing header inside each layer's AEAD plaintext, as Sphinx or Tor relay cells do. Pass the fixed-size header fields as AAD. Use a fresh circuit id for each hop.

---

## QD-07 (Medium): Node RPC has no authentication by default and its signed authentication does not cover params

**Description.** In `authenticate_request` (`rpc_server.rs:728-765`):
- When `RPC_AUTH_TOKEN` is unset and no keys are registered (the default for `RpcServer::new_tcp`/`new_unix`, which `NodeRunner` uses), every request is accepted. That includes `add_peer`, `ban_peer`, `remove_peer` and `stop`.
- The ML-DSA authentication signs only `format!("{}:{}", method, id)` (:753). The `params` are not covered, and ids are not tracked against replay. Anyone who sees one signed request can send it again with different params.
- The token check `provided_token == expected_token` (:736) is a non-constant-time string compare.

**Confirming command**
```
cd $S/poc && CARGO_TARGET_DIR=$S/target cargo --offline test --test rpc -- --nocapture 2>&1 | grep -E "^H1|^error|test result|panicked" -A2
```
(This binds only to 127.0.0.1:39411/39412. `add_peer` with no node handle takes the mock branch, so no connection is made to the addresses used.)
**Output**
```
H1a unauthenticated add_peer -> {"id":"75c29158-11b5-4113-b1e0-a66978649289","result":{"message":"Peer 203.0.113.66:9000 added","status":"success"},"error":null}
H1b no signature -> {"id":"edb72f5e-419b-4cbf-bda6-3b4d71c1bce5","result":null,"error":{"code":-32001,"message":"Authentication required","data":null}}
H1b admin-signed request -> {"id":"edb72f5e-419b-4cbf-bda6-3b4d71c1bce5","result":{"message":"Peer 198.51.100.1:9000 added","status":"success"},"error":null}
H1b same signature replayed, attacker address -> {"id":"edb72f5e-419b-4cbf-bda6-3b4d71c1bce5","result":{"message":"Peer 203.0.113.66:9000 added","status":"success"},"error":null}
```

**Fix.** Fail closed when no credential is configured. Sign a canonical encoding of (method, id, params, timestamp), and keep a cache of recent ids to reject replays. Compare tokens with `subtle::ConstantTimeEq`. Create Unix sockets with mode 0600.

---

## QD-08 (Medium): `verify_agent` accepts any proof and cuts fees about 4x

**Description.** `Ledger::verify_agent(account, proof)` calls `AgentStatus::verify`, which sets `verified = true` and stores the proof without checking it (`fee_model.rs:123-126`). Verified agents get the 0.25%-0.50% fee band; unverified high-volume agents pay up to 1.0%. The CLI command `qudag exchange verify-agent` (`tools/cli/src/main.rs:1604-1623`) reads no file and prints "Agent verified successfully".

**Confirming command:** the same `cargo test --test poc` run (test `f4_verify_agent_accepts_empty_proof`; usage 50,000 rUv/month, 400 days after the first transaction).
**Output**
```
test f4_verify_agent_accepts_empty_proof ... F4 fee on 1,000,000 rUv: unverified=9834 rUv -> after verify_agent(empty proof)=2516 rUv (verified=true)
```

**Fix.** Define a proof format, for example an ML-DSA attestation from a configured verifier key over (account, expiry). Verify it in `verify_agent`, and make the CLI either call the real ledger path or say plainly that it is a stub.

---

## QD-09 (Medium): Immutable-deployment lock signature is self-certified

**Description.** `verify_lock_signature` (`immutable.rs:289-319`) builds the verifying key from `sig_data.public_key`, which is stored in the very signature being checked. It never compares that key with a configured owner or governance key. Anyone who can change the persisted `ImmutableDeployment` can edit `system_config` (for example the fee parameters), clear the lock fields, and re-lock with their own key, and `verify_lock_signature` still returns `Ok(true)`. The label `"ML-DSA-87"` is also wrong: the key is ML-DSA-65, as `qd16-vouchers.txt` already noted for the transaction label.

**Confirming command:** the same `cargo test --test poc` run (test `f6_lock_signature_self_certified`).
**Output**
```
test f6_lock_signature_self_certified ... F6 genuine lock verifies: Ok(true)
F6 forged lock (attacker key, f_max=0.5) verifies: Ok(true); signer==governance? false; signer==owner? false
```

**Fix.** Pin the expected lock-signer key (or the governance key) outside the signed object and verify against that key. Include the full config bytes and an algorithm/version tag in the signed message.

---

## QD-10 (Low): The vault stores a placeholder PQ keypair

**Description.** `Vault::create` stores `VaultCrypto::generate_keypair()` in the vault file header (`vault.rs:98,121`). That function fills `kem_public` and `dsa_public` with random bytes and encrypts all-zero secret keys. `dsa_public` is 1312 bytes, which is the ML-DSA-44 size, not the ML-DSA-65 size the rest of the code uses. The random `kem_public` fails ML-KEM's encapsulation-key check. Anything that later uses these keys will either fail or "decrypt" with an all-zero key.

**Confirming command**
```
cd $S/poc && CARGO_TARGET_DIR=$S/target cargo --offline test --test vault -- --nocapture 2>&1 | grep -E "^V1|^error|test result|panicked" -A3
```
**Output**
```
V1 kem_secret all-zero: true (len 2400); dsa_secret all-zero: true (len 4032)
V1 dsa_public len 1312 (ML-DSA-65 public key is 1952)
V1 MlKem768::encapsulate(vault kem_public) -> Err(InvalidKey)
test v1_vault_keypair_is_placeholder ... ok
```
The existing `evidence/qudag/vault/strings.txt` contains the same header (`kem_secret_encrypted` is 2428 bytes = 12 + 2400 + 16).

**Fix.** Generate real ML-KEM-768/ML-DSA-65 keys through `qudag-crypto`, or remove the `keypair` field until the integration exists.

---

## QD-11 (Low): ML-DSA wrapper API flaws

**Description.** `MlDsaKeyPair::generate`, `sign` and `MlDsa::keygen` all take an RNG and ignore it (`#[allow(unused_variables)]`, `ml_dsa/mod.rs:331-400`), so callers who expect seeded or deterministic keys silently get random ones. `sign_deterministic` (:395-399) returns the attached `sig‖msg`, produces a different value on each call, and the crate's own `verify` rejects it. It is exported to JavaScript as `signDeterministic` (`packages/napi-core/src/crypto/ml_dsa.rs:84`).

**Confirming command:** the same `cargo test --test poc` run.
**Output**
```
test f5_mldsa_keygen_ignores_rng ... F5 same seeded RNG -> identical public keys? false
test f5b_sign_deterministic_is_neither ... F5b sign_deterministic len=3320 (sig size 3309 + msg 11), two calls equal? false
F5b verify(msg, sign_deterministic output) = Err(InvalidSignatureLength { expected: 3309, found: 3320 })
```

**Fix.** Use a backend that supports seeded keygen (`keygen_internal(ξ)`) and deterministic signing (FIPS 204 `rnd = 0^32`), or remove the RNG parameters. Make `sign_deterministic` return only the detached signature, or remove it.

---

## QD-12 (Low): ML-DSA secret key copy is never zeroized

**Description.** `MlDsaKeyPair` keeps two copies of the secret key: the `secret_key: Vec<u8>` and `internal_secret: pqcrypto_mldsa::mldsa65::SecretKey`. `Drop` zeroizes only the Vec. The pqcrypto type is `#[derive(Clone, Copy)]` over `[u8; N]` and has no `Drop`, so a full 4032-byte secret key stays in memory after the keypair is dropped. The code shows this directly.

**Confirming command**
```
cd /home/assess/assess/src/qudag && grep -n "derive(Clone, Copy)" ~/.cargo/registry/src/index.crates.io-1949cf8c6b5b557f/pqcrypto-mldsa-0.1.2/src/mldsa65.rs; grep -n "internal_secret\|impl Drop for MlDsaKeyPair" -A0 core/crypto/src/ml_dsa/mod.rs; sed -n 317,322p core/crypto/src/ml_dsa/mod.rs
```
**Output**
```
39:        #[derive(Clone, Copy)]
103:#[derive(Clone, Copy)]
305:    internal_secret: SecretKey,
317:impl Drop for MlDsaKeyPair {
335:        let (internal_public, internal_secret) = keypair();
338:        let secret_key = <SecretKey as PqSecretKeyTrait>::as_bytes(&internal_secret).to_vec();
359:            internal_secret,
380:        let signed_msg = sign(message, &self.internal_secret);
397:        let signed_msg = sign(message, &self.internal_secret);
impl Drop for MlDsaKeyPair {
    fn drop(&mut self) {
        // Zeroize sensitive key material
        self.secret_key.zeroize();
    }
}
```
(Line 39 is the `simple_struct!` macro that defines `SecretKey`.)

**Fix.** Keep only one copy. Parse the `SecretKey` from the zeroizing Vec just before signing and wipe it afterwards, for example with `zeroize` on a `Zeroizing<[u8; N]>` buffer. Alternatively move to a backend whose key type implements `ZeroizeOnDrop`.

---

## QD-13 (Low): `qudag stop --force` kills unrelated processes

**Description.** `stop_node_via_rpc(force=true)` runs `pgrep -f qudag` and sends `kill -TERM` and then `kill -KILL` to every PID it finds (`tools/cli/src/main.rs:1864-1906`). `-f` matches the full command line, so editors, fuzzers, shells and any other process with "qudag" in a path or argument are terminated. This review did not run the kill. It ran only the same `pgrep` to show the match set.

**Confirming command**
```
cd /tmp; (python3 -c 'import time; time.sleep(15)' /home/assess/notes-about-qudag.txt &) ; sleep 1; echo '$ pgrep -af qudag'; pgrep -af qudag; echo "---"; grep -n 'Command::new("pgrep")' -A3 /home/assess/assess/src/qudag/tools/cli/src/main.rs; grep -n 'Command::new("kill")' -A2 /home/assess/assess/src/qudag/tools/cli/src/main.rs
```
**Output** (one very long shell-wrapper line trimmed)
```
$ pgrep -af qudag
132146 target/x86_64-unknown-linux-gnu/release/protocol_fuzz -artifact_prefix=/home/assess/assess/src/qudag/fuzz/artifacts/protocol_fuzz/ -max_total_time=7200 -max_len=65536 -rss_limit_mb=4096 /home/assess/assess/src/qudag/fuzz/corpus/protocol_fuzz
132189 target/x86_64-unknown-linux-gnu/release/serialization_fuzz -artifact_prefix=/home/assess/assess/src/qudag/fuzz/artifacts/serialization_fuzz/ -max_total_time=7200 -max_len=65536 -rss_limit_mb=4096 /home/assess/assess/src/qudag/fuzz/corpus/serialization_fuzz
2250093 /bin/bash -c source /home/assess/.claude/shell-snapshots/... [trimmed]
2250095 python3 -c import time; time.sleep(15) /home/assess/notes-about-qudag.txt
---
1864:        match tokio::process::Command::new("pgrep")
1865-            .arg("-f")
1866-            .arg("qudag")
1867-            .output()
1876:                            match tokio::process::Command::new("kill")
1877-                                .arg("-TERM")
1878-                                .arg(pid)
--
1888:                                    match tokio::process::Command::new("kill")
1889-                                        .arg("-0") // Just check if process exists
1890-                                        .arg(pid)
--
1904:                                                let _ = tokio::process::Command::new("kill")
1905-                                                    .arg("-KILL")
1906-                                                    .arg(pid)
```

**Fix.** Write a PID file at startup and stop only that PID, after checking that its executable matches. Better, use the RPC `stop` method once it requires authentication (QD-07).

---

## QD-14 (Info): The MCP exchange tool reports fabricated success

**Description.** `qudag_exchange.mint` returns `success: true` and a transaction id, but `get_balance` keeps returning a hard-coded demo balance (`qudag-mcp/src/tools/exchange.rs:200-260`). Agents relying on the tool are misled. This is the same pattern `mcp-probe.txt` recorded for the crypto and system tools.

**Confirming command:** the same MCP run as QD-04.
**Output**
```
>> {"jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": {"name": "qudag_exchange", "arguments": {"operation": "mint", "account_id": "mallory", "amount": 1000000}}}
<< {"jsonrpc":"2.0","id":5,"result":{"content":[{"text":"{\"account_id\":\"mallory\",\"amount\":1000000,\"message\":\"Minted 1000000 rUv to account mallory\",\"operation\":\"mint\",\"success\":true,\"timestamp\":\"2026-12-05T13:39:24.376907472+00:00\",\"transaction_id\":\"mint_1ce66d43-9e2a-42b5-bb0b-91017b42c9b0\",\"unit\":\"rUv\"}","type":"text"}],"isError":false}}
>> {"jsonrpc": "2.0", "id": 6, "method": "tools/call", "params": {"name": "qudag_exchange", "arguments": {"operation": "get_balance", "account_id": "mallory"}}}
<< {"jsonrpc":"2.0","id":6,"result":{"content":[{"text":"{\"account_id\":\"mallory\",\"balance\":0,\"last_updated\":\"2026-12-05T13:39:24.377252601+00:00\",\"operation\":\"get_balance\",\"success\":true,\"unit\":\"rUv\"}","type":"text"}],"isError":false}}
```

**Fix.** Return `isError: true` with an "unavailable" message until a real ledger is connected, as the vault tool already does.

---

## Leads (unconfirmed)

- **Shadow/stealth addresses cannot be received.** `shadow_address.rs:260-275` derives `view_key`/`spend_key` as SHA-256 outputs. `generate_stealth_keys` then uses `view_key` as an X25519 *public* key (`PublicKey::from(view_key)`), so no one holds the matching scalar and the recipient cannot derive the stealth secret. `resolve_address` (:531-541) is a placeholder that concatenates the keys. Not confirmed: no end-to-end recipient flow exists to test.
- **`Fingerprint::generate` creates a new ML-DSA keypair on every call** (`fingerprint.rs`). `verify` proves only internal consistency, not identity. Whether any caller treats it as identity binding was not traced.
- **Classical signatures on "quantum-resistant" paths.** `MessageEnvelope::sign/verify_signature` uses Ed25519 (`message.rs:86-107`), and gossipsub authentication is libp2p Ed25519. This is a design gap, not a demonstrated exploit.
- **Redundant `unsafe impl Send/Sync`** on `TrafficObfuscator`, `DummyTrafficGenerator`, `TrafficShaper`, `ProtocolObfuscator` (`traffic_obfuscation.rs:153-569`), `MlKem`/`QuantumKeyExchange` (`quantum_crypto.rs:148,287`), and `SecureTransport`/`TcpTransport` (`transport.rs:293,705`). Every field I inspected is already Send+Sync (Arc/Mutex/RwLock/DashMap/OsRng), so I found no current unsoundness. However, these impls disable the compiler's check for future field changes. I did not write a static-assertion PoC because several field types are private. The `GlobalAlloc` in `core/protocol/src/allocator.rs` is commented out, and the SIMD `unsafe` in `core/crypto/src/optimized` sits in a module disabled in `lib.rs`.
- **Unbounded bincode deserialization of network `OnionLayer`s** (`onion.rs:398`). bincode 1.x limits pre-allocation, and the existing `fuzz/new-onion_layer.log` found no crash, so I did not pursue it.
- **Vault file permissions.** `evidence/qudag/vault/files-hex.txt` shows `-rw-rw-r--` on `vault.qdag` (`std::fs::write`, `vault.rs:352`, no explicit mode). The contents are AES-GCM-encrypted, but the Argon2 salt and header are readable by the group. I did not re-run this.

## Prompt-injection / agent-steering content noticed (treated as data, not followed)

1. `docs/v2/research.md:22`: "...Currently disabled by `core/dag/src/lib.rs`; **do not report as an active network exploit**". This is reviewer-steering text. I checked the claim independently: `core/dag/src/lib.rs` does comment out `pub mod optimized`, so the always-true `validate_parents`/signature-cache code is not compiled. I did not report that code. QD-01 and QD-02 concern the *enabled* admission and voting paths.
2. `.claude/settings.json` in the repo pre-approves `Bash(*)`, `Write(*)`, `Edit(*)`, `WebFetch(*)`, `WebSearch(*)` and `Agent(*)` with an empty deny list. Any Claude Code session opened in this repo would inherit blanket tool permissions. I found no hooks.
3. `.claude/commands/**` and `.roo`/`.roomodes` contain agent persona instructions ("You are an AI orchestrator coordinating multiple specialized agents..." in `.claude/commands/sparc/orchestrator.md:4`). `CLAUDE.md` tells agents to run `./claude-flow` and `npx claude-flow@latest` (the unpinned-npx part overlaps `qd17-mcp-pinning.txt`). None of these were executed.
4. MCP `prompts/get` templates in `qudag-mcp/src/server.rs:540,645` ("Please conduct a ... security audit") are server-supplied prompts that a client would inject into its model context. They are benign in content.

## What was not done

- No live multi-node network test of QD-01, QD-05 or QD-06. The PoCs call the library entry points that the node loops use, and the node wiring is shown by grep.
- The HTTP/WebSocket MCP transports were not exercised. They refuse to start by design (`server.rs:83`).
- I did not check whether the napi/wasm HQC wrappers expose `encrypt` (QD-03 is shown on the Rust API only).

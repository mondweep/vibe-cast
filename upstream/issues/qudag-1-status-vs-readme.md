title: Suggestion: a feature status table so the README matches the current code
---
Thanks for QuDAG. The post-quantum primitives are solid: ML-KEM-768 and ML-DSA-65 pass NIST ACVP vectors and interoperate with kyber-py and dilithium-py, and the vault's Argon2id encryption works as described.

While testing commit `b534668` on a 5-node Docker cluster, we found several README features that aren't wired up yet. A status table (done, in progress, planned) would help users and contributors a lot.

| README feature | What we observed |
|---|---|
| Quantum-resistant transport | On the wire, the handshake is libp2p Noise (X25519). We saw no ML-KEM in the transport |
| QUIC | `enable_quic` is defined but never read (default false) |
| DAG consensus (QR-Avalanche) | Nodes connect but subscribe to no gossip topics (`NoPeersSubscribedToTopic` on every publish). The DAG stays at 0 vertices under loss, delay and partition. The log still prints "DAG consensus: Active", and `consensus.rs` uses `simulate_participant_vote` |
| Onion routing | `MLKEMOnionRouter` is only used by its unit tests. P2P traffic goes through `routing::Router` |
| `.dark` domains | `register` returns a hard-coded `127.0.0.1:8080`. `resolve` returns not found, even on the same node |
| Docker | `CMD qudag start --config` exits with code 2 |
| Performance table | Measured ML-KEM-768 keygen ≈55 µs and ML-DSA-65 sign 117–390 µs. The "cached keygen" figures time a cached key |

Small thing: the README describes the parameters as what CNSA 2.0 recommends, but CNSA 2.0 specifies ML-KEM-1024 and ML-DSA-87, not the -768/-65 sets used here.

Evidence and scripts: `reports/qudag.md` and `evidence/qudag/net/`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

title: Unauthenticated inputs accepted by voucher ledger, DAG gossip and consensus
severity: high
---
Hi, and thanks for QuDAG. Reporting these privately first because they affect integrity if the network is deployed. All were found at commit `b534668`. The first was reproduced with a probe; the rest came from a read-only code review and were each confirmed with a command (details in the evidence link).

1. **Voucher ledger accepts unauthenticated transactions.** `LedgerState::apply_transaction` accepts:
   - an unsigned transfer
   - a replay with the same nonce
   - a transfer signed by one key but claiming to come from another account
   - a tampered signature
   - an unauthorised mint of 1,000,000

   The signature is labelled ML-DSA-87 but is produced with ML-DSA-65.

   Reproduce: `cargo run --release` in `probes/vm/qd-exchange`.
2. **Gossip messages are inserted into the DAG without checks.** There's no signature, author or parent validation.
3. **QR-Avalanche finalises a vertex on a single vote**, including a vote from a node that isn't a participant.
4. **HQC "encryption" is a repeating 32-byte XOR with no integrity check.** A known plaintext prefix recovers the rest.
5. **Node RPC auth can be replayed.** The ML-DSA auth signs only `method:id`, so a signed request can be replayed with different parameters. The token comparison also isn't constant-time.
6. **`Ledger::verify_agent` accepts any proof, even an empty one.** It also reduces fees.

**Suggested direction:**
- Verify signatures, sender and nonce in `apply_transaction`, and authenticate gossip before insertion.
- Require a quorum of known participants before finalising.
- Replace the XOR with ML-KEM plus an AEAD (or mark HQC as experimental).
- Sign the full RPC request, including params and a nonce or timestamp.

Evidence: `evidence/qudag/qd16-vouchers.txt` and `evidence/agentic/qudag-claude-review.md` (items QD-01, 02, 03, 07, 08).

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

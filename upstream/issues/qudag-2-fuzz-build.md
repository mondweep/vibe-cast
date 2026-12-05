title: Fuzz targets don't compile; offer of 7 new fuzz targets
---
Hi! Some build and test housekeeping from a run at `b534668` (Rust stable and nightly, Ubuntu 24.04):

- **Fuzzing:** 7 of the 9 targets in `fuzz/` fail to compile because of unresolved imports. The two that build (serialization, protocol) ran clean.
- **clippy:** fails with rc=101. There are 7 always-true or always-false comparisons, and 3 `qudag-network` test targets don't compile.
- **cargo test:** passes.

The good news: we wrote 7 new fuzz targets and ran each for 2 hours, about 3.7 billion executions in total, with **0 crashes and 0 timeouts**. The targets are dag_vertex, mldsa_signature, mlkem_ciphertext, net_envelope, onion_layer, protocol_message and transport_frame. They're in `probes/vm/qd-fuzz` on the evidence branch.

Would you like a PR that fixes the existing targets and adds these? Two of them (mldsa_signature, transport_frame) reach little code and could use better seeds.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

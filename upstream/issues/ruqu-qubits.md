title: Docs: state-vector limit is 32 qubits (25 in npm); 100 qubits is MPS with large truncation error
---
Thanks for ruQu. The state-vector simulator is accurate: on random depth-12 circuits it matched Qiskit Aer to 5.7e-18 at 20 qubits and 1.9e-19 at 30 qubits, and the bit order matches.

On the "100 qubits" wording, here's what we observed at `1c02903`:
- **State vector:** `QuantumState::new(33)` returns `QubitLimitExceeded { requested: 33, maximum: 32 }`. The npm/WASM build stops at 25.
- **MPS at 100 qubits:** it runs (depth 20 in 34 s at bond dimension 256). But the reported truncation error is 64, 118 and 913 at depths 8, 12 and 20, so the state isn't faithfully represented at useful depth.

**Suggestions:**
- State the exact limits in the README: 32 qubits in Rust, 25 in WASM.
- Show the MPS truncation error next to results, or warn above a threshold.

For reference, 30 qubits took 1,910 s and 16.9 GB in ruQu vs 167 s in Aer. Scripts: `probes/vm/ruqu-probe` and `ruqu_compare.py`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

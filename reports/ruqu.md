# ruQu: verification report (VM run, 5 Dec 2026)

Repo `ruvnet/ruqu` at `1c02903`; npm `@ruvector/ruqu` 0.4.0. Reference: Qiskit Aer. Probe: `probes/vm/ruqu-probe`, `probes/vm/ruqu_compare.py`.

## Verdict

**The state-vector simulator is correct** (matches Aer to ~1e-19 at 20 and 30 qubits) but **capped at 32 qubits** in Rust and 25 in npm/WASM. "100-qubit simulation" is only possible with the MPS backend, whose truncation error at useful depth makes the result meaningless.

## Claim register

| ID | Claim | Verdict | Evidence |
|---|---|---|---|
| RQ-01 | Correct simulation | PASS: random 20-qubit depth-12 circuit (374 gates): max amplitude diff vs Aer 5.7e-18. 30-qubit depth-12 (564 gates): 1.9e-19. Bit order matches Aer (reversed order gives 6e-3 / 3e-4, as a negative control) | `compare-20q.txt`, `compare-30q.txt` |
| RQ-01b | Performance | INFO: 30 qubits took 1,910 s and 16.9 GB RSS in ruQu vs 167 s in Aer (≈11x slower) | `compare-30q.txt` |
| RQ-02 | "100 qubits" | FAIL as an exact claim: `QuantumState::new(n)` errors above 32 (`QubitLimitExceeded {requested: 33, maximum: 32}`); npm/WASM stops at 25. MPS at 100 qubits runs (depth 8 in <1 s, depth 20 in 34 s at bond dimension 256), but reported truncation error grows to 64, 118 and 913 at depths 8, 12 and 20, i.e. the state is not faithfully represented | `limits.txt`, `mps-100q.txt`, `npm-26q.txt` |

Static analysis: semgrep 14 findings (7 `unsafe-usage`, 7 `args`).

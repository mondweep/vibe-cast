"""Compare ruqu-core state-vector amplitudes with Qiskit Aer on the same random circuit.
Usage: ruqu_compare.py <probe bin> <n> <seed> <depth> <workdir>"""
import sys, subprocess, numpy as np, time, os
B, n, seed, depth, W = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4], sys.argv[5]
rng = np.random.default_rng(5); idx = sorted(set(rng.integers(0, 2**n, 20000).tolist()))
open(f"{W}/idx.txt", "w").write("\n".join(map(str, idx)))
out = subprocess.run([B, "sv", str(n), seed, depth, f"{W}/c{n}.txt", f"{W}/idx.txt"], capture_output=True, text=True); print(out.stdout.strip(), out.stderr[-500:])
if "ERROR" in out.stdout: sys.exit()
from qiskit import QuantumCircuit; from qiskit_aer import AerSimulator
qc = QuantumCircuit(n)
for l in open(f"{W}/c{n}.txt"):
    p = l.split()
    if p[0] == "h": qc.h(int(p[1]))
    elif p[0] in ("rx", "ry", "rz"): getattr(qc, p[0])(float(p[2]), int(p[1]))
    elif p[0] == "cx": qc.cx(int(p[1]), int(p[2]))
    else: raise SystemExit("unknown gate " + l)
qc.save_statevector()
t = time.time(); sv = np.asarray(AerSimulator(method="statevector", precision="double").run(qc).result().get_statevector()); print(f"aer time {time.time()-t:.1f}s")
ru = {int(a): complex(float(b), float(c)) for a, b, c in (l.split() for l in open(f"{W}/c{n}.txt.amps"))}
def rev(i): return int(format(i, f"0{n}b")[::-1], 2)
for name, f in (("same bit order", lambda i: i), ("reversed bit order", rev)):
    a = np.array([ru[i] for i in idx]); b = np.array([sv[f(i)] for i in idx])
    k = np.argmax(np.abs(b)); ph = a[k] / b[k] if abs(b[k]) > 0 else 1; ph /= abs(ph)
    print(f"{name}: max|amp diff| (global-phase aligned) = {np.max(np.abs(a - ph*b)):.3e}; max|prob diff| = {np.max(np.abs(np.abs(a)**2-np.abs(b)**2)):.3e}; sampled {len(idx)} amplitudes")

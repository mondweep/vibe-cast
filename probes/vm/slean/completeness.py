"""SL-05: for each of the 256 ECA, compute the space of conserved densities of width <= 3 modulo constants and
discrete gradients (exact rational linear algebra), and compare with the laws in the Slean library.
Densities are functions of 3 consecutive cells, index = 4*a+2*b+c (first cell most significant, as Slean's `code`).
Conservation is imposed on every cyclic configuration of length 1..N (N=14)."""
import re, sys, itertools
import sympy as sp
src = open(sys.argv[1]).read(); N = int(sys.argv[2]) if len(sys.argv) > 2 else 14
lib = {}
for name, rule, dens, w in re.findall(r"theorem (\S+) : Conserved \(eca (\d+)\) \(tableFn 2 \[([^\]]*)\]\) (\d+)", src):
    d = [int(x) for x in dens.split(",")]; w = int(w); v = []
    for a, b, c in itertools.product((0, 1), repeat=3):
        cells = (a, b, c)[:w]; idx = 0
        for x in cells: idx = idx * 2 + x
        v.append(d[idx] if idx < len(d) else 0)
    lib.setdefault(int(rule), []).append(v)
def step(x, r): n = len(x); return tuple((r >> (4 * x[(i - 1) % n] + 2 * x[i] + x[(i + 1) % n])) & 1 for i in range(n))
def counts(x):
    n = len(x); c = [0] * 8
    for i in range(n): c[4 * x[i] + 2 * x[(i + 1) % n] + x[(i + 2) % n]] += 1
    return c
configs = [x for n in range(1, N + 1) for x in itertools.product((0, 1), repeat=n)]
# trivial space T: f with total(x) = c * len(x) for all x  (constants + gradients)
rowsT = {tuple(counts(x) + [-len(x)]) for x in configs}
T = [v[:8] for v in sp.Matrix(list(rowsT)).nullspace()]
T = [list(v) for v in T]; dimT = sp.Matrix(T).rank() if T else 0
mism = []; tot_lib = 0; tot_true = 0
for r in range(256):
    rows = {tuple(a - b for a, b in zip(counts(step(x, r)), counts(x))) for x in configs}
    C = sp.Matrix(list(rows)).nullspace(); C = [list(v) for v in C]
    dimC = sp.Matrix(C).rank() if C else 0; q = dimC - dimT
    L = lib.get(r, [])
    # every library law must be in C
    bad = [v for v in L if any(sum(a * b for a, b in zip(row, v)) != 0 for row in rows)]
    libq = (sp.Matrix(T + L).rank() - dimT) if L else 0
    tot_lib += libq; tot_true += q
    if q != libq or bad: mism.append((r, q, libq, len(L), len(bad)))
print(f"trivial subspace dim (constants+gradients, width<=3) = {dimT}; configs up to n={N}")
print(f"sum over 256 rules: true nontrivial dimension = {tot_true}, library rank = {tot_lib}, library theorems = {sum(len(v) for v in lib.values())}, rules with laws in library = {len(lib)}")
print(f"rules where library differs from computed space (rule, true_dim, lib_rank, n_lib, n_lib_not_conserved): {mism[:40]} (count {len(mism)})")

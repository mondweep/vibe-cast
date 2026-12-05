"""List density mutants the kernel accepted, and check each with the independent simulator (a true law is fine)."""
import re, sys, random, subprocess
mut = open(sys.argv[1]).read(); log = open(sys.argv[2]).read()
thms = re.findall(r"theorem (mut_\S+) : Conserved \(eca (\d+)\) \(tableFn 2 \[([^\]]*)\]\) (\d+)", mut)
lines = mut.split("\n"); start = {m.group(1): i + 1 for i, l in enumerate(lines) for m in [re.match(r"theorem (mut_\S+)", l)] if m}
errlines = {int(x) for x in re.findall(r"\.lean:(\d+):\d+: error", log)}
def code(p):
    c = 0
    for a in p: c = c * 2 + a
    return c
def step(x, r): n = len(x); return [(r >> (4*x[(i-1)%n] + 2*x[i] + x[(i+1)%n])) & 1 for i in range(n)]
def total(x, t, w): n = len(x); return sum(t[code([x[(i+j)%n] for j in range(w)])] for i in range(n))
random.seed(1)
for name, rule, tbl, w in thms:
    s = start[name]; nxt = min([v for v in start.values() if v > s] + [10**9])
    if any(s <= e < nxt for e in errlines): continue
    t = [int(v) for v in tbl.split(",")]; w = int(w); rule = int(rule); bad = 0
    for _ in range(20000):
        n = random.randint(1, 40); x = [random.randint(0, 1) for _ in range(n)]
        if total(step(x, rule), t, w) != total(x, t, w): bad += 1; break
    print(f"ACCEPTED {name} (rule {rule}, width {w}): independent simulator counterexample found = {bool(bad)}")

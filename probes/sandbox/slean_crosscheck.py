"""Independent check of Slean library claims: standard Wolfram ECA (centred), cyclic,
random lattices, no Slean code imported. Also finds a flux for rule 184 density."""
import re, random, itertools, sys
src = open(sys.argv[1]).read()
claims = re.findall(r"theorem (\S+) : Conserved \(eca (\d+)\) \(tableFn 2 \[([^\]]*)\]\) (\d+)", src)
def code(p): 
    c=0
    for a in p: c=c*2+a
    return c
def step(x, rule):
    n=len(x); return [(rule >> (4*x[(i-1)%n]+2*x[i]+x[(i+1)%n])) & 1 for i in range(n)]
def total(x, tbl, w):
    n=len(x); return sum((tbl[code([x[(i+j)%n] for j in range(w)])] if code([x[(i+j)%n] for j in range(w)])<len(tbl) else 0) for i in range(n))
random.seed(7); bad=0; checks=0
for name, rule, tbl, w in claims:
    rule=int(rule); w=int(w); tbl=[int(t) for t in tbl.split(",")]
    for n in list(range(1,13))+[random.randint(13,200) for _ in range(30)]:
        for _ in range(40 if n>12 else min(40, 2**n)):
            x=[random.randint(0,1) for _ in range(n)]
            checks+=1
            if total(step(x,rule),tbl,w)!=total(x,tbl,w): bad+=1; print("COUNTEREXAMPLE", name, x); break
print(f"{len(claims)} claims, {checks} random lattice checks, {bad} counterexamples")
# negative control: rule 30 density must break somewhere
x=[0,0,0,1]; print("rule30 density changes on [0,0,0,1]:", total(step(x,30),[0,1],1)!=total(x,[0,1],1))
# find Slean-convention flux for rule 184 density (w=1, s=2): patterns of 4 cells, J over 3 cells
loc=lambda p:(184 >> code(p)) & 1
for J in itertools.product(range(-1,2), repeat=8):
    if all(loc(p[0:3]) - p[0] == J[code(p[0:3])] - J[code(p[1:4])] for p in itertools.product((0,1),repeat=4)):
        print("rule184 flux J =", list(J)); break

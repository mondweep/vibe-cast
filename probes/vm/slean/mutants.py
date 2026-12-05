"""SL-03: for every library theorem write (a) a density mutant (+1 on one table entry) and (b) a flux mutant,
each must be rejected by the kernel. Writes MutDensity.lean and MutFlux.lean."""
import re, sys, random
src = open(sys.argv[1]).read(); out = sys.argv[2]
thms = re.findall(r"theorem (\S+) : Conserved \(eca (\d+)\) \(tableFn 2 \[([^\]]*)\]\) (\d+) :=\s*conserved_of_fluxCheck _ _ \(tableFn 2 \[([^\]]*)\]\) (\d+) \(by decide \+kernel\)", src)
rng = random.Random(3)
hdr = "import Slean\nopen Slean\nset_option maxRecDepth 100000\n\n"
for kind in ("Density", "Flux"):
    body = hdr
    for name, rule, dens, w, flux, w2 in thms:
        d = [int(x) for x in dens.split(",")]; f = [int(x) for x in flux.split(",")]
        if kind == "Density": i = rng.randrange(len(d)); d[i] += 1
        else: i = rng.randrange(len(f)); f[i] += rng.choice([-1, 1])
        body += f"theorem mut_{name} : Conserved (eca {rule}) (tableFn 2 [{', '.join(map(str, d))}]) {w} :=\n  conserved_of_fluxCheck _ _ (tableFn 2 [{', '.join(map(str, f))}]) {w2} (by decide +kernel)\n\n"
    open(f"{out}/Mut{kind}.lean", "w").write(body)
print(len(thms), "theorems mutated")

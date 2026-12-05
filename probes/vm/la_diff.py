"""Differential test of lean-agentic's kernel vs an independent reference CIC checker
(de Bruijn, Sort/Pi/Lam/App, correct lift/subst, imax, beta). Also LA-02 mutation rejection.
Usage: la_diff.py <la-diff binary> <outdir> [n_random]"""
import sys, random, subprocess, json, os
sys.setrecursionlimit(100000)
BIN, OUT = sys.argv[1], sys.argv[2]; N = int(sys.argv[3]) if len(sys.argv) > 3 else 400000
class Bad(Exception): pass
def lift(t, d, c=0):
    k = t[0]
    if k == 'S': return t
    if k == 'V': return ('V', t[1] + d) if t[1] >= c else t
    if k in 'LP': return (k, lift(t[1], d, c), lift(t[2], d, c + 1))
    return ('A', lift(t[1], d, c), lift(t[2], d, c))
def subst(t, v, j=0):  # replace V j by v, decrement higher
    k = t[0]
    if k == 'S': return t
    if k == 'V':
        if t[1] == j: return lift(v, j)
        return ('V', t[1] - 1) if t[1] > j else t
    if k in 'LP': return (k, subst(t[1], v, j), subst(t[2], v, j + 1))
    return ('A', subst(t[1], v, j), subst(t[2], v, j))
def nf(t, fuel=[0]):
    fuel[0] += 1
    if fuel[0] > 200000: raise Bad("fuel")
    k = t[0]
    if k in 'SV': return t
    if k in 'LP': return (k, nf(t[1]), nf(t[2]))
    f = nf(t[1])
    if f[0] == 'L': return nf(subst(f[2], t[2]))
    return ('A', f, nf(t[2]))
def norm(t):
    return nf(t, [0])
def whnf(t):
    while t[0] == 'A':
        f = whnf(t[1])
        if f[0] == 'L': t = subst(f[2], t[2]); continue
        return ('A', f, t[2])
    return t
def defeq(a, b): return norm(a) == norm(b)
def sort_of(ty):
    w = whnf(ty)
    if w[0] != 'S': raise Bad("not a sort")
    return w[1]
def infer(ctx, t):
    k = t[0]
    if k == 'S': return ('S', t[1] + 1)
    if k == 'V':
        if t[1] >= len(ctx): raise Bad("unbound")
        return lift(ctx[-1 - t[1]], t[1] + 1)
    if k == 'P':
        l1 = sort_of(infer(ctx, t[1])); l2 = sort_of(infer(ctx + [t[1]], t[2]))
        return ('S', 0 if l2 == 0 else max(l1, l2))
    if k == 'L':
        sort_of(infer(ctx, t[1])); B = infer(ctx + [t[1]], t[2])
        return ('P', t[1], B)
    ft = whnf(infer(ctx, t[1]))
    if ft[0] != 'P': raise Bad("not a function")
    xt = infer(ctx, t[2])
    if not defeq(ft[1], xt): raise Bad("arg mismatch")
    return subst(ft[2], t[2])
def ref(t):
    try:
        ty = infer([], t); norm(ty); return ty
    except (Bad, RecursionError): return None
def show(t):
    k = t[0]
    if k in 'SV': return f"({k} {t[1]})"
    return f"({k} {show(t[1])} {show(t[2])})"
def parse(s):
    toks = s.replace('(', ' ( ').replace(')', ' ) ').split(); i = [0]
    def p():
        assert toks[i[0]] == '('; h = toks[i[0] + 1]; i[0] += 2
        if h in 'SV':
            v = toks[i[0]]; i[0] += 2
            if v == '?': raise ValueError
            return (h, int(v))
        if h == 'X': raise ValueError
        a = p(); b = p(); i[0] += 1; return (h, a, b)
    return p()
def size(t): return 1 if t[0] in 'SV' else 1 + size(t[1]) + size(t[2])
def gen(rng, s, depth):
    if s <= 1:
        if depth and rng.random() < 0.55: return ('V', rng.randrange(min(depth, 4)))
        return ('S', rng.choice([0, 0, 1, 1, 2, 3]))
    k = rng.choice('LLPPAAA'); l = rng.randint(1, s - 2) if s > 2 else 1; r = max(1, s - 1 - l)
    return (k, gen(rng, l, depth), gen(rng, r, depth + (k in 'LP')))
def run_la(terms):
    inp = "\n".join(show(t) for t in terms) + "\n"
    return subprocess.run([BIN], input=inp, capture_output=True, text=True).stdout.splitlines()
rng = random.Random(20261205)
terms = []
seen = set()
while len(terms) < N:
    t = gen(rng, rng.choice([3, 5, 7, 9, 11, 13, 15]), 0)
    if t not in seen: seen.add(t); terms.append(t)
la = run_la(terms)
stats = dict(total=len(terms), both_reject=0, agree=0, unsound_accept=[], wrong_type=[], incomplete=[], panics=[], la_type_unparsable=0)
well_typed = []
for t, out in zip(terms, la):
    r = ref(t)
    if out == "PANIC": stats["panics"].append(show(t)); continue
    if out == "ERR":
        if r is None: stats["both_reject"] += 1
        else: stats["incomplete"].append(show(t)); well_typed.append(t)
        continue
    if r is None: stats["unsound_accept"].append((show(t), out[3:])); continue
    well_typed.append(t)
    try: lt = parse(out[3:])
    except Exception: stats["la_type_unparsable"] += 1; continue
    try: same = defeq(lt, r)
    except (Bad, RecursionError): same = False
    if same: stats["agree"] += 1
    else: stats["wrong_type"].append((show(t), "LA: " + out[3:], "REF: " + show(r)))
# LA-02: mutation test on well-typed terms (ref-typed AND la-typed)
def subterms(t, path=()):
    yield path, t
    if t[0] in 'LPA':
        yield from subterms(t[1], path + (1,)); yield from subterms(t[2], path + (2,))
def replace(t, path, new):
    if not path: return new
    l = list(t); l[path[0]] = replace(t[path[0]], path[1:], new); return tuple(l)
mut = []
wt = [t for t in well_typed if ref(t) is not None][:1000]
for t in wt:
    subs = list(subterms(t)); path, s = rng.choice(subs)
    for _ in range(20):
        new = gen(rng, rng.choice([1, 1, 3]), 0)
        m = replace(t, path, new)
        if ref(m) is None: mut.append(m); break
la_m = run_la(mut)
rej = sum(1 for o in la_m if o in ("ERR", "PANIC"))
stats["mutation"] = dict(well_typed_seeds=len(wt), ill_typed_mutants=len(mut), rejected_by_la=rej, accepted_examples=[show(m) for m, o in zip(mut, la_m) if o.startswith("OK")][:10])
json.dump(stats, open(os.path.join(OUT, "la-diff.json"), "w"), indent=1)
for k in ("unsound_accept", "wrong_type", "incomplete", "panics"):
    print(f"{k}: {len(stats[k])}")
    for e in sorted(stats[k], key=lambda x: len(str(x)))[:5]: print("   ", e)
print({k: stats[k] for k in ("total", "both_reject", "agree", "la_type_unparsable")})
print("mutation:", {k: v for k, v in stats["mutation"].items() if k != "accepted_examples"}, "rate", rej / max(1, len(mut)))

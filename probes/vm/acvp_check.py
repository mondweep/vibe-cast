"""Run NIST ACVP ML-KEM-768 decapsulation + key checks and ML-DSA-65 sigVer vectors through
QuDAG (qudag-kat), pqcrypto-mldsa clean / avx2 builds, and dilithium-py. Usage: acvp_check.py <acvp json dir> <qudag-kat> <mldsa-clean> <mldsa-avx2> <outdir>"""
import json, sys, subprocess, os, glob
from dilithium_py.ml_dsa import ML_DSA_65
from kyber_py.ml_kem import ML_KEM_768
D, KAT, CLEAN, AVX, OUT = sys.argv[1:6]
def q(*a): return subprocess.run([KAT, *a], capture_output=True, text=True).stdout.split()
def load(name):
    for f in ("internalProjection.json", "prompt.json"):
        p = os.path.join(D, name, f)
        if os.path.exists(p): return json.load(open(p))
    raise SystemExit("missing " + name)
res = {}
# ---- ML-KEM-768 encapDecap
kem = load("ML-KEM-encapDecap-FIPS203")
kd = dict(tot=0, ok=0, fail=[]); kc = dict(tot=0, ok=0, fail=[])
for g in kem["testGroups"]:
    if g.get("parameterSet") != "ML-KEM-768": continue
    fn = g.get("function")
    for t in g["tests"]:
        if fn == "decapsulation":
            kd["tot"] += 1
            out = q("kem-decaps", t["dk"], t["c"])
            if out and out[0].lower() == t["k"].lower(): kd["ok"] += 1
            else: kd["fail"].append(t["tcId"])
        elif fn in ("encapsulationKeyCheck",):
            kc["tot"] += 1
            out = q("kem-encaps", t["ek"]); accepted = bool(out) and out[0] != "ERR"
            if accepted == (str(t["testPassed"]).lower() == "true"): kc["ok"] += 1
            else: kc["fail"].append((t["tcId"], t.get("reason")))
res["mlkem768_decap"] = kd; res["mlkem768_ekcheck"] = kc
# ---- ML-DSA-65 sigVer (pure, external interface). QuDAG's API has no context parameter, so QuDAG is run
# only on empty-context vectors; its backend (pqcrypto-mldsa, clean and avx2 builds) and dilithium-py run on all.
dsa = load("ML-DSA-sigVer-FIPS204")
rows = []
for g in dsa["testGroups"]:
    if g.get("parameterSet") != "ML-DSA-65": continue
    if g.get("preHash", "pure") != "pure": continue
    iface = g.get("signatureInterface", "external")
    for t in g["tests"]:
        ctx = t.get("context", "")
        if iface != "external": continue
        pk = t.get("pk") or g.get("pk")
        rows.append((t["tcId"], pk, t["message"], t["signature"], str(t["testPassed"]).lower() == "true", t.get("reason", ""), ctx))
def batch(bin_):
    inp = "\n".join(f"{pk} {m or '-'} {s} {c or '-'}" for _, pk, m, s, _, _, c in rows) + "\n"
    return subprocess.run([bin_], input=inp, capture_output=True, text=True).stdout.split()
clean = batch(CLEAN); avx = batch(AVX)
summary = {k: dict(tot=0, ok=0, wrongly_accepted=[], wrongly_rejected=[]) for k in ("qudag", "pqclean_clean", "pqclean_avx2", "dilithium_py")}
for i, (tc, pk, m, s, exp, reason, ctx) in enumerate(rows):
    got = {
        "qudag": ((q("dsa-verify", pk, m or "", s) or ["?"])[0] == "VALID") if not ctx else None,
        "pqclean_clean": clean[i] == "VALID",
        "pqclean_avx2": avx[i] == "VALID",
        "dilithium_py": ML_DSA_65.verify(bytes.fromhex(pk), bytes.fromhex(m or ""), bytes.fromhex(s), ctx=bytes.fromhex(ctx or "")),
    }
    for k, v in got.items():
        if v is None: continue
        S = summary[k]; S["tot"] += 1
        if v == exp: S["ok"] += 1
        elif v: S["wrongly_accepted"].append((tc, reason))
        else: S["wrongly_rejected"].append((tc, reason))
res["mldsa65_sigver"] = summary
json.dump(res, open(os.path.join(OUT, "acvp-results.json"), "w"), indent=1)
print("ML-KEM-768 decaps:", kd["ok"], "/", kd["tot"], "fails", kd["fail"][:10])
print("ML-KEM-768 ek check:", kc["ok"], "/", kc["tot"], "fails", kc["fail"][:10])
for k, S in summary.items():
    print(f"ML-DSA-65 sigVer {k:14s} {S['ok']}/{S['tot']}  wrongly_accepted={len(S['wrongly_accepted'])} {S['wrongly_accepted'][:6]}  wrongly_rejected={len(S['wrongly_rejected'])}")

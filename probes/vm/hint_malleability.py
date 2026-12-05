"""Craft non-canonical ML-DSA-65 hint encodings from a valid signature (FIPS 204 Alg 21 HintBitUnpack
must reject: unsorted indices, non-zero padding, decreasing counts). Every crafted sig must be INVALID.
Usage: hint_malleability.py <qudag-kat> <mldsa-clean> <mldsa-avx2>"""
import sys, subprocess, os
from dilithium_py.ml_dsa import ML_DSA_65
KAT, CLEAN, AVX = sys.argv[1:4]
OMEGA, K, HOFF = 55, 6, 48 + 5 * 640
def kat(*a): return subprocess.run([KAT, *a], capture_output=True, text=True).stdout.split()
def ora(b, pk, m, s): return subprocess.run([b], input=f"{pk} {m} {s} -\n", capture_output=True, text=True).stdout.strip()
tot = dict(qudag=0, clean=0, avx2=0, py=0); n = 0
for trial in range(200):
    pk, sk = ML_DSA_65.keygen(); msg = os.urandom(32); sig = bytearray(ML_DSA_65.sign(sk, msg))
    h = sig[HOFF:]; counts = list(h[OMEGA:OMEGA + K]); used = counts[-1]
    variants = []
    # (a) non-zero padding after last used index
    if used < OMEGA:
        v = bytearray(sig); v[HOFF + used] = (v[HOFF + used] + 1) | 1; variants.append(("padding", v))
    # (b) swap two indices inside one row (same set, unsorted)
    prev = 0
    for r in range(K):
        if counts[r] - prev >= 2:
            v = bytearray(sig); a, b = HOFF + prev, HOFF + prev + 1; v[a], v[b] = v[b], v[a]; variants.append(("unsorted", v)); break
        prev = counts[r]
    for name, v in variants:
        n += 1; vh, mh, ph = bytes(v).hex(), msg.hex(), pk.hex()
        r = dict(qudag=kat("dsa-verify", ph, mh, vh)[0] == "VALID", clean=ora(CLEAN, ph, mh, vh) == "VALID",
                 avx2=ora(AVX, ph, mh, vh) == "VALID", py=ML_DSA_65.verify(pk, msg, bytes(v)))
        for k in tot: tot[k] += r[k]
        if any(r.values()) and n <= 20: print("ACCEPTED non-canonical", name, r)
print(f"{n} non-canonical hint signatures crafted; wrongly accepted: {tot}")

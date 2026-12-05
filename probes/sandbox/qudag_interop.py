"""Cross-implementation interop: QuDAG (RustCrypto ml-kem / PQClean ML-DSA) vs kyber-py / dilithium-py (FIPS 203/204 reference-style Python)."""
import subprocess, sys, os
from kyber_py.ml_kem import ML_KEM_768
from dilithium_py.ml_dsa import ML_DSA_65
B = sys.argv[1]
def q(*a): return subprocess.run([B, *a], capture_output=True, text=True, check=True).stdout.split()
ok = lambda c, m: print(("PASS " if c else "FAIL ") + m)
N = 25
r = dict(a=0, b=0, c=0, d=0, e=0)
for i in range(N):
    pk, sk = q("kem-keygen"); pkb, skb = bytes.fromhex(pk), bytes.fromhex(sk)
    ss_py, ct_py = ML_KEM_768.encaps(pkb)                     # python encaps to QuDAG key
    r['a'] += q("kem-decaps", sk, ct_py.hex())[0] == ss_py.hex()
    ct, ss = q("kem-encaps", pk)                              # QuDAG encaps, python decaps with QuDAG sk
    r['b'] += ML_KEM_768.decaps(skb, bytes.fromhex(ct)).hex() == ss
    t = bytearray(bytes.fromhex(ct)); t[i % len(t)] ^= 1      # tampered ct: implicit rejection must match FIPS 203 exactly
    r['c'] += q("kem-decaps", sk, t.hex())[0] == ML_KEM_768.decaps(skb, bytes(t)).hex()
    ek, dk = ML_KEM_768.keygen()                              # python keys, QuDAG encaps
    ct2, ss2 = q("kem-encaps", ek.hex())
    r['d'] += ML_KEM_768.decaps(dk, bytes.fromhex(ct2)).hex() == ss2
    bad = bytearray(ek); bad[0] = 0xff; bad[1] |= 0x0f        # coefficient 4095 >= q: must be rejected (FIPS 203 modulus check)
    r['e'] += q("kem-encaps", bytes(bad).hex())[0] == "ERR"
ok(r['a']==N, f"ML-KEM-768: python encaps -> QuDAG decaps        {r['a']}/{N}")
ok(r['b']==N, f"ML-KEM-768: QuDAG encaps -> python decaps        {r['b']}/{N}")
ok(r['c']==N, f"ML-KEM-768: tampered ct implicit-rejection equal {r['c']}/{N}")
ok(r['d']==N, f"ML-KEM-768: python keys, QuDAG encaps            {r['d']}/{N}")
ok(r['e']==N, f"ML-KEM-768: non-canonical ek rejected            {r['e']}/{N}")
# ML-DSA-65
s = dict(a=0, b=0, c=0, d=0)
for i in range(10):
    msg = os.urandom(40)
    pk, sig = q("dsa-sign", msg.hex()); pkb, sigb = bytes.fromhex(pk), bytes.fromhex(sig)
    s['a'] += ML_DSA_65.verify(pkb, msg, sigb)                         # QuDAG sig verified by python (empty ctx, pure ML-DSA)
    t = bytearray(sigb); t[i*7 % len(t)] ^= 4
    s['b'] += q("dsa-verify", pk, msg.hex(), bytes(t).hex())[0] == "INVALID"   # tampered sig rejected
    ppk, psk = ML_DSA_65.keygen(); psig = ML_DSA_65.sign(psk, msg)
    s['c'] += q("dsa-verify", ppk.hex(), msg.hex(), psig.hex())[0] == "VALID"  # python sig verified by QuDAG
    s['d'] += q("dsa-verify", ppk.hex(), (msg+b"x").hex(), psig.hex())[0] == "INVALID"
ok(s['a']==10, f"ML-DSA-65: QuDAG sign -> python verify           {s['a']}/10")
ok(s['b']==10, f"ML-DSA-65: tampered signature rejected          {s['b']}/10")
ok(s['c']==10, f"ML-DSA-65: python sign -> QuDAG verify           {s['c']}/10")
ok(s['d']==10, f"ML-DSA-65: wrong message rejected                {s['d']}/10")

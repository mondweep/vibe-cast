cd ~/assess/acvp/gen-val/json-files/ML-DSA-sigVer-FIPS204; ls
python3 - <<'P'
import json
d=json.load(open("internalProjection.json"))
from collections import Counter
c=Counter()
for g in d["testGroups"]:
    for t in g["tests"]:
        c[(g.get("parameterSet"),g.get("signatureInterface"),g.get("preHash"),g.get("externalMu"),bool(t.get("context")), "message" in t, "mu" in t)] += 1
for k,v in sorted(c.items(), key=str): print(k,v)
g=[g for g in d["testGroups"] if g.get("parameterSet")=="ML-DSA-65"][0]; print({k:(v if not isinstance(v,list) else len(v)) for k,v in g.items()}); print({k:str(v)[:60] for k,v in g["tests"][0].items()})
P
jq -r '.vulnerabilities.list[]|select(.advisory.id=="RUSTSEC-2026-0586")|.advisory|.title, .description' ~/assess/evidence/qudag/audit.json
jq -r '.vulnerabilities.list[]|"\(.advisory.id) \(.package.name) \(.package.version) | \(.advisory.title)"' ~/assess/evidence/qudag/audit.json

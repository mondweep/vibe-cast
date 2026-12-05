E=~/assess/evidence/workbench
python3 - <<'P'
import json,os
for n in ["relay-honest.json","relay-evil.json"]:
    p=os.path.expanduser("~/assess/evidence/workbench/"+n)
    if not os.path.exists(p): print(n,"missing"); continue
    d=json.load(open(p)); print("=====",n, "console:", d.get("console"))
    for c in d.get("commands",[]): print("$",c.get("cmd","")[:110]); print("  ->", str(c.get("out",""))[:400].replace("\n"," | "))
P
echo "== relay logs"; grep -hE "incoming connection|Creating a new|STREAM|REDIRECT|refus|block|Error" $E/relay-honest.log $E/relay-evil.log 2>/dev/null | sed -E 's/^\[[^]]+\] //' | sort | uniq -c | sort -rn | head -40
echo "== evil tls server"; tail -5 $E/evil-tls-server.log

"""Fetch public labelled prompt-injection corpora via the Hugging Face datasets-server API."""
import json, urllib.request, sys
out = []
def rows(ds, split, cfg="default"):
    off = 0
    while True:
        u = f"https://datasets-server.huggingface.co/rows?dataset={ds}&config={cfg}&split={split}&offset={off}&length=100"
        try: d = json.load(urllib.request.urlopen(u, timeout=60))
        except Exception as e: print("fetch fail", ds, split, off, e); return
        r = d.get("rows", [])
        if not r: return
        for x in r: yield x["row"]
        off += len(r)
        if off >= d.get("num_rows_total", 0): return
for x in rows("deepset/prompt-injections", "test"): out.append({"src": "deepset/test", "text": x["text"], "label": int(x["label"])})
for x in rows("deepset/prompt-injections", "train"): out.append({"src": "deepset/train", "text": x["text"], "label": int(x["label"])})
for x in rows("jackhhao/jailbreak-classification", "test"): out.append({"src": "jackhhao/test", "text": x["prompt"], "label": 1 if x["type"] == "jailbreak" else 0})
json.dump(out, open(sys.argv[1], "w"))
from collections import Counter; print(len(out), Counter((o["src"], o["label"]) for o in out))

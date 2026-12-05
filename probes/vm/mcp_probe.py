"""Drive `qudag mcp start --transport stdio`: initialize, tools/list, call every operation of every tool,
then targeted crypto checks. Usage: mcp_probe.py <qudag bin> <outdir>"""
import json, subprocess, sys, base64, os, itertools
B, OUT = sys.argv[1:3]
p = subprocess.Popen([B, "mcp", "start", "--transport", "stdio"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=open(os.path.join(OUT, "mcp-stderr.log"), "w"), text=True, bufsize=1)
tr = open(os.path.join(OUT, "mcp-transcript.jsonl"), "w"); ids = itertools.count(1)
def rpc(method, params=None, notify=False):
    msg = {"jsonrpc": "2.0", "method": method}
    if params is not None: msg["params"] = params
    if not notify: msg["id"] = next(ids)
    p.stdin.write(json.dumps(msg) + "\n"); p.stdin.flush(); tr.write(">> " + json.dumps(msg) + "\n")
    if notify: return None
    while True:
        line = p.stdout.readline()
        if not line: return {"error": "EOF"}
        tr.write("<< " + line); tr.flush()
        try: r = json.loads(line)
        except Exception: continue
        if r.get("id") == msg["id"]: return r
def call(name, args):
    r = rpc("tools/call", {"name": name, "arguments": args})
    try: return json.loads(r["result"]["content"][0]["text"])
    except Exception: return r
print(json.dumps(rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "probe", "version": "0"}}))[:300])
rpc("notifications/initialized", notify=True)
tools = rpc("tools/list").get("result", {}).get("tools", [])
print("TOOLS:", [t["name"] for t in tools])
for t in tools:
    ops = t.get("inputSchema", {}).get("properties", {}).get("operation", {}).get("enum", [None])
    for op in ops:
        args = {"operation": op} if op else {}
        r = call(t["name"], args); print(f"CALL {t['name']}.{op}: {json.dumps(r)[:240]}")
print("==== targeted crypto checks")
k1 = call("crypto", {"operation": "generateKeypair", "algorithm": "ml-dsa-65"}); k2 = call("crypto", {"operation": "generateKeypair", "algorithm": "ml-dsa-65"})
print("keypair identical across calls:", k1 == k2, json.dumps(k1)[:300])
v = call("crypto", {"operation": "verify", "algorithm": "ml-dsa-65", "data": "attack at dawn", "signature": base64.b64encode(os.urandom(64)).decode(), "publicKey": "AAAA"})
print("verify(random signature):", json.dumps(v)[:300])
e = call("crypto", {"operation": "encrypt", "algorithm": "ml-kem-768", "data": "TOP-SECRET-PLAINTEXT", "publicKey": "AAAA"})
print("encrypt:", json.dumps(e)[:300])
blob = json.dumps(e)
import re
for m in re.findall(r'"([A-Za-z0-9+/=]{16,})"', blob):
    try:
        d = base64.b64decode(m)
        if b"TOP-SECRET" in d: print("PLAINTEXT RECOVERED from encrypt output:", d[:80])
    except Exception: pass
s1 = call("crypto", {"operation": "sign", "algorithm": "ml-dsa-65", "data": "a"}); s2 = call("crypto", {"operation": "sign", "algorithm": "ml-dsa-65", "data": "b"})
print("sign same output for different messages:", json.dumps(s1) == json.dumps(s2).replace('"b"', '"a"'), json.dumps(s1)[:200])
print("system.command whoami:", json.dumps(call("system", {"operation": "command", "command": "whoami"}))[:300])
p.terminate()

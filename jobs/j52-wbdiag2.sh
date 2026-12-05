. ~/assess/venv/bin/activate
cd ~/assess/tools/wisp-server-python && git checkout -- . && git status --short | head
which socat; socat -V | head -2
pkill -f wisp.server; pkill socat; pkill -f "s_server -accept 8443"
socat -d -d OPENSSL-LISTEN:6443,reuseaddr,fork,cert=/tmp/relay.pem,verify=0 TCP:127.0.0.1:6001 > /tmp/socat.log 2>&1 &
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > /tmp/wisp-diag.log 2>&1 &
sleep 3
python3 - <<'P'
import asyncio, ssl, struct, websockets
async def main():
    ctx = ssl.create_default_context(); ctx.check_hostname=False; ctx.verify_mode=ssl.CERT_NONE
    async with websockets.connect("wss://wisp.local:6443/", ssl=ctx) as ws:
        first = await ws.recv(); print("first packet", first[:16].hex())
        host=b"example.com"; pkt = bytes([1]) + struct.pack("<I",1) + bytes([1]) + struct.pack("<H",80) + host
        await ws.send(pkt); await ws.send(bytes([2])+struct.pack("<I",1)+b"GET / HTTP/1.0\r\nHost: example.com\r\n\r\n")
        for _ in range(3):
            m = await asyncio.wait_for(ws.recv(), 10); print("recv", len(m), m[:40])
asyncio.run(main())
P
sleep 1; echo "== wisp log"; cat /tmp/wisp-diag.log | cut -c1-200 | tail -15; echo "== socat log"; tail -8 /tmp/socat.log
grep -n "wisp\b\|servers\|netUrl" ~/assess/src/rvm/examples/agent-workbench/public/app.js | head; grep -rn "unkernel" ~/assess/src/rvm/examples/agent-workbench/public/app.js | head -3
ls ~/assess/src/rvm/examples/agent-workbench/node_modules/unkernel/dist 2>/dev/null | head; grep -rlo "wisp" ~/assess/src/rvm/examples/agent-workbench/node_modules/unkernel/dist 2>/dev/null | head -5
grep -rhoE ".{80}wisp.{120}" ~/assess/src/rvm/examples/agent-workbench/node_modules/unkernel/dist/*.mjs 2>/dev/null | head -8

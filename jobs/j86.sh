. ~/assess/venv/bin/activate
cd ~/assess/tools/wisp-server-python; python3 -m wisp.server --help 2>&1 | head -40
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > /tmp/wd.log 2>&1 & sleep 3
for o in "" "Origin: https://rvm-agent-workbench.ruv.workers.dev"; do
curl -s -i --max-time 5 -H "Connection: Upgrade" -H "Upgrade: websocket" -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" ${o:+-H "$o"} http://127.0.0.1:6001/ | head -8; echo ---; done
grep -rn "origin\|Origin" $(python3 -c "import wisp,os;print(os.path.dirname(wisp.__file__))") | head
tail /tmp/wd.log; pkill -f wisp.server

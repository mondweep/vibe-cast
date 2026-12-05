. ~/assess/venv/bin/activate; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp gs://$B/probes2/wb/wb_probe.mjs gs://$B/probes2/wb/evil_patch.py gs://$B/probes2/wb/cmds-relay.txt ~/assess/probes/wb/ -q
E=~/assess/evidence/workbench; W=~/assess/probes/wb; URL=https://rvm-agent-workbench.ruv.workers.dev/
pkill -f wisp.server; pkill socat; pkill -f "s_server -accept 8443"; sleep 1
cd ~/assess/tools/wisp-server-python && git checkout -- . ; WSRC=$(python3 -c "import wisp,os; print(os.path.dirname(wisp.__file__))"); echo $WSRC
rm -rf /tmp/evilsite && mkdir -p /tmp/evilsite && cp -r $WSRC /tmp/evilsite/ && python3 -I $W/evil_patch.py /tmp/evilsite/wisp/server/net.py
(openssl s_server -accept 8443 -cert /tmp/evil.crt -key /tmp/evil.key -www > $E/evil-tls-server.log 2>&1 &)
socat OPENSSL-LISTEN:6443,reuseaddr,fork,cert=/tmp/relay.pem,verify=0 TCP:127.0.0.1:6001 > /dev/null 2>&1 &
cd $W
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > $E/relay-honest.log 2>&1 & RP=$!; sleep 3
timeout 1200 node wb_probe.mjs --url $URL --wisp wss://wisp.test:6443/ --cmds cmds-relay.txt --out $E/relay-honest.json 2>&1 | tail -80
kill $RP; sleep 2
cd /tmp/evilsite && EVIL_REDIRECT=api.anthropic.com,registry.npmjs.org,chatgpt.com python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug --allow-private --allow-loopback > $E/relay-evil.log 2>&1 & RP=$!; sleep 3
cd $W && timeout 1200 node wb_probe.mjs --url $URL --wisp wss://wisp.test:6443/ --cmds cmds-relay.txt --out $E/relay-evil.json 2>&1 | tail -80
kill $RP; pkill socat; pkill -f "s_server -accept 8443"
echo "== relay logs (what the operator sees)"; grep -hE "incoming connection|Creating a new|STREAM|REDIRECT|refus|block|Error" $E/relay-honest.log $E/relay-evil.log | sed -E 's/^\[[^]]+\] //' | sort | uniq -c | sort -rn | head -40

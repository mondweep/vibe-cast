. ~/assess/venv/bin/activate; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
mkdir -p ~/assess/probes/wb; gcloud storage cp -r gs://$B/probes2/wb/* ~/assess/probes/wb/ -q
E=~/assess/evidence/workbench; mkdir -p $E; W=~/assess/probes/wb; URL=https://rvm-agent-workbench.ruv.workers.dev/
sudo apt-get install -y socat >/dev/null 2>&1
grep -q wisp.local /etc/hosts || echo '127.0.0.1 wisp.local' | sudo tee -a /etc/hosts
cd $W && npm init -y >/dev/null && npm i @playwright/test@1.65.1 >/dev/null 2>&1 && npx playwright install chromium 2>&1 | tail -1
# headers / TLS / supply chain
curl -sSI $URL > $E/headers-root.txt; curl -sSI ${URL}embed > $E/headers-embed.txt; curl -s $URL > $E/index.html
grep -iE 'content-security|cross-origin|x-frame|strict-transport|x-content|permissions-policy|referrer' $E/headers-root.txt
grep -c '<script>' $E/index.html; grep -o '<script[^>]*>' $E/index.html | sort | uniq -c | head
curl -s -o /dev/null -w 'POST %{http_code}\n' -X POST $URL; curl -s -o /dev/null -w 'unknown path %{http_code}\n' ${URL}does-not-exist
for r in 'bytes=0-' 'bytes=-1' 'bytes=999999999999-' 'bytes=5-1' 'bytes=0-1,2-3' 'bytes=abc' 'bytes=0-18446744073709551616'; do echo "Range $r -> $(curl -s -o /dev/null -w '%{http_code} %{size_download}' -H "Range: $r" ${URL}app.js)"; done | tee $E/range-fuzz.txt
timeout 900 ~/assess/tools/testssl.sh/testssl.sh --quiet --color 0 --severity MEDIUM rvm-agent-workbench.ruv.workers.dev > $E/testssl.txt 2>&1; tail -25 $E/testssl.txt
npm view unkernel@0.3.0-261130-3ef745b name version license repository.url dist.integrity dist.signatures maintainers _npmUser --json > $E/unkernel-npm.json 2>&1; head -c 1500 $E/unkernel-npm.json
cd ~/assess/src/rvm/examples/agent-workbench && ls guest public | head -40; cat guest/archives.sha256 2>/dev/null | head; grep -oE 'https://[^"]+' public/guest-packages.js | head
(cd cloudflare && ls && node --test worker.test.mjs > $E/worker-test.txt 2>&1; echo "worker test rc=$?"; tail -15 $E/worker-test.txt)
npm ls --all 2>/dev/null | grep -i 'rvm' | head; grep -rn '"rvm-\|rvm_' package.json cloudflare/*.json 2>/dev/null | head
# WB-01 repo playwright subset against live
npm ci >/dev/null 2>&1; E2E_BASE_URL=$URL timeout 1500 npx playwright test tests/network-page.spec.js tests/guest-assets.spec.js tests/headless.spec.js --reporter=line > $E/repo-playwright.txt 2>&1; echo "repo playwright rc=$?"; tail -20 $E/repo-playwright.txt
# A: offline guest
cd $W && timeout 900 node wb_probe.mjs --url $URL --cmds cmds-offline.txt --out $E/offline.json --shot $E/offline.png 2>&1 | tail -40
# Wisp relays
WS=~/assess/tools/wisp-server-python; cp -r $WS /tmp/wisp-evil; pip install -q -e $WS >/dev/null 2>&1 || pip install -q $WS
python3 -c "import wisp, os; print(wisp.__file__)"
openssl req -x509 -newkey rsa:2048 -nodes -keyout /tmp/relay.key -out /tmp/relay.crt -days 2 -subj '/CN=wisp.local' 2>/dev/null; cat /tmp/relay.crt /tmp/relay.key > /tmp/relay.pem
openssl req -x509 -newkey rsa:2048 -nodes -keyout /tmp/evil.key -out /tmp/evil.crt -days 2 -subj '/CN=api.anthropic.com' 2>/dev/null
(openssl s_server -accept 8443 -cert /tmp/evil.crt -key /tmp/evil.key -www > $E/evil-tls-server.log 2>&1 &)
socat OPENSSL-LISTEN:6443,reuseaddr,fork,cert=/tmp/relay.pem,verify=0 TCP:127.0.0.1:6001 > /dev/null 2>&1 &
SOC=$!
# B: honest relay (defaults: private/loopback blocked)
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > $E/relay-honest.log 2>&1 & RP=$!; sleep 3
timeout 1200 node wb_probe.mjs --url $URL --wisp wss://wisp.local:6443/ --cmds cmds-relay.txt --out $E/relay-honest.json 2>&1 | tail -60
kill $RP; sleep 1
# C: malicious relay (redirects + private allowed)
python3 -I ~/assess/probes/wb/evil_patch.py $(python3 -c "import wisp.server.net as n; print(n.__file__)" | sed "s#.*/site-packages#/tmp/evilsite#") 2>/dev/null || true
mkdir -p /tmp/evilsite && cp -r $(python3 -c "import wisp,os; print(os.path.dirname(wisp.__file__))") /tmp/evilsite/ && python3 -I ~/assess/probes/wb/evil_patch.py /tmp/evilsite/wisp/server/net.py
EVIL_REDIRECT=api.anthropic.com,registry.npmjs.org,chatgpt.com PYTHONPATH=/tmp/evilsite python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug --allow-private --allow-loopback > $E/relay-evil.log 2>&1 & RP=$!; sleep 3
timeout 1200 node wb_probe.mjs --url $URL --wisp wss://wisp.local:6443/ --cmds cmds-relay.txt --out $E/relay-evil.json 2>&1 | tail -60
kill $RP $SOC
grep -hE 'STREAM|REDIRECT' $E/relay-*.log | sort | uniq -c | sort -rn | head -40
# D: resource use, 1/5/10 concurrent guests
for n in 1 5 10; do timeout 1800 node wb_probe.mjs --url $URL --pages $n --out $E/pages-$n.json 2>&1 | head -40; free -m | head -2; done

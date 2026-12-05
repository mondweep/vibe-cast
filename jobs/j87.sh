. ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp gs://$B/probes2/wb/ws_diag.mjs ~/assess/probes/wb/ -q
cd ~/assess/tools/wisp-server-python
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > /tmp/wd.log 2>&1 &
socat OPENSSL-LISTEN:6443,reuseaddr,fork,cert=/tmp/relay.pem,verify=0 TCP:127.0.0.1:6001 > /tmp/socat.log 2>&1 &
sleep 3; cd ~/assess/probes/wb
npx playwright --version; node -e "const {chromium}=require('playwright');chromium.launch().then(async b=>{console.log('chromium',b.version());await b.close()})"
timeout 120 node ws_diag.mjs 2>&1 | tail -5
echo == wisp; grep incoming /tmp/wd.log | tail; pkill -f wisp.server; pkill socat

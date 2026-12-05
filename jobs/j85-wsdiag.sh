. ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp gs://$B/probes2/wb/ws_diag.mjs ~/assess/probes/wb/ -q
pkill -f wisp.server; pkill socat; sleep 1
cd ~/assess/tools/wisp-server-python
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > /tmp/wd.log 2>&1 &
socat -d -d OPENSSL-LISTEN:6443,reuseaddr,fork,cert=/tmp/relay.pem,verify=0 TCP:127.0.0.1:6001 > /tmp/socat.log 2>&1 &
sleep 3
openssl x509 -in /tmp/relay.pem -noout -subject -ext subjectAltName 2>&1 | head
SPKI=$(openssl x509 -in /tmp/relay.pem -pubkey -noout | openssl pkey -pubin -outform der | openssl dgst -sha256 -binary | base64); echo SPKI=$SPKI
cd ~/assess/probes/wb
timeout 120 node ws_diag.mjs ign
timeout 120 node ws_diag.mjs spki "$SPKI"
echo == socat; tail -20 /tmp/socat.log; echo == wisp; tail -20 /tmp/wd.log
pkill -f wisp.server; pkill socat

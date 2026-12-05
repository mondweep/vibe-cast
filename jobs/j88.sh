. ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp gs://$B/probes2/wb/ws_diag2.mjs ~/assess/probes/wb/ -q
env | grep -i proxy
cd ~/assess/tools/wisp-server-python
python3 -m wisp.server --host 127.0.0.1 --port 6001 --log-level debug > /tmp/wd.log 2>&1 &
socat OPENSSL-LISTEN:6443,reuseaddr,fork,cert=/tmp/relay.pem,verify=0 TCP:127.0.0.1:6001 > /tmp/socat.log 2>&1 &
sleep 3; cd ~/assess/probes/wb
timeout 150 node ws_diag2.mjs 2>&1 | tail -20
echo == wisp; grep incoming /tmp/wd.log | tail; pkill -f wisp.server; pkill socat

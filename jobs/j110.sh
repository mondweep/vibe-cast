. ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
E=~/assess/evidence/workbench; W=~/assess/probes/wb
gcloud storage cp gs://$B/probes2/x/wb_wg_ckpt.mjs $W/ -q
cd $W && timeout 1500 node wb_wg_ckpt.mjs https://rvm-agent-workbench.ruv.workers.dev/ $E/wb06-wb08.json 2>&1 | tail -80

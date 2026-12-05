. ~/.cargo/env; . ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp -r gs://$B/probes2/* ~/assess/probes/ -q; E=~/assess/evidence/lean-agentic
cd ~/assess/probes/la-diff && cargo build --release 2>&1 | grep -E '^error|Finished' 
cd ~/assess/probes/la-search2 && cargo build --release 2>&1 | grep -E '^error|Finished'
echo '(A (A (L (S 2) (L (V 0) (L (S 0) (V 1)))) (S 1)) (S 0))' | ~/assess/probes/la-diff/target/release/la-diff
cd /tmp && time python3 -I ~/assess/probes/la_diff.py ~/assess/probes/la-diff/target/release/la-diff $E 400000 | tee $E/la-diff.txt
cd /tmp && (time ~/assess/probes/la-search2/target/release/la-search2 11) 2>&1 | tee $E/la-search2.txt

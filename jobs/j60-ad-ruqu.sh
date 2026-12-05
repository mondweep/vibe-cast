. ~/.cargo/env; . ~/assess/venv/bin/activate; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp -r gs://$B/probes2/ad gs://$B/probes2/ruqu-probe gs://$B/probes2/ruqu_compare.py ~/assess/probes/ -q
# ---------- AI Defense
E=~/assess/evidence/aidefence; mkdir -p $E; cd ~/assess/probes/ad
npm init -y >/dev/null; npm i @claude-flow/aidefence@3.2.2 aidefence@3.2.1 > $E/npm-install.txt 2>&1; tail -3 $E/npm-install.txt
npm ls --all --json > $E/npm-tree.json 2>/dev/null; npm audit --json > $E/npm-audit.json 2>/dev/null; jq '.metadata.vulnerabilities' $E/npm-audit.json
python3 -I fetch_corpus.py $E/corpus.json
node ad_probe.mjs $E/corpus.json $E/ad-results.json 2>&1 | tee $E/ad-probe.txt | head -120
# AD-04 ruflo default mode: what does the hook do with a detected threat?
cd ~/assess/src/ruflo; ls ruflo/plugins/ruflo-aidefence; cat ruflo/plugins/ruflo-aidefence/commands/aidefence.md | head -60
grep -rnE "block(ing)?Mode|notify|mode.*(block|warn|notify)|AIDEFENCE_[A-Z_]+|exit\(2\)|permissionDecision|\"deny\"" ruflo/plugins/ruflo-aidefence v3/@claude-flow/aidefence/src 2>/dev/null | grep -v test | head -40
grep -rnE "aidefence|AIDefence" --include=*.json --include=*.js --include=*.ts --include=*.sh v3/@claude-flow/cli/src/hooks* ruflo/plugins/ruflo-aidefence/hooks* 2>/dev/null | head -20
find ruflo/plugins/ruflo-aidefence -type f | head -30
# ---------- ruQu
E=~/assess/evidence/ruqu; mkdir -p $E; mkdir -p ~/assess/probes/ruqu-run
cd ~/assess/probes/ruqu-probe && cargo build --release 2>&1 | grep -E '^error|Finished' -A8
P=~/assess/probes/ruqu-probe/target/release/ruqu-probe
for n in 25 30 32 33 40 100; do $P limit $n; done | tee $E/limits.txt
cd ~/assess/probes/ruqu-run && python3 -I ~/assess/probes/ruqu_compare.py $P 20 7 12 . 2>&1 | tee $E/compare-20q.txt
cd ~/assess/probes/ruqu-run && /usr/bin/time -v python3 -I ~/assess/probes/ruqu_compare.py $P 30 7 12 . 2>&1 | grep -vE '^\s+(Average|Socket|Signals|Swaps|File|Page|Voluntary|Involuntary|Minor|Major|Exit|Percent|System|User|Elapsed)' | tee $E/compare-30q.txt
for d in 4 8 12 20; do timeout 900 $P mps 100 7 $d; done 2>&1 | tee $E/mps-100q.txt
timeout 600 $P sv 100 7 4 /tmp/c100.txt /dev/null 2>&1 | tee $E/sv-100q.txt
cd ~/assess/src/ruqu && grep -rn "100 qubits\|1000 qubits\|million\|qubits" README.md | head -20 > $E/readme-qubit-claims.txt; cat $E/readme-qubit-claims.txt
npx -y @ruvector/ruqu@0.4.0 capabilities > $E/npm-capabilities.txt 2>&1; head -40 $E/npm-capabilities.txt
npx -y @ruvector/ruqu@0.4.0 simulate --qubits 26 > $E/npm-26q.txt 2>&1; tail -5 $E/npm-26q.txt

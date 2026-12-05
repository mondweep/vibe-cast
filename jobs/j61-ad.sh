set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp gs://$B/probes2/ad/ad_probe.mjs ~/assess/probes/ad/ -q
E=~/assess/evidence/aidefence; cd ~/assess/probes/ad
node ad_probe.mjs $E/corpus.json $E/ad-results.json 2>&1 | tee $E/ad-probe.txt | head -150
cd ~/assess/src/ruflo; P=plugins/ruflo-aidefence; ls $P; find $P -type f | head -30
cat $P/commands/aidefence.md | head -80
grep -rnE "block|notify|warn-only|mode|exit ?\(?2|permissionDecision|deny" $P --include=*.md --include=*.json --include=*.js --include=*.mjs --include=*.sh --include=*.ts | grep -v node_modules | head -40
grep -rnE "aidefence" v3/@claude-flow/cli/src --include=*.ts -l | head -10
grep -rnE "aidefence.*(block|notify|mode)|AIDEFENCE_(MODE|BLOCK)|blockOnThreat|block_on" v3 --include=*.ts --include=*.md --include=*.json | grep -v node_modules | head -30

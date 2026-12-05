. ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
E=~/assess/evidence/workbench; W=~/assess/probes/wb
gcloud storage cp gs://$B/probes2/x/wb_wg_ckpt.mjs $W/ -q
cd $W && timeout 1500 node wb_wg_ckpt.mjs https://rvm-agent-workbench.ruv.workers.dev/ $E/wb06-wb08.json 2>&1 | tail -60
# secrets scan
cd /tmp && curl -sSL -o gl.tgz https://github.com/gitleaks/gitleaks/releases/download/v8.24.3/gitleaks_8.24.3_linux_x64.tar.gz && tar xzf gl.tgz gitleaks && ./gitleaks version
for r in rvm qudag lean-agentic midstream ruqu; do ./gitleaks git ~/assess/src/$r --no-banner --report-format json --report-path $E/../static/gitleaks-$r.json --redact >/dev/null 2>&1; echo "$r gitleaks rc=$? findings=$(python3 -c "import json;print(len(json.load(open('$E/../static/gitleaks-$r.json'))))" 2>/dev/null)"; done | tee $E/../static/gitleaks-summary.txt
python3 - <<'P' | tee -a ~/assess/evidence/static/gitleaks-summary.txt
import json,glob,collections
for f in sorted(glob.glob('/home/assess/assess/evidence/static/gitleaks-*.json')):
    d=json.load(open(f)); c=collections.Counter(x['RuleID'] for x in d); print(f.split('/')[-1], dict(c.most_common(6)))
    for x in d[:5]: print('   ', x['RuleID'], x['File'][:80], x.get('StartLine'), x.get('Commit','')[:8])
P

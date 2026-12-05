E=~/assess/evidence/workbench
for f in relay-honest.log relay-evil.log; do echo "== $f"; wc -l $E/$f; head -40 $E/$f | cut -c1-250; done
jq -r '.commands[0:3][]|.cmd + " => " + .out' $E/relay-honest.json | head -20
jq '.netConfig' $E/relay-honest.json
pip show wisp-python 2>/dev/null | head -3; cd ~/assess/tools/wisp-server-python && git log -1 --format='%H %cI' && git diff --stat
grep -n "wisp\|Wisp" ~/assess/src/rvm/examples/agent-workbench/public/app.js | head -10
grep -rn "version\|v2\|extension" ~/assess/tools/wisp-server-python/README.md | head -10

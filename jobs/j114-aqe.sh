export PATH=$HOME/.npm-global/bin:$PATH
cd ~/assess/src
for r in rvm/examples/agent-workbench qudag/integrations midstream/AIMDS; do n=$(echo $r | tr / _); timeout 600 ~/.npm-global/bin/aqe security --sast -t ~/assess/src/$r -F json -o ~/assess/evidence/static/aqe2-$n.json > ~/assess/evidence/static/aqe2-$n.txt 2>&1; echo "$r aqe rc=$?"; python3 -c "
import json,collections;d=json.load(open('/home/assess/assess/evidence/static/aqe2-$n.json'))
f=d.get('findings') or d.get('sast',{}).get('findings') or d.get('results') or []
print(' findings:',len(f),dict(collections.Counter((x.get('severity'),x.get('type') or x.get('rule') or x.get('title')) for x in f).most_common(8)))" 2>&1 | tail -3; done | tee ~/assess/evidence/static/aqe2-summary.txt

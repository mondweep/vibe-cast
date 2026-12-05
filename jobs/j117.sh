python3 - <<'P' | tee ~/assess/evidence/static/aqe2-summary.txt
import json,glob,collections
for f in sorted(glob.glob('/home/assess/assess/evidence/static/aqe2-*.json')):
    d=json.load(open(f)); v=d.get('vulnerabilities',[])
    print(f.split('/')[-1], 'status=',d.get('status'), 'n=',len(v), dict(collections.Counter((x['severity'],x['type']) for x in v).most_common(8)))
P
echo; echo "j115:"; cat ~/assess/evidence/slean/leanchecker-builtin.txt

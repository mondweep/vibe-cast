for f in ~/assess/evidence/static/aqe2-*.txt; do echo "== $f"; head -c 1500 $f; done; python3 -c "
import json;d=json.load(open('/home/assess/assess/evidence/static/aqe2-midstream_AIMDS.json'));print(list(d.keys()) if isinstance(d,dict) else type(d)); print(json.dumps(d)[:1500])"

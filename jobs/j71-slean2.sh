. ~/.elan/env; . ~/assess/venv/bin/activate; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
mkdir -p ~/assess/probes/slean; gcloud storage cp -r gs://$B/probes2/slean/* ~/assess/probes/slean/ -q
E=~/assess/evidence/slean; cd ~/assess/src/slean
lake env lean ~/assess/probes/slean/Audit.lean 2>&1 | tee $E/sl02-axioms-all.txt | cut -c1-600
python3 -I ~/assess/probes/slean/mutants.py Slean/Library/ElementaryConservation.lean ~/assess/probes/slean
for k in Density Flux; do timeout 3000 lake env lean ~/assess/probes/slean/Mut$k.lean > $E/sl03-mut-$k.txt 2>&1; echo "Mut$k: $(grep -c '^.*error' $E/sl03-mut-$k.txt) errors for $(grep -c '^theorem' ~/assess/probes/slean/Mut$k.lean) mutants"; done | tee $E/sl03-summary.txt
time python3 -I ~/assess/probes/slean/completeness.py Slean/Library/ElementaryConservation.lean 14 | tee $E/sl05-completeness.txt
# SL-06 reproducibility
git stash list >/dev/null; cd engine && python3 -m slean.publish > $E/sl06-publish.txt 2>&1; echo "publish rc=$?"; cd .. && git diff --stat -- Slean/Library library | tee $E/sl06-diff.txt; git diff -- Slean/Library library | head -20; git checkout -- Slean/Library library 2>/dev/null
# SL-07
ls -la .github 2>&1; head -30 ci/check.yml
# SL-08/09 engine tests with bubblewrap installed
which bwrap; cd engine && (python3 -m pytest -q > $E/sl08-engine-tests.txt 2>&1 || python3 -m unittest discover -s tests > $E/sl08-engine-tests.txt 2>&1); tail -15 $E/sl08-engine-tests.txt
grep -nE "bwrap|--unshare|--ro-bind|--bind|--dev|--proc|share-net|unshare-net|sandbox-exec|refus" slean/codex_agent.py slean/isolation.py | head -40 | tee $E/sl09-sandbox-profile.txt
PATH=/usr/bin/nobwrap:/bin python3 - <<'P' 2>&1 | tail -5 | tee $E/sl09-no-bwrap.txt
import os, shutil, sys
sys.path.insert(0, ".")
os.environ["PATH"] = "/nonexistent"
print("bwrap visible:", shutil.which("bwrap"))
try:
    import slean.isolation as iso
    print([n for n in dir(iso) if not n.startswith("_")])
except Exception as e: print("import error", e)
P
# lean4checker
cd ~/assess/tools 2>/dev/null || mkdir -p ~/assess/tools && cd ~/assess/tools
[ -d lean4checker ] || git clone -q https://github.com/leanprover/lean4checker
cd lean4checker && TC=$(cat ~/assess/src/slean/lean-toolchain); git tag | grep -F "$(echo $TC | sed 's/.*://')" | head -3; git checkout -q "$(echo $TC | sed 's/.*://')" 2>/dev/null || echo "no matching tag; using default branch"; cp ~/assess/src/slean/lean-toolchain . ; timeout 1200 lake build > $E/lean4checker-build.txt 2>&1; echo "lean4checker build rc=$?"; tail -3 $E/lean4checker-build.txt
cd ~/assess/src/slean && timeout 1800 lake env ~/assess/tools/lean4checker/.lake/build/bin/lean4checker Slean > $E/lean4checker.txt 2>&1; echo "lean4checker rc=$?"; tail -10 $E/lean4checker.txt

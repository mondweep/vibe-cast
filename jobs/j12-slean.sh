. ~/.elan/env; E=~/assess/evidence/slean; mkdir -p $E; cd ~/assess/src/slean
cat lean-toolchain; ls
(time lake exe cache get 2>&1 || true) 2>&1 | tail -3
(time lake build) > $E/build.log 2>&1; echo "build rc=$?"; tail -5 $E/build.log; lean --version | tee $E/lean-version.txt
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
mkdir -p ~/assess/probes; gcloud storage cp -r gs://$B/probes/* ~/assess/probes/ -q
lake env lean ~/assess/probes/SleanAdversarial.lean > $E/adversarial.txt 2>&1; echo "adversarial rc=$?"; cat $E/adversarial.txt
lake env lean ~/assess/probes/SleanMustFail.lean > $E/mustfail.txt 2>&1; echo "mustfail rc=$? (must be nonzero)"; head -5 $E/mustfail.txt
python3 -I ~/assess/probes/slean_crosscheck.py Slean/Library/ElementaryConservation.lean | tee $E/crosscheck.txt | tail -5
grep -rnE '\b(sorry|admit|axiom|native_decide|implemented_by|extern|unsafe)\b' --include=*.lean . | grep -v '^./.lake' > $E/grep-trust.txt; wc -l $E/grep-trust.txt; head -30 $E/grep-trust.txt
ls .github/workflows ci 2>&1

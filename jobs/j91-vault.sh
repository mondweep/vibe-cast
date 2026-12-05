B=$(curl -s -H "Metadata-Flavor: Google" http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket); gcloud storage cp gs://$B/probes2/vault.exp ~/assess/probes/ -q
Q=~/assess/src/qudag/target/release/qudag
# QD-08 vault
V=~/assess/evidence/qudag/vault; mkdir -p $V; export HOME_BAK=$HOME
chmod +x ~/assess/probes/vault.exp; cd /tmp
~/assess/probes/vault.exp $Q 'Correct-Horse-9!' init --force > $V/init.txt 2>&1; echo "init rc=$?" >> $V/init.txt
~/assess/probes/vault.exp $Q 'Correct-Horse-9!' add probe-entry -u alice --generate > $V/add.txt 2>&1; echo "add rc=$?" >> $V/add.txt
~/assess/probes/vault.exp $Q 'Correct-Horse-9!' get probe-entry --show > $V/get-right.txt 2>&1; echo "get(right pw) rc=$?" >> $V/get-right.txt
~/assess/probes/vault.exp $Q 'wrong-password' get probe-entry --show > $V/get-wrong.txt 2>&1; echo "get(wrong pw) rc=$?" >> $V/get-wrong.txt
tail -n 6 $V/*.txt
find ~/.qudag ~/.config/qudag ~/.local/share/qudag -type f 2>/dev/null | tee $V/files.txt
for f in $(cat $V/files.txt); do echo "== $f"; strings -n 6 $f | grep -iE 'alice|probe-entry|Correct-Horse|argon|m=|t=|p=' | head; done | tee $V/strings.txt
for f in $(cat $V/files.txt); do echo "== $f"; ls -l $f; head -c 300 $f | xxd | head -8; done | tee $V/files-hex.txt
grep -iE "password|error|decrypt|fail|alice" $V/get-wrong.txt | head

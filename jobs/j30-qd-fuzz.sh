. ~/.cargo/env
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp -r gs://$B/probes2/qd-fuzz ~/assess/probes/ -q
E=~/assess/evidence/qudag/fuzz; mkdir -p $E
cd ~/assess/src/qudag/fuzz && cargo +nightly fuzz build -O 2>&1 | grep -E '^error|warning: unused|Finished' | head -20; cargo +nightly fuzz list | tee $E/existing-targets.txt
cd ~/assess/probes/qd-fuzz && cargo +nightly fuzz build -O 2>&1 | grep -E '^error|Finished' -A5 | head -40; cargo +nightly fuzz list | tee $E/new-targets.txt
T=7200
for t in $(cat $E/existing-targets.txt); do (cd ~/assess/src/qudag/fuzz && timeout $((T+600)) cargo +nightly fuzz run -O $t -- -max_total_time=$T -max_len=65536 -rss_limit_mb=4096 > $E/existing-$t.log 2>&1; echo "$t rc=$?" >> $E/rc.txt) & done
for t in $(cat $E/new-targets.txt); do (cd ~/assess/probes/qd-fuzz && timeout $((T+600)) cargo +nightly fuzz run -O $t -- -max_total_time=$T -max_len=65536 -rss_limit_mb=4096 > $E/new-$t.log 2>&1; echo "$t rc=$?" >> $E/rc.txt) & done
wait
cat $E/rc.txt
for f in $E/*.log; do echo "== $f"; grep -E '^#[0-9]+.*(DONE|pulse)|SUMMARY|panicked|ERROR: libFuzzer|Test unit written|stat::number_of_executed_units' $f | tail -4; done
for d in ~/assess/src/qudag/fuzz ~/assess/probes/qd-fuzz; do find $d/artifacts -type f 2>/dev/null; done | tee $E/artifacts.txt
mkdir -p $E/artifacts; for f in $(cat $E/artifacts.txt); do cp $f $E/artifacts/$(basename $(dirname $f))-$(basename $f); done

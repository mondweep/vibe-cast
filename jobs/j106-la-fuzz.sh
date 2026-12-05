B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
P=~/assess/probes; rm -rf $P/la-fuzz; gcloud storage cp -r gs://$B/probes2/x/la-fuzz $P/ -q
LS=~/assess/src/lean-agentic/leanr-syntax; sed -i "s|LEANR_SYNTAX|$LS|" $P/la-fuzz/fuzz/Cargo.toml $P/la-fuzz/nest/Cargo.toml
E=~/assess/evidence/lean-agentic; mkdir -p $E/la10
cd $P/la-fuzz/nest && cargo build --release -q 2>&1 | tail -3; ./target/release/la-nest 2>&1 | tee $E/la10/nesting.txt
cd $P/la-fuzz && mkdir -p corpus && printf 'def x : Nat := 0\n' > corpus/a && printf 'theorem t (A : Type) (x : A) : A := fun y => x\n' > corpus/b && printf 'inductive N | z : N | s : N -> N\n' > corpus/c
cd $P/la-fuzz && timeout 2100 cargo +nightly fuzz run --fuzz-dir fuzz parse corpus -- -max_total_time=1800 -fork=6 -ignore_crashes=1 -max_len=4096 -rss_limit_mb=4096 > $E/la10/fuzz.log 2>&1; echo "fuzz rc=$?" | tee -a $E/la10/fuzz.log
tail -5 $E/la10/fuzz.log; ls fuzz/artifacts/parse 2>/dev/null | head; ls fuzz/artifacts/parse 2>/dev/null | wc -l | sed 's/^/crash artifacts: /' | tee -a $E/la10/fuzz.log
for f in $(ls fuzz/artifacts/parse 2>/dev/null | head -3); do echo "== $f"; timeout 60 cargo +nightly fuzz run --fuzz-dir fuzz parse fuzz/artifacts/parse/$f 2>&1 | grep -E "panicked|overflow|ERROR|SUMMARY" | head -3; done | tee $E/la10/crash-triage.txt
mkdir -p $E/la10/artifacts && cp fuzz/artifacts/parse/* $E/la10/artifacts/ 2>/dev/null; true

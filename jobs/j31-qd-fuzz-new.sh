. ~/.cargo/env
E=~/assess/evidence/qudag/fuzz; mkdir -p $E; cd ~/assess/probes/qd-fuzz
cat > Cargo.toml <<'T'
[package]
name = "qd-fuzz-root"
version = "0.0.0"
edition = "2021"
[lib]
path = "lib.rs"
[workspace]
T
touch lib.rs
cargo +nightly fuzz build -O 2>&1 | grep -E '^error|Finished' -A7 | head -60
cargo +nightly fuzz list | tee $E/new-targets.txt
T=7200
for t in $(cat $E/new-targets.txt); do (timeout $((T+600)) cargo +nightly fuzz run -O $t -- -max_total_time=$T -max_len=65536 -rss_limit_mb=4096 > $E/new-$t.log 2>&1; echo "$t rc=$?" >> $E/rc-new.txt) & done
wait
cat $E/rc-new.txt
for f in $E/new-*.log; do echo "== $f"; grep -E 'DONE|SUMMARY|panicked|ERROR: libFuzzer|Test unit written|stat::number_of_executed_units' $f | tail -4; done
find fuzz/artifacts -type f | tee $E/artifacts-new.txt
for f in $(cat $E/artifacts-new.txt); do t=$(basename $(dirname $f)); timeout 600 cargo +nightly fuzz tmin -O $t $f > $E/tmin-$t-$(basename $f).log 2>&1; done
mkdir -p $E/artifacts; cp -r fuzz/artifacts/* $E/artifacts/ 2>/dev/null; ls -R $E/artifacts | head -40

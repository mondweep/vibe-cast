. ~/.cargo/env; E=~/assess/evidence/lean-agentic; mkdir -p $E; cd ~/assess/src/lean-agentic
cat Cargo.toml | head -40
(time cargo build --workspace --release --all-targets --keep-going) > $E/build.log 2>&1; echo "build rc=$?"; grep -cE '^error' $E/build.log; grep -E '^error: could not compile' $E/build.log
(time cargo test --workspace --release --no-fail-fast --keep-going) > $E/test.log 2>&1; echo "test rc=$?"; grep -E '^test result|could not compile' $E/test.log | sort | uniq -c
cargo audit --json > $E/audit.json 2>/dev/null; jq -r '.vulnerabilities.list[]|"\(.advisory.id) \(.package.name) \(.package.version)"' $E/audit.json
cargo clippy --workspace --all-targets --keep-going -- -W clippy::pedantic -W clippy::unwrap_used -W clippy::indexing_slicing -W clippy::arithmetic_side_effects > $E/clippy.log 2>&1; grep -oE '^(warning|error): [^`]*' $E/clippy.log | sort | uniq -c | sort -rn | head -15
# probes
mkdir -p ~/assess/probes; cd ~/assess/probes; gcloud storage cp -r gs://$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)/probes/* . -q
ls
cd la-false && cargo run --release 2>&1 | tee $E/la-false.txt | tail -8
cd ../la-search && cargo run --release 2>&1 | tee $E/la-search.txt | tail -15

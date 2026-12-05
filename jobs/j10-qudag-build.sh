. ~/.cargo/env; E=~/assess/evidence/qudag; mkdir -p $E; cd ~/assess/src/qudag
ls; cat Cargo.toml | head -60
(time cargo build --workspace --release --all-targets) > $E/build.log 2>&1; echo "build rc=$?"; tail -5 $E/build.log
(time cargo test --workspace --release --no-fail-fast) > $E/test.log 2>&1; echo "test rc=$?"; grep -E '^test result|FAILED|panicked|error(\[|:)' $E/test.log | sort | uniq -c | sort -rn | head -40
cargo audit --json > $E/audit.json 2>/dev/null; jq -r '.vulnerabilities.list[]|"\(.advisory.id) \(.package.name) \(.package.version) \(.advisory.title)"' $E/audit.json; jq -r '.warnings|to_entries[]|.value[]|"\(.kind) \(.advisory.id // "-") \(.package.name) \(.package.version)"' $E/audit.json | sort -u
cargo deny check > $E/deny.log 2>&1; echo "deny rc=$?"; grep -E '^(error|warning)\[' $E/deny.log | sort | uniq -c | head -30
cargo clippy --workspace --all-targets -- -W clippy::pedantic -W clippy::unwrap_used -W clippy::indexing_slicing -W clippy::arithmetic_side_effects > $E/clippy.log 2>&1; echo "clippy rc=$?"; grep -oE '^(warning|error): [^`]*' $E/clippy.log | sort | uniq -c | sort -rn | head -25

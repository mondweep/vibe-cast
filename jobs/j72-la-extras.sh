. ~/.cargo/env; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
mkdir -p ~/assess/probes/la-extras; gcloud storage cp -r gs://$B/probes2/la-extras/* ~/assess/probes/la-extras/ -q
E=~/assess/evidence/lean-agentic; S=~/assess/src/lean-agentic; P=~/assess/probes/la-extras
cp $S/examples/ed25519_proof_signing.rs $P/src/ex_ed25519.rs
sed 's/hasher\.finish()$/hasher.finish() \& 0xFFFF \/\/ PROBE CHANGE: truncated to 16 bits/' $S/leanr-theorems/src/hashcons_confluence.rs > $P/src/hc16.rs; grep -n "PROBE CHANGE" $P/src/hc16.rs
cd $P && cargo build --release 2>&1 | grep -E '^error|Finished' -A8 | head -40
./target/release/la-extras 2>&1 | tee $E/la-extras.txt
# LA-08 build/test summary
grep -E '^test result' $E/test.log | awk '{p+=$4; f+=$6} END {print "tests passed", p, "failed", f}'; grep -E '^error: could not compile' $E/build.log | sort | uniq -c
# LA-09 npm lean-agentic: does prove/check call a type checker?
mkdir -p /tmp/lanpm && cd /tmp/lanpm && npm init -y >/dev/null && npm i lean-agentic > $E/npm-install.txt 2>&1; npm view lean-agentic version dist.integrity > $E/npm-version.txt; cat $E/npm-version.txt
ls node_modules/lean-agentic node_modules/lean-agentic/dist 2>/dev/null | head -30; jq '{main,exports,bin}' node_modules/lean-agentic/package.json
node -e "const m=require('lean-agentic'); console.log(Object.keys(m))" 2>&1 | head -5 | tee $E/npm-exports.txt
grep -rnoE "(prove|check|verify|typeCheck|type_check)[A-Za-z]*\s*\(" node_modules/lean-agentic/dist/*.js 2>/dev/null | sort | uniq -c | sort -rn | head -20
# LA-10 fuzz leanr-syntax parsing (cargo-fuzz quick target)
mkdir -p ~/assess/probes/la-fuzz/fuzz/fuzz_targets && cd ~/assess/probes/la-fuzz
printf '[package]\nname="la-fuzz-root"\nversion="0.0.0"\nedition="2021"\n[lib]\npath="lib.rs"\n[workspace]\n' > Cargo.toml; touch lib.rs
grep -n "pub fn parse\|pub fn new\|pub struct Parser\|pub fn lex\|pub fn tokenize" $S/leanr-syntax/src/*.rs | head

. ~/.cargo/env; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
mkdir -p ~/assess/probes/nostr; gcloud storage cp gs://$B/probes2/nostr/forge.mjs ~/assess/probes/nostr/ -q
E=~/assess/evidence/qudag; S=~/assess/src/qudag
# QD-14 Nostr
cd $S/integrations/ruflo-nostr && npm ci > /dev/null 2>&1 || npm i > /dev/null 2>&1; node --test test.mjs 2>&1 | tail -8 | tee $E/nostr-own-tests.txt
cp ~/assess/probes/nostr/forge.mjs . && node forge.mjs $PWD 2>&1 | tee $E/qd14-nostr-forge.txt; rm forge.mjs
npm audit --json 2>/dev/null | jq -c .metadata.vulnerabilities | tee $E/nostr-npm-audit.txt
# QD-13 reachability: who pulls in each advisory crate
cd $S; for c in curve25519-dalek libz-sys pqcrypto-mldsa pqcrypto-mlkem quinn-udp snow url; do echo "=== $c"; cargo tree -i $c -e normal --workspace 2>&1 | head -14; done > $E/qd13-cargo-tree.txt 2>&1; grep -c . $E/qd13-cargo-tree.txt
jq -r '.vulnerabilities.list[]|"\(.advisory.id) \(.package.name) \(.package.version) | \(.advisory.title)"' $E/audit.json | tee $E/qd13-advisories.txt
jq -r '.vulnerabilities.list[]|select(.package.name=="pqcrypto-mldsa")|.advisory.description' $E/audit.json | head -30
grep -rn "curve25519_dalek_backend\|simd_avx512\|nightly" ~/.cargo/registry/src/*/curve25519-dalek-4.1.3/build.rs 2>/dev/null | head -8
# QD-17 MCP install pinning
grep -rnE '"qudag-mcp|npx -y [a-z@/.-]*(qudag|ruflo|claude-flow)[a-z@/.-]*|"command": ?"npx"|@latest|@alpha' $S/README.md $S/qudag-mcp/README.md $S/.mcp.json $S/claude-flow 2>/dev/null | head -20 | tee $E/qd17-mcp-pinning.txt
grep -rnE 'claude mcp add|npx (-y )?(ruflo|claude-flow|qudag)[@a-z0-9.-]*' ~/assess/src/ruflo/README.md | head -10 | tee -a $E/qd17-mcp-pinning.txt
# QD-11 benches: README performance tables vs criterion
grep -nE '\| *(ML-KEM|ML-DSA|BLAKE3|Key ?gen|Encaps|Decaps|Sign|Verif)[^|]*\|[^|]*(ms|µs|us|ns)' $S/README.md | head -20 | tee $E/qd11-readme-perf.txt
ls $S/core/crypto/benches
cd $S/core/crypto && timeout 2400 cargo bench --bench $(ls benches | grep -iE 'ml_kem|mlkem|kem' | head -1 | sed 's/\.rs$//') -- --warm-up-time 1 --measurement-time 3 2>&1 | grep -E 'time:|^[a-zA-Z_/ -]+$' | head -40 | tee $E/qd11-bench-kem.txt
cd $S/core/crypto && timeout 2400 cargo bench --bench $(ls benches | grep -iE 'ml_dsa|mldsa|dsa|sign' | head -1 | sed 's/\.rs$//') -- --warm-up-time 1 --measurement-time 3 2>&1 | grep -E 'time:|^[a-zA-Z_/ -]+$' | head -40 | tee $E/qd11-bench-dsa.txt
# QD-15 CNSA 2.0 alignment
grep -rnoE 'MlKem(512|768|1024)|ml_kem::(MlKem512|MlKem768|MlKem1024)|mldsa(44|65|87)|ML_DSA_(44|65|87)' $S/core/crypto/src | awk -F: '{print $NF}' | sort | uniq -c | tee $E/qd15-paramsets.txt

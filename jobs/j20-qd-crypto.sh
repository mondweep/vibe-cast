. ~/.cargo/env; . ~/assess/venv/bin/activate; set -x
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
mkdir -p ~/assess/probes; gcloud storage cp -r gs://$B/probes2/* ~/assess/probes/ -q
E=~/assess/evidence/qudag; mkdir -p $E
grep -A12 '^\[features\]' ~/.cargo/registry/src/*/pqcrypto-mldsa-0.1*/Cargo.toml | head -20
cd ~/assess/probes/qudag-kat && cargo build --release 2>&1 | tail -2
cd ~/assess/probes/mldsa-clean && cargo build --release --target-dir t-clean 2>&1 | tail -2 && RUSTFLAGS="-C target-cpu=native" cargo build --release --features avx2 --target-dir t-avx2 2>&1 | tail -2
cd /tmp && python3 -I ~/assess/probes/qudag_interop.py ~/assess/probes/qudag-kat/target/release/qudag-kat | tee $E/interop.txt
cd ~/assess && [ -d acvp ] || (git clone --depth 1 --filter=blob:none --sparse https://github.com/usnistgov/ACVP-Server acvp && cd acvp && git sparse-checkout set gen-val/json-files/ML-KEM-encapDecap-FIPS203 gen-val/json-files/ML-DSA-sigVer-FIPS204 && git rev-parse HEAD > $E/acvp-commit.txt)
cd /tmp && python3 -I ~/assess/probes/acvp_check.py ~/assess/acvp/gen-val/json-files ~/assess/probes/qudag-kat/target/release/qudag-kat ~/assess/probes/mldsa-clean/t-clean/release/mldsa-clean ~/assess/probes/mldsa-clean/t-avx2/release/mldsa-clean $E | tee $E/acvp.txt
cd /tmp && python3 -I ~/assess/probes/hint_malleability.py ~/assess/probes/qudag-kat/target/release/qudag-kat ~/assess/probes/mldsa-clean/t-clean/release/mldsa-clean ~/assess/probes/mldsa-clean/t-avx2/release/mldsa-clean | tee $E/hint-malleability.txt
cd ~/assess/src/qudag && cargo build --release -p qudag-cli 2>&1 | tail -2; ls target/release/ | grep -i qudag
cd /tmp && timeout 300 python3 -I ~/assess/probes/mcp_probe.py ~/assess/src/qudag/target/release/qudag $E | tee $E/mcp-probe.txt

. ~/.cargo/env; . ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
gcloud storage cp -r gs://$B/probes2/* ~/assess/probes/ -q; E=~/assess/evidence/qudag
cd ~/assess/probes/mldsa-clean && rm -rf t-clean t-avx2 && cargo build --release --target-dir t-clean 2>&1 | tail -3 && RUSTFLAGS="-C target-cpu=native" cargo build --release --features avx2 --target-dir t-avx2 2>&1 | tail -2
cd /tmp && python3 -I ~/assess/probes/acvp_check.py ~/assess/acvp/gen-val/json-files ~/assess/probes/qudag-kat/target/release/qudag-kat ~/assess/probes/mldsa-clean/t-clean/release/mldsa-clean ~/assess/probes/mldsa-clean/t-avx2/release/mldsa-clean $E | tee $E/acvp.txt
python3 -I ~/assess/probes/hint_malleability.py ~/assess/probes/qudag-kat/target/release/qudag-kat ~/assess/probes/mldsa-clean/t-clean/release/mldsa-clean ~/assess/probes/mldsa-clean/t-avx2/release/mldsa-clean | tee $E/hint-malleability.txt
jq '.mldsa65_sigver' $E/acvp-results.json | head -60

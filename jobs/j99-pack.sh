. ~/assess/venv/bin/activate
B=$(curl -s -H 'Metadata-Flavor: Google' http://metadata.google.internal/computeMetadata/v1/instance/attributes/bucket)
cd ~/assess
python3 - <<'P' > evidence/env.json
import json,subprocess as s
def r(c):
    try: return s.run(c,shell=True,capture_output=True,text=True,timeout=60).stdout.strip()
    except Exception as e: return str(e)
print(json.dumps({k:r(v) for k,v in {
 "os":"lsb_release -ds","kernel":"uname -r","cpu":"lscpu | grep 'Model name' | sed 's/.*: *//'","vcpus":"nproc",
 "cpu_flags_avx":"grep -o -w 'avx2\\|avx512f' /proc/cpuinfo | sort -u | tr '\\n' ' '","mem":"free -g | awk '/Mem/{print $2\" GB\"}'",
 "rustc":"rustc --version","rustc_nightly":"rustc +nightly --version","cargo_audit":"cargo audit --version","cargo_fuzz":"cargo fuzz --version",
 "node":"node -v","python":"python3 --version","lean":"~/.elan/bin/lean --version","semgrep":"semgrep --version","codeql":"~/assess/tools/codeql/codeql version 2>/dev/null | head -1",
 "playwright":"cd ~/assess/probes/wb && npx playwright --version","qiskit_aer":"python3 -c 'import qiskit_aer;print(qiskit_aer.__version__)'",
 "docker":"docker --version","ak":"ak --version 2>/dev/null","agentic_qe":"aqe --version 2>/dev/null"}.items()},indent=1))
P
cat evidence/env.json | head -30
find evidence -type f -size +20M -printf '%s %p\n' | sort -rn | head
cd evidence && find . -type f ! -name MANIFEST.sha256 -size -20M -print0 | sort -z | xargs -0 sha256sum > MANIFEST.sha256; cd ..
tar czf /tmp/evidence.tgz --exclude='*/corpus/*' --exclude='*/artifacts-big/*' $(cd ~/assess && find evidence -type f -size +20M | sed 's/^/--exclude=/') evidence reports 2>/dev/null
ls -la /tmp/evidence.tgz; gcloud storage cp /tmp/evidence.tgz gs://$B/out/evidence-partial.tgz -q

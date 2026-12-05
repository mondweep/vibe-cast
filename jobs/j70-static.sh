. ~/.cargo/env; export PATH=$HOME/.local/bin:$HOME/.npm-global/bin:$PATH; set -x
S=~/assess/src; E=~/assess/evidence/static; mkdir -p $E
semgrep --version; ~/codeql/codeql version | head -1; grep -i rust ~/assess/evidence/codeql-languages.txt || echo "CodeQL: no Rust extractor in this bundle"
for r in qudag lean-agentic rvm/examples/agent-workbench midstream ruqu ruflo/v3/@claude-flow/aidefence; do n=$(echo $r | tr '/@' '__');
  timeout 1800 semgrep --config p/rust --config p/secrets --config p/javascript --config p/typescript --metrics=off --json -q --exclude archive --exclude node_modules --exclude target $S/$r > $E/semgrep-$n.json 2>$E/semgrep-$n.err
  echo "$r: $(jq '.results|length' $E/semgrep-$n.json) findings; by rule: $(jq -r '[.results[].check_id|split(".")|.[-1]]|group_by(.)|map("\(.[0])=\(length)")|join(", ")' $E/semgrep-$n.json | cut -c1-600)"
done | tee $E/semgrep-summary.txt
# CodeQL JS/TS
for r in rvm/examples/agent-workbench midstream/AIMDS ruflo/v3/@claude-flow/aidefence; do n=$(echo $r | tr '/@' '__'); [ -d $S/$r ] || { echo "missing $r"; continue; }
  rm -rf /tmp/cq-$n; timeout 2400 ~/codeql/codeql database create /tmp/cq-$n --language=javascript-typescript --source-root $S/$r --overwrite -q > $E/codeql-$n-create.log 2>&1
  timeout 2400 ~/codeql/codeql database analyze /tmp/cq-$n codeql/javascript-queries:codeql-suites/javascript-security-extended.qls --format=sarif-latest --output=$E/codeql-$n.sarif -q > $E/codeql-$n-analyze.log 2>&1
  echo "$r: $(jq '[.runs[].results[]]|length' $E/codeql-$n.sarif 2>/dev/null) codeql results: $(jq -r '[.runs[].results[].ruleId]|group_by(.)|map("\(.[0])=\(length)")|join(", ")' $E/codeql-$n.sarif 2>/dev/null)"
done | tee $E/codeql-summary.txt
# npm audit (per package with a lockfile)
for d in $S/rvm/examples/agent-workbench $S/qudag/qudag-npm $S/midstream/AIMDS $S/lean-agentic $S/ruqu; do [ -f $d/package-lock.json ] && (cd $d && echo "$d: $(npm audit --json 2>/dev/null | jq -c .metadata.vulnerabilities)"); done | tee $E/npm-audit-summary.txt
find $S/qudag/integrations -name package.json -not -path '*/node_modules/*' | head -10 | tee $E/qudag-integrations-packages.txt
# aqe SAST (JS/TS only)
for d in rvm/examples/agent-workbench qudag/integrations midstream/AIMDS; do (cd $S/$d && timeout 900 aqe security --sast --json > $E/aqe-$(echo $d|tr / _).json 2>&1; echo "$d aqe rc=$? $(head -c 600 $E/aqe-$(echo $d|tr / _).json)"); done | tee $E/aqe-summary.txt
# geiger
(cd $S/qudag/core/crypto && timeout 1800 cargo geiger --output-format Ratio > $E/geiger-qudag-crypto.txt 2>&1; tail -30 $E/geiger-qudag-crypto.txt)
(cd $S/lean-agentic/lean-agentic && timeout 1800 cargo geiger --output-format Ratio > $E/geiger-lean-agentic.txt 2>&1; tail -15 $E/geiger-lean-agentic.txt)
# lean-agentic + qudag unsafe/unwrap counts (non-test, non-archive)
for r in qudag lean-agentic; do echo "$r unsafe blocks: $(grep -rn 'unsafe ' --include=*.rs $S/$r | grep -v '/archive/\|/tests/\|/target/' | wc -l), unwrap/expect: $(grep -rnE '\.unwrap\(\)|\.expect\(' --include=*.rs $S/$r | grep -v '/archive/\|/tests/\|/target/\|#\[test\]' | wc -l)"; done | tee $E/counts.txt
# Miri (QD-10)
(cd $S/qudag && timeout 3600 cargo +nightly miri test -p qudag-dag --lib > $E/miri-qudag-dag.log 2>&1; echo "miri dag rc=$?"; grep -E 'test result|Undefined Behavior|error: unsupported|^error' $E/miri-qudag-dag.log | sort | uniq -c | head -20)
(cd $S/qudag && timeout 3600 cargo +nightly miri test -p qudag-crypto --lib > $E/miri-qudag-crypto.log 2>&1; echo "miri crypto rc=$?"; grep -E 'test result|Undefined Behavior|unsupported operation|can.t call foreign function|^error' $E/miri-qudag-crypto.log | sort | uniq -c | head -20)

E=~/assess/evidence/static; for f in semgrep-summary.txt codeql-summary.txt npm-audit-summary.txt aqe-summary.txt counts.txt; do echo "=== $f"; head -60 $E/$f | cut -c1-220; done
echo "=== geiger"; tail -5 $E/geiger-qudag-crypto.txt; tail -5 $E/geiger-lean-agentic.txt

export PATH=$HOME/.npm-global/bin:$PATH; E=~/assess/evidence/agentic; mkdir -p $E
ak --version; ak run --help 2>&1 | tee $E/ak-run-help.txt | head -60
which claude codex 2>&1; claude --version 2>&1 | head -2; (timeout 20 claude -p "say ok" 2>&1 | head -3) | tee $E/claude-login-check.txt
T=$(grep -oE '^\s+(security|review|audit|security-review)[a-z-]*' $E/ak-run-help.txt | head -1 | tr -d ' '); echo "template: $T"
cd ~/assess/src/qudag && timeout 120 ak run ${T:-security} "$PWD" --dry-run 2>&1 | tee $E/ak-run-dryrun-qudag.txt | head -40
aqe --version; aqe --help 2>&1 | head -40 | tee $E/aqe-help.txt

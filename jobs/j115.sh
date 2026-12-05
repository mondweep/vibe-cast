export PATH=$HOME/.elan/bin:$PATH
E=~/assess/evidence/slean; cd ~/assess/src/slean; LC=$(ls ~/.elan/toolchains/*v4.34.1*/bin/leanchecker)
for args in "--fresh Slean" "Slean.DoesNotExist" "--help"; do echo "== leanchecker $args"; s=$(date +%s); timeout 2400 lake env $LC $args 2>&1 | tail -8; echo "rc=${PIPESTATUS[0]} secs=$(( $(date +%s)-s ))"; done | tee $E/leanchecker-builtin.txt

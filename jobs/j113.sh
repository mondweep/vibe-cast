export PATH=$HOME/.elan/bin:$PATH
E=~/assess/evidence/slean; cd ~/assess/src/slean; LC=$(ls ~/.elan/toolchains/*v4.34.1*/bin/leanchecker)
lake env printenv LEAN_PATH | tr : '\n' | head; $LC 2>&1 | head -20
for args in "Slean" "--fresh Slean" "Slean.Basic"; do echo "== $args"; ( time timeout 2400 lake env $LC $args ) 2>&1 | tail -6; done | tee $E/leanchecker-builtin.txt

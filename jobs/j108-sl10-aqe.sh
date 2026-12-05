export PATH=$HOME/.elan/bin:$PATH
E=~/assess/evidence/slean; T=~/assess/tools/lean4checker; S=~/assess/src/slean
cat $S/lean-toolchain; cd $T && git fetch -q --all --tags 2>&1 | tail -1; git branch -a | head; git tag | tail -5
git checkout -q master 2>/dev/null || git checkout -q main; git log -1 --oneline; cp $S/lean-toolchain ./lean-toolchain; (lake build 2>&1 | tail -5) | tee $E/lean4checker-build2.txt
if [ -x .lake/build/bin/lean4checker ]; then cd $S && timeout 3000 lake env $T/.lake/build/bin/lean4checker --fresh Slean 2>&1 | tail -20 | tee $E/lean4checker2.txt; echo "rc=${PIPESTATUS[0]}" | tee -a $E/lean4checker2.txt; fi
echo "== aqe"; A=$(ls -d ~/.npm-global/bin ~/.local/bin /usr/local/bin 2>/dev/null | xargs -I{} sh -c 'ls {}/aqe 2>/dev/null'); echo "aqe at: $A"; AQE=${A:-"npx -y agentic-qe@3.15.25"}
$AQE --version; $AQE security --help 2>&1 | head -25
for r in rvm/examples/agent-workbench qudag/integrations midstream/AIMDS; do n=$(echo $r | tr / _); (cd ~/assess/src/$r && timeout 600 $AQE security --sast . > ~/assess/evidence/static/aqe2-$n.txt 2>&1; echo "$r aqe rc=$?"); tail -15 ~/assess/evidence/static/aqe2-$n.txt; done | tee ~/assess/evidence/static/aqe2-summary.txt

set -x
cd ~/assess/src
for r in ruvnet/midstream ruvnet/ruflo ruvnet/ruqu ruvnet/ruvector; do d=$(basename $r); [ -d $d ] || git clone https://github.com/$r $d; echo "$r $(git -C $d rev-parse HEAD) $(git -C $d log -1 --format=%cI)" >> ~/assess/evidence/commits.txt; done
cat ~/assess/evidence/commits.txt
for p in aidefence @claude-flow/aidefence aidefense @ruvector/ruqu @ruvector/ruqu-wasm qudag-mcp lean-agentic; do echo "$p $(npm view $p version dist.integrity repository.url 2>/dev/null | tr '\n' ' ')"; done | tee ~/assess/evidence/npm-pins.txt
ls ruqu ruvector | head -80; ls ruvector/crates | grep -i ruqu
ls midstream; ls ruflo; find ruflo -maxdepth 4 -iname '*aidefen*' | head

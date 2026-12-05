set -x
mkdir -p ~/assess/src ~/assess/evidence; cd ~/assess/src
for r in ruvnet/qudag agenticsorg/lean-agentic romainsimon/slean ruvnet/rvm pacphi/agentic-kit; do
  d=$(basename $r); [ -d $d ] || git clone https://github.com/$r $d
  echo "$r $(git -C $d rev-parse HEAD) $(git -C $d log -1 --format=%cI)"
done | tee ~/assess/evidence/commits.txt
for p in qudag:b534668 lean-agentic:a8b10e8 slean:f7f57a5 rvm:257d0b7; do d=${p%%:*}; c=${p##*:}; echo "$d baseline $c; commits since: $(git -C $d rev-list --count $c..HEAD 2>&1)"; done | tee -a ~/assess/evidence/commits.txt

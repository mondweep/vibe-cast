E=~/assess/evidence
echo "== ruqu"; ls $E/ruqu; cat $E/ruqu/compare-30q.txt | grep -vE "^\s+(Command|Maximum resident)" | head -20; grep -h "Maximum resident\|Elapsed" $E/ruqu/compare-30q.txt; for f in $E/ruqu/mps*; do echo "-- $f"; tail -8 $f; done
echo "== qd14"; tail -25 $E/qudag/qd14-nostr-forge.txt
echo "== qd11"; cat $E/qudag/qd11-bench-kem.txt | head -20; cat $E/qudag/qd11-bench-dsa.txt | head -20; head -20 $E/qudag/qd11-readme-perf.txt
echo "== qd13"; head -20 $E/qudag/qd13-advisories.txt
echo "== fuzz"; ls $E/qudag/fuzz; tail -3 $E/qudag/fuzz/*.log 2>/dev/null | cut -c1-200 | tail -40

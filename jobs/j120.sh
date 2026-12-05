ls -la ~/assess/evidence/agentic/ | grep review; pgrep -u assess -af claude | cut -c1-80; date
F=~/assess/evidence/qudag/fuzz; cat $F/rc.txt | tail -10; ls $F; for f in $F/new-*.log; do echo "$(basename $f): $(grep -cE 'ERROR: |SUMMARY: |panicked' $f) crash-lines; $(tail -1 $f | cut -c1-90)"; done
ls ~/assess/probes/qd-fuzz/fuzz/artifacts/*/ 2>/dev/null | head -20
tail -4 ~/assess/evidence/lean-agentic/la10/fuzz.log 2>/dev/null

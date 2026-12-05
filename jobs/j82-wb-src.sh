cd ~/assess/src/rvm/examples/agent-workbench; ls
grep -rln "guest network offline" . 2>/dev/null | head
F=$(grep -rln "guest network offline" . 2>/dev/null | grep -v node_modules | head -1); echo "FILE $F"
[ -n "$F" ] && grep -n -B30 -A10 "guest network offline" "$F" | head -120

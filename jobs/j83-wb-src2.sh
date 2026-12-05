cd ~/assess/src/rvm/examples/agent-workbench/node_modules/unkernel/dist
grep -n -B40 -A8 "guest network offline" web.mjs | head -90
echo ======; grep -n "wisp" _chunks/core.mjs | head -30
echo ======; grep -rn "proxy\b\|#proxy\|localStorage" ../../../public/*.js ../../../public/*.mjs 2>/dev/null | head -20

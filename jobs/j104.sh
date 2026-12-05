W=~/assess/src/rvm/examples/agent-workbench/public
wc -l $W/checkpoint.js $W/wireguard.js; cat $W/checkpoint.js | head -120
echo ======WG; grep -nE "export|function|fetch|WebSocket|RTC|peer|key|relay|url" $W/wireguard.js | head -60
echo ======P; grep -nE "pub fn|pub struct|impl" ~/assess/src/lean-agentic/leanr-syntax/src/*.rs | head -30; cat ~/assess/src/lean-agentic/leanr-syntax/Cargo.toml

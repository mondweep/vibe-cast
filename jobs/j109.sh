W=~/assess/src/rvm/examples/agent-workbench/public
grep -nE 'id="(wireguard|wg|memory|network|checkpoint)[^"]*"|data-page|<section' $W/index.html | head -30; grep -nE "wireguard|wg-panel|panel = |getElementById\(\"wg" $W/wireguard.js | head -8; grep -nE "location.hash|hashchange|pages\s*=|route" $W/app.js | head -15; grep -n "\"checkpoint\"\|#checkpoint\|saveCheckpoint(" $W/*.js | head
ls ~/.elan/toolchains/*/bin/ | head -20

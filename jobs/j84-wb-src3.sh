cd ~/assess/src/rvm/examples/agent-workbench/node_modules/unkernel/dist
for f in web.mjs _chunks/core.mjs; do echo "== $f"; grep -o ".\{300\}guest network offline.\{200\}" $f | head -2; done
echo; grep -o ".\{250\}new WebSocket.\{250\}" web.mjs _chunks/core.mjs | head -5

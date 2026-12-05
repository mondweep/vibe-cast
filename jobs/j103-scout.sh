cd ~/assess/src/lean-agentic; ls; grep -rln "fn parse\|struct Parser\|pub fn parse" --include=*.rs . | grep -v target | head; grep -n "^\[\(package\|lib\)\]\|^name" */Cargo.toml 2>/dev/null | head -20
echo ==; cd ~/assess/src/rvm/examples/agent-workbench; ls public guest cloudflare | head -40; grep -rniE "wireguard|wg0|checkpoint|rvf" --include=*.js --include=*.mjs --include=*.html public guest 2>/dev/null | grep -v node_modules | cut -c1-160 | head -20
echo ==; aqe --help 2>&1 | head -30; aqe security --help 2>&1 | head -20
echo ==; which gitleaks trufflehog; ls ~/assess/tools

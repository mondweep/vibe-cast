set -x
curl -fsSL https://deb.nodesource.com/setup_24.x | sudo -E bash -
sudo apt-get install -y nodejs
sudo npm install -g pnpm
mkdir -p ~/.npm-global; npm config set prefix ~/.npm-global; echo 'export PATH=$HOME/.npm-global/bin:$PATH' >> ~/.bashrc; export PATH=$HOME/.npm-global/bin:$PATH
node -v; pnpm -v
npm install -g @pacphi/agentic-kit@next
ak --version
ak setup --yes 2>&1 | tail -40 || true
ak status --refresh=live --json > ~/assess/evidence/ak-status.json 2>&1 || ak setup --yes --no-ruvnet-brain 2>&1 | tail -40
ak status --refresh=live --json > ~/assess/evidence/ak-status.json 2>&1; head -c 3000 ~/assess/evidence/ak-status.json
ak run --help
npx -y playwright install --with-deps chromium 2>&1 | tail -5

set -x
curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh -s -- -y --default-toolchain none
. ~/.elan/env; elan --version
cd ~ && U=$(curl -s https://api.github.com/repos/github/codeql-action/releases/latest | jq -r '.assets[]|select(.name=="codeql-bundle-linux64.tar.zst")|.browser_download_url')
echo $U; curl -sSL "$U" -o codeql.tar.zst && tar --zstd -xf codeql.tar.zst && rm codeql.tar.zst
~/codeql/codeql version; ~/codeql/codeql resolve languages | tee ~/assess/evidence/codeql-languages.txt
git clone --depth 1 https://github.com/MercuryWorkshop/wisp-server-python ~/assess/tools/wisp-server-python || true
git clone --depth 1 https://github.com/drwetter/testssl.sh ~/assess/tools/testssl.sh || true

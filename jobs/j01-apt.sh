set -x
export DEBIAN_FRONTEND=noninteractive
mkdir -p ~/assess/{src,probes,evidence,reports}
sudo apt-get update
echo 'wireshark-common wireshark-common/install-setuid boolean true' | sudo debconf-set-selections
sudo -E apt-get install -y build-essential pkg-config libssl-dev clang cmake git jq zstd tmux tcpdump tshark iproute2 mitmproxy python3-venv python3-pip pipx bubblewrap expect unzip curl ca-certificates libclang-dev protobuf-compiler ninja-build libsqlite3-dev
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker,wireshark assess
docker --version; docker compose version; tshark --version | head -1

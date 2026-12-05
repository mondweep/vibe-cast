set -x
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
. ~/.cargo/env
rustup toolchain install nightly --component miri,clippy,rust-src
rustup component add clippy
cargo install cargo-audit cargo-deny cargo-geiger cargo-fuzz cargo-mutants --locked
rustc -V; cargo +nightly -V; cargo audit --version; cargo deny --version; cargo geiger --version; cargo fuzz --version; cargo mutants --version

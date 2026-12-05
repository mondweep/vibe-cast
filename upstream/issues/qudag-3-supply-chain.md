title: Dependency advisories (cargo audit) and pinning MCP install commands
---
A few supply-chain items from a run at `b534668`:

1. **`cargo audit` reports 8 advisories.** The two most relevant:
   - RUSTSEC-2026-0620: curve25519-dalek 4.1.3 and 5.0.0, an AVX-512 scalar multiplication bug. This affects the CPU class the AVX-512 paths target.
   - RUSTSEC-2026-0626: `snow`, a Noise handshake issue in the transport.

   The others are RUSTSEC-2026-0592 (url), 0586 (pqcrypto-mldsa avx2; we couldn't trigger it with 400 crafted hint encodings), 0585 (pqcrypto-mlkem, dev only), 0544 (libz-sys) and 0538 (quinn-udp). `cargo deny` also flags duplicate crates, unmaintained chrono and a yanked pin-project-lite.
2. **Unpinned install commands.** The README's MCP setup runs `npx qudag@latest`, `claude-flow@latest` and `ruflo@latest mcp start`, so each launch runs whatever was published last. Pinning versions in the docs would protect users if a publish token is ever compromised.
3. **Repo-level Claude Code settings.** `.claude/settings.json` pre-approves `Bash(*)`, `Write(*)` and `WebFetch(*)` with an empty deny list. Anyone who opens the repo in Claude Code inherits these permissions. Consider moving this to `settings.local.json` (git-ignored) or narrowing it.

Output: `evidence/qudag/audit.json`, `deny.log`, `qd17-mcp-pinning.txt`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

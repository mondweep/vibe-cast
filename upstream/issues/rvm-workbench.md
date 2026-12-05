title: agent-workbench: pin the root image hash in the repo, and relay docs
---
The agent workbench works well. In our tests (5 Dec 2026, live site and `257d0b7`):
- the guest is offline by default
- guest TLS holds against a malicious relay that redirects api.anthropic.com, chatgpt.com and registry.npmjs.org (curl and Node both refuse)
- the WireGuard demo works
- checkpoints don't capture planted secrets

Some suggestions:

1. **Pin the Debian root image (medium).** Its SHA-256 comes from the same mutable release that serves the image, so it doesn't protect against a changed release. Committing the hash to the repo would fix that. Related: the kernel, disk, pack and UI digests are published but never checked by the upload script, worker or service worker.
2. **Relay docs.**
   - The relay operator sees every destination host and port, plus plain-HTTP content such as apt traffic.
   - Running a relay with `--allow-private` lets the guest reach the relay host's private network, including a cloud metadata service. We read `169.254.169.254` that way in a test.

   A short note on both would help users choose a relay.
3. **Chromium Local Network Access:** recent Chromium asks for permission before a public page can open a WebSocket to a loopback relay. Users of a local relay will see a prompt, which might be worth mentioning.
4. **Naming:** the guest runs on `unkernel` (pithings/unkernel) and uses no rvm crates. A credit or "built on" line would avoid confusion.
5. **Minor:**
   - CSP sets only `frame-ancestors`.
   - Archived UI releases, including a root-scoped service worker, stay live on the production origin.
   - Some worker paths re-fetch upstream on every request after a failed fill.

Details: `reports/workbench.md` and `evidence/agentic/agent-workbench-claude-review.md`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

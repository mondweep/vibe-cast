# RVM agent workbench: verification report (VM run, 5 Dec 2026)

Live site `https://rvm-agent-workbench.ruv.workers.dev/`, source `ruvnet/rvm` `examples/agent-workbench` at `257d0b7`. Guest: `unkernel` 0.3.0 (aarch64 Linux 7.3.4 in WebAssembly, Node v22.16.0). Driven with Playwright Chromium 159 on the VM. Probes: `probes/vm/wb/`.

## Verdict

**Works as described, and the guest is genuinely offline unless you add a relay.** With a relay, the guest's TLS checks hold: a malicious relay that redirects `api.anthropic.com`, `chatgpt.com` and `registry.npmjs.org` to its own server is refused by both curl and Node. The relay operator does see every host and port the guest connects to, and a relay run with `--allow-private` lets the guest reach the relay host's private network, including the cloud metadata service. The workbench itself uses no rvm crates: it is built on the third-party `unkernel` package.

## Claim register

| ID | Claim | Verdict | Evidence |
|---|---|---|---|
| WB-01 | Runs Linux + Node in the browser | PASS: boots to Ready in ≈0.8–1.3 s from cache; `uname` shows aarch64 Linux 7.3.4; Node v22.16.0 | `pages-*.json` |
| WB-02 | Built on RVM | FAIL (naming): no rvm-* crates or packages are used; the guest is `unkernel` (pithings/unkernel, MIT AND GPL-2.0-only, maintainer pi0, published from GitHub Actions with npm provenance) | `unkernel-npm.json` |
| WB-03 | Site hardening | PARTIAL: COOP same-origin, COEP require-corp, nosniff; CSP is only `frame-ancestors`; no inline script (importmap + module). POST → 405, unknown paths → 404. testssl grade B (TLS 1.0/1.1 still offered, Cloudflare default). `Range: bytes=0-18446744073709551616` → 206 (lenient parsing) | `headers-root.txt`, `testssl.txt`, `range-fuzz.txt` |
| WB-04 | Pinned downloads | PASS: `archives.sha256` pins the Claude Code, Node and Codex archives | |
| WB-05 | Guest is offline by default | PASS: only `lo`; DNS and curl fail; the browser contacts only the site's own origin | `offline.json` |
| WB-05b | Honest relay | PASS: through a local wisp-server-python relay (TLS via socat), guest reached example.com (200), api.anthropic.com (405) and chatgpt.com (200). The relay log shows every destination host:port | `relay-honest.json`, `relay-honest.log` |
| WB-05c | Malicious relay cannot read or alter guest TLS | PASS: relay patched to send `api.anthropic.com`, `chatgpt.com`, `registry.npmjs.org` to a self-signed `openssl s_server`. Guest curl: `SSL certificate problem: self-signed certificate`; Node: `DEPTH_ZERO_SELF_SIGNED_CERT`; the attacker server logged `tlsv1 alert unknown ca`. example.com still worked through the same relay (control) | `relay-evil.json`, `relay-evil.log`, `evil-tls-server.log` |
| WB-05d | Relay can't be used to reach private networks | CONFIG-DEPENDENT: with `--allow-private --allow-loopback`, the guest read `projects/<number>/zones/europe-west2-a` from `169.254.169.254` on the relay host and reached the host's internal IP (connection reset by the service, so reachability confirmed). wisp-server-python blocks these by default | `relay-evil.json` |
| WB-05e | Browser reaches a local relay | INFO: Chromium 159's Local Network Access blocks a public page from opening a WebSocket to a loopback relay without permission; tests had to grant `local-network-access`. Real users running a local relay will see a permission prompt | `probes/vm/wb/ws_diag*.mjs` |
| WB-06 | Secrets / checkpoint hygiene | UNTESTED (time) | |
| WB-07 | Guest package sources | INFO: apt uses `http://deb.debian.org` (packages are still GPG-signed, so a relay can block or delay but not forge them) | |
| WB-08 | WireGuard between guests | UNTESTED (time) | |
| WB-10 | Resource limits | INFO: ≈335 MB browser RSS per extra guest page; 10 concurrent guests ran with no cap observed | `pages-1/5/10.json` |
| WB-11 | Test suites | PASS: `worker.test.mjs` 3/3; repo Playwright subset against live 3/3 | `worker-test.txt`, `repo-playwright.txt` |

## What the relay operator sees

Every TCP/UDP stream the guest opens: destination hostname and port, timing and byte counts. With TLS (the normal case) they don't see content. Plain-HTTP traffic (e.g. apt) is fully visible to them.

Static analysis: semgrep 0; CodeQL 1 × `js/missing-rate-limiting` (local dev server); npm audit 0.

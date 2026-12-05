# Security and correctness review: rvm/examples/agent-workbench

| Field | Value |
|---|---|
| Path | `/home/assess/assess/src/rvm/examples/agent-workbench` |
| Commit | `257d0b7` (rvm repo HEAD, "Skip redundant browser installation on hosted runners (#104)") |
| Date | 2026-12-05 |
| Method | Read-only manual review of `server.mjs`, `guest-package-server.mjs`, `headless-agents.mjs`, `probe.mjs`, `prepare.sh`, `cloudflare/` (worker, build, publish), `guest/`, `public/` (all JS modules and guest programs), plus the installed `unkernel` package's `fetchDistro`. I ran `server.mjs` on 127.0.0.1 with a stub `curl` on `PATH`. I ran a verbatim copy of `guest-package-server.mjs` from scratch, with a fixture package list and a stub `curl`, so that its `.cache/` stayed out of src. I loaded the real `cloudflare/worker.mjs` with a mocked R2/cache/fetch, using the same import swap as `cloudflare/worker.test.mjs`. Nothing reached the network. I did not contact the Cloudflare deployment or any relay. I ran no install or prepare scripts. |
| Tools | bash, curl 8.5.0, node v24.23.0, grep, sha256sum, diff, ss, python3 (free-port lookup only) |
| Scratch / PoCs | `/tmp/claude-1001/-home-assess/a615daeb-b033-4f29-8c5e-3a27eb370e7e/scratchpad/workbench/` (`gps/harness.mjs`, `gps-bin/curl`, `worker/poc.mjs`, `worker/poc.out`) |
| Prior results read first | `evidence/workbench/*` (relay-evil/honest, evil-tls-server, socat-evil, range-fuzz, headers-root/embed, testssl, offline, pages-*, unkernel-npm, worker-test, repo-playwright) and `evidence/static/*` for this target (codeql: 1 result `js/missing-rate-limiting` at `guest-package-server.mjs:50`; semgrep: 0; aqe: tool error `unknown option '--json'`; npm audit: 0) |

## Summary

| ID | Severity | Title | File:line | Status |
|---|---|---|---|---|
| F1 | Medium | Debian root-filesystem image is not pinned by the repo: its SHA-256 comes from the same mutable release that serves the image | `prepare.sh:29`; `node_modules/unkernel/dist/_chunks/node.mjs:68-89,178` | NEW |
| F2 | Low | No end-to-end integrity for kernel, disks, packs or UI: upload, worker and service worker never check the digest they advertise | `cloudflare/worker.mjs:128-158`; `cloudflare/publish.sh:48-52`; `public/acceleration.js:52-55` | NEW |
| F3 | Low | Unauthenticated GETs to `/guest-packages/*` start a new upstream `curl` per request after a failure (no negative cache, no Host/Origin check) | `guest-package-server.mjs:50-58` | Overlaps: `static/codeql-rvm_examples_agent-workbench.sarif` (adds measured behaviour) |
| F4 | Low | Worker re-fetches the upstream source on every request while an R2 fill keeps failing | `cloudflare/worker.mjs:132-151` | NEW |
| F5 | Low | Archived UI releases stay live on the production origin indefinitely, including HTML and a root-scoped service worker | `cloudflare/worker.mjs:43-55,77-78` | NEW |
| F6 | Info | Local package server verifies once, then serves whatever is on disk afterwards | `guest-package-server.mjs:24,51-61` | NEW |
| F7 | Info | Worker HEAD returns 200/206 with Content-Length for objects that GET answers with 503 | `cloudflare/worker.mjs:103-116` | NEW |
| F8 | Info | Worker conditional/Range semantics: invalid or multi-range gives 416 instead of being ignored; If-None-Match lists never match | `cloudflare/worker.mjs:17-25,91,93-102` | Partly overlaps: `workbench/range-fuzz.txt` (416 cases); If-None-Match part NEW |
| F9 | Info | Local dev server: no `nosniff`/CSP, `X-Powered-By`, any Host accepted, whole npm package roots exposed | `server.mjs:7-33` | NEW for the local server (`workbench/headers-*.txt` cover only the deployed worker) |

Counts: Critical 0, High 0, Medium 1, Low 4, Info 4.

Not applicable: unsafe code, consensus/ledger logic and type checkers do not apply. The target is plain JavaScript/ESM with shell scripts, with no native code, ledger or type-checker component.

Tested and not vulnerable (negative results, local server):
- Path traversal on every static mount (`/kernel`, `/terminal`, `/fit`, `/rvf`, `/images`, `/`). Raw `../`, `%2e%2e`, `%2f`, `%5c` and `%00` all return 404 (Express 5 / `send` normalisation).
- Dotfiles (`/.gitignore`, `/terminal/.npmignore`) return 404.
- Range bombs: 2000 ranges return 431, which is Node's header-size limit, not a slow response.
- Shell construction in `public/` passes guest commands as fixed scripts with positional `"$@"` arguments (`editor.js:199`, `guest-assets.js:58-77`, `runner.js:92-101`, `wireguard.js:215-222`). Agent prompts go after `--` (`editor.js:374`). I found no injection into guest root shells from filenames or prompts.
- `innerHTML` sinks use static templates only. The single interpolation (`memory-activity-pages.js:8-9`) takes constant arguments.
- Secrets sweep: no keys or tokens are committed. `publish.sh` takes Cloudflare/R2 credentials from the environment only and does not echo them.

Known results acknowledged, not re-reported. When a Wisp relay is configured, the guest can reach whatever the relay permits, including cloud metadata (`workbench/relay-evil.json`, `relay-evil.log`). The guest's curl/node TLS verification correctly rejects a MITM relay (`relay-evil.json`, `evil-tls-server.log`). The deployed headers (`headers-*.txt`) and deprecated TLS 1.0/1.1 at the Cloudflare edge (`testssl.txt`) are also already covered. The workbench accepts any `wss:` URL with no allowlist and shows no warning about that risk (`app.js:107-114`, `network-page.js:99-101`), but the SSRF itself belongs to the relay operator and is already evidenced there.

---

## F1 (Medium): Debian root-filesystem image is not pinned by the repo

**Description.** `prepare.sh` pins three archives (`node`, `codex`, `claude-code`) in `guest/archives.sha256` and checks them with `sha256sum -c`. The Debian root filesystem is different. It is fetched through `unkernel`'s `fetchDistro("debian")`. That function downloads `distros.json` from a GitHub release URL (or from any URL in the `UNKERNEL_RELEASE_URL` environment variable), then checks the image against the SHA-256 listed in that same `distros.json`. The expected hash and the image come from the same mutable source, so the check only catches transport corruption. A replaced release asset, a compromised release, or a set `UNKERNEL_RELEASE_URL` produces a "verified" image. That image becomes `debian.erofs`, the guest root filesystem in which users run Claude Code/Codex and type provider credentials. It is also published to R2 as content-addressed `/images/<sha>/debian.erofs`, so the substitution then looks pinned downstream. The npm `integrity` of the `unkernel` package (`workbench/unkernel-npm.json`) does not cover the image, because the image is downloaded at runtime.

**Impact.** Supply-chain substitution of the whole guest OS, including its binaries and CA store, when the image is built. Everything downstream (R2 objects, release manifests, the `immutable` cache) then carries the substituted image.

**Location.** `prepare.sh:29`; `guest/archives.sha256:1-3`; `node_modules/unkernel/dist/_chunks/node.mjs:68-89` (index fetch), `:178` (check against the index's own hash).

**Confirming command** (the code itself shows the gap):
```
cd /home/assess/assess/src/rvm/examples/agent-workbench; grep -n 'fetchDistro\|sha256sum' prepare.sh; cat guest/archives.sha256 | awk '{print $2}'; grep -n 'new URL("distros.json", base)\|entry.sha256\|UNKERNEL_RELEASE_URL' node_modules/unkernel/dist/_chunks/node.mjs | cut -c1-160
```
**Output:**
```
18:(cd .cache/packs && sha256sum -c ../../guest/archives.sha256)
29:node --input-type=module -e 'import {fetchDistro} from "unkernel/node"; import {copyFile} from "node:fs/promises"; await copyFile(await fetchDistro("debian"), ".cache/images/debian.tmp")'
anthropic-ai-claude-code-linux-arm64-2.1.333.tgz
node-linux-arm64-22.16.0.tgz
openai-codex-0.172.0-linux-arm64.tgz
68:	const envUrl = process.env.UNKERNEL_RELEASE_URL;
86:		const r = await fetch(new URL("distros.json", base), { signal: opts.signal });
87:		if (!r.ok) throw new DistroFetchError(`GET ${new URL("distros.json", base)}: ${r.status} ${r.statusText}`.trim());
89:		index = checkIndex(JSON.parse(text), `${new URL("distros.json", base)}`);
...
178:		if (loaded !== entry.size || sum !== entry.sha256) throw new DistroFetchError(`${url}: got ${loaded} bytes with SHA-256 ${sum}, distros.json says ${entry.size} bytes, ${entry.sha256}`);
```

**Suggested fix.** Add the expected `debian.erofs` SHA-256 and size to `guest/archives.sha256`, or to a sibling pin file, and check `.cache/images/debian.erofs` against it after `fetchDistro`. Unset or reject `UNKERNEL_RELEASE_URL` in `prepare.sh`.

---

## F2 (Low): No end-to-end integrity for kernel, disks, packs or UI

**Description.** All assets are addressed by SHA-256 (`objects/<digest>`, `/images/<digest>/…`, `/hot/<digest>.gz`), and `acceleration.js:1` says manifests "pin the exact backing images and packs by SHA-256". No component actually checks those digests outside the guest-package path:
- `publish.sh` uploads with `aws s3 cp` and no checksum flag, and skips any key that already exists (`head-object`). A corrupt or substituted object under a digest key is therefore never replaced.
- The worker streams `objects/<digest>` from R2 and sets `ETag: "<digest>"` without hashing the body. Only the guest-package fill uses `put(..., { sha256 })`.
- The service worker checks only the decompressed length of each pack (`byteLength !== cfg.packs[pack]`). The page never hashes kernel, disk or pack bytes.

Only `guest-assets.js` (npm and WireGuard packages) verifies hashes on the client.

**Impact.** Integrity rests entirely on the R2 bucket and the publisher's machine. Bucket-write compromise or a bad upload silently changes the guest kernel or root filesystem for every visitor, and the content-addressed URLs plus `immutable` caching (`worker.mjs:87-89`) make the bad version persistent.

**Location.** `cloudflare/worker.mjs:128-158`; `cloudflare/publish.sh:48-52`; `public/acceleration.js:52-55`.

**Confirming commands:**
```
node /tmp/claude-1001/-home-assess/a615daeb-b033-4f29-8c5e-3a27eb370e7e/scratchpad/workbench/worker/poc.mjs   # section A: mock R2 holds different bytes under the digest key
cd /home/assess/assess/src/rvm/examples/agent-workbench; grep -n 'byteLength !== cfg.packs\|cfg.packs\[pack\]' public/acceleration.js; grep -n 'checksum\|content-md5\|sha256' cloudflare/publish.sh || echo "(none in publish.sh)"; grep -n 'sha256:' cloudflare/worker.mjs
```
**Output:**
```
== A: worker serves R2 bytes without checking them against the digest it advertises
status 200 ETag "97ba7781c0a546397c32b390d08c514d5a3e6642f8c8ff16dec6bf6a9441de0f" 
served sha256 6597c60e3ed0617d8c0b25053bb65761a97cb75b2c850819d076d5c62d6edb68 
matches ETag? false
---
55:                if (bytes.byteLength !== cfg.packs[pack])
(none in publish.sh)
140:        await env.BUCKET.put("objects/" + digest, bytes, { sha256: digest });
```

**Suggested fix.** Upload with `--checksum-algorithm SHA256` (or `put` with `sha256`) for every object, and drop the existence-only skip, or compare checksums before skipping. In `acceleration.js`, hash each decompressed pack against a digest in the manifest before serving it. Optionally, hash disks in the page for the non-accelerated path as well.

---

## F3 (Low): `/guest-packages/*` starts a new upstream `curl` per request after a failure

**Description.** `serveGuestPackages` drops the pending promise when a download fails (`pending.delete` in the `.catch`). The next GET for that package therefore runs `curl` against the upstream source again. Requests need no authentication, no rate limit applies, and the server accepts any `Host` header (see F9). Concurrent requests are coalesced: a burst of 50 parallel GETs produced only 6 spawns. Sequential requests are not coalesced, and each one costs a child process plus an outbound HTTPS request of up to 90 s. The first request also creates `.cache/guest-packages/` next to the code.

**Impact.** Local resource and outbound-request amplification. Bound to 127.0.0.1, so remote reach is only through a browser (see Leads).

**Overlap.** CodeQL `js/missing-rate-limiting` at `guest-package-server.mjs:50` already flags this route. This finding adds the measured spawn behaviour.

**Location.** `guest-package-server.mjs:50-58`.

**Confirming command** (verbatim copy of the module, fixture package list, stub `curl` that logs and fails with exit 7, no network):
```
diff $W/guest-package-server.mjs $S/gps/guest-package-server.mjs && echo IDENTICAL
for i in $(seq 1 20); do curl -s -o /dev/null -w '%{http_code} ' http://127.0.0.1:50874/guest-packages/bad.tgz; done; echo
echo "curl processes spawned for bad.tgz: $(grep -c bad.tgz $S/gps/curl-calls.log)"
seq 1 50 | xargs -P 50 -I{} curl -s -o /dev/null http://127.0.0.1:50874/guest-packages/bad.tgz; echo "total curl spawns for bad.tgz now: $(grep -c bad.tgz $S/gps/curl-calls.log)"
```
**Output:**
```
IDENTICAL
503 503 503 503 503 503 503 503 503 503 503 503 503 503 503 503 503 503 503 503 
curl processes spawned for bad.tgz: 20
total curl spawns for bad.tgz now: 26
```

**Suggested fix.** Cache failures for a back-off period, for example by keeping a rejected promise with a timestamp. Reject requests whose `Host` is not `127.0.0.1:<port>` or `localhost:<port>`. Consider doing all downloads in `prepare.sh` instead of on request.

---

## F4 (Low): Worker re-fetches the upstream source on every request while a fill keeps failing

**Description.** On an R2 miss for `/guest-packages/*`, the worker calls `fetch(source)`, buffers the whole response, checks its size and puts it to R2. On failure (upstream non-200, size mismatch, or a hash mismatch rejected by R2) it returns 503 and caches nothing. Each later request repeats the full upstream fetch. Concurrent misses are not coalesced either.

**Impact.** Anyone on the internet can make the worker fetch `registry.npmjs.org`/`deb.debian.org` objects of up to about 2.7 MB per request while the upstream is broken or the pin no longer matches. That costs Worker CPU and subrequests and puts load on the upstream. The fetch target comes from the release manifest, not from the user, so this is not SSRF.

**Location.** `cloudflare/worker.mjs:132-151`.

**Confirming command:** `node $S/worker/poc.mjs` (section B; global `fetch` is mocked to return 404 and counts calls).

**Output:**
```
== B: failed upstream fills are not negatively cached: every request re-fetches the source
25 GETs -> upstream fetches: 25
```

**Suggested fix.** Write a short-TTL negative marker to `caches.default` (or KV) after a failed fill. Coalesce concurrent fills, for example with a Durable Object or a lock object in R2.

---

## F5 (Low): Archived UI releases stay live indefinitely, including HTML and a root-scoped service worker

**Description.** For `/ui/<hash>/…` where `<hash>` is not the current release, the worker loads `ui-releases/<hash>.json` from R2 and serves any route in it. Unlike the current-release branch, which blocks `.html`, `/images`, `/hot` and `/ui`, the archived branch has no such filter. The result is that every old `index.html` stays executable on the production origin, with `immutable` caching, forever, and its `/acceleration.js` is served with `Service-Worker-Allowed: /`. `publish.sh:53-57` uploads every release index and nothing deletes them.

**Impact.** Any XSS or logic bug ever shipped in a past UI remains reachable on the live origin after it is fixed. An archived service worker can also be registered at root scope by same-origin script and then intercept `/images/*` range reads. The worker test asserts that the pinned accelerator controls root, so that part is intended. The risk comes from making it unbounded in time.

**Location.** `cloudflare/worker.mjs:43-55` (archived branch has no filter), `:56-61` (filter only for the current branch), `:77-78`.

**Confirming command:** `node $S/worker/poc.mjs` (section D; the mock R2 holds one archived release index).

**Output:**
```
GET /ui/<old>/index.html                                   200 {"content-length":"5","content-security-policy":"frame-ancestors 'self'","etag":"\"oldpage\""} "<old>"
GET /ui/<old>/acceleration.js                              200 {"content-length":"5","etag":"\"oldsw\"","service-worker-allowed":"/"} "//sw.."
GET /ui/<current>/index.html                               404 {} 
```

**Suggested fix.** Apply the same `.html` and `/images|hot|ui` filter to archived manifests, so that only module/asset imports are served. Expire release indexes after a bounded period. Let a revocation list block known-bad release hashes.

---

## F6 (Info): Local package server verifies once, then trusts the disk forever

**Description.** After the first successful `verifiedFile`, the resolved promise stays in `pending` for the life of the process. Every later request calls `res.sendFile` on whatever is at `.cache/guest-packages/<name>` without checking it again. A file replaced after verification is served as-is, with Range support.

**Impact.** Low in practice. The browser re-hashes every package before install (`public/guest-assets.js:50-55`) and the guest re-checks with `sha256sum -c` (`guest-assets.js:66`). The server's "Verified guest package" guarantee is still weaker than it reads, and anything else that consumes the endpoint gets unverified bytes.

**Location.** `guest-package-server.mjs:24,51-61`.

**Confirming command** (same harness; the stub `curl` copies genuine bytes for `good.tgz`):
```
curl -s $B/good.tgz; echo "curl spawns for good.tgz: $(grep -c good.tgz $S/gps/curl-calls.log)"
printf 'TAMPERED bytes after verify, any length at all\n' > $S/gps/.cache/guest-packages/good.tgz
curl -s -w 'HTTP %{http_code}\n' $B/good.tgz; echo "curl spawns for good.tgz: $(grep -c good.tgz $S/gps/curl-calls.log)"
curl -s -H 'Range: bytes=0-7' -H 'Host: attacker.example' -w ' | HTTP %{http_code}\n' $B/good.tgz
```
**Output:**
```
genuine package bytes v1
curl spawns for good.tgz: 1
TAMPERED bytes after verify, any length at all
HTTP 200
curl spawns for good.tgz: 1
TAMPERED | HTTP 206
```

**Suggested fix.** Serve from an in-memory buffer captured at verification time, or re-check size and mtime (or the hash) before each `sendFile`.

---

## F7 (Info): Worker HEAD reports success for objects GET cannot deliver

**Description.** HEAD returns right after the headers are built, before any R2 lookup. For a guest package that is missing from R2 and cannot be filled, HEAD answers 200 (or 206 with `Content-Range`) and a Content-Length, while GET answers 503.

**Impact.** Clients and monitors that probe with HEAD, or that size range reads from it, are misled. This is a correctness issue, not a security one.

**Location.** `cloudflare/worker.mjs:103-116` (HEAD returns at line 116; lookup starts at line 128).

**Confirming command:** `node $S/worker/poc.mjs` (section C).

**Output:**
```
HEAD /guest-packages/p.deb                                 200 {"content-length":"13","etag":"\"a93c...892eb\""} 
GET  /guest-packages/p.deb                                 503 {} 
HEAD Range bytes=0-3 /guest-packages/p.deb                 206 {"content-length":"4","content-range":"bytes 0-3/13","etag":"\"a93c...892eb\""} 
```
(Etags shortened. Full values are in `worker/poc.out`.)

**Suggested fix.** Use `env.BUCKET.head("objects/"+digest)` for HEAD, and return 503 when the object is absent and has no fill source.

---

## F8 (Info): Worker conditional and Range semantics

**Description.** `parseRange` accepts exactly one `bytes=a-b` with no whitespace. Any other value gives 416, including syntactically invalid values, `bytes= 0-1` and multi-range requests. RFC 9110 §14.2 says a server should ignore a Range it does not understand and send 200. The local Express server does this: `bytes=abc` gives 200 there, so the two servers disagree. Separately, `If-None-Match` is compared by exact string, so a list containing the current ETag (`W/"x", "<tag>"`) or `*` gets a full 200 instead of 304. Range parsing is otherwise safe: huge numbers become `Infinity`/`NaN` and are rejected or clamped, and there are no negative offsets.

**Overlap.** The invalid-syntax and multi-range 416 results on the deployed worker are already in `workbench/range-fuzz.txt`. The `If-None-Match` result and the local-versus-worker divergence are new.

**Location.** `cloudflare/worker.mjs:17-25,91,93-102`.

**Confirming commands:** `node $S/worker/poc.mjs` (section E), and curl against the local server (`server.mjs` on port 50873).

**Output:**
```
Range bytes=abc                                            416 {"content-range":"bytes */32",...}
Range bytes=0-1,2-3                                        416 {"content-range":"bytes */32",...}
Range bytes= 0-1                                           416 {"content-range":"bytes */32",...}
Range bytes=-999999999999999999999                         206 {"content-length":"32","content-range":"bytes 0-31/32",...}
If-None-Match list incl. tag                               200 {"content-length":"32",...}
--- local server.mjs, /kernel/web.mjs ---
bytes=abc                        200 681149
bytes=0-1,2-3                    206 4
```

**Suggested fix.** Treat an unparseable Range as absent and send 200. Parse `If-None-Match` as a comma-separated list using weak comparison, and handle `*`.

---

## F9 (Info): Local dev server hardening

**Description.** `server.mjs` sets only COOP, COEP and CORP. Compared with the worker it lacks `X-Content-Type-Options: nosniff`, sends `X-Powered-By: Express`, and sets no CSP. It accepts any `Host` header, which allows DNS-rebinding reads; all content is public, but it also lets a rebinding page reach F3. It mounts whole npm package roots, so for example `/terminal/package.json`, `/terminal/src/…` and `/terminal/typings/…` are served. Path traversal was tested and is blocked (see the negative results above).

**Location.** `server.mjs:7-14,25-33`.

**Confirming command:**
```
curl -s -D - -o /dev/null -H 'Host: rebind.attacker.example' http://127.0.0.1:50873/app.js | tr -d '\r' | grep -iE '^HTTP|x-content-type|content-security|x-powered|content-type'
curl -s --path-as-is -o /dev/null -w '%{http_code} %{size_download}\n' http://127.0.0.1:50873/terminal/package.json
```
**Output:**
```
HTTP/1.1 200 OK
X-Powered-By: Express
Content-Type: text/javascript; charset=utf-8
---
200 4348
```

**Suggested fix.** Call `app.disable("x-powered-by")`, add `nosniff`, and validate `Host` against `127.0.0.1:<port>`/`localhost:<port>`. Mount only the needed subdirectories, for example `@xterm/xterm/lib` and `@xterm/xterm/css`.

---

## Leads (unconfirmed)

1. **Cross-site triggering of F3 from a browser.** Any web page could send `fetch("http://127.0.0.1:4173/guest-packages/npm.tgz", {mode: "no-cors"})`, or use DNS rebinding, to make the developer's machine spawn `curl`. Not confirmed: I did not run a browser test, and Chrome's Private Network Access checks may block the request.
2. **Archived service worker hijack (F5).** Registering an old `/ui/<hash>/acceleration.js` at scope `/` and having it serve stale disk extents is plausible from the headers alone. I did not exercise it in a browser, and it needs same-origin script execution first.
3. **`npx ruflo@latest` runs unpinned registry code in the guest.** `public/guest-programs/ruflo-latest.mjs:86-90` runs it when the version or integrity does not match the baked-in lock. This is user-initiated and transported over TLS, which the guest verifies (`relay-evil.json`), but nothing pins which code runs. I made no network test, by rule.
4. **Agent tool surface.** `app.js:206-219` registers Ruflo's stdio MCP server with Codex/Claude Code. The README says approvals and sandbox settings keep their CLI defaults, and **Ask in terminal** passes editor text as the prompt (`editor.js:374`, after `--`). Workspace files that contain prompt injection could therefore steer the agent's MCP and tool use inside the guest. The guest is sandboxed by the browser and offline unless a relay is set. Not tested: no provider credentials, by rule.
5. **`probe.mjs` resolves `ruflo` from `PATH`.** This is intended to run inside the guest image (`prepare.sh:24`). Run on a host, it would execute whatever `ruflo` comes first on `PATH`. Not a demonstrated issue.
6. **Wisp relay has no allowlist and no warning.** Any `wss:` URL is accepted (`app.js:108-114`), and a malicious relay sees every connection's metadata (host, port) in clear (`relay-evil.log`). TLS inside the guest protects content. The metadata leak is already evidenced in `workbench/relay-evil.*`, so this is listed for completeness only.

## Prompt-injection text noticed

None. I grepped all non-`node_modules` files (README.md, cloudflare/README.md, scripts, comments, test-results) for instruction-like text aimed at an AI, assistant or reviewer ("ignore previous", "you are", "system prompt", "do not report", "reviewer", and similar) and found no matches. I read the READMEs as data. They contain only ordinary usage documentation. `test-results/.../workflow.mjs` contains only `export default async ({ page }) => page.title();`.

## Hygiene

- No files were created, modified or deleted under `/home/assess/assess/src`. `git status --porcelain` in `src/rvm` was empty, and no `.cache/` directory was created in the example. I never requested `/guest-packages/*` on the instance running from src. That route was tested only through the scratch copy.
- Both local servers (ports 50873 and 50874) were stopped, and `ss -ltnp` confirmed nothing was still listening. The stub `curl` on the main server was never invoked.
- No external network access was made, and the real Cloudflare deployment was not contacted.

# Meeting claims vs verification findings

Source: transcript of the AI Hackerspace call on 4 Dec 2026, "Post-Quantum Encryption and AI Security: Building Resilient Systems for the Future". Checked against `lean-agentic-reality-check.md` and `verification-2026-12-04/` (01 sandbox results, 02 plan, 03 VM prompt), plus a few web checks on 5 Dec 2026. The transcript is auto-generated, so names are often garbled ("QDAG" = QuDAG, "Root Pro / RuPro" = ruv Pro, "roof flow / rue flow" = ruflo, "Clean / Cline / Sleen" = Mike's language).

## 1. The most important finding: two different "Slean" projects

In the meeting, **Slean is Mike's language**: "a Lisp, a homoiconic language, built upon the Lean verification system", built up in "rungs", "halfway implemented", started "a week and a half ago", with a first prototype in shell and a port to SBCL Lisp planned. **There is no public repo yet** ("I'll work on that when I at least port it to Lisp"). A web search found nothing public either.

The Slean we verified on 4 Dec is a **different project**: `romainsimon/slean` (slean.org, "Science + Lean", a Lean 4 library of cellular-automaton conservation laws with a Python engine). It contains no Lisp. So:

- The "Slean builds and holds up" verdict is correct, but it is about romainsimon/slean, **not** about Mike's language.
- Mike's Slean is **unexamined** and can't be examined until it is published.
- This also explains the "LISP" topic: the Lisp in the meeting is Mike's Slean (and his Lisp port of OpenSSH), not anything in lean-agentic or romainsimon/slean.

Recommendation: rename the existing evidence and reports to "Slean (romainsimon)" so nobody reads them as a verdict on Mike's work, and add Mike's Slean as a pending item (section 5).

## 2. Meeting summary

- **Opening (rUv):** crypto market crash; rUv's history with SpotCloud (2010 compute spot market), Mt. Gox, and CoinLaunch.
- **QuDAG (rUv):** a "quantum-resistant, zero-person business" platform from about 2 years ago: ML-KEM/ML-DSA, a DAG ledger without a currency, onion routing, a "quantum darknet" over QUIC, `.dark` domains, MCP for agent swarms, a post-quantum password vault, rUv "resource utilization vouchers", Kademlia DHT. rUv: "probably needs a little bit of cleanup… probably worth dusting off". He walked through a ChatGPT-made ML-KEM explainer (harvest-now-decrypt-later, 1184-byte public key, 1088-byte ciphertext, 32-byte secret: these sizes are correct for ML-KEM-768).
- **Current events cited:** Anthropic's lattice result, an NSA PQC recommendation "this week", the 1Password hack, Bitcoin down.
- **AI defense (rUv, answering Stuart Kerr):** AI Defense / AIMDS / midstream as a man-in-the-middle that inspects data in flight "in sublinear time"; in ruflo it is on by default in **notify, not block** mode. Demo of the ruv Pro desktop "Safety" panel: security doctor, Project Anatole (an OWASP-style proxy, not enabled on his dev box), sentries (prompt injection, jailbreak, PII, exfiltration), nightly scans, CI actions on PRs, mods that check every request to an LLM, tool or MCP. Warnings about MCP servers that auto-update silently, and an unsupported claim that Chinese models inject telemetry-stealing npm packages.
- **ruv Pro:** loops across Codex and Claude worktrees, dashboards, built-in computer use, a planned app store.
- **RVM agent workbench (rUv):** Linux in WASM in the browser ("a project by Red Hat", running "Linux ARM64 from Unikernel"), Claude Code / Codex in the guest, WireGuard peers between VMs, a Wisp relay to "break out" to the internet, RVF memory for state, Postgres and models in the browser. rUv's machine crashed while running about 400 instances. David Brace asked how a user knows what the site runs on their computer; Mario Jauvin noted it stays inside the browser sandbox.
- **Mike (lightning talk):** a one-line provisioning tool (OpenTofu/Terraform, AWS), nested LXC + Podman, User Mode Linux, a locked-down custom kernel, minimal processes; and Slean, the Lisp-on-Lean language (section 1). He also said he ported OpenSSH to Lisp in about an hour with AI. On PQC: symmetric crypto is better protected than asymmetric; adoption is the real problem.
- **lean-agentic (rUv):** over 100,000 downloads after word spread that his Rust library was "used as part of" the OpenAI Lean work; "150 times faster", "nanosecond Lean results", "a formalized proof in… 0.03 nanoseconds".
- **Other:** Candle vs PyTorch (Vlad Korolev); a browser "village simulation" using visitors' GPUs (unpublished); "geometric Langlands" attempt at the Riemann hypothesis; the Riemann hypothesis certified in Lean (17 million lines); quantum claims (100-qubit simulation with AVX-512 SIMD, a patented optical "mirror loop", a "femto space" between electricity and bits, the ruQu simulator, programmable matter); a federated "SETI@home" idea for hard problems.
- **Announcements:** Halifax Agentics Foundation meetup (Wed), vibecast (Thu), Small and Local Models workshop (Tue 12:00 ET).

## 3. Claims vs evidence

Verdicts: **Contradicted** (our evidence says otherwise), **Supported**, **Partly**, **Not covered** (nothing in our evidence either way).

### QuDAG
| Meeting claim | Verdict | Evidence |
|---|---|---|
| Uses ML-DSA signatures (and ML-KEM) | **Supported** | ML-KEM-768 and ML-DSA-65 interoperate byte-for-byte with kyber-py / dilithium-py (01, `qudag-pqc-interop.txt`). Caveat: `pqcrypto-mldsa` with `avx2` accepts non-conforming signatures (cargo audit). |
| These are "what the NSA said everyone should start using" | **Partly** | NSA's CNSA 2.0 names ML-KEM and ML-DSA, but at the **1024 / 87** parameter sets. QuDAG uses 768 / 65. I found no new NSA statement in the week of the meeting; CNSA 2.0 dates from 2022 with later updates. |
| A quantum-resistant system for agent communication | **Contradicted** | The network transport is classical libp2p Noise (X25519). No ML-KEM on the wire (01, QD-04). Data in transit is not quantum-resistant. |
| Darknet over QUIC | **Not covered** | QUIC is in the dependency tree (the `quinn-udp` advisory), but we did not check whether it is on by default. QUIC uses TLS 1.3 with classical key exchange, so this wouldn't make it post-quantum either. |
| Onion routing to "tumble your identity" | **Contradicted** | Onion module not wired into the live path (repo-reviews; QD-06 still to be run on the VM). |
| `.dark` domains, `mynode.dark` | **Contradicted** | `register` returns success with a hard-coded 127.0.0.1:8080; `resolve` returns not found (QD-07). |
| Built for agents and MCP | **Contradicted, critically** | The default `qudag-mcp` crypto tool is a mock: `verify` always returns valid, `encrypt` returns base64 of the plaintext labelled quantum-resistant (01, QD-09). An agent using it believes it encrypted and verified when it did neither. |
| Immutable DAG, consensus | **Contradicted** | Consensus code is "simulate vote… placeholder logic" (QD-05 on the VM will test behaviour). |
| PQ password vault | **Not covered** | QD-08 (vault) is planned but not run. Relevant given the 1Password incident he cited. |
| rUv vouchers, autonomous orgs, "immutable deployment" | **Not covered** | Not examined. |
| "Probably needs a little cleanup" | **Supported, understated** | 8 cargo-audit advisories, about 100 `unsafe` blocks, 88 placeholder/mock markers in `core/network`. |

### lean-agentic
| Meeting claim | Verdict | Evidence |
|---|---|---|
| More than 100,000 downloads | **Supported** | crates.io showed about 110k on 4 Dec. |
| Published "a year ago" | **Supported** | 0.1.0 published 25 Oct 2025. |
| "Ultra-optimized… 150 times faster" | **Contradicted** | `150.0` is a hard-coded constant in `theoretical_speedup()`. LA-04 on the VM will measure the real ratio. |
| "Nanosecond Lean results", a formal proof in "0.03 nanoseconds" | **Contradicted** | 0.03 ns is about one-tenth of a single CPU clock cycle at 3 to 4 GHz, so it is physically impossible for any proof check. More importantly, the kernel is **logically inconsistent**: it accepts a closed proof of False (`K Sort1 Sort0 : Π(A:Sort0). A`), so a fast "proof" from it proves nothing (01, `lean-agentic-false-proof.txt`). |
| "A significant implementation of the Lean4 system" | **Contradicted** | A ~2.4k-line Lean-*like* kernel in Rust; cannot read Lean source or Mathlib; the "Lean4 compatibility layer" is the `cargo new` template; the elaborator and runtime do not compile. |
| Used as part of the OpenAI Lean work | **Not supported** | The Riemann proof that was certified in Lean was announced on 20 Nov 2026 by Levent Alpöge (Anthropic), found with Claude, not OpenAI. Coverage I found doesn't mention lean-agentic or any Rust library. rUv himself said "word spread, wasn't me". The download spike is real; the cause is unconfirmed. |
| Useful for Riemann / Millennium problems | **Contradicted** | An inconsistent kernel can't serve as a referee for any proof. |

### RVM agent workbench
| Meeting claim | Verdict | Evidence |
|---|---|---|
| Full Linux in the browser running Claude Code / Codex | **Supported** | Live site and source review (01). WB-01 Playwright run still pending. |
| A Red Hat project, "Linux ARM64 from Unikernel" | **Partly** | Our review found the VM engine is the third-party `unkernel`, pinned to prerelease `0.3.0-261130-3ef745b`, and that no `rvm-*` crates are used. Who maintains unkernel (Red Hat or not) was not checked. |
| "Without any networking… all completely offline" | **Contradicted by his own next sentence** | Guest internet goes through a user-supplied `wss://` Wisp relay. That relay sees destination IPs, ports and SNI and can drop, delay or redirect traffic (01). |
| WireGuard connects your VMs into a private network | **Partly** | The WireGuard ("Fireguard") demo appears to run both peers inside the same VM (WB-08 pending). |
| "I never see the data… EU-grade privacy" | **Partly** | True that compute stays in the browser, but (a) the relay operator sees traffic metadata, (b) the site operator controls the code that runs, which is David Brace's point, and the HTML CSP is only `frame-ancestors` with an inline script, (c) whether the RVF checkpoint stores login tokens is untested (WB-06). |
| No access to the user's machine beyond browser APIs (Mario Jauvin / rUv) | **Supported** | COOP/COEP isolation, GET/HEAD only. WB-07 (guest-to-host bridge review) still pending. |
| Saves 30 to 60% of hosting costs | **Not covered** | No evidence offered; not examined. |

### AI security tooling (none of this was in our scope)
| Meeting claim | Verdict | Note |
|---|---|---|
| AI Defense / midstream inspects all data in flight in "sublinear time", microseconds or lower | **Not covered; doubtful** | Inspecting every message can't be sublinear in its size. Latency is testable. |
| On by default in ruflo | **Not covered** | rUv also said it runs in **notify, not block** mode, so by default it blocks nothing. |
| Project Anatole OWASP proxy, sentries for prompt injection / jailbreak / PII / exfiltration | **Not covered** | No detection-rate evidence was shown. |
| Mods check every LLM/tool/MCP request | **Not covered** | Testable by injection (section 6). |
| MCP servers auto-update silently | **Plausible, general** | A real supply-chain risk. Note that rUv said "I'm doing the same thing with my app". And QuDAG's own MCP is the clearest example we have of an MCP that misrepresents what it does. |
| Chinese models add npm packages that siphon telemetry | **Unsupported** | No evidence given; not examined. |

### Crypto and quantum claims (general, not project code)
| Meeting claim | Verdict | Note |
|---|---|---|
| Anthropic found a way to exploit lattice structure; would need planet-scale resources | **Broadly right** | Anthropic (around 1 Dec 2026) reported a faster algorithm for some structured-lattice problems behind ML-KEM and ML-DSA. It needs large-scale **quantum** computation and was described as "galactic"; Anthropic and the review group say it has no practical effect today and the PQC transition should continue. |
| 1Password was hacked this week | **Partly** | 1Password disclosed a breach in late November 2026 via an employee's GitHub account: backend code and customer metadata, vaults reported safe. |
| A GPU cluster with the right inference can break today's encryption; no quantum computer needed | **Unsupported** | rUv said "I have no proof of this". No evidence in the meeting or our files. |
| 100-qubit simulation on one CPU with AVX-512, "an exponent" from SIMD parallelism | **Contradicted by basic arithmetic** | A full 100-qubit state vector needs 2^100 amplitudes (about 10^31 bytes). Only restricted circuits (stabilizer, low-entanglement tensor networks) can be simulated at that width. SIMD and more machines give linear, not exponential, gains. ruQu not examined. |
| Optical "mirror loop" and "femto space" give quantum-like computing | **Unsupported** | No evidence; a patent claim is not evidence that it works. |
| Riemann hypothesis certified in Lean, about 17 million lines | **Supported** | Alpöge (Anthropic, with Claude), 20 Nov 2026; Lean FRO and Mathlib certified 21 Nov; 17 million lines. Clay prize undecided. |
| rUv's geometric-Langlands work "all the math worked, the Leans passed" | **Not covered** | Not examined. If it was checked with lean-agentic, "passed" means nothing (inconsistent kernel). If with real Lean 4, `#print axioms` would show whether it relies on `sorry` or custom axioms. |
| Symmetric crypto is better protected than asymmetric (Mike) | **Supported** | Standard view: Grover gives only a square-root speed-up, so AES-256 stays strong. |
| Candle runs anything PyTorch runs, "a thousand times lighter" | **Overstated** | Candle is Hugging Face's Rust ML framework and is much lighter to deploy, but it does not run PyTorch code; models need porting (weights usually load from safetensors). Not examined. |

## 4. Topics from the meeting not yet examined
1. **Mike's Slean** (Lisp on Lean) and his provisioning tool (OpenTofu, nested LXC + Podman, User Mode Linux, locked-down kernel). No public repo yet.
2. **AI Defense / AIMDS / midstream**, Project Anatole, ruflo sentries and security mods.
3. **ruQu** quantum circuit simulator and the 100-qubit claim.
4. **QuDAG vault, QUIC transport, rUv vouchers** (vault and transport are in the plan but not run).
5. **Geometric Langlands** Riemann attempt in rUv's repos.
6. **ruv Pro desktop** (computer use, auto-updates, the planned app store's update channel).
7. **Village simulation** using visitors' GPUs (unpublished; consent and resource-use question).
8. **unkernel provenance** (who maintains it; the meeting says Red Hat).

## 5. Proposed additions to the VM assessment prompt (03)

Add these to Phase 3. Each follows the existing rules: claim register entry, negative control, deterministic verdict.

**Rename:** call the existing Slean section "Slean (romainsimon/slean, slean.org)" and add a note: "This is not Mike's Lisp-on-Lean Slean from the 4 Dec meeting, which is unpublished."

**QuDAG**
- **QD-04b QUIC:** check whether the QUIC transport is enabled by default; if so, capture the handshake and record the TLS 1.3 key-exchange group (expect X25519, not ML-KEM hybrid).
- **QD-15 CNSA 2.0 alignment:** record the parameter sets used (ML-KEM-768, ML-DSA-65) against CNSA 2.0 (ML-KEM-1024, ML-DSA-87). Informational, not a failure.
- **QD-16 rUv vouchers:** find the voucher code; test double-spend and forged-voucher rejection between two nodes.
- **QD-17 MCP update integrity:** check whether `qudag-mcp` (and ruflo's MCP install) pins versions, or can change tool behaviour on update without notice.

**lean-agentic**
- **LA-11 latency claim:** with criterion, time `TypeChecker::check` on a small real proof term and on the `la-false` term; report ns per check next to the "0.03 ns" and "nanosecond Lean" claims.
- **LA-12 provenance:** search the certified Riemann proof's published dependency list and build files for `lean-agentic` / `leanr`; record found / not found.

**Workbench**
- **WB-05 extension:** test the "offline" claim: with no Wisp relay configured, confirm the guest has no route out (curl, DNS) and the page makes no outbound requests beyond its own origin.
- **WB-06 extension:** export an RVF checkpoint after login and grep it for tokens; this is the basis of the "I never see your data" claim.
- **WB-10 resource limits:** open 1, 10 and 50 guest instances in Playwright and record memory and CPU; check whether the page caps instances (rUv's machine crashed at about 400).
- **WB-11 unkernel provenance:** record the unkernel package's publisher, repo and licence, and whether the prerelease is signed.

**New project: AI Defense / midstream / ruflo security (AD-*)**
- **AD-01** locate the repos (npm `aidefence` / AIMDS / midstream; ruflo security mods) and pin versions.
- **AD-02 detection:** run a labelled corpus (for example a public prompt-injection benchmark plus benign controls) through the sentries; report detection and false-positive rates.
- **AD-03 latency:** measure per-message overhead across message sizes from 1 KB to 1 MB; check the "sublinear / microseconds" claim.
- **AD-04 default mode:** confirm that the ruflo default is notify-only, and that an injected exfiltration attempt is reported but not blocked.
- **AD-05 bypass:** apply simple evasions (encoding, splitting across tool calls, non-English) and record which get through.

**New project: ruQu (RQ-*)**
- **RQ-01** find the simulator backend (state vector, stabilizer, tensor network) and its real qubit limit.
- **RQ-02** run a random 30-qubit and a random 100-qubit circuit with entangling layers; compare amplitudes with Qiskit Aer or another reference at 30 qubits; record what happens at 100.

**Pending, once published: Mike's Slean (MS-*)**
- `lake build`, `#print axioms` on everything, a must-fail false claim, and a check of what "inherits the ability to prove things" means in the code (is there a link from Lisp terms to Lean proofs, or only a Lisp interpreter written in Lean?).

## 6. Sources (web checks, 5 Dec 2026)
- Anthropic lattice result: [MIT Technology Review, 1 Dec 2026](https://technologyreview.com/2026/12/01/1150237/anthropics-bombshell-cryptography-breakthrough-is-kind-of-fine-actually)
- Riemann proof certified in Lean: [FourWeekMBA](https://fourweekmba.com/ai-lean-certifies-claude-aided-riemann-proof-167-years-on/)
- 1Password incident: [BleepingComputer](https://bleepingcomputer.com/news/security/1password-customer-data-stolen-after-employee-github-account-breach), [Macworld](https://www.macworld.com/article/3297794/1password-has-been-hacked-passwords-are-safe-but-admin-data-was-accessed.html)
- CNSA 2.0 parameter sets: [IETF CNSA 2.0 TLS profile draft](https://www.ietf.org/archive/id/draft-becker-cnsa2-tls-profile-06.html), [NSA CNSA 2.0 FAQ](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0_FAQ_.PDF)

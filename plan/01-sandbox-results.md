# Sandbox verification run, 4 Dec 2026

What I could run in the cloud sandbox (4 vCPU, 15 GB RAM, Rust 1.97, Node 22, filtered egress) before handing the rest to a dedicated VM. Every result below has its raw output in `evidence/` and its code in `probes/`.

Commits tested: see `evidence/commits.txt` (qudag `b534668`, lean-agentic `a8b10e8`, slean `f7f57a5`, rvm `257d0b7`, agentic-kit `ef796fa`).

## Headline results

| Project | New result today | Verdict change |
|---|---|---|
| lean-agentic | **The kernel accepts a closed proof of False** (`Π(A:Sort0). A`) built from only Sort, Var, Lam and App. No literals, no unchecked declarations. | Earlier: "unsound in places". Now: **logically inconsistent**. Any theorem can be "proved". |
| Slean | **Built with the real Lean 4.34.1 toolchain**. Only the 3 standard Lean axioms. Kernel rejects a false claim. An independent Python simulator found 0 counterexamples to all 84 library laws on 129,528 random lattices. | Earlier: "looks honest, unbuilt". Now: **verified**, with two minor hygiene issues. |
| QuDAG | ML-KEM-768 and ML-DSA-65 **interoperate byte-for-byte with independent FIPS 203/204 implementations**, including implicit rejection. But the default-registered **MCP `crypto` tool is a mock**: `verify` always returns `valid: true`, and `encrypt` returns base64 of the plaintext labelled "quantumResistant". | Primitives: confirmed real. MCP crypto surface: **new critical finding**. |
| Workbench | Source and live-header review. COOP/COEP isolation, GET/HEAD only, SHA-256-pinned guest packages, and a user-supplied `wss://` Wisp relay only (no default relay). | No change: works as described. The open issues are about trust (see below). |

## lean-agentic: proof of False (probes/la-false)

```
K  := λ(A : Sort 2). λ(x : A). λ(y : Sort 0). x
K Sort1 Sort0  is accepted at type  Π(A : Sort 0). A      → true
K Sort0 5      is accepted at type  Π(A : Sort 0). A      → true   (literal bug variant)
```
Cause: `Context::type_of` returns a binder's stored type without lifting de Bruijn indices. So inside `λy`, the type of `x` (stored as `#0`, meaning `A`) is read as `#0`, which now means `y`. The kernel therefore infers `K : Π A. Π x:A. Π y:Sort0. y`. Applying it to any inhabited `A` gives an inhabitant of every type. `Converter::substitute` also does not shift free variables, which is a second, independent bug of the same class.

Exhaustive search (`probes/la-search`) over all 3.63 M closed terms up to size 9 using atoms `{Type, #0, #1, #2, 5}` found no smaller proof. The minimal exploit needs `Sort 1` and `Sort 2`, which that atom set does not contain. The VM plan extends the search.

Correction to the earlier report: the core `Arena::intern` compares term structure on a hash hit, so hash collisions do **not** merge terms in the kernel. Collisions do matter in `leanr-theorems/hashcons_confluence.rs`. There `intern` overwrites the table entry and returns the same 64-bit `DefaultHasher` hash as the ID for two different terms.

## Slean (probes/SleanAdversarial.lean, SleanMustFail.lean, slean_crosscheck.py)

- `lake build`: 9/9 jobs, about 10 s. Toolchain from the GitHub release asset `lean-4.34.1-linux.tar.zst`, linked with `elan toolchain link`, because elan's own downloader was blocked.
- `#print axioms` on `conserved_of_fluxCheck`, `step_eq_law` and a library theorem gives `propext, Classical.choice, Quot.sound` (the standard Lean 3). `not_conserved_of_witness` uses only `propext, Quot.sound`. No `sorryAx`, no custom axioms.
- Negative control: the claim that rule 30 conserves the 1-count, with a zero flux, is **rejected by the kernel** (`decide` proved the proposition false). The refutation through `not_conserved_of_witness` on `[0,0,0,1]` is accepted.
- Positive control I wrote myself: rule 184 conserves the 1-count, with flux `[0,0,0,0,0,0,-1,-1]` found by my own search. Accepted.
- Independent semantics check: a separate Python ECA simulator (standard Wolfram rules, cyclic, no Slean code) checked all **84 laws on 129,528 random lattices, sizes 1 to 200**. It found 0 counterexamples, so the Lean definitions mean what the README says.
- Engine: `python -m slean.publish` regenerates the 84 laws in 66 rules. The output differs from the committed file by **one import line** (`import Slean.Law` vs `import Slean.World.CellularAutomaton`). The theorems are identical, and the regenerated file builds. So the README's reproducibility check would fail today on that line.
- Engine tests: 75 run, 1 error, 5 skipped. The error is `Codex profile requires sandbox-exec or bwrap; refusing unisolated execution`, which is environmental and correct fail-closed behaviour.
- The CI workflow sits in `ci/check.yml`, not `.github/workflows/`, because the file says the agent token lacked workflow scope. **So the "regenerated in CI" claim is not currently enforced on GitHub.**

## QuDAG

**PQC interop (probes/qudag-kat + qudag_interop.py, against kyber-py and dilithium-py):**
```
PASS ML-KEM-768: python encaps -> QuDAG decaps        25/25
PASS ML-KEM-768: QuDAG encaps -> python decaps        25/25
PASS ML-KEM-768: tampered ct implicit-rejection equal 25/25
PASS ML-KEM-768: python keys, QuDAG encaps            25/25
PASS ML-KEM-768: non-canonical ek rejected            25/25
PASS ML-DSA-65: QuDAG sign -> python verify           10/10
PASS ML-DSA-65: tampered signature rejected           10/10
PASS ML-DSA-65: python sign -> QuDAG verify           10/10
PASS ML-DSA-65: wrong message rejected                10/10
```
Note: `MlDsaKeyPair::generate/sign` ignore the caller's RNG (PQClean uses its own). This is harmless but misleading in the API.

**MCP crypto tool mock (`qudag-mcp/src/tools/crypto.rs`, registered by default in `tools/mod.rs`):**
- `generate_keypair` returns a hard-coded RSA-looking stub and `keyId: key_2024_ml_kem_768`.
- `sign` returns a fixed string. **`verify` always returns `valid: true`.**
- `encrypt` returns `base64("ENCRYPTED[ml-kem-768]:" + plaintext)` with `quantumResistant: true`. **The plaintext is recoverable.**
- `decrypt` returns the constant `"Decrypted message content"`.
An agent that uses this MCP server believes it signed, verified and encrypted with PQC, but did none of it.

**Static analysis:**
- semgrep with the Rust and secrets rules from the `semgrep-rules` repo: 233 rules, 1,255 files, 55 findings (38 `unsafe-usage`, 5 `generic-api-key`, which are the mock keys above and doc examples, plus 12 env/args info). The semgrep.dev registry was blocked, so `p/rust` came from the git repo.
- About 100 `unsafe` blocks outside `archive/`, 88 simulate/placeholder/mock/TODO markers in `core/network/src`, and 441 `unwrap()/expect(` in non-test core code.
- cargo audit: 8 vulnerabilities. curve25519-dalek 4.1.3 and 5.0.0 (AVX-512 scalar-mult bug, RUSTSEC-2026-0620), libz-sys heap overflow, **pqcrypto-mldsa accepts non-conforming signatures with `avx2`** (this is the production ML-DSA backend), pqcrypto-mlkem (dev-dependency only, since production uses RustCrypto `ml-kem` with its own modulus check, which my test confirmed), quinn-udp, snow `HandshakeState` rollback, url. Plus chrono unmaintained and pin-project-lite yanked.
- Not run here: clippy pedantic, cargo-geiger, fuzzing, Miri, multi-node netem. Those are in the VM plan.

## RVM agent workbench

- Live headers (from the desktop browser): `COOP same-origin`, `COEP require-corp`, `nosniff`, `crossOriginIsolated = true`, POST returns 405, and unknown paths return 404. HTML CSP is **only `frame-ancestors 'self' https://pro.cognitum.one https://cognitum.one https://www.cognitum.one`**, with no `script-src`, and the page has one inline script.
- The worker serves content-addressed assets and pins UI releases by SHA-256. On an R2 miss for `/guest-packages/`, it fetches from the manifest URL and stores it with R2's `sha256` check. The browser also checks guest archives with WebCrypto SHA-256 before install.
- Wisp: there is no default relay. The UI rejects anything that isn't `wss://`. All guest TCP goes through the relay you name, so that relay sees destination IPs, ports and SNI, and it can drop, delay or redirect traffic. It sees content only where the guest uses plaintext or skips TLS verification. That is the main thing to test on the VM.
- `unkernel` is pinned to a prerelease snapshot, `0.3.0-261130-3ef745b`.

## What the sandbox could not do (moved to the VM plan)
Fuzzing (needs nightly plus long runs), Miri, multi-node QuDAG with netem and partitions, AVX2/AVX-512-specific advisory reproduction, CodeQL, semgrep registry packs, `ak run` agent pipelines (need a signed-in Claude Code), a self-hosted Wisp relay with a MITM, and Playwright against the live workbench.

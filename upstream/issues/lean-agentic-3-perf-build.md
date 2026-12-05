title: README performance figures and crates that don't build
---
Some notes from benchmarking at `a8b10e8` (Xeon 8481C, release build):

- **"150x faster equality":** TermId comparison takes about 1.4 ns, and structural comparison takes 22 ns (3 nodes) to 31 µs (2,049 nodes). So the speed-up ranges from 16x to 22,000x depending on term size. Showing it as a function of size would be more accurate than one number.
- **"0.03 ns" / "nanosecond Lean":** a full check of a small term takes about 450 ns. 0.03 ns is under one CPU cycle, so that figure probably measures something else.
- **Hash collisions:** on a hash collision, the arena returns the existing term instead of comparing structure. With a deliberately reduced 16-bit hash, `Var(v328)` was silently replaced after 442 interns. With the real 64-bit hash this is unlikely, since a collision becomes likely only after about 5e9 terms. A structural equality check on hit would make it airtight.
- **Build:** the kernel crate builds. `leanr-elab` has 31 errors, `runtime` has 5, and the examples don't compile.
- **npm 0.3.4** exports only demo helpers (`init`, `LeanDemo`, `createDemo`, `quickStart`, `setDebug`, `wasm`).

Output: `evidence/lean-agentic/la-extras.txt` and `build.log`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

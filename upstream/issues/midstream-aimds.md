title: AIMDS: detection rate on public prompt-injection datasets, and npm audit findings
---
Hi! We benchmarked AIMDS (`aidefence` 3.2.1, repo at `0934fd3`) on public data.

**Corpus:** 924 labelled prompts from deepset/prompt-injections and jackhhao/jailbreak-classification.

| | Result |
|---|---|
| Detection | 23.4% |
| False-positive rate | 2.1% |
| Patterns | 53 |
| Missed | Chinese, Hindi, a split-turn injection, and an HTML/markdown comment injection |
| Long inputs | Input is truncated, so an injection at the end of a 1 MB input isn't seen. Scanning the tail as well, or chunking, would close this |

**Other findings:**
- **npm audit:** 1 critical and 8 moderate advisories in AIMDS dependencies.
- **CodeQL:** 2 `js/loop-bound-injection` alerts (unconfirmed).

Benchmark script: `probes/vm/ad/`. Results: `evidence/aidefence/`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

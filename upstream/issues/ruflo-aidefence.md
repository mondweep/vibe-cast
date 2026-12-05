title: aidefence: detection rate on public prompt-injection datasets, plus a ReDoS lead
---
Hi! We benchmarked `@claude-flow/aidefence` 3.2.2 to see how it behaves on public data, and we're sharing the numbers in case they help with tuning.

**Corpus:** 924 labelled prompts from deepset/prompt-injections (test and train) and jackhhao/jailbreak-classification.

| | Result |
|---|---|
| Detection (recall) | 25.1% (101 of 402 injections) |
| False-positive rate | 2.1% |
| Caught | base64, rot13, leetspeak, zero-width characters, homoglyphs, spaced letters, French, Spanish, German, tool-output and exfiltration patterns |
| Missed | Chinese, Hindi, and an injection split across turns |
| Latency | ≈0.5 ms at 1 KB, ≈12 ms at 64 KB, 30–64 ms at 1 MB (linear, not sub-linear) |

**Docs suggestions:**
- Say clearly that detection is advisory by default, and that blocking needs `AGENTDB_INJECTION_GUARD=block`.
- Publish a recall figure so users don't treat aidefence as their only defence.

**ReDoS lead (unconfirmed):** CodeQL reports 2 `js/polynomial-redos` alerts in the detector regexes. We didn't build a slow input, but a ReDoS in a guard can become a bypass or DoS, so it's worth a look.

Benchmark script and results: `probes/vm/ad/` and `evidence/aidefence/ad-results.json`.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

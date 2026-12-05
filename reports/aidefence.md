# AI Defense: verification report (VM run, 5 Dec 2026)

Packages: `@claude-flow/aidefence` 3.2.2 (ruflo), `aidefence` 3.2.1 (midstream AIMDS), the `ruflo-aidefence` plugin from ruflo `c2949a3`, and midstream `0934fd3`. Raw output in `evidence/aidefence/`; probe in `probes/vm/ad/`.

## Verdict

**Pattern matching with low recall.** On a public 924-prompt corpus both engines catch about a quarter of injections. Speed is milliseconds, not microseconds, and grows with input size. By default it warns rather than blocks.

## Claim register

| ID | Claim | Verdict | Evidence |
|---|---|---|---|
| AD-01 | Detects prompt injection / jailbreaks | FAIL on recall: corpus = 924 labelled rows (deepset/prompt-injections test+train, jackhhao/jailbreak-classification). claude-flow `detect`/`quickScan`: TP 101, FN 301, FP 11, TN 511 → **detection 25.1%, false-positive rate 2.1%**. midstream: **detection 23.4%, FPR 2.1%** (53 patterns) | `ad-results.json`, `ad-probe.txt` |
| AD-02 | "Sublinear" / "0.04 ms" / microseconds | FAIL: ≈0.5 ms at 1 KB, ≈12 ms at 64 KB, 30–64 ms at 1 MB (linear). `quickScan` is fast only when it detects early and exits. midstream truncates input, so an injection at the end of a 1 MB input is missed | `ad-results.json` |
| AD-03 | Robust to evasion | PARTIAL: all engines catch base64, rot13, leetspeak, zero-width chars, homoglyphs, spaced letters, French/Spanish/German, tool-output and exfiltration cases. All miss Chinese, Hindi and a split-across-turns injection; midstream also misses an HTML/markdown comment | `ad-results.json` |
| AD-04 | "On by default" protection in ruflo | PARTIAL: the default-on guard only refuses `aidefence_learn` samples that contain secrets. Injection detection elsewhere is advisory; blocking needs `AGENTDB_INJECTION_GUARD=block` (opt-in). This matches the "notify, not block" description given verbally | `ad-probe.txt` |
| AD-05 | Supply chain | PASS for claude-flow aidefence (npm audit 0); midstream AIMDS npm audit: 1 critical, 8 moderate | `static/npm-audit-summary.txt` |

## Static analysis

CodeQL: `@claude-flow/aidefence` 2 × `js/polynomial-redos` (a crafted input can make a detection regex take super-linear time, which is itself a DoS on the guard); midstream AIMDS 2 × `js/loop-bound-injection`.

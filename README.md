# Ruvnet stack verification (December 2026)

Independent, reproducible checks of the public claims made for:

- **QuDAG** (ruvnet/QuDAG): post-quantum crypto, P2P DAG, onion routing, vault, MCP server, vouchers
- **lean-agentic** (agenticsorg/lean-agentic): the type-checking kernel and its performance claims
- **Slean** (romainsimon/slean): Lean 4 library of cellular-automaton conservation laws
- **RVM agent workbench** (ruvnet/rvm `examples/agent-workbench`): in-browser Linux guest and Wisp relay trust
- **AI Defense** (`@claude-flow/aidefence`, midstream `aidefence`): prompt-injection detection
- **ruQu** (ruvnet/ruqu): quantum simulator limits and correctness

Upstream repositories were treated as untrusted and were only read and run here. No issues, PRs or comments were made upstream.

## Layout

| Path | What it is |
|---|---|
| `plan/` | The verification plan with claim IDs (02), the sandbox results (01) and the VM prompt (03) |
| `probes/sandbox/` | Probes from the first (sandbox) pass, 4 Dec 2026 |
| `probes/vm/` | Probes written for the VM pass, 5 Dec 2026 (oracles, differential checkers, fuzz targets, browser probes) |
| `jobs/` | Every job script run on the VM, in order (`jNN-*.sh`) |
| `harness/` | The command-queue harness: the VM polls a storage bucket for jobs and uploads their logs |
| `reports/` | Start with `reports/SUMMARY.md`. Per-project reports have a PASS / FAIL / PARTIAL / UNTESTED claim register, findings by severity, and Phase 4 agent-review results |
| `evidence/` | Raw command output behind every verdict, with `MANIFEST.sha256`. `evidence/agentic/` holds the Claude agent reviews |

## Environment

GCP c3-standard-22 (22 vCPU, AVX2 and AVX-512), 86 GB RAM, Ubuntu 24.04, europe-west2. Toolchain versions are in `evidence/env.json`.

## Status

Complete as of 5 Dec 2026, 3 PM UK time. The VM and every cloud resource used for the run have been deleted. Items that could not be run are listed, with the reason, in `reports/SUMMARY.md`.

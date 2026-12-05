# Reporting the findings upstream

Drafts for reporting the 5 Dec 2026 verification results to each project's maintainers, written to be constructive: each one leads with what worked, gives facts and a reproduction, suggests a fix and offers help. They will be filed under Mondweep's GitHub account.

| Kind | Target | File |
|---|---|---|
| Private security report | ruvnet/QuDAG | `advisories/qudag-mcp-server.md` (MCP env-var leak, mock crypto tool) |
| Private security report | ruvnet/QuDAG | `advisories/qudag-protocol-auth.md` (vouchers, gossip, 1-vote finality, XOR "HQC", RPC replay) |
| Issue | agenticsorg/lean-agentic | `issues/lean-agentic-1-soundness.md` (proof of False; fix in PR) |
| Issue | agenticsorg/lean-agentic | `issues/lean-agentic-2-add-decl-agent-validation.md` |
| Issue | agenticsorg/lean-agentic | `issues/lean-agentic-3-perf-build.md` |
| Issue | ruvnet/QuDAG | `issues/qudag-1-status-vs-readme.md`, `qudag-2-fuzz-build.md`, `qudag-3-supply-chain.md` |
| Issue | ruvnet/ruflo | `issues/ruflo-aidefence.md` |
| Issue | ruvnet/midstream | `issues/midstream-aimds.md` |
| Issue | ruvnet/ruqu | `issues/ruqu-qubits.md` |
| Issue | ruvnet/rvm | `issues/rvm-workbench.md` |
| PR | agenticsorg/lean-agentic | `prs/lean-agentic-kernel-lift.{md,diff}`: soundness fix + 3 regression tests |
| PR | agenticsorg/lean-agentic | `prs/lean-agentic-parser-depth.{md,diff}`: parser depth limit + 6 tests |
| PR | romainsimon/slean | `prs/slean-ci.md`: move `ci/check.yml` to `.github/workflows/` |

## Fixes verified before filing

- **lean-agentic kernel fix:** `cargo test -p lean-agentic` 32/32. Exhaustive search for proofs of False over all closed terms up to size 11 (485M terms): 0 (was 7). Differential test vs the reference checker, 400k terms: 0 wrong types (was 58), 0 unsound accepts. The 3 new tests fail on `main` and pass with the fix.
- **Parser depth limit:** `cargo test -p leanr-syntax` 14/14 in debug and release; 10k-deep inputs now return a `ParseError` instead of aborting.
- Outputs: `evidence/lean-agentic/fix-verification/`.
- **Slean CI:** the moved workflow parses as YAML.

## How to file

From this folder, with `gh` signed in as yourself:

```
./file_upstream.sh          # dry run: lists everything, posts nothing
gh auth refresh -s workflow # needed once, for the Slean workflow PR
./file_upstream.sh --go     # files advisories, then issues, then PRs
```

If a repo has private vulnerability reporting switched off, the script doesn't post that report publicly. It tells you to email it instead (ruvnet's SECURITY.md gives security@ruv.net). The script logs what it filed in `.filed.log`, so re-running it skips anything already filed.

Note: the evidence branch these drafts link to is already public, so "private first" is a courtesy to give maintainers a heads-up, not full embargo.

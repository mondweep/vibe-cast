title: MCP server: system tool returns environment variables; crypto tool returns mock results
severity: high
---
Hi, and thanks for QuDAG. The ML-KEM-768 and ML-DSA-65 code held up well in our tests (interop with kyber-py and dilithium-py, and NIST ACVP vectors all pass). While testing the MCP server at commit `b534668`, we found two issues that could mislead or expose an agent that uses it, so I'm reporting them privately first.

**1. `system` tool returns any environment variable (high).** Given a `key` or `pattern` argument, the tool returns the matching environment variables of the server process, which can include API keys and tokens. An MCP client that is steered by prompt injection could be made to read them.

**2. `crypto` tool returns mock results (high for anyone relying on it).**
- `crypto.verify` returns `valid: true` for a random signature.
- `crypto.encrypt` returns base64 of `ENCRYPTED[ml-kem-768]:<plaintext>`, so the plaintext is readable.
- `keygen` returns the same keypair on every call.

An agent using these tools would believe a forged signature is valid and that data is encrypted when it isn't.

**Reproduce:** `python3 probes/vm/mcp_probe.py <path to QuDAG checkout>` from the evidence branch below. Transcript: `evidence/qudag/mcp-transcript.jsonl`.

**Suggested fixes:**
- Remove environment access from `system` or limit it to an allow-list of non-secret names.
- Wire `crypto` to the real `qudag-crypto` functions, or have it return an explicit "not implemented" error until it is.

---
*I found these during an independent verification run of several projects (5 Dec 2026), using Claude Code to help run and document the checks. Full method, commands and raw output: [https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12](https://github.com/mondweep/vibe-cast/tree/ruvnet-stack-verification-2026-12). Happy to help with a fix or answer questions.*

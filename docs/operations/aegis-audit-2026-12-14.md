# Aegis repository scan — 2026-12-14

## Scope and receipt

Scanned the current working tree at `7ad8e2fa2e` with Aegis 0.6.3 and the production
profile:

```sh
/home/mkinney/.local/bin/aegis-0.6.3 --format json -c production scan . --output-file <receipt> --no-anomalies
```

The raw receipt was retained outside the repository at
`/var/tmp/aegis-oh-my-pi-production-20261214.json` (SHA-256
`e0ecc7479ff6815935d278e188b392ba384e5977ebe9b8733a17381b71c0fec7`). It is 439 MB because
the inspection ledger includes per-file and per-analyzer states; it is not committed. The scan
completed in 304 seconds and reported 12,586 files scanned, 30,328 skipped, and 192,446,148 bytes
read. Two required text files failed UTF-8 decoding:

- `crates/shell/src/bash/syntax/suites/data/zsh_corpus.txt`
- `crates/shell/src/testkit/fixtures/history/zsh_extended.hist`

The scanner therefore did not provide complete coverage of all required files. Its inspection
ledger also contains unsupported analyzer units; these need to be scoped to actual source and
reported with the next bounded scan.

## Results

| Severity | Findings |
|---|---:|
| Critical | 141 |
| High | 3,008 |
| Medium | 3,090 |
| Low | 656,546 |
| **Total** | **662,785** |

| Category | Findings |
|---|---:|
| PII | 656,486 |
| Security hardening | 2,801 |
| Web security | 2,523 |
| Secrets | 740 |
| Compliance | 235 |

The result is dominated by PII-shaped numeric sequences in tokenizer caches and parser fixtures.
For example, each of several tokenizer vocabularies generated about 90,000 findings. This is a
strong sign that the production profile is not directly usable as a repository-wide blocking gate;
it is **not** evidence that all such data is harmless. Review must distinguish model vocabulary,
test vectors, generated/vendor content, and actual identifiers associated with individuals before
exclusions are considered.

A documented runtime-source filter (owned source roots, source extensions, and exclusion of test,
fixture, vendor, cache, and generated path components) still contained 808 high/critical findings:
780 high and 28 critical. The largest groups were SSRF (161), credential-like literal assignments
(148), `eval` use (114), PII patterns (193 combined), weak algorithms (59), DOM/stored XSS (60), and
command injection (12). These are scanner hits, not confirmed vulnerabilities. They need contract
and data-flow review before code changes or suppressions.

## Manual triage samples

- `packages/coding-agent/src/cli/claude-trace-cli.ts` contains a fixed debug MITM certificate/key
  pair used only by the local trace proxy. The adjacent contract explicitly disables TLS
  verification in the child CLI; the pair does not establish public trust. Aegis correctly detects
  private-key material, but this is not an external account credential. Keep it visible as an
  improvement candidate: evaluate ephemeral certificate generation without breaking supported
  platforms or the proxy contract.
- `packages/coding-agent/src/live/controller.ts:81` is a fallback username value, not an
  authentication secret.
- `packages/ai/src/registry/oauth/oauth.html:337` assigns a fixed success message with markup to
  `innerHTML`; attacker-controlled error text is assigned with `textContent`.
- Aegis's changed-file scan flagged the literal external PR reference `#22850` as a low-severity
  ZIP-code pattern. It is an identifier in project history, not an address; it remains visible in
  scan output without an ignore. The final staged-content scan reported four low ZIP-code findings
  on that same reference in the plan, decision ledger, and report, with no high or critical findings.
- No repository-wide secret-clearance claim is made. These samples do not disposition the other
  secret, SSRF, injection, command execution, or browser-rendering findings.

## Required next work

1. Q4.1.2: make a bounded source-only scan whose required scope excludes only reviewed generated,
   vendor, fixture, model-cache, and non-text data; disposition the two UTF-8 failures and list
   unsupported analyzers. Retain a small summary receipt rather than the 439 MB full ledger.
2. Q4.2.1: manually disposition all critical/high secret findings, including production source,
   tests, fixtures, and committed debug material. If a real credential is found, remove it and
   follow the repository's credential-rotation process.
3. Q4.2.2: trace the SSRF, command-injection, XSS, SQL, traversal, upload, and template findings
   from untrusted input to the sink; fix reproducible contract violations and add focused
   regression coverage.
4. Q4.2.3: inspect PII/compliance findings in tokenizer assets, generated files, tests, and docs;
   record evidence for each scoped exception. Do not hide findings with a broad baseline.
5. Q4.3: only after triage, design a reproducible public CI scan that uses the same tracked-source
   scope and rule set, detects newly introduced issues, and does not depend on private host state.

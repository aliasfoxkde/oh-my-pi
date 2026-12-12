# Repository Improvement Roadmap (2026-11-30)

This roadmap records the first evidence-backed refinement pass. It is a prioritized work queue, not a claim that every repository issue has been found. Work should move one item at a time through: reproduce or verify → make a bounded change → run the narrowest relevant check → review the diff → update status and next steps.

## Completed this pass

| Item | Change | Evidence / remaining limit |
|---|---|---|
| Local inference routing | Kept Fedora Pro / Inkling 2 Mini as default, set generic `task` executor to T5500 Turbo, and configured Fedora Pro as the model-specific retry fallback | Config readbacks and prior `/v1/models` responses confirm selectors and backends. Fedora Pro returned one short `READY` completion; T5500 later became host-unreachable. OMP task/tool fallback behavior remains unverified. See [fleet plan](./local-inference-fleet-2026-11-29.md). |
| TypeScript formatting / lint | Fixed one repository-wide formatter failure, removed an unused fixture, and clarified intentional regex/string-literal lint suppressions | `bun run check:tools` passed with zero warnings. |
| Python/robomp CI coverage | Added a dedicated workflow for `python/**` and `sdk/python/**`, including package-scoped Ruff, pytest, RoboOMP web tests, typecheck, and build | Local equivalents passed: RoboOMP 744 passed / 4 skipped, RPC SDK 113 passed, web 27 passed and production build passed; Ruff and actionlint passed. Web typecheck was blocked by local Bun 1.4.0 vs repo minimum 1.4.4. GitHub has not run the workflow yet. Python requirements are ranges without a lockfile. |
| Python CI failures exposed during validation | Added required `method` to the RPC cache-warming fixture, chained the SHA-mismatch exception to its fetch failure, and formatted four RoboOMP files | RPC tests and full RoboOMP suite pass; RoboOMP lint and format pass. |
| PowerShell installer profile path | Updated Bash shell configuration to follow OMP profile/config directory precedence and retain existing settings; added a Windows CI smoke for profile resolution and preservation of existing `shellPath` settings | `git diff --check`, workflow syntax, and manual resolver review passed. No PowerShell runtime is installed here, so the Windows smoke awaits CI. Safe install/uninstall behavior is not covered yet. |

## Ranked queue

### P1 — Prove the requested local model workflow

1. Restore T5500 reachability and rerun `/v1/models`; the latest canary got `Destination Host Unreachable`.
2. Send a bounded direct OMP chat request to Fedora Pro and a generic `task` agent request to T5500 Turbo. Check cold load, tool calls, stream termination, cancellation, usage, and endpoint failure behavior.
3. Exercise the configured exact-model retry fallback by keeping T5500 unavailable during a controlled task and verify Fedora Pro completes it.
4. Add a fleet benchmark runner only if the canary succeeds. OMP's existing per-model `bench --detailed --par N` runs model targets sequentially, so it cannot measure a shared cross-host interval. The runner must overlap requests, compute total output tokens / shared wall time, retain per-host throughput and errors, and save reproducible metadata.
5. Record warm and cold runs, then test task quality on a small fixed coding/tool-use set. The T5500 endpoint's 321.1 aggregate tok/s at eight clients is server metadata from 2026-11-18, not a reproduced baseline; Fedora Pro advertises no tok/s. Do not claim the 500 target until simultaneous measurements exceed it repeatedly.

**Done when:** both selected models perform their intended OMP roles, a repeatable overlapping benchmark reports 500+ aggregate decode tok/s, and task quality/error rates are acceptable.

### P1 — Close platform install verification

1. Run the new Windows CI smoke and fix any PowerShell parsing or path-resolution failures it exposes.
2. The smoke covers default, named profile, `OMP_PROFILE` precedence, `PI_CONFIG_DIR`, explicit `PI_CODING_AGENT_DIR`, default-profile inherited-profile handling, invalid profile rejection, and existing `shellPath` preservation.
3. Add isolated safe install/uninstall checks without purge or writes to a real user profile.

**Done when:** the same scripted assertions run on a Windows GitHub runner and verify the effective settings path and preservation of an existing `shellPath`.

### P2 — Improve Python CI reproducibility

1. Confirm the new Python and RoboOMP web jobs pass on a pull request.
2. Decide whether Python dependency ranges should be locked (uv/pip-tools or an existing supported lock workflow); avoid adding a second lock mechanism before measuring maintenance cost.
3. Add cache keys that include the chosen lock/source files and verify a clean install.

**Done when:** Python-only changes run all declared Ruff/pytest/web checks and dependency resolution is repeatable from repository state.

### P2 — Revisit post-merge-only validation

Rust and Nix checks are intentionally deferred for most PRs by comments in `.github/workflows/ci.yml` and `.github/workflows/nix.yml`. This lowers PR cost but means certain failures appear after merge. Measure typical job cost and failure history before deciding whether to add selective PR checks. Candidate scope: changed Rust/Cargo files for Rust validation, and source/packaging changes for a cheap Nix evaluation.

**Done when:** maintainers record the cost/benefit decision and ensure critical failures cannot silently ship, or explicitly accept the post-merge detection window.

### P2 — Measure always-on fallback candidates

Identify the MiniPC's serving endpoint and gather uptime, cold/warm latency, failure rate, tool-call compatibility, and recovery measurements. Test Amortyx-router separately and keep it out of OMP fallback chains until the readiness and reliability contract is clear. Do not route local work to paid providers implicitly.

**Done when:** a candidate can take over during a Fedora/T5500 outage and reliably return to preferred routing after recovery.

### P3 — Add on-demand T5500 lifecycle outside the request path first

Prove WOL, service readiness, active-request draining, timeout recovery, idle shutdown, and manual override with a standalone bounded controller. OMP's current retry/fallback logic retries requests; it does not wake hosts or wait for an inference service. Keep lifecycle control separate until repeated failure drills show it is safe.

**Done when:** repeated boot/request/drain/shutdown cycles lose no work, with measured energy savings that justify startup delay.

## Validation snapshot and blockers

- `bun run check:tools`: passed after the TypeScript formatting/lint fixes.
- Python validation: `python3 -m ruff check --config python/robomp/pyproject.toml python/robomp` passed; RoboOMP format check passed; `sdk/python/omp-rpc` tests passed (113); RoboOMP tests passed (744, 4 skipped); RoboOMP web tests passed (27); RoboOMP web production build passed.
- `bun --cwd=python/robomp/web run check:types` could not run locally because the installed Bun is 1.4.0 while `package.json` requires Bun >=1.4.4. The CI shared install action reads that pin and installs a compatible version; confirm the check on GitHub.
- `actionlint .github/workflows/ci-python.yml`: passed.
- `git diff --check`: passed.
- Three focused Bun test files were attempted, but failed during module initialization because the checkout had no `pi_natives` addon; none of their test bodies ran.
- `bun run build:native` installed the pinned Rust nightly after escalation, then host build admission denied compilation after the 15-minute wait because CPU pressure remained above the 20% gate (final sample 24.7%, exit 75). This is deferred validation, not a compile result; focused tests remain blocked on the missing addon.
- Windows installer execution is pending because neither `pwsh` nor `powershell` is installed on this host. The new smoke runs only extracted installer functions against a temporary profile directory; actual Windows CI results are pending.
- Refreshed 2026-11-30 18:42 local: 11 GiB free in `/tmp`, 18 GiB available RAM, 15/23 GiB swap used, load 2.63; CPU PSI `some avg10=29.82%`. CPU pressure remains above the 20% build-admission limit, so retry native compilation only when the gate admits it.

## Review discipline

Keep changes small and assign one owner per file. Treat lint output, failed setup, deferred CI gates, server metadata, and incomplete runtime checks as separate evidence states. No commit, release, model-service mutation, WOL setup, or power operation is authorized by this roadmap.

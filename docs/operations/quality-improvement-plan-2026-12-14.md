# Oh My Pi Quality Improvement Plan — 2026-12-14

## Objective and completion rules

Improve the current upstream tree in small, reviewable phases. Keep production services unchanged
until a read-only canary has passed. Commit and push each completed checkpoint to the dedicated fork
branch. Do not claim a quality or coverage percentage without a reproducible report from the real
source tree.

The user's requested 99% target is retained as an aspirational gate for product-owned executable
source. Report line, branch, and function coverage separately by language and package; keep
generated, vendored, platform-specific, and unreachable code exclusions explicit and reviewed.
Documentation coverage needs its own inventory and completeness checks; it is not a code-coverage
percentage. WCAG applies to the browser UI, not the terminal UI or libraries.

Completion requires: current-state inventory; all high-confidence defects fixed or documented with
evidence and owner; measured coverage baselines and thresholds; all selected checks passing on the
exact pushed commit; current local GitForge CI evidence where supported; Aegis results; reviewed
accessibility results for in-scope pages; release/deployment decision; clean worktree; and pushed
commits. A skipped or resource-deferred check remains pending.

## Baseline — observed 2026-12-14

### Routing refresh — 04:10–04:17 CST

- The worktree was clean at pushed checkpoint `c7d3f5317f`; current branch remains
  `quality/systematic-quality-2026-12-14`.
- OMP's active `glm` profile now has `fedora-proxy/Pro` as `modelRoles.default`, with the
  `task` role explicitly set to `t5500-proxy/Turbo`. Profile parsing confirmed those values.
- Both configured LAN `/v1/models` endpoints return promptly and advertise the configured names.
  Fedora advertises `Turbo`, `Ultra`, `Lite`, `Pro`; T5500 advertises `Turbo`, `Ultra`, `Lite`,
  `Test`, `Pro`. Discovery is not proof that each backend is loaded.
- A direct Fedora Pro `/v1/chat/completions` request returned HTTP 503 after 12.7s with
  `Pro backend is not running`. Fedora's `api-model-bridge.service` and `llama-proxy.service`
  are active; the latter is described as capacity/measurement for Turbo, not evidence that Pro
  is loaded. The `orca-model-poll.timer` is active and last poll exited successfully, but that
  does not change Fedora Pro readiness.
- A direct T5500 Turbo completion with default thinking consumed its 16-token cap in
  `reasoning_content` and returned no user-visible content. With the endpoint's supported
  `chat_template_kwargs.enable_thinking=false`, the same exact prompt returned `READY.` in
  under one second. This confirms the executor service and its model are usable when thinking is
  disabled for this short request.
- The installed system CLI reports `omp/19.6.0`. From `/tmp`, an OMP print request explicitly
  routed to T5500 Turbo with `--thinking=off` returned `READY.` (23.6s end-to-end). The same
  no-model-override request exercised the Fedora Pro default but ended with `Deadline exceeded`
  after 90s; its OMP log identifies `fedora-proxy/Pro` and an aborted session. Repository-local
  print probes also stalled during model-request preparation until their deadlines. No successful
  OMP request through Fedora Pro and no observed fallback to Fedora Turbo is established yet.
- Task Q6.1 remains in progress. Next action is an owner-side Pro backend readiness check and a
  controlled verification of retry/fallback semantics; do not claim the primary is production
  ready until a real OMP request succeeds and the failure path is observed. Keep the requested
  primary/executor assignments in place while this diagnosis is open.

- Work began from upstream `main` commit `5ab17fa19e` (version 19.6.1) on branch
  `quality/systematic-quality-2026-12-14`. The previous audit branch and its initial audit
  checkpoint remain preserved and pushed to the fork.
- The branch has since merged current `origin/main` through `0bc4fde72f`. This includes upstream
  dialog-focus commit `8d3884d2fd` and the merged JSON-module bundling fix from PR #22850. The
  latest upstream PR is merged; its API status-check list is empty, so that is not test evidence.
  GitHub reports Actions enabled on the fork but zero workflows on its default branch, so no hosted
  run is available for this pushed feature branch. Do not treat `gh run list` returning an empty
  array as a green result.
- At the 01:45 CST resource sample, load was 12.80/12.44/23.78, all 23 GiB of swap was used, `/tmp`
  was 43% used, `/nas` 76% used, and I/O PSI was 17.05% some / 12.94% full over 10 seconds. Other
  Rust builds were active. Expensive local scans, full test suites, and builds are deferred until a
  fresh resource check permits them.
- A fresh 02:08 CST sample still showed 23 GiB swap used, load 17.84/20.61/24.31, 9 GiB available
  RAM, and I/O PSI 3.93% some / 0.63% full over 10 seconds. This is improved from the first I/O
  sample but remains a poor time for broad local CPU/I/O work; the next gate is deferred, not
  passed.
- At 02:16 CST pressure had worsened: load 26.76/23.78/24.18, 10 GiB available RAM, 23 GiB swap
  still allocated (4.7 MiB free), and I/O PSI 31.76% some / 22.75% full over 10 seconds. Affected
  Python tests and broader gates remain deferred.
- At 02:33 CST load was 19.73/24.63/24.31 with 10 GiB available RAM, 23 GiB swap allocated, and I/O
  PSI 5.61% full over 10 seconds. A `horizon-game-web` WASM build owned by another session was
  active; no build/test or process intervention was started.
- GitHub CI run [49230758750](https://github.com/can1357/oh-my-pi/actions/runs/49230758750) passed
  on the current upstream commit, including type/lint checks, web build, Rust tests/clippy/rustfmt,
  TypeScript test groups, and release jobs. The `v19.6.1` GitHub release was published on this run.
  No additional release or deployment is justified for this unmerged improvement branch.
- The preceding CI run [49229356866](https://github.com/can1357/oh-my-pi/actions/runs/49229356866)
  failed only `Test coding-agent native/unit (TS) 1/1`, job `151449869917`, at step
  `Test coding-agent native/unit bucket`. The matching job passed on
  [49230758750](https://github.com/can1357/oh-my-pi/actions/runs/49230758750), but the failed job
  log endpoint returned no content. This narrows the failure to that bucket but does not establish a
  root cause; Q0.4 remains open.
- The starting tree used mutable `cachix/install-nix-action@v31`; Q1.1 now pins its verified v31.11.5
  commit SHA. Python/RoboOMP CI did not exist at baseline; `.github/workflows/ci-python.yml` now
  tests Python 3.11/3.12 and runs RoboOMP web tests, type-check, and build. Local suites pass, but
  the pushed fork exposes zero workflows on its default branch, so no hosted receipt is available.
- Current CI has substantial coverage of linting, type checking, Rust, TypeScript, native addons,
  CLI smoke, install methods, and release binaries. The inspected workflow/scripts do not establish
  a repo-wide test coverage percentage or enforce a 99% coverage threshold.
- Coverage.py 7.18.0 is pinned in the Python SDK and RoboOMP development extras. The warning-free
  SDK rerun passed 113 tests on Python 3.11.14 with the package-local pytest config. With generated
  `_wire.py` included, coverage is 85.6% statements, 65.8% branches, and 83.0% combined; its raw
  per-line report is committed under `.audit/`. Per-module gaps include `_wire.py` at 42.7% branch,
  `client.py` at 69.0%, `host_tools.py` at 50.0%, and `protocol.py` at 68.8%. Q2.3.1 is complete;
  RoboOMP's full non-opt-in suite passed 759 tests with 4 documented skips. Its report is
  82.4% statements and 71.4% branches (79.9% combined); `tasks.py` is at 67.3%, `worker.py` at
  76.1%, and `host_tools.py` at 76.2%. `cli.py` is now at 45.1% and `logging_config.py` at 92.0%;
  `__main__.py` and `proxy/__main__.py` remain at zero measured coverage. Q2.3.1 and Q2.3.2 are
  complete; the uncovered SDK and RoboOMP
  branches still need contract review before proposing tests or exclusions. Coverage.py 7.18.0 was
  released Nov. 29, 2026 ([PyPI release](https://pypi.org/project/coverage/7.18.0/)).
- `packages/collab-web` has unit/DOM and local relay tests plus a production build. No dedicated
  browser E2E or WCAG gate was found in its package workflow. `packages/coding-agent` contains an
  axe-core audit utility, which is not evidence that every shipped web page is audited.
- Local Aegis is installed, but no repo-owned Aegis CI gate/baseline is present in the current
  upstream tree. Targeted production-profile scans of the two changed workflow files returned zero
  findings; Aegis reported YAML AST analysis unsupported. A full working-tree production scan has
  now run; its large false-positive surface and two required UTF-8 failures are documented in
  [the Aegis report](aegis-audit-2026-12-14.md). Q4.1 and Q4.2 remain open pending bounded source
  scope and manual triage.
- Local GitForge API health returns 200, but its CLI reports no token; `gitforge pipeline --list`
  returns 401 and this checkout has no `.gitforge.yml`. `gitforge-lane-watchdog.service` is failed
  because the runners check returns forbidden; its latest status report showed 50 runs, no queued
  jobs, and no zombie candidates. No auth, pipeline, runner, or service change was attempted.
- The repository Python lint/format commands initially exposed a real missing exception cause in
  RoboOMP plus non-reproducible Ruff configuration for `omp-rpc`. The cause is now chained, the SDK
  has package-scoped Ruff settings, and `python3 -m ruff check python sdk/python` plus
  `python3 -m ruff format --check python sdk/python` pass. The SDK-generated `_wire.py` is excluded
  rather than hand-formatted. An isolated Python 3.11 CI-mirror environment was later installed.
  Running both test directories in one pytest process reproduced a collection collision because
  each package owns a `tests` namespace. The CI workflow now runs each suite in its own process,
  matching the existing `test:py` script. The first separate SDK run then exposed a stale fixture for
  `cache_warming_end` (missing required `method`); the fixture now follows the authoritative wire
  schema. The final separate runs pass: omp-rpc 113/113; RoboOMP 753 passed, 4 skipped. The initial
  RoboOMP run surfaced three deprecations. They are now fixed: the 413 response uses the standard
  library status enum, pytest-asyncio has a supported minimum and explicit function fixture scope,
  and its Starlette TestClient extra `httpx2` is installed for tests. The affected proxy tests pass
  with deprecations treated as errors; the full 753-test run passes without warnings. The
  pytest-asyncio option was added in 0.24 ([configuration docs](https://pytest-asyncio.readthedocs.io/en/v0.24.0/reference/configuration.html));
  Starlette recommends `httpx2` for TestClient ([docs](https://starlette.dev/testclient/)). Q1.2
  remains in progress until the
  exact commit's GitHub Actions receipt is green. RoboOMP web's 27 tests, 32-file type check, and
  production build all pass under Bun 1.4.5, matching the version pinned in the repo workflow. The
  official release zip was verified against its published SHA-256 before use. The host's default Bun
  is 1.4.0, so the matching runtime was run from a temporary directory; the package command itself
  works with the required version on `PATH`.
- A direct invocation of the two tests added by upstream commit `8d3884d2fd` was not a valid package
  test run: it failed before tests loaded because generated `viewer.generated.json` and the Linux
  native addon are absent from this checkout. No test assertion ran. The isolated invocation of the
  `shell.test.tsx` file had the same native-addon prerequisite. Re-run through the package's CI test
  harness after prerequisites are built; do not classify this as a product regression or a pass.
- RoboOMP's four default-skipped tests are explicitly gated: three slot-permission E2E tests require
  `ROBOMP_PERMISSION_E2E=1`, and the omp-backed worker smoke requires `ROBOMP_INTEGRATION=1`. They
  were not run in this pass; the smoke uses a mock GitHub transport and temporary failing repo, so
  it is not evidence of a real provider E2E journey.
- A standards/spec review of commit `0cc921c6ff` found no behavioral issue in the Ruff formatting or
  exception-chain change, but identified that Ruff itself was still floating at `>=0.13`. RoboOMP
  now pins Ruff to 0.17.7, the latest verified release published 2026-12-10. The exact pinned
  version passes the repository lint and format commands. Python runtime suite validation and the
  workflow CI receipt are tracked separately; the commit review confirms Q2.3 coverage
  measurement remains open:
  [Ruff 0.17.7 release](https://github.com/astral-sh/ruff/releases/tag/0.17.7).
- Targeted Aegis scanning of `git_ops.py` produced four medium warnings. Three match
  strings/comments describing deliberately disabled Git protocols and sensitive Git configuration;
  the fourth matches a parser branch that accepts only empty-host or same-machine local `file://`
  remotes for local safe-directory handling. These are false positives in this context, not remote
  access paths. The edited `omp-rpc/client.py` scan returned zero findings. Full tracked-source
  scanning remains pending.
- A scoped Aegis MCP pass scanned the current plan, task/decision ledgers, and RoboOMP pyproject. It
  reported 0 findings for the pyproject, 25 for the task ledger, 48 for the decision log, and 80 for
  the plan. The risk scores were aggregated across mostly low/info findings; the identified medium
  matches are static local-service documentation and the prose phrase "keeps the current pin
  convention," not application data flow. AST analysis is unsupported for TOML/TSV/Markdown. The
  server ignored the requested production profile and every receipt says `mcp-default`, so this is
  useful triage evidence but not the production scan required by Q4.1. The separate full-repo Aegis
  process exited without a retained report and is not counted.
- The Amortyx research binary installed on the host was 0.8.0 from Oct. 26 and requested
  `https://dev.opencode.ai/v2/docs/models/`, which now redirects and is intentionally refused by the
  no-redirect scraper. I preserved it at `/var/tmp/amortyx-research-cli-0.8.0-2026-12-14`,
  atomically promoted the already-built 0.9.4 binary (SHA-256
  `ec295a6c4c6594ba4e2636e47ea9185f4b34ccb5f014752b8d84b3b228590a77`), and ran the report-only
  service. The production receipt at 2026-12-14T08:29:39Z records 14 sources, zero failures, zero
  stale/unknown sources, and OpenCode HTTP 200. The timer remains active; no credentials or routes
  were changed.
- Amortyx auth verification still fails every five minutes. An unauthenticated `GET /dashboard` on
  the loopback-only core router port 8787 returned 200, while all six managed fleet ports
  returned 401. The auth proxy on 8789 and LAN edge on 8483 both redirect unauthenticated
  `/dashboard` requests to `/login`. Root cause is now narrower: port 8787 is occupied by a manually
  launched `target/release/amortyx-router` in another live interactive OMP session, started Dec. 13;
  its environment lacks `AMORTYX_AUTH_ENFORCE`, while the systemd unit defines it as `true` but
  remains in auto-restart with no main process. This is a shadow-process/configuration gap, not
  proven binary staleness or an externally reachable bypass. Do not stop that session without a
  handoff; restore the managed service only through its qualified start path, and keep the
  verifier's auth assertion intact.
- OpenCodifier's `opencodifier` profile is enabled and selects only its server. Fedora's
  `/v1/healthz` reports v0.6.1, a healthy built-in lexical/relational engine, and no required GGUF
  dependency; `doctor` warns that optional model artifacts are absent. The remote Codex command
  reports v0.6.2. A real read-only `codify_gate` decision accepted deferring heavyweight jobs under
  the captured pressure snapshot (confidence 0.92915144). This validates service-to-MCP execution,
  not ranking quality or all tools.
- BigData's `knowledge` profile selects its bridge; the Fedora tunnel and `bigdata-knowledge`
  v1.26.0 MCP bridge are live. Two safe read-only calls (`query_memory` for `oh-my-pi`,
  `knowledge_search` for `OpenCodifier`) returned HTTP 200 and zero results. The bridge is
  reachable, but the repo's relevant memory corpus/index is absent or not discoverable under these
  queries. Investigate ingestion, tags, and retrieval semantics before adding anything; no synthetic
  memory was written. Q6.2 remains open.
- The canonical `backend-fixed` memory lifecycle is scheduled by `claude-memory-nightly.timer`
  (03:15 local, up to 15 minutes randomized delay); the installed service is linked to the tracked
  unit, the timer copy is identical, and the last run exited successfully.
  `scripts/harnessctl doctor` reported 4,190 searchable context-memory items and zero legacy rows,
  but no context-memory rows are attributed to the OMP project key `nas-Temp-repos-oh-my-pi`; the
  OMP per-project session directory inspected for that key is empty. BigData and context-memory are
  separate systems, so Q6.10 will verify the intended OMP boundary rather than treating the two
  stores as interchangeable.
- The memory status reporter incorrectly counted the current date as missed before its timer window
  had elapsed. I added a timer-window boundary regression and fixed the reporter in `backend-fixed`
  commit `8dba048e` on `fix/memory-nightly-status-window-20261214`, pushed to the Harness GitHub
  branch. All 13 focused tests pass; targeted Ruff check and format pass; its pre-push Aegis gate
  found no new findings. The corrected 30-day report is 27/30 and lists 2026-11-14, 2026-11-16, and
  2026-11-26 as missing; it no longer flags 2026-12-14 before 03:30. Q6.5 stays open for
  duplicate/dangling-edge and retention-scope review.
- The same harness doctor reported that the installed `backend-hooks` binary differs from the
  repository's `target/release/backend-hooks`; it explicitly cannot establish which artifact is
  newer. Its `duplicate-project-links` scan was skipped because `HARNESS_SCAN_PROJECT_LINKS=1` was
  not set. Both remain open findings: binary reconciliation is Q6.11, and project-link/skill
  activation remains in Q6.6.
- At 08:49:29Z, available RAM was 9.9 GiB and load was 17.96/13.63/17.13; I/O PSI was 5.81% some and
  3.84% full avg10, 6.66% full avg60. This is lower than earlier peaks but still meaningful pressure
  on a shared host, so full test/build/Aegis jobs remain deferred. The exact sample and decision are
  in the task decision log.
- A later `gitforge check --fast --changed` reported zero changed files and expanded into
  workspace-wide `cargo fmt --all -- --check`. It was interrupted after roughly 66 seconds when I/O
  PSI rose to 54.77% some / 43.75% full avg10 alongside another active runner build. No formatter
  process remained and no result is counted. At 08:54:57Z I/O PSI remained elevated at 51.42% some /
  42.77% full avg10 and 27.81% full avg60; broad gates remain deferred.
- The current Git remotes are GitHub origin and fork; a local GitForge CI run has not yet been
  established. Prior findings about Fedora Pro routing, T5500 on-demand lifecycle, BigData
  retrieval, memory maintenance, MCP/skill activation, and GitForge anonymous Git access remain
  historical and require fresh probes before acting on them.

## Phases and gates

### Phase 0 — preserve and baseline

- **Work:** Q0.1 and Q0.2 are done; Q0.3 is in progress; Q0.4 is pending.
- **Gate:** The branch is based on current upstream, existing work is preserved, the ledger is
  current, and resource evidence supports the next action.

### Phase 1 — fast CI defects

- **Work:** Q1.1 is done (Nix action SHA pin); Q1.2 is in progress (Python/SDK/RoboOMP web
  workflow); Q1.3 is planned (Rust PR-check cost/risk); Q1.4 is in progress (actionlint passes,
  GitForge receipt pending); Q1.5 is done (Ruff 0.17.7 pin and exact-version check).
- **Gate:** Python tests/Ruff and web test/type/build jobs pass on real runtimes; GitForge retains
  an exact-commit receipt.

### Phase 2 — coverage baseline and test gaps

- **Work:** Q2.1–Q2.4 measure TypeScript, Rust, Python coverage and inventory test levels; Q2.5 sets
  staged package thresholds toward the 99% owned-code target.
- **Python sequence:** Q2.3.1 and Q2.3.2 have committed per-module evidence; Q2.3.3 reviews
  generated `_wire.py`; Q2.3.4 maps uncovered SDK client/protocol/host-tool branches; Q2.3.5
  reviews RoboOMP CLI/logging entry contracts and subprocess coverage; Q2.3.6 maps the lowest
  RoboOMP modules to consumer behavior before tests or thresholds.
- **Gate:** Reproducible per-language reports exist; exclusions are reviewed; executable thresholds
  pass in CI.

### Phase 3 — end-to-end and accessibility

- **Work:** Q3.1 maps supported user journeys; Q3.2 validates install and binary smoke paths; Q3.3
  adds real-browser coverage; Q3.4 audits WCAG 2.1 AAA and 2.2 criteria; Q3.5 records exceptions.
- **Gate:** Tests exercise built artifacts and real flows; accessibility evidence includes manual
  review and does not overclaim from axe alone.

### Phase 4 — Aegis and security

- **Work:** Q4.1 has a full-tree receipt but still needs a bounded tracked-source pass because two
  required files failed UTF-8 decoding and many analyzer units are unsupported. Q4.2 tracks
  credential, exploit-path, and PII triage separately. Q4.3 evaluates a public CI gate only after
  the scanner scope and findings are reviewable.
- **Gate:** A retained production-profile full-scope receipt exists; each finding has a fix or
  evidence-based disposition.

### Phase 5 — architecture, smells, and documentation

- **Work:** Q5.1 reviews package boundaries and contracts; Q5.2 audits public and contributor docs;
  Q5.3 evaluates docs checks; Q5.4 preserves duplication where independent clients have separate
  lifecycle contracts.
- **Gate:** Findings have stable IDs, evidence, severity, confidence, impact, and acceptance
  criteria; no speculative architecture rewrite.

### Phase 6 — local infrastructure integration

- **Work:** Q6.1 refreshes Fedora/T5500 routing; Q6.2 verifies OpenCodifier and BigData; Q6.3 fixes
  Amortyx auth; Q6.4/Q6.7 verify GitForge; Q6.5 audits memory; Q6.6 verifies skills/MCP; Q6.8 awaits
  safe owner handoff; Q6.9 is done; Q6.10/Q6.11 verify OMP memory scope and hook binary.
- **Gate:** Each service has a real read-only or safe canary; no auth weakening, direct router
  restart, or power automation without qualification and rollback evidence.

### Phase 7 — promotion

- **Work:** Q7.1 runs final gates; Q7.2 validates GitHub and GitForge CI; Q7.3 reviews the exact
  diff and rollback; Q7.4 decides release/deployment eligibility.
- **Gate:** The exact pushed commit is green, the worktree is clean, and no duplicate release is
  created.

### WCAG scope

The requested standard is WCAG 2.1 AAA (the user wrote “WGCA”). WCAG 2.1 AAA means every applicable
Level A, AA, and AAA success criterion must be met for the full page and each complete process. W3C
does not recommend requiring AAA as a blanket policy for entire sites because some content cannot
meet every AAA criterion. The audit will still target the highest applicable conformance for the
controlled OMP pages, record criterion-level exceptions, and also note WCAG 2.2 additions because
W3C encourages using the latest version. Automated axe results are evidence for some criteria, not a
complete conformance claim.

## Research and practices adopted

- GitHub's Actions security guidance recommends least-privilege `GITHUB_TOKEN` permissions and
  immutable full-SHA action pins; GitHub also documents workflow dependency lockfiles and dependency
  review. OMP already pins nearly all actions; the plan fixes the single observed exception and
  keeps the current pin convention because no maintenance benefit justifies a switch:
  [GitHub Actions security hardening](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions),
  [workflow dependency lockfiles](https://docs.github.com/en/actions/concepts/security/workflow-dependency-lockfiles),
  [dependency review](https://docs.github.com/en/code-security/supply-chain-security/understanding-your-software-supply-chain/about-dependency-review).
- GitHub's concurrency semantics can cancel in-progress runs when `cancel-in-progress` is true.
  OMP's current workflow has special non-canceling release concurrency; preserve that behavior and
  test changes against release jobs:
  [workflow syntax: concurrency](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#concurrency).
- Bun supports line/function coverage reports and thresholds. Its documentation says a missing
  metric retains its default and describes reporter-specific behavior, so capture actual metrics and
  verify the gate semantics before setting thresholds:
  [Bun test coverage](https://bun.sh/docs/test/code-coverage).
- Ratatui's contributor workflow centralizes CI through `cargo xtask ci` and highlights its
  `TestBackend` for UI behavior. OMP already centralizes TypeScript and Rust test execution in
  scripts; improve task discovery and test contracts rather than adding a second runner:
  [Ratatui contributing guide](https://github.com/ratatui/ratatui/blob/main/CONTRIBUTING.md).
- W3C defines conformance over full pages and complete processes and warns against a blanket AAA
  policy; this plan uses page/process evidence and reports criterion-level gaps instead of an
  unsupported global claim:
  [WCAG 2.1 Recommendation](https://www.w3.org/TR/2025/REC-WCAG21-20250506/),
  [WCAG 2 overview](https://www.w3.org/WAI/standards-guidelines/wcag/).
- Google's public engineering-practices guide treats review as a distinct quality control from
  automated checks. Keep project gates focused on observable contracts and retain explicit review
  and promotion boundaries for external publication:
  [Google Engineering Practices](https://google.github.io/eng-practices/).
- Accessibility scanners cover only automatable criteria and can produce false positives; maintain
  manual keyboard, reflow/zoom, semantics, and assistive-technology review alongside axe, and avoid
  treating a zero-violation scan as conformance evidence:
  [Section 508 testing overview](https://www.section508.gov/test/testing-overview/),
  [W3C WCAG 2.1](https://www.w3.org/TR/WCAG21/).

## Immediate implementation order

1. **Done:** pin `cachix/install-nix-action` to the current verified release commit, retaining its
   version comment.
2. **Done, pending runtime:** add a Python/SDK/RoboOMP web workflow with separate bounded jobs and
   existing commands; no stale PowerShell AST test was ported.
3. **Done for changed files:** `actionlint` passed; targeted Aegis scans found no matches (its YAML
   AST analyzer is unsupported). Capture fresh host pressure before a full scan or test suite.
4. Push this checkpoint. Then queue the resource-gated Aegis and coverage baselines through the
   local job system, one bounded job at a time.

## External evidence and limits

### Infrastructure refresh — 2026-12-14

- GitHub CLI authentication is currently available for `aliasfoxkde`, but `gh run list` for
  `quality/systematic-quality-2026-12-14` returned no runs. The pushed branch therefore has no
  hosted CI receipt. GitForge remains unauthenticated (`gitforge auth --status` reports no token;
  `gitforge pipeline --list` returns 401).
- A read-only local GitForge database check found an active push run for `refs/heads/main` at
  commit `fcbe5308`; Node lint, type check, and build had succeeded while `test-node` was still
  running and later jobs remained pending. This is a live unrelated run, not evidence for the
  quality branch. No pipeline was created or modified.
- Fedora currently serves the Qwen4 Turbo model from enabled `basalt-qwen4.service`; the Pro
  backend unit `basalt-pro.service` is installed but inactive and disabled. Its configured 19.6 GB
  model artifact exists. Fedora Pro requests through the configured proxy return 503 while the
  backend is stopped.
- The Turbo service currently consumes about 15.1 GiB of 15.9 GiB GPU memory and its slot endpoint
  showed seven of eight slots processing at the latest check. Do not start Pro or stop Turbo during
  active slots. Q6.1's next step is a controlled idle-time handoff with an immediate health and
  OMP smoke check and a documented rollback to Turbo if Pro cannot load or answer.
- T5500 Turbo remains available; a short OMP print request from `/tmp` succeeded with
  `--thinking=off`. Fedora Pro primary readiness and fallback are still not verified.

The source-of-truth tree is upstream `main` commit `5ab17fa19e`; the historical integration audit is
preserved on the separate audit branch. Findings in this plan are observations about that commit,
not claims that every package has been exhaustively audited. The GitHub status and release receipts
are remote CI evidence, not local verification. Local tests, Aegis, GitForge, accessibility,
coverage, and refreshed machine integrations remain pending until their gates and receipts are
recorded.

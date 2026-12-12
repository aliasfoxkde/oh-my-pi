# MCP, skills, and memory audit (2026-12-03)

Read-only audit of the user-wide harness and the memory runtime used from this checkout. No service, profile, or memory database was modified.

## Findings

### MCP routing

- **Good baseline:** the harness exposes narrow profiles (`memory`, `graph`, `scan`, `routing`, `opencodifier`, `jobs`, `web`, etc.) and `none` is the default. `codex-profile` reads the allowlisted category, checks that requested servers exist in Codex configuration, then explicitly enables selected servers and disables the rest. The current OMP `glm` profile has only the intended `opencodifier` server enabled; its other server names are in `disabledServers` and are harmless.
- **Broken profile:** `knowledge` is present in both Claude and Codex profile manifests and requests `bigdata`, but `bigdata` is absent from both configured server inventories. The profile cannot launch. Its descriptions also disagree about service port and runtime preconditions. The local port 8080 is TaskWizer, not BigData; the separate Fedora BigData service is inactive on port 8084. Resolve the service and data ownership before repairing the profile.
- **Audit drift risk:** the shared manifest and each client's configured-server inventory are separate sources of truth. The profile wrapper correctly fails closed, but no routine check currently guarantees every profile's servers are configured. Add a static validator and run it in harness CI.
- **Wildcard cost:** `all` selects every configured MCP server. Keep it for diagnosis only; category profiles are more predictable and reduce startup/context overhead.

### Skills

- The skill catalog provides a large number of lazy-loaded local instructions, including local service and workflow skills. Skills do not all execute or load their full instructions on every turn; their descriptions are the discovery surface. The main efficiency risk is catalog noise and overlapping triggers, not every skill body being in context.
- There are overlapping names and responsibilities across local skills and cached plugin skills (for example `openai-docs`, `codebase-design`, and `setup-pstack` in the exposed catalog). Some similarly named local skills have different scope. Prefer one canonical trigger per task, and mark legacy or specialized variants clearly instead of removing them without checking callers.
- Continue loading skill bodies only when a trigger applies. MCP selection should remain an explicit, narrow per-task action.

### Memory runtime

- Context-memory is project-scoped and SQLite-backed. MCP `search` defaults to durable rows; working rows and candidates require explicit options, while `rehydrate` combines FTS, optional Ollama reranking, and session activity. A query from this checkout found no matching oh-my-pi project rows, although the shared DB contains 7,070 records across 153 projects. That explains why the service can be healthy while this repository has no surfaced memory.
- Store counts: 4,371 candidate, 1,738 working, 874 superseded, and 87 durable. There are 4,225 candidate `file_edit` rows, 209 duplicate `(project,title)` groups, and 10 dangling `supersedes` references. FTS indexes all 7,070 rows; `context_edges` and `context_embeddings` are empty, so graph and embedding recall are not currently populated in this store.
- A nightly maintenance service consolidates exact repeated observations into candidates, archives and prunes expired working/candidate/superseded rows, vacuums after deletion, and caps retained archives/dream reports. It does not automatically promote candidates. The current 4,225 file-edit candidates need a review/expiry effectiveness check; they may be refreshed by repeated observations and are not useful durable memory by themselves.
- Nightly coverage was 25/30 days (83.3%) at audit time. The timer is active and the installed service matches the tracked service; its I/O guard can skip a run. A separate `memory-cleanup.timer` is listed but inactive. Expiry checks found no rows past expiry at audit time, so there is no immediate expired-record backlog.
- The direct legacy `session-memory.py --cleanup` command deletes expired rows and runs `VACUUM`, but it is not the main maintenance path. Prefer the guarded nightly maintenance job so pruning is archived and reported.

## Recommendations

1. Add a profile-manifest validator that checks references against the matching client server registry and fails CI on unresolved names; fix or remove the BigData `knowledge` route only after its actual endpoint and data owner are established.
2. Add a project-scoped memory health report: counts by project/state/kind, expired backlog, durable vs candidate ratio, duplicate groups, dangling supersedes, FTS coverage, and nightly run coverage. Do not dump memory contents into routine logs.
3. Add a candidate review queue sorted by confidence/importance and age, with provenance visible and explicit promotion only. Report candidate counts and oldest age; identify why thousands of file-edit candidates remain live and ensure repeated observations do not extend irrelevant rows forever.
4. Investigate the five missed nightly runs and the I/O admission threshold. Preserve the guard; improve alerting/status rather than running a competing cleanup job.
5. Confirm whether graph edges and embedding reranking are intentionally disabled. If enabled, instrument their population and fail/alert when a configured capability remains empty; otherwise document lexical-only behavior.
6. Add explicit onboarding or an opt-in repository memory seed for oh-my-pi if project-scoped memory is desired. Do not backfill broad historical session content automatically.
7. Review skill catalog aliases and overlapping triggers; retain specialized workflows where they carry distinct safety constraints, and merge only true duplicates.

## Evidence and limits

- Profile manifests: `/home/mkinney/repos/backend-fixed/.claude/mcp-profiles.json`; configured client inventories: `/home/mkinney/.codex/config.toml` and `/home/mkinney/.config/claude/mcp-servers.json`.
- Memory store: `/home/mkinney/.claude/memory/sessions.db`; maintenance: `/home/mkinney/repos/backend-fixed/scripts/memory_maintenance.py`; coverage: `memory_nightly_status.py`; project-scoped query implementation: `/nas/Temp/repos/ClaudeSetup/scripts/context-memory-mcp.py`.
- The SQLite checks were read-only. Duplicate title groups are a review signal, not proof that all grouped memories are semantically redundant. Empty graph/embedding tables indicate this database has no such rows, not that all memory features or other stores are disabled.

## Follow-up implementation and current state

The dated baseline above captured the store before a separate in-progress maintenance pass in `/home/mkinney/repos/backend-fixed`. I preserved that work and rechecked the live state after it completed:

- The BigData `knowledge` profiles are now explicitly disabled in both client manifests with the endpoint collision documented. Both launchers reject that profile before launching a server; both `all` launchers omit BigData.
- A new `harnessctl doctor` check validates enabled profile references against each client's configured MCP inventory. It passes on the live manifests. Its regression test covers enabled missing references, disabled references, and wildcard selection.
- The memory owner completed an online backup and reversible cleanup before this follow-up. The current database passes `PRAGMA integrity_check`; it has 1,268 rows and 1,268 FTS rows, zero active `file_edit` rows, zero durable rows without provenance, zero working rows without expiry, and zero orphan edges. The backup and row archive are recorded in the harness-owned handoff at `docs/handoff/memory_lifecycle.md`.
- The separate Amortyx memory database at `/nas/Temp/work/amortyx-mcp-state/memory.db` passes integrity check and contains zero `memory_items`; it is not the context-memory store used for session rehydration.
- Focused harness/profile/memory validation passed 118 tests. `harnessctl doctor` passes, including the new profile consistency check. `ruff check` and `git diff --check` pass for the profile-validator change.
- Memory-state relocation remains gated: three long-lived `context-memory-mcp.py` processes are still running against the current path, which resolves inside the backend-fixed checkout. I did not stop those processes or move the database. Drain/restart them through their owning client lifecycle, verify no writers remain, then migrate with the documented compatibility path and rollback backup.
- Skill catalog checks cover frontmatter and unique first-party skill names. No skill files were changed. A positive and near-miss live skill-selection trace on the target client/model remains unverified; the current session does not expose the client Skill invocation tool.
- The five historical missed nightly runs remain unexplained, but the service now records future admission outcomes. Current 30-day coverage is 25/30; do not infer a reason for older gaps.

### December 4 gate check

- Three memory MCP processes remain: two are child processes of Agy sessions and one is under the persistent OpenCode server. They still use the in-checkout state path. Their owners must close/restart the corresponding sessions before state migration; terminating them here would interrupt other active sessions.
- Fedora's `bigdata.service` remains disabled and inactive. Its unit points at `/home/mkinney/work/bigdata-current-20260908/target-release/release/bigdata-server`; its preserved data directory contains one 747-byte JSON record dated September 8, and port 8080 has no listener on Fedora. The newer candidate is not an upgrade of that unit until provenance, compatibility, and auth are confirmed.
- A candidate invocation using `--version` unexpectedly started a loopback server. The exact process was terminated; follow-up checks found no candidate process or port-8080 listener, the existing systemd service remained inactive, and the preserved data file timestamp and size were unchanged. Do not use `--version` as a candidate probe.
- This session positively exercised the iterative-system-enhancement skill workflow. A separate near-miss invocation trace on the target skill runtime is still not available here.

No changes in this follow-up modified live memory records or stopped services. The profile-validator and memory-remediation changes in the harness repository remain uncommitted user work.

# System Integration Audit (2026-12-01)

This is a point-in-time inventory of the local developer tooling around oh-my-pi. “Configured” means a profile or config entry exists; “verified” means a live handshake or health request succeeded. MCP profiles are opt-in. The `none` profile intentionally loads no servers, so a configured integration is not available in every Codex or OMP session.

## Integration matrix

| System | Configured surface | Verification | Current gap |
|---|---|---|---|
| Skills | 104 skill directories under `~/.codex/skills`; one under `~/.agents/skills`; skill definitions are supplied to this Codex environment. This repo has no local `.agents/skills` entries. | Skill catalog is available in this session. | Skills are selected by task and are not all run automatically. |
| Harness | User-wide policy lives in `/home/mkinney/repos/backend-fixed`; the repo-specific AGENTS instructions point to it. A `jobs` profile and user job-manager service are present. | `codex-profile jobs --dry-run` resolves to `harness-jobs`; the user systemd service list includes `backend-fixed-job-manager`. | Verify the job MCP handshake and document which checks must use its admission queue. |
| Aegis / Atheon | `scan` profile selects Aegis and Atheon. Their MCP executables are configured and present. | Aegis MCP 0.6.4 completed initialize/tools-list and advertised seven tools. | Both are opt-in through `codex-profile scan`; no scan was run as part of this connectivity audit. |
| Amortyx | CLI and MCP are installed; `routing` selects local Amortyx. Multiple Amortyx user services are running. | `amortyx doctor` reads the local router config and reports a missing `AMORTYX_API_KEY`; it also reports a `0.0.0.0` bind without a validator. It says non-public routes fail closed with 503. | Reconcile the doctor’s config findings with the running auth-proxy/router units, supply provider credentials through the intended secret path, and verify one authenticated request before relying on routing. Compression and dedup remain off. |
| GitForge | The global harness identifies GitForge as the primary CI/CD platform. Its API, CI, Git HTTP, and SSH ports were listening locally. | Listener check succeeded. | This oh-my-pi checkout has only the GitHub `origin`; it has no `gitforge` remote. Confirm the GitForge repository owner/path before adding a remote or pushing. |
| BigData | `knowledge` selects the BigData MCP bridge, and the local service listens on port 8080. | `GET /mcp/tools` returned HTTP 401, `Missing authorization header`. The configured bridge does not add an authorization header. | The profile is not currently usable end to end. Add secure credential forwarding after identifying the service’s supported secret source; never put a key in this repo or print it. |
| Memory | `memory` selects `context-memory`; `graph` selects `codebase-memory-mcp`. A separate generic MCP `memory` server is configured but disabled and is not in the `memory` profile. | Context-memory 1.26.0 completed initialize/tools-list and exposed search, decisions, todos, save, promote, and rehydrate. | The profile intentionally uses context-memory, not the separate generic memory server. Verify code graph availability per repo before relying on graph results. |
| OpenCodifier | Dedicated Codex `opencodifier` profile points to the local MCP executable. The active OMP `glm` profile now also configures that executable in `~/.omp/profiles/glm/agent/mcp.json`, with `--focus-budget 512` and a 30-second tool timeout. | The local service is active on loopback; `/v1/healthz` reports status `ok`. The stdio MCP handshake advertised six tools. A sample decision returned `verify` on ambiguous fixture input, demonstrating its confidence gate. | The release binary was built Oct 23 and reports 0.6.1; current source includes `codify_gate`, but the installed MCP binary does not expose it. Rebuild and verify only when host build admission allows. OpenCodifier is a decision tool, not a general prose model, and it reduces model calls only when the caller actually uses its tools. |
| Headroom / local proxy | `headroom` is configured and included in the `code` profile; Amortyx has a separate `routing` profile. | A loopback listener exists at the configured Headroom port; Amortyx auth-proxy/router user services are active. | Confirm which Amortyx listener is the intended production route before changing local model routing. |

## OpenCodifier usage

- Start Codex with `codex-profile opencodifier` to load only OpenCodifier’s MCP server. The profile has no remote dependency.
- New OMP sessions using the `glm` profile are configured to load OpenCodifier from its profile `mcp.json`. Existing OMP sessions need `/mcp reload` or a restart.
- Use `codify_gate` for a narrow yes/no proceed decision when the installed runtime exposes it, `codify_decide` for typed decisions, and `codify_batch` for independent decisions. Treat `verify`/abstain as a handoff to normal reasoning; do not turn low confidence into an automatic choice.
- Do not register it as a general chat-completion model. Its supported contract is structured decisions, not free-form generation.

## Next steps, in order

1. **Refresh OpenCodifier safely.** The working tree is on a feature branch with an untracked `site/.claude/` directory; preserve it. Wait until CPU pressure falls below the host build-admission threshold, build the current release binary, then compare its MCP tool list with source and run one `codify_gate` smoke. Restart the user service only after the new binary passes.
2. **Repair BigData authentication.** Identify the service’s supported key source and teach the bridge to forward it without exposing secrets. Re-test `/mcp/tools` through the bridge, not just the upstream REST endpoint.
3. **Connect this repo to GitForge.** Confirm whether the existing `can1357/oh-my-pi` repo exists in GitForge and identify the canonical remote URL. Add a local `gitforge` remote only after identity is confirmed; do not push as part of this audit.
4. **Reconcile Amortyx health.** Compare `amortyx doctor` findings with the active service unit’s actual environment and auth proxy. Fix the config or the doctor’s selected config path so the check reflects the service that users run.
5. **Verify graph and job tools.** Run read-only MCP handshakes for codebase-memory and harness-jobs, then verify repository indexing and managed job status using their intended profiles.
6. **Keep profiles narrow.** `none`, `scan`, `routing`, `knowledge`, `memory`, `graph`, `jobs`, and `opencodifier` are separate opt-in surfaces. Add servers to a combined profile only when repeated workflows justify their prompt/tool overhead.

## Evidence and limits

- `codex-profile <name> --dry-run` confirms profile-to-server mappings; it does not start the server.
- OpenCodifier `tools/list`, health, and fixture decision were run locally. The OMP MCP config is valid JSON, but the in-process OMP config loader could not be exercised because this checkout lacks its `pi_natives` addon. New OMP sessions still need to confirm the server appears under `/mcp list`.
- The OpenCodifier source checkout has user-owned untracked content; no source files were edited, and no rebuild was attempted under current CPU pressure.
- Current host CPU PSI is about 30%, above the 20% build-admission limit; wait for the admission gate before rebuilding OpenCodifier or oh-my-pi native bindings.
- No credentials were read into this report. No GitForge push, service restart, model route change, or power operation was performed.

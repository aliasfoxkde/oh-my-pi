# System Integration Audit (2026-12-02)

This continues the 2026-12-01 integration inventory and records the OpenCodifier installation, runtime checks, and remaining infrastructure gaps.

## Completed: OpenCodifier on Fedora

OpenCodifier was compiled on Fedora from a clean archive of tracked commit `681b9c07cbf596f328a6873ba09faa30b10cc420`, under the host build lease. The NAS checkout at `/nas/Temp/repos/OpenCodifier` was not modified; its untracked `site/.claude/` content remains intact.

- Installed `/home/mkinney/.local/bin/opencodifier`, version `0.6.2`.
- Added and enabled Fedora user unit `opencodifier.service`. It binds only `127.0.0.1:8177`, uses `--focus-budget 512`, and runs with `NoNewPrivileges`, `PrivateTmp`, and a strict filesystem view. It is not exposed on the LAN.
- Connected the active OMP `glm` profile and the Codex and Claude `opencodifier` profiles through SSH stdio to Fedora. These MCP profiles remain opt-in.
- A direct spawn from the configured OMP MCP entry completed `initialize`, `tools/list`, and `codify_gate`. Server version was `0.6.2`; all seven tools were present. The canary returned `outcome=verify`, `proceed=false`, the expected safe handoff for an uncertain decision. A full OMP prompt explicitly requesting that tool timed out after 150 seconds, so the model-to-tool session path is not yet verified reliable.
- Fedora HTTP checks passed for `/v1/healthz`, `/v1/capabilities`, `/v1/models`, and a typed `/v1/decide` request. The service identifies itself as `focused-v1@512`.
- The repository release e2e validator passed **30/30 checks**, including HTTP behavior, cache reuse, graph validation, MCP handshake/tool list, and recipe install/serve.

OpenCodifier is a deterministic decision service, not a prose model or automatic token router. It can reduce model use when a caller chooses its MCP tools and receives `accept`; `verify` or abstain should return to normal reasoning. No token-savings percentage has been measured.

### Inference route canary

OMP confirmed selectors `fedora-proxy/Pro` and `t5500-proxy/Turbo`; SSH to T5500 and its model endpoints were reachable. A concurrent one-run generation probe completed 256 output tokens on each route. The valid OMP JSON sample reported 8.16 tok/s for Fedora Pro and 20.69 tok/s for T5500 Turbo, with first-token delays of 27.6s and 9.5s. This cold/queue-affected canary is not a sustained benchmark and does not support the 500 tok/s target. Two later warm probes exited successfully, but summary extraction failed on a changed result shape; the longest shared run took 106s for 128-token requests. Repeat with a schema-aware, persisted benchmark before changing routing or claiming throughput.

## Integration status and gaps

| System | Current evidence | Remaining gap |
|---|---|---|
| Skills and harness | Skills are available to this session. Harness jobs MCP initialize/list succeeded; `job_health` returned `ok` with no active managed jobs at probe time. | Installed skills do not run in every session. Continue to use the narrow profile for each workflow. |
| Aegis / Atheon | Aegis MCP initialize/list succeeded; `scan` profile maps Aegis and Atheon. | No whole-repo scan was run in this pass. Keep scans bounded and use the host admission gate. |
| Memory | Context-memory had previously passed initialize/list. Graph MCP initialize/list and a read-only GitForge architecture query succeeded. | Graph index covers `/nas/Temp/repos/GitForge`, not the oh-my-pi NAS checkout. The existing oh-my-pi graph is rooted at `/home/mkinney/repos/oh-my-pi`; confirm whether it represents this checkout before relying on it. |
| GitForge | GitForge services are reachable. The code graph indexed `nas-Temp-repos-GitForge` with 8,709 nodes and 39,324 edges. Fedora has a working GitForge CLI. | The local `~/.local/bin/gitforge` symlink is broken. Fedora CLI repository listing returned 401 and requires interactive `gitforge auth --login`; no password was requested or handled. This checkout still has only GitHub `origin`; do not add a GitForge remote until authenticated listing confirms the exact owner/name and URL. |
| BigData | A clean tracked-source `bigdata-server` `2.0.0-alpha.12` passed an isolated Fedora canary: `/health`, 16 MCP tools, and `query_memory` over an empty temporary store. | Expected local port `8080` is not BigData: it serves TaskWizer API `0.1.0` (`/health` 200, `/ready` 503, `/mcp/tools` 401). Fedora already has a separate `bigdata.service`, disabled/inactive on port `8084`, and a persistent store at `/home/mkinney/work/platform-state/bigdata/data`. Preserve this unit and data; verify its owner, binary provenance, backup, and reason for being disabled before starting or replacing it. The new binary is retained as an inactive candidate at `/home/mkinney/.local/lib/bigdata/2.0.0-alpha.12/bigdata-server` (SHA-256 `c07d70711c6e530767a327d65595c03fb1c61fb904a5b3a2ff33a71de3291e5d`). The `knowledge` profile still points to the unrelated local port and is not usable end to end. |
| Amortyx | MCP initialize/list succeeded; `amortyx doctor` ran. | `AMORTYX_API_KEY` is absent; the active configuration binds `0.0.0.0` without a validator/CORS allowlist, and non-public routes fail closed with 503. Do not route through it until the auth method, secret source, and allowed origins are established. |
| OpenCodifier | Fedora service and Codex/Claude profiles are live. The OMP MCP entry passes a direct stdio canary. | The full OMP prompt timed out after 150 seconds. No automatic OpenCodifier-to-Amortyx router integration or measured savings exists. Keep it opt-in until the OMP session path completes. |
| WOL / power lifecycle | Fedora and T5500 were reachable over SSH at audit time. | No MAC/readiness/drain/shutdown drills or power operations were performed. Keep T5500 always-on until those gates are proven. |

## Next steps

1. **BigData operator review:** inspect the existing Fedora unit and backup/restore state; decide whether to re-enable its existing port-8084 deployment. Then point the `knowledge` MCP bridge through an SSH tunnel to Fedora loopback. Do not use or overwrite the separate candidate binary until data compatibility is verified.
2. **GitForge authentication:** complete interactive login with the Fedora CLI, list repositories, and confirm whether `can1357/oh-my-pi` exists. Then repair the local CLI and add a remote only after the canonical URL is established.
3. **Amortyx readiness:** supply the provider key via its intended secret manager and choose a validator/CORS policy for the hosted bind, or deliberately convert all consumers to loopback. Re-run doctor and a bounded authenticated request.
4. **Throughput:** fix the benchmark output parser, separate TTFT from decode rate, warm each model, and run repeated overlapping requests with shared wall time. Keep model roles and fallback unchanged until the latency is explained.
5. **Graph and scans:** verify the indexed oh-my-pi root against this checkout; run a bounded Aegis/Atheon scan after resource pressure is low.
6. **Power:** collect T5500 NIC/MAC, boot/readiness and drain behavior, then run controlled WOL and shutdown failure drills before adding automation.

## Validation, rollback, and limits

OpenCodifier rollback on Fedora is `systemctl --user disable --now opencodifier.service`. Client rollback is to restore the prior local binary command in the three OpenCodifier MCP registries. The service remains loopback-only, so no firewall or LAN exposure change is needed.

During discovery, the GitForge graph indexer waited in uninterruptible NAS I/O for about two minutes. It was not signaled or duplicated; it later completed successfully. A separate workspace validation raised I/O PSI above the 20% gate, so no GitForge CLI rebuild or broad scan was started.

A BigData `--help` probe revealed that `bigdata-server` does not implement a help flag and started the candidate briefly on Fedora loopback port 8080. The exact process was terminated immediately; no HTTP requests were sent and the pre-existing Fedora `bigdata.service` was not changed. The pre-existing `/home/mkinney/data` directory had an older timestamp and was left untouched.

No commits or pushes were made. Existing user changes in oh-my-pi, OpenCodifier, BigData, and GitForge were preserved.

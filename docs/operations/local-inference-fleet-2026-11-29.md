# Local Inference Fleet Plan (2026-11-29)

This is a dated, evidence-based plan for routing oh-my-pi work across the always-on MiniPC, the Fedora Pro host, and the T5500. It separates observed state from assumptions and follow-up work. It does not authorize power control or service installation.

## Goal and success measures

- Keep Fedora Pro / Inkling 2 Mini as the default interactive model.
- Route generic task executor agents to Turbo on the T5500.
- Measure at least 500 generated tokens/second of aggregate decode throughput under concurrent load, while recording single-request speed, time to first token, failures, and output quality separately.
- Make T5500 availability on-demand only after wake, readiness, timeout, and recovery behavior are proven.
- Keep an always-on path available on the MiniPC; consider Amortyx-router only after its reliability and latency are measured independently.

“500+ tokens/sec” means aggregate generated tokens divided by wall-clock time across simultaneous requests. It does not mean one response streams at 500 tokens/sec. OMP's `bench --detailed --par N` exposes single-user and parallel throughput for one selected model. A cross-host fleet measurement will also need both hosts exercised concurrently; do not add per-host headline numbers if they were not achieved over overlapping time intervals.

## Observed state

| Item | Evidence | Status |
|---|---|---|
| Worktree | `git status --short --branch` showed `main...origin/main`, clean | observed |
| OMP profile | `/home/mkinney/.omp/profiles/glm/agent/config.yml` | observed |
| Default role | `fedora-proxy/Pro` | observed; live `/v1/models` confirms this is the user's Fedora Pro / Inkling 2 Mini route |
| Task executor override | `task.agentModelOverrides.task = t5500-proxy/Turbo` | saved and read back from active OMP profile |
| Fedora endpoint | `fedora-proxy`, OpenAI chat completions; `/v1/models` reported `Pro` is Inkling 2 Mini via Basalt Spec6, NVFP4/MXFP8 + FP8 KV, 128K context, loaded/served, one context slot, no advertised tok/s | observed by read-only request; no generation benchmark in this audit |
| T5500 endpoint | On the earlier November 29 probe, `t5500-proxy` `/v1/models` reported `Turbo` as Qwen3.6-35B-A3B REAP/MTP, Q3_K_XL + Q4 attention/lm_head, 32K per-sequence context, four context slots, available but not loaded/served. On the November 30 canary, the host was unreachable. | prior model metadata observed; current reachability failed |
| Server-reported T5500 throughput | 321.1 aggregate tok/s across 8 clients; metadata names dual Tesla V100; measured 2026-11-18 | endpoint metadata only; not independently reproduced |
| Executor fallback | `retry.fallbackChains.t5500-proxy/Turbo = [fedora-proxy/Pro]`, with `retry.modelFallback = true` | saved and read back; fallback behavior not runtime-verified |

At that historical T5500 rate, Fedora Pro would need to contribute about 179 tok/s during the same interval to reach 500. That is only a rough arithmetic target: the Fedora Pro endpoint reports no rate, and simultaneous load can change both hosts' throughput.
| Machine running this audit | Initial Nov 29 snapshot: Debian 13, 30 GiB RAM, swap fully used, `/tmp` 92% with 1.4 GiB free. Refreshed Nov 30 18:42 local: 18 GiB RAM available, 15/23 GiB swap used, `/tmp` 37% with 11 GiB free, load 2.63; CPU PSI `some avg10=29.82%` | space has recovered; CPU pressure remains above the native-build admission gate, and swap is still substantially used |
| Amortyx-router | no endpoint or health check observed in this audit | unverified; keep out of the active route |
| Wake-on-LAN / shutdown | no tested host-specific wake or power controller observed | unverified; do not automate yet |

The initial `agy models` / `agy agents` probes failed inside this sandbox because `agy` could not create its normal log/crash files and could not bind a localhost listener. Do not treat that as an agy service failure. Google documents `--model` and `--agent` for per-session routing, but the CLI probes did not verify its configured model catalogue here.

## Current routing

The active profile's default model is already `fedora-proxy/Pro`. A live model-list response confirmed that alias is the desired Inkling 2 Mini service and it was loaded. A short direct chat request then returned `READY` with a normal stop reason; server timing metadata reported 100.2 generated tok/s for that sample, which is not a throughput benchmark. The task executor uses `t5500-proxy/Turbo`. A later canary could not connect to T5500, so a model-specific retry fallback to the verified Fedora Pro endpoint is now configured. The fallback setting reads back correctly but has not yet been exercised by an OMP task.

The routing follows OMP's documented `task.agentModelOverrides` route for the bundled `task` agent. Other worker types (including `sonic`) are not changed. OMP's role alias resolution and executor overrides are documented in [task agent discovery](../task-agent-discovery.md#vibe_spawn-tier-routing) and [model roles](../models.md#model-roles).

The active profile is outside this repository at `/home/mkinney/.omp/profiles/glm/agent`; routing changes are local machine settings and are not committed here. The readback and earlier `/v1/models` responses confirm saved selectors and server model identities. The T5500 canary failed with host-unreachable, and its Turbo model had been unloaded in the earlier metadata snapshot. An OMP task request is still needed to verify provider and tool-call behavior, including that the configured fallback takes over when T5500 is offline.

## Repository audit findings

- No new provider implementation is needed for these hosts: the repo supports custom OpenAI-compatible providers and they are already declared in the active profile.
- The routing seam is `task.agentModelOverrides`, an agent-name-to-selector record. The Vibe worker resolver reads it in `packages/coding-agent/src/vibe/runtime.ts`; the task-agent resolver is documented in `docs/task-agent-discovery.md`. This is an existing supported feature, so changing the core router would add risk without adding capability for the stated setup.
- The override is keyed by agent name. It routes generic `task` agent spawns; it does not force every named agent (such as `reviewer`, `scout`, or `sonic`) onto Turbo. The current plan intentionally leaves those routes unchanged. If “Executor” should mean every child agent, configure and validate those names individually after inventorying which ones are used.
- Existing `omp bench --detailed --par N` provides per-model concurrency scaling, but cannot establish fleet aggregate throughput by itself. Fleet-level collection should use simultaneous overlapping intervals and record a shared duration, errors, and both model identities.

## Research notes

- The [Inkling 2 Mini model card](https://huggingface.co/thinkingmachines/Inkling-2-Mini) describes a 26.4B-parameter sparse MoE with 3.4B base active parameters and three middle-layer passes (5.4B effective active parameters/token). It lists a roughly 20 GB mixed NVFP4/MXFP8 checkpoint, recommends 32 GB or more VRAM for non-listed setups, and names vLLM, SGLang, llama.cpp/Unsloth quantized GGUF, and other serving paths. This is a hardware and engine sizing guide, not a performance guarantee for the Fedora host.
- The [Thinking Machines release note](https://thinkingmachines.ai/news/inkling-2-mini/) describes strengths and limitations. It reports weaker performance on multi-constraint instruction following and some reasoning tasks, so executor success must include a fixed coding/tool-use quality set, not throughput alone.
- [OMP's benchmark command](../cli-reference.md) has chat, prefill, generation and cache profiles. `--detailed --par N` compares one-worker and parallel phases. For this fleet, save raw JSON, commit hashes, server/model identities, quantization, context, concurrency, temperatures, and the exact prompt workload alongside summarized rates.
- Google's [Antigravity CLI reference](https://antigravity.google/docs/cli/reference/) supports per-session `--model` and `--agent`; the [settings guide](https://antigravity.google/docs/cli/using) documents its local settings file. That supports the conceptual comparison to `agy`, but it does not mean OMP should shell out to `agy`: OMP has native OpenAI-compatible endpoints and explicit task-agent routing already.

## Roadmap and gates

### Phase 1 — Confirm endpoint identity and contract

1. From the machine that can reach each host, read health endpoints and `/v1/models`; record exact backing model, server version, context, quantization, and host identity without logging credentials. Model identities were confirmed earlier; T5500 reachability is currently failing and health/readiness semantics remain to be checked.
2. Send one small chat request to Fedora `Pro` and T5500 `Turbo`; verify streaming, stop reasons, usage, tool calls, and cancellation behavior in OMP.
3. Confirm routing in an OMP task spawn (generic `task`) and verify fast/sonic work retains its current model.

**Gate:** both hosts return the intended identities and OMP can complete a tool-using executor task. When T5500 is offline, OMP must exercise the local Fedora fallback successfully. Rollback is `omp config reset task.agentModelOverrides` and `omp config reset retry.fallbackChains` (or restore the prior empty records); default route remains `fedora-proxy/Pro`.

### Phase 2 — Establish throughput and quality baselines

1. Check host pressure, free space, RAM/VRAM, active inference requests, and T5500 power state before any benchmark. The latest snapshot has 11 GiB free in `/tmp`, but CPU PSI is about 30% and swap is 15/23 GiB used; wait for CPU pressure to clear the 20% host build gate before compilation or a heavy benchmark.
2. Run OMP generation profile against each route for single-request speed and `--detailed --par 2`, then 4 and higher only if both servers stay healthy. Capture JSON and repeat after warmup. The T5500's server metadata reports 321.1 aggregate tok/s at 8 clients, which is a useful comparison point but not yet an independent OMP benchmark.
3. Run both hosts concurrently and calculate aggregate decode throughput as total generated output tokens / shared wall-clock duration. Report p50/p95 TTFT, per-request decode, errors, queue time, and output quality next to aggregate throughput.
4. Use a small fixed set of coding tasks to score patch correctness, tool-call validity, retries, and review corrections for Inkling and Turbo.

**Gate:** repeatable 500+ aggregate tok/s without quality or error-rate regression that makes the workflow unusable. If the quality gate fails, use Turbo for bounded/simple executor jobs and retain a higher-quality fallback for difficult assignments.

### Phase 3 — Availability and always-on fallback

1. Observe endpoint uptime, cold-start time, stream failure rate, and recovery with both hosts online.
2. Evaluate the always-on MiniPC route and Amortyx-router separately with the same health and workload probes. Keep it a candidate until measured service availability and request compatibility are documented.
3. Add explicit fallback routing only after the intended ordering is known and tested; do not silently route local work to a paid/cloud provider.

**Gate:** a measured fallback can take over when Fedora or T5500 is unavailable and reliably returns to the preferred route after recovery.

### Phase 4 — On-demand T5500

1. Identify the exact NIC/MAC, network path, boot method, secure power-off method, and host service manager. Verify Wake-on-LAN manually and confirm the inference service is actually ready before OMP dispatches work.
2. Prototype an explicit scheduler with bounded boot/readiness timeout, one wake per batch, idle shutdown delay, active-request drain, cancellation, and a manual override. Never shut the host down while requests are active.
3. Run failure drills: WOL packet loss, delayed boot, server not ready, request timeout, and abrupt host loss. Verify fallback and recovery.
4. Enable on-demand operation only after logs show correct request drain and no lost work across repeated cycles.

**Gate:** measured energy savings justify cold-start latency and operational complexity; manual always-on control remains available.

## Open questions / unresolved evidence

- Does an OMP task-agent request load and use Turbo successfully, including tool calls and recovery from an unavailable endpoint?
- What inference server version and exact T5500 Turbo engine build produced the server-reported 321.1 tok/s figure?
- Are both hosts routable from all OMP launch contexts (including remote sessions and services), or do endpoint aliases resolve only from this machine's LAN?
- What T5500 boot/shutdown interface is safe and authorized, and does its network adapter preserve WOL after shutdown?
- Which Amortyx-router endpoint is intended, and what uptime/latency/errors have already been observed?
- What benchmark disk location has enough space and is local rather than NAS-backed?

## Rollback and ownership

Routing ownership is the active OMP profile under `/home/mkinney/.omp/profiles/glm/agent`. Resetting the `task.agentModelOverrides` record removes the new override; setting it back to `{}` reproduces the previously observed value. The default role was not changed. No inference service, host power state, WOL configuration, Amortyx service, or Git history was modified by this plan.

## Evidence collected

- Local profile readbacks: `omp config get modelRoles --json`, `omp config get task.agentModelOverrides --json`.
- Local provider declarations: `/home/mkinney/.omp/profiles/glm/agent/models.yml` (provider names, base URLs, API family and aliases only; credentials not copied).
- Host pressure snapshots: `free -h`, `df -h /tmp`, `uptime`, `/proc/pressure/cpu` on 2026-11-29 and 2026-11-30 18:42 local.
- Repo state: clean `main...origin/main` before this document was added.
- External sources: official Thinking Machines model card and release note; official Antigravity CLI docs; this repository's benchmark and routing docs.

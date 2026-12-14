# RoboOMP Python coverage baseline — 2026-12-14

## Run

- Source tree: working tree after commit `5e45c6eec6`, including the logging reset fix and
  contract tests listed below.
- Python: CPython 3.11.14; Coverage.py 7.18.0; pytest 9.2.0.
- Tests: 759 passed, 4 skipped, in 104.03 seconds; no test failures or warning summary.
- Scope: `python/robomp/src/robomp`, branch coverage enabled. The `dev` extra was installed with
  the in-repository `sdk/python/omp-rpc` package as editable because `omp-rpc` is not published on
  PyPI and cannot be resolved from a standalone `uv run` project.
- The complete raw JSON report was emitted to `/var/tmp/robomp-coverage-2026-12-14.json` for this
  audit run. The versioned per-module summary below retains the package results without committing
  a large generated line map.

Commands, from `python/robomp`:

```sh
uv pip install --python .venv/bin/python -e '../../sdk/python/omp-rpc[dev]' -e '.[dev]'
COVERAGE_FILE=/var/tmp/robomp-coverage-20261214-final.data \
  .venv/bin/python -m coverage run --branch --source=robomp -m pytest -x -rs tests
COVERAGE_FILE=/var/tmp/robomp-coverage-20261214-final.data \
  .venv/bin/python -m coverage json --pretty-print \
  -o /var/tmp/robomp-coverage-2026-12-14-final.json
```

## Overall result

| Statements | Covered statements | Branches | Covered branches | Combined coverage |
|---:|---:|---:|---:|---:|
| 7,510 | 6,189 (82.4%) | 2,222 | 1,586 (71.4%) | 79.9% |

One empty module was omitted by Coverage.py. The generated JSON retains 30 non-empty module
records. No source file or module was excluded from measurement; 136 individual lines are excluded
by existing source pragmas.

## Per-module result

| Module | Statements | Branches |
|---|---:|---:|
| `__init__.py` | 100.0% | n/a |
| `__main__.py` | 0.0% | 0 / 2 |
| `autoclose.py` | 89.0% | 15 / 16 |
| `cancellation.py` | 100.0% | 4 / 4 |
| `cli.py` | 45.1% statement | 3 / 26 |
| `config.py` | 85.3% | 60 / 74 |
| `dashboard.py` | 85.0% | 9 / 16 |
| `db.py` | 97.2% | 74 / 80 |
| `git_ops.py` | 83.5% | 118 / 176 |
| `github_backend.py` | 100.0% | n/a |
| `github_client.py` | 86.4% | 87 / 92 |
| `github_events.py` | 92.4% | 118 / 144 |
| `host_tools.py` | 76.2% | 300 / 404 |
| `issue_index.py` | 75.6% | 39 / 56 |
| `logging_config.py` | 92.0% statement | 24 / 30 |
| `manual_triage.py` | 92.2% | 12 / 16 |
| `natives_cache.py` | 83.9% | 66 / 96 |
| `persona.py` | 92.7% | 33 / 42 |
| `pragmas.py` | 98.6% | 33 / 34 |
| `proxy/__init__.py` | 100.0% | n/a |
| `proxy/__main__.py` | 0.0% | 0 / 6 |
| `proxy/server.py` | 81.3% | 73 / 102 |
| `proxy_client.py` | 81.9% | 63 / 72 |
| `proxy_hmac.py` | 93.8% | 6 / 6 |
| `queue.py` | 76.2% | 63 / 88 |
| `sandbox.py` | 90.9% | 167 / 190 |
| `server.py` | 86.4% | 87 / 126 |
| `slot_pool.py` | 100.0% | 10 / 10 |
| `tasks.py` | 67.3% | 107 / 172 |
| `worker.py` | 76.1% | 84 / 142 |

The `cli.py` help, invalid triage reference, cleanup of an unknown issue, and rejection of an
unknown replay delivery are now covered through CLI invocations. Logging tests cover structured
event fields, dashboard poll suppression, normal access logging, and filter cleanup. A regression
test reproduced that `reset_logging_for_tests()` left the dashboard polling filter attached to
`uvicorn.access`; the implementation now removes that filter. `__main__.py` and
`proxy/__main__.py` remain unmeasured by in-process tests and need a subprocess contract review.

## Skipped cases and next steps

- Three permission E2E tests require `ROBOMP_PERMISSION_E2E=1`.
- `test_worker_smoke` requires `ROBOMP_INTEGRATION=1`; without it the suite uses the mock transport
  path and is not real-provider E2E evidence.
- Q2.3.5 continues reviewing CLI/logging entry contracts and subprocess instrumentation. Q2.3.6 reviews
  `tasks.py`, `worker.py`, `host_tools.py`, and `queue.py` gaps and adds only behavior-defending
  cases. Q3 E2E tasks remain separate; coverage does not replace them.
- The 99% target is not met. The measured baseline is 82.4% statement and 71.4% branch coverage;
  thresholds must be staged only after contracts, intentional unreachable code, and subprocess
  measurement are reviewed.

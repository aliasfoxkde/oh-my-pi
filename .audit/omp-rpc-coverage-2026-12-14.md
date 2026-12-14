# omp-rpc Python coverage baseline — 2026-12-14

## Run

- Source commit under test: `5e45c6eec6`; the package lockfile was refreshed to include the SDK's
  dev extra before the run and is included with this report.
- Python: CPython 3.11.14.
- Coverage.py: 7.18.0, selected by the package's `dev` extra.
- Pytest: 9.2.0; pytest-asyncio 1.5.0.
- Tests: 113 passed in 6.95 seconds; no warnings or skips.
- Scope: all runtime modules in `src/omp_rpc`, including generated `_wire.py`; branch coverage
  enabled. Four lines are excluded by the existing module configuration; there are no excluded
  modules.
- The complete raw JSON report was emitted to `/var/tmp/omp-rpc-coverage-2026-12-14.json` for this
  audit run. The versioned per-module summary below retains the package results without committing
  a large generated line map.

Command, from `sdk/python/omp-rpc`:

```sh
COVERAGE_FILE=/var/tmp/omp-rpc-coverage-20261214.data \
  uv run --python 3.11 --extra dev \
  python -m coverage run --branch --source=omp_rpc -m pytest -x tests
COVERAGE_FILE=/var/tmp/omp-rpc-coverage-20261214.data \
  uv run --python 3.11 --extra dev \
  python -m coverage json --pretty-print -o /var/tmp/omp-rpc-coverage-2026-12-14.json
```

## Results

| Module | Statements | Branches | Combined |
|---|---:|---:|---:|
| `__init__.py` | 100.0% | n/a | 100.0% |
| `_extension_ui.py` | 100.0% | n/a | 100.0% |
| `_wire.py` | 85.8% | 42.7% | 84.4% |
| `_wire_runtime.py` | 93.6% | 78.1% | 90.1% |
| `client.py` | 83.6% | 69.0% | 79.7% |
| `host_tools.py` | 91.8% | 50.0% | 87.3% |
| `host_uris.py` | 96.6% | 75.0% | 92.0% |
| `protocol.py` | 75.7% | 68.8% | 73.6% |
| **Total** | **85.6%** | **65.8%** | **83.0%** |

The run covered 3,395 of 3,966 statements and 395 of 600 branches. These numbers establish a
reproducible baseline; they do not justify a package-wide threshold near the requested 99% yet.
The next review should map uncovered branches in `client.py`, `protocol.py`, and generated
`_wire.py` to consumer-visible error, parsing, and state-transition contracts before adding tests or
excluding generated code.

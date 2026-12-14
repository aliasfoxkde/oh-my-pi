"""Observable logging behavior and test-state cleanup."""

from __future__ import annotations

import io
import json
import logging
from pathlib import Path

from robomp.logging_config import configure_logging, reset_logging_for_tests


def test_configure_logging_writes_structured_events_and_mutes_poll_reads(
    tmp_path: Path, isolated_logging: None
) -> None:
    log_dir = tmp_path / "logs"
    configure_logging(log_dir)

    logging.getLogger("robomp.worker").info("task completed", extra={"task_state": "done"})
    access = logging.getLogger("uvicorn.access")
    access.info('%s - "%s %s HTTP/%s" %d', "127.0.0.1", "GET", "/api/status?refresh=1", "1.1", 200)
    access.info('%s - "%s %s HTTP/%s" %d', "127.0.0.1", "GET", "/api/events", "1.1", 200)
    access.info('%s - "%s %s HTTP/%s" %d', "127.0.0.1", "POST", "/healthz", "1.1", 200)
    for handler in logging.getLogger().handlers:
        handler.flush()

    rows = [json.loads(line) for line in (log_dir / "robomp.log.jsonl").read_text().splitlines()]
    event = next(row for row in rows if row["msg"] == "task completed")
    messages = [row["msg"] for row in rows]

    assert event["task_state"] == "done"
    assert not any("/api/status" in message for message in messages)
    assert any("GET /api/events" in message for message in messages)
    assert any("POST /healthz" in message for message in messages)


def test_reset_logging_removes_poll_filter_from_access_logger(tmp_path: Path, isolated_logging: None) -> None:
    configure_logging(tmp_path / "logs")
    reset_logging_for_tests()

    access = logging.getLogger("uvicorn.access")
    stream = io.StringIO()
    handler = logging.StreamHandler(stream)
    access.addHandler(handler)
    try:
        access.info('%s - "%s %s HTTP/%s" %d', "127.0.0.1", "GET", "/healthz", "1.1", 200)
    finally:
        access.removeHandler(handler)
        handler.close()

    assert "/healthz" in stream.getvalue()

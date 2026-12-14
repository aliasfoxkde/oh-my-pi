"""Observable contracts for the RoboOMP command surface."""

from __future__ import annotations

from pathlib import Path

from click.testing import CliRunner

from robomp.cli import main


def test_help_exposes_operational_commands(isolated_logging: None) -> None:
    result = CliRunner().invoke(main, ["--help"])

    assert result.exit_code == 0
    assert all(command in result.output for command in ("serve", "triage", "replay", "status", "cleanup"))


def test_triage_rejects_invalid_issue_ref_before_queueing(env: dict[str, str], isolated_logging: None) -> None:
    result = CliRunner().invoke(main, ["triage", "invalid-ref"])

    assert result.exit_code == 2
    assert "expected owner/repo#NN" in result.output


def test_cleanup_unknown_issue_preserves_workspace_contents(env: dict[str, str], isolated_logging: None) -> None:
    candidate = Path(env["ROBOMP_WORKSPACE_ROOT"]) / "octo__widget__42" / "repo"
    candidate.mkdir(parents=True)
    marker = candidate / "worktree-state"
    marker.write_text("preserve", encoding="utf-8")

    result = CliRunner().invoke(main, ["cleanup", "octo/widget#42"])

    assert result.exit_code == 2
    assert "unknown issue" in result.output
    assert marker.read_text(encoding="utf-8") == "preserve"


def test_replay_unknown_delivery_is_rejected(env: dict[str, str], isolated_logging: None) -> None:
    result = CliRunner().invoke(main, ["replay", "missing-delivery"])

    assert result.exit_code == 2
    assert "unknown delivery" in result.output

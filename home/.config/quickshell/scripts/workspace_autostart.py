#!/usr/bin/env python3
"""Launch configured per-workspace startup applications via hyprctl."""

import json
import os
import shutil
import subprocess
import time
from pathlib import Path


def settings_path():
    state_home = os.environ.get("XDG_STATE_HOME") or str(Path.home() / ".local" / "state")
    return Path(state_home) / "quickshell" / "settings.json"


def lua_quote(value: str) -> str:
    """Return a double-quoted Lua string literal."""
    return json.dumps(value, ensure_ascii=False)


def wait_for_hyprland(timeout: float = 5.0) -> bool:
    """Wait until Hyprland IPC is accepting commands."""
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            res = subprocess.run(
                ["hyprctl", "monitors"],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=2,
            )
            if res.returncode == 0:
                return True
        except (OSError, subprocess.TimeoutExpired):
            pass
        time.sleep(0.25)
    return False


def main():
    if not shutil.which("hyprctl"):
        return

    path = settings_path()
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return

    entries = data.get("workspaceStartupApps")
    if not isinstance(entries, list) or not entries:
        return

    if not wait_for_hyprland():
        return

    for entry in entries:
        if not isinstance(entry, dict):
            continue
        workspace = entry.get("workspace")
        command = (entry.get("command") or "").strip()
        if not isinstance(workspace, int) or not (1 <= workspace <= 20) or not command:
            continue
        try:
            subprocess.run(
                [
                    "hyprctl",
                    "dispatch",
                    f'hl.dsp.exec_cmd({lua_quote(command)}, {{ workspace = "{workspace} silent" }})',
                ],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=5,
            )
        except (OSError, subprocess.TimeoutExpired):
            pass


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Fetch Gemini Models quota usage via `agy usage --json`."""

import json
import shutil
import subprocess
from datetime import datetime, timezone
from pathlib import Path


def find_agy() -> str:
    found = shutil.which("agy")
    if found:
        return found
    fallback = Path.home() / ".local" / "bin" / "agy"
    return str(fallback) if fallback.is_file() else ""


def format_reset_in(reset_time: str) -> str:
    text = (reset_time or "").strip()
    if not text or text.startswith("1970-01-01") or text.startswith("1969-12-31"):
        return ""
    if text.endswith("Z"):
        text = text[:-1] + "+00:00"
    try:
        target = datetime.fromisoformat(text)
    except ValueError:
        return ""
    now = datetime.now(timezone.utc)
    seconds = int((target - now).total_seconds())
    if seconds <= 0:
        return "now"
    if seconds < 60:
        return "<1m"
    minutes = seconds // 60
    days, rem_mins = divmod(minutes, 1440)
    hours, mins = divmod(rem_mins, 60)
    if days > 0:
        return f"{days}d {hours}h"
    if hours > 0:
        return f"{hours}h {mins}m"
    return f"{mins}m"


def parse_bucket(bucket: dict) -> dict:
    try:
        rem = float(bucket.get("remaining_fraction", 1.0))
    except (TypeError, ValueError):
        rem = 1.0
    rem = max(0.0, min(1.0, rem))
    reset_time = str(bucket.get("reset_time") or "")
    return {
        "remaining": rem,
        "percent": round(rem * 100),
        "resetTime": reset_time,
        "resetIn": format_reset_in(reset_time),
    }


def main() -> None:
    agy_bin = find_agy()
    if not agy_bin:
        print(json.dumps({"available": False, "ok": False, "error": "agy not installed"}))
        return

    try:
        res = subprocess.run(
            [agy_bin, "usage", "--json"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=20,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        print(json.dumps({"available": True, "ok": False, "error": str(exc)}))
        return

    if res.returncode != 0:
        err = (res.stderr or res.stdout or "").strip().splitlines()
        print(json.dumps({"available": True, "ok": False, "error": err[-1] if err else "agy usage failed"}))
        return

    try:
        payload = json.loads(res.stdout)
        groups = payload.get("command", {}).get("data", {}).get("groups", [])
    except (json.JSONDecodeError, AttributeError):
        print(json.dumps({"available": True, "ok": False, "error": "Invalid JSON from agy usage"}))
        return

    gemini = next((g for g in groups if g.get("name") == "Gemini Models"), None)
    if not gemini:
        print(json.dumps({"available": True, "ok": False, "error": "Gemini Models group not found"}))
        return

    buckets = gemini.get("buckets", [])
    five_hour = next((b for b in buckets if b.get("window") == "5h" or b.get("id") == "gemini-5h"), {})
    weekly = next((b for b in buckets if b.get("window") == "weekly" or b.get("id") == "gemini-weekly"), {})

    print(json.dumps({
        "available": True,
        "ok": True,
        "error": "",
        "fiveHour": parse_bucket(five_hour),
        "weekly": parse_bucket(weekly),
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()

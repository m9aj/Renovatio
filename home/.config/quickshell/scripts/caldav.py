#!/usr/bin/env python3
"""Manage CalDAV (vdirsyncer + khal + GNOME Keyring) configuration and syncing."""

import configparser
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

KEYRING_SERVICE = "radicale"
TIMER_UNIT = "vdirsyncer.timer"
REQUIRED_TOOLS = ("khal", "vdirsyncer", "secret-tool")


def config_home() -> Path:
    return Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")


def data_home() -> Path:
    return Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share")


def vdirsyncer_config_path() -> Path:
    return config_home() / "vdirsyncer" / "config"


def khal_config_path() -> Path:
    return config_home() / "khal" / "config"


def systemd_user_dir() -> Path:
    return config_home() / "systemd" / "user"


def calendars_dir() -> Path:
    return data_home() / "calendars" / "radicale"


def status_dir() -> Path:
    return data_home() / "vdirsyncer" / "status"


def parse_vdirsyncer_remote(path: Path) -> tuple[str, str]:
    if not path.is_file():
        return "", ""
    parser = configparser.ConfigParser()
    try:
        parser.read(path, encoding="utf-8")
    except configparser.Error:
        return "", ""
    section = "storage radicale_remote"
    if not parser.has_section(section):
        return "", ""
    url = parser.get(section, "url", fallback="").strip().strip('"').strip("'")
    username = parser.get(section, "username", fallback="").strip().strip('"').strip("'")
    return url, username


def keyring_has_password(username: str) -> bool:
    if not username or not shutil.which("secret-tool"):
        return False
    try:
        res = subprocess.run(
            ["secret-tool", "lookup", "service", KEYRING_SERVICE, "user", username],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
        )
        return res.returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def timer_is_active() -> bool:
    if not shutil.which("systemctl"):
        return False
    try:
        res = subprocess.run(
            ["systemctl", "--user", "is-active", TIMER_UNIT],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
        )
        return res.returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def get_status(error: str = "") -> dict:
    missing = [tool for tool in REQUIRED_TOOLS if not shutil.which(tool)]
    vdir_cfg = vdirsyncer_config_path()
    khal_cfg = khal_config_path()
    url, username = parse_vdirsyncer_remote(vdir_cfg)
    has_pw = keyring_has_password(username)
    configured = bool(vdir_cfg.is_file() and khal_cfg.is_file() and url and username)
    return {
        "available": len(missing) == 0,
        "missing": missing,
        "configured": configured,
        "url": url,
        "username": username,
        "hasPassword": has_pw,
        "timerActive": timer_is_active(),
        "error": error,
    }


def last_error_line(res: subprocess.CompletedProcess, fallback: str) -> str:
    text = (res.stderr or res.stdout or "").strip()
    if not text:
        return fallback
    return text.splitlines()[-1].strip()


def cmd_configure(url: str, username: str) -> dict:
    status = get_status()
    if not status["available"]:
        return {"ok": False, "error": f"Missing packages: {', '.join(status['missing'])}", "status": status}

    url = url.strip()
    username = username.strip()
    if not (url.startswith("http://") or url.startswith("https://")):
        return {"ok": False, "error": "URL must start with http:// or https://", "status": status}
    if not username:
        return {"ok": False, "error": "Username is required", "status": status}

    password = os.environ.get("CALDAV_PASSWORD", "")
    if password:
        try:
            res = subprocess.run(
                [
                    "secret-tool", "store",
                    f"--label=CalDAV ({username})",
                    "service", KEYRING_SERVICE,
                    "user", username,
                ],
                input=password,
                text=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.PIPE,
                timeout=10,
            )
            if res.returncode != 0:
                return {
                    "ok": False,
                    "error": last_error_line(res, "Could not store password in keyring"),
                    "status": get_status(),
                }
        except (OSError, subprocess.TimeoutExpired) as exc:
            return {"ok": False, "error": str(exc), "status": get_status()}
    elif not keyring_has_password(username):
        return {"ok": False, "error": "Password is required", "status": status}

    calendars_dir().mkdir(parents=True, exist_ok=True)
    status_dir().mkdir(parents=True, exist_ok=True)
    vdirsyncer_config_path().parent.mkdir(parents=True, exist_ok=True)
    khal_config_path().parent.mkdir(parents=True, exist_ok=True)
    systemd_user_dir().mkdir(parents=True, exist_ok=True)

    vdirsyncer_config_path().write_text(
        f"""[general]
status_path = "~/.local/share/vdirsyncer/status/"

[pair radicale_calendar]
a = "radicale_local"
b = "radicale_remote"
collections = ["from a", "from b"]
metadata = ["color", "displayname"]
conflict_resolution = "b wins"

[storage radicale_local]
type = "filesystem"
path = "~/.local/share/calendars/radicale/"
fileext = ".ics"

[storage radicale_remote]
type = "caldav"
url = {json.dumps(url)}
username = {json.dumps(username)}
password.fetch = ["command", "secret-tool", "lookup", "service", "radicale", "user", {json.dumps(username)}]
""",
        encoding="utf-8",
    )

    khal_config_path().write_text(
        """[calendars]

[[radicale]]
path = ~/.local/share/calendars/radicale/*
type = discover

[locale]
timeformat = %H:%M
dateformat = %Y-%m-%d
longdateformat = %Y-%m-%d
datetimeformat = %Y-%m-%d %H:%M
longdatetimeformat = %Y-%m-%d %H:%M
firstweekday = 6
""",
        encoding="utf-8",
    )

    (systemd_user_dir() / "vdirsyncer.service").write_text(
        """[Unit]
Description=Sync CalDAV calendars via vdirsyncer
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/bin/vdirsyncer sync
""",
        encoding="utf-8",
    )

    (systemd_user_dir() / TIMER_UNIT).write_text(
        """[Unit]
Description=Periodic CalDAV sync

[Timer]
OnBootSec=2min
OnUnitActiveSec=10min
Persistent=true

[Install]
WantedBy=timers.target
""",
        encoding="utf-8",
    )

    try:
        disc = subprocess.run(
            ["vdirsyncer", "discover"],
            input="y\n" * 20,
            text=True,
            capture_output=True,
            timeout=30,
        )
        if disc.returncode != 0:
            err = last_error_line(disc, "vdirsyncer discover failed")
            return {"ok": False, "error": err, "status": get_status(err)}

        sync = subprocess.run(
            ["vdirsyncer", "sync"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=30,
        )
        if sync.returncode != 0:
            err = last_error_line(sync, "vdirsyncer sync failed")
            return {"ok": False, "error": err, "status": get_status(err)}
    except (OSError, subprocess.TimeoutExpired) as exc:
        err = str(exc)
        return {"ok": False, "error": err, "status": get_status(err)}

    if shutil.which("systemctl"):
        subprocess.run(["systemctl", "--user", "daemon-reload"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
        subprocess.run(["systemctl", "--user", "enable", "--now", TIMER_UNIT], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)

    return {"ok": True, "error": "", "status": get_status()}


def cmd_sync() -> dict:
    status = get_status()
    if not status["available"]:
        return {"ok": False, "error": f"Missing packages: {', '.join(status['missing'])}", "status": status}
    if not status["configured"]:
        return {"ok": False, "error": "CalDAV is not configured", "status": status}
    try:
        res = subprocess.run(
            ["vdirsyncer", "sync"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=30,
        )
        if res.returncode != 0:
            err = last_error_line(res, "Sync failed")
            return {"ok": False, "error": err, "status": get_status(err)}
    except (OSError, subprocess.TimeoutExpired) as exc:
        err = str(exc)
        return {"ok": False, "error": err, "status": get_status(err)}
    return {"ok": True, "error": "", "status": get_status()}


def cmd_remove() -> dict:
    _, username = parse_vdirsyncer_remote(vdirsyncer_config_path())
    if shutil.which("systemctl"):
        subprocess.run(["systemctl", "--user", "disable", "--now", TIMER_UNIT], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
    if username and shutil.which("secret-tool"):
        subprocess.run(["secret-tool", "clear", "service", KEYRING_SERVICE, "user", username], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5)

    for file_path in (
        vdirsyncer_config_path(),
        khal_config_path(),
        systemd_user_dir() / "vdirsyncer.service",
        systemd_user_dir() / TIMER_UNIT,
    ):
        try:
            file_path.unlink(missing_ok=True)
        except OSError:
            pass

    for dir_path in (calendars_dir(), status_dir()):
        try:
            if dir_path.exists():
                shutil.rmtree(dir_path)
        except OSError:
            pass

    if shutil.which("systemctl"):
        subprocess.run(["systemctl", "--user", "daemon-reload"], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)

    return {"ok": True, "error": "", "status": get_status()}


def main() -> None:
    action = sys.argv[1] if len(sys.argv) > 1 else "status"
    if action == "status":
        print(json.dumps(get_status(), ensure_ascii=False))
    elif action == "configure":
        url = sys.argv[2] if len(sys.argv) > 2 else ""
        username = sys.argv[3] if len(sys.argv) > 3 else ""
        print(json.dumps(cmd_configure(url, username), ensure_ascii=False))
    elif action == "sync":
        print(json.dumps(cmd_sync(), ensure_ascii=False))
    elif action == "remove":
        print(json.dumps(cmd_remove(), ensure_ascii=False))
    else:
        print(json.dumps({"ok": False, "error": f"Unknown action: {action}", "status": get_status()}))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Two-way Tududi task sync helper with GNOME Keyring token storage."""

import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path

KEYRING_SERVICE = "tududi"
KEYRING_USER = "default"

STATUS_TO_STATE = {
    0: "todo",
    1: "doing",
    2: "done",
    4: "todo",
    6: "todo",
    "not_started": "todo",
    "in_progress": "doing",
    "done": "done",
    "waiting": "todo",
    "planned": "todo",
}

SKIP_STATUSES = {3, 5, "archived", "cancelled"}

STATE_TO_STATUS = {
    "todo": 0,
    "doing": 1,
    "done": 2,
}


def state_home() -> Path:
    return Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state")


def config_path() -> Path:
    return state_home() / "quickshell" / "tududi.json"


def load_url() -> str:
    path = config_path()
    if not path.is_file():
        return ""
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return str(data.get("url") or "").strip().rstrip("/")
    except (OSError, json.JSONDecodeError):
        return ""


def save_url(url: str) -> None:
    path = config_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"url": url.strip().rstrip("/")}, indent=2), encoding="utf-8")


def keyring_lookup() -> str:
    if not shutil.which("secret-tool"):
        return ""
    try:
        res = subprocess.run(
            ["secret-tool", "lookup", "service", KEYRING_SERVICE, "user", KEYRING_USER],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=5,
        )
        return res.stdout.strip() if res.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def keyring_store(token: str) -> tuple[bool, str]:
    if not shutil.which("secret-tool"):
        return False, "secret-tool (libsecret) is not installed"
    try:
        res = subprocess.run(
            [
                "secret-tool", "store",
                "--label=Tududi API",
                "service", KEYRING_SERVICE,
                "user", KEYRING_USER,
            ],
            input=token,
            text=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            timeout=10,
        )
        if res.returncode != 0:
            err = (res.stderr or "").strip().splitlines()
            return False, (err[-1] if err else "Could not store API key in keyring")
        return True, ""
    except (OSError, subprocess.TimeoutExpired) as exc:
        return False, str(exc)


def keyring_clear() -> None:
    if not shutil.which("secret-tool"):
        return
    try:
        subprocess.run(
            ["secret-tool", "clear", "service", KEYRING_SERVICE, "user", KEYRING_USER],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
        )
    except (OSError, subprocess.TimeoutExpired):
        pass


def parse_ms(value) -> int:
    if not value:
        return 0
    if isinstance(value, (int, float)):
        return int(value)
    text = str(value).strip()
    if text.endswith("Z"):
        text = text[:-1] + "+00:00"
    try:
        return int(datetime.fromisoformat(text).timestamp() * 1000)
    except ValueError:
        return 0


def map_task(raw: dict, index: int = 0) -> dict | None:
    if not isinstance(raw, dict):
        return None
    status = raw.get("status", 0)
    if status in SKIP_STATUSES:
        return None
    recurrence = str(raw.get("recurrence_type") or "").strip().lower()
    if recurrence not in ("", "none") and not raw.get("recurring_parent_uid"):
        return None
    uid = str(raw.get("uid") or raw.get("id") or "").strip()
    if not uid:
        return None
    state = STATUS_TO_STATE.get(status, "todo")
    due_raw = str(raw.get("due_date") or "").strip()
    due = due_raw[:10] if len(due_raw) >= 10 else ""
    created = parse_ms(raw.get("created_at"))
    finished = parse_ms(raw.get("completed_at")) if state == "done" else 0
    if state == "done" and finished == 0:
        finished = parse_ms(raw.get("updated_at")) or created
    return {
        "key": f"tududi-{uid}",
        "tududiUid": uid,
        "text": str(raw.get("name") or "").strip(),
        "body": str(raw.get("note") or ""),
        "state": state,
        "due": due,
        "rank": index,
        "created": created,
        "finished": finished,
    }


def api_request(base_url: str, token: str, method: str, endpoint: str, body: dict | None = None):
    url = f"{base_url.rstrip('/')}/api/v1{endpoint}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(
        url,
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
            "Accept": "application/json",
            "User-Agent": "renovatio-tududi/1.0",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            raw = resp.read().decode("utf-8")
            return json.loads(raw) if raw.strip() else {}
    except urllib.error.HTTPError as err:
        detail = ""
        try:
            body_text = err.read().decode("utf-8", errors="ignore")
            parsed = json.loads(body_text)
            detail = parsed.get("error") or parsed.get("message") or ""
        except Exception:
            pass
        raise RuntimeError(detail or f"HTTP {err.code} {err.reason}") from err
    except urllib.error.URLError as err:
        raise RuntimeError(str(err.reason or err)) from err


def extract_tasks_list(payload) -> list[dict]:
    if isinstance(payload, list):
        items = payload
    elif isinstance(payload, dict):
        items = payload.get("tasks") or payload.get("data") or []
    else:
        items = []
    mapped = []
    for idx, item in enumerate(items):
        task = map_task(item, idx)
        if task is not None:
            mapped.append(task)
    return mapped


def get_status(error: str = "") -> dict:
    available = shutil.which("secret-tool") is not None
    url = load_url()
    has_token = keyring_lookup() != ""
    configured = bool(available and url and has_token)
    return {
        "available": available,
        "configured": configured,
        "url": url,
        "hasToken": has_token,
        "error": error,
    }


def cmd_configure(url: str) -> dict:
    url = url.strip().rstrip("/")
    if not (url.startswith("http://") or url.startswith("https://")):
        return {"ok": False, "error": "URL must start with http:// or https://", "status": get_status()}

    token = os.environ.get("TUDUDI_TOKEN", "").strip()
    if not token:
        token = keyring_lookup()
    if not token:
        return {"ok": False, "error": "API key is required", "status": get_status()}

    try:
        payload = api_request(url, token, "GET", "/tasks")
        tasks = extract_tasks_list(payload)
    except Exception as exc:
        err = str(exc)
        return {"ok": False, "error": err, "status": get_status(err)}

    if os.environ.get("TUDUDI_TOKEN", "").strip():
        ok, err = keyring_store(token)
        if not ok:
            return {"ok": False, "error": err, "status": get_status(err)}

    save_url(url)
    return {"ok": True, "error": "", "status": get_status(), "tasks": tasks}


def cmd_fetch() -> dict:
    url = load_url()
    token = keyring_lookup()
    if not url or not token:
        return {"ok": False, "error": "Tududi is not configured", "status": get_status()}
    try:
        payload = api_request(url, token, "GET", "/tasks")
        tasks = extract_tasks_list(payload)
    except Exception as exc:
        err = str(exc)
        return {"ok": False, "error": err, "status": get_status(err)}
    return {"ok": True, "error": "", "status": get_status(), "tasks": tasks}


def build_tududi_body(payload: dict) -> dict:
    body = {}
    if "text" in payload:
        body["name"] = str(payload["text"] or "").strip()
    if "body" in payload:
        body["note"] = str(payload["body"] or "")
    if "state" in payload:
        body["status"] = STATE_TO_STATUS.get(payload["state"], 0)
    if "due" in payload:
        due = str(payload["due"] or "").strip()
        body["due_date"] = due if due else None
    return body


def cmd_create() -> dict:
    url = load_url()
    token = keyring_lookup()
    if not url or not token:
        return {"ok": False, "error": "Tududi is not configured"}
    try:
        payload = json.loads(os.environ.get("TUDUDI_PAYLOAD", "{}"))
        res = api_request(url, token, "POST", "/task", build_tududi_body(payload))
        raw = res.get("task") if isinstance(res, dict) and "task" in res else res
        task = map_task(raw)
        return {"ok": True, "error": "", "task": task}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def cmd_update(uid: str) -> dict:
    url = load_url()
    token = keyring_lookup()
    if not url or not token:
        return {"ok": False, "error": "Tududi is not configured"}
    if not uid:
        return {"ok": False, "error": "Task UID is required"}
    try:
        payload = json.loads(os.environ.get("TUDUDI_PAYLOAD", "{}"))
        res = api_request(url, token, "PATCH", f"/task/{uid}", build_tududi_body(payload))
        raw = res.get("task") if isinstance(res, dict) and "task" in res else res
        task = map_task(raw)
        return {"ok": True, "error": "", "task": task}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def cmd_delete(uid: str) -> dict:
    url = load_url()
    token = keyring_lookup()
    if not url or not token:
        return {"ok": False, "error": "Tududi is not configured"}
    if not uid:
        return {"ok": False, "error": "Task UID is required"}
    try:
        api_request(url, token, "DELETE", f"/task/{uid}")
        return {"ok": True, "error": ""}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def cmd_remove() -> dict:
    keyring_clear()
    try:
        config_path().unlink(missing_ok=True)
    except OSError:
        pass
    return {"ok": True, "error": "", "status": get_status()}


def main() -> None:
    action = sys.argv[1] if len(sys.argv) > 1 else "status"
    if action == "status":
        print(json.dumps(get_status(), ensure_ascii=False))
    elif action == "configure":
        url = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps(cmd_configure(url), ensure_ascii=False))
    elif action == "fetch":
        print(json.dumps(cmd_fetch(), ensure_ascii=False))
    elif action == "create":
        print(json.dumps(cmd_create(), ensure_ascii=False))
    elif action == "update":
        uid = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps(cmd_update(uid), ensure_ascii=False))
    elif action == "delete":
        uid = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps(cmd_delete(uid), ensure_ascii=False))
    elif action == "remove":
        print(json.dumps(cmd_remove(), ensure_ascii=False))
    else:
        print(json.dumps({"ok": False, "error": f"Unknown action: {action}"}))


if __name__ == "__main__":
    main()

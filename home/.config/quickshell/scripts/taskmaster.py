#!/usr/bin/env python3
"""Two-way TaskMaster task sync helper (URL-only, over Tailscale)."""

import json
import os
import sys
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path

STATUS_TO_STATE = {
    "todo": "todo",
    "in_progress": "doing",
    "done": "done",
}

STATE_TO_STATUS = {
    "todo": "todo",
    "doing": "in_progress",
    "done": "done",
}


def state_home() -> Path:
    return Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state")


def config_path() -> Path:
    return state_home() / "quickshell" / "taskmaster.json"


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
    if raw.get("archived"):
        return None
    uid = str(raw.get("id") or "").strip()
    if not uid:
        return None
    status = str(raw.get("status") or "todo").strip()
    state = STATUS_TO_STATE.get(status, "todo")
    due_raw = str(raw.get("due_date") or "").strip()
    due = due_raw[:10] if len(due_raw) >= 10 else ""
    created = parse_ms(raw.get("created_at"))
    finished = parse_ms(raw.get("completed_at")) if state == "done" else 0
    if state == "done" and finished == 0:
        finished = parse_ms(raw.get("updated_at")) or created
    return {
        "key": f"taskmaster-{uid}",
        "taskmasterId": uid,
        "text": str(raw.get("title") or "").strip(),
        "body": str(raw.get("note") or ""),
        "state": state,
        "due": due,
        "rank": index,
        "created": created,
        "finished": finished,
    }


def api_request(base_url: str, method: str, endpoint: str, body: dict | None = None):
    url = f"{base_url.rstrip('/')}/api{endpoint}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(
        url,
        data=data,
        method=method,
        headers={
            "Content-Type": "application/json",
            "Accept": "application/json",
            "User-Agent": "renovatio-taskmaster/1.0",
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
            detail = parsed.get("detail") or parsed.get("error") or parsed.get("message") or ""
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
    url = load_url()
    return {
        "available": True,
        "configured": bool(url),
        "url": url,
        "error": error,
    }


def cmd_configure(url: str) -> dict:
    url = url.strip().rstrip("/")
    if not (url.startswith("http://") or url.startswith("https://")):
        return {"ok": False, "error": "URL must start with http:// or https://", "status": get_status()}

    try:
        payload = api_request(url, "GET", "/tasks?include_done=true&include_archived=false")
        tasks = extract_tasks_list(payload)
    except Exception as exc:
        err = str(exc)
        return {"ok": False, "error": err, "status": get_status(err)}

    save_url(url)
    return {"ok": True, "error": "", "status": get_status(), "tasks": tasks}


def cmd_fetch() -> dict:
    url = load_url()
    if not url:
        return {"ok": False, "error": "TaskMaster is not configured", "status": get_status()}
    try:
        payload = api_request(url, "GET", "/tasks?include_done=true&include_archived=false")
        tasks = extract_tasks_list(payload)
    except Exception as exc:
        err = str(exc)
        return {"ok": False, "error": err, "status": get_status(err)}
    return {"ok": True, "error": "", "status": get_status(), "tasks": tasks}


def build_taskmaster_body(payload: dict) -> dict:
    body = {}
    if "text" in payload:
        body["title"] = str(payload["text"] or "").strip()
    if "body" in payload:
        body["note"] = str(payload["body"] or "")
    if "state" in payload:
        body["status"] = STATE_TO_STATUS.get(payload["state"], "todo")
    if "due" in payload:
        due = str(payload["due"] or "").strip()
        body["due_date"] = due if due else None
    return body


def cmd_create() -> dict:
    url = load_url()
    if not url:
        return {"ok": False, "error": "TaskMaster is not configured"}
    try:
        payload = json.loads(os.environ.get("TASKMASTER_PAYLOAD", "{}"))
        res = api_request(url, "POST", "/tasks", build_taskmaster_body(payload))
        raw = res.get("task") if isinstance(res, dict) and "task" in res else res
        task = map_task(raw)
        return {"ok": True, "error": "", "task": task}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def cmd_update(uid: str) -> dict:
    url = load_url()
    if not url:
        return {"ok": False, "error": "TaskMaster is not configured"}
    if not uid:
        return {"ok": False, "error": "Task ID is required"}
    try:
        payload = json.loads(os.environ.get("TASKMASTER_PAYLOAD", "{}"))
        res = api_request(url, "PATCH", f"/tasks/{uid}", build_taskmaster_body(payload))
        raw = res.get("task") if isinstance(res, dict) and "task" in res else res
        task = map_task(raw)
        return {"ok": True, "error": "", "task": task}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def cmd_delete(uid: str) -> dict:
    url = load_url()
    if not url:
        return {"ok": False, "error": "TaskMaster is not configured"}
    if not uid:
        return {"ok": False, "error": "Task ID is required"}
    try:
        api_request(url, "DELETE", f"/tasks/{uid}")
        return {"ok": True, "error": ""}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def cmd_remove() -> dict:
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

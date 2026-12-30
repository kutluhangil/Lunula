#!/usr/bin/env bash
# Forward Cursor agent lifecycle hooks to Lunula (v4.2 rich agent state + interactive Allow/Deny).
set -euo pipefail

PAYLOAD="$(cat || true)"
BRIDGE_FILE="$HOME/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"

RESULT="$(
    PAYLOAD="$PAYLOAD" BRIDGE_FILE="$BRIDGE_FILE" python3 - <<'PY'
import json
import os
import re
import urllib.parse
import urllib.request

raw = os.environ.get("PAYLOAD", "").strip()
try:
    data = json.loads(raw) if raw else {}
except Exception:
    data = {}

event = str(data.get("hook_event_name") or data.get("event") or "beforeShellExecution")
conv = re.sub(r"[^A-Za-z0-9._-]", "", str(data.get("conversation_id") or "default"))[:24] or "default"
activity_id = f"cursor-{conv}"
command = str(data.get("command") or data.get("file_path") or data.get("status") or "").strip()
cwd = os.path.basename(str(data.get("cwd") or os.getcwd()).rstrip("/"))


def post_bridge(path, body, timeout=10):
    bf = os.environ.get("BRIDGE_FILE", "")
    if not bf or not os.path.isfile(bf):
        return None
    try:
        with open(bf, "r", encoding="utf-8") as fh:
            info = json.load(fh)
        port, token = int(info.get("port", 0)), str(info.get("token", ""))
        if not (port > 0 and token):
            return None
        req = urllib.request.Request(
            f"http://127.0.0.1:{port}{path}",
            data=json.dumps(body).encode("utf-8"),
            headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception:
        return None


if event == "stop":
    if post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "cursor",
            "agent": "Cursor",
            "phase": "done",
            "project": cwd or None,
            "sourceAppBundleID": "com.todesktop.230313mzl4w4u92",
        },
        timeout=2,
    ):
        raise SystemExit(0)
    print(f"URL:lunula://activity/end?id={urllib.parse.quote(activity_id)}")
elif event == "beforeShellExecution" and command:
    post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "cursor",
            "agent": "Cursor",
            "phase": "awaitingApproval",
            "project": cwd or None,
            "tool": "Shell",
            "command": command[:120],
            "sourceAppBundleID": "com.todesktop.230313mzl4w4u92",
            "duration": 120,
        },
        timeout=2,
    )
    resp = post_bridge(
        "/v1/approval",
        {
            "id": f"{activity_id}-shell-{abs(hash(command)) % 100000}",
            "agent": "Cursor",
            "tool": "Shell",
            "command": command[:120],
            "timeoutSeconds": 60,
        },
        timeout=65,
    )
    if resp and resp.get("decision") in ("allow", "deny"):
        print("JSON:" + json.dumps({"permission": resp["decision"]}))
        raise SystemExit(0)
    params = urllib.parse.urlencode({"id": f"{activity_id}-shell", "agent": "Cursor", "command": command[:100]})
    print(f"URL:lunula://agent/approval?{params}")
else:
    if post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "cursor",
            "agent": "Cursor",
            "phase": "toolUse" if command else "thinking",
            "project": cwd or None,
            "command": command[:100] or None,
            "sourceAppBundleID": "com.todesktop.230313mzl4w4u92",
            "duration": 240,
        },
        timeout=2,
    ):
        raise SystemExit(0)
    params = urllib.parse.urlencode({
        "id": activity_id,
        "title": "Cursor",
        "subtitle": (command or "Working")[:100],
        "symbol": "cursorarrow.rays",
        "accent": "A78BFA",
        "duration": "180",
    })
    print(f"URL:lunula://activity/show?{params}")
PY
)"

if [[ "$RESULT" == JSON:* ]]; then
    printf '%s\n' "${RESULT#JSON:}"
elif [[ "$RESULT" == URL:* ]]; then
    open -g "${RESULT#URL:}" >/dev/null 2>&1 || true
fi

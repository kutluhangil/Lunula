#!/usr/bin/env bash
# Forward Cursor agent lifecycle hooks (beforeShellExecution, stop, afterAgentResponse) to Lunula.
# Supports interactive Allow/Deny on the notch when Lunula's loopback bridge (127.0.0.1) is running.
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
    print(f"URL:lunula://activity/end?id={urllib.parse.quote(activity_id)}")
elif event == "beforeShellExecution" and command:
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
    subtitle = command or "Working"
    if post_bridge(
        "/v1/activity",
        {
            "id": activity_id,
            "title": "Cursor",
            "subtitle": subtitle[:100],
            "symbol": "cursorarrow.rays",
            "accentHex": "7C5CFF",
            "duration": 180,
        },
        timeout=2,
    ):
        raise SystemExit(0)
    params = urllib.parse.urlencode({
        "id": activity_id,
        "title": "Cursor",
        "subtitle": subtitle[:100],
        "symbol": "cursorarrow.rays",
        "accent": "7C5CFF",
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

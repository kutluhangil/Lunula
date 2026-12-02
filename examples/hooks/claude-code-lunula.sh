#!/usr/bin/env bash
# Forward Claude Code hook events to Lunula.
# - On PermissionRequest, if Lunula's loopback bridge (127.0.0.1) is running, waits for the
#   user's real Allow/Deny click in the notch and prints Claude Code's hookSpecificOutput JSON.
# - Otherwise falls back cleanly to the sandbox-safe `lunula://` URL scheme (`open -g`, no focus steal).
set -euo pipefail

PAYLOAD="$(cat || true)"
BRIDGE_FILE="$HOME/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"

RESULT="$(
    PAYLOAD="$PAYLOAD" BRIDGE_FILE="$BRIDGE_FILE" python3 - <<'PY'
import json
import os
import re
import urllib.error
import urllib.parse
import urllib.request

raw = os.environ.get("PAYLOAD", "").strip()
try:
    data = json.loads(raw) if raw else {}
except Exception:
    data = {}

event = str(data.get("hook_event_name") or data.get("event") or "PreToolUse")
session = re.sub(r"[^A-Za-z0-9._-]", "", str(data.get("session_id") or "default"))[:24] or "default"
activity_id = f"claude-{session}"
tool = str(data.get("tool_name") or "").strip()
message = str(data.get("message") or "").strip()
tool_input = data.get("tool_input") or {}
cmd = ""
if isinstance(tool_input, dict):
    cmd = str(tool_input.get("command") or tool_input.get("file_path") or tool_input.get("pattern") or "").strip()
cwd = os.path.basename(str(data.get("cwd") or "").rstrip("/"))


def load_bridge():
    path = os.environ.get("BRIDGE_FILE", "")
    if not path or not os.path.isfile(path):
        return None
    try:
        with open(path, "r", encoding="utf-8") as fh:
            info = json.load(fh)
        port = int(info.get("port", 0))
        token = str(info.get("token", ""))
        if port > 0 and token:
            return port, token
    except Exception:
        return None
    return None


def post_bridge(path, body, timeout=10):
    bridge = load_bridge()
    if not bridge:
        return None
    port, token = bridge
    req = urllib.request.Request(
        f"http://127.0.0.1:{port}{path}",
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception:
        return None


if event == "PermissionRequest":
    summary = cmd or message or (f"Approve {tool}" if tool else "Needs approval")
    resp = post_bridge(
        "/v1/approval",
        {
            "id": f"{activity_id}-perm-{abs(hash(summary)) % 100000}",
            "agent": "Claude Code",
            "tool": tool or None,
            "command": summary[:120],
            "timeoutSeconds": 90,
        },
        timeout=95,
    )
    if resp and resp.get("decision") in ("allow", "deny"):
        out = {
            "hookSpecificOutput": {
                "hookEventName": "PermissionRequest",
                "decision": {"behavior": resp["decision"]},
            }
        }
        print("JSON:" + json.dumps(out))
        raise SystemExit(0)

if event in ("Stop", "SessionEnd"):
    print(f"URL:lunula://activity/end?id={urllib.parse.quote(activity_id)}")
elif event in ("Notification", "PermissionRequest"):
    summary = cmd or message or (f"Approve {tool}" if tool else "Needs input")
    params = urllib.parse.urlencode({
        "id": f"{activity_id}-approval",
        "agent": "Claude Code",
        "command": summary[:100],
    })
    print(f"URL:lunula://agent/approval?{params}")
else:
    subtitle = f"{tool}: {cmd}" if (tool and cmd) else (tool or cwd or "Working")
    if event == "PostToolUse" and tool:
        subtitle = f"{tool} completed"
    if post_bridge(
        "/v1/activity",
        {
            "id": activity_id,
            "title": "Claude Code",
            "subtitle": subtitle[:100],
            "symbol": "sparkles",
            "accentHex": "D97757",
            "duration": 180,
        },
        timeout=2,
    ):
        raise SystemExit(0)
    params = urllib.parse.urlencode({
        "id": activity_id,
        "title": "Claude Code",
        "subtitle": subtitle[:100],
        "symbol": "sparkles",
        "accent": "D97757",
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

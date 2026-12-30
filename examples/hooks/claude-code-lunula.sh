#!/usr/bin/env bash
# Forward Claude Code hook events to Lunula (v4.2 rich agent state + interactive approval bridge).
# - On PermissionRequest, waits for Allow/Deny click right inside the notch via 127.0.0.1 bridge.
# - Emits live provider/phase/tool/project/terminal state to POST /v1/agent/state for animated notch icons.
set -euo pipefail

PAYLOAD="$(cat || true)"
BRIDGE_FILE="$HOME/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"

RESULT="$(
    PAYLOAD="$PAYLOAD" BRIDGE_FILE="$BRIDGE_FILE" TERM_PROGRAM="${TERM_PROGRAM:-}" python3 - <<'PY'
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

TERM_MAP = {
    "Apple_Terminal": "com.apple.Terminal",
    "iTerm.app": "com.googlecode.iterm2",
    "WarpTerminal": "dev.warp.Warp-Stable",
    "ghostty": "com.mitchellh.ghostty",
    "vscode": "com.microsoft.VSCode",
    "cursor": "com.todesktop.230313mzl4w4u92",
}
source_bundle = TERM_MAP.get(os.environ.get("TERM_PROGRAM", ""), None)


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
        headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except Exception:
        return None


if event == "PermissionRequest":
    summary = cmd or message or (f"Approve {tool}" if tool else "Needs approval")
    post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "claude",
            "agent": "Claude Code",
            "phase": "awaitingApproval",
            "project": cwd or None,
            "tool": tool or None,
            "command": summary[:120],
            "sourceAppBundleID": source_bundle,
            "duration": 120,
        },
        timeout=2,
    )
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
    if post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "claude",
            "agent": "Claude Code",
            "phase": "done",
            "project": cwd or None,
            "sourceAppBundleID": source_bundle,
        },
        timeout=2,
    ):
        raise SystemExit(0)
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
    phase = "compacting" if "Compact" in event else ("toolUse" if tool else "thinking")
    if post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "claude",
            "agent": "Claude Code",
            "phase": phase,
            "project": cwd or None,
            "tool": tool or None,
            "command": (cmd or message)[:100] or None,
            "sourceAppBundleID": source_bundle,
            "duration": 240,
        },
        timeout=2,
    ):
        raise SystemExit(0)
    subtitle = f"{tool}: {cmd}" if (tool and cmd) else (tool or cwd or "Working")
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

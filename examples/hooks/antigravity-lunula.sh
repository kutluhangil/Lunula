#!/usr/bin/env bash
# Forward Antigravity CLI (`agy`) hook events & approval requests to Lunula (v4.2 rich agent state).
# Uses Lunula's local 127.0.0.1 loopback bridge when running, falling back to `open -g lunula://`.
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

event = str(data.get("hook_event_name") or data.get("event") or "BeforeTool")
session = re.sub(r"[^A-Za-z0-9._-]", "", str(data.get("session_id") or "default"))[:24] or "default"
activity_id = f"agy-{session}"
tool = str(data.get("tool_name") or data.get("tool") or "").strip()
message = str(data.get("message") or "").strip()
tool_input = data.get("tool_input") or {}
cmd = ""
if isinstance(tool_input, dict):
    cmd = str(tool_input.get("command") or tool_input.get("CommandLine") or tool_input.get("Path") or "").strip()
cwd = os.path.basename(str(data.get("cwd") or os.getcwd()).rstrip("/"))

TERM_MAP = {
    "Apple_Terminal": "com.apple.Terminal",
    "iTerm.app": "com.googlecode.iterm2",
    "WarpTerminal": "dev.warp.Warp-Stable",
    "ghostty": "com.mitchellh.ghostty",
    "vscode": "com.microsoft.VSCode",
}
source_bundle = TERM_MAP.get(os.environ.get("TERM_PROGRAM", ""), "com.google.antigravity")


def post_bridge(path, body, timeout=5):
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


if event in ("PermissionRequest", "ApprovalRequest"):
    summary = cmd or message or (f"Approve {tool}" if tool else "Needs approval")
    post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "antigravity",
            "agent": "Antigravity",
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
            "agent": "Antigravity",
            "tool": tool or None,
            "command": summary[:120],
            "timeoutSeconds": 90,
        },
        timeout=95,
    )
    if resp and resp.get("decision") in ("allow", "deny"):
        print("JSON:" + json.dumps({"decision": resp["decision"]}))
        raise SystemExit(0)

if event in ("SessionEnd", "Stop"):
    if post_bridge(
        "/v1/agent/state",
        {
            "id": activity_id,
            "provider": "antigravity",
            "agent": "Antigravity",
            "phase": "done",
            "project": cwd or None,
            "sourceAppBundleID": source_bundle,
        },
        timeout=2,
    ):
        raise SystemExit(0)
    print(f"URL:lunula://activity/end?id={urllib.parse.quote(activity_id)}")
    raise SystemExit(0)

phase = "toolUse" if tool else "thinking"
if post_bridge(
    "/v1/agent/state",
    {
        "id": activity_id,
        "provider": "antigravity",
        "agent": "Antigravity",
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

subtitle = f"{tool}: {cmd}" if (tool and cmd) else (message or tool or "Working")
params = urllib.parse.urlencode({
    "id": activity_id,
    "title": "Antigravity",
    "subtitle": subtitle[:100],
    "symbol": "sparkles",
    "accent": "F5D27A",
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

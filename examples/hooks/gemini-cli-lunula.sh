#!/usr/bin/env bash
# Forward Gemini CLI hook events to Lunula (v4.2 rich agent state with lunula:// fallback).
set -euo pipefail

PAYLOAD="$(cat || true)"
BRIDGE_FILE="$HOME/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"

URL="$(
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
activity_id = f"gemini-{session}"
tool = str(data.get("tool_name") or data.get("tool") or "").strip()
message = str(data.get("message") or "").strip()
cwd = os.path.basename(str(data.get("cwd") or os.getcwd()).rstrip("/"))

TERM_MAP = {
    "Apple_Terminal": "com.apple.Terminal",
    "iTerm.app": "com.googlecode.iterm2",
    "WarpTerminal": "dev.warp.Warp-Stable",
    "ghostty": "com.mitchellh.ghostty",
    "vscode": "com.microsoft.VSCode",
}
source_bundle = TERM_MAP.get(os.environ.get("TERM_PROGRAM", ""), None)


def post_bridge(path, body, timeout=2):
    bf = os.environ.get("BRIDGE_FILE", "")
    if not bf or not os.path.isfile(bf):
        return False
    try:
        with open(bf, "r", encoding="utf-8") as fh:
            info = json.load(fh)
        port, token = int(info.get("port", 0)), str(info.get("token", ""))
        if not (port > 0 and token):
            return False
        req = urllib.request.Request(
            f"http://127.0.0.1:{port}{path}",
            data=json.dumps(body).encode("utf-8"),
            headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.status == 200
    except Exception:
        return False


if event in ("SessionEnd", "Stop"):
    if post_bridge(
        "/v1/agent/state",
        {"id": activity_id, "provider": "gemini", "agent": "Gemini CLI", "phase": "done", "project": cwd or None},
    ):
        raise SystemExit(0)
    print(f"lunula://activity/end?id={urllib.parse.quote(activity_id)}")
    raise SystemExit(0)

phase = "toolUse" if tool else "thinking"
if post_bridge(
    "/v1/agent/state",
    {
        "id": activity_id,
        "provider": "gemini",
        "agent": "Gemini CLI",
        "phase": phase,
        "project": cwd or None,
        "tool": tool or None,
        "command": message[:100] or None,
        "sourceAppBundleID": source_bundle,
        "duration": 240,
    },
):
    raise SystemExit(0)

subtitle = message or tool or "Working"
params = urllib.parse.urlencode({
    "id": activity_id,
    "title": "Gemini CLI",
    "subtitle": subtitle[:100],
    "symbol": "sparkles",
    "accent": "8AB4FF",
    "duration": "180",
})
print(f"lunula://activity/show?{params}")
PY
)"

if [[ -n "$URL" ]]; then
    open -g "$URL" >/dev/null 2>&1 || true
fi

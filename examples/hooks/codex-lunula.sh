#!/usr/bin/env bash
# Forward OpenAI Codex notify events to Lunula (v4.2 rich agent state via 127.0.0.1 bridge with lunula:// fallback).
# Usage in ~/.codex/config.toml:
#   notify = ["/path/to/Lunula/examples/hooks/codex-lunula.sh"]
set -euo pipefail

BRIDGE_FILE="$HOME/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"

if [[ "${1:-}" == "--end" ]]; then
    open -g "lunula://activity/end?id=codex-task" >/dev/null 2>&1 || true
    exit 0
fi

PAYLOAD="${1:-}"
if [[ -z "$PAYLOAD" && ! -t 0 ]]; then
    PAYLOAD="$(cat || true)"
fi

URL="$(
    PAYLOAD="$PAYLOAD" BRIDGE_FILE="$BRIDGE_FILE" TERM_PROGRAM="${TERM_PROGRAM:-}" python3 - <<'PY'
import json
import os
import urllib.parse
import urllib.request

raw = os.environ.get("PAYLOAD", "").strip()
try:
    data = json.loads(raw) if raw else {}
except Exception:
    data = {}

event_type = str(data.get("type") or "agent-turn-complete")
last_message = str(data.get("last-assistant-message") or data.get("message") or "").strip().splitlines()
summary = last_message[0].strip() if last_message else event_type
cwd = os.path.basename(str(data.get("cwd") or os.getcwd()).rstrip("/"))
phase = "done" if "complete" in event_type.lower() else "toolUse"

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


if post_bridge(
    "/v1/agent/state",
    {
        "id": "codex-task",
        "provider": "codex",
        "agent": "Codex",
        "phase": phase,
        "project": cwd or None,
        "command": summary[:100],
        "sourceAppBundleID": source_bundle,
        "duration": 30,
    },
):
    raise SystemExit(0)

params = urllib.parse.urlencode({
    "id": "codex-task",
    "title": "Codex",
    "subtitle": summary[:100],
    "symbol": "terminal.fill",
    "accent": "10A37F",
    "duration": "25",
})
print(f"lunula://activity/show?{params}")
PY
)"

if [[ -n "$URL" ]]; then
    open -g "$URL" >/dev/null 2>&1 || true
fi

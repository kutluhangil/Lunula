#!/usr/bin/env bash
# Lunula v4.3 — Long Command Island Hook (zsh / bash)
# Source this file in ~/.zshrc or ~/.bashrc:
#   source /path/to/Lunula/examples/hooks/long-command.sh
#
# Whenever a command takes >= LUNULA_LONG_CMD_SECONDS (default 10s), Lunula shows
# a compact completion/failure island notification over the local 127.0.0.1 bridge.

LUNULA_LONG_CMD_SECONDS="${LUNULA_LONG_CMD_SECONDS:-10}"
LUNULA_BRIDGE_FILE="${HOME}/Library/Application Support/Lunula/agent-bridge.json"

_lunula_notify_long_command() {
  local exit_code="$1"
  local duration="$2"
  local cmd_name="$3"

  [ "$duration" -lt "$LUNULA_LONG_CMD_SECONDS" ] && return 0
  [ -f "$LUNULA_BRIDGE_FILE" ] || return 0

  local port token
  port=$(/usr/bin/python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("port",""))' "$LUNULA_BRIDGE_FILE" 2>/dev/null)
  token=$(/usr/bin/python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("token",""))' "$LUNULA_BRIDGE_FILE" 2>/dev/null)
  [ -n "$port" ] && [ -n "$token" ] || return 0

  local status_icon="✓"
  local accent="32D74B"
  local phase="done"
  if [ "$exit_code" -ne 0 ]; then
    status_icon="✕"
    accent="FF453A"
    phase="error"
  fi

  local short_cmd="${cmd_name:0:36}"
  local payload
  payload=$(/usr/bin/python3 -c '
import json, sys
print(json.dumps({
  "id": "long-cmd",
  "title": f"{sys.argv[1]} {sys.argv[2]}",
  "subtitle": f"{sys.argv[3]}s · exit {sys.argv[4]}",
  "symbol": "terminal.fill",
  "accentHex": sys.argv[5],
  "duration": 4.5
}))
' "$status_icon" "$short_cmd" "$duration" "$exit_code" "$accent" 2>/dev/null)

  curl -fsS --max-time 1 \
    -X POST "http://127.0.0.1:${port}/v1/activity" \
    -H "Authorization: Bearer ${token}" \
    -H "Content-Type: application/json" \
    -d "$payload" >/dev/null 2>&1 &
}

if [ -n "${ZSH_VERSION:-}" ]; then
  _lunula_preexec() {
    _LUNULA_CMD_START=$SECONDS
    _LUNULA_LAST_CMD="$1"
  }
  _lunula_precmd() {
    local code=$?
    if [ -n "${_LUNULA_CMD_START:-}" ]; then
      local dur=$(( SECONDS - _LUNULA_CMD_START ))
      local cmd="${_LUNULA_LAST_CMD:-command}"
      unset _LUNULA_CMD_START _LUNULA_LAST_CMD
      _lunula_notify_long_command "$code" "$dur" "$cmd"
    fi
  }
  autoload -Uz add-zsh-hook
  add-zsh-hook preexec _lunula_preexec
  add-zsh-hook precmd _lunula_precmd
fi

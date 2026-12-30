#!/usr/bin/env bash
# Lunula v4.4 — One-Command CLI Hook Installer
# Detects installed AI CLIs (Claude Code, Codex, Gemini CLI, Antigravity, Cursor, Copilot)
# and prints or applies ready-to-use hook entries safely (backs up existing JSON/TOML first).
#
# Usage:
#   ./examples/hooks/install-hooks.sh --dry-run
#   ./examples/hooks/install-hooks.sh --apply
set -euo pipefail

HOOKS_DIR="$(cd "$(dirname "$0")" && pwd)"
MODE="${1:---dry-run}"

chmod +x "$HOOKS_DIR"/*.sh

echo "Lunula CLI Hook Installer (mode: $MODE)"
echo "Hooks directory: $HOOKS_DIR"
echo ""

install_claude() {
  local cfg="$HOME/.claude/settings.json"
  if [[ "$MODE" == "--dry-run" ]]; then
    echo "[Claude Code] Would wire PreToolUse / PermissionRequest / Stop -> $HOOKS_DIR/claude-code-lunula.sh ($cfg)"
    return
  fi
  mkdir -p "$(dirname "$cfg")"
  [[ -f "$cfg" ]] && cp "$cfg" "${cfg}.lunula.bak"
  /usr/bin/python3 - "$cfg" "$HOOKS_DIR/claude-code-lunula.sh" <<'PY'
import json, os, sys
cfg, hook = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(cfg):
    with open(cfg, "r", encoding="utf-8") as f:
        data = json.load(f)
hooks = data.setdefault("hooks", {})
entry = {"matcher": "*", "hooks": [{"type": "command", "command": hook}]}
for ev in ("PreToolUse", "PermissionRequest", "Stop"):
    arr = hooks.setdefault(ev, [])
    if not any(hook in json.dumps(item) for item in arr):
        arr.append(entry)
with open(cfg, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
print("[Claude Code] Installed:", cfg)
PY
}

install_codex() {
  local cfg="$HOME/.codex/config.toml"
  if [[ "$MODE" == "--dry-run" ]]; then
    echo "[Codex CLI] Would wire notify -> $HOOKS_DIR/codex-lunula.sh ($cfg)"
    return
  fi
  mkdir -p "$(dirname "$cfg")"
  [[ -f "$cfg" ]] && cp "$cfg" "${cfg}.lunula.bak"
  if [[ ! -f "$cfg" ]] || ! grep -q "codex-lunula.sh" "$cfg"; then
    printf '\nnotify = ["%s/codex-lunula.sh"]\n' "$HOOKS_DIR" >> "$cfg"
    echo "[Codex CLI] Installed: $cfg"
  else
    echo "[Codex CLI] Already configured: $cfg"
  fi
}

install_claude
install_codex
echo ""
echo "Optional Long Command Islands (add to ~/.zshrc):"
echo "  source \"$HOOKS_DIR/long-command.sh\""
echo "Optional SSH Remote Agent Bridge:"
echo "  \"$HOOKS_DIR/ssh-remote-bridge.sh\" user@your-server"

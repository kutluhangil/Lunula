#!/usr/bin/env bash
# Lunula v4.4 — SSH Remote Agent Bridge
# Forwards your local Mac's Lunula 127.0.0.1 loopback bridge to a remote Linux/macOS server
# over an encrypted SSH reverse tunnel, so Claude Code / Codex / builds running on your
# remote server show live status, approvals, and questions right in your MacBook notch!
#
# Usage:
#   ./examples/hooks/ssh-remote-bridge.sh kutluhan@macmini-server
set -euo pipefail

TARGET="${1:-}"
if [[ -z "$TARGET" ]]; then
  echo "Usage: $0 <user@remote-host>" >&2
  exit 64
fi

CANDIDATES=(
  "$HOME/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json"
  "$HOME/Library/Application Support/Lunula/agent-bridge.json"
)
BRIDGE_FILE=""
for f in "${CANDIDATES[@]}"; do
  if [[ -f "$f" ]]; then
    BRIDGE_FILE="$f"
    break
  fi
done

if [[ -z "$BRIDGE_FILE" ]]; then
  echo "error: Lunula agent-bridge.json not found. Start Lunula with Custom Activities enabled." >&2
  exit 1
fi

PORT=$(/usr/bin/python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["port"])' "$BRIDGE_FILE")
echo "Forwarding local Lunula bridge 127.0.0.1:${PORT} -> ${TARGET}:127.0.0.1:${PORT}"
echo "On the remote host, export LUNULA_BRIDGE_FILE=~/.config/lunula/agent-bridge.json"

# Copy bridge descriptor securely (0600) to remote host (without printing token locally)
ssh "$TARGET" 'mkdir -p ~/.config/lunula && chmod 700 ~/.config/lunula'
scp -q "$BRIDGE_FILE" "${TARGET}:~/.config/lunula/agent-bridge.json"
ssh "$TARGET" 'chmod 600 ~/.config/lunula/agent-bridge.json'

exec ssh -N -o ExitOnForwardFailure=yes -R "127.0.0.1:${PORT}:127.0.0.1:${PORT}" "$TARGET"

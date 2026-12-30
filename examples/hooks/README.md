# Lunula AI Agent Hooks (Claude Code, Codex, Gemini CLI, Cursor, Antigravity & Copilot CLI)

Drive the Lunula notch island directly from **Claude Code**, **OpenAI Codex**, **Gemini CLI**, **Cursor**, **Antigravity CLI**, **GitHub Copilot CLI**, or any shell script — zero private APIs, sandbox-safe, and interactive.

When **Custom Activities** is enabled in Lunula, Lunula starts a loopback-only (`127.0.0.1`) HTTP bridge with a per-session random Bearer token written (`0600`) to:

```
~/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json
```

When an agent triggers a permission/approval hook, the hook script calls `POST /v1/approval` and waits for your **Allow / Deny** click right inside the notch, then returns the tool's approval JSON so your agent continues without switching windows. If Lunula is not running, the script falls back gracefully to `open -g lunula://`.

Make the hook scripts executable once:

```bash
chmod +x examples/hooks/claude-code-lunula.sh examples/hooks/codex-lunula.sh examples/hooks/gemini-cli-lunula.sh examples/hooks/cursor-lunula.sh examples/hooks/antigravity-lunula.sh examples/hooks/copilot-cli-lunula.sh
```

## Claude Code (`~/.claude/settings.json`)

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "*",
        "hooks": [
          { "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/claude-code-lunula.sh" }
        ]
      }
    ],
    "PermissionRequest": [
      {
        "matcher": "*",
        "hooks": [
          { "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/claude-code-lunula.sh" }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "*",
        "hooks": [
          { "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/claude-code-lunula.sh" }
        ]
      }
    ]
  }
}
```

## OpenAI Codex (`~/.codex/config.toml`)

```toml
notify = ["/PATH/TO/Lunula/examples/hooks/codex-lunula.sh"]
```

## Gemini CLI (`~/.gemini/settings.json`)

```json
{
  "hooks": {
    "BeforeTool": [{ "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/gemini-cli-lunula.sh" }] }],
    "AfterTool": [{ "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/gemini-cli-lunula.sh" }] }],
    "SessionEnd": [{ "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/gemini-cli-lunula.sh" }] }]
  }
}
```

## Cursor (`~/.cursor/hooks.json`)

```json
{
  "version": 1,
  "hooks": {
    "beforeShellExecution": [{ "command": "/PATH/TO/Lunula/examples/hooks/cursor-lunula.sh" }],
    "stop": [{ "command": "/PATH/TO/Lunula/examples/hooks/cursor-lunula.sh" }]
  }
}
```

## Antigravity CLI (`~/.gemini/antigravity/settings.json`)

```json
{
  "hooks": {
    "BeforeTool": [{ "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/antigravity-lunula.sh" }] }],
    "PermissionRequest": [{ "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/antigravity-lunula.sh" }] }],
    "SessionEnd": [{ "hooks": [{ "type": "command", "command": "/PATH/TO/Lunula/examples/hooks/antigravity-lunula.sh" }] }]
  }
}
```

## GitHub Copilot CLI (`~/.copilot/hooks.json`)

```json
{
  "hooks": {
    "preToolUse": [{ "command": "/PATH/TO/Lunula/examples/hooks/copilot-cli-lunula.sh" }],
    "permissionRequest": [{ "command": "/PATH/TO/Lunula/examples/hooks/copilot-cli-lunula.sh" }],
    "sessionEnd": [{ "command": "/PATH/TO/Lunula/examples/hooks/copilot-cli-lunula.sh" }]
  }
}
```

## Long Command Islands (`~/.zshrc`)

Automatically pop a completion/failure island whenever a shell command takes `>= 10s` (e.g. `xcodebuild`, `npm run build`, `docker compose`):

```zsh
# Add to ~/.zshrc (optional: export LUNULA_LONG_CMD_SECONDS=15)
source /PATH/TO/Lunula/examples/hooks/long-command.sh
```

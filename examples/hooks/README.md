# Lunula AI Agent Hooks (Claude Code & Codex)

Drive the Lunula notch island directly from **Claude Code**, **OpenAI Codex**, or any shell script — zero private APIs, sandbox-safe, and interactive.

When **Custom Activities** is enabled in Lunula, Lunula starts a loopback-only (`127.0.0.1`) HTTP bridge with a per-session random Bearer token written (`0600`) to:

```
~/Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json
```

When Claude Code triggers `PermissionRequest`, `claude-code-lunula.sh` calls `POST /v1/approval` and waits for your **Allow / Deny** click right inside the notch, then returns Claude Code's `hookSpecificOutput` JSON so your agent continues without switching windows. If Lunula is not running, the script falls back gracefully to `open -g lunula://`.

Make the hook scripts executable once:

```bash
chmod +x examples/hooks/claude-code-lunula.sh examples/hooks/codex-lunula.sh examples/hooks/gemini-cli-lunula.sh examples/hooks/cursor-lunula.sh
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

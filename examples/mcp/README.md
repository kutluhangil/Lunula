# Lunula MCP Server

Lunula ships a built-in loopback-only (`127.0.0.1`) Model Context Protocol (JSON-RPC 2.0) endpoint at `POST /mcp`, protected by the per-session 256-bit Bearer token written to `agent-bridge.json` (`0600`).

Use `lunula-mcp.py` (stdlib-only Python 3, zero `pip` installs) to connect Claude Code, Cursor, Codex, or Gemini CLI directly to your Mac's notch island.

## Available Tools

| Tool | Purpose |
|---|---|
| `lunula_show_status` | Show or update a live status pill (`title`, `subtitle`, `symbol`, `accentHex`, `progress`, `badge`, `sparkline`) |
| `lunula_end_status` | Dismiss an active status pill by `id` |
| `lunula_request_approval` | Prompt for interactive Allow/Deny approval directly in the notch (`⌘↩` / `⌘⌫`) |
| `lunula_start_timer` | Start a 1–600 minute countdown timer in the notch |
| `lunula_stage_file` | Stage an existing local file onto Lunula Shelf |
| `lunula_get_clipboard_context` | Read up to 10 recent privacy-filtered text clipboard entries (password managers excluded) |

## Setup

```bash
chmod +x /PATH/TO/Lunula/examples/mcp/lunula-mcp.py
```

### Claude Code

```bash
claude mcp add lunula -- python3 /PATH/TO/Lunula/examples/mcp/lunula-mcp.py
```

### Cursor (`~/.cursor/mcp.json`) / Gemini CLI (`~/.gemini/settings.json`)

```json
{
  "mcpServers": {
    "lunula": {
      "command": "python3",
      "args": ["/PATH/TO/Lunula/examples/mcp/lunula-mcp.py"]
    }
  }
}
```

#!/usr/bin/env python3
"""Stdio-to-loopback MCP bridge for Lunula (stdlib-only Python 3).

Reads newline-delimited JSON-RPC 2.0 requests on stdin and forwards them to
Lunula's local-only 127.0.0.1 `/mcp` endpoint using the per-session Bearer
token stored in `agent-bridge.json` (0600 permissions).
"""

from __future__ import annotations

import json
import pathlib
import sys
import urllib.error
import urllib.request

DESCRIPTOR_CANDIDATES = [
    pathlib.Path.home()
    / "Library/Containers/com.kutluhangul.lunula/Data/Library/Application Support/Lunula/agent-bridge.json",
    pathlib.Path.home() / "Library/Application Support/Lunula/agent-bridge.json",
]


def load_descriptor() -> dict | None:
    for path in DESCRIPTOR_CANDIDATES:
        if path.is_file():
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
                if data.get("port") and data.get("token"):
                    return data
            except (OSError, json.JSONDecodeError):
                continue
    return None


def write_line(payload: dict) -> None:
    sys.stdout.write(json.dumps(payload, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def forward(raw_line: str) -> None:
    try:
        parsed = json.loads(raw_line)
    except json.JSONDecodeError:
        write_line({"jsonrpc": "2.0", "error": {"code": -32700, "message": "Parse error"}})
        return

    req_id = parsed.get("id")
    is_notification = "id" not in parsed

    desc = load_descriptor()
    if desc is None:
        if not is_notification:
            write_line(
                {
                    "jsonrpc": "2.0",
                    "id": req_id,
                    "error": {
                        "code": -32000,
                        "message": "Lunula bridge is not running (enable Custom Activities in Lunula Settings).",
                    },
                }
            )
        return

    url = f"http://127.0.0.1:{int(desc['port'])}/mcp"
    req = urllib.request.Request(
        url,
        data=raw_line.encode("utf-8"),
        method="POST",
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {desc['token']}",
            "Host": f"127.0.0.1:{int(desc['port'])}",
        },
    )

    try:
        with urllib.request.urlopen(req, timeout=190) as resp:
            body = resp.read().decode("utf-8")
            if not is_notification and body.strip():
                sys.stdout.write(body.strip() + "\n")
                sys.stdout.flush()
    except urllib.error.HTTPError as err:
        if not is_notification:
            body = err.read().decode("utf-8", errors="replace")
            try:
                json.loads(body)
                sys.stdout.write(body.strip() + "\n")
                sys.stdout.flush()
            except json.JSONDecodeError:
                write_line(
                    {
                        "jsonrpc": "2.0",
                        "id": req_id,
                        "error": {"code": -32001, "message": f"Lunula HTTP {err.code}"},
                    }
                )
    except (urllib.error.URLError, TimeoutError, OSError) as err:
        if not is_notification:
            write_line(
                {
                    "jsonrpc": "2.0",
                    "id": req_id,
                    "error": {"code": -32002, "message": f"Could not reach Lunula: {err}"},
                }
            )


def main() -> int:
    for line in sys.stdin:
        stripped = line.strip()
        if not stripped:
            continue
        forward(stripped)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

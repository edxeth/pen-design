#!/bin/sh
# pencil-server.sh — resolve and run the pen.dev desktop app's bundled MCP server.
#
# Why this exists: `export_html` (and the live-editing MCP surface) ship in the
# pen.dev's desktop app (formerly Pencil), not in the `@pen.dev/cli` npm package (which lags behind).
# The Desktop app's MCP binary is the one you want wired as your agent's `pencil`
# MCP server. Its location depends on OS + architecture, so this script finds it.
#
# Wire it as your MCP server, e.g. in your agent's MCP config:
#   "pencil": {
#     "command": "sh",
#     "args": ["<absolute path to this skill>/scripts/pencil-server.sh", "--app", "desktop"],
#     "directTools": true
#   }
#
# Requires the pen.dev desktop app (formerly Pencil) to be running (the binary connects to its editor socket).

set -eu

NAME=""
case "$(uname -s)" in
  Linux)
    case "$(uname -m)" in
      aarch64|arm64) NAME="mcp-server-linux-arm64" ;;
      *)             NAME="mcp-server-linux-x64" ;;
    esac
    # The pen.dev desktop app is an AppImage on Linux; while running it is mounted under /tmp/.mount_*/
    BIN=$(find /tmp/.mount_* -type f -name "$NAME" 2>/dev/null | head -n 1 || true)
    ;;
  Darwin)
    case "$(uname -m)" in
      arm64) NAME="mcp-server-darwin-arm64" ;;
      *)     NAME="mcp-server-darwin-x64" ;;
    esac
    # The pen.dev desktop app is Pen.app (formerly Pencil.app) on macOS; discover the binary by name (layout-agnostic).
    BIN=""
    for APP in /Applications/Pen.app /Applications/Pencil.app "$HOME/Applications/Pen.app" "$HOME/Applications/Pencil.app"; do
      [ -d "$APP" ] || continue
      BIN=$(find "$APP" -type f -name "$NAME" 2>/dev/null | head -n 1 || true)
      [ -n "$BIN" ] && break
    done
    ;;
  *)
    echo "pencil-server: unsupported OS: $(uname -s)" >&2
    exit 1
    ;;
esac

if [ -z "${BIN:-}" ] || [ ! -x "$BIN" ]; then
  echo "pencil-server: could not find the MCP binary '$NAME' for the pen.dev desktop app (formerly Pencil)." >&2
  echo "  Is the pen.dev desktop app (formerly Pencil) installed and running? (Linux: the AppImage must be open;" >&2
  echo "   macOS: Pen.app or Pencil.app must be present.)" >&2
  exit 1
fi

exec "$BIN" "$@"

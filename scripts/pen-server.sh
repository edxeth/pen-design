#!/bin/sh
# pen-server.sh — locate and run the pen.dev desktop app's bundled MCP server.
#
# The desktop app ships its own MCP server binary (`mcp-server-<os>-<arch>`). It
# drives the live editor, so it is the server this skill wants wired as your
# client's `pen` MCP server. Its location depends on how the app was installed,
# so this script finds it and `exec`s it, forwarding every argument unchanged.
#
# Wire it as a stdio MCP server (absolute path to this script):
#   command: sh
#   args:    ["<skill dir>/scripts/pen-server.sh", "--app", "desktop"]
# Client-specific config files are described in references/clients.md.
#
# Discovery (first matching rule wins; there is no silent "first match" among
# several installs):
#   1. $PEN_MCP_SERVER, when set: an explicit executable. Use it for installs in
#      a custom location, or to pick one app when several are installed.
#   2. Otherwise search these app roots for the binary named for this OS/arch:
#        Linux : /opt/pen-dev (packaged install), the directory of the `pen-dev`
#                launcher found on PATH (tarball or custom install; `pen` is the
#                npm CLI and is deliberately ignored), and /tmp/.mount_*
#                (a running AppImage)
#        macOS : Pen.app and legacy Pencil.app in /Applications and ~/Applications
#      Zero distinct matches or more than one distinct match is an error that
#      lists what was found. A stale app must never win by directory order.
#
# Supported platforms: Linux x86_64/aarch64 and macOS arm64/x86_64.
# Any other OS or architecture is rejected rather than guessed.
#
# PEN_MCP_FS_ROOT is a test seam: when set, absolute search roots such as
# /opt/pen-dev are looked up under that prefix. Leave it unset in real use.
#
# The server connects to the running desktop app's editor socket, so the app must
# be open for tools to work.

set -eu

APP_LABEL="the pen.dev desktop app (formerly Pencil)"
FS_ROOT="${PEN_MCP_FS_ROOT:-}"
# The binary sits at <root>/resources/app.asar.unpacked/out/ on Linux and one
# level deeper (Contents/) inside a macOS bundle; bound the search to that depth.
SEARCH_DEPTH=6

fail() {
  echo "pen-server: $*" >&2
  exit 1
}

if [ -n "${PEN_MCP_SERVER:-}" ]; then
  [ -f "$PEN_MCP_SERVER" ] && [ -x "$PEN_MCP_SERVER" ] ||
    fail "PEN_MCP_SERVER is set to '$PEN_MCP_SERVER', which is not an executable file."
  exec "$PEN_MCP_SERVER" "$@"
fi

OS=$(uname -s)
MACHINE=$(uname -m)
case "$OS/$MACHINE" in
  Linux/x86_64|Linux/amd64)  NAME="mcp-server-linux-x64" ;;
  Linux/aarch64|Linux/arm64) NAME="mcp-server-linux-arm64" ;;
  Darwin/arm64)              NAME="mcp-server-darwin-arm64" ;;
  Darwin/x86_64)             NAME="mcp-server-darwin-x64" ;;
  Linux/*|Darwin/*) fail "unsupported architecture '$MACHINE' on $OS. Supported: Linux x86_64/aarch64, macOS arm64/x86_64. Set PEN_MCP_SERVER to a compatible binary to override." ;;
  *) fail "unsupported OS '$OS'. Supported: Linux and macOS. Set PEN_MCP_SERVER to a compatible binary to override." ;;
esac

# Distinct binaries found, one real path per line.
FOUND=""

# Append $1 to FOUND unless an equal real path is already recorded.
add_found() {
  case "
$FOUND
" in
    *"
$1
"*) ;;
    *) FOUND="${FOUND:+$FOUND
}$1" ;;
  esac
}

# Record every executable regular file named $NAME under app root $1.
collect_from_root() {
  [ -d "$1" ] || return 0
  MATCHES=$(find "$1" -maxdepth "$SEARCH_DEPTH" -type f -name "$NAME" -perm -u+x 2>/dev/null || true)
  [ -n "$MATCHES" ] || return 0
  OLD_IFS=$IFS
  IFS='
'
  for MATCH in $MATCHES; do
    REAL=$(cd "$(dirname "$MATCH")" && pwd -P)/$(basename "$MATCH")
    add_found "$REAL"
  done
  IFS=$OLD_IFS
}

# Directory that contains a launcher found on PATH, after following symlinks.
launcher_root() {
  LAUNCHER=$(command -v "$1" 2>/dev/null || true)
  [ -n "$LAUNCHER" ] && [ -f "$LAUNCHER" ] || return 0
  RESOLVED=$(readlink -f "$LAUNCHER" 2>/dev/null || true)
  [ -z "$RESOLVED" ] || dirname "$RESOLVED"
}

case "$OS" in
  Linux)
    collect_from_root "$FS_ROOT/opt/pen-dev"
    # `pen` on PATH is normally the npm CLI, whose bundled MCP server lacks the
    # desktop tools, so only the desktop launcher name `pen-dev` is followed.
    ROOT=$(launcher_root pen-dev || true)
    [ -z "$ROOT" ] || collect_from_root "$ROOT"
    for MOUNT in "$FS_ROOT"/tmp/.mount_*; do
      collect_from_root "$MOUNT"
    done
    ;;
  Darwin)
    for APP in "$FS_ROOT/Applications/Pen.app" "$FS_ROOT/Applications/Pencil.app" \
               "$HOME/Applications/Pen.app" "$HOME/Applications/Pencil.app"; do
      collect_from_root "$APP"
    done
    ;;
esac

if [ -z "$FOUND" ]; then
  echo "pen-server: could not find '$NAME' for $APP_LABEL." >&2
  echo "  Install the desktop app (Linux: packaged install under /opt/pen-dev, a tarball whose launcher is on PATH," >&2
  echo "  or a running AppImage; macOS: Pen.app or Pencil.app in /Applications or ~/Applications)," >&2
  echo "  or set PEN_MCP_SERVER to the full path of the app's MCP server binary." >&2
  exit 1
fi

if [ "$(printf '%s\n' "$FOUND" | wc -l)" -gt 1 ]; then
  echo "pen-server: found more than one install of $APP_LABEL; refusing to guess which is current:" >&2
  printf '%s\n' "$FOUND" | sed 's/^/  /' >&2
  echo "  Remove the stale install or set PEN_MCP_SERVER to the binary you want." >&2
  exit 1
fi

exec "$FOUND" "$@"

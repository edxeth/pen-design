#!/bin/sh
# Behavior tests for scripts/pen-server.sh. Pure POSIX sh, no dependencies.
#
#   sh tests/pen-server.test.sh
#   PEN_SERVER_SCRIPT=/path/to/other/pen-server.sh sh tests/pen-server.test.sh
#
# Each case builds a throwaway filesystem fixture, fakes `uname`, restricts PATH
# to a private bin directory, and runs the resolver. The resolved "server" is a
# stub that prints which binary ran and the arguments it received.

set -u

HERE=$(cd "$(dirname "$0")" && pwd -P)
SCRIPT="${PEN_SERVER_SCRIPT:-$HERE/../scripts/pen-server.sh}"
SCRIPT=$(cd "$(dirname "$SCRIPT")" && pwd -P)/$(basename "$SCRIPT")

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

PASS=0
FAIL=0
CASE_DIR=""
OUT=""
ERR=""
STATUS=0

# --- fixture helpers -------------------------------------------------------

# Fresh fixture: $CASE_DIR/{fs,home,bin}. bin holds only the tools the resolver
# may use, so the host's real /usr/bin/pen-dev or npm `pen` can never leak in.
new_case() {
  CASE_DIR="$TMP/case-$1"
  OVERRIDE=""
  RUN_CWD=""
  mkdir -p "$CASE_DIR/fs" "$CASE_DIR/home" "$CASE_DIR/bin"
  for TOOL in find dirname basename readlink wc sed; do
    ln -s "$(command -v "$TOOL")" "$CASE_DIR/bin/$TOOL"
  done
  cat >"$CASE_DIR/bin/uname" <<'EOF'
#!/bin/sh
case "$1" in
  -s) printf '%s\n' "$FAKE_UNAME_S" ;;
  -m) printf '%s\n' "$FAKE_UNAME_M" ;;
esac
EOF
  chmod +x "$CASE_DIR/bin/uname"
}

# Create a stub server at $1 (parent dirs created).
make_server() {
  mkdir -p "$(dirname "$1")"
  cat >"$1" <<'EOF'
#!/bin/sh
printf 'STUB %s\n' "$0"
for ARG in "$@"; do printf 'ARG[%s]\n' "$ARG"; done
EOF
  chmod +x "$1"
}

# run_resolver <uname -s> <uname -m> [args...]; set OVERRIDE to export PEN_MCP_SERVER.
# Set RUN_CWD to run the resolver from a different working directory (used by the
# launcher-race case that proves the working directory is never searched).
run_resolver() {
  FAKE_UNAME_S=$1
  FAKE_UNAME_M=$2
  shift 2
  env -i PATH="$CASE_DIR/bin" HOME="$CASE_DIR/home" \
    PEN_MCP_FS_ROOT="$CASE_DIR/fs" \
    FAKE_UNAME_S="$FAKE_UNAME_S" FAKE_UNAME_M="$FAKE_UNAME_M" \
    PEN_MCP_SERVER="${OVERRIDE:-}" \
    /bin/sh -c 'cd "${1:-.}" || exit 9; shift; exec /bin/sh "$@"' \
    sh "${RUN_CWD:-.}" "$SCRIPT" "$@" >"$CASE_DIR/out" 2>"$CASE_DIR/err"
  STATUS=$?
  OUT=$(cat "$CASE_DIR/out")
  ERR=$(cat "$CASE_DIR/err")
}

# --- assertions ------------------------------------------------------------

ok() { PASS=$((PASS + 1)); echo "ok - $1"; }
not_ok() {
  FAIL=$((FAIL + 1))
  echo "not ok - $1"
  echo "  status=$STATUS"
  echo "  stdout: $OUT" | sed 's/^/  /'
  echo "  stderr: $ERR" | sed 's/^/  /'
}

contains() { case "$1" in *"$2"*) return 0 ;; *) return 1 ;; esac; }

# expect_runs <name> <expected-binary-suffix>: exit 0 and the stub at that path ran.
expect_runs() {
  if [ "$STATUS" -eq 0 ] && contains "$OUT" "STUB $CASE_DIR/fs$2"; then ok "$1"; else not_ok "$1"; fi
}
expect_runs_path() {
  if [ "$STATUS" -eq 0 ] && contains "$OUT" "STUB $2"; then ok "$1"; else not_ok "$1"; fi
}
# expect_fails <name> <stderr-fragment>: non-zero exit, message present, stub never ran.
expect_fails() {
  if [ "$STATUS" -ne 0 ] && contains "$ERR" "$2" && ! contains "$OUT" "STUB"; then ok "$1"; else not_ok "$1"; fi
}

OUT_DIR=resources/app.asar.unpacked/out

# --- Linux -----------------------------------------------------------------

new_case linux-packaged
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux x86_64 --app desktop
expect_runs "linux x64: packaged install under /opt/pen-dev" "/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"

new_case linux-args
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux x86_64 --app desktop -agent "name with spaces"
EXPECTED=$(printf 'STUB %s\nARG[--app]\nARG[desktop]\nARG[-agent]\nARG[name with spaces]\n' "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64")
if [ "$STATUS" -eq 0 ] && [ "$OUT" = "$EXPECTED" ]; then
  ok "arguments are forwarded unchanged, including spaces"
else not_ok "arguments are forwarded unchanged, including spaces"; fi

new_case linux-appimage
make_server "$CASE_DIR/fs/tmp/.mount_PenAbC123/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux x86_64
expect_runs "linux x64: running AppImage mount" "/tmp/.mount_PenAbC123/$OUT_DIR/mcp-server-linux-x64"

new_case linux-arm64
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-arm64"
run_resolver Linux aarch64
expect_runs "linux aarch64: picks the arm64 binary" "/opt/pen-dev/$OUT_DIR/mcp-server-linux-arm64"

new_case linux-wrong-arch-only
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux arm64
expect_fails "linux arm64: an x64-only install is not used" "could not find 'mcp-server-linux-arm64'"

new_case linux-launcher-with-spaces
make_server "$CASE_DIR/tools/Pen Desktop/$OUT_DIR/mcp-server-linux-x64"
printf '#!/bin/sh\n' >"$CASE_DIR/tools/Pen Desktop/pen"
chmod +x "$CASE_DIR/tools/Pen Desktop/pen"
ln -s "$CASE_DIR/tools/Pen Desktop/pen" "$CASE_DIR/bin/pen-dev"
run_resolver Linux x86_64
expect_runs_path "linux x64: tarball found via pen-dev launcher symlink in a path with spaces" \
  "$CASE_DIR/tools/Pen Desktop/$OUT_DIR/mcp-server-linux-x64"

new_case linux-launcher-vanishes
# Canonicalization-failure race, made deterministic: pen-dev is found on PATH and
# is an executable file at check time, but its target directory is deleted by a
# readlink shim before readlink runs. The resolver must give up on the launcher
# and never search the working directory for a lookalike binary.
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
make_server "$CASE_DIR/mcp-server-linux-x64"   # decoy in the CWD, never a search root
mkdir -p "$CASE_DIR/target"
printf '#!/bin/sh\n' >"$CASE_DIR/target/pen-dev"
chmod +x "$CASE_DIR/target/pen-dev"
ln -s "../target/pen-dev" "$CASE_DIR/bin/pen-dev"
REAL_READLINK=$(command -v readlink)
RM_BIN=$(command -v rm)
rm -f "$CASE_DIR/bin/readlink"   # replace the tool symlink; cat would follow it
{
  printf '#!/bin/sh\n'
  printf '"%s" -rf "%s"\n' "$RM_BIN" "$CASE_DIR/target"
  printf 'exec "%s" "$@"\n' "$REAL_READLINK"
} >"$CASE_DIR/bin/readlink"
chmod +x "$CASE_DIR/bin/readlink"
RUN_CWD="$CASE_DIR" run_resolver Linux x86_64
expect_runs "linux x64: a vanishing pen-dev launcher is skipped, the CWD is never searched" \
  "/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"

new_case linux-npm-cli-ignored
make_server "$CASE_DIR/npm/@pen.dev/cli/dist/out/mcp-server-linux-x64"
printf '#!/bin/sh\n' >"$CASE_DIR/npm/@pen.dev/cli/dist/pen"
chmod +x "$CASE_DIR/npm/@pen.dev/cli/dist/pen"
ln -s "$CASE_DIR/npm/@pen.dev/cli/dist/pen" "$CASE_DIR/bin/pen"
run_resolver Linux x86_64
expect_fails "linux: the npm CLI's pen launcher and its MCP binary are never selected" "could not find"

new_case linux-ambiguous
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
make_server "$CASE_DIR/fs/tmp/.mount_PenOld999/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux x86_64
if [ "$STATUS" -ne 0 ] && contains "$ERR" "more than one install" \
  && contains "$ERR" "/opt/pen-dev/" && contains "$ERR" ".mount_PenOld999" && ! contains "$OUT" "STUB"; then
  ok "linux: two distinct installs are reported, not guessed"
else not_ok "linux: two distinct installs are reported, not guessed"; fi

new_case linux-same-install-twice
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
printf '#!/bin/sh\n' >"$CASE_DIR/fs/opt/pen-dev/pen"
chmod +x "$CASE_DIR/fs/opt/pen-dev/pen"
ln -s "$CASE_DIR/fs/opt/pen-dev/pen" "$CASE_DIR/bin/pen-dev"
run_resolver Linux x86_64
expect_runs "linux: /opt/pen-dev reached by two rules counts as one install" "/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"

new_case linux-not-executable
mkdir -p "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR"
: >"$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux x86_64
expect_fails "linux: a non-executable file is ignored" "could not find"

new_case linux-dir-named-binary
mkdir -p "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
chmod +x "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux x86_64
expect_fails "linux: a directory named like the server binary is not an install" \
  "could not find 'mcp-server-linux-x64'"

new_case linux-missing
run_resolver Linux x86_64
expect_fails "linux: missing binary gives an actionable error" "PEN_MCP_SERVER"

new_case linux-unsupported-arch
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux riscv64
expect_fails "linux riscv64: unsupported architecture is rejected, not mapped to x64" "unsupported architecture 'riscv64'"

new_case linux-i686
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
run_resolver Linux i686
expect_fails "linux i686: unsupported architecture is rejected" "unsupported architecture 'i686'"

new_case unsupported-os
run_resolver FreeBSD amd64
if [ "$STATUS" -ne 0 ] && contains "$ERR" "unsupported OS 'FreeBSD'" \
  && ! contains "$ERR" "could not find" && ! contains "$OUT" "STUB"; then
  ok "unsupported OS is rejected before any search runs"
else not_ok "unsupported OS is rejected before any search runs"; fi

# --- macOS -----------------------------------------------------------------

new_case mac-pen-arm64
make_server "$CASE_DIR/fs/Applications/Pen.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-arm64"
run_resolver Darwin arm64 --app desktop
expect_runs "macOS arm64: /Applications/Pen.app" "/Applications/Pen.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-arm64"

new_case mac-legacy-x64
make_server "$CASE_DIR/fs/Applications/Pencil.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-x64"
run_resolver Darwin x86_64
expect_runs "macOS x86_64: legacy Pencil.app" "/Applications/Pencil.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-x64"

new_case mac-home-applications
make_server "$CASE_DIR/home/Applications/Pen.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-arm64"
run_resolver Darwin arm64
expect_runs_path "macOS arm64: ~/Applications/Pen.app" \
  "$CASE_DIR/home/Applications/Pen.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-arm64"

new_case mac-both-apps
make_server "$CASE_DIR/fs/Applications/Pen.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-arm64"
make_server "$CASE_DIR/fs/Applications/Pencil.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-arm64"
run_resolver Darwin arm64
expect_fails "macOS: Pen.app plus stale Pencil.app is ambiguous, not first-match" "more than one install"

new_case mac-wrong-arch-only
make_server "$CASE_DIR/fs/Applications/Pen.app/Contents/Resources/app.asar.unpacked/out/mcp-server-darwin-x64"
run_resolver Darwin arm64
expect_fails "macOS arm64: an x64-only app is not used" "could not find 'mcp-server-darwin-arm64'"

new_case mac-unsupported-arch
run_resolver Darwin ppc
expect_fails "macOS: unsupported architecture is rejected" "unsupported architecture 'ppc'"

# --- explicit override -----------------------------------------------------

new_case override
make_server "$CASE_DIR/custom install/mcp server"
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
make_server "$CASE_DIR/fs/tmp/.mount_PenOld999/$OUT_DIR/mcp-server-linux-x64"
OVERRIDE="$CASE_DIR/custom install/mcp server" run_resolver Linux x86_64 --app desktop
expect_runs_path "PEN_MCP_SERVER wins over discovery and resolves ambiguity" "$CASE_DIR/custom install/mcp server"

new_case override-unsupported-arch
make_server "$CASE_DIR/custom/server"
OVERRIDE="$CASE_DIR/custom/server" run_resolver Linux riscv64
expect_runs_path "PEN_MCP_SERVER also works on architectures discovery does not support" "$CASE_DIR/custom/server"

new_case override-invalid
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
OVERRIDE="$CASE_DIR/nope" run_resolver Linux x86_64
expect_fails "an invalid PEN_MCP_SERVER fails instead of falling back to discovery" "PEN_MCP_SERVER is set"

new_case override-nonexecutable
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
printf '#!/bin/sh\n' >"$CASE_DIR/not-executable-server"
OVERRIDE="$CASE_DIR/not-executable-server" run_resolver Linux x86_64
expect_fails "PEN_MCP_SERVER naming a non-executable file fails instead of exec'ing it" \
  "not an executable file"

new_case override-is-directory
make_server "$CASE_DIR/fs/opt/pen-dev/$OUT_DIR/mcp-server-linux-x64"
OVERRIDE="$CASE_DIR/fs" run_resolver Linux x86_64
expect_fails "PEN_MCP_SERVER naming a directory fails instead of exec'ing it" \
  "not an executable file"

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]

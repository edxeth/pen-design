#!/bin/sh
# Static checks for the pen-design skill: links, inventories, frontmatter, release version,
# obsolete tool calls, machine-specific paths, JS snippet syntax, eval shape.
#
#   sh tests/check-skill.sh
#
# Needs only POSIX sh, grep, sed, awk, find. Two checks use `node` when it is on
# PATH (JS snippet syntax, evals.json shape) and print SKIP otherwise.
#
# These checks guard the repository's contracts. They do not run the visual
# agent evals in evals/ and cannot judge design quality.

set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$ROOT" || exit 1

FAILS=0
fail() { FAILS=$((FAILS + 1)); echo "FAIL $*"; }
pass() { echo "ok   $*"; }
skip() { echo "SKIP $*"; }

# Markdown, JSON, and shell files shipped by the skill (not .git, not tests).
shipped_files() {
  find . -path ./.git -prune -o -path ./.pi -prune -o -path ./tests -prune -o -type f \
    \( -name '*.md' -o -name '*.json' -o -name '*.sh' \) -print | sed 's|^\./||' | sort
}

# Files that may name obsolete tools because they are history or an explicit,
# labelled migration explanation.
is_legacy_allowed() {
  case "$1" in
    CHANGELOG.md|references/legacy-tool-migration.md) return 0 ;;
    *) return 1 ;;
  esac
}

# ---------------------------------------------------------------------------
# 1. Frontmatter
# ---------------------------------------------------------------------------
FM=$(awk 'NR==1 && $0=="---" {inside=1; next} inside && $0=="---" {exit} inside {print}' SKILL.md)
if printf '%s\n' "$FM" | grep -q '^name: pen-design$'; then pass "frontmatter name"; else fail "SKILL.md frontmatter name must be pen-design"; fi
if printf '%s\n' "$FM" | grep -q '^disable-model-invocation:'; then
  fail "SKILL.md sets disable-model-invocation; the routing description declares auto-discovery"
else pass "no disable-model-invocation"; fi
SKILL_VERSION=$(printf '%s\n' "$FM" | sed -n 's/^  version: "\(.*\)"$/\1/p')
LATEST_RELEASE=$(sed -n 's/^## \[\([0-9][^]]*\)\].*/\1/p' CHANGELOG.md | head -1)
if [ -n "$SKILL_VERSION" ] && [ "$SKILL_VERSION" = "$LATEST_RELEASE" ]; then pass "metadata.version matches latest CHANGELOG release ($SKILL_VERSION)"; else fail "SKILL.md metadata.version ('$SKILL_VERSION') must match the latest CHANGELOG release ('$LATEST_RELEASE')"; fi
# The old install name may appear only as history (CHANGELOG and the README/SKILL rename notes).
STALE_NAME=$(shipped_files | grep -vE '^(CHANGELOG|README)\.md$|^SKILL\.md$' | xargs grep -ln 'pencil-design' 2>/dev/null)
if [ -z "$STALE_NAME" ]; then pass "old skill name pencil-design confined to history"; else fail "old name pencil-design found outside history: $STALE_NAME"; fi
DESC=$(printf '%s\n' "$FM" | sed -n 's/^description: //p')
DESC_LEN=$(printf '%s' "$DESC" | wc -c | tr -d ' ')
if [ "$DESC_LEN" -gt 0 ] && [ "$DESC_LEN" -le 1024 ]; then pass "description length ($DESC_LEN <= 1024)"; else fail "description length is $DESC_LEN (must be 1..1024)"; fi

# ---------------------------------------------------------------------------
# 2. Relative markdown links resolve
# ---------------------------------------------------------------------------
BAD_LINKS=""
for f in $(shipped_files | grep '\.md$'); do
  dir=$(dirname "$f")
  # Extract link targets from [text](target); skip URLs and pure anchors.
  grep -o '\](\([^)]*\))' "$f" | sed 's/^](//; s/)$//' | while IFS= read -r target; do
    case "$target" in http://*|https://*|mailto:*|'#'*|'') continue ;; esac
    path=${target%%#*}
    [ -n "$path" ] || continue
    [ -e "$dir/$path" ] || echo "$f -> $target"
  done
done > "${TMPDIR:-/tmp}/pen-design-links.$$"
BAD_LINKS=$(cat "${TMPDIR:-/tmp}/pen-design-links.$$"); rm -f "${TMPDIR:-/tmp}/pen-design-links.$$"
if [ -z "$BAD_LINKS" ]; then pass "relative markdown links resolve"; else fail "broken markdown links:"; printf '%s\n' "$BAD_LINKS" | sed 's/^/       /'; fi

# Backtick path mentions of shipped resources must exist.
MISSING_REFS=$(for f in $(shipped_files | grep '\.md$'); do
  # The changelog records removed files by name on purpose.
  [ "$f" = CHANGELOG.md ] && continue
  grep -o '`\(references\|assets\)/[A-Za-z0-9_./-]*\.md`' "$f" | tr -d '`' | sort -u | while IFS= read -r p; do
    [ -e "$p" ] || echo "$f mentions missing $p"
  done
done)
if [ -z "$MISSING_REFS" ]; then pass "backtick resource paths exist"; else fail "missing resources:"; printf '%s\n' "$MISSING_REFS" | sed 's/^/       /'; fi

# ---------------------------------------------------------------------------
# 3. Inventories: every reference, example, and template is reachable from SKILL.md
# ---------------------------------------------------------------------------
ORPHANS=$(for p in references/*.md assets/examples/*.md assets/design-system/*.md; do
  base=$(basename "$p")
  case "$p" in
    assets/design-system/*) grep -q "$base" SKILL.md assets/README.md || echo "$p (not in SKILL.md or assets/README.md)" ;;
    *) grep -q "$base" SKILL.md || echo "$p (not in SKILL.md index)" ;;
  esac
done)
if [ -z "$ORPHANS" ]; then pass "every resource appears in an index"; else fail "unindexed resources:"; printf '%s\n' "$ORPHANS" | sed 's/^/       /'; fi

PHANTOMS=$(grep -o '`[A-Za-z0-9._-]*\.md`' assets/README.md | tr -d '`' | sort -u | while IFS= read -r n; do
  find assets/design-system -name "$n" | grep -q . || echo "$n"
done)
if [ -z "$PHANTOMS" ]; then pass "assets/README.md lists only shipped templates"; else fail "assets/README.md lists templates that do not exist: $PHANTOMS"; fi

# ---------------------------------------------------------------------------
# 4. No obsolete tool names outside history and the labelled migration file
# ---------------------------------------------------------------------------
# Also catches the old Generate argument order and mode name in prose, not only in code blocks.
# open_document is not listed: desktop 2.0.4 offers it as a default tool.
LEGACY_TOOLS='Generate\([A-Za-z_]+, "(ai|unsplash|stock|svg)"|batch_design|batch_get|get_editor_state|get_screenshot|get_guidelines|snapshot_layout|export_nodes|export_html|find_empty_space_on_canvas|search_all_unique_properties|replace_all_matching_properties|get_variables|set_variables|mcp-tools\.md|batch-design-grammar\.md'
HITS=$(for f in $(shipped_files); do
  is_legacy_allowed "$f" && continue
  [ "$f" = evals/evals.json ] && continue
  grep -nE "$LEGACY_TOOLS" "$f" | sed "s|^|$f:|"
done | cut -c1-160)
if [ -z "$HITS" ]; then pass "no obsolete tool names outside CHANGELOG and legacy-tool-migration"; else fail "obsolete tool names:"; printf '%s\n' "$HITS" | sed 's/^/       /'; fi

# ---------------------------------------------------------------------------
# 5. No obsolete property vocabulary inside code blocks
# ---------------------------------------------------------------------------
LEGACY_PROPS='icon_font|iconFontName|iconFontFamily|iconName|solid_color|thickness:|"unsplash"|documentId|op: "C"|alignItems: "stretch"|flex_end|flex_start|paddingTop|paddingBottom|fontFeatureSettings|Generate\([A-Za-z_"][A-Za-z0-9_"]*, "(ai|stock|svg)"'
CODE_HITS=$(for f in $(shipped_files | grep '\.md$'); do
  is_legacy_allowed "$f" && continue
  awk -v F="$f" '/^[ ]*```/ {fence = !fence; next} fence {print F ":" NR ": " $0}' "$f" | grep -E "$LEGACY_PROPS"
done | cut -c1-170)
if [ -z "$CODE_HITS" ]; then pass "no obsolete property vocabulary in code blocks"; else fail "obsolete vocabulary in code blocks:"; printf '%s\n' "$CODE_HITS" | sed 's/^/       /'; fi

# ---------------------------------------------------------------------------
# 5b. No claim that bindings persist between execute calls
# ---------------------------------------------------------------------------
PERSIST_HITS=$(for f in $(shipped_files | grep '\.md$'); do
  is_legacy_allowed "$f" && continue
  grep -nE 'without `const`|unkeyworded|kept in `pos`|`pos` persists|survive between (execute )?calls' "$f" \
    | grep -viE 'not (reliably )?survive|not assume|do not survive|does not survive|not persist|do not rely' | sed "s|^|$f:|"
done | cut -c1-170)
if [ -z "$PERSIST_HITS" ]; then pass "no claim that bindings persist across execute calls"; else fail "docs claim cross-call bindings persist:"; printf '%s\n' "$PERSIST_HITS" | sed 's/^/       /'; fi

# ---------------------------------------------------------------------------
# 6. No machine-specific paths
# ---------------------------------------------------------------------------
PATH_HITS=$(for f in $(shipped_files); do grep -nE '/home/[a-z]|/Users/[A-Za-z]' "$f" | sed "s|^|$f:|"; done | cut -c1-160)
if [ -z "$PATH_HITS" ]; then pass "no machine-specific home paths"; else fail "machine-specific paths:"; printf '%s\n' "$PATH_HITS" | sed 's/^/       /'; fi

# ---------------------------------------------------------------------------
# 7. The resolver script stays free of installer, runtime, and client assumptions
# ---------------------------------------------------------------------------
if grep -nE '\b(yay|pacman|paru|bun|npm|pi )\b' scripts/pen-server.sh | grep -vE '^[0-9]+:[[:space:]]*#' | grep -q .; then
  fail "scripts/pen-server.sh must not depend on yay/pacman/bun/npm/pi"
else pass "resolver has no installer or client dependency"; fi

# ---------------------------------------------------------------------------
# 8 and 9. node-assisted checks
# ---------------------------------------------------------------------------
if command -v node >/dev/null 2>&1; then
  if node tests/check-skill.js "$ROOT"; then pass "JS snippets parse; evals.json shape is valid"; else fail "node checks failed (see output above)"; fi
else
  skip "JS snippet syntax and evals.json shape (node not found)"
fi

echo
if [ "$FAILS" -eq 0 ]; then echo "all checks passed"; else echo "$FAILS check(s) failed"; fi
[ "$FAILS" -eq 0 ]

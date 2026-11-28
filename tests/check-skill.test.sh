#!/bin/sh
# Behavior tests for tests/check-skill.js, the node-assisted checker that
# check-skill.sh runs against this repository. These cases run the same checker
# against throwaway document trees so its failure reporting is exercised, not
# just its success path over a clean tree.
#
#   sh tests/check-skill.test.sh
#
# Needs node (skipped otherwise) and POSIX sh.

set -u

HERE=$(cd "$(dirname "$0")" && pwd -P)
CHECKER="$HERE/check-skill.js"

if ! command -v node >/dev/null 2>&1; then
  echo "SKIP checker behavior tests (node not found)"
  exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT INT TERM

PASS=0
FAIL=0
CASE_DIR=""
OUT=""
STATUS=0

# A valid evals/evals.json: 20 unique evals with every required key, no legacy
# tool names, so the eval checks pass unless a case breaks them on purpose.
write_valid_evals() {
  mkdir -p "$CASE_DIR/evals"
  printf '{"evals":[' >"$CASE_DIR/evals/evals.json"
  i=1
  while [ "$i" -le 20 ]; do
    [ "$i" -gt 1 ] && printf ',' >>"$CASE_DIR/evals/evals.json"
    printf '{"id":"e%s","name":"eval-%s","prompt":"draw a card","expected_output":"ok","files":[]}' \
      "$i" "$i" >>"$CASE_DIR/evals/evals.json"
    i=$((i + 1))
  done
  printf ']}' >>"$CASE_DIR/evals/evals.json"
}

new_case() {
  CASE_DIR="$TMP/case-$1"
  mkdir -p "$CASE_DIR"
  write_valid_evals
}

# write_doc <path> reading the snippet body from stdin
write_doc() {
  mkdir -p "$(dirname "$CASE_DIR/$1")"
  cat >"$CASE_DIR/$1"
}

run_checker() {
  node "$CHECKER" "$CASE_DIR" >"$CASE_DIR/out" 2>&1
  STATUS=$?
  OUT=$(cat "$CASE_DIR/out")
}

ok() { PASS=$((PASS + 1)); echo "ok - $1"; }
not_ok() {
  FAIL=$((FAIL + 1))
  echo "not ok - $1"
  echo "  status=$STATUS"
  echo "$OUT" | sed 's/^/  /'
}

expect_ok() {
  if [ "$STATUS" -eq 0 ] && ! printf '%s\n' "$OUT" | grep -q '^FAIL '; then ok "$1"; else not_ok "$1"; fi
}
# expect_fail <name> <fragment of the expected FAIL line>
expect_fail() {
  if [ "$STATUS" -ne 0 ] && printf '%s\n' "$OUT" | grep '^FAIL ' | grep -qF -- "$2"; then ok "$1"; else not_ok "$1"; fi
}

# --- document snippet checks ------------------------------------------------

new_case clean
run_checker
expect_ok "a clean document tree passes with no findings"

new_case parse-error
write_doc doc.md <<'EOF'
# Doc

```js
if {
```
EOF
run_checker
expect_fail "an unparseable snippet is reported" "js snippet does not parse"

new_case unknown-property
write_doc doc.md <<'EOF'
```js
Insert(document, { type: "frame", bogusProperty: 1 });
```
EOF
run_checker
expect_fail "a property outside the pen schema is reported" 'uses property "bogusProperty" which the pen schema does not define'

new_case unbound-in-example
write_doc assets/examples/sample.md <<'EOF'
```js
Insert(document, { type: "frame", children: [someCardId] });
```
EOF
run_checker
expect_fail "an unbound id in an example is reported with the rebind hint" "uses an unbound name (someCardId is not defined)"

new_case symbolic-id-in-reference
write_doc references/recipes.md <<'EOF'
```js
Insert(document, { type: "frame", children: [someCardId] });
```
EOF
run_checker
expect_ok "reference recipes may use symbolic ids without binding them"

new_case rebind-without-print
write_doc SKILL.md <<'EOF'
```js
pos=FindEmptySpace({ width: 900, height: 400, padding: 80 })
```

```js
pos={ x: 0, y: 0 }
```
EOF
run_checker
expect_fail "rebinding coordinates without printing them is reported" "rebinds pos without Print(pos)"

new_case rebind-with-print
write_doc SKILL.md <<'EOF'
```js
pos=FindEmptySpace({ width: 900, height: 400, padding: 80 })
Print(pos)
```

```js
pos={ x: 0, y: 0 }
```
EOF
run_checker
expect_ok "a producer that prints its coordinates may be rebound later"

new_case placeholder-fence
write_doc doc.md <<'EOF'
```js
<Frame placeholder>
```
EOF
run_checker
expect_ok "placeholder fences are not treated as execute code"

# Schema 2.25: Update and Copy take `variant` to pick a variant of a `variants` node.
new_case variant-in-update
write_doc doc.md <<'EOF'
```js
Update("ID", { variant: { size: "md", state: "disabled" } });
```
EOF
run_checker
expect_ok "variant in Update is accepted (schema 2.25)"

new_case variant-in-copy
write_doc doc.md <<'EOF'
```js
Copy("ID", "ID2", { name: "CopyOfButton", variant: { size: "md" } });
```
EOF
run_checker
expect_ok "variant in Copy is accepted (schema 2.25)"

# Schema 2.25: a note does not extend Reusable; the runtime answers "/reusable unexpected property".
new_case reusable-on-note
write_doc doc.md <<'EOF'
```js
Insert(document, { type: "note", name: "N", content: "x", reusable: true });
```
EOF
run_checker
expect_fail "reusable on a note is reported (schema 2.25)" 'uses property "reusable" which the pen schema does not define for type note'

# Schema 2.25: slot belongs to frame only; the runtime rejects it on a variants node.
new_case slot-on-variants
write_doc doc.md <<'EOF'
```js
Insert(document, { type: "variants", name: "Button", reusable: { size: ["md"] }, slot: [] });
```
EOF
run_checker
expect_fail "slot on a variants node is reported (schema 2.25)" 'uses property "slot" which the pen schema does not define for type variants'

# The root .pi/ holds local, gitignored skills that do not ship (.gitignore: /.pi/).
new_case root-pi-ignored
write_doc .pi/skills/local/SKILL.md <<'EOF'
```js
if {
```
EOF
run_checker
expect_ok "a document under the root .pi/ is not checked"

new_case nested-pi-checked
write_doc references/.pi/doc.md <<'EOF'
```js
if {
```
EOF
run_checker
expect_fail "a document under a nested .pi/ is still checked" "js snippet does not parse"

# --- evals/evals.json checks -------------------------------------------------

new_case evals-invalid-json
printf 'not json' >"$CASE_DIR/evals/evals.json"
run_checker
expect_fail "invalid evals.json is reported" "evals/evals.json is not valid JSON"

new_case evals-duplicate-ids
printf '{"evals":[{"id":"a","name":"n","prompt":"p","expected_output":"o","files":[]},{"id":"a","name":"m","prompt":"p","expected_output":"o","files":[]}]}' \
  >"$CASE_DIR/evals/evals.json"
run_checker
expect_fail "duplicate eval ids are reported" "duplicate ids"

new_case evals-missing-key
mkdir -p "$CASE_DIR/evals"
printf '{"evals":[' >"$CASE_DIR/evals/evals.json"
i=1
while [ "$i" -le 20 ]; do
  [ "$i" -gt 1 ] && printf ',' >>"$CASE_DIR/evals/evals.json"
  if [ "$i" -eq 20 ]; then
    printf '{"id":"e%s","name":"eval-%s","prompt":"p","files":[]}' "$i" "$i" >>"$CASE_DIR/evals/evals.json"
  else
    printf '{"id":"e%s","name":"eval-%s","prompt":"p","expected_output":"o","files":[]}' "$i" "$i" >>"$CASE_DIR/evals/evals.json"
  fi
  i=$((i + 1))
done
printf ']}' >>"$CASE_DIR/evals/evals.json"
run_checker
expect_fail "an eval missing a required key is reported" "lacks expected_output"

new_case evals-legacy-name
mkdir -p "$CASE_DIR/evals"
printf '{"evals":[' >"$CASE_DIR/evals/evals.json"
i=1
while [ "$i" -le 20 ]; do
  [ "$i" -gt 1 ] && printf ',' >>"$CASE_DIR/evals/evals.json"
  if [ "$i" -eq 1 ]; then
    printf '{"id":"e1","name":"legacy","prompt":"use batch_design","expected_output":"o","files":[]}' >>"$CASE_DIR/evals/evals.json"
  else
    printf '{"id":"e%s","name":"eval-%s","prompt":"p","expected_output":"o","files":[]}' "$i" "$i" >>"$CASE_DIR/evals/evals.json"
  fi
  i=$((i + 1))
done
printf ']}' >>"$CASE_DIR/evals/evals.json"
run_checker
expect_fail "an eval naming an obsolete tool is reported" "names an obsolete tool or property"

new_case evals-legacy-translation-allowed
mkdir -p "$CASE_DIR/evals"
printf '{"evals":[' >"$CASE_DIR/evals/evals.json"
i=1
while [ "$i" -le 20 ]; do
  [ "$i" -gt 1 ] && printf ',' >>"$CASE_DIR/evals/evals.json"
  if [ "$i" -eq 1 ]; then
    printf '{"id":"e1","name":"legacy-prompt-translation","prompt":"translate this batch_design call","expected_output":"o","files":[]}' >>"$CASE_DIR/evals/evals.json"
  else
    printf '{"id":"e%s","name":"eval-%s","prompt":"p","expected_output":"o","files":[]}' "$i" "$i" >>"$CASE_DIR/evals/evals.json"
  fi
  i=$((i + 1))
done
printf ']}' >>"$CASE_DIR/evals/evals.json"
run_checker
expect_ok "the legacy-prompt-translation eval may name obsolete tools"

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]

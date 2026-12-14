# Tests

Lightweight, dependency-free checks for the parts of this skill that a script can verify: the MCP server resolver and the shipped documents.

```sh
sh tests/run.sh                    # everything
sh tests/pen-server.test.sh     # resolver only
sh tests/check-skill.sh            # links, inventories, obsolete tool calls, snippets, evals shape
sh tests/check-skill.test.sh       # checker behavior on throwaway fixture documents
```

Requirements: POSIX `sh`, `grep`, `sed`, `awk`, `find`, `mktemp`. `check-skill.sh` also uses `node` for two checks (JavaScript snippet syntax and the shape of `evals/evals.json`) and prints `SKIP` for them when `node` is missing. Nothing is installed and no network or Pen app is needed.

## `pen-server.test.sh`: resolver behavior

Runs `scripts/pen-server.sh` against throwaway filesystem fixtures with a faked `uname` and a private `PATH`, so the host's real Pen install can never leak in. The `PEN_MCP_FS_ROOT` variable (a test seam documented in the script header) points the resolver's absolute search roots at the fixture. It covers:

- Linux x86_64 and aarch64: packaged install under `/opt/pen-dev`, a running AppImage mount, a tarball found through a `pen-dev` launcher symlink in a path with spaces
- macOS arm64 and x86_64: `Pen.app` and legacy `Pencil.app`, in `/Applications` and `~/Applications`
- ambiguity: two distinct installs are reported, never silently picked; one install reached by two rules counts once
- wrong architecture, non-executable files, and the npm CLI's `pen` launcher are never selected
- unsupported architectures and operating systems are rejected, not mapped to x64
- the `PEN_MCP_SERVER` override, including an invalid override and an override on an unsupported architecture
- argument forwarding, including arguments with spaces

Set `PEN_SERVER_SCRIPT=/path/to/other/pen-server.sh` to run the same cases against another copy of the resolver, for example to confirm the new cases fail against an older version.

These tests use fixtures, not a real installation. Checking a real machine means running `sh scripts/pen-server.sh --help` and reading what it prints.

## `check-skill.sh`: documents and contracts

- Frontmatter: name, description length, `metadata.version` matching the latest CHANGELOG release, the old `pencil-design` name confined to history, and that `disable-model-invocation` is not set
- Relative markdown links and backtick resource paths resolve
- Every reference, example, and template appears in `SKILL.md` or `assets/README.md`
- No obsolete tool names outside `CHANGELOG.md` and the labelled `references/legacy-tool-migration.md`
- No obsolete property vocabulary inside code blocks (old icon, fill, stroke, and `Generate` shapes)
- No machine-specific home paths anywhere
- The resolver has no installer, runtime, or client dependency
- Every `js` snippet that is real `execute` code parses, and is run once against stubs of the `execute` API in a fresh context. That rejects node properties the pen schema does not define (a mangled `context`, `alignSelf`, `role`) and `justifyContent` or `alignItems` values outside the schema's enums (`space-between`, `stretch`), and, for examples and `SKILL.md`, ids used without being bound in the same snippet (bindings do not survive between `execute` calls)
- No document claims that bindings persist across calls
- `evals/evals.json` is valid, ids are unique, and obsolete tool names appear only in the one eval that feeds a legacy snippet to the agent on purpose

Adding a deliberate mention of an obsolete name belongs in the migration file. Do not loosen a check to make a document pass; fix the document.

## `check-skill.test.sh`: checker behavior

Runs `tests/check-skill.js` itself against throwaway document trees so its failure reporting is exercised, not just its success path over this clean repository. It covers: unparseable snippets, properties outside the pen schema, unbound ids in examples (symbolic ids stay allowed in `references/`; `Selection`, `ReadAsset`, `WriteAsset`, and `EditAsset` are known functions), the coordinate-handoff guard (a `FindEmptySpace` producer that never `Print`s its result is rejected; one that prints may be rebound by a later `pos={ x: ..., y: ... }`), placeholder fences being skipped, the desktop 2.0.0 forms (a node other than a page inserted into `document` and a `FindEmptySpace` call without a page or node id are rejected; a page with a property it does not have is rejected, also in an `Update` of a page made in the same snippet; `layoutIncludeStroke`, which the published schema 2.26 no longer lists, is rejected), the layout enums (`justifyContent` and `alignItems` values outside the schema are rejected, schema values accepted), and `evals/evals.json` validation (invalid JSON, duplicate ids, missing keys, obsolete tool names outside the legacy-translation eval). Needs `node`; prints `SKIP` without it.

## What these tests do not do

- They do not talk to a Pen server, so they cannot confirm that a snippet's API calls, property names, or library component ids are accepted by the current app. Smoke-test snippets on a scratch document in a running desktop app.
- They do not run the evals in `evals/`. Those are agent-driven, need a live session, and need a human to review the rendered design in the app. See `evals/README.md`.
- They cannot judge design quality.

Coordinate handoffs between example snippets must print the `FindEmptySpace` result before a later call rebinds it. The checker rejects silent producers, because assignments do not expose values in MCP responses.

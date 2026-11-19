# Changelog

All notable changes to this skill are documented here. It was published as `pencil-design` until v1.0.1 and is `pen-design` from v2.0.0.

## [Unreleased]

### Changed

- **Breaking for old prompts and notes:** the document parameter on `execute`, `browser`, `spawn_agents`, and `save` is `uri` (a `file://` URI) as of desktop 1.2.23; it was `filePath` on the 2.0.0 baseline (1.2.15). A comparison of the release files points to 1.2.22 as the first build with `uri`; only 1.2.23 was inspected. Replace `filePath` with `uri` in saved prompts and snippets. `SKILL.md`, the references, every worked example, and the evals now say `uri`.
- Baseline moved to pen.dev desktop 1.2.23 and `@pen.dev/cli` 0.3.16, checked by static inspection of the installed app and the CLI tarball plus a live `get_app_state`, `save`, and `execute` schema check; see `README.md` for what was not verified.
- Entry protocol: call `start_task` first when the live tool list shows it (present in 1.2.23 according to the bundled tool schema, not confirmed live). The tool table adds `start_task`, `save` (hidden with `-disable_save_tool`), the `execute` `description` label, and `import_website` as host-dependent.
- No document open: asking the user stays the default; an agent with desktop-control tools and the user's permission may create a document itself with New > New File. Records the 1.2.23 error text.
- Schema 2.22: `prompt` and `context` node types are gone and `note` has only `content` and `color`; `browser` nodes may sit under `document` or a top-level frame. The snippet checker's `note` property list follows the schema.
- `execute` API: `Export` adds `svg` and `ExportOptions`; `Generate` adds the `vectorize-image`, `remove-background`, and `replace-background` transforms, fails when signed out, and returns `pencil://deferred-generation/...` urls at the image limit.
- Runtime guide list matches the 1.2.23 bundle (`code-website.md`, `competitive-research.md`, `recruiting-profiles.md`, `sitemap.md`, `travel-plan.md`, `guide/make-website-responsive.md`, `guide/add-stacked-animations.md`, `guide/whiteboard-example.md`).
- `references/pen-cli.md`: `--agent` takes `claude`, `codex`, or a Pi provider (`google`, `xai`, `openrouter`) instead of `gemini`; `--export-type` adds `svg`; adds `--custom`, `PEN_CURSOR_HTTP1`, and provider API keys. `references/clients.md` lists `-disable_save_tool` and notes that the app can register a `pencil` server entry itself.

## [2.0.0] - 2026-10-04

### Renamed

- **Breaking:** the skill is now `pen-design` (was `pencil-design`). Reinstall with `npx skills add edxeth/pen-design`, remove the old `pencil-design` install, and invoke it as `/skill:pen-design` in Pi. The repository moved from `edxeth/pencil-design` to `edxeth/pen-design`.
- Renamed `scripts/pencil-server.sh` to `scripts/pen-server.sh`, `references/pencil-cli.md` to `references/pen-cli.md`, and `tests/pencil-server.test.sh` to `tests/pen-server.test.sh`. Update any client config that points at the old script path. The resolver's diagnostics now start with `pen-server:`, and the test override variable is `PEN_SERVER_SCRIPT` (was `PENCIL_SERVER_SCRIPT`). Resolver behavior is otherwise unchanged.
- Client docs use `pen` as the example MCP server key (tool names such as `mcp__pen__execute` and `pen_execute`). The key is arbitrary: an existing `pencil` registration keeps working, and only the tool-name prefix differs.
- Product prose in the references says Pen instead of Pencil. Legacy names that the vendor still uses stay as they are: `Pencil.app` discovery, `~/.pencil/`, `pencil:` library URIs, and the deprecated `@pencil.dev/cli` package.
- The suggested alternative folder for design-system docs is `.pen-design/design-system/` (was `.pencil/design-system/`).

### Added

- A tested-version baseline in `README.md` (desktop app 1.2.15, `@pen.dev/cli` 0.3.10, Node 22.19+ for the CLI only), with instructions for checking versions and handling a mismatch. It is a reference point, not a compatibility guarantee.
- `metadata.version` in the `SKILL.md` frontmatter.

### Changed

- **Breaking for old prompts and notes:** the skill now targets the MCP surface verified on pen.dev desktop 1.2.15 (`get_app_state`, `read_skill`, `execute`, `get_style`, `browser`). The older tools (`batch_design`, `batch_get`, `get_editor_state`, `get_guidelines`, `get_screenshot`, `get_variables`, `set_variables`, `snapshot_layout`, `export_nodes`, `export_html`, `find_empty_space_on_canvas`, `search_all_unique_properties`, `replace_all_matching_properties`) are no longer exposed. Their jobs now live inside `execute`. `references/legacy-tool-migration.md` explains the mapping.
- `SKILL.md` starts every task with runtime discovery (tool list, `get_app_state`, `read_skill` for `pen-schema.md` and `execute.md`) instead of assuming a frozen API, requires naming the target `filePath` before the first write, and keeps the live-canvas, small-visual-chunks, screenshot-after-each-chunk workflow.
- Removed `disable-model-invocation` from `SKILL.md` so the routing description can select the skill automatically. Use `/skill:pen-design` in Pi to force it.
- Replaced `references/mcp-tools.md`, `references/batch-design-grammar.md`, and `references/pen-schema.md` with `references/runtime-tools.md` (entry protocol, `execute` contract, file targeting, no-document handling, recipes) and `references/execute-cheatsheet.md` (property vocabulary that changed, layout traps, chunking cadence). The schema and API are read from the connected server, not copied.
- Rewrote every reference, worked example, and eval to the current vocabulary: `content` for text, `icon` nodes (`library` + `icon`), `stroke` + `strokeWidth`, plain color fills, `Generate(type, nodeId, prompt)`, `SetVariables`/`GetVariables`, `FindEmptySpace`, `TakeScreenshot`, themed values on variables rather than node properties, slot filling with `Replace`. Fixed padding order to `[vertical, horizontal]`, removed unsupported properties (`fontFeatureSettings`, stroke offset, animation), and rebuilt the donut chart on `innerRadius`.
- Libraries and token handling: the skill no longer edits `imports` or the document root. Libraries are attached by the user in the app (Libraries tab). Existing variables are always read before `SetVariables`, which never gets `replace: true` unprompted. The documentation conflict about component refs across files is recorded in `references/runtime-tools.md`.
- No-document and wrong-target cases are handled explicitly: stop, tell the user which file is active, and ask them to open or create one in the app. No CLI fallback and no file-tool writes.
- `references/pen-cli.md` now matches `@pen.dev/cli` 0.3.10 (Node 22.19+, `PEN_CLI_KEY` and `PEN_AGENT_API_KEY`, `--prompt-file` attaches files, `--library`, `pen codex-login`, `--tasks` stops after the first task). Headless use stays explicit-only; the agent never logs in or starts a prompt-driven run unprompted.
- `references/clients.md` (new) separates client wiring from the skill: Pi's built-in MCP (`~/.pi/agent/mcp.json`, `exposure`) versus `pi-mcp-adapter` (`~/.pi/agent/mcp-adapter.json`, `directTools`), plus Codex and Claude Code notes and tool-name prefixes.
- `scripts/pen-server.sh` resolves the desktop app's MCP server for Linux packaged installs (`/opt/pen-dev`), tarballs (via the `pen-dev` launcher), and AppImage mounts, and for macOS `Pen.app` and legacy `Pencil.app`. It rejects unsupported architectures and operating systems instead of defaulting to x64, reports zero or several distinct installs instead of picking one by directory order, ignores the npm CLI's `pen` and bundled server, and accepts an explicit `PEN_MCP_SERVER` override.
- Aligned inventories with what ships: `assets/design-system/README.md` and `CUSTOMISING.md` distinguish shipped templates from core files you create, dangling links to non-shipped core templates became plain project-file references, and `SKILL.md` indexes every reference, example, and template.
- Evals: rephrased for the current tool surface, cadence, and shipped templates. Added eval 20 (no document open), 21 (headless only when explicit), and 22 (translating a legacy tool snippet). `evals/README.md` now separates the static tests from the visual agent evals.
- `README.md` documents installation, connecting the app, and verification.

- Bindings are documented as valid within one `execute` call only (observed on desktop 1.2.15 through a normal MCP client); every continuing example snippet rebinds ids and coordinates at its top. Added a caveat that `Get` bounds can disagree with screenshots on that build and that screenshots take precedence.
- Example fixes: restored `context` in the mobile example, removed `alignSelf` and a top-level `role`, corrected the Compose backdrop to the remaining 86px, filled the Billing form through a replaced slot frame, and added a screenshot of the affected subtree to each visual chunk in the settings, component deep-dive, and component-variants examples.

### Added

- `assets/examples/example-scaffold-system.md`, a worked example of scaffolding `design-system/` (ask first, copy matching shipped templates without overwriting, draft core files from the live document).
- `references/runtime-tools.md`, `references/execute-cheatsheet.md`, `references/clients.md`, `references/legacy-tool-migration.md`.
- `tests/`: `pen-server.test.sh` (resolver behavior with fixtures), `check-skill.sh` and `check-skill.js` (links, inventories, frontmatter, obsolete tool calls, machine paths, JavaScript snippet syntax, evals shape), `run.sh`, and `README.md`. No dependencies beyond POSIX tools; `node` is optional.

### Removed

- Links to `references/gemini-tools.md` and `references/copilot-tools.md`, which never existed.

## [1.0.1] - 2026-07-20

### Fixed

- Broadened the Linux Desktop MCP resolver to search all AppImage mount roots, including Pen mounts.
- Added `Pen.app` and legacy `Pencil.app` locations to the macOS resolver.
- Updated resolver diagnostics to identify the pen.dev desktop app and its legacy name.

### Changed

- Made `pen.dev`, `@pen.dev/cli`, and `pen` the canonical product, package, and CLI names.
- Updated the skill references to use `docs.pen.dev` and the current `@pen.dev/cli` 0.3.0 package.
- Documented compatibility for the older `@pencil.dev/cli` package and `pencil` CLI alias.
- Preserved the `pencil-design` install name, `pencil` MCP server key, and `~/.pencil` configuration paths.

## [1.0.0] - 2026-06-25

- Initial release of the `pencil-design` skill for designing and editing `.pen` files through the Pencil MCP server.

[Unreleased]: https://github.com/edxeth/pen-design/compare/v2.0.0...HEAD
[2.0.0]: https://github.com/edxeth/pen-design/compare/v1.0.1...v2.0.0
[1.0.1]: https://github.com/edxeth/pen-design/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/edxeth/pen-design/releases/tag/v1.0.0

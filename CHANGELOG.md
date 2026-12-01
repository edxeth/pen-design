# Changelog

All notable changes to this skill are documented here. It was published as `pencil-design` until v1.0.1 and is `pen-design` from v2.0.0.

## [Unreleased]

### Added

- `references/runtime-tools.md` § Pages: from desktop 2.0.0 (schema 2.26) a document holds pages. `document` holds only `page` nodes, every other node sits on a page, a new document's first page has the id `"page"`, `get_app_state` marks the active page, `Pages()` lists them, and `TakeScreenshot` and `Export` accept a page id. Work on the active page unless the user names another page or something that is only on another page; you cannot switch the page the user sees.
- `references/runtime-tools.md`: the `comments` tool (list, reply, resolve, reopen, create; posts carry an `[AI] ` prefix under the user's name), `pageId` on the `browser` actions `import-to-canvas` and `screenshot-to-canvas`, and `guide/charts.md` in the runtime guide list.
- `references/execute-cheatsheet.md`: a Pages row in the property table, and layout rules from the 2.0.0 guides: which children count for `fit_content`, a pixel `height` on table rows, pinning a footer with a `fill_container` wrapper, `theme` as the one property that applies to a subtree, no line limit or ellipsis on text, `resolveInstances: true` for a visitor that must enter instances, and distinct names for a frame and its text.
- `tests/check-skill.js`: a node other than a page inserted into `document`, a `FindEmptySpace` call without a page or node id, a page given a property it does not have (in `Insert`, or in `Update` or `Copy` of a page made in the same snippet), and `layoutIncludeStroke`, which the published schema 2.26 no longer lists (the 2.0.0 app accepts it without effect), are reported. `tests/check-skill.test.sh` covers them.

### Changed

- **Breaking for old prompts and notes:** every snippet uses the desktop 2.0.0 forms. `FindEmptySpace(nodeId, { width, height, direction, padding })` takes the page or a top-level node first and returns `{ x, y, parentId }`; a top-level frame is inserted into that `parentId` or into the page id, not into `document`; `TakeScreenshot(["document"])` became `TakeScreenshot([pageId])`. On desktop 2.0.0 the older forms fail (`First argument of FindEmptySpace must be the id of a page...`, `Only pages can be children of the document...`), shown on a scratch document. Desktop builds before 2.0.0 and CLI 0.3.19 still take `FindEmptySpace({ ..., nodeId })` and insert into its optional `parentId` or into `document` (`references/pen-cli.md`, `references/legacy-tool-migration.md`). Changed in `SKILL.md`, `references/runtime-tools.md`, `references/execute-cheatsheet.md`, `references/extract.md`, `references/chart-anatomy.md`, and the worked examples in `assets/examples/`.
- Snippet names: `pageId` is now the id of the document page, and a top-level frame is `screenId` (`screen` in the examples), in `references/runtime-tools.md`, `references/execute-cheatsheet.md`, `references/color-and-contrast.md`, `references/extract.md`, `references/finalise.md`, and the examples that used `page` for a frame.
- Baseline moved to pen.dev desktop 2.0.0; `@pen.dev/cli` stays at 0.3.19, whose bundled docs and engine no longer match the desktop's. Verified from the tool list, the tool schemas, the bundled docs, and the page calls on a scratch document in an isolated 2.0.0 instance; see `README.md` for what was not verified.
- `SKILL.md`: the entry protocol picks the page as well as the document; `Pages` joins the function list; `Generate` is skipped when `get_app_state` lists it as unavailable under `Capabilities`; the populated-canvas rule gives both `FindEmptySpace` forms; a pointer for review comments.
- `references/execute-cheatsheet.md`: "Document root hygiene" is "Page hygiene"; `placeholder: false` is set once the frame's checks show no problems; components go where the document keeps them or above the screens.
- `references/runtime-tools.md`: the tool table is the 2.0.0 list (7 default tools). `references/clients.md`: the 2.0.0 server flags, unchanged from 1.2.27.
- `references/code-handoff.md`: the default scope is the top-level screen frames of the active page; previews go at the root of the screen's page.
- `references/pen-cli.md`: CLI 0.3.19 runs the API of before desktop 2.0.0 (schema 2.25, no pages, one-object `FindEmptySpace`), shown headless, and cannot read a document saved by desktop 2.0.0 (`Unsupported file format: 2.26`; it opens an empty document instead).
- `tests/check-skill.test.sh`: the fixtures of the older cases insert into a node id and call `FindEmptySpace` with a page id, because the checker now reports the older forms.

## [2.2.0] - 2026-11-28

### Added

- `references/execute-cheatsheet.md` § Variants: the `variants` node (axes in `reusable`, variants as components with axis-value `reusable` objects, first match in document order, inserted with its first variant), `variant` on a `ref`, `Update(id, { variant })` with overrides carried by part name, nested switches through `descendants`, and `resolveInstances: true` to read the resolved variant. The property table adds `strokeDash`, `reusable` on most node types (schema 2.25), and a Variants row.
- `references/runtime-tools.md`: `pr-review.md` in the runtime guide list; opt-in tools `start_task` (`-enable_start_task`), `spawn_agents`, and `open_canvas` (`-enable_open_canvas`) in their own table.
- `references/color-and-contrast.md`: Pen's runtime palette rule (a small palette; no beige, cream, sand, or paper backgrounds, purple-to-blue gradients, neon cyan, glows, or frosted glass unless requested or on brand), with one precedence: the user's direction and brand, then that rule, then this skill's palette references. A warm neutral family needs a reason from the user's direction or brand; a product category alone is not one. `references/colour-palettes.md` points to it, its "When in doubt" recipes for SaaS marketing, patient healthcare, DTC fashion, long-form publishing, hospitality, and fitness start from a cool neutral and use Stone or Sand only when the user or brand asks for warmth, and Zinc is listed as a slightly cool grey.

### Changed

- **Correction to v2.1.0:** v2.1.0 said `start_task` was present in desktop 1.2.23. It was not: the 1.2.23 server lists only the six default tools and has no flag for `start_task`, so a prompt or script that called it unconditionally already failed on the v2.1.0 baseline. From 1.2.24 the tool is opt-in: the server lists it only when started with `-enable_start_task`, and 1.2.27 keeps that. Call it only when the live tool list shows it, as entry protocol step 2 says, and do not add the flag on your own. Its schema requires `skills` and `type` (`chat`, `new`, `existing`, or `browser`), not only `skills`; this skill passes `type: "existing"` with the active document's `canvasUri`.
- `start_task` gets the document's `canvasUri` from the file the user named, or else from `get_app_state`, the one call allowed before it.
- `references/colour-palettes.md`: the neutral-family "When to use" column names fits, not reasons; a warm family still needs the user's direction or brand.
- Baseline moved to pen.dev desktop 1.2.27 and `@pen.dev/cli` 0.3.19: live tool list, `get_app_state`, and variants, `variant` switching, `strokeDash`, and a relative `browser` url on a scratch document in the running app and headless; see `README.md` for what was not verified. Schema mentions say 2.22 onward; 1.2.27 ships schema 2.25.
- Components and states are taught as `variants` nodes, the runtime's structure for sizes, states, and tones: `references/states.md` (a `state` axis on a `variants` node or a `state` theme axis; sibling state frames only in files from builds before 1.2.24), `references/interaction-design.md`, `references/composition-patterns.md` (a `tone` axis; consumers `ref` the `variants` node with `variant`), `references/component-anatomy.md`, `references/fortify.md` (the two state options named as in `states.md`), `references/trim.md` (a skeleton is the `loading` variant), and `assets/examples/example-component-variants.md` (the Button family is one `variants` node; states stay on the theme axis).
- `SKILL.md`: components are instantiated with `variant` when they are a `variants` node; `Generate` runs in the background, so start it early and still never redraw or regenerate it; the final report names frames, states, and notes in backticks exactly as the document names them.
- `references/runtime-tools.md`: the tool table is the 1.2.27 live list. The bindings note records that on 1.2.27 globals carried over between calls and even between server processes, so the scope is shared by every client; the rebind rule stays. Pen's chat-link rule (`[Title](#nodeId)`) applies only to replies shown in Pen's own chat. The token bootstrap surface is `#FAFAFA` instead of the cream `#FAFAF7`.
- `references/code-handoff.md`: reading `variants` and the `variant` each instance resolves to; a preview `browser` url may be relative to the `.pen` document.
- `references/clients.md` lists the 1.2.27 server flags. `references/pen-cli.md` names CLI 0.3.19; its flags match `pen --help` unchanged.
- `assets/examples/example-form-flow.md` and `assets/examples/example-marketing-page.md`: the final reports name their frames in backticks.
- `tests/check-skill.js`: the schema inventory accepts `strokeDash` and `variant` (on `Update` and `Copy`), checks `variants` nodes, and accepts `reusable` only on the node types that extend `Reusable` in schema 2.25, so `reusable` on a `note` is reported. `tests/check-skill.test.sh` covers these cases.
- `tests/check-skill.sh` and `tests/check-skill.js` skip the root `.pi/` folder, which `.gitignore` now excludes: local Pi project files there are never shipped.

### Fixed

- `assets/examples/example-component-variants.md`: the loading state no longer claims to keep a hugging button's width; the example fixes the width first.
- `assets/examples/example-component-variants.md`: `btn-opacity` is `100` and `50`, not `1` and `0.5`. A number variable bound to `opacity` is read as a percentage, so the old values rendered every button at 1% opacity (CLI 0.3.16 and 0.3.19, headless); the example now says so.

## [2.1.0] - 2026-11-28

### Added

- `references/code-handoff.md`: building or handing off a `.pen` design in code. Step 0 reads Pen's runtime guide (`code-website.md` for a website, `guide/code.md` otherwise). The build reads the design through the Pen tools without editing it, exports each frame as PNG at scale 1 to a scratch folder, maps values onto the project's tokens and components (tokens from the design variables only in a project without a token system; rounded values and same-role deviations listed; one batch of questions for rounding past 2px, an off-token colour, another font or icon library, or an unmatched variable; no new token, variant, package, or arbitrary value), builds only the drawn frames, breakpoints, states, and `variants`, lets an undrawn breakpoint reflow without a designed layout, compares the render with the PNGs or says it is unverified, and reports the rows that do not match plus unwired data and domain conflicts. When the reader of the file does not write the code, it does steps 0 to 2 and writes a handoff with the document URI, frame ids, per-element values, copy, icons, image assets, states, and the step-2 mapping; the builder follows steps 3 to 5.
- Eval 23 (`code-handoff-from-pen`).

### Changed

- **Breaking for old prompts and notes:** the document parameter on `execute`, `browser`, `spawn_agents`, and `save` is `uri` (a `file://` URI) as of desktop 1.2.23; it was `filePath` on the 2.0.0 baseline (1.2.15). A comparison of the release files points to 1.2.22 as the first build with `uri`; only 1.2.23 was inspected. Replace `filePath` with `uri` in saved prompts and snippets. `SKILL.md`, the references, every worked example, and the evals now say `uri`.
- `SKILL.md` shrank from 619 lines and 12,379 words to 118 lines and 2,937 words (clean tree, without a locally added frontmatter line). It keeps names and runtime, the entry protocol, the discipline rules as short rules, the default workflow, `execute` essentials, the screenshot loop, failure modes, and a load-when index. The rest moved into existing references: colour defaults to `references/color-and-contrast.md`, typography defaults to `references/typography.md`, the breakpoint table, elevation, nested radius, and optical tweaks to `references/layout.md`, the AI-tell list to `references/distinctiveness-checklist.md` § AI tells, metadata keys and annotation notes to `references/file-architecture.md`, `.lib.pen` mechanics to `references/composition-patterns.md`, structural debugging to `references/execute-cheatsheet.md`, and microcopy defaults to `references/microcopy.md`. Dropped: the self-critique gate and the token bootstrap snippet, which references already held; the two-screenshot worked edit, as redundant with the screenshot loop; and `execute` mechanics that Pen's own `execute.md` and `pen-schema.md` state. Cross-references that named removed `SKILL.md` sections, including the example and eval strings, now name the new homes.
- Rules kept in short form after the trim: a quick sketch goes from step 1 to step 5; a big screen and a populated canvas are separate branches; `context` covers every non-trivial node and is backfilled in the call that touches the node; the Cover's `context` text is required (`references/file-architecture.md`); sizes prefer number tokens; the direction names motion personality; a named style archetype is loaded with `get_style({ name })`, then with `params` when it asks for them; libraries are asked about only when app state leaves it unclear; user-named breakpoints override the canonical ones and desktop-only needs a reason; export asks for format and destination; `Generate` results are never regenerated; icon libraries use the exact `Material Symbols` names; a greenfield style goes to the project's `design-system/visual-style.md`, never the packaged template.
- `references/runtime-tools.md`: the export recipe covers deliverables only.
- `references/font-pairings.md` and `references/colour-palettes.md` record choices in the project's `design-system/visual-style.md`, not the packaged template.
- The description starts with a verb, adds building or handing off a .pen design as code, and keeps the clause for casual phrasing.
- The typography default no longer pairs Cabinet Grotesk with Fraunces, which `references/typography.md` lists as a reflex pair.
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

[Unreleased]: https://github.com/edxeth/pen-design/compare/v2.2.0...HEAD
[2.2.0]: https://github.com/edxeth/pen-design/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/edxeth/pen-design/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/edxeth/pen-design/compare/v1.0.1...v2.0.0
[1.0.1]: https://github.com/edxeth/pen-design/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/edxeth/pen-design/releases/tag/v1.0.0

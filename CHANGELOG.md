# Changelog

All notable changes to this skill are documented here. It was published as `pencil-design` until v1.0.1 and is `pen-design` from v2.0.0.

## [Unreleased]

## [2.6.0] - 2026-12-23

### Added

- `references/runtime-tools.md` § Parallel agents, `SKILL.md` step 5: several agents can use one app at the same time, each in its own file. While other agents use the app and the user names no file, an agent no longer takes the active document, because focus moves when any agent opens a file. Overlapping `execute` calls on one file fail now and then; the error and its fix are in the common failures.
- `references/iconography.md`: `Generate("icons")`, Pen's new way to draw a matching set of custom icons.
- `AGENTS.md`: rules for maintaining this skill. It has to work the same on the official Pen app and on modified builds.
- `evals/evals.json`: three cases, for library ids with an alias prefix, for editing a component without losing data, and for a Pen build that runs under another app name.

### Changed

- `references/runtime-tools.md`: `open_document` is now the way to create a file where it is listed; `execute` on the new file was run on desktop 2.0.4. `close_document` was run too: save first, because it once dropped an edit to a new file without refusing.
- Baseline moved to pen.dev desktop 2.0.6 and `@pen.dev/cli` 0.3.26 (from 2.0.4 and 0.3.24). Tools, server flags, and schema version are unchanged; the bundled guides changed. See `README.md` for what was not verified.
- `references/runtime-tools.md` § Component refs across files, `SKILL.md`, `references/extract.md`: the docs of 2.0.6 settle that a `ref` can point at a component of an imported library, with the import's alias as a prefix (`ui:button`). The agent still tries one first.
- `references/component-anatomy.md`: fill a slot by inserting into it, not by replacing it, because a replacement drops the slot's size, padding, and layout. The component, settings, and pricing examples do the same.
- `references/code-handoff.md`: every build reads `guide/code.md`, which now holds the table from `.pen` properties to CSS.
- `SKILL.md`, `references/runtime-tools.md`: with no document open, desktop 2.0.4 answers `get_app_state` with `No document is open`, not an error.
- `references/mobile-patterns.md`: of Pen's icon libraries only `phosphor` has filled icons; with another one, the active tab is marked by colour and a highlight shape.
- `references/execute-cheatsheet.md`: a script node takes the schema version that the connected server's `pen-schema.md` gives, not the old `@schema 2.11`.

### Fixed

- **Correction to v2.5.0:** `SKILL.md`, `references/runtime-tools.md`, `references/legacy-tool-migration.md`: `execute` globals are not shared by every client of the app. On desktop 2.0.4 they are kept per document and client name. The rebind rule stays.
- `assets/examples/example-import-library.md`, `references/legacy-tool-migration.md`: they named `guide/design-system.md`, which desktop 2.0.6 no longer ships; now `guide/components.md`, which older versions have too.
- The dashboard, marketing, and onboarding examples and `references/chart-anatomy.md` combined `gap` with `space_between`, which ignores `gap`, so bars and footer columns could touch.
- `references/typography.md`: Pen lists `underline`, `strikethrough`, and `href` on text but neither draws nor saves them.

## [2.5.0] - 2026-12-17

### Changed

- Baseline moved to pen.dev desktop 2.0.4 and `@pen.dev/cli` 0.3.24 (from 2.0.3 and 0.3.23). Verified from the desktop server's tool list, tool schemas, and flags with no app running, from the bundled docs of both, and from headless `save()` runs; every headless `execute` call stopped at the pen.dev plan's usage limit. See `README.md` for what was not verified.
- `references/runtime-tools.md`: desktop 2.0.4 lists two new default tools, `open_document` (opens or creates a document and returns its uri) and `close_document` (refuses with unsaved changes), described from their schemas. In a smoke run `open_document` created a new file (and failed with `ENOENT` while the folder was missing); opening an existing file and `close_document` have not been run, so the entry protocol still passes the target's `uri` to `execute` and creates an empty file first. The `start_task` and `import_website` notes hold for 2.0.4 too.
- `references/legacy-tool-migration.md`: the `open_document` row no longer says the tool never existed; desktop 2.0.4 lists it, and the row points to the entry protocol.
- `tests/check-skill.sh`, `tests/check-skill.js`: `open_document` is no longer reported as an obsolete tool name, because desktop 2.0.4 lists it.
- `references/runtime-tools.md`: recovering an unreachable app works on macOS and with any Pen build. The socket is `pencil-<name>.sock` for the server's `--app` name (the 2.0.4 servers build it as `pencil-%s.sock`), so the agent no longer assumes the stock `desktop` app. macOS gets its own steps from the 2.0.4 macOS release: start with `open -a Pen` and stop hard with `pkill -9 -x Pen`, never `open -n`. When the launcher starts a build with another app name, the agent tells the user which socket appeared and lets them choose. It does not change the config itself. `SKILL.md` failure 1 and `references/clients.md` say the same in short.
- `references/runtime-tools.md`: the common failures name the pen.dev plan's usage-limit error, seen on desktop 2.0.4 from `read_skill` while `get_app_state` and `open_document` still worked; the agent tells the user and stops.
- **Breaking for old prompts and notes:** `references/clients.md`: the server flags of 2.0.4. `-disable_save_tool` is gone, and a registration that still passes it stops the server at start (`flag provided but not defined`, exit status 2); `-in_app` is new.
- `references/pen-cli.md`: CLI 0.3.24 has schema 2.28, like the desktop. Its docs give the `glass` effect, it saves 2.28, and it opened a hand-written 2.28 file without an error; a file saved by the desktop app was not tried. The 0.3.23 notes stay for that version, and the page API is recorded as run on 0.3.23 only. `references/runtime-tools.md` and `references/execute-cheatsheet.md` point to it.
- `references/pen-cli.md`: headless Pen tools are subject to the user's pen.dev plan limits. On CLI 0.3.24 with a free plan past its MCP days, every `execute` and `read_skill` call failed with a usage-limit error while `save()` still wrote; the agent tells the user and stops.

## [2.4.0] - 2026-12-15

### Changed

- Changed the skill description from 529 to 154 characters, so it costs less in every session that lists the skill. It now says what Pen is (a Figma alternative) and when to load the skill, and no longer lists file formats, error cases or the older Pencil name; the body still covers them.
- Changed what the agent targets when the user names no file: the project's `.pen` file that fits the task, else a new empty file next to the project's `.pen` files or in `docs/design/`. The active document is used only when it lies in the project, so a document from another project stays untouched (entry protocol step 5, failure 2, `references/runtime-tools.md` § No document open).
- Changed how the agent recovers a broken connection: it stops the app hard and starts it again (`pkill -9 -x pen`, then `pen-dev`, on Linux) instead of asking the user. A normal quit with unsaved changes opens a save dialog on the user's screen; after a hard stop the app restores its tabs and unsaved changes from its backup (failure 1, `references/runtime-tools.md` § App not reachable).
- Baseline moved to pen.dev desktop 2.0.3 and `@pen.dev/cli` 0.3.23 (from 2.0.0 and 0.3.19). Verified from the desktop server's tool list, opt-in tool schemas, and flags, from the bundled docs of both, from headless CLI runs on scratch files, and from a run on a scratch file in the 2.0.3 app; see `README.md` for what was not verified.
- **Breaking for old prompts and notes:** `references/pen-cli.md`: CLI 0.3.23 runs the page API of the desktop (`Pages()`, `FindEmptySpace(pageId, { ... })`, frames inserted into a page), so a headless snippet in the form of CLI 0.3.19 (`FindEmptySpace({ width, height })`, a frame inserted into `document`) now fails with the desktop's errors, and the skill's snippets no longer need their page forms translated for a headless run. The CLI's schema is 2.26 and the docs of desktop 2.0.3 give 2.28, so the `glass` effect stays desktop-only, and the CLI refuses a file saved by the 2.0.3 app at start (`Unsupported file format: 2.28`) instead of opening an empty document as 0.3.19 did on a 2.26 file. Also recorded from the help and runs of 0.3.23: `--export-type` selects the export format (the file extension does not), `--export-node` picks the node or page, a failed export ends with exit status 1, and `pen interactive --in <file>` without `--out` saves to the input file.
- **Breaking for old prompts and notes:** `SKILL.md`, `references/layout.md`, `references/port.md`, `references/execute-cheatsheet.md`: a `width` or `height` is written as a number or a sizing behaviour, no longer bound to a variable such as `$maxContent` or `$bpMd`. Desktop 2.0.3 (schema 2.28) rejects `width: "$name"` with `/width expected either number or sizing behavior`, and does not replace a `$name` in text `content` (both seen on a scratch document in the app; CLI 0.3.23 raised no error for the width). Padding, gap, radius, font size, and fills still bind variables. `tests/check-skill.js` reports a `width` or `height` bound to a variable on a node and on its inline children, not on a `ref` or its `descendants`, and `tests/check-skill.test.sh` covers it.
- `references/runtime-tools.md`: desktop 2.0.3 wrote a scratch file within half a minute of `execute` calls without `save` (auto-save, in the pen.dev changelog of Dec 10 for 2.0.2, which also names a setting to turn it off), so the `save` note says to treat every edit as an edit to the user's file, and an empty file becomes a document once the app has saved it. On 2.0.3 `get_app_state` listed only the open document for a file opened by `uri`.
- `SKILL.md`: entry protocol step 2 passes `direction` and `outline` to `start_task`, which its schema requires on desktop 2.0.3; step 4 gives the size of `execute.md` as about 14,000 tokens (it was about 10,300), because the `execute.md` of CLI 0.3.23 and desktop 2.0.3 also holds the object, layout, script, shader, and verification rules.
- `SKILL.md`, `references/execute-cheatsheet.md`: the screenshot loop and the slice sign-off call `TakeScreenshot([id], "detail")`. On CLI 0.3.23 a plain screenshot fits within 400 px on its longest edge and `"detail"` gives up to 1440 px (seen headless: 400 × 200 and 1440 × 720 for a 2400 × 1200 frame; the docs of desktop 2.0.3 say the same). The loop's note on how it differs from Pen's advice follows that `execute.md` § Verifying, which does not ask for one screenshot per finished section as the one of CLI 0.3.19 did. The worked examples in `assets/examples/` and the recipes in `references/chart-anatomy.md` use `"detail"` too, except for page overviews and the final all-frames screenshots.
- `references/execute-cheatsheet.md`: the translation table maps `Generate("stock", ...)` as a first choice to `"ai"` first (the `generate.md` of CLI 0.3.23 makes stock the fallback and gives its conditions), a hand-written glass shader to the `glass` effect (docs of desktop 2.0.3, schema 2.28; accepted on a scratch document in the app; CLI 0.3.23 rejects it), and the removed `scripts-and-shaders.md` and own file tools for shader and script files to `execute.md` § Scripts and shaders, `goodies.md`, and `ReadAsset`, `WriteAsset`, and `EditAsset`.
- `references/runtime-tools.md`: the opt-in note names the required `start_task` parameters and says that the 2.0.3 server lists no `import_website`; the pages section gives schema 2.28 for desktop 2.0.3, as a file saved there shows, and reads the page id from `Pages()`.
- `references/legacy-tool-migration.md`, `references/code-handoff.md`: the selection is read with `Selection()` inside `execute`, as the guides of CLI 0.3.23 do (`whiteboard.md`; seen headless). The `FindEmptySpace` row says that CLI 0.3.23 takes the page or node id first.
- `references/flows.md`: images are generated with `"ai"`; `"stock"` is only the fallback, under the conditions `generate.md` gives.
- `references/color-and-contrast.md`: the summary of Pen's palette rule follows the Style section of Pen's `SKILL.md` as of CLI 0.3.23 (the palette comes from the subject; the listed looks, now including near-black with a serif headline, are reflexes to use only when the request, the brand, or the subject calls for one). The precedence and this skill's default are unchanged.
- `references/clients.md`: the server flags of 2.0.3, unchanged from 1.2.27.
- `tests/check-skill.js`: `Selection`, `ReadAsset`, `WriteAsset`, and `EditAsset` are known `execute` functions, so a snippet that calls one is no longer reported as using an unbound name. `tests/check-skill.test.sh` covers it.
- `assets/examples/example-mobile-app.md`: `guide/mobile-app.md` is described by what it now holds (status bar, content wrapper, tab bar, screen height), not as iOS conventions.

### Fixed

- Fixed the agent asking the user to open, create or switch to a document. A `uri` naming an existing `.pen` file opens it in the running app, also next to other open documents, and an empty file created with `: > <path>` becomes a document on the first `execute` and `save` (or auto-save). A `uri` with no file on disk is never written, although `save` reports success (failures 2 and 3, `references/runtime-tools.md` § Targeting a file).
- Fixed `transport not connected to app: desktop` after the app was opened a second time: a second launch while the app runs deletes `~/.pencil/socket/pencil-desktop.sock`; servers already connected keep working and every server started later fails until the app restarts. The agent no longer launches the app while it runs, opens files by `uri`, and restarts the app when the socket file is gone.
- Fixed agents designing without Pen's own docs when no document was active. `read_skill` refused with `Failed to access document ""`, also after `execute` opened a document by `uri` in the background; it accepts the target's `uri` although its schema does not list it. Step 4 now passes it and loads each doc in its own call with a raised output cap, because `execute.md` alone (then about 10,300 tokens) exceeds Pi codemode's default cap of 10,000 and lost its middle.
- Fixed an agent stopping to ask which file was meant when Pen had a document of the same name from another project open: a named relative path is taken from the project root (entry protocol step 5).
- Fixed the entry protocol stopping at the first error: a failing step follows its failure mode, and the agent asks the user only when that does not resolve it.

## [2.3.0] - 2026-12-01

### Added

- `references/runtime-tools.md` § Pages: from desktop 2.0.0 (schema 2.26) a document holds pages, which Pen's `execute.md` documents. The section adds what was seen on 2.0.0: a new document's first page is named "Page 1"; a document from before 2.0.0 gets its top-level nodes moved onto one page and is saved as schema 2.26; `get_app_state` marks the active page with `[active]`; a frame inserted into `document`, the one-object `FindEmptySpace`, and `TakeScreenshot(["document"])` fail, with the errors quoted; a property a page does not have is ignored with a warning. Add, rename, reorder, or delete a page only when the user asks.
- `references/execute-cheatsheet.md`: the translation table maps a frame inserted into `document`, and `x`, `y`, `fill`, or `context` on a page, to a frame inserted into a page (a page has only `name` and `children`); a table row needs a pixel `height`, because its cells use `fill_container` (`guide/table.md`).
- `tests/check-skill.js`: a node other than a page inserted into `document`, a `FindEmptySpace` call without a page or node id, a page given a property it does not have (in `Insert`, or in `Update` or `Copy` of a page made in the same snippet), and `layoutIncludeStroke`, which the published schema 2.26 no longer lists (the 2.0.0 app accepts it without effect), are reported. `tests/check-skill.test.sh` covers them.
- `tests/check-skill.js`: a `justifyContent` or `alignItems` value outside the enums of schema 2.26 (`space-between` for `space_between`, `stretch`, a value that is not a string) is reported. `tests/check-skill.test.sh` covers a rejected and an accepted case.

### Changed

- **Breaking for old prompts and notes:** every snippet uses the desktop 2.0.0 forms. `FindEmptySpace(nodeId, { width, height, direction, padding })` takes the page or a top-level node first and returns `{ x, y, parentId }`; a top-level frame is inserted into that `parentId` or into the page id, not into `document`; `TakeScreenshot(["document"])` became `TakeScreenshot([pageId])`. On desktop 2.0.0 the older forms fail (`First argument of FindEmptySpace must be the id of a page...`, `Only pages can be children of the document...`), shown on a scratch document. Desktop builds before 2.0.0 and CLI 0.3.19 still take `FindEmptySpace({ ..., nodeId })` and insert into its optional `parentId` or into `document` (`references/pen-cli.md`, `references/legacy-tool-migration.md`). Changed in `SKILL.md`, `references/runtime-tools.md`, `references/execute-cheatsheet.md`, `references/extract.md`, `references/chart-anatomy.md`, and the worked examples in `assets/examples/`.
- Snippet names: `pageId` is now the id of the document page, and a top-level frame is `screenId` (`screen` in the examples), in `references/runtime-tools.md`, `references/execute-cheatsheet.md`, `references/color-and-contrast.md`, `references/extract.md`, `references/finalise.md`, and the examples that used `page` for a frame.
- Baseline moved to pen.dev desktop 2.0.0; `@pen.dev/cli` stays at 0.3.19, whose bundled docs and engine no longer match the desktop's. Verified from the tool list, the tool schemas, the bundled docs, and the page calls on a scratch document in an isolated 2.0.0 instance; see `README.md` for what was not verified.
- `SKILL.md`: the entry protocol and workflow step 1 pick the page as well as the document, as Pen's `SKILL.md` says; when the page is not the active one, the agent tells the user which page to open.
- `references/extract.md`: a promoted component goes where the document keeps its components.
- `references/clients.md`: the 2.0.0 server flags, unchanged from 1.2.27.
- `references/code-handoff.md`: with no named frames or selection, the default scope is the top-level screen frames of the active page.
- `references/pen-cli.md`: CLI 0.3.19 runs the API of before desktop 2.0.0 (schema 2.25, no pages, one-object `FindEmptySpace`), shown headless, and cannot read a document saved by desktop 2.0.0 (`Unsupported file format: 2.26`; it opens an empty document instead).
- `tests/check-skill.test.sh`: the fixtures of the older cases insert into a node id and call `FindEmptySpace` with a page id, because the checker now reports the older forms.
- `SKILL.md`: shorter (3,017 to 2,952 words by `wc -w` on the whole file) by pointing at Pen's always-loaded docs instead of restating them: the `execute` function list, the `start_task` optional parameters, the `$` naming of variables, placeholders, the `Generate` details, the export formats, the populated-canvas branch (now one clause in workflow step 5), and failure rows 9 and 10. The Libraries rule joins Components first. Workflow step 4 takes a list or `none` with a reason per item; step 6 adds a placeholder gate; the screenshot loop gets a completion criterion per unit; failure 8 says what to do without an earlier `GetVariables` output.
- `SKILL.md`: deliberate differences from Pen's guidance are stated where they apply: reading `get_app_state` before `start_task` when the user named no file; the screenshot loop's cadence (one screenshot per visual unit, where Pen's `execute.md` advises one per finished section), which now also runs Pen's bounds-and-problems visitor at the end of a section. A technical request (move, delete, rename, reorder, copy, a question) gets only what it asks, as Pen's `SKILL.md` says; the backfill rules apply to design tasks.
- `references/runtime-tools.md`: keeps only what Pen's docs and tool descriptions do not say (opt-in tools, policies, observed 2.0.0 page behaviour, the shared global scope, the no-document case, the raw-hex recipes, the cross-file `ref` conflict, now under its own heading). The tool table, runtime guide list, and version chronology are gone.
- `references/execute-cheatsheet.md`: the property table is now an older-to-current translation table; the copies of Pen's layout, document-root hygiene, and screenshot rules are gone; sparkline and KPI card anatomy moved to `references/chart-anatomy.md`.
- `references/pen-cli.md`: the flag and authentication tables, which `pen --help` prints, are replaced by the facts help does not give.
- `references/legacy-tool-migration.md`, `references/extract.md`, `references/file-architecture.md` (status table and AI-readiness recap now point to their homes), `references/color-and-contrast.md`, `references/accessibility.md`: restatements of Pen's API and of `SKILL.md` rules shrunk to pointers.
- The fourteen worked examples replace the 90-word rebinding note with a one-line pointer to `SKILL.md`.
- `README.md`: the older baselines (desktop 1.2.27, 1.2.23, and 1.2.15 with CLI 0.3.19, 0.3.16, and 0.3.10, already recorded under their releases here) and the note that desktop 1.2.1 exposed the legacy nine-tool API leave the tested-versions section, which points here.
- `tests/README.md`: the list of what the checker covers names the `justifyContent` and `alignItems` enum check.
- `assets/examples/example-file-cover-and-sections.md`: each canvas region is a row that starts with a 400 × 1000 header frame; the region's frames sit to the right of its header or of the previous frame of the region, so the regions keep their meaning without fixed coordinates.

### Fixed

- **Correction to v2.2.0:** `references/component-anatomy.md`, `references/composition-patterns.md`, and `assets/examples/example-component-deep-dive.md` taught `descendants` keys such as `"body/title"` for ordinary nested layers. A key is a descendant's id or unique name; slashes only reach into a nested component instance (`execute.md`). A `type`-bearing entry may replace a descendant with a complete tree including children, and `Update` cannot change `ref` (replace the nested instance instead). States are a `state` axis on a `variants` node or a `state` theme axis, not only a theme; setting `theme` on a component without such variables changes nothing. `composition-patterns.md` also used `text` instead of `content`.
- `references/chart-anatomy.md`: the trees and worked ops use only properties and values the schema defines (checked against stubs by `tests/check-skill.js`; the geometry was not rendered in the app): plot areas are flex frames (no `fill_container` under `layout: "none"`), overlapping layers are absolute children sized in pixels from `Get` bounds, text with a width has `textGrowth`, no `textTransform`, no percentage positions or sizes, table rows hold cell frames as `guide/table.md` requires, the donut centres its value with layout, and the line and area charts are `path` nodes with a shared `viewBox`. The bar and line recipes insert every in-flow sibling (bars, axis-label rows) before they read the plot's bounds and build the absolute layers, and rebuild those layers when the plot's size changes.
- `references/code-handoff.md`: states that a build does not mirror code changes into the design, an override of `code-website.md` § Iterating, and that a requested sync is a design task.
- `SKILL.md` failure 2: the default tools cannot open or create a document, and the opt-in `open_canvas` gave the same error with none open (it said categorically that the server cannot).
- `references/states.md`: worst-state screenshots no longer replace the both-modes gate; variables do not guarantee mode parity. Loading guidance is at step 4, not step 6. `motion.md` now links `motion-design.md`.
- `references/accessibility.md`: text on a gradient must meet contrast at its lowest point under the text, including the colours between stops (it said the darkest stop; a check of the stops alone passes #767676 text over a black-to-white gradient, which vanishes where the gradient passes through #767676); `components.md` now links `states.md`. `references/color-and-contrast.md`: secondary text needs 4.5:1 at body sizes and disabled text 3:1, matching the gates. `references/modern-patterns.md`: `elevation.md` now links `layout.md`.
- `references/flows.md`: a modal opened with `replaceState` does not make Back close it; addressable modals push an entry, transient dialogs add none. The rule that modal-open state stays out of the URL now covers only transient dialogs; an addressable modal is restored from its URL on refresh or a shared link.
- `references/iteration-patterns.md`: the three-iteration limit counts per issue, as in `SKILL.md`; the brand test no longer needs someone outside the team.
- Worked examples: `assets/design-system/` templates are no longer cited as the project's commitments (the project's `design-system/` or a skill reference instead), in `example-component-variants.md`, `example-dashboard.md`, `example-data-visualization.md`, `example-file-cover-and-sections.md`, `example-mobile-app.md`, `example-onboarding-flow.md`, `example-settings-page.md`, and `references/layout-patterns.md`. Top-level frames are placed with `FindEmptySpace` in the call that inserts them, at their own size, in `example-component-variants.md`, `example-dashboard.md`, `example-form-flow.md`, `example-mobile-app.md`, `example-onboarding-flow.md`, `example-pricing-table.md`, `example-settings-page.md`, and `references/chart-anatomy.md`. `example-login-screen.md` and `example-form-flow.md` clear their placeholders after the checks. The icon-only and style-selection buttons are 44px, and their `context` strings say so. `example-error-screen.md` no longer claims its copied lockup is shared.
- `SKILL.md` § Accessibility: one large-text definition, 24px and up or 18.66px and up when bold, which `references/color-and-contrast.md` now cites in both places it applies the 3:1 threshold (it allowed 18.5px bold secondary text at 3:1).
- `SKILL.md` quick-sketch branch: keeps the component and token inventory of step 3, which it skipped, and states its exceptions (default state only, no `note` nodes, one breakpoint, no fault states or flows, a screenshot unit done when it matches the request) and the gates it keeps, and its report names the exceptions, so a sketch no longer contradicts the state, notes, and plan rules.
- `assets/examples/example-error-screen.md`: the copied error block overrides its button label with the flat key `"PrimaryAction/label"`, as Pen's component guide requires, not with a nested `descendants` map.
- `assets/examples/example-mobile-app.md`: `justifyContent: "space_between"`, the schema's value, replaces `"space-between"`, which the schema does not allow, in the Home and Compose calls.
- `assets/examples/example-file-cover-and-sections.md`: every top-level frame except the Cover at the origin of the new file is placed with `FindEmptySpace` in the call that inserts it, into the returned `parentId`. The literal coordinates overlapped (the Build Ready header at y 2000 to 2060 lay inside the first billing screen at y 1750 to 2650), and the computed position was ignored.
- `assets/examples/example-error-screen.md`: `Page_404` is placed with `FindEmptySpace`, anchored on `DashboardPage`, in the call that inserts it; it searched in one call and inserted at saved coordinates in another.
- `assets/examples/example-mobile-app.md`, `example-form-flow.md`, `example-settings-page.md`, `example-dashboard.md`, `example-onboarding-flow.md`: the separate search call whose result was not used is gone; the first frame searches the page and each later frame is anchored on the frame before it with `direction`, which only a frame id takes.
- `assets/examples/example-settings-page.md`, `example-error-screen.md`, `example-form-flow.md`, `example-marketing-page.md`, `example-mobile-app.md`, `example-onboarding-flow.md`, `example-dashboard.md`, `example-data-visualization.md`, `example-pricing-table.md`, `example-import-library.md`, `example-login-screen.md`: the final verification screenshots every delivered top-level frame in each `mode` value (`dark`, then `light` restored as the default) in two calls that loop over the frames. The sign-offs showed one mode, or only some frames in dark, and left frames in dark. `example-component-variants.md` and `example-style-selection.md` run the check on a review row of instances, because a `theme` on the component itself could carry into its instances; `example-file-cover-and-sections.md` says the gate stays open while its screens are empty skeletons.
- `assets/examples/example-mobile-app.md`, `example-form-flow.md`, and the other examples that build a top-level frame: the frame gets `placeholder: true` in its inserting call and `placeholder: false` after its own problem read and screenshot, without waiting for unrelated frames. Home and Compose had no marker, the signup flow cleared all three screens at the end, and most examples cleared the marker in the building call, before any check.
- `assets/examples/example-data-visualization.md`: the heatmap's cells and labels bind `$heat1` to `$heat6` (Viridis) and `$heatLabelOnDark` and `$heatLabelOnLight`, declared with the chart tokens; it rendered raw hex.
- `assets/examples/`: every interactive node an example creates (buttons, links, inputs, toggles, tabs, nav, clickable cards, review-row instances) carries `metadata` in its creating call, with `type` and `testId` plus `analytics`, `aria`, or `validation` where they apply, as `references/file-architecture.md` § Metadata and annotations defines; no example set it before. Instances carry it on the `ref`, which the schema allows on every entity.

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

[Unreleased]: https://github.com/edxeth/pen-design/compare/v2.6.0...HEAD
[2.6.0]: https://github.com/edxeth/pen-design/compare/v2.5.0...v2.6.0
[2.5.0]: https://github.com/edxeth/pen-design/compare/v2.4.0...v2.5.0
[2.4.0]: https://github.com/edxeth/pen-design/compare/v2.3.0...v2.4.0
[2.3.0]: https://github.com/edxeth/pen-design/compare/v2.2.0...v2.3.0
[2.2.0]: https://github.com/edxeth/pen-design/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/edxeth/pen-design/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/edxeth/pen-design/compare/v1.0.1...v2.0.0
[1.0.1]: https://github.com/edxeth/pen-design/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/edxeth/pen-design/releases/tag/v1.0.0

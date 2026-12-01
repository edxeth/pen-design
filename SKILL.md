---
name: pen-design
metadata:
  version: "2.2.0"
description: Designs and edits UI on the pen.dev canvas (formerly pencil.dev) through the Pen or Pencil MCP, including .pen and .lib.pen files, components, tokens, `execute` errors, and connection and no-document failures, and builds or hands off a .pen design as code. Use on any mention of pen.dev, pencil.dev, .pen, .lib.pen, a Pen file, frame, or design, the Pen or Pencil MCP, the Pen canvas, or a design-system/ folder in a Pen context, even when phrased casually or without naming the tool, before any general design or frontend skill.
---

# Pen design

This skill owns the process, taste, and review discipline of designing in pen.dev. The connected Pen MCP server owns the tool list, the node schema, and the `execute` API. When the two disagree about syntax or schema, the server wins: say so and continue.

## Names and runtime

- **Names.** The product is pen.dev (formerly Pencil). The CLI is `pen` from `@pen.dev/cli`. The MCP server key is arbitrary (`pen` here) and only changes the tool-name prefix your client shows; wiring and prefixes are in [`references/clients.md`](references/clients.md), the Codex mapping of wrapper tool names in [`references/codex-tools.md`](references/codex-tools.md), older Pen tool names in [`references/legacy-tool-migration.md`](references/legacy-tool-migration.md).
- **Host.** The MCP server is a child process of your client and talks to a running host: the desktop app, an IDE extension, or `pen interactive`. Without one, every call fails (failure 1).
- **`.pen` files are opaque.** The server reports them as encrypted. Read and write them only through the Pen tools, never with file tools.
- **Live canvas by default.** Edit the open desktop canvas in small visual chunks so the user watches the design form. Use the CLI only when the user asks for headless work or the context is unambiguously headless (CI, batch export), and never as a silent fallback ([`references/pen-cli.md`](references/pen-cli.md)). The user edits while you work: re-read nodes before you change them, and never undo changes you did not make.

## Entry protocol

Run it before any design work. Tool table, `execute` contract, and recipes: [`references/runtime-tools.md`](references/runtime-tools.md).

1. List the tools the server exposes. With no Pen server or no `execute`, stop (failure 1). Call nothing the list does not show.
2. If `start_task` is listed, call it first with its two required parameters: `skills` (`pen-schema.md`, `execute.md`, and the guides the task needs) and `type: "existing"` with `canvasUri`, the document's `file://` URI: the file the user named, or else the active document's, read with `get_app_state` first, the one call allowed before `start_task` (`type: "new"` only when the user asked for a new document). Add a short `title`, and `style: true` only for a new design with no brand or direction. The other `type` values are `chat` and `browser`; `canvasName` names a new document.
3. Call `get_app_state()`. A connection error is failure 1; a missing-document error is failure 2. From desktop 2.0.0 it lists the document's pages and marks the active one.
4. Unless `start_task` returned them, load `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`.
5. Pick the target. `execute`, `browser`, and `save` take the document as `uri`, a `file://` URI (builds before 1.2.22 call it `filePath`; pass the name the live schema shows). Pass the document you mean, normally the active one, and name it to the user before the first write. Never invent a path. From desktop 2.0.0 also pick the page: the active one, unless the user names another page, asks for a new one, or names something that is only on another page; you cannot switch the page the user sees, so say which page to open ([Pages](references/runtime-tools.md#pages)).

If any step errors, stop and tell the user what failed and what to do.

## Discipline rules

These apply to every design task, sketch or production. When you skip one, say which and why. A code build never edits the design, so the rules that edit nodes apply to design tasks only.

- **Naming.** Every node you create gets a PascalCase role name (`LoginCard`, `EmailField`, `PrimaryButton`, not `BlueButton` or `Frame 1`). Inner wrappers too: a frame you cannot name is a frame you do not need. Rename default-named nodes (`Frame`, `Group 2`, `Text 4`) once you have read enough to know their role, in the call that already touches that area.
- **Context.** Every non-trivial node gets a `context` string in the call that creates it, at least every reusable component, screen-level frame, form field, interactive element, and data-display node. It records behaviour that `Get` cannot show (data source, validation, permission gates, analytics events, conditional logic, accessibility role), not spacing, colour, or fonts. When a node you read lacks it, add it in the call that already touches that node, if you can ground it in the design; otherwise leave it blank.
- **Metadata and notes.** Every interactive node carries `metadata` (`type`, `testId`, plus `analytics`, `aria`, `copy`, `validation` where they apply), set in the creating call. Every screen ships `note` nodes beside its frame, one concern per note. Keys and the seven concerns: [`references/file-architecture.md`](references/file-architecture.md#metadata-and-annotations).
- **Components first.** Before you build from primitives, inventory with `Get(n => n.reusable && Print(n.id, n.name))`; ask which libraries are attached only when `get_app_state` leaves it unclear (the user attaches them in the app's Libraries tab). Hold the list by id and instantiate with `ref` plus `descendants` (plus `variant` for a `variants` node); probe one `ref` to a library component before you build on it (the documentation conflict is in `references/runtime-tools.md`). Read an unfamiliar component with `Print(Get(id, { depth: 4 }))` first ([`references/component-anatomy.md`](references/component-anatomy.md)). Use primitives only when nothing fits, the user asks for a one-off, or the need differs beyond what overrides reach; then offer to add the pattern to the `.lib.pen`. A name mismatch (`PrimaryButton` for "submit button") is no reason to fork.
- **Design source priority.** Live variables, then live components, then attached libraries, then the project's `design-system/` docs (`README.md`, then `design-system.md`), then this skill's defaults. When any of the first three return results, they decide tokens and components. Record a greenfield style in the project's `design-system/visual-style.md` when that folder exists. The templates in `assets/design-system/` are for users to copy; never read, apply, or write them on your own.
- **Tokens and themes.** Run `Print(GetVariables())` before any `SetVariables`, pass only the names it did not list (a key you pass overwrites that variable), and never pass `replace: true` unless the user asked to rebuild the token set. A new document gets a `mode` axis with `light` and `dark` values on every colour variable; themed values register the axis, and nothing is written to the document root. Variable names have no `$`; properties reference them with one (`fill: "$surface"`). Every rendered fill, stroke, and text colour binds a `$variable`; raw hex on a rendered node is a bug. Test both modes by setting the screen frame's `theme` and taking a screenshot.
- **Responsive.** Unless the user names other breakpoints, canonical frames are Mobile 390 × 844, Tablet 768 × 1024, and Desktop 1440 × 900, with content bound to `$maxContent` (1200) and prose under about 65ch. Use per-breakpoint sibling frames (`LoginPage_Desktop`, `LoginPage_Mobile`) or one fluid frame, one pattern per project. Gutters and per-breakpoint layout: [`references/layout.md`](references/layout.md#working-with-breakpoints).
- **Accessibility.** Five gates: contrast of 4.5:1 for body text and 3:1 for large text (24px and up) and UI parts, in both modes; hit targets of 44 × 44; colour never the only signal; names that map to roles (`PrimaryAction`, `FormError`); default, hover, focus, and disabled states on every component you build or extend. Fix a failure before you report done. Depth: [`references/accessibility.md`](references/accessibility.md).
- **File architecture.** A `Cover` frame at the canvas origin (owner, status, version, last update, scope, links) with the `context` that the reference requires, added to any file you open for design work. Top-level frames sit in named regions (`SourceOfTruth`, `BuildReady`, `UXStates`, `Responsive`, `Exploration`, `Archive`); a promoted exploration moves rather than being copied. Multi-screen flows use `Area / Flow / Step / Screen / State / Breakpoint` names (slashes are allowed in `name`, never in `id`). Template and statuses: [`references/file-architecture.md`](references/file-architecture.md).
- **Libraries.** A `.lib.pen` is imported by the user in the app. Never add an import or edit the file's JSON. When a library is missing, ask the user to import it, then inventory again.

## Default workflow

Deviations are listed under [Load when](#load-when).

1. **Discover.** Run the entry protocol. Learn the active document, the selection, and what the document holds.
2. **Direction.** User direction wins: a screenshot, brand, URL, prose, or existing file. Synthesise typography, density, accent, surface treatment, and motion personality, and say it out loud so the user can correct it. Name the register, brand (marketing, landing, campaign, portfolio) or product (app, dashboard, settings, admin), from the task, then the file in focus, then project convention; ask once if unclear. With no direction, apply the defaults in the colour, typography, and AI-tell references below. Skip this step for quick sketches. When a planning skill ran first, keep only its product intent and aesthetic direction.
3. **Guides and inventory.** Read the runtime guides for the surface with `read_skill({ path: "guide/<name>.md" })`; drop guide styling that conflicts with the direction. When the direction names a style archetype, or none was given and one would help, list them with `get_style()` and load one with `get_style({ name })`, then `get_style({ name, params })` when it asks for parameters. Inventory components and tokens and hold a written list by id; if it is empty, say so.
4. **Plan before any write.** Name nine things: (a) the direction's concrete moves; (b) top-level frames by name, with state and viewport companions; (c) component ids from step 3; (d) the layout shape; (e) the state matrix of every interactive node, with a reason for each state skipped; (f) breakpoints, desktop plus mobile by default (desktop-only needs a stated reason); (g) the fault states that apply (404, 403, 500, 503, 408, 429, offline, partial failure; for auth also locked account, rate limit, server validation, expired session); (h) the surfaces before and after this one; (i) the `note` nodes you will ship. If you cannot name all nine, return to steps 2 and 3.
5. **Build, screenshot, react.** Follow the [screenshot loop](#screenshot-loop). The first chunk on a new document reads `GetVariables()`, declares tokens, then the skeleton. Each new top-level frame gets `placeholder: true` and `clip: true` at a `FindEmptySpace` position; clear `placeholder` when the frame is done. Fill images with `Generate` after reading `generate.md`. Before every `execute` call, check: names, `context`, variable bindings (colours bind `$variables`; sizes, padding, and radius use number tokens where the file has them), layout (`fill_container` instead of `alignItems: "stretch"`; text has `fill` and the right `textGrowth`), `placeholder`, and schema vocabulary ([`references/execute-cheatsheet.md`](references/execute-cheatsheet.md)). After the first screenshot, check the direction match and fix one element that already reads AI-default before adding detail ([`references/design-eye.md`](references/design-eye.md)).
6. **Verify.** Each item is a gate. Taste: [`references/distinctiveness-checklist.md`](references/distinctiveness-checklist.md) and the four-question gate in [`references/iteration-patterns.md`](references/iteration-patterns.md). States: each planned state is a rendered variant or sibling, or an active `state` theme value, not only tokens. Viewports: each planned breakpoint has a frame you screenshotted. Fault states: rendered, or deferred in a `note` with a reason. Notes and metadata: all planned notes ship; every interactive node has `metadata`. Accessibility: the five gates, plus keyboard order, focus, and the `prefers-*` settings that apply. Flows: across screens, the modal-or-page choice, validation timing, and back behaviour are stated ([`references/flows.md`](references/flows.md)). Modes: one screenshot per theme value. Layout health: a `Get` visitor that prints any `c.problems` and any zero-size container.
7. **Iterate or report.** Fix issues with targeted `Update` or `Replace`. When clean, report in one paragraph naming every frame, state variant, and note in backticks, exactly as the document names them, and stop at the user's requirements.

## Writing `execute` code

The functions are `Insert`, `Copy`, `Update`, `Replace`, `Move`, `Delete`, `Generate`, `SetVariables`, and the readers `Get`, `GetVariables`, `FindEmptySpace`, `Print`, `TakeScreenshot`, `Export`, and from desktop 2.0.0 `Pages`. Signatures come from `read_skill({ path: "execute.md" })`; traps and vocabulary from [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md).

- Bindings are not reliable across calls: start each follow-up call by rebinding the ids it needs from the previous response, or re-find the node by a unique name with `Get`.
- `Generate(type, nodeId, prompt)` fills an existing node in the background; the result lands after the call returns, so start it early and never redraw or regenerate it. Skip it when `get_app_state` lists `Generate` as unavailable under `Capabilities` (before desktop 2.0.0: shows no signed-in `Account`), and never retry a `pencil://deferred-generation/...` url (image limit).

## Screenshot loop

1. Build one visual unit per call: a skeleton, a section, a component, or a fix, about ten hand-written nodes, with loops for repeats. Batch non-visual sweeps (renames, `context`, metadata) in one call without a screenshot.
2. End the snippet with `TakeScreenshot([<smallest node containing the change>])`, never a whole page. A failed call returns no screenshot.
3. Narrate in one or two specific sentences: what landed and what is off (*"the card is 360px wide; the title sits about 4px from the subtitle where 16 was planned"*).
4. Keep building, or make one small adjustment and screenshot again.

Scan each screenshot for layout integrity, spacing rhythm, type rhythm, contrast, component fidelity (every library part is a `ref`), and direction fidelity. When a screenshot shows something you cannot measure, drop to numbers with a `Get` visitor ([`references/execute-cheatsheet.md`](references/execute-cheatsheet.md#verifying-a-slice)); the screenshot stays the verification path. When three iterations on one issue do not converge, stop and ask the user.

## Failure modes

| # | Case | Signal | Response |
|---|------|--------|----------|
| 1 | Server or app not reachable | No Pen tools, or `transport not connected to app: desktop` | Stop. Ask the user to open the pen.dev desktop app and check the server wiring ([`references/clients.md`](references/clients.md)). No CLI fallback. |
| 2 | No document open | `Failed to access document "". A document needs to be open…`, or `read_skill` refuses | Ask the user to open a `.pen` or create one (New > New File on the home screen) and tell you; then rerun the entry protocol. The server cannot open or create documents, and a new `uri` is not documented to create one. An agent with desktop-control tools and the user's permission may create it itself (Ctrl+Shift+N). No file tools. |
| 3 | Wrong target | The active document is not the file the user named | Name both files; write nothing until the user confirms or switches. Never guess a `uri`. |
| 4 | Empty design system | No variables, no components, no library mentioned | Ask once: establish tokens and a style now, or formalise as patterns emerge. Point to `assets/design-system/` only if the user wants markdown docs ([`assets/examples/example-scaffold-system.md`](assets/examples/example-scaffold-system.md)). |
| 5 | `design-system/` holds code | The folder has `.tsx`, `.ts`, `package.json`, or similar | Do not overwrite. Ask where docs go: `design-system/docs/`, `docs/design-system/`, `.pen-design/design-system/`, or another path. |
| 6 | Library not attached | A named library's components are absent | Ask the user to import it in the app. If its path does not exist, say the doc is stale and ask whether to fix the doc or create the library. |
| 7 | `execute` fails | An error with an `editId` | Patch with `editId` plus `edits` after checking `pen-schema.md` and the cheat sheet. Usual causes: percentage sizes, `alignItems: "stretch"`, a set or slashed `id`, old property names, a child used before insertion, `fill_container` under `fit_content`. |
| 8 | Token clobber | `SetVariables` ran before `GetVariables` on a file with tokens | Tell the user and restore the values from the earlier `GetVariables` output. |
| 9 | Named tool or API missing | The live list or runtime docs lack it | Trust them, tell the user what differs, use the closest documented equivalent. |
| 10 | Document changed under you | A node is missing or different | Re-read with `Get` before you continue; do not recreate it blindly. |

## Load when

Task deviations:

- **Edit an existing node:** skip planning the tree; `Get` the node, then `Update` or `Replace`, inheriting the file's tokens and structure. Screenshot only visual changes.
- **Quick sketch or throwaway:** go from step 1 to step 5 with the defaults (no direction, guides, inventory, or nine-part plan), and skip the taste pass; the other step-6 gates stay.
- **Open-ended request** (no reference, users, or design system): before planning, ask once who uses it and why, what atmosphere, and what hard constraints. Skip when the file, a populated `design-system/`, a reference image, or a clear domain already answers.
- **Reference image:** name its layout pattern and aesthetic, then plan ([`references/iteration-patterns.md`](references/iteration-patterns.md) has the translation protocol).
- **Big screen** (over 30 elements): plan several calls, screen frame and columns first, then region by region.
- **Populated canvas:** call `FindEmptySpace` in the same call that places a new top-level frame and use its `x`/`y`. From desktop 2.0.0 its first argument is the page id, or a sibling's id to chain with `direction`, and the frame goes into the returned `parentId`; older builds and CLI 0.3.19 take one object with `nodeId` and insert into `parentId` when one is returned, else into `document`.
- **Review comments** (desktop 2.0.0 and later): the `comments` tool lists threads; reply, resolve, or start one only as [`references/runtime-tools.md`](references/runtime-tools.md) allows.
- **Icon by name:** an `icon` node from the project's icon library, else `lucide`, `feather`, `Material Symbols Outlined` (or `Rounded`, `Sharp`), or `phosphor`; no SVG import unless the user names a custom asset ([`references/iconography.md`](references/iconography.md)).
- **Export deliverables:** `Export` with node ids, a format (`png`, `jpeg`, `webp`, `pdf`, `svg`, `html-tailwind`, `html-css`), and a destination; ask for the format and the destination when unstated. A screenshot is not a deliverable.
- **Build, implement, or hand off a .pen design in code** (design to code): [`references/code-handoff.md`](references/code-handoff.md).
- **Headless, CI, batch, or the `pen` CLI:** [`references/pen-cli.md`](references/pen-cli.md). Never log in or start a prompt-driven run unprompted.
- **Libraries:** [`assets/examples/example-import-library.md`](assets/examples/example-import-library.md); when to make a `.lib.pen`: [`references/composition-patterns.md`](references/composition-patterns.md).

References by topic:

- **Runtime recipes, tool table, `execute` contract:** `references/runtime-tools.md`; property traps, chunk cadence, sparkline and KPI anatomy, structural debugging: `references/execute-cheatsheet.md`.
- **Taste defaults with no direction:** colour in `references/color-and-contrast.md`, type in `references/typography.md`, elevation, radius, and optical tweaks in `references/layout.md`, AI tells in `references/distinctiveness-checklist.md`.
- **Register:** `references/brand.md`, `references/product.md`. **Greenfield picks:** `references/style-catalogue.md`, `references/colour-palettes.md`, `references/font-pairings.md` (worked: `assets/examples/example-style-selection.md`).
- **States, fault and empty screens:** `references/states.md` (worked: `assets/examples/example-error-screen.md`). **Flows, wizards, onboarding:** `references/flows.md`, `references/onboard.md` (worked: `assets/examples/example-form-flow.md`, `assets/examples/example-onboarding-flow.md`).
- **Forms:** `references/forms.md`. **Keyboard, focus, destructive actions, URL state:** `references/interactions.md`; component state design: `references/interaction-design.md`.
- **Components:** `references/component-anatomy.md`, `references/composition-patterns.md`, `references/extract.md` (worked: `assets/examples/example-component-deep-dive.md`, `assets/examples/example-component-variants.md`).
- **Hierarchy and layout:** `references/visual-hierarchy.md`, `references/layout.md`, `references/layout-patterns.md` (worked: `assets/examples/example-marketing-page.md`, `assets/examples/example-pricing-table.md`, `assets/examples/example-settings-page.md`).
- **Files, Cover, regions, metadata, notes:** `references/file-architecture.md` (worked: `assets/examples/example-file-cover-and-sections.md`, `assets/examples/example-login-screen.md`).
- **Copy:** `references/microcopy.md`, `references/ux-writing.md`, `references/rewrite.md`. **Mobile:** `references/mobile-patterns.md` (worked: `assets/examples/example-mobile-app.md`). **Data and charts:** `references/data-viz.md`, `references/chart-anatomy.md` (worked: `assets/examples/example-dashboard.md`, `assets/examples/example-data-visualization.md`).
- **Accessibility, performance, modern patterns, motion, industries:** `references/accessibility.md`, `references/performance-design.md`, `references/modern-patterns.md`, `references/motion-design.md`, `references/industry-patterns.md`.
- **Design feels off:** `references/iteration-patterns.md`, `references/design-eye.md`, `references/heuristics-scoring.md`, `references/cognitive-load.md`.
- **Directional passes:** bolder `references/amplify.md`, quieter `references/soften.md`, simpler `references/pare.md`, delight `references/delight.md`, production-ready `references/fortify.md`, performance `references/trim.md`, cross-context `references/port.md`, final polish `references/finalise.md`.

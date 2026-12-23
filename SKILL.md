---
name: pen-design
metadata:
  version: "2.5.0"
description: Designs UI on the pen.dev canvas, a Figma alternative, and builds a Pen design as code. Use for any Pen work, before any general design or frontend skill.
---

# Pen design

This skill owns the process, taste, and review discipline of designing in pen.dev. The connected Pen MCP server owns the tool list, the node schema, and the `execute` API, and its `read_skill` docs are loaded on every task; this file does not repeat them. When the two disagree about syntax or schema, the server wins: say so and continue. Where this skill deliberately overrides Pen's process guidance, the rule says so.

## Names and runtime

- **Names.** The product is pen.dev (formerly Pencil). The CLI is `pen` from `@pen.dev/cli`. The MCP server key is arbitrary (`pen` here) and only changes the tool-name prefix your client shows; wiring and prefixes are in [`references/clients.md`](references/clients.md), the Codex mapping of wrapper tool names in [`references/codex-tools.md`](references/codex-tools.md), older Pen tool names in [`references/legacy-tool-migration.md`](references/legacy-tool-migration.md).
- **Host.** The MCP server is a child process of your client and talks to a running host: the desktop app, an IDE extension, or `pen interactive`. Without one, every call fails (failure 1).
- **`.pen` files are opaque.** The server reports them as encrypted. Read and write them only through the Pen tools, never with file tools.
- **Live canvas by default.** Edit the open desktop canvas in small visual chunks so the user watches the design form. Use the CLI only when the user asks for headless work or the context is unambiguously headless (CI, batch export), and never as a silent fallback ([`references/pen-cli.md`](references/pen-cli.md)). The user edits the same document while you work: re-read a node before you edit it when you last read it in an earlier call, and never undo a change you did not make.

## Entry protocol

Run it before any design work. Tool notes, opt-in tools, and the no-document case: [`references/runtime-tools.md`](references/runtime-tools.md).

1. List the tools the server exposes. With no Pen server or no `execute`, stop (failure 1). Call nothing the list does not show.
2. If `start_task` is listed, call it first with `skills` (`pen-schema.md`, `execute.md`, and the guides the task needs), `direction` and `outline` (its schema requires both; an empty string and an empty array for an edit or a question), and `type: "existing"` with `canvasUri`, the `file://` URI of the file the user named (`type: "new"` only when the user asked for a new document). When the user named no file, read the active document's URI with `get_app_state` first: a deliberate exception to the tool's "call before any other tool", because `canvasUri` must name the document. If `start_task` then refuses, tell the user.
3. Call `get_app_state()`. A connection error is failure 1; `No document is open` or a missing-document error is failure 2.
4. Unless `start_task` returned them, load `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`, each with the target's `uri` when the app has no active document. Load each in its own call and read it whole: `execute.md` alone is about 13,000 tokens (51.9 KB on desktop 2.0.6), over the output cap of some clients, which cuts out its middle; raise the cap for that call (in a Pi codemode script, first line `// @options: {"max_output_tokens": 20000}`).
5. Pick the target. Pass the document you mean as `uri`: the file the user named, a relative path taken from the project root even when a document of that name from another folder is open, which Pen opens on that call when it is not open yet; else the active document when it lies in the project; else the project's `.pen` file that fits the task; else a new file ([failure 2](#failure-modes)). When other agents use the app and the user named no file, work in a file of your own, not the active document: focus moves whenever an agent opens a file ([parallel agents](references/runtime-tools.md#parallel-agents)). Name the target to the user before the first write. Never invent a path. Pick the page as Pen's `SKILL.md` says; when it is not the active page, tell the user which page to open.

If a step errors, follow its [failure mode](#failure-modes); stop and tell the user only when that does not resolve it.

## Discipline rules

These apply to every design task, sketch or production. When you skip one, say which and why. A technical request (remove, move, reorder, rename, copy, a question) gets only what it asks, as Pen's `SKILL.md` says: no backfills, Cover, or renames beyond it. A code build never edits the design.

- **Naming.** Every node you create gets a PascalCase role name (`LoginCard`, `EmailField`, `PrimaryButton`, not `BlueButton` or `Frame 1`). Inner wrappers too: a frame you cannot name is a frame you do not need. Rename default-named nodes (`Frame`, `Group 2`, `Text 4`) once you have read enough to know their role, in the call that already touches that area.
- **Context.** Every non-trivial node gets a `context` string in the call that creates it, at least every reusable component, screen-level frame, form field, interactive element, and data-display node. It records behaviour that `Get` cannot show (data source, validation, permission gates, analytics events, conditional logic, accessibility role), not spacing, colour, or fonts. When a node you read lacks it, add it in the call that already touches that node, if you can ground it in the design; otherwise leave it blank.
- **Metadata and notes.** Every interactive node carries `metadata` (`type`, `testId`, plus `analytics`, `aria`, `copy`, `validation` where they apply), set in the creating call. Every screen ships `note` nodes beside its frame, one concern per note. Keys and the seven concerns: [`references/file-architecture.md`](references/file-architecture.md#metadata-and-annotations).
- **Components first.** Before you build from primitives, inventory the document's components and hold the list by id; ask which libraries are attached only when `get_app_state` leaves it unclear. Libraries are attached by the user in the app (Libraries tab): never add an import or edit the file's JSON. Instantiate with `ref`, `descendants`, and `variant`; library ids carry the import's alias (`ui:button`), and you insert one such `ref` and look at it before you build on it ([library refs](references/runtime-tools.md#component-refs-across-files)). Read an unfamiliar component with `Print(Get(id, { depth: 4 }))` first ([`references/component-anatomy.md`](references/component-anatomy.md)). Use primitives only when nothing fits, the user asks for a one-off, or the need differs beyond what overrides reach; then offer to add the pattern to the `.lib.pen`. A name mismatch (`PrimaryButton` for "submit button") is no reason to fork.
- **Design source priority.** Live variables, then live components, then attached libraries, then the project's `design-system/` docs (`README.md`, then `design-system.md`), then this skill's defaults. When any of the first three return results, they decide tokens and components. Record a greenfield style in the project's `design-system/visual-style.md` when that folder exists. The templates in `assets/design-system/` are for users to copy; never read, apply, or write them on your own.
- **Tokens and themes.** Run `Print(GetVariables())` before any `SetVariables`, pass only the names it did not list (a key you pass overwrites that variable), and pass `replace: true` only when the user asked to rebuild the token set. A new document gets a `mode` axis with `light` and `dark` values on every colour variable. Every rendered fill, stroke, and text colour binds a `$variable`; raw hex on a rendered node is a bug.
- **Responsive.** Unless the user names other breakpoints, canonical frames are Mobile 390 × 844, Tablet 768 × 1024, and Desktop 1440 × 900, with content capped at the value of the `maxContent` variable (1200), written as a number, and prose under about 65ch. Use per-breakpoint sibling frames (`LoginPage_Desktop`, `LoginPage_Mobile`) or one fluid frame, one pattern per project. Gutters and per-breakpoint layout: [`references/layout.md`](references/layout.md#working-with-breakpoints).
- **Accessibility.** Five gates: contrast of 4.5:1 for body text and 3:1 for large text (24px and up, or 18.66px and up when bold) and UI parts, in both modes; hit targets of 44 × 44; colour never the only signal; names that map to roles (`PrimaryAction`, `FormError`); default, hover, focus, and disabled states on every component you build or extend. Fix a failure before you report done. Depth: [`references/accessibility.md`](references/accessibility.md).
- **File architecture.** A `Cover` frame at the canvas origin (owner, status, version, last update, scope, links) with the `context` that the reference requires, added to any file you open for design work. Top-level frames sit in named regions (`SourceOfTruth`, `BuildReady`, `UXStates`, `Responsive`, `Exploration`, `Archive`); a promoted exploration moves rather than being copied. Multi-screen flows use `Area / Flow / Step / Screen / State / Breakpoint` names (slashes in `name` only). Template and statuses: [`references/file-architecture.md`](references/file-architecture.md).

## Default workflow

Deviations are listed under [Load when](#load-when).

1. **Discover.** Run the entry protocol. Learn the active document and page, the selection, and what the document holds.
2. **Direction.** User direction wins: a screenshot, brand, URL, prose, or existing file. Synthesise typography, density, accent, surface treatment, and motion personality, and say it out loud so the user can correct it. Name the register, brand (marketing, landing, campaign, portfolio) or product (app, dashboard, settings, admin), from the task, then the file in focus, then project convention; ask once if unclear. With no direction, apply the defaults in the colour, typography, and AI-tell references below. When a planning skill ran first, keep only its product intent and aesthetic direction.
3. **Guides and inventory.** Read the runtime guides for the surface with `read_skill({ path: "guide/<name>.md" })`, and a `get_style` archetype when one fits the direction; drop guide or style values that conflict with the direction. Inventory components and tokens and hold a written list by id; if it is empty, say so.
4. **Plan before any write.** Name nine things, each a list or `none` with a reason: (a) the direction's concrete moves; (b) top-level frames by name, with state and viewport companions; (c) component ids from step 3; (d) the layout shape; (e) the state matrix of every interactive node, with a reason for each state skipped ([`references/states.md`](references/states.md)); (f) breakpoints, desktop plus mobile by default; (g) the fault states (404, 403, 500, 503, 408, 429, offline, partial failure; for auth also locked account, rate limit, server validation, expired session); (h) the surfaces before and after this one; (i) the `note` nodes you will ship. If an item stays open, return to steps 2 and 3.
5. **Build, screenshot, react.** Follow the [screenshot loop](#screenshot-loop). The first chunk on a new document reads `GetVariables()`, declares tokens, then the skeleton. Place each new top-level frame with `FindEmptySpace` in the call that inserts it. Fill images with `Generate` after reading `generate.md`. Before every `execute` call, check names, `context`, `metadata`, `$variable` bindings (number tokens for padding, gap, radius, and font size where the file has them; a `width` or `height` takes no variable), and the traps in [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md). After the first screenshot, check the direction match and fix one element that already reads AI-default before adding detail ([`references/design-eye.md`](references/design-eye.md)).
6. **Verify.** Each item is a gate. Taste: [`references/distinctiveness-checklist.md`](references/distinctiveness-checklist.md) and the four-question gate in [`references/iteration-patterns.md`](references/iteration-patterns.md). States: each planned state is a rendered variant or sibling, or an active `state` theme value, not only tokens. Viewports: each planned breakpoint has a frame you screenshotted. Fault states: rendered, or deferred in a `note` with a reason. Notes and metadata: all planned notes ship; every interactive node has `metadata`. Accessibility: the five gates, plus keyboard order, focus, and the `prefers-*` settings that apply. Flows: across screens, the modal-or-page choice, validation timing, and back behaviour are stated ([`references/flows.md`](references/flows.md)). Modes: one screenshot per theme value, with the screen frame's `theme` set to it, then set back to what it was. Layout health: a `Get` visitor that prints any `c.problems` and any zero-size container. Placeholders: every frame you built has `placeholder` cleared.
7. **Iterate or report.** Fix issues with targeted `Update` or `Replace`. When clean, report in one paragraph naming every frame, state variant, and note as Pen's `SKILL.md` asks, and stop at the user's requirements.

## Writing `execute` code

Signatures come from `execute.md`; traps and the translation of older vocabulary from [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md).

- **Rebind.** Start each follow-up call by rebinding the ids and coordinates it needs as literals from the previous response, or re-find the node by a unique name with `Get`. Globals persist per document, but another agent in the same document can overwrite yours ([`references/runtime-tools.md`](references/runtime-tools.md#execute-contract)).

## Screenshot loop

This loop screenshots each visual unit as it lands, where Pen's `execute.md` § Verifying reviews the finished page and then its details, on purpose: the user watches the canvas form, and each change is checked where it lands.

1. Build one visual unit per call: a skeleton, a section, a component, or a fix, about ten hand-written nodes, with loops for repeats. Batch non-visual sweeps (renames, `context`, metadata) in one call without a screenshot.
2. End the snippet with `TakeScreenshot([<smallest node containing the change>], "detail")`, never a whole page. Without `"detail"` the image fits within 400 px on its longest edge, too small to read spacing or small text; with it, up to 1440 px. A call that finishes a section first prints its `c.problems` with a `Get` visitor (the visitor is in `execute.md` § Print; printing it before the screenshot is this skill's rule).
3. Narrate in one or two specific sentences: what landed and what is off (*"the card is 360px wide; the title sits about 4px from the subtitle where 16 was planned"*).
4. The unit is done when its screenshot matches the plan and every deviation you named is fixed or recorded for the report. Then build the next unit; otherwise adjust and screenshot again.

Scan each screenshot for layout integrity, spacing rhythm, type rhythm, contrast, component fidelity (every library part is a `ref`), and direction fidelity. When a screenshot shows something you cannot measure, drop to numbers with a `Get` visitor ([`references/execute-cheatsheet.md`](references/execute-cheatsheet.md#verifying-a-slice)); the screenshot stays the verification path. When three iterations on one issue do not converge, stop and ask the user.

## Failure modes

| # | Case | Signal | Response |
|---|------|--------|----------|
| 1 | Server or app not reachable | No Pen tools, or `transport not connected to app: <name>` | Any Pen build works, on Linux or macOS. Start the app when it is not running; restart it when its socket file is gone ([`references/runtime-tools.md`](references/runtime-tools.md#app-not-reachable)). Otherwise check the server wiring ([`references/clients.md`](references/clients.md)). No CLI fallback. |
| 2 | No document open | `No document is open`, `Failed to access document "". A document needs to be open…`, or `read_skill` refuses | Pass the `uri` of the file the user named: Pen opens it. With no file named, use the project's `.pen` file that fits the task, else create an empty one next to its `.pen` files, and pass its `uri` ([`references/runtime-tools.md`](references/runtime-tools.md#no-document-open)). No other file tools. |
| 3 | Wrong target | The active document is not the file the user named | Pass the named file's `uri`; Pen opens it next to the active one. Never guess a `uri`. |
| 4 | Empty design system | No variables, no components, no library mentioned | Ask once: establish tokens and a style now, or formalise as patterns emerge. Point to `assets/design-system/` only if the user wants markdown docs ([`assets/examples/example-scaffold-system.md`](assets/examples/example-scaffold-system.md)). |
| 5 | `design-system/` holds code | The folder has `.tsx`, `.ts`, `package.json`, or similar | Do not overwrite. Ask where docs go: `design-system/docs/`, `docs/design-system/`, `.pen-design/design-system/`, or another path. |
| 6 | Library not attached | A named library's components are absent | Ask the user to import it in the app, then inventory again. If its path does not exist, say the doc is stale and ask whether to fix the doc or create the library. |
| 7 | `execute` fails | An error with an `editId` | Patch with `editId` plus `edits` after checking `pen-schema.md` and the cheat sheet. |
| 8 | Token clobber | `SetVariables` overwrote existing tokens | Tell the user and restore the values from the earlier `GetVariables` output; with none, list the overwritten names and ask for their values. |

## Load when

Task deviations:

- **Edit an existing node:** skip planning the tree; `Get` the node, then `Update` or `Replace`, inheriting the file's tokens and structure. Screenshot only visual changes.
- **Quick sketch or throwaway:** run steps 1 and 3 (inventory still decides components and tokens), then step 5 with this skill's defaults; skip the direction, the guides, the nine-part plan, and the taste gate. These exceptions hold for a sketch: it builds the default state only, ships no `note` nodes, and covers one breakpoint, with no fault states or flows; a screenshot unit is done when it matches what the user asked for. It keeps the other gates: contrast in both modes, hit targets, non-colour signals, role names, metadata, layout health, and placeholders. Its report names the exceptions.
- **Open-ended request** (no reference, users, or design system): before planning, ask once who uses it and why, what atmosphere, and what hard constraints. Skip when the file, a populated `design-system/`, a reference image, or a clear domain already answers.
- **Reference image:** name its layout pattern and aesthetic, then plan ([`references/iteration-patterns.md`](references/iteration-patterns.md) has the translation protocol).
- **Big screen** (over 30 elements): plan several calls, screen frame and columns first, then region by region.
- **Icon by name:** an `icon` node from the project's icon library, else one the schema lists; import an SVG only for a custom asset the user names ([`references/iconography.md`](references/iconography.md)).
- **Export deliverables:** `Export` with node ids, a format, and a destination; ask for the format and the destination when unstated. A screenshot is not a deliverable.
- **Build, implement, or hand off a .pen design in code** (design to code): [`references/code-handoff.md`](references/code-handoff.md).
- **Headless, CI, batch, or the `pen` CLI:** [`references/pen-cli.md`](references/pen-cli.md). Never log in or start a prompt-driven run unprompted.
- **Libraries:** [`assets/examples/example-import-library.md`](assets/examples/example-import-library.md); when to make a `.lib.pen`: [`references/composition-patterns.md`](references/composition-patterns.md).

References by topic:

- **Runtime tools, `execute` contract, recipes:** `references/runtime-tools.md`; property traps, old vocabulary, structural debugging: `references/execute-cheatsheet.md`.
- **Taste defaults with no direction:** colour in `references/color-and-contrast.md`, type in `references/typography.md`, elevation, radius, and optical tweaks in `references/layout.md`, AI tells in `references/distinctiveness-checklist.md`.
- **Register:** `references/brand.md`, `references/product.md`. **Greenfield picks:** `references/style-catalogue.md`, `references/colour-palettes.md`, `references/font-pairings.md` (worked: `assets/examples/example-style-selection.md`).
- **States (plan them in step 4), fault and empty screens:** `references/states.md` (worked: `assets/examples/example-error-screen.md`). **Flows, wizards, onboarding:** `references/flows.md`, `references/onboard.md` (worked: `assets/examples/example-form-flow.md`, `assets/examples/example-onboarding-flow.md`).
- **Forms:** `references/forms.md`. **Keyboard, focus, destructive actions, URL state:** `references/interactions.md`; component state design: `references/interaction-design.md`.
- **Components:** reading one in `references/component-anatomy.md`, designing one in `references/composition-patterns.md`, promoting repeats in `references/extract.md` (worked: `assets/examples/example-component-deep-dive.md`, `assets/examples/example-component-variants.md`).
- **Hierarchy and layout:** `references/visual-hierarchy.md`, `references/layout.md`, `references/layout-patterns.md` (worked: `assets/examples/example-marketing-page.md`, `assets/examples/example-pricing-table.md`, `assets/examples/example-settings-page.md`).
- **Files, Cover, regions, metadata, notes:** `references/file-architecture.md` (worked: `assets/examples/example-file-cover-and-sections.md`, `assets/examples/example-login-screen.md`).
- **Copy:** `references/microcopy.md`, `references/ux-writing.md`, `references/rewrite.md`. **Mobile:** `references/mobile-patterns.md` (worked: `assets/examples/example-mobile-app.md`). **Data and charts, sparklines, KPI cards:** `references/data-viz.md`, `references/chart-anatomy.md` (worked: `assets/examples/example-dashboard.md`, `assets/examples/example-data-visualization.md`).
- **Accessibility, performance, modern patterns, motion, industries:** `references/accessibility.md`, `references/performance-design.md`, `references/modern-patterns.md`, `references/motion-design.md`, `references/industry-patterns.md`.
- **Design feels off:** `references/iteration-patterns.md`, `references/design-eye.md`, `references/heuristics-scoring.md`, `references/cognitive-load.md`.
- **Directional passes:** bolder `references/amplify.md`, quieter `references/soften.md`, simpler `references/pare.md`, delight `references/delight.md`, production-ready `references/fortify.md`, performance `references/trim.md`, cross-context `references/port.md`, final polish `references/finalise.md`.

---
name: pen-design
metadata:
  version: "2.1.0"
description: Use this skill for any pen.dev work (formerly pencil.dev) — designing UI in a .pen file, editing an open Pen canvas, sketching or mocking screens, instantiating components from a .lib.pen library, reading an existing design system from a .pen or .lib.pen file, fixing Pen `execute` errors, or recovering from Pen MCP not-connected and no-document-open states. Pick it on any mention of pen.dev, pencil.dev, .pen, .lib.pen, "the Pen MCP", "the Pencil MCP", "the Pen canvas", or a design-system/ folder in a Pen context — even when the user phrases it casually, mid-sentence, or doesn't name the tool. This is the canonical skill for all Pen tasks; reach for it before any general design or frontend skill when Pen signals are present.
---

# Pen Design Skill

## How this skill relates to the Pen runtime

The pen.dev desktop app ships its own MCP server and its own agent documentation, and both change between releases. This skill does not freeze them. It owns the **process, taste, and review discipline** of designing in Pen. The connected server owns the **tool list, the node schema, and the editing API**.

- **Tested baseline.** Release 2.1.0 was checked against specific app and CLI versions, listed in [`README.md`](README.md#tested-versions). Treat them as a reference point, not a requirement: discovery below decides what is actually true.
- **Discover, do not assume.** Start every Pen task with the entry protocol in [`references/runtime-tools.md`](references/runtime-tools.md): list the tools the server exposes, call `get_app_state`, then load the runtime docs with `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`. If this skill and the runtime disagree about syntax or schema, the runtime wins. Say so and continue.
- **Edit live, in small visual chunks.** Default to editing the open pen.dev desktop canvas so the user can watch the design take shape. After each visual chunk, take a screenshot of the affected subtree, say what you see, then continue or adjust. See [Default workflow](#default-workflow).
- **Headless only when asked.** Use the CLI (`pen`, package `@pen.dev/cli`) only when the user explicitly asks for headless work or the context is unambiguously headless. Never fall back to it silently when the desktop server is unreachable. See [`references/pen-cli.md`](references/pen-cli.md).
- **Target files deliberately.** `execute`, `browser`, and `save` take the document as `uri`, a `file://` URI (builds before 1.2.22 called it `filePath`; use the name the live schema shows). Pass the document you mean to edit, normally the one `get_app_state` reports as active, and name it to the user before the first write. Never invent a path.
- **Never clobber user tokens.** Read existing variables before writing any. See [Themes](#themes-light--dark-always).
- **`.pen` files are opaque.** They are encrypted. Read and write them only through the Pen tools, never with file tools.
- **Collaborative canvas.** The user can edit while you work. Re-read nodes before changing them, and do not undo changes you did not make.
- **Names.** The product is pen.dev (formerly Pencil). The canonical CLI is `pen` from `@pen.dev/cli`. This skill is installed as `pen-design`; it was called `pencil-design` before v2.0.0, when the MCP server key `pencil` was also the documented default. The server key is arbitrary and only affects client tool names ([`references/clients.md`](references/clients.md)). Older tool names from earlier Pen releases are explained, not endorsed, in [`references/legacy-tool-migration.md`](references/legacy-tool-migration.md).
- **Client setup lives elsewhere.** Wiring the server into Pi, Codex, Claude Code, or another client, and how each client names tools, is in [`references/clients.md`](references/clients.md). Nothing in this file assumes a particular client or operating system.

## Mental model: what .pen files are

`.pen` files are JSON documents with a published schema ([the .pen format](https://docs.pen.dev/for-developers/the-pen-format)): a `Document` with `version`, optional `themes`, `imports`, `variables`, and a required `children` array. Every node has a unique `id` (no slashes), a `type`, and an optional `name`. They are version-controllable like code.

**Even so, in this skill you never read or hand-edit the file.** The server reports `.pen` files as encrypted and says to access them only through its tools. Reasons to go through the tools:

1. **Schema validation.** `execute` rejects malformed nodes and rolls back the whole snippet, so a failed call leaves no half-built state. A hand edit can corrupt the file.
2. **Live screenshots.** `TakeScreenshot` inside `execute` is the only way to see what the design looks like. The structure tells you nothing about aesthetics.
3. **Editor sync.** With the file open, the tool path keeps your changes and the user's in agreement. File-tool edits race the editor.

## Discipline rules (always apply)

Six rules apply to every design task, greenfield or edit, sketch or production. They're cheap to follow and expensive to retrofit. The default workflow below assumes them; when you skip one, name it out loud and say why.

### Naming

Every node you create gets a meaningful `name`. The default `Frame`, `Group`, `Text` names that the editor falls back to are unacceptable for anything you author programmatically. Rules:

- **Use PascalCase**, semantic, role-bearing: `LoginCard`, `EmailField`, `EmailLabel`, `EmailInput`, `SubmitButton`, `ForgotPasswordLink`. Not `Frame 1`, `wrapper`, `f4`.
- **Names should survive the file**, a maintainer reading layers six months later should know what each frame *is*, not where it sits.
- **Components named after their role**, not their visual treatment. `PrimaryButton`, not `BlueButton`. The visual treatment lives in style; the role lives in the name.
- **Inner wrappers count too.** A frame that exists only to apply auto-layout still has a role (`HeroContent`, `FieldStack`). If you can't name it, you don't need it.
- **Audit and rename as you go.** When you open or read an existing `.pen` file, scan the layer names you encounter (in `get_app_state` and `Get` output). Any node still named `Frame`, `Group`, `Group 2`, `Text 4`, or similar default-shaped names is a bug to fix in passing. Issue an `Update` renaming it as part of the same `execute` call where you're already touching that area of the file. Don't rename nodes you haven't read enough of to understand, that's worse than the default name. But once you've read a node's purpose, fix its name.

### Context

Every non-trivial node must have a `context` string. This is not optional, and not something to defer to a cleanup pass. An agent that builds a dashboard without populating `context` on any node has shipped a file that the next agent cannot understand without re-reading the whole design.

Required on: every reusable component (`reusable: true`), every page-level frame, every form field, every interactive element (button, link, tab, toggle, dropdown), every data display node (chart, table, KPI card, sparkline).

**Annotate behaviour, not visual specs.** `context` documents intent and behaviour the agent or developer can't infer from the visual: data source, validation rules, permission gates, analytics events, animation timing, accessibility roles, conditional logic, API dependencies. Don't annotate spacing, colour, or font choices. `Get` reads those directly, and duplicating them just rots the file when tokens change. Bad: *"Heading uses $textXl with $textMuted colour and 24px top padding"*. Good: *"Renders only when user has admin role; click triggers analytics event `report.export.start`."*

**Backfill missing context as you go.** When you read an existing node (via `Get`) that should have a `context` but doesn't, populate it via an `Update` in the same `execute` call where you're already working. The cost is one extra op; the value is a permanent improvement to the file. Do not invent context you can't ground in the design — if you can't tell what a node is for, leave its context blank rather than fabricate it.

### Components first

Before building anything from primitives, **look for an existing component that fits**. Building a button from a frame + text when a `Button` component already exists in the document or an imported library is a maintenance bug, it ships UI that won't update when the library does, and clutters the file with one-off lookalikes.


The check has two parts and you do both at the start of every design task:

1. **Scan the open document** for reusable components:
   ```js
   Get(n => n.reusable && Print(n.id, n.name))
   ```
   These are components defined inside the current `.pen`.

2. **Scan attached libraries.** Libraries are attached to a document in the app (Libraries tab in the left sidebar), not through `execute`. Ask `get_app_state` what it reports for the document, and ask the user which libraries are attached if that is unclear. Library components should then appear in the same scan and can be instantiated by id. The runtime guide says components cannot be referenced across files, while the product docs describe linked library instances, so confirm with one `Insert` of a `ref` before building on it (see `references/runtime-tools.md`). If the user expects a library that does not appear, or the `ref` fails, ask them to attach it or place the component through the app. Never edit the file's JSON to add it.

**Reading an unfamiliar component.** If the inventory surfaces a component you haven't used before, inspect it deeply before instantiating:

```js
Print(Get("<componentId>", { depth: 4 }))
```

In the result, look for: `slot` frames (content holes you fill via `descendants`), named children (their names or ids are valid `descendants` keys), and `theme` values (active states). A child at path `a → b → c` is addressable as `"a/b/c"` in `descendants`. See [`references/component-anatomy.md`](references/component-anatomy.md) for the complete guide with a worked example at [`assets/examples/example-component-deep-dive.md`](assets/examples/example-component-deep-dive.md).

Build a short mental inventory: what components exist, what they're called, what they're for. When the user asks for X (button, input, card, badge, modal), reach for a matching component first via a `ref` node with optional `descendants` overrides. Build from primitives only when:


- No matching component exists in the document or any attached library
- The user explicitly asks for a one-off ("just sketch a button, don't worry about reuse")
- The need is genuinely different from existing components in a way variants/overrides can't bridge, and even then, surface it: *"This pattern looks reusable, should I add a `<name>` to your `.lib.pen`?"*

If a component exists but its name doesn't quite match what the user said (`PrimaryButton` vs `SubmitButton`), use the existing component. Don't fork the library because of a naming preference.


### Themes (light + dark, always)

Every new document declares a `mode` theme axis with `light` and `dark` values. Every color variable carries both. No exceptions for "we'll add dark mode later": the variables are nearly free to declare upfront, and retrofitting a colorscape after the design exists is brutal.

**Before writing any tokens, read the existing ones:**

```js
Print(GetVariables())
```

If it returns a non-empty set, the document already has tokens the user may have customised. Treat those as authoritative and never re-declare a variable that already exists. `SetVariables` merges by default (`replace` is false), but any key you pass still overwrites that variable. Passing a full default suite silently clobbers user-configured tokens. Never pass `replace: true` unless the user asked to rebuild the whole token set.

Workflow for bootstrapping tokens:

1. `Print(GetVariables())`, then note which variable names already exist and which theme axes are declared.
2. Call `SetVariables` with **only** the variables absent from step 1. If the document already has a complete token set, skip bootstrapping.
3. Themed values register their axes automatically. There is no separate step to declare themes, and nothing needs to be written to the document root.

Concretely, for a genuinely empty document:

```js
SetVariables({
  surface: { type: "color", value: [
    { value: "#FAFAFA", theme: { mode: "light" } },
    { value: "#0B1117", theme: { mode: "dark" } }
  ] }
})
```

Pass only tokens that step 1 did not list. Variable names never start with `$`; properties reference them with `$` (`fill: "$surface"`).

Test under both modes by setting the page frame's `theme` property (`Update(pageId, { theme: { mode: "dark" } })`) and taking a screenshot before declaring the design done.

**No raw hex on rendered elements.** Every `fill`, `stroke`, and text colour on a node that renders must resolve to a `$variableName`. The variable's declaration carries both light and dark values. If a screenshot review surfaces raw hex on a rendered node (`#FFFFFF`, `#000000`, `#3B82F6`), that is a bug; fix it with an `Update` that binds the appropriate variable. Do not ship raw hex.

### Responsive

Design for the canonical breakpoints unless the user explicitly says otherwise. Frame dimensions are fixed; content widths and gutters are the levers:

| Breakpoint | Frame size | Content max-width | Side gutter | Column gap |
|------------|------------|-------------------|-------------|------------|
| Mobile     | 390 × 844  | 358               | 16          | 12         |
| Tablet     | 768 × 1024 | 704               | 32          | 16         |
| Desktop    | 1440 × 900 | 1200              | 120         | 24         |

Two layout patterns work; pick one per project and stay consistent:

- **Per-breakpoint frames** (recommended for marketing pages, dashboards, anywhere layout shifts dramatically). One frame per breakpoint, sibling to each other, sharing the same components and variables. Name them `LoginPage_Desktop`, `LoginPage_Tablet`, `LoginPage_Mobile`.
- **Single fluid frame** (recommended for app surfaces with predictable scaling). One frame using `width: "fill_container"` and well-tuned auto-layout that holds together as the parent resizes. Test by resizing the canvas frame.

Bind content max-width to `$maxContent` (default 1200) so projects can override globally. Body text never exceeds ~65ch comfortable reading width, pick the tighter of `maxContent` or `65ch * font-size` for prose blocks.

### Accessibility

Five non-negotiable checks that run as part of step 6 verification:

1. **Contrast.** Body text against its background ≥ 4.5:1 (WCAG AA). Large text (≥ 24px) and UI components ≥ 3:1. Verify under both light and dark themes, a token that passes in one mode often fails in the other.
2. **Hit targets.** Interactive elements ≥ 44 × 44 (touch). Icon-only buttons must hit this even when the icon is 16px.
3. **Color is never the only signal.** Errors get an icon AND red. Success gets an icon AND green. Status pills get text AND color.
4. **Names map to roles.** Use `name` to convey a11y role: `PrimaryAction`, `FormError`, `SectionHeading`. Code generators downstream consume these.
5. **Component states cover keyboard focus.** When you build or extend a component, define default / hover / focus / disabled states, even if the focus state is only a 2px outline. Skipping focus states ships inaccessible UI by default.

If a check fails, fix it before reporting done. Don't note it as a TODO.

For deeper coverage (ARIA roles, focus order, screen-reader content, RTL & internationalisation, dynamic type, `prefers-contrast` / `prefers-reduced-transparency`), see `references/accessibility.md`.

### File architecture

A `.pen` is a file other people (and other agents) will open later. Three rules keep it navigable.

**Cover frame.** Every `.pen` opens with a top-level frame named `Cover` at canvas origin. Inside it: file owner, status (one of `Discovery`, `In design`, `Design review`, `Engineering review`, `Ready for build`, `In build`, `QA`, `Shipped`, `Deprecated`), version, last-updated date, scope (in / out), links (brief, ticket, prototype, design-system). Without a Cover, no one can answer *"is this safe to build from?"* in under 30 seconds. The Cover's `context` reads `"File operating manual: owner, status, version, scope, links."` and its children are text nodes for each field. Backfill a Cover into any `.pen` that doesn't have one when you open it for real work.

**Section frames as canvas regions.** Top-level frames belong in named sections, positioned in distinct canvas regions: `SourceOfTruth` (approved current), `BuildReady` (current iteration in flight), `UXStates` (state matrices), `Responsive` (per-breakpoint), `Exploration` (drafts and rejected directions), `Archive` (superseded). Use `FindEmptySpace` between sections so they don't overlap. Never place an exploration frame inside the SourceOfTruth region or vice versa. The whole point is that a code generator (or a teammate) can answer *"which is canonical?"* without asking. When an exploration is promoted, move it; don't dual-track it.

**Hierarchical frame naming for flows.** Multi-screen flows extend the PascalCase rule with a `/`-delimited path:

```
Reporting / Export / 03 / Configure / ValidationError / Desktop
```

The path is `[Area] / [Flow] / [Step] / [Screen] / [State] / [Breakpoint]`. Slashes are forbidden in node `id` (the schema rejects them) but allowed and recommended in `name`. Single-screen designs keep the simple PascalCase form (`LoginCard`); multi-screen flows use the path so file navigation stays sane at scale.

For full file-set patterns (single `.pen` vs multi-`.pen` project layouts, completeness checklists per project type, source-of-truth designation), see `references/file-architecture.md`.

### Design completeness

Before declaring a design done, confirm three coverage areas. Each has a dedicated reference loaded on demand:

- **States**, every component you authored has the states it needs (per `references/states.md`); every page has the fault states the project's `states.md` requires (404 / 500 / offline / empty / loading).
- **Flows**, if the design crosses screens, modal-vs-page choice is justified, validation timing is documented, back-stack behavior is explicit (per `references/flows.md`).
- **Accessibility**, beyond the 5 baseline checks above, the design accounts for keyboard nav, focus order, and the `prefers-*` media queries when relevant (per `references/accessibility.md`).

A design that ships only the default state of every component or the happy path of every screen is incomplete.

## Aesthetic foundation

Where the discipline rules govern *correctness*, this section governs *taste*. The user's direction wins; the negative-space defaults below catch what it doesn't cover.

### Precedence (the most important rule on this page)

1. **User direction wins.** If the user has supplied a screenshot, named a brand or product, pasted a URL, or described an aesthetic in prose, follow that direction. Synthesise the aesthetic properties from the input, typography, density, accent strategy, surface treatment, and apply them for the session.
2. **Negative-space defaults** (below) apply when no direction was given.

When in doubt, the user's direction is the answer.

### Register: brand or product

Every Pen task is one of two registers, and naming it shapes the defaults you reach for:

- **Brand**, marketing pages, landing pages, campaign sites, conference microsites, portfolios. Design *is* the product. Allow more chroma, larger type, broader rhythm, expressive layout. Anti-references (the brand wanting to look unlike its category) drive the most important moves.
- **Product**, app surfaces, dashboards, settings, admin tools, configuration screens. Design *serves* the product. Restrained chroma, tighter rhythm, predictable layout, information density that doesn't compete with the data.

Identify the register at the start of step 2, before any specific aesthetic moves. Order of evidence: (1) cue in the task itself (*"landing page"* vs *"dashboard"*); (2) the file or page in focus; (3) any project convention you've already seen. First match wins. If you can't tell, ask once.

Both registers share the discipline rules above. The negative-space defaults below assume product; the brand register can push past them when the direction warrants it. For the deep per-register guidance (anti-references, aesthetic lanes, register-specific colour and typography moves), load [references/brand.md](references/brand.md) or [references/product.md](references/product.md) depending on the register.

### Negative-space defaults

When no user direction was given (a quick sketch, a one-off doodle), these defaults stop the design landing in AI-generic territory:

- **Two-role architecture.** A working colour system has 4–5 neutrals (surface, surfaceMuted, border, textPrimary, textMuted) carrying structure and 1–3 accent colours carrying action, status, and emphasis. Every colour you bind serves a functional role; decorative colours that don't communicate anything are noise. When the project has no `tokens.md`, declare the neutral five first, then the action accent, before drawing anything.
- **One accent, low saturation.** Within the 1–3 accent slots, use at most one *competing* hue per design. Multiple competing accents (a blue button next to a purple link next to a teal badge) are an AI tell. Keep saturation under ~80% for primary accents; reserve full saturation for status colours (success/warning/error) where the loudness is the message.
- **Neutrals from one family.** Pick Zinc *or* Slate *or* Stone and stay there. Mixing warm and cool greys in the same design looks accidental.
- **Hue tinting on non-neutral surfaces.** When a region's background is coloured (a brand-tinted hero, a coloured card), tint borders, shadows, and secondary text *toward* the background hue, not pure neutral. Fully neutral greys on a warm-tinted surface read accidental; a slightly warmed grey reads intentional. Same logic in reverse for cool surfaces.
- **Interactions increase contrast.** `:hover`, `:active`, and `:focus` states carry *more* contrast than the resting state, never less. A button that dims on hover is broken; the affordance should pull the eye in, not push it away. Common recipe: hover bumps fill 5–10% darker (light mode) or lighter (dark mode); focus adds the 2px `$focusRing` outline; active compresses scale to ~0.98 momentarily.
- **Never bind raw `#000000` or `#FFFFFF` for surfaces.** Use a `surface` / `surfaceInverse` variable that resolves to Zinc-950 / off-white (e.g. `#FAFAFA`). Pure black against pure white is the strongest visual AI tell after Inter.
- **No neon, no glow shadows, no purple/blue gradient text on headings.** If the project's `tokens.md` declares a brand gradient, use it as declared and only there.
- **Colour-blind safety.** Categorical colour used to distinguish data (chart series, status pills, category tags) must work for deuteranopia and protanopia. Never red/green-only distinctions; always pair colour with shape, icon, or text. For chart-specific palettes, see `references/data-viz.md`.

### Typography defaults

When `design-system/tokens.md` doesn't pin a font stack, default by project type:

- **Dashboards / software UIs:** `Geist` + `Geist Mono`, or `Satoshi` + `JetBrains Mono`.
- **Marketing / editorial:** `Cabinet Grotesk` or `Satoshi` for display; pair with a modern serif (`Fraunces`, `Instrument Serif`, `Editorial New`) only if the brand warrants it.
- **Banned by default:** `Inter` (overused to the point of being an AI signature), generic serifs (`Times New Roman`, `Georgia`, `Garamond`, `Palatino`).
- **Body width:** body text caps at ~65 characters per line (matches the Responsive rule).
- **High-density layouts:** when density is "dense", numerics use a monospace font so columns of figures align — even inside otherwise sans-serif UI.
- **Tabular numerics.** Any column of numbers (tables, dashboards, price grids, comparison cards) uses `font-variant-numeric: tabular-nums` so digits align by column width. Proportional numerals in aligned columns produce visible jitter that no amount of spacing can hide. Note this in the component's `context` so the engineer ships the CSS.
- **Heading balance.** Multi-line display headings use `text-wrap: balance` to avoid orphan single words on the last line. The single-word orphan (*"Build delightful product/experiences for/teams"*) is the most common typography AI tell after font choice.
- **Non-breaking spaces in microcopy.** Bind values to their units so they never split across a line break: `10&nbsp;KB`, `⌘&nbsp;+&nbsp;K`, `v1.2`, `Mr.&nbsp;Smith`. Document the intent in `voice.md` if the project has one.
- **Optical sizing.** When using a variable font that exposes `opsz`, set the optical size axis to match the rendered size (small text uses small-optical, display uses display-optical). Otherwise the type loses its proportions at extremes.

### Shadows & elevation

Layered shadows read more physical than single drops. The minimum baseline pattern is two layers: an ambient layer (low offset, soft) plus a direct-light layer (modest offset, slightly tighter):

```
box-shadow:
  0 1px 2px rgba(0, 0, 0, 0.06),    /* ambient */
  0 4px 12px rgba(0, 0, 0, 0.10);   /* direct */
```

In Pen, each layer is one entry in `effect`: `effect: [{ type: "shadow", shadowType: "outer", offset: { x: 0, y: 1 }, blur: 2, color: "#0000000F" }, { type: "shadow", shadowType: "outer", offset: { x: 0, y: 4 }, blur: 12, color: "#0000001A" }]`. Bind the color to a variable when the project has a shadow token.

A single drop shadow at 40% opacity is the AI default; reach for the layered pair instead, even at the lowest elevation tier. For the project's full elevation scale and dark-mode alternatives (where shadows give way to inner glows or 1px borders), document the elevation scale in `design-system/elevation.md` if the project has one, or treat the two-layer shadow above as the baseline.

**Nested border-radius: child ≤ parent.** A child element's `border-radius` must always be less than or equal to its parent's. Concentric curves read intentional; mismatched curves read accidental. A 12px card with 8px inner inputs is correct; a 12px card with 16px inner inputs is broken. Where the parent radius is `r` and the child sits flush inside `p` pixels of padding, the visually-correct child radius is `r - p`, not the same value. This rule has no exceptions. Even where the maths comes out to a half-pixel, snap to the nearest integer in the right direction (down for child, never up).

### Optical precision

Geometry isn't always perception. The eye reads "centred" differently from the calculator.

- **±1–2px adjustments where the eye disagrees with the maths.** Most common case: an icon inside a circular button reads off-centre even when the icon's bounding box is geometrically centred, because the icon's *visual* weight isn't where its bounding box suggests. Nudge it 1–2px in the direction the eye expects. Same logic for triangle play icons (reads off-centre until you offset them toward the right).
- **Balance icon and text contrast.** When you pair an icon with a text label, the icon usually wants to be slightly muted (70–80% opacity, or a step lighter in the colour token) so the text reads as primary. Equal-weight icon and text creates two competing focal points; the user doesn't know which to read first.
- **Optical centre vs geometric centre.** A modal's vertical position should sit slightly above geometric centre (typically 40–45% from top, not 50%). Geometrically-centred modals on tall viewports look like they're sinking. Same for hero text in a frame with imagery below.

For deeper composition principles (visual weight, eye flow, density strategy), see `references/visual-hierarchy.md`.

### Content & microcopy

The text in a design carries as much taste as the visuals. A few rules apply to almost everything you author:

- **Active voice, second person, title case for UI labels.** "Install the CLI" beats "The CLI will be installed". "Your settings" beats "My settings". "Save changes" beats "save changes".
- **Numerals for counts and quantities.** "8 deployments" beats "eight deployments"; readers scan numbers faster than spelled-out words.
- **Action-specific button labels.** "Save changes", "Send invite", "Create project". Never use "Continue", "Submit", "OK", or "Proceed" for a first-party action. Generic labels force the user to look elsewhere on the screen to understand what they're committing to.
- **Error messages guide the exit.** State what happened, why if non-obvious, and what the user can do next. *"We couldn't save your changes; your network dropped. Try again, or copy your draft below."* Never just *"Something went wrong"*.
- **Empty state copy encourages and guides.** Show what's possible, not what's missing. *"Your first project lives here. Create one to get started."* beats *"No projects yet."*.

For the full microcopy framework (voice axes, headlines, confirmation patterns, localisation), see `references/microcopy.md` (when present in your project) or follow the rules above.

### Self-critique gate

Before declaring a design done, take 60 seconds to run four questions:

1. **Could a non-designer recognise this as the brand's voice or industry?** If the design could belong to any product, you haven't committed hard enough. Pick one direction (typography, atmosphere, layout) and lean.
2. **Where does the eye go first / second / third?** Trace the path. Does it match the priority of the page (primary action / context / secondary)?  If the eye lands on a decorative element first, demote it.
3. **What's decorative-only that doesn't communicate meaning?** If a colour, a shape, or a flourish doesn't carry information or atmosphere, remove it. Decorative noise is the most common AI tell.
4. **What single change would make this feel less AI-generated?** If you can name one (a custom illustration, a typography swap, an asymmetric layout, a textured surface), make it. If you can't, the design is probably fine; if you can, the design is definitely improved.

Fix what surfaces. Don't ship the design without running the gate; don't note the four questions as a TODO. For specific rescues per failure mode (too busy, too sparse, too generic), see `references/iteration-patterns.md`.


### Design source priority

Before any design work, establish what the project already has. The live `.pen` document is the authoritative design system. The packaged templates in `assets/design-system/` are user-facing reference docs — never read or applied by the agent automatically.

Priority order (highest → lowest):

1. **Live `.pen` variables** — `Print(GetVariables())`. Any non-empty result means tokens are established. Do not consult any packaged template for token decisions; use what's there.
2. **Live `.pen` components** — `Get(n => n.reusable && Print(n.id, n.name))`. Any matching components are the project's component library. Build with them; do not invent equivalents.
3. **Attached `.lib.pen` libraries** — whatever `get_app_state` reports and the user confirms are attached. Their variables and components are authoritative across the whole project.
4. **Project `design-system/` docs** — if steps 1–3 yield nothing, check for a `design-system/` folder in the project root. Read `README.md` then `design-system.md` to understand intent; use that to bootstrap `.pen` variables via `SetVariables`.
5. **Skill defaults** — only when steps 1–4 yield nothing. Apply aesthetic reasoning from the discipline rules and reference files in this skill.

**If steps 1–3 return results, steps 4 and 5 are irrelevant for token and component decisions. The live file wins.**

### Anti-patterns (AI tells — never ship these)

These patterns immediately read as machine-generated. Treat each as a bug to fix in passing if you see it in an existing file:

- Pure `#000000` or `#FFFFFF` bound directly (use a variable resolving to off-black / off-white).
- `Inter` as the UI font, or generic serifs (`Times`, `Georgia`, `Garamond`) for display.
- Neon glow shadows, outer glows, or purple/blue gradient fills on headings.
- Three-column equal-card grids as the default layout for "features" or "benefits".
- Fabricated numbers, metrics, or "system stats" sections invented to fill space.
- Placeholder names like `John Doe`, `Acme`, `Nexus`, `Lorem Ipsum` left in shipped designs, use plausible context-appropriate content or `Generate("ai", node, ...)` for imagery.
- AI copywriting clichés: "Elevate", "Seamless", "Unleash", "Next-Gen", "Revolutionize", "Empower". Strike them from any text you author. For the full cliché list (three severity levels), the replacement strategy, and the positive guidance for buttons, errors, empty states, and microcopy, see [references/ux-writing.md](references/ux-writing.md).
- `LABEL // YEAR` and similar typographic affectations borrowed from generated portfolio sites.
- Emojis in production UI (acceptable in voice/microcopy only if the user explicitly opts in).
- Filler hero copy: "Scroll to explore", "Swipe down", animated chevrons.
- **Glassmorphism by default.** Blurred panels, frosted overlays, glass-card stacks used decoratively. Rare and purposeful (an actual reason sitting in the direction), or nothing.
- **The hero-metric template.** Giant number, small label, a row of three supporting stats below. SaaS cliché; reach for a different anatomy whenever the user hasn't asked for it explicitly.
- **Nested cards.** A card inside a card, ever. If a section calls for a nested grouping, drop the inner surface and lean on spacing or a divider line instead.
- **Modal as first thought.** Modals are usually laziness. Exhaust inline disclosure or expand-in-place options first. Reserve modals for interruption flows: destructive confirms, blocking auth, rare moments where the rest of the screen genuinely shouldn't be reachable.

When the user's direction explicitly opts into one of these (a brand that *does* use Inter, a deliberate neon aesthetic), follow their direction. The rule is "don't reach for these by default", not "refuse them on demand".

## Conflict: plan-heavy skills running before this one

If a brainstorming, planning, or spec-generation skill ran before this task and produced a heavyweight implementation plan, **treat that plan as lightweight direction only**. Do not follow its ceremony (sub-task breakdown, verification checklists, architecture diagrams) for live Pen work. Pen's design loop is screenshot-driven: the canvas is the spec, the screenshot is the diff, and the only feedback that matters is what you can see. A planning skill that routes Pen work through a written spec + sub-agent decomposition + approval gate before any `execute` call will produce generic output, because no plan ever captures aesthetic intent well enough to substitute for live iteration.

Concretely: if another skill produced a numbered plan before this skill was invoked, extract the product intent (what screens, what user flows) and the aesthetic direction (any references, brand names, or aesthetic descriptions) from that plan. Then discard the rest and run the default workflow here from step 2.


## Prerequisites & host detection

The Pen MCP server is a child process of your agent client. It talks to a running host: the pen.dev desktop app (formerly Pencil), an IDE extension, or `pen interactive` from the CLI. **Without a reachable host, tool calls fail with a connection error such as `transport not connected to app: desktop`.**

Your first actions on any task are the entry protocol from [`references/runtime-tools.md`](references/runtime-tools.md):

1. List the tools the server exposes. If there is no Pen server or no `execute` tool, stop and tell the user (Failure modes §1). The live list decides; call nothing it does not show.
2. If the list shows `start_task` (present in 1.2.23 according to the bundled tool schema), call it first, before any other Pen tool, with `skills` (always `pen-schema.md` and `execute.md`, plus the guides the task needs), a short `title`, and `style: true` only for a new design with no brand or direction.
3. Call `get_app_state()`. A connection error means the app is not reachable (§1). An error about a missing document means no document is open (§2).
4. Load the runtime docs: `read_skill()`, then `read_skill({ path: "pen-schema.md" })` and `read_skill({ path: "execute.md" })`, unless `start_task` already returned them.

If it errors, **stop**. Tell the user what failed and what to do. Do not silently fall back to the CLI: the user expects to see what you are doing.

## Default workflow

This is the reflex sequence for any design task. Follow it; deviate only at the branch points listed in the next section. The flow is **taste-first**: aesthetic direction leads, the build executes against it, and a single distinctiveness pass catches "this is still generic" before declaring done.

1. **Discover the runtime + locate context.** Run the entry protocol above. On success, determine: which `.pen` document is active (and therefore which document `uri` you will pass), what is selected, and what the document already contains. Say which file you are about to edit.

2. **Understand aesthetic direction.** Before any planning, determine what the design will look like. Read any direction the user has given: a screenshot, a brand name, a URL, a prose description, or an existing design file. If direction was given, synthesise the key aesthetic properties from it, typography pairing, density, accent strategy, surface treatment, motion personality, and announce what you understood. Name the direction out loud: *"this reads as a dense data-product: monospace figures, hairline borders, no shadows"*, so the user can correct course early. If no direction was given, fall through to the negative-space defaults in the Aesthetic foundation. Skip this step for quick sketches and throwaway mocks.

3. **Load guides + inventory components.** Read the runtime guides that match the surface with `read_skill({ path: "guide/<name>.md" })`. The runtime `SKILL.md` quick reference indexes them: `web-app`, `mobile-app`, `landing-page`, `table`, `tailwind`, `design-system`, `slides`, `code`, `components`, `make-website-responsive`, `add-stacked-animations`, plus task docs such as `whiteboard.md` (list in `references/runtime-tools.md`). If the direction names a style archetype, or none was given and one would help, call `get_style()` to list archetypes and `get_style({ name })` to load one (it may return required params). Read the guides for **schema rules** (layout, node types, sizing syntax) and accessibility checks. Treat stylistic defaults in them critically and filter any that conflict with the user's stated aesthetic direction. When a guide and the discipline rules in this file differ, take the guide's schema and syntax and this file's process.

   **Then inventory components and tokens** per the Components-first rule above: `Get(n => n.reusable && Print(n.id, n.name))`, and `Print(GetVariables())`. By the end of this step, hold a written list of the components available by id. If the list is empty, name that to the user before continuing. Step 4 must reference this list when planning; step 5 must reference it when issuing code. An agent that names 'a button' instead of the `ButtonPrimary` id has not done step 3.

4. **Plan.** State a plan to the user before any write. A production-grade plan covers **nine things**, not four. Skipping any of (e) to (i) is what produces a generic, happy-path-only deliverable:
   - (a) **Aesthetic direction summary** from step 2, the concrete moves you're applying (typography, density, accent, surface treatment).
   - (b) **Top-level frames by name**, including state variants and viewport companions (see e/f below).
   - (c) **Library component ids** you will instantiate, from step 3's inventory.
   - (d) **Layout shape** in one phrase.
   - (e) **State matrix.** For every interactive node (button, link, input, toggle, tab, dropdown, card-as-target), name which states ship: default, hover, focus, pressed, disabled, loading, error, success, skeleton, empty. The states you skip must be justified. Default-only is almost never acceptable for a surface that real users will touch. Render each state either as a sibling frame inside a `reusable` component, or via the `state` theme axis (see `references/states.md`). Token declarations alone are not state design.
   - (f) **Viewport coverage.** Name every breakpoint you will ship. Desktop-only is a deviation that needs a reason; default coverage for a screen-level surface is desktop + mobile, named explicitly (e.g. `SignIn_Desktop` + `SignIn_Mobile`). Use the canonical breakpoints in the responsive section unless the user has named others.
   - (g) **Edge cases.** Enumerate the screen-level fault states that apply: 404, 403, 500, 503, 408, 429, offline, partial-failure (see `references/states.md` § Screen-level fault states). For an auth surface, also: account-locked, rate-limited, server-side validation error, expired-session redirect. Name which ones ship and which are deferred.
   - (h) **Flow context.** Name the surface before and after this one in the user's flow. "Sign-in card" alone is not a flow; "marketing /pricing → /signup → email verification → workspace selector → /app" is. The surrounding surfaces shape the copy, the error fallbacks, and the back-stack behaviour.
   - (i) **Annotation commitments.** List the `note` nodes you will ship alongside the design: state contract, accessibility contract (contrast pairs, focus order, ARIA roles), validation copy variants, motion contract, analytics events, i18n notes. These are not optional polish; they are part of the deliverable. See § Metadata and annotations below.

   If you cannot name all nine, the plan is incomplete. Return to steps 2 and 3 (and load `references/states.md`, `references/flows.md`, `references/onboard.md`, `references/interaction-design.md` as relevant before re-planning).

5. **Build, screenshot, react.** Work in small visual chunks: one skeleton, one section, one component, or one targeted fix per `execute` call. Hand-write roughly ten or fewer nodes per chunk and use a loop for repeated children inside the same unit. Large non-visual sweeps (renames, `context` backfills, metadata) can be batched in one call. Make each chunk's snippet **end with `TakeScreenshot` of the smallest node that contains it**, then narrate what you see in one or two sentences (*'the form card landed at 360px wide; the title sits tight against the subtitle, gap looks about 4px when it should be 16'*) and either keep building or issue a small adjustment. The user is watching; they should see the design take shape on the canvas as you work, with each chunk visible.

   **First chunk on a new document:** read `GetVariables()` first, then declare design tokens with `SetVariables` (themed values like `{ value: "#FAFAFA", theme: { mode: "light" } }` register the `mode` axis automatically), then issue the skeleton. Every new top-level frame is created with `placeholder: true` and `clip: true`, and `placeholder` is cleared per frame as each frame is complete. Choose its position with `FindEmptySpace` so it never overlaps existing content. Keep ids in variables (`pageId=Insert(...)`), never set `id` yourself. For images use `Generate` rather than placeholder rectangles (read `read_skill({ path: "generate.md" })` first). The property vocabulary and traps are in [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md).

   **Pre-flight checklist (run mentally before sending every `execute` call):**
   1. **Name?** Every node has a meaningful PascalCase `name` (no `Frame 1`, `wrapper`, `f4`).
   2. **Context?** Every page-level frame, every reusable component, every form field, every interactive element (button, link, tab, toggle, input, dropdown), and every data-display node has a `context` string in this call. Do not defer.
   3. **Variable bindings?** Every rendered colour resolves to `$variable`, not raw hex. Sizes use number tokens where possible.
   4. **Layout / sizing consistency?** Children intended to span the cross axis use `width: "fill_container"` (vertical parent) or `height: "fill_container"` (horizontal parent), not the unsupported `alignItems: "stretch"`. Text nodes have a visible `fill` and the right `textGrowth` (`auto` for single-line; `fixed-width` plus an explicit or `fill_container` width for wrapping).
   5. **Placeholder?** Every new top-level frame carries `placeholder: true`; the flag is removed in a later `Update` once the frame is complete.
   6. **Schema vocabulary?** `content` for text, `icon` nodes for icons, `stroke` + `strokeWidth` for borders. See the cheat sheet.

   If any item is missing, fix the call before sending. Backfilling later costs round-trips and risks the chunk-context fading from memory before the rule fires.

   **First-screenshot protocol.** After placing the skeleton and taking the first screenshot, run this check before continuing with detail work:
   1. **Direction match:** does this match the aesthetic direction stated in step 2? If the user gave a reference, compare directly. If you used negative-space defaults, verify nothing reads as AI-generic.
   2. **Drift signal:** name one element that already looks AI-default and fix it before continuing (e.g. "card has a drop shadow that wasn't in the direction; fixing now with `Update(cardId, { effect: [] })`").
   If either check fails, fix it before adding any detail. A wrong skeleton under 60 nodes is nearly unrecoverable. For a fuller 5-question diagnostic, read `references/design-eye.md`.

6. **Verification checklist + accessibility.** Once visual chunks are done, run all of the following. Each is a gate, failing any one of them means the design is not done.

   - **Taste pass**, 9-question distinctiveness check from `references/distinctiveness-checklist.md`. Fixes via targeted `Update` or `Replace` + re-screenshot.
   - **State coverage**, for every interactive node named in step 4 (e)'s state matrix, verify the state ships either as a rendered sibling (`Button_Hover`, `Input_Error`, etc.) or as an active `state` theme-axis activation backed by state-conditional variables. Default-only is a fail. Token declarations without rendered or activated variants are a fail.
   - **Viewport coverage**, every breakpoint named in step 4 (f) has its own frame on the canvas, screenshot-verified.
   - **Edge-case coverage**, every fault state named in step 4 (g) is rendered or explicitly deferred with a reason captured in a `note` annotation.
   - **Annotation coverage**, every commitment named in step 4 (i) ships as a `note` node alongside the design. State contract, accessibility contract, validation copy, motion contract, analytics events, i18n notes, each one a discrete `note` so future readers can find it.
   - **Metadata coverage**, every interactive node carries `metadata` with at least: `{ type: "interactive", testId, analytics?, aria? }` (see § Metadata and annotations).
   - **Accessibility**, five checks: contrast under both modes (WCAG AA on body text and interactive surfaces), 44×44 hit targets, colour-not-only signal, semantic `name` and `context`, focus states declared and rendered.
   - **Mode parity**, one screenshot in each declared theme axis value (typically `light` + `dark`).
   - **Layout health**, a `Get` visitor over each finished screen that prints any node with `c.problems` (clipped content) and any collapsed (0-size) container.

   Structural reads with `Get` are for debugging when a screenshot reveals something off and you need numbers. They are not the verification path. The screenshot loop is.

7. **Iterate or report.** If verification surfaced issues, return to step 5 with targeted `Replace` or `Update` calls. If clean, summarise what landed in one paragraph, name every frame, every state variant, every annotation note shipped, and stop. Do not keep polishing past the user's stated requirements.

## Metadata and annotations

Every interactive node (button, link, input, toggle, tab, dropdown, card-as-target) carries a `metadata` object that travels with the file and feeds engineering, QA, and analytics hand-off. Every screen-level surface ships a set of `note` nodes positioned beside (not inside) the design frame on the canvas.

### Metadata on interactive nodes

`Entity.metadata` is `{ type: string, [key: string]: any }`. Use these keys:

- `metadata.type`, required. `"interactive"` for buttons / links / form controls / toggles. `"display"` for data nodes (KPI cards, table cells with data). `"static"` for visual primitives.
- `metadata.testId`, short, stable, kebab-case. Used by QA automation. Example: `"signin-submit-button"`.
- `metadata.analytics`, `{ event: "<event-name>", props?: { ... } }`. The analytics event that fires on the primary interaction. Example: `{ event: "auth.signin_attempt", props: { method: "password" } }`.
- `metadata.aria`, `{ role?: string, label?: string, describedBy?: string }`. ARIA role and label for accessibility hand-off when the rendered semantics don't match the visual role.
- `metadata.copy`, `{ namespace: string, key: string }`. i18n string key for the visible content when the design captures translatable copy.
- `metadata.validation`, for form inputs only: `{ required: boolean, pattern?: string, errorCopy: { format?: string, required?: string, mismatch?: string } }`.

Set metadata in the same `execute` call where you create the node. Do not defer.

### Annotation `note` nodes (one per concern)

Every screen-level surface ships these `note` nodes as siblings of the design frame, positioned to the right of the canvas at consistent spacing (e.g. 80 px gutter). Each note covers exactly one concern:

1. **State contract**, every interactive node and the states it ships. Tokens cited by name.
2. **Accessibility contract**, contrast pairs (with computed ratios), focus order, ARIA roles, keyboard map.
3. **Validation copy**, for every form field: the empty-error message, the format-error message, the server-error message. Plus the submit-time card-level error copy.
4. **Motion contract**, durations and easings for each transition (hover, focus, pressed, page-load, submit-success).
5. **Analytics events**, every fired event with name and props. Cross-references the `metadata.analytics` entries.
6. **i18n notes**, string-length tolerances (German labels expand 30%+), RTL considerations, locale-specific copy variants.
7. **Flow context**, what precedes and follows this surface. Back-stack behaviour. Deep-link handling.

`note` nodes (schema 2.22) take `content` and an optional `color` (default `#FEE484`); they have no text styling, `fill`, `stroke`, or `effect`. `prompt` and `context` node types no longer exist (`context` remains a string property on every node). They don't render in `TakeScreenshot`; they live for the human or agent reading the `.pen` in the editor.

Do not bundle multiple concerns into one note. One concern per note keeps them findable and editable.


## Design intelligence: when to deviate

The default workflow assumes a fresh, end-to-end design. Most tasks aren't that. Deviate as follows:

- **"Edit the X" or "change the Y to Z".** Skip step 4's plan-the-tree work. `Get` the affected node first to see its current shape, then issue `Replace` (full swap) or `Update` (property-level) calls. The aesthetic direction step still applies, but it inherits from the existing design (read its tokens and structure to stay consistent). A `Get` visitor on the changed node is usually enough; screenshot only if the change was visual.
- **"Use my design library" / library is imported.** After step 3, check that the library's components appear in the inventory. If they do, instantiate them with `ref` nodes, never re-build a Button from primitives when one exists. If the library isn't attached, ask the user to import it in the app (Libraries tab); see `assets/examples/example-import-library.md`. Never edit the document's JSON to add it.
- **User mentions an icon by name.** Always reach for an `icon` node (libraries: `lucide`, `feather`, `Material Symbols Outlined` / `Rounded` / `Sharp`, `phosphor`). If the project has declared a specific icon library, use that. Don't import an SVG unless the user is naming a specific custom asset.
- **Big screen (>30 visible elements).** Plan multiple `execute` calls before starting. Build the page-level frame and main columns first, screenshot, then fill in region by region. Cramming a whole page into one call is asking for ordering bugs and an unreadable error.
- **"Quick sketch" / "throwaway" / "just mock something up".** Skip steps 2 (aesthetic direction) and 3 (guides + inventory) entirely. Go straight from step 1 → step 5 using the negative-space defaults in the Aesthetic foundation. Verification still happens, but the taste pass also skips.
- **User shows you a reference image.** This is the canonical input for step 2 (aesthetic direction). Read the image, name the layout pattern and aesthetic direction out loud (e.g. "split-screen with hero left, form right; dense, dark, monospace figures"), then plan the tree.
- **Adding frames to a populated canvas** (multiple existing top-level frames already on the canvas). Before placing a new top-level frame, call `FindEmptySpace({ width, height, direction, padding })` inside the same `execute` call (`direction` accepts `"top" | "right" | "bottom" | "left"`; `nodeId` anchors the search to a specific frame, which is how you chain sibling screens). Use the returned `x`/`y` on the outermost frame. Skipping this on a crowded canvas produces invisible overlaps that look like rendering failures.
- **"Export this", "generate assets", "hand off the design".** Use `Export` with the target node id(s) (formats include `png`, `jpeg`, `webp`, `pdf`, `svg`, `html-tailwind`, `html-css`, with optional `ExportOptions`). Ask the user what format and destination path if not stated; the answer shapes the call, and it writes files to disk. Do not substitute `TakeScreenshot` for an export; a screenshot is a canvas preview for you, not a deliverable.
- **User asks for an error, 404, 500, offline, or empty screen.** Load `references/states.md` before planning. It owns the screen-level fault state taxonomy and the empty-state taxonomy (first-use / no-results / no-permission / post-action). See `assets/examples/example-error-screen.md` for a worked walkthrough.
- **User asks for a multi-step form, wizard, signup, onboarding, or any flow that crosses screens.** Load `references/flows.md` before planning. It owns validation timing, modal-vs-page decisions, the back-stack model, and multi-step confirmation anatomy. See `assets/examples/example-form-flow.md` for a worked walkthrough.
- **User mentions container queries, fluid type, AI UI affordances, optimistic updates, real-time presence, or "modern" patterns.** Load `references/modern-patterns.md`. It surfaces the patterns the model under-uses by default and flags the AI defaults (glassmorphism, three-card grids, parallax-everywhere) that read as already-dated.
- **User wants an `execute` function or Pen tool you haven't touched recently** (`GetVariables`, `SetVariables`, `FindEmptySpace`, `Export`, `Generate`, `get_style`, `browser`). Load `references/runtime-tools.md` for recipes, and re-read `read_skill({ path: "execute.md" })` for exact signatures. Do not rely on memory of older tool names.
- **User mentions headless / CI / batch / scripted / the `pen` command / `@pen.dev/cli` / one-shot generation, OR explicitly asks for design without opening the editor, OR is in a CI environment with no desktop app available.** Load `references/pen-cli.md`. It owns the CLI reference (install, agent mode, interactive mode, `--export`, auth with `PEN_CLI_KEY`) and the CLI vs desktop decision table. The policy stays no-auto-fall-back: when the desktop server is not connected, stop and ask the user; invoke the CLI only when the user explicitly directs it or the context is unambiguously headless. Never log in or start a prompt-driven run unprompted.
- **Request is open-ended (no reference image, no description of who uses it, no `design-system/` to follow).** Before step 4 (Plan), ask three quick questions: *(1) Who uses this and what problem does it solve? (2) Atmosphere: any words, references, or brand direction? (3) Hard constraints (stack, responsive targets, dark-mode-only, mobile-first)?* Skip the questions if the `.pen` file already has variables and components (steps 1–3 of the Design source priority rule); those answer them. Also skip if the project has a populated `design-system/` folder with intent documented. Skip if the user gave a reference image or a clear domain signal. Don't ask twice in the same session.
- **User wants a form, signup, multi-field input, validation, or anything the user types into.** Load `references/forms.md`. Forms have their own dense vocabulary (Enter-to-submit, focus-first-error-on-submit, autocomplete attributes, password-manager friendliness, mobile font-size to defeat iOS zoom) that's easy to skip and hard to retrofit.
- **User mentions keyboard nav, hit targets, focus management, ellipsis conventions, destructive actions, URL-as-state, or interaction discipline.** Load `references/interactions.md`. It owns the patterns that make a design *feel* like a real app rather than a screenshot.
- **Designing or extending a reusable component (slots, variants, descendants, component states, library hygiene).** Load `references/composition-patterns.md`. It teaches compound-component design (instead of boolean prop explosion), variant naming, slot anatomy, and the component status workflow (`draft` / `ready` / `stable` / `deprecated`).
- **The design feels generic; visual hierarchy is unclear; whitespace is wrong; the eye doesn't know where to land.** Load `references/visual-hierarchy.md`. It owns the six levers (size, weight, colour, position, spacing, motion), eye-flow patterns, whitespace as a tool, and density strategy.
- **Designing a multi-screen project, organising a `.pen` with many flows, deciding whether to split into multiple `.pen` files, or auditing file hygiene.** Load `references/file-architecture.md`. It owns the Cover-frame template, the section-region layout (SourceOfTruth / BuildReady / Exploration / Archive), the hierarchical naming patterns, the multi-`.pen` decision tree, and the per-project-type completeness checklists.
- **Building a marketing page, dashboard, settings page, list-detail layout, or any structural page archetype.** Load `references/layout-patterns.md`. It owns the named layouts (hero variations, feature-section alternatives to the three-card grid, pricing tables, dashboard layouts, settings patterns, list-detail shapes, empty-page templates) with real-world exemplars for each.
- **Design feels off: too busy, too sparse, too generic, or doesn't feel premium.** Load `references/iteration-patterns.md`. It owns the failure-mode diagnoses, the rescue recipes for each, the four-question self-critique gate (expanded), the reference-image translation protocol, and the three-iteration limit before stopping to ask the user.
- **Writing button labels, error messages, empty state text, headlines, or any UI copy that needs to sound like the product rather than the agent.** Load `references/microcopy.md`. It owns the voice and tone framework, action-specific CTA patterns, error message anatomy (what happened + why + what to do), empty-state copy, confirmation copy, system status, loading copy, and localisation considerations.
- **Designing for iOS, iPadOS, Android, mobile-web, or any native-mobile pattern.** Load `references/mobile-patterns.md`. It owns safe areas, sheets vs modals, sheet detents, swipe gestures, haptic feedback, tab bars, native conventions per platform, FAB usage, and keyboard avoidance.
- **Picking icons, deciding stroke weight, pairing icons with text, or auditing an icon library.** Load `references/iconography.md`. It owns stroke weight per context, size-relative-to-text, icon-only vs paired patterns, semantic icon conventions, decorative-vs-meaningful accessibility, and icon-family consistency.
- **Image optimisation, font loading, network budgets, perceived performance, or anything that affects Core Web Vitals.** Load `references/performance-design.md`. It owns network budgets, LCP/CLS/INP targets, virtualisation, image and font optimisation, theme-color matching, skeleton-vs-spinner choices.
- **Industry-specific design (SaaS, fintech, healthcare, e-commerce, creative tools, education, social, communication).** Load `references/industry-patterns.md`. It owns 8 industry families with 15-20 rules per family, per-industry style/palette/font picks, anti-patterns by industry, and the brutal-honesty completeness pressure tests for SaaS / Website / Mobile projects.
- **Charts, dashboards, KPIs, sparklines, or any data visualisation.** Load `references/data-viz.md`. It owns the 25-chart selection matrix (data shape → ideal chart), colour-blind-safe palettes (Okabe-Ito, ColorBrewer, Viridis), dashboard tile shapes, default chart styling rules, and the chart anti-patterns (3D, pie > 5 slices, dual y-axes, red-green only).
- **Greenfield project; need to pick a visual style direction.** Load `references/style-catalogue.md`. A 30+ named UI style menu (Swiss / International, Editorial, Bento, Brutalist, Dark-mode-first, Terminal / Hacker, etc.) organised by family. The agent picks one style, commits to it via `SetVariables` in the `.pen` file and — if the project has a `design-system/` folder — documents the choice in `design-system/visual-style.md`. Every design decision is then constrained to it.
- **Greenfield project; need to pick a colour palette.** Load `references/colour-palettes.md`. A library of palette *recipes* (neutral family + accent scale from established source systems like Tailwind, Radix, IBM Carbon). The agent picks a recipe, looks up the hex values from the source, and populates the `.pen` variables via `SetVariables`. If the project has a `design-system/` folder, it also records the recipe in `design-system/tokens.md`. Designs reference `$tokens`, never literal hex.
- **Greenfield project; need to pick typography.** Load `references/font-pairings.md`. 30+ Google Fonts (and a few commercial) pairings with weights, mood, industry fit. Same recipe-menu pattern as colour-palettes: pick once, commit to `tokens.md`, mirror to `.pen` `variables`, designs reference `$fontBody`/`$fontMono`.

**Screenshot cadence.** Screenshots are how the user watches you design. Take one after every chunk that changes visible state, at the end of the same `execute` call. Each one answers: 'what landed, what needs to change before I keep going?'. Narrate what you see in plain language, then either keep building or issue a small adjustment. A typical design task produces five to fifteen screenshots; that *is* the design loop, not waste. Skip screenshots only on edits that change no rendered pixels (a `name` rename, a `context` backfill, a metadata-only update). Hand back with a one-paragraph summary once the requirements are covered and accessibility passes.

## .lib.pen libraries

A `.lib.pen` is a regular `.pen` file marked as a design library. It holds the project's reusable components (buttons, inputs, cards) and shared variables. Once a file is marked as a library, it can't be unmarked.

A document uses a library through its `imports` (alias → relative path to the library file). The app manages this for you: in the Libraries tab of the left sidebar the user imports a library or picks a default one, and `+` beside Imported Libraries browses for a `.lib.pen` file. Once imported, the library's variables and `reusable: true` components are available. Instantiate components with `ref` nodes (`type: "ref"`, `ref: "<componentId>"`) and override per-instance properties with `descendants: { "<childId>": { ...overrides } }`.

`execute` documents no function for editing `imports`, and the file cannot be hand-edited. So **never add an import yourself.** If a library is missing, ask the user to import it in the app and tell you when it is done, then re-run the component inventory. See `assets/examples/example-import-library.md`.

When to make a `.lib.pen`: as soon as the project has more than one `.pen` and you find yourself recreating the same component. Don't create one prematurely; one-off designs don't need it. The user creates it in the app (Libraries tab → Turn this file into a library).

## Writing `execute` code (essentials)

`execute` takes a JavaScript snippet. The names of the editing functions are `Insert`, `Copy`, `Update`, `Replace`, `Move`, `Delete`, `Generate`, `SetVariables`, plus the reading functions `Get`, `GetVariables`, `FindEmptySpace`, `Print`, `TakeScreenshot`, and `Export`. The authoritative signatures are in `read_skill({ path: "execute.md" })`; the traps are in [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md).

- **Insert:** `pageId=Insert(document, { type: "frame", ... })` creates a child and returns its id. Insert one node per call and use the returned id for its children. `document` is the root.
- **Copy:** `Copy("sourceId", parentId, { ...overrides, descendants: {...} })` duplicates a node. Copying a reusable node makes an instance. Override nested nodes through `descendants` in the same call, because the copy's descendants have new ids.
- **Update:** `Update(id, { ...partial })` changes only the listed properties. It cannot change `id`, `type`, `ref`, or `children`.
- **Replace:** `Replace(id, { ...node })` swaps the whole node, including `x`/`y`. Use it for subtrees of an instance.
- **Get / Print:** read before you write. Use a visitor for compact output.
- **Images:** `Generate("ai" | "stock" | "svg", nodeId, prompt)` fills an existing node asynchronously; the result lands after the call returns. Never redraw or regenerate it. Do not call it when `get_app_state` shows no signed-in `Account`, and never retry a `pencil://deferred-generation/...` url (image limit). Image transforms: `generate.md`.
- Never set `id`. Keep ids in variables inside a call. Bindings do not reliably survive between calls (observed on desktop 1.2.15), so start each follow-up call by rebinding the ids it needs from the previous response (`cardId="<returned id>"`), or re-find the node by a unique name with `Get`.
- Text content is `content` and text has no default colour, so always set `fill`. Padding is a number or an array. Sizing uses `"fill_container"` and `"fit_content"` strings, never percentages.
- A failed call is rolled back as a whole. Retry with `editId` + `edits`, not a resent snippet.

## Screenshot loop

The design loop runs in chunks: build one visual unit, screenshot it in the same call, narrate, then either keep building or adjust. The screenshot after each chunk is how the user watches the design unfold.

After each visual chunk:

1. End the snippet with `TakeScreenshot([<most specific node containing the change>])`. Never screenshot the whole document when a card subtree will do. Screenshots are expensive, so take one per finished unit, not one per statement.
2. Narrate what you see in one or two sentences. Be specific: name what landed correctly, and what needs fixing. Example: *'the form card lands at 360px, title is tight against the subtitle (gap reads about 4px, should be 16), submit button looks 12px shorter than the inputs'*. This is the part the user reads to know what you are seeing.
3. Decide: keep building (next chunk) or adjust (one small `Update`, screenshot again).

Skip screenshots on non-visual changes (renames, `context` backfills, metadata updates). They have nothing to show. Screenshots of a failed `execute` call are not returned, so fix the error first.

When scanning a rendered screenshot, look in this order: layout integrity (any element off-canvas, oversized, or missing), spacing rhythm (gaps consistent with the direction), type rhythm (heading sizes step as declared; body legible), contrast (WCAG AA 4.5:1 on body text and buttons), component fidelity (every library component is a `ref`, no hand-built lookalikes drifting from the library style), **direction fidelity** (the design's chrome, accent placement, and type pairing match the aesthetic direction from step 2; a card with a soft shadow in a direction that called for hairline borders is a regression even if everything else is correct).

If three iterations on the same issue do not converge, stop and ask the user; the requirement is probably ambiguous.

### Structural debugging

When a screenshot shows something is off but you cannot tell exactly what (*'the gap between sections looks wrong but I cannot read the pixels'*), drop to numbers:

1. **Locate.** Print the subtree with names and resolved bounds:
   ```js
   Get(cardId, (n, c) => Print(c.depth, n.id, n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height, c.problems || ""))
   ```
2. **Execute.** One `execute` call with the fix: `Update(buttonId, { fill: "$brand-green" })` and `Update(linkRowId, { padding: [8, 0, 0, 0] })`. There is no `paddingTop`; use the padding array `[top, right, bottom, left]` and read the current padding first if other sides must be preserved.
3. **Verify structure.** Run the same visitor. Confirm only the intended bounds changed.
4. **Verify property.** `Print(Get(buttonId, { depth: 0 }))` and confirm `fill` is still `$brand-green`, not a raw hex.
5. **Final visual sign-off.** `TakeScreenshot([cardId])`, scoped to the card, once.

These are debugging tools. The verification path is the screenshot loop above.

### Worked example: a small visual edit, two screenshots

User asks: *'On the LoginCard, change the Sign in button from blue to the brand green, and add 8px of breathing room above the Forgot password? link.'*

1. **Locate.** `Get` the LoginCard subtree and identify the button node and the link node.
2. **Chunk 1.** `Update(buttonId, { fill: "$brand-green" })` then `TakeScreenshot([loginCardId])`. Narrate: *'button is green now; reads correctly against the card surface, contrast looks fine at a glance, will check formally in the final pass.'*
3. **Chunk 2.** `Update(linkRowId, { padding: [8, 0, 0, 0] })` then `TakeScreenshot([loginCardId])`. Narrate: *'forgot-password link now sits 8px below the button; reads as a distinct row instead of pressed against the CTA.'*
4. **Final pass.** Run the contrast check on the green button at WCAG AA. Pass. Hand back.

Each screenshot was a conversation point with the user; that is the work, not overhead on top of the work.

## Failure modes

Detect, respond, do not improvise.

| # | Case | Detection signal | Response |
|---|------|------------------|----------|
| 1 | Server or app not reachable | No Pen tools in the tool list, or `get_app_state` fails with a connection error such as `transport not connected to app: desktop` | Stop. Tell the user: *"Pen's MCP server isn't reachable. Open the pen.dev desktop app (formerly Pencil), and check the server is wired as described in the client setup, then ask me again."* Do not fall back to the CLI silently. |
| 2 | No `.pen` document open | A tool fails with `Failed to access document "". A document needs to be open…`, or `read_skill` refuses to answer | Ask the user: *"No `.pen` file is open in the pen.dev desktop app. Please open an existing one or create a new one (New > New File on the home screen), then tell me."* The server has no tool that opens or creates documents, and it is not documented that a new `uri` creates one. Exception: an agent with desktop-control tools and the user's permission may create one itself with New > New File (Ctrl+Shift+N) on the app's home screen. Wait for confirmation, then rerun the entry protocol. Do not touch the file with file tools. |
| 3 | Wrong or unexpected target document | The active document from `get_app_state` is not the file the user named | Tell the user which file is active and which one they asked for. Do not write until they confirm or switch the active file. Never guess a `uri`. |
| 4 | No variables or components in the document | `Print(GetVariables())` is empty AND the component inventory is empty AND the user did not mention a library | The live file has no design system yet. Ask the user once: *"This file doesn't have any variables or components yet. Should I (a) establish a token set and visual style now so the design stays consistent, or (b) start designing and formalise the system as patterns emerge?"* If they want markdown docs as a reference, point them to `assets/design-system/` — optional templates they can copy and adapt to their project (see `assets/examples/example-scaffold-system.md`). Do not auto-copy anything. Do not ask again this session. |
| 5 | Conflicting `design-system/` folder | Folder exists but contains code files (`.tsx`, `.ts`, `package.json`, `index.js`, etc.) | Do not overwrite. Ask where to place docs instead: `design-system/docs/`, `docs/design-system/`, `.pen-design/design-system/`, or a custom path. |
| 6 | Library not attached | `design-system/design-system.md` names a library path, or the user mentions a library, but its components are absent from the inventory | Ask the user to import the library in the app (Libraries tab). If the file at the named path does not exist, tell the user the path is stale and ask whether to update the doc or create the library. Do not edit the `.pen` JSON and do not invent components. |
| 7 | `execute` fails | The response names an error and an `editId` | Read the error verbatim. Retry with `editId` + `edits`, never a resent snippet. Cross-reference `read_skill({ path: "pen-schema.md" })` and [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md). Common causes: percentage sizes, `alignItems: "stretch"`, an `id` that contains `/` or was set manually, old property names (`text`, `icon_font`, `solid_color`, `stroke: { thickness }`), a child referenced before it was inserted, or a `fill_container` child under a `fit_content` parent. Fix the cause, never retry blindly. |
| 8 | Token clobber | `SetVariables` called before `Print(GetVariables())` on a document that already has tokens | Always read variables first. Only pass variables that are absent. Never assume the document is blank. If you clobbered values, say so to the user and restore them from the earlier `GetVariables` output. |
| 9 | A tool or API named in this skill is missing | The tool list or the runtime docs do not include it | Trust the live list and docs. Tell the user what differs, and continue with the closest documented equivalent. |
| 10 | The document changed under you | A node you expected is missing or different | Re-read it with `Get`. Do not recreate it blindly and do not undo the user's edits. |

## Platform and client notes

The Pen tool names come from the connected server and are the same on every platform. The names your client shows can carry a prefix. See [`references/clients.md`](references/clients.md) for wiring and prefixes, and [`references/codex-tools.md`](references/codex-tools.md) for the mapping of this skill's Claude Code wrapper tool names (`Read`, `Bash`, and so on) to Codex.

## Reference index

Runtime and tooling:

- [`references/runtime-tools.md`](references/runtime-tools.md): entry protocol, the observed tool surface, `execute` contract, file targeting, no-document handling, recipes
- [`references/execute-cheatsheet.md`](references/execute-cheatsheet.md): property vocabulary that differs from older docs, layout traps, chunking and screenshot cadence, sparkline and KPI anatomy
- [`references/clients.md`](references/clients.md): wiring the MCP server into Pi, Codex, Claude Code and others, `PEN_MCP_SERVER`, tool-name prefixes
- [`references/pen-cli.md`](references/pen-cli.md): the `pen` CLI for explicit headless work; no silent fallback
- [`references/legacy-tool-migration.md`](references/legacy-tool-migration.md): explanation of older tool names and how they map to the current surface
- [`references/codex-tools.md`](references/codex-tools.md): Codex mapping of the Claude Code wrapper tool names

Design process and craft:

- `references/component-anatomy.md` — how to read a component's structure before using it: inspecting with `Get`, identifying slots, building `descendants` paths (including nested `/` syntax), discoverable properties, and activating component states
- `references/composition-patterns.md`: compound components vs boolean prop explosion, slot design, descendants overrides, variant naming, component status workflow (`draft`/`ready`/`stable`/`deprecated`), when to extract to `.lib.pen`
- `references/file-architecture.md`: single `.pen` vs multi-`.pen` decisions, Cover-frame template, section-region layout, hierarchical naming patterns, status taxonomies, per-project-type completeness checklists, AI-readiness as a meta-principle
- `references/forms.md`: form design discipline. Submit behaviour, label patterns, validation timing, error display, input attributes, submit state, mobile inputs, hit zones, multi-step forms, unsaved-changes warnings
- `references/interactions.md`: keyboard everywhere, focus management, hit targets (24/44), loading state timing, ellipsis conventions, destructive actions, URL-as-state, optimistic UI, tooltips, toasts, modals, selection, right-click menus
- `references/visual-hierarchy.md`: the six levers (size/weight/colour/position/spacing/motion), eye-flow patterns (F/Z/gutenberg), whitespace as a tool, composition principles, symmetry vs asymmetry, density strategy
- `references/layout-patterns.md`: named layout patterns the agent picks from (hero variations, feature sections beyond the three-card grid, pricing tables, testimonials, CTA sections, footers, dashboard layouts, settings patterns, list-detail shapes, empty-page templates) with real-world exemplars
- `references/iteration-patterns.md`: failure-mode diagnoses (too busy, too sparse, too generic, doesn't feel premium, hierarchy unclear, breakpoints don't hold) with rescue recipes; the expanded four-question self-critique gate; reference-image translation protocol; three-iteration limit
- `references/microcopy.md`: voice and tone framework, action-specific CTA patterns, error message anatomy, empty-state copy, success copy, confirmation copy, system status, loading copy, localisation considerations
- `references/mobile-patterns.md`: safe areas, sheets vs modals, sheet detents, swipe gestures, haptic feedback, tab bars, native conventions per platform (iOS / iPadOS / Android), FAB usage, keyboard avoidance
- `references/iconography.md`: stroke weight per context (1.5/2/1px), size-relative-to-text, icon-only vs paired patterns, semantic icon conventions, decorative-vs-meaningful accessibility, family consistency
- `references/performance-design.md`: network budgets, Core Web Vitals (LCP / CLS / INP), virtualisation, image and font optimisation, theme-color matching, skeleton-vs-spinner choices
- `references/industry-patterns.md`: 8 industry families (SaaS, fintech, healthcare, e-commerce, creative tools, social, education, communication) with 15-20 rules per family, per-industry catalogue picks, anti-patterns, completeness pressure tests for SaaS / Website / Mobile
- `references/data-viz.md`: 25-chart selection matrix, colour-blind-safe palettes (Okabe-Ito / ColorBrewer / Viridis), dashboard tile shapes, default chart styling, chart anti-patterns
- `references/chart-anatomy.md`: node-tree anatomy, pixel values, and build snippets for each dashboard chart type
- `references/style-catalogue.md`: 30+ named UI styles (Swiss / International, Editorial, Bento, Brutalist, Dark-mode-first, Terminal / Hacker, etc.) organised by family with mood, when-to-use, anti-pattern, sample components, real-world exemplars
- `references/colour-palettes.md`: 40+ palette *recipes* (neutral + accent scale from Tailwind, Radix, IBM Carbon, Material 3, Apple HIG) tagged by industry and mood; recipe menu, not hex tables; agent commits picks to `tokens.md` and `.pen` variables
- `references/font-pairings.md`: 30+ typography pairings (Google Fonts + a few commercial) with weights, mood, industry fit; recipe menu, agent commits picks to `tokens.md` as `$fontBody` / `$fontMono` tokens
- `references/states.md` — component states (default/hover/focus/pressed/disabled/loading/error/success/skeleton/empty/partial-failure) and screen-level fault states (404/403/500/503/408/429/offline/partial-failure) plus the empty-state taxonomy
- `references/flows.md` — transitions across screens: modal-vs-page, validation timing (sync/async/submit-time), multi-step wizards, back-stack model, optimistic UI, real-time/presence, deep links, plausible content
- `references/accessibility.md`: beyond the SKILL baseline. ARIA, focus order, keyboard nav, screen-reader content, deeper-cut contrast (incl. APCA), `prefers-*` media queries, dynamic type, RTL & internationalisation, motor accessibility; WCAG 2.2 (ISO/IEC 40500:2025) baseline
- `references/modern-patterns.md`: patterns the model under-uses by default. Container queries, fluid type, AI-UI affordances (incl. command palette / cmd+K), animation & motion timing, perceived performance (skeleton, optimistic UI, LQIP), modern dark mode; plus dated defaults to avoid

Register and refinement passes:

- `references/brand.md`, `references/product.md`: the two registers, with anti-references and register-specific colour and type moves
- `references/typography.md`, `references/color-and-contrast.md`, `references/layout.md`, `references/motion-design.md`: depth behind the aesthetic foundation (type scale and tokens, OKLCH and contrast, rhythm and grids, motion tokens)
- `references/cognitive-load.md`, `references/heuristics-scoring.md`, `references/design-eye.md`, `references/distinctiveness-checklist.md`: theory, critique scoring, the first-screenshot diagnostic, and the one-shot taste rubric
- `references/amplify.md`, `references/soften.md`, `references/pare.md`, `references/delight.md`, `references/finalise.md`, `references/fortify.md`, `references/trim.md`, `references/port.md`, `references/onboard.md`, `references/extract.md`, `references/rewrite.md`, `references/interaction-design.md`, `references/ux-writing.md`: directional and finishing passes (bolder, quieter, simpler, delight, final polish, production-readiness, performance, cross-context port, onboarding, extraction into components and tokens, copy rewrite, component states, UX writing)

Worked examples (read on demand, illustrative only):

- `assets/examples/example-login-screen.md` — worked example: greenfield design from prompt
- `assets/examples/example-import-library.md` — worked example: using a `.lib.pen` library and instantiating its components
- `assets/examples/example-scaffold-system.md` — worked example: scaffolding `design-system/` into a fresh project
- `assets/examples/example-error-screen.md` — worked example: 404 + offline page pair using `GetVariables`/`SetVariables` and a shared lockup
- `assets/examples/example-form-flow.md` — worked example: multi-step signup with email verification across three sibling frames
- `assets/examples/example-component-deep-dive.md` — worked example: full read→understand→instantiate cycle using an existing card component (slot fill, nested path, state variant)
- `assets/examples/example-style-selection.md`: worked example: catalogue (style + palette + fonts) → `SetVariables` → `tokens.md` commit → starter components matching the chosen style
- `assets/examples/example-settings-page.md`: worked example: settings page with sidebar nav, autosave defaults, explicit-save for high-stakes (Billing), validation, dirty state
- `assets/examples/example-dashboard.md`: worked example: dashboard with KPI cards, chart tile, recent-activity table, proper hierarchy
- `assets/examples/example-marketing-page.md`: worked example: marketing page that avoids the three-card grid (asymmetric hero, alternating image-text or bento features, three-tier pricing, avatar-grid testimonials)
- `assets/examples/example-mobile-app.md`: worked example: mobile app home screen + Compose flow with bottom tab bar, sheet detents, safe areas, haptics, keyboard avoidance
- `assets/examples/example-data-visualization.md`: worked example: multi-chart dashboard with colour-blind-safe palettes (Okabe-Ito for categorical, Viridis for heatmaps), correct chart per data shape
- `assets/examples/example-onboarding-flow.md`: worked example: three-step onboarding with progress, skip, sample-data-vs-blank-slate routing, validation, save-progress-on-exit
- `assets/examples/example-component-variants.md`: worked example: complete Button component family (Primary / Secondary / Destructive / Ghost / IconOnly variants × 7 states each) with theme-axis state authoring
- `assets/examples/example-pricing-table.md`: worked example: three-tier pricing with highlighted recommended tier (coloured border + badge + layered shadow), two-role colour, mobile stack
- `assets/examples/example-file-cover-and-sections.md`: worked example: setting up a fresh `.pen` with Cover frame at origin, section regions (Source of Truth / Build Ready / UX States / Exploration / Archive), hierarchical naming for multi-screen flows
- `assets/design-system/`: optional reference templates users can copy and customise to document their own project's design system. Shipped templates: `README.md`, `CUSTOMISING.md`, `visual-style.md`, `accessibility.md`, `empty-states.md`, `file-architecture.md`, `forms.md`, `micro-interactions.md`, `navigation.md`, `onboarding.md`, `search.md`. These are not read or applied by the skill automatically — they exist for users who want a starting structure for their `design-system/` folder.

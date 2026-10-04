# Example: scaffold `design-system/` into a project

User says:

> *"This project has no design docs yet. Set up a design-system folder so future sessions stay consistent."*

This example shows the scaffolding path from the failure-mode table in `SKILL.md`: the live `.pen` has no variables or components, the user chose to formalise the system, and the agent copies optional templates and drafts the core files from the document. Nothing is copied before the user agrees, and nothing existing is overwritten.

The templates this skill ships live in `assets/design-system/` inside the skill directory. Resolve that directory from where the skill is installed on this machine (your client tells you the skill path). Do not hard-code a home directory.

---

## Step 1: Run the entry protocol and read the document

List the server's tools, call `get_app_state()`, then `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`. Say which file is active. Then read what the document already holds, as an `execute` snippet:

```js
Print(GetVariables())
Get(n => n.reusable && Print(n.id, n.name))
```

Both come back empty. That is failure mode 4 in `SKILL.md`: ask once whether to establish a token set and style now.

## Step 2: Check the project for a conflicting folder

With file tools (this is the project's own folder, not the `.pen`), look for `design-system/` at the project root.

- **Absent.** Continue.
- **Present with only Markdown.** It is probably a previous scaffold. List what is there and ask before adding anything.
- **Present with code files** (`.tsx`, `.ts`, `package.json`, `index.js`). Do not touch it. Ask where to put the docs instead: `design-system/docs/`, `docs/design-system/`, `.pen-design/design-system/`, or a custom path (failure mode 5).

Assume the folder is absent for the rest of this example.

## Step 3: Ask, then choose the templates

> *"This file has no tokens or components yet. I can add a `design-system/` folder with short Markdown decisions that future sessions will read before designing. I'd copy the visual-style, forms, navigation, and accessibility templates and draft `design-system.md` and `tokens.md` from the tokens we create. Want that, or would you rather start designing and write the docs later?"*

Wait for the answer. Pick templates by the project's surfaces, not all of them. A web app with forms and a sidebar gets `visual-style.md`, `forms.md`, `navigation.md`, `accessibility.md`. Skip `onboarding.md`, `search.md`, `empty-states.md`, `micro-interactions.md`, and `file-architecture.md` until the project has those surfaces (or more than one `.pen`).

## Step 4: Copy the chosen templates

Copy without overwriting. `cp -n` leaves existing files alone; on a fresh folder every file lands.

```bash
mkdir -p design-system
SKILL_DIR="<path where this skill is installed>"
for f in README.md visual-style.md forms.md navigation.md accessibility.md; do
  cp -n "$SKILL_DIR/assets/design-system/$f" "design-system/$f"
done
```

The shipped `README.md` explains how agents read the folder. It also lists core files (`design-system.md`, `tokens.md`, and others) that no template covers. Step 6 and 7 create the two the project needs first.

## Step 5: Build the tokens in the document first

Decide the direction with the user (see `assets/examples/example-style-selection.md` for the catalogue workflow), then create the variables with `SetVariables` and screenshot a starter component. Only after the document has real tokens does `tokens.md` have something true to record. The document is the source of truth; the Markdown mirrors it.

## Step 6: Draft `tokens.md` from the live variables

Read the variables back and write exactly what is there:

```js
Print(GetVariables())
```

Write `design-system/tokens.md` from the printed values. A table per group is enough:

```markdown
# Tokens

Source of truth: the variables in the `.pen` file. This file mirrors them. If they disagree, the `.pen` wins and this file is stale.

## Colour

| Variable | Light | Dark | Use for |
|----------|-------|------|---------|
| `$bg` | `#f8fafc` | `#020617` | Page background |
| `$accent` | `#4f46e5` | `#818cf8` | Primary actions, focus |

## Typography

| Variable | Value | Use for |
|----------|-------|---------|
| `$fontBody` | `Inter` | Body text and UI chrome |
```

Do not invent rows for tokens that do not exist yet. Do not copy hex values from `references/colour-palettes.md`; that file is a recipe menu, not a value source.

## Step 7: Draft `design-system.md`

One page that every later session reads first. Keep it to decisions:

```markdown
# Design system

- Design file: `design/app.pen`
- Library: `design/system.lib.pen` (attach it in the Libraries tab). If there is no library yet, say so.
- Stack: <framework and styling approach>
- Icons: lucide (the `icon` node library)
- Register: product (restrained chroma, dense layouts)
- Read next: `tokens.md` for values, `visual-style.md` for the style commitment.
```

Fill the placeholders from facts you verified in the project (the package manifest, the library path, the document). If a fact is unknown, leave a plain "unknown" line rather than a guess.

## Step 8: Report

> *"Added `design-system/` with README, visual-style, forms, navigation, accessibility templates, plus drafted `design-system.md` and `tokens.md` from the variables in `app.pen`. Nothing existing was overwritten. The other templates (onboarding, search, empty states, micro-interactions, file architecture) are in the skill if the project grows into them."*

## What this example demonstrates

- **Consent first.** The agent asks once and does not copy anything before the user answers.
- **The live file wins.** The Markdown records what the document contains; it never leads it.
- **Templates are optional.** Only the ones matching real surfaces are copied.
- **No overwrite, no guessing.** `cp -n`, a conflict check, and "unknown" instead of invented facts.
- **No machine-specific paths.** The skill location is resolved at run time.

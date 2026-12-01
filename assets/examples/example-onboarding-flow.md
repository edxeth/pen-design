# Example: design a three-step onboarding flow with progress, skip, and sample data

User says:

> *"Build the onboarding flow. Three steps after signup: workspace name, role, sample-data choice. Each skippable. Show progress."*

This example shows the agent designing a multi-step onboarding flow with progress indication, skip affordances, and the sample-data-vs-blank-slate routing.

---

> **Rebinding between calls.** Variables do not reliably survive from one `execute` call to the next (observed on desktop 1.2.15 through a normal MCP client). A snippet that continues earlier work therefore starts with a preamble that rebinds what it needs as literals, for example `home="ID_OF_HOME"` or `pos={ x: 0, y: 0 }`. Replace each placeholder with the id (from the previous response's name-to-id mapping, or found with a `Get` visitor on a unique name) or the coordinates the earlier call actually produced. Bindings made inside one snippet work normally.

## Step 1: Read context

Run the runtime entry protocol (tool list, `get_app_state`, `read_skill` for the schema and `execute`), and inventory the library. Code blocks are `execute` snippets; each call also carries the document's `uri`; library ids and descendant keys are placeholders for what the inventory returns.

```text
get_app_state()
read_skill()
read_skill({ path: "pen-schema.md" })
read_skill({ path: "execute.md" })
read_skill({ path: "guide/web-app.md" })
```

Then the inventory, as an `execute` snippet:

```js
Get(n => n.reusable && Print(n.id, n.name))
Print(GetVariables())
```

The agent reads the project's `design-system/visual-style.md`, `tokens.md`, `forms.md` (project's form patterns), `onboarding.md` (project commits guided onboarding with sample-data option), and `voice.md` (microcopy tone). Loads `references/flows.md` § Onboarding flows, § Multi-step forms / wizards, and `references/states.md` § Onboarding states.

## Step 2: Plan the screens

Per `references/file-architecture.md` § Hierarchical naming:

- `Onboarding / 01 / WorkspaceName / Default / Desktop`
- `Onboarding / 02 / Role / Default / Desktop`
- `Onboarding / 03 / SampleData / Default / Desktop`
- `Onboarding / Welcome / Default / Desktop` (optional first screen before step 1)
- `Onboarding / 03 / SampleData / SampleSelected / Desktop`
- `Onboarding / 03 / SampleData / BlankSelected / Desktop`

Sibling top-level frames per step + state.

## Step 3: Find canvas space and create the wizard wrapper

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
Print(pos)
```

Build the wizard shell once as a helper in the snippet: progress indicator, content frame, and footer (Back / Continue / Skip). Each onboarding step calls it and receives the step's frame and content frame, so the three steps stay structurally identical. If the library ships a wizard component, instantiate that instead. Note the returned ids (`step1Content`, and so on) from the response; later calls rebind them as literals to insert into them.

```js
pageId="page"
pos={ x: 0, y: 0 }
const shell = (name, step, ctx, x) => {
  const frame=Insert(pageId, { type: "frame", name, x, y: pos.y, width: 1440, height: 900, layout: "vertical", alignItems: "center", justifyContent: "center", gap: 32, padding: 64, fill: "$bg", clip: true, placeholder: true, context: ctx })
  const stepper=Insert(frame, { type: "frame", name: "Stepper", layout: "horizontal", gap: 8, alignItems: "center" })
  for (const i of [1, 2, 3]) Insert(stepper, { type: "ellipse", name: "Step" + i + "Dot", width: 10, height: 10, fill: i <= step ? "$accent" : "$border" })
  const content=Insert(frame, { type: "frame", name: "Content", layout: "vertical", gap: 24, width: 560 })
  const footer=Insert(frame, { type: "frame", name: "Footer", layout: "horizontal", gap: 16, alignItems: "center", justifyContent: "space_between", width: 560 })
  Insert(footer, { type: "ref", ref: "ButtonGhost", name: "Back", enabled: step > 1, descendants: { label: { content: "Back" } } })
  Insert(footer, { type: "ref", ref: "LinkText", name: "Skip", descendants: { label: { content: "Skip" } } })
  Insert(footer, { type: "ref", ref: "ButtonPrimary", name: "Continue", descendants: { label: { content: "Continue" } } })
  return { frame, content }
}
s1=shell("Onboarding_01_WorkspaceName", 1, "Onboarding step 1 of 3. Workspace name input. Skippable. Progress indicator: stepper, 1/3 active. Footer: Back disabled (first step), Continue primary, Skip text-link.", pos.x)
step1Frame=s1.frame
step1Content=s1.content
s2=shell("Onboarding_02_Role", 2, "Onboarding step 2 of 3. Role choice. Skippable. Stepper 2/3 active. Footer: Back, Continue primary, Skip text-link.", pos.x + 1520)
step2Frame=s2.frame
step2Content=s2.content
s3=shell("Onboarding_03_SampleData", 3, "Onboarding step 3 of 3. Sample data or blank workspace. Skippable. Stepper 3/3 active.", pos.x + 3040)
step3Frame=s3.frame
step3Content=s3.content
TakeScreenshot([step1Frame])
```

## Step 4: Pick the progress indicator

Per `references/flows.md` § Multi-step forms § Step indicator: three shapes.

- Stepper (numbered circles, dots, or labels): right for 2-5 steps where the user can see the destination.
- Progress bar: right for 6+ steps or when the count varies per user.
- Step counter ('Step 2 of 4'): right for very simple flows.

For three steps, use a stepper. Active step: filled circle; completed step: filled with check; upcoming: outlined.

## Step 5: Build step 1 (workspace name)

Single text input. Auto-focused on screen entry. Helper text below input: 'You can change this later in settings.'

```js
step1Frame="ID_OF_STEP1_FRAME"
step1Content="ID_OF_STEP1_CONTENT"
step1Form=Insert(step1Content, { type: "frame", name: "Step1_Form", layout: "vertical", gap: 16, width: "fill_container" })
Insert(step1Form, { type: "text", name: "StepTitle", content: "What's your workspace called?", fontFamily: "$fontDisplay", fontWeight: "700", fontSize: 32, fill: "$textPrimary" })
Insert(step1Form, { type: "text", name: "StepSubtitle", content: "This is the name your team will see.", textGrowth: "fixed-width", width: "fill_container", fill: "$textSecondary" })
workspaceName=Insert(step1Form, { type: "ref", ref: "Field", name: "WorkspaceNameField", descendants: { label: { content: "Workspace name" }, helper: { content: "You can change this later in settings." } }, context: "Auto-focused on screen entry. Autosaves on blur to local storage. Required to continue unless skipped." })
Update(step1Frame, { placeholder: false })
TakeScreenshot([step1Frame])
```

Validation per `assets/design-system/forms.md` § Validation timing: on-blur for sync constraints (length ≥ 1, max 50 chars). On Continue: validate, focus first error if any, advance if clean.

## Step 6: Build step 2 (role)

Choose from a list of roles (Admin, Editor, Viewer, etc.). Use radio buttons or a tile grid depending on count.

For ≤ 4 roles, use tile grid (each role as a card with icon + label + description). For 5+, use a list.

```js
step2Frame="ID_OF_STEP2_FRAME"
step2Content="ID_OF_STEP2_CONTENT"
step2RoleGrid=Insert(step2Content, { type: "frame", name: "Step2_RoleGrid", layout: "horizontal", gap: 16, width: "fill_container" })
for (const [icon, label, description] of [["shield-check", "Admin", "Full access to settings, members, billing."], ["pencil", "Editor", "Create and edit content."], ["eye", "Viewer", "Read-only access."]]) {
  Insert(step2RoleGrid, { type: "ref", ref: "RoleTile", name: "Role_" + label, width: "fill_container", descendants: { icon: { icon }, label: { content: label }, description: { content: description } }, context: "Single select. Selected state uses $accent border and $accentMuted background." })
}
Update(step2Frame, { placeholder: false })
TakeScreenshot([step2Frame])
```

Selection state on `RoleTile`: `$accent` border + `$accentMuted` background.

## Step 7: Build step 3 (sample data choice)

Two-option choice: 'Start with sample data' or 'Start blank'.

```js
step3Frame="ID_OF_STEP3_FRAME"
step3Content="ID_OF_STEP3_CONTENT"
step3Choice=Insert(step3Content, { type: "frame", name: "Step3_SampleDataChoice", layout: "horizontal", gap: 16, width: "fill_container" })
Insert(step3Choice, { type: "ref", ref: "OptionCard", name: "Option_SampleData", width: "fill_container", descendants: { icon: { icon: "sparkles" }, label: { content: "Start with sample data" }, description: { content: "Pre-populated workspace with realistic example projects. Replace anytime." }, badge: { content: "Recommended for first-time users" } } })
Insert(step3Choice, { type: "ref", ref: "OptionCard", name: "Option_Blank", width: "fill_container", descendants: { icon: { icon: "layout-grid" }, label: { content: "Start blank" }, description: { content: "Empty workspace. Create your first project right away." } } })
Update(step3Frame, { placeholder: false })
TakeScreenshot([step3Frame])
```

Per `assets/design-system/onboarding.md` § With sample data vs blank slate: most products benefit from offering both. Sample data leans toward Recommended for first-time users.

## Step 8: Skip and back affordances

Per `assets/design-system/onboarding.md` § Skip and exit affordances:

- **Back**: disabled on step 1; enabled from step 2 onwards. Clicking Back returns to the previous step with values preserved.
- **Skip**: text link 'Skip' bottom-right of the footer. Available on every step except where skipping breaks the flow (e.g. workspace name might be required).
- **Skip-all**: from any step, returns to a sensible default (typically the empty state of the primary surface).

## Step 9: Persist progress

Per `assets/design-system/onboarding.md` § Save-progress on exit: silently persist progress; resume on next launch. Don't ask 'Save your progress?' on exit.

The design's `context` documents the persistence: *'Workspace name auto-saves on blur to local storage. Progress restored if user closes and reopens.'*

## Step 10: Welcome screen (optional)

If the project ships a welcome screen before step 1: full-screen takeover or centred modal, brand voice, single primary action 'Get started'. Optional 'I'll do this later' link.

```js
step1Frame="ID_OF_STEP1_FRAME"
pos=FindEmptySpace(step1Frame, { width: 1440, height: 900, direction: "left", padding: 80 })
welcome=Insert(pos.parentId, { type: "frame", name: "Onboarding_Welcome", x: pos.x, y: pos.y, width: 1440, height: 900, layout: "vertical", alignItems: "center", justifyContent: "center", gap: 24, padding: 64, fill: "$bg", clip: true, placeholder: true, context: "Welcome screen. Brand voice. Single primary action 'Get started'. Optional 'I'll do this later' text link routes to empty state of the primary surface." })
Insert(welcome, { type: "text", name: "WelcomeTitle", content: "Welcome to Forge", fontFamily: "$fontDisplay", fontWeight: "700", fontSize: 40, fill: "$textPrimary" })
Insert(welcome, { type: "text", name: "WelcomeSubtitle", content: "Three quick steps to set up your workspace.", fill: "$textSecondary" })
Insert(welcome, { type: "ref", ref: "ButtonPrimary", name: "GetStarted", descendants: { label: { content: "Get started" } } })
Insert(welcome, { type: "ref", ref: "LinkText", name: "DoThisLater", descendants: { label: { content: "I'll do this later" } } })
Update(welcome, { placeholder: false })
TakeScreenshot([welcome])
```

## Step 11: States to design

Per `references/states.md` § Onboarding states:

- Welcome state.
- Each step's default state.
- Each step's validation-error state (where applicable).
- Loading state (when step submission is in flight).
- Sample-data routing: post-completion screen showing the populated workspace.
- Blank-slate routing: post-completion screen showing the empty primary surface with first-action prompt.
- Coach marks (optional) on the first surface after onboarding for non-obvious features.

## Step 12: Verify with screenshots

```js
step1Frame="ID_OF_STEP1_FRAME"
step2Frame="ID_OF_STEP2_FRAME"
step3Frame="ID_OF_STEP3_FRAME"
TakeScreenshot([step1Frame, step2Frame, step3Frame])
```

Confirm:
- Stepper shows current / completed / upcoming distinctly.
- Each step's primary input is auto-focused.
- Continue button is the only primary action per step.
- Skip link visible but secondary.
- Back disabled on step 1; enabled later.
- Validation errors show inline; focus moves to first error on submit.

Walk through the flow as a new user. Note any friction (per `assets/design-system/onboarding.md` § Verification checklist).

## See also

- `references/flows.md` § Onboarding flows, § Multi-step forms / wizards.
- `references/states.md` § Onboarding states.
- `references/microcopy.md` § Empty state copy (also applies to onboarding prompts).
- `assets/design-system/onboarding.md`: project's onboarding commitments.
- `assets/design-system/forms.md`: validation timing, error display.
- `design-system/voice.md`: tone for welcome, encouragement, skip copy.
- `assets/examples/example-form-flow.md`: multi-step signup with email verification (overlaps onboarding pattern).

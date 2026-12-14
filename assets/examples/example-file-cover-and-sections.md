# Example: set up a `.pen` file with Cover frame, section regions, and hierarchical naming

User says:

> *"Start a new `.pen` file for the customer-portal redesign. Set up the file architecture properly: Cover, sections, naming."*

This example shows the agent setting up a fresh `.pen` per the file-architecture conventions: Cover frame at canvas origin, section regions for Source of Truth / Build Ready / UX States / Exploration / Archive, and hierarchical naming for multi-screen flows.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Read context

Run the runtime entry protocol: list the tools, call `get_app_state()`, then `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`. Say which file you are editing. Code blocks in this walkthrough are `execute` snippets; each call also carries the document's `uri`.

The agent reads the project's `design-system/file-architecture.md` (its file-architecture commitments), `visual-style.md`, and `tokens.md`. Loads `references/file-architecture.md` (the canonical Cover frame, section regions, hierarchical naming reference).

## Step 2: Find canvas origin

The Cover frame lives at canvas origin (0, 0). Subsequent sections lay out below or to the right.

```js
pageId="page"
Print(FindEmptySpace(pageId, { width: 800, height: 600 }))
```

For a fresh `.pen`, this returns (0, 0). Build the Cover there; the Cover is the one frame placed at explicit coordinates instead of from `FindEmptySpace`.

## Step 3: Build the Cover frame

Per `references/file-architecture.md` § Cover frame template: every `.pen` opens with a top-level `Cover` frame at canvas origin containing file owner, status, version, last updated, scope, and links.

```js
pageId="page"
cover=Insert(pageId, { type: "frame", name: "Cover", layout: "vertical", gap: 24, padding: 48, width: 800, height: 600, x: 0, y: 0, context: "File operating manual: owner, status, version, scope, links.", fill: "$surface", placeholder: true, clip: true })
Insert(cover, { type: "text", name: "FileTitle", fontFamily: "$fontDisplay", fontWeight: "$fontWeightBold", fontSize: 48, content: "Customer portal redesign", fill: "$textPrimary" })
meta=Insert(cover, { type: "frame", name: "Meta", layout: "horizontal", gap: 32 })
metaItemOwner=Insert(meta, { type: "frame", name: "MetaItem_Owner" })
Insert(metaItemOwner, { type: "text", name: "Owner", content: "Owner", fill: "$textSecondary" })
Insert(metaItemOwner, { type: "text", name: "DesignerName", content: "<Designer Name>", fill: "$textPrimary" })
metaItemStatus=Insert(meta, { type: "frame", name: "MetaItem_Status" })
Insert(metaItemStatus, { type: "text", name: "Status", content: "Status", fill: "$textSecondary" })
Insert(metaItemStatus, { type: "text", name: "InDesign", content: "In design", fill: "$textPrimary" })
metaItemVersion=Insert(meta, { type: "frame", name: "MetaItem_Version" })
Insert(metaItemVersion, { type: "text", name: "Version", content: "Version", fill: "$textSecondary" })
Insert(metaItemVersion, { type: "text", name: "01", content: "0.1", fill: "$textPrimary" })
metaItemUpdated=Insert(meta, { type: "frame", name: "MetaItem_Updated" })
Insert(metaItemUpdated, { type: "text", name: "LastUpdated", content: "Last updated", fill: "$textSecondary" })
Insert(metaItemUpdated, { type: "text", name: "YYYYMMDD", content: "<YYYY-MM-DD>", fill: "$textPrimary" })
scope=Insert(cover, { type: "frame", name: "Scope" })
Insert(scope, { type: "text", name: "Scope", content: "Scope", fill: "$textSecondary" })
Insert(scope, { type: "text", name: "InCustomerfacingDashboard", content: "In: customer-facing dashboard, billing, profile, support entry. Out: admin panels (separate file).", textGrowth: "fixed-width", width: "fill_container", fill: "$textPrimary" })
links=Insert(cover, { type: "frame", name: "Links" })
Insert(links, { type: "text", name: "Links", content: "Links", fill: "$textSecondary" })
Insert(links, { type: "text", name: "BriefLinkLinear", content: "Brief: <link>. Linear: <link>. Prototype: <link>. Design system: design-system.lib.pen.", textGrowth: "fixed-width", width: "fill_container", fill: "$textPrimary" })
TakeScreenshot([cover], "detail")
```

The Cover keeps `placeholder: true` until its screenshot shows every field; the next call clears it before anything else is built.

The Cover takes about 30 seconds to scan; without it, no one (human or AI) can answer 'is this safe to build from?' in under 30 seconds.

## Step 4: Set up the section regions

Per `references/file-architecture.md` § Section regions: each `.pen` organises its top-level frames into named sections positioned in canvas regions.

| Section | Canvas region | Purpose |
|---|---|---|
| Cover | (0, 0) | File operating manual |
| Source of Truth | Row 1, below the Cover | Build-ready, approved frames |
| Build Ready | Row 2 | Current iteration in flight |
| UX States | Row 3 | State matrices (loading, empty, error per surface) |
| Responsive | Row 4 | Per-breakpoint variants |
| Exploration | Row 5 | Drafts, rejected directions |
| Archive | Row 6, the bottom | Superseded designs |

Each region is a row. A header frame (400 × 1000) starts the row and names it; the region's frames sit to its right, one after another, so a 900-tall screen fits beside its header. The headers aren't required by the schema; they're convention so the next agent recognises which region is which, and they are the anchors that `FindEmptySpace` places the region's frames against.

The call clears the Cover's marker, then places each header below the previous one (the first below the Cover) in the call that inserts it:

```js
pageId="page"
cover="ID_OF_COVER"
Update(cover, { placeholder: false })
const regions = [["SourceOfTruth", "Source of Truth", "Build-ready, approved frames live here. Code generation reads from this region only."], ["BuildReady", "Build Ready", "Current iteration in flight; about to be promoted to Source of Truth."], ["UXStates", "UX States", "State matrices and fault-state screens."], ["Responsive", "Responsive", "Per-breakpoint companions."], ["Exploration", "Exploration", "Drafts and rejected directions. Never build from this region."], ["Archive", "Archive", "Superseded designs, kept for reference."]]
let anchor = cover
for (const [key, label, note] of regions) {
  const pos = FindEmptySpace(anchor, { width: 400, height: 1000, direction: "bottom", padding: 200 })
  anchor = Insert(pos.parentId, { type: "frame", name: "_Section_" + key, x: pos.x, y: pos.y, width: 400, height: 1000, layout: "vertical", padding: 24, fill: "$surfaceMuted", context: "Header of the " + label + " region. " + note + " The region's frames sit in this row, to the right of the header.", placeholder: true })
  Insert(anchor, { type: "text", name: "RegionLabel", content: label, fontFamily: "$fontDisplay", fontWeight: "600", fill: "$textPrimary" })
  Print(key, anchor)
}
TakeScreenshot([pageId])
```

When the screenshot shows six labelled headers stacked below the Cover, clear their markers:

```js
pageId="page"
const headers = Get(pageId, n => (n.name || "").startsWith("_Section_") ? n.id : undefined)
for (const id of headers) Update(id, { placeholder: false })
```

Every later frame is placed with `FindEmptySpace` against its region's header, or against the previous frame of that region, with `direction: "right"`. Never place an Exploration frame in the Source of Truth row.

## Step 5: Add the first Source of Truth frame

Now the agent adds the first design under Source of Truth. For a multi-screen flow, use hierarchical naming per `references/file-architecture.md` § Hierarchical naming patterns: `[Area] / [Flow] / [Step] / [Screen] / [State] / [Breakpoint]`.

```js
sourceOfTruth="ID_OF_SECTION_SOURCEOFTRUTH"
pos=FindEmptySpace(sourceOfTruth, { width: 1440, height: 900, direction: "right", padding: 80 })
customerDashboardDefaultDesktop=Insert(pos.parentId, { type: "frame", name: "Customer / Dashboard / Default / Desktop", width: 1440, height: 900, x: pos.x, y: pos.y, context: "Customer dashboard, default state, desktop breakpoint. Source of Truth.", placeholder: true, clip: true })
TakeScreenshot([customerDashboardDefaultDesktop], "detail")
```

The slash-delimited name is allowed in the `name` field. Slashes are forbidden in `id` (the schema rejects them). The frame keeps `placeholder: true` while the dashboard is built inside it, and is cleared once its own checks pass, before the next screen starts.

## Step 6: Add a multi-screen flow with hierarchical naming

For a flow that crosses multiple screens, each screen is a sibling top-level frame. The flow is in flight, so it goes in the Build Ready row: the first screen to the right of that header, each next one to the right of the previous screen, the validation-error state last:

```js
buildReady="ID_OF_SECTION_BUILDREADY"
const screens = [["01 / SelectPlan / Default", "Step 1 of 3: plan choice."], ["02 / EnterPayment / Default", "Step 2 of 3: payment details."], ["03 / Confirm / Default", "Step 3 of 3: review and confirm."], ["03 / Confirm / ValidationError", "Step 3, server validation failed: error summary above the form."]]
let anchor = buildReady
for (const [step, note] of screens) {
  const pos = FindEmptySpace(anchor, { width: 1440, height: 900, direction: "right", padding: 80 })
  anchor = Insert(pos.parentId, { type: "frame", name: "Customer / Billing / " + step + " / Desktop", width: 1440, height: 900, x: pos.x, y: pos.y, context: "Billing flow, desktop. " + note, placeholder: true, clip: true })
  Print(step, anchor)
}
```

Each screen is then built inside its frame. When a screen's build is done, its own checks run, and its marker is cleared before the next screen starts; the other screens keep theirs:

```js
selectPlan="ID_OF_SELECT_PLAN"
Get(selectPlan, (n, c) => c.problems && Print(n.name, c.problems))
TakeScreenshot([selectPlan], "detail")
```

```js
selectPlan="ID_OF_SELECT_PLAN"
Update(selectPlan, { placeholder: false })
```

The naming carries: Area (Customer), Flow (Billing), Step (01, 02, 03), Screen (SelectPlan, EnterPayment, Confirm), State (Default, ValidationError), Breakpoint (Desktop).

## Step 7: Add an Exploration frame

When the agent (or designer) wants to try an alternative approach, the work goes in the Exploration row, placed against that row's header:

```js
exploration="ID_OF_SECTION_EXPLORATION"
pos=FindEmptySpace(exploration, { width: 1440, height: 900, direction: "right", padding: 80 })
customerBilling01SelectPlanExplorationBentov1=Insert(pos.parentId, { type: "frame", name: "Customer / Billing / 01 / SelectPlan / Exploration_Bento_v1", width: 1440, height: 900, x: pos.x, y: pos.y, context: "Exploration: Bento-style plan selector instead of the three-card layout. Status: draft, do not generate code from this frame.", placeholder: true, clip: true })
TakeScreenshot([customerBilling01SelectPlanExplorationBentov1], "detail")
```

As with every screen, its marker is cleared after its own checks. If the exploration gets promoted, the agent moves it into the Source of Truth row in one call: `FindEmptySpace` against the last frame of that row with `direction: "right"`, then `Move` and `Update` it to the returned position, renaming it to drop the `Exploration_` suffix. Don't dual-track once promoted.

## Step 8: Add a UX State matrix

Per the section convention, state matrices for each surface live in the UX States region.

```js
uxStates="ID_OF_SECTION_UXSTATES"
pos=FindEmptySpace(uxStates, { width: 1440, height: 900, direction: "right", padding: 80 })
customerDashboardStates=Insert(pos.parentId, { type: "frame", name: "Customer / Dashboard / States", layout: "horizontal", gap: 32, x: pos.x, y: pos.y, context: "State matrix for the Customer Dashboard: Default, Loading, Empty, Error, NoPermission.", placeholder: true, clip: true })
TakeScreenshot([customerDashboardStates], "detail")
```

The matrix starts empty and grows to the right as its five 1440 × 900 state frames go in; nothing else sits to the right in the UX States row, so it has room. It keeps its marker until those states are built and checked.

## Step 9: Component status workflow

For any reusable component the agent creates while working on this `.pen`, document the status in `context` per `references/composition-patterns.md` § Component status workflow:

- `status: "draft"`: under construction.
- `status: "ready"`: functional; safe to use; may evolve.
- `status: "stable"`: locked; safe long-term.
- `status: "needs-review"`: changed recently; verify before use.
- `status: "deprecated"`: replaced; see `replacedBy: "<componentId>"`.

## Step 10: Verify

Walk through the file:

1. Cover frame at (0, 0) with all required fields populated.
2. Section regions present and used (Source of Truth, Build Ready, etc.), each frame in its region's row, right of the header.
3. Hierarchical naming applied to multi-screen flows.
4. `design-system.lib.pen` attached to the document (Libraries tab in the app), if the project uses one.
5. No Exploration frames in the Source of Truth region.
6. Components carry status in `context`.
7. Placeholders cleared on the Cover, the headers, and every screen whose checks passed; frames still being built keep theirs.

The screens here are still empty skeletons, so the mode gate (one screenshot per `mode` value of each screen) stays open in this walkthrough: it runs on each screen once that screen is built, as in [`example-settings-page.md`](example-settings-page.md).

```js
pageId="page"
TakeScreenshot([pageId])
```

The full canvas screenshot shows the regions visually: Cover top-left, then one row per region below it, each header on the left with its frames to its right.

## See also

- `references/file-architecture.md`: the canonical reference for Cover frames, sections, naming, multi-`.pen` decisions.
- `references/composition-patterns.md` § Component status workflow.
- The project's `design-system/file-architecture.md`: its file-architecture commitments.
- The project's `design-system/visual-style.md`: its chosen style.
- `assets/examples/example-component-deep-dive.md`: deeper example of working with components within a `.pen`.
- `SKILL.md` § Discipline rules § File architecture.

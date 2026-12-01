# Example: set up a `.pen` file with Cover frame, section regions, and hierarchical naming

User says:

> *"Start a new `.pen` file for the customer-portal redesign. Set up the file architecture properly: Cover, sections, naming."*

This example shows the agent setting up a fresh `.pen` per the file-architecture conventions: Cover frame at canvas origin, section regions for Source of Truth / Build Ready / UX States / Exploration / Archive, and hierarchical naming for multi-screen flows.

---

> **Rebinding between calls.** Variables do not reliably survive from one `execute` call to the next (observed on desktop 1.2.15 through a normal MCP client). A snippet that continues earlier work therefore starts with a preamble that rebinds what it needs as literals, for example `home="ID_OF_HOME"` or `pos={ x: 0, y: 0 }`. Replace each placeholder with the id (from the previous response's name-to-id mapping, or found with a `Get` visitor on a unique name) or the coordinates the earlier call actually produced. Bindings made inside one snippet work normally.

## Step 1: Read context

Run the runtime entry protocol: list the tools, call `get_app_state()`, then `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`. Say which file you are editing. Code blocks in this walkthrough are `execute` snippets; each call also carries the document's `uri`.

The agent reads `assets/design-system/file-architecture.md` (project's file-architecture commitments), `visual-style.md`, and `tokens.md`. Loads `references/file-architecture.md` (the canonical Cover frame, section regions, hierarchical naming reference).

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
Update(cover, { placeholder: false })
TakeScreenshot([cover])
```

The Cover takes about 30 seconds to scan; without it, no one (human or AI) can answer 'is this safe to build from?' in under 30 seconds.

## Step 4: Set up the section regions

Per `references/file-architecture.md` § Section regions: each `.pen` organises its top-level frames into named sections positioned in canvas regions.

| Section | Canvas region | Purpose |
|---|---|---|
| Cover | (0, 0) | File operating manual |
| Source of Truth | Row 1 (right of Cover or below) | Build-ready, approved frames |
| Build Ready | Row 2 | Current iteration in flight |
| UX States | Row 3 | State matrices (loading, empty, error per surface) |
| Responsive | Row 4 | Per-breakpoint variants |
| Exploration | Far-right region | Drafts, rejected directions |
| Archive | Bottom region | Superseded designs |

The agent creates section header frames as visual anchors so the canvas reads intuitively. These aren't required per the schema; they're convention so the next agent recognises which region is which.

```js
pageId="page"
const regions = [["SourceOfTruth", "Source of Truth", 700, "Build-ready, approved frames live here. Code generation reads from this region only."], ["BuildReady", "Build Ready", 2000, "Current iteration in flight; about to be promoted to Source of Truth."], ["UXStates", "UX States", 3300, "State matrices and fault-state screens."], ["Responsive", "Responsive", 4600, "Per-breakpoint companions."], ["Exploration", "Exploration", 5900, "Drafts and rejected directions. Never build from this region."], ["Archive", "Archive", 7200, "Superseded designs, kept for reference."]]
for (const [key, label, y, note] of regions) {
  anchor=Insert(pageId, { type: "frame", name: "_Section_" + key, x: 0, y, width: 400, height: 60, layout: "horizontal", alignItems: "center", padding: [0, 16], fill: "$surfaceMuted", context: "Visual anchor for the " + label + " region. " + note })
  Insert(anchor, { type: "text", name: "RegionLabel", content: label, fontFamily: "$fontDisplay", fontWeight: "600", fill: "$textPrimary" })
}
TakeScreenshot([pageId])
```

The agent uses `FindEmptySpace` between regions to honour the layout. Never place an Exploration frame in the Source of Truth region.

## Step 5: Add the first Source of Truth frame

Now the agent adds the first design under Source of Truth. For a multi-screen flow, use hierarchical naming per `references/file-architecture.md` § Hierarchical naming patterns: `[Area] / [Flow] / [Step] / [Screen] / [State] / [Breakpoint]`.

```js
anchor="ID_OF_ANCHOR"
pos=FindEmptySpace(anchor, { width: 1440, height: 900, direction: "bottom", padding: 40 })
```

```js
pageId="page"
customerDashboardDefaultDesktop=Insert(pageId, { type: "frame", name: "Customer / Dashboard / Default / Desktop", width: 1440, height: 900, x: 0, y: 800, context: "Customer dashboard, default state, desktop breakpoint. Source of Truth.", placeholder: true, clip: true })
Update(customerDashboardDefaultDesktop, { placeholder: false })
TakeScreenshot([customerDashboardDefaultDesktop])
```

The slash-delimited name is allowed in the `name` field. Slashes are forbidden in `id` (the schema rejects them).

## Step 6: Add a multi-screen flow with hierarchical naming

For a flow that crosses multiple screens, each screen is a sibling top-level frame:

```js
pageId="page"
customerBilling01SelectPlanDefaultDesktop=Insert(pageId, { type: "frame", name: "Customer / Billing / 01 / SelectPlan / Default / Desktop", width: 1440, height: 900, x: 0, y: 1750, placeholder: true, clip: true })
customerBilling02EnterPaymentDefaultDesktop=Insert(pageId, { type: "frame", name: "Customer / Billing / 02 / EnterPayment / Default / Desktop", width: 1440, height: 900, x: 1500, y: 1750, placeholder: true, clip: true })
customerBilling03ConfirmDefaultDesktop=Insert(pageId, { type: "frame", name: "Customer / Billing / 03 / Confirm / Default / Desktop", width: 1440, height: 900, x: 3000, y: 1750, placeholder: true, clip: true })
customerBilling03ConfirmValidationErrorDesktop=Insert(pageId, { type: "frame", name: "Customer / Billing / 03 / Confirm / ValidationError / Desktop", width: 1440, height: 900, x: 3000, y: 2700, placeholder: true, clip: true })
Update(customerBilling01SelectPlanDefaultDesktop, { placeholder: false })
TakeScreenshot([customerBilling01SelectPlanDefaultDesktop])
Update(customerBilling02EnterPaymentDefaultDesktop, { placeholder: false })
TakeScreenshot([customerBilling02EnterPaymentDefaultDesktop])
Update(customerBilling03ConfirmDefaultDesktop, { placeholder: false })
TakeScreenshot([customerBilling03ConfirmDefaultDesktop])
Update(customerBilling03ConfirmValidationErrorDesktop, { placeholder: false })
TakeScreenshot([customerBilling03ConfirmValidationErrorDesktop])
```

The naming carries: Area (Customer), Flow (Billing), Step (01, 02, 03), Screen (SelectPlan, EnterPayment, Confirm), State (Default, ValidationError), Breakpoint (Desktop).

## Step 7: Add an Exploration frame

When the agent (or designer) wants to try an alternative approach, the work goes in the Exploration region, far from Source of Truth.

```js
pageId="page"
customerBilling01SelectPlanExplorationBentov1=Insert(pageId, { type: "frame", name: "Customer / Billing / 01 / SelectPlan / Exploration_Bento_v1", width: 1440, height: 900, x: 8000, y: 1750, context: "Exploration: Bento-style plan selector instead of the three-card layout. Status: draft, do not generate code from this frame.", placeholder: true, clip: true })
Update(customerBilling01SelectPlanExplorationBentov1, { placeholder: false })
TakeScreenshot([customerBilling01SelectPlanExplorationBentov1])
```

If the exploration gets promoted, the agent moves the frame into the Source of Truth region (reposition; rename to drop the `Exploration_` suffix). Don't dual-track once promoted.

## Step 8: Add a UX State matrix

Per the section convention, state matrices for each surface live in the UX States region.

```js
pageId="page"
customerDashboardStates=Insert(pageId, { type: "frame", name: "Customer / Dashboard / States", layout: "horizontal", gap: 32, x: 0, y: 3000, context: "State matrix for the Customer Dashboard: Default, Loading, Empty, Error, NoPermission.", placeholder: true, clip: true })
Update(customerDashboardStates, { placeholder: false })
TakeScreenshot([customerDashboardStates])
```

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
2. Section regions present and used (Source of Truth, Build Ready, etc.).
3. Hierarchical naming applied to multi-screen flows.
4. `design-system.lib.pen` attached to the document (Libraries tab in the app), if the project uses one.
5. No Exploration frames in the Source of Truth region.
6. Components carry status in `context`.

```js
pageId="page"
TakeScreenshot([pageId])
```

The full canvas screenshot shows the regions visually. Cover top-left, Source of Truth in row 1, Build Ready in row 2, etc.

## See also

- `references/file-architecture.md`: the canonical reference for Cover frames, sections, naming, multi-`.pen` decisions.
- `references/composition-patterns.md` § Component status workflow.
- `assets/design-system/file-architecture.md`: project's file-architecture commitments.
- The project's `design-system/visual-style.md`: its chosen style.
- `assets/examples/example-component-deep-dive.md`: deeper example of working with components within a `.pen`.
- `SKILL.md` § Discipline rules § File architecture.

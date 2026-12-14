# Example: design a dashboard with KPI cards, chart tile, and recent activity

User says:

> *"Design the main dashboard for our analytics SaaS. Show key metrics at the top, a trend chart in the middle, and recent activity below."*

This example shows the agent discovering the runtime and reading project context, picking the dashboard layout, building the three tile types (KPI, chart, table), and verifying with one screenshot.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Read context

```js
get_app_state()
read_skill()
read_skill({ path: "pen-schema.md" })
read_skill({ path: "execute.md" })
read_skill({ path: "guide/table.md" })
```

The agent reads the project's `design-system/visual-style.md` (style + palette + fonts), `tokens.md` (token values), `navigation.md` (project commits sidebar + main), and `data-viz.md` (project's chart palette and library commitments).

Loads `references/layout-patterns.md` § Dashboard layouts and `references/data-viz.md` (the 25-chart selection matrix and tile shapes).

## Step 2: Pick the layout

Per `references/layout-patterns.md` § Dashboard layouts, four shapes:

- **Sidebar + main** (default for B2B SaaS).
- **Top nav + content** (lighter chrome).
- **Three-column** (nav / list / detail).
- **Command-driven**.

The project commits sidebar + main in `navigation.md`. Use that.

Layout shortcut for dashboards (per `references/data-viz.md` § Dashboard tile shapes):
- KPI cards in the top row (3 to 6 across).
- Chart tiles in the middle (2 to 3 across).
- Table tile at the bottom (full-width).

## Step 3: Find canvas space and create the outer frame

`FindEmptySpace` searches the page you pass and returns a position and the `parentId` to insert into. The call that inserts the frame runs it with the frame's size and uses that result at once, so nothing can fill the spot in between.

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
dash=Insert(pos.parentId, { type: "frame", name: "Dashboard", x: pos.x, y: pos.y, width: 1440, height: 900, layout: "horizontal", fill: "$bg", clip: true, placeholder: true, context: "Main dashboard route. Sidebar nav (left, 240px) + main content (right). KPI row at top, chart tile mid-page, recent-activity table at the bottom." })
sidebar=Insert(dash, { type: "ref", ref: "Sidebar", name: "Sidebar", height: "fill_container", metadata: { type: "interactive", testId: "app-sidebar", aria: { role: "navigation", label: "Main" } } })
main=Insert(dash, { type: "frame", name: "Main", layout: "vertical", padding: 32, gap: 24, width: "fill_container", height: "fill_container" })
TakeScreenshot([dash], "detail")
```

## Step 4: KPI cards (top row)

Pick the metrics. For an analytics SaaS: Revenue, MRR, Active users, Churn. Four KPI cards across the top.

Each KPI uses the `KPICard` component from `design-system.lib.pen` (its descendant keys below are placeholders; read the real component first). Anatomy per `references/data-viz.md` § Dashboard tile shapes:

- Big-number value
- Label (subtitle)
- Delta (vs previous period; arrow + percentage)
- Sparkline (inline trend)

```js
main="ID_OF_MAIN"
kpiRow=Insert(main, { type: "frame", name: "KPIRow", layout: "horizontal", gap: 16, width: "fill_container" })
const kpis = [["Revenue (MTD)", "$1.24M", "↑ +14%", "$success"], ["MRR", "$87K", "↑ +5%", "$success"], ["Active users", "12,847", "↑ +8%", "$success"], ["Churn (30d)", "2.1%", "↓ -0.4%", "$success"]]
for (const [label, value, delta, tone] of kpis) {
  card=Insert(kpiRow, { type: "ref", ref: "KPICard", name: "KPI_" + label, width: "fill_container", descendants: { Label: { content: label }, Value: { content: value }, Delta: { content: delta, fill: tone } } })
}
TakeScreenshot([kpiRow], "detail")
```

Use `tabular-nums` on the value (numbers align across cards). The delta colours pair with shape: `↑` for up, `↓` for down, plus `$success` / `$danger` colour. Don't rely on colour alone (per `references/data-viz.md` § Pairing colour with shape).

## Step 5: Chart tile (middle)

Pick the chart per `references/data-viz.md` § The 25-chart selection matrix:
- Trend over time? Line chart.
- One or more series? Up to 5 lines on one chart; small multiples beyond that.

The selection matrix says line chart, but layout cannot place individual line points, so Pen builds a line as a `path` node (see `references/chart-anatomy.md`). This example uses a bar chart for the monthly trend, which layout builds cleanly. Choose the path-based line only when the data or the user demands it.

```js
main="ID_OF_MAIN"
chartTile=Insert(main, { type: "frame", name: "ChartTile_Revenue", layout: "vertical", padding: 24, gap: 16, width: "fill_container", height: 320, fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8, context: "Monthly revenue, 12-month rolling window. Bar chart: current period in $accent. Skeleton with axis hints during load." })
header=Insert(chartTile, { type: "frame", name: "Header", layout: "vertical", gap: 4, width: "fill_container" })
Insert(header, { type: "text", name: "Title", content: "Revenue trend", fontFamily: "$fontDisplay", fontWeight: "600", fontSize: 16, fill: "$textPrimary" })
Insert(header, { type: "text", name: "Subtitle", content: "Last 12 months", fontFamily: "$fontBody", fontSize: 13, fill: "$textSecondary" })
bars=Insert(chartTile, { type: "frame", name: "Bars", layout: "horizontal", alignItems: "end", justifyContent: "space_between", gap: 8, width: "fill_container", height: "fill_container" })
for (const h of [96, 104, 112, 108, 128, 140, 136, 152, 160, 172, 180, 196]) Insert(bars, { type: "frame", name: "Bar", width: "fill_container", height: h, cornerRadius: [2, 2, 0, 0], fill: "$accent" })
TakeScreenshot([chartTile], "detail")
```

Default chart styling (per `references/data-viz.md` § Default chart styling): minimal axes, light gridlines on the value axis only, direct labels at the line ends, tabular numerics on values.

## Step 6: Recent activity table (bottom)

Use a `TableTile` component. Sortable headers, virtualised rows for long lists per `references/performance-design.md` § Virtualisation for long lists.

```js
main="ID_OF_MAIN"
table=Insert(main, { type: "ref", ref: "TableTile", name: "ActivityTable", width: "fill_container", context: "Recent activity, last 50 events. Columns: User, Action, Resource, Time. Sort by Time descending by default. Virtualised after 50 rows. Empty state when no activity.", metadata: { type: "interactive", testId: "activity-table", aria: { role: "grid" }, analytics: { event: "dashboard.activity_sort" } } })
TakeScreenshot([table], "detail")
```

Time column uses absolute time on hover (relative time by default: '2 minutes ago'). Per `references/microcopy.md` § System status: 'Saved 2 minutes ago' beats 'Up to date'.

## Step 7: States to design

Per `references/states.md` § Component states matrix and § Loading taxonomy:
- KPI card skeleton (placeholder values + sparkline skeleton).
- Chart tile skeleton (axis hints + placeholder line).
- Activity table skeleton (5 rows of placeholder cells).
- Empty state per tile (per `references/states.md` § Empty state taxonomy).
- Error state per tile (inline retry; rest of the dashboard renders normally per `references/states.md` § Partial-failure).

## Step 8: Verify in both modes

The dashboard gets one screenshot per `mode` value. First the problem read and `dark`:

```js
dash="ID_OF_DASH"
Get(dash, (n, c) => c.problems && Print(n.name, c.problems), { resolveInstances: true })
Update(dash, { theme: { mode: "dark" } })
TakeScreenshot([dash], "detail")
```

With no problems printed and the dark screenshot clean, restore `light`, the default, screenshot it, and clear the marker, since the frame's checks are done:

```js
dash="ID_OF_DASH"
Update(dash, { theme: { mode: "light" }, placeholder: false })
TakeScreenshot([dash], "detail")
```

Confirm, in both modes:
- KPI numbers tabular-aligned.
- Chart axis labels readable.
- Delta colour pairs with arrow shape.
- Sparkline endpoints visible.
- Recent activity table fits without horizontal scroll at default width.
- Empty / loading / error states designed (or noted as TODO in the project's Phase 1 of the design pass).

Hand back with one-paragraph summary.

## See also

- `references/layout-patterns.md` § Dashboard layouts: the four shapes and when to pick each.
- `references/data-viz.md`: the 25-chart selection matrix and dashboard tile shapes.
- `references/states.md` § Component states matrix and § Loading taxonomy.
- `references/microcopy.md` § System status: time-based copy.
- `references/performance-design.md` § Virtualisation: when to virtualise the activity table.
- `assets/examples/example-data-visualization.md`: deeper example of a multi-chart dashboard.
- `design-system/data-viz.md`: project's chart palette commitments.

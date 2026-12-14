# Example: design a multi-chart dashboard with colour-blind-safe palettes

User says:

> *"Build the analytics dashboard. Show revenue by month, conversion by channel, churn cohort heatmap, and top customers. Use a colour-blind-safe palette."*

This example shows the agent picking the right chart per data shape, applying a colour-blind-safe palette, and designing the dashboard with proper hierarchy.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Read context

Run the runtime entry protocol (tool list, `get_app_state`, `read_skill` for the schema and `execute`). Code blocks are `execute` snippets; each call also carries the document's `uri`; library ids and descendant keys are placeholders for what the inventory returns. Then inventory components and tokens:

```js
Get(n => n.reusable && Print(n.id, n.name))
Print(GetVariables())
```

The agent reads the project's `design-system/visual-style.md`, `tokens.md`, and `data-viz.md` (the project's chart palette and library commitments). Loads `references/data-viz.md` (the 25-chart selection matrix and the Okabe-Ito / ColorBrewer / Viridis palettes) and `references/layout-patterns.md` § Dashboard layouts.

## Step 2: Pick the chart per data shape

Per `references/data-viz.md` § The 25-chart selection matrix:

| Metric | Data shape | Chart pick | Why |
|---|---|---|---|
| Revenue by month | One series over time | Line chart | Trend over time |
| Conversion by channel | Compare across categories | Horizontal bar | Channel names are long; horizontal fits the labels |
| Churn cohort | Two-dimensional (cohort × month) | Heatmap | Two-dimensional density matrix |
| Top customers | Ranked list | Horizontal bar | Top 10 with sortable header |

Avoid the AI defaults: no pie chart for channels (use bar; humans can't compare slice areas); no 3D anywhere; no dual y-axes if revenue and conversion go on one chart (split into small multiples).

## Step 3: Pick the colour-blind-safe palette

Per `references/data-viz.md` § Colour-blind-safe palettes, three families:

- **Okabe-Ito** (8 colours): for categorical chart series.
- **ColorBrewer Sequential / Diverging**: for ordered data (heatmaps).
- **Viridis**: for continuous, perceptually uniform.

The project commits in `design-system/data-viz.md`. For this example: Okabe-Ito for categorical (bar charts, line series), Viridis for the cohort heatmap.

The agent commits the chart palette tokens in `tokens.md`:

```
$chart1: #000000 (Black)
$chart2: #E69F00 (Orange)
$chart3: #56B4E9 (Sky Blue)
$chart4: #009E73 (Bluish Green)
$chart5: #F0E442 (Yellow)
$chart6: #0072B2 (Blue)
$chart7: #D55E00 (Vermilion)
$chart8: #CC79A7 (Reddish Purple)
$heat1 … $heat6: #440154, #414487, #2A788E, #22A884, #7AD151, #FDE725 (Viridis, low to high)
$heatLabelOnDark: #FFFFFF (cell value on $heat1 to $heat3)
$heatLabelOnLight: #000000 (cell value on $heat4 to $heat6)
```

And calls `SetVariables` to mirror them into the `.pen` file's `variables` (after `Print(GetVariables())` shows the names are free):

```js
SetVariables({
  chart1: { type: "color", value: "#000000" },
  chart2: { type: "color", value: "#E69F00" },
  chart3: { type: "color", value: "#56B4E9" },
  chart4: { type: "color", value: "#009E73" },
  chart5: { type: "color", value: "#F0E442" },
  chart6: { type: "color", value: "#0072B2" },
  chart7: { type: "color", value: "#D55E00" },
  chart8: { type: "color", value: "#CC79A7" },
  heat1: { type: "color", value: "#440154" },
  heat2: { type: "color", value: "#414487" },
  heat3: { type: "color", value: "#2A788E" },
  heat4: { type: "color", value: "#22A884" },
  heat5: { type: "color", value: "#7AD151" },
  heat6: { type: "color", value: "#FDE725" },
  heatLabelOnDark: { type: "color", value: "#FFFFFF" },
  heatLabelOnLight: { type: "color", value: "#000000" }
})
```

The Okabe-Ito hues and the Viridis steps encode data, so they stay the same in both modes and carry one value each; so do the two cell-label colours, which are chosen against the cell they sit on, not against the page (white on the three dark steps, black on the three light ones, each above 4.5:1). Every heatmap fill and label then binds one of these variables, never raw hex. The dashboard snippet below places its frame with `FindEmptySpace` in the same call that inserts it.

## Step 4: Plan the dashboard layout

Three rows:

- **Row 1 (KPIs)**: 4 KPI cards across (Revenue, Conversions, Churn, Top customer). Per `references/data-viz.md` § Dashboard tile shapes.
- **Row 2 (charts)**: 2 chart tiles across (Revenue by month line chart; Conversion by channel horizontal bar).
- **Row 3 (chart + table)**: heatmap (left, 60% width) + Top customers table (right, 40% width).

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
dashboard=Insert(pos.parentId, { type: "frame", name: "Dashboard_Analytics", x: pos.x, y: pos.y, width: 1440, layout: "vertical", gap: 24, padding: 32, fill: "$bg", clip: true, placeholder: true, context: "Analytics dashboard. Three rows: KPIs (4 cards), charts (2 tiles), heatmap + table (split). Uses Okabe-Ito for categorical and Viridis for the cohort heatmap. All charts colour-blind-safe; state coding pairs colour with shape." })
rowKpis=Insert(dashboard, { type: "frame", name: "Row_KPIs", layout: "horizontal", gap: 16, width: "fill_container" })
rowCharts=Insert(dashboard, { type: "frame", name: "Row_Charts", layout: "horizontal", gap: 16, width: "fill_container" })
rowHeatmapTable=Insert(dashboard, { type: "frame", name: "Row_HeatmapAndTable", layout: "horizontal", gap: 16, width: "fill_container" })
TakeScreenshot([dashboard], "detail")
```

## Step 5: Build the line chart (revenue by month)

```js
rowCharts="ID_OF_ROW_CHARTS"
lineTile=Insert(rowCharts, { type: "frame", name: "ChartTile_RevenueByMonth", layout: "vertical", gap: 16, padding: 24, width: "fill_container", height: 320, fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8, context: "Line chart, monthly revenue, 12-month rolling window. Single series (current period in $chart6 / Blue). Y-axis starts at zero; gridlines on the value axis only. Direct label at the line endpoint. Skeleton with axis hints during load." })
Insert(lineTile, { type: "text", name: "ChartTitle", content: "Revenue by month", fontWeight: "600", fontSize: 16, fill: "$textPrimary" })
Insert(lineTile, { type: "path", name: "RevenueLine", width: "fill_container", height: 220, geometry: "M0 34 L9 31 L18 32 L27 27 L36 24 L45 25 L54 20 L63 17 L72 14 L81 10 L90 8 L100 4", viewBox: [0, 0, 100, 40], stroke: "$chart6", strokeWidth: 2, strokeLinejoin: "round", context: "Revenue series. Path geometry is a placeholder for real data." })
TakeScreenshot([lineTile], "detail")
```

## Step 6: Build the horizontal bar chart (conversion by channel)

```js
rowCharts="ID_OF_ROW_CHARTS"
barTile=Insert(rowCharts, { type: "frame", name: "ChartTile_ConversionByChannel", layout: "vertical", gap: 12, padding: 24, width: "fill_container", height: 320, fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8, context: "Horizontal bar chart, top 8 channels by conversion. Channel names on the Y axis (long labels). Bars in $chart2 / Orange (Okabe-Ito). Sort descending by default. Value labels at the right end of each bar." })
Insert(barTile, { type: "text", name: "ChartTitle", content: "Conversion by channel", fontWeight: "600", fontSize: 16, fill: "$textPrimary" })
for (const [channel, pct] of [["Organic search", 92], ["Direct", 78], ["Email", 71], ["Referral", 54], ["Paid search", 47], ["Social", 33], ["Affiliate", 22], ["Display", 15]]) {
  barRow=Insert(barTile, { type: "frame", name: "BarRow", layout: "horizontal", alignItems: "center", gap: 12, width: "fill_container" })
  Insert(barRow, { type: "text", name: "ChannelLabel", content: channel, textGrowth: "fixed-width", width: 120, fontSize: 13, fill: "$textSecondary" })
  track=Insert(barRow, { type: "frame", name: "BarTrack", layout: "horizontal", width: "fill_container", height: 14, fill: "$borderMuted", cornerRadius: 2 })
  Insert(track, { type: "frame", name: "Bar", width: pct * 2, height: 14, fill: "$chart2", cornerRadius: 2 })
  Insert(barRow, { type: "text", name: "ValueLabel", content: pct + "%", fontSize: 13, fill: "$textPrimary" })
}
TakeScreenshot([barTile], "detail")
```

## Step 7: Build the heatmap (churn cohort)

```js
rowHeatmapTable="ID_OF_ROW_HEATMAP_TABLE"
heatTile=Insert(rowHeatmapTable, { type: "frame", name: "ChartTile_ChurnCohort", layout: "vertical", gap: 12, padding: 24, width: "fill_container", fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8, context: "Cohort heatmap. Y axis: cohort (signup month). X axis: months since signup. Cell value: % of cohort still active. Viridis sequential scale ($heat1 to $heat6), dark = low retention. Each cell also carries the percentage as text so colour is never the only signal." })
Insert(heatTile, { type: "text", name: "ChartTitle", content: "Churn cohort", fontWeight: "600", fontSize: 16, fill: "$textPrimary" })
for (const cohort of ["Jan", "Feb", "Mar", "Apr", "May"]) {
  heatRow=Insert(heatTile, { type: "frame", name: "Cohort_" + cohort, layout: "horizontal", gap: 4, alignItems: "center" })
  Insert(heatRow, { type: "text", name: "CohortLabel", content: cohort, textGrowth: "fixed-width", width: 40, fontSize: 12, fill: "$textSecondary" })
  for (let i = 0; i < 6; i++) {
    cell=Insert(heatRow, { type: "frame", name: "Cell", layout: "horizontal", alignItems: "center", justifyContent: "center", width: 48, height: 28, fill: "$heat" + (6 - i) })
    Insert(cell, { type: "text", name: "CellValue", content: String(100 - i * 14) + "%", fontSize: 11, fill: i < 3 ? "$heatLabelOnLight" : "$heatLabelOnDark" })
  }
}
TakeScreenshot([heatTile], "detail")
```

## Step 8: Build the top customers table

```js
dashboard="ID_OF_DASHBOARD"
rowHeatmapTable="ID_OF_ROW_HEATMAP_TABLE"
tableTile=Insert(rowHeatmapTable, { type: "ref", ref: "TableTile", name: "TableTile_TopCustomers", width: "fill_container", context: "Top 10 customers by MRR. Columns: Customer, MRR, Tenure, Status. Sort by MRR descending by default. Tabular numerics on MRR column. Status pairs colour with a text label. Virtualised after 50 rows.", metadata: { type: "interactive", testId: "top-customers-table", aria: { role: "grid" }, analytics: { event: "dashboard.table_sort" } } })
Get(dashboard, (n, c) => c.problems && Print(n.name, c.problems), { resolveInstances: true })
TakeScreenshot([dashboard], "detail")
```

## Step 9: Default chart styling

Per `references/data-viz.md` § Default chart styling:

- Y-axis starts at zero on bar charts (truncated y-axis distorts comparison).
- Gridlines only on the value axis, light weight (`$borderMuted`).
- Direct labels at line endpoints (no separate legend for single-series charts).
- Tabular numerics on all monetary values.
- Number format with locale (`$1,234` for en-US; `1.234 €` for de-DE; document the locale in `tokens.md`).

## Step 10: Pair colour with shape

State coding (e.g. growth vs decline, success vs failure) never relies on colour alone. Per `references/data-viz.md` § Pairing colour with shape:

- Up arrow `↑` paired with `$success` colour for growth.
- Down arrow `↓` paired with `$danger` colour for decline.
- Solid line for current period; dashed line for prior period.

Document each pairing in the relevant component's `context`.

## Step 11: Loading and empty states

Per `references/data-viz.md` § Loading states for charts:

- Skeleton with axis hints during chart load (better than a spinner; tells the user the shape).
- Empty state per chart (per `references/states.md` § Empty state taxonomy: name what's empty, suggest refinements).

## Step 12: Verify in both modes

Step 8 screenshotted the finished dashboard in `light`, the default `mode`, and its problem read was clean. Switch it to `dark` and screenshot it:

```js
dashboard="ID_OF_DASHBOARD"
Update(dashboard, { theme: { mode: "dark" } })
TakeScreenshot([dashboard], "detail")
```

When the dark screenshot holds (the Viridis cells and their labels look the same as in light, and `$chart1` black still reads as a series against the dark `$surface`; if it does not, swap that series to another Okabe-Ito hue), restore `light`, screenshot it, and clear the marker, since the frame's checks are now done:

```js
dashboard="ID_OF_DASHBOARD"
Update(dashboard, { theme: { mode: "light" }, placeholder: false })
TakeScreenshot([dashboard], "detail")
```

Confirm:
- All charts use Okabe-Ito or Viridis (colour-blind-safe).
- No pie charts, no 3D, no dual y-axes.
- Y-axis starts at zero on bar chart.
- Heatmap uses sequential Viridis (correct for ordered data), bound to `$heat1` to `$heat6`, with no raw hex on any cell or label.
- State coding pairs colour with shape.
- Loading skeletons match chart shapes.

Run a colour-blind simulator (Stark, Sim Daltonism, Chrome DevTools Vision Deficiencies) to verify all chart series remain distinguishable for deuteranopia and protanopia.

## See also

- `references/data-viz.md`: 25-chart selection matrix, colour-blind-safe palettes, dashboard tile shapes.
- `references/layout-patterns.md` § Dashboard layouts.
- `references/states.md` § Loading taxonomy.
- `design-system/data-viz.md`: project's chart palette and library commitments.
- `assets/examples/example-dashboard.md`: simpler dashboard example.
- `design-system/tokens.md`: chart palette tokens (`$chart1` through `$chart8`).

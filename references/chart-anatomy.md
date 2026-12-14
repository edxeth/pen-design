# Chart anatomy

Concrete Pen build instructions for every chart type agents build in product dashboards. Each section has three parts:

1. **Anatomy**: the node tree, pixel values, and property rules.
2. **Worked ops**: an `execute` excerpt you can adapt. Rebind ids at its top as `SKILL.md` says, never set `id`, and end a finished chunk with `TakeScreenshot`.
3. **What generic looks like**: the ops that produce slop output, and why they fail.

Read this alongside `data-viz.md` (which tells you *which* chart to pick) and Pen's `read_skill({ path: "guide/charts.md" })`. When `data-viz.md` says "use a line chart", come here to know what a polished line chart looks like in Pen coordinates.

**Two schema rules shape every tree below.** `fill_container` needs a parent with a `layout`, so plot areas are flex frames, not `layout: "none"`. A layer that must overlap the plot (grid lines, a line path, an area fill) is a `layoutPosition: "absolute"` child at `x: 0, y: 0`, sized in pixels to the plot's resolved bounds, which a `Get` visitor reads in the same call (`c.bounds`). Insert every in-flow sibling first (bars, axis-label rows), then read the bounds, then build the absolute layers: a sibling inserted later takes space from the plot, and the fixed layer no longer matches it. When the plot's size changes later (new labels, a resized card), rebuild those layers. Positions and sizes are numbers, never percentages.

---

## Dashboard shell

The frame everything lives inside. Get this wrong and every chart inside it looks wrong too.

### Anatomy

```
DashboardPage (frame, 1440 x 900, layout: horizontal)
├── Sidebar (frame, 220 x fill_container, layout: vertical)
│   ├── SidebarHeader (frame, fill_container x 56, layout: horizontal)
│   │   ├── Logo (frame or icon, 24 x 24)
│   │   └── ProductName (text, $textSm, $textPrimary, fontWeight: "600")
│   ├── SidebarNav (frame, fill_container x fit_content, layout: vertical, gap: 2, padding: [4, 8])
│   │   └── NavItem × N (frame, fill_container x 32, layout: horizontal, gap: 8, padding: [0, 8], cornerRadius: 6)
│   │       ├── NavIcon (icon, 16 x 16, $iconMd)
│   │       └── NavLabel (text, $textSm, $textSecondary)
│   └── SidebarFooter (frame, fill_container x 56, layout: horizontal, padding: [0, 12])
│       └── UserRow (avatar + name)
└── MainContent (frame, fill_container x fill_container, layout: vertical)
    ├── Topbar (frame, fill_container x 56, layout: horizontal, alignItems: center, padding: [0, 24], justifyContent: space_between)
    │   ├── PageTitle (text, $textBase, $textPrimary, fontWeight: "600")
    │   └── TopbarActions (layout: horizontal, gap: 8)
    ├── ContentArea (frame, fill_container x fill_container, layout: vertical, gap: 24, padding: [24, 24])
    │   ├── KPIRow (frame, fill_container x fit_content, layout: horizontal, gap: 16)
    │   │   └── KPICard × N
    │   └── ChartRow (frame, fill_container x fit_content, layout: horizontal, gap: 16)
    │       └── ChartCard × N
```

### Critical measurements

| Element | Width | Height | Notes |
|---------|-------|--------|-------|
| Sidebar | 220 | fill_container | Never wider than 240. Narrower (180) for dense tools. |
| Topbar | fill_container | 56 | 48 for compact. Never below 44 (touch target). |
| Content padding | 24 on all sides | | 16 for dense products (data tables, developer consoles). |
| Card gap | 16 | | 24 for spacious layouts (marketing, consumer apps). |
| KPI card | fill_container | fit_content | Equal width across the row via fill_container + gap. |
| Chart card | fill_container | 280–360 | Height depends on chart type; declare explicitly. |

### Worked ops (skeleton, one call)

```
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
screen=Insert(pos.parentId, {
  type: "frame", name: "DashboardPage",
  context: "Main dashboard view. 1440-wide desktop layout.",
  layout: "horizontal", width: 1440, height: 900, x: pos.x, y: pos.y,
  fill: "$surfaceBase", clip: true, placeholder: true
})
sidebar=Insert(screen, {
  type: "frame", name: "Sidebar",
  context: "Primary navigation. Persistent on desktop.",
  layout: "vertical", width: 220, height: "fill_container",
  fill: "$surfaceSidebar",
  stroke: "$border", strokeWidth: 1
})
main=Insert(screen, {
  type: "frame", name: "MainContent",
  layout: "vertical", width: "fill_container", height: "fill_container",
  fill: "$surfaceBase"
})
topbar=Insert(main, {
  type: "frame", name: "Topbar",
  context: "Page-level header. Contains breadcrumb, actions, user context.",
  layout: "horizontal", alignItems: "center",
  justifyContent: "space_between",
  width: "fill_container", height: 56,
  padding: [0, 24],
  fill: "$surface",
  stroke: "$border", strokeWidth: 1
})
content=Insert(main, {
  type: "frame", name: "ContentArea",
  layout: "vertical", gap: 24, padding: [24, 24],
  width: "fill_container", height: "fill_container",
  fill: "$surfaceBase"
})
```

### What generic looks like

```
// WRONG: pure black sidebar, white content, no border
sidebar=Insert(screen, { fill: "#000000", ... })
main=Insert(screen, { fill: "#FFFFFF", ... })

// WRONG: sidebar too wide (wastes content space)
sidebar=Insert(screen, { width: 280, ... })

// WRONG: no topbar height declared, no border between sidebar and content
// Result: floating sidebar, undefined edge, AI-assembled look
```

The dark-sidebar-on-white-content combination is the single strongest AI-assembled signal in dashboard design. Use `$surfaceSidebar` (a variable that resolves to a subtle tint of `$surface` in light mode, not pure black) and a `1px $border` stroke between panels instead.

---

## Bar chart (vertical column)

### Anatomy

```
BarChartCard (frame, fill_container x 280, layout: vertical, gap: 0,
              fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8)
├── ChartHeader (frame, fill_container x fit_content, layout: horizontal,
│               justifyContent: space_between, alignItems: center, padding: [16, 16, 12, 16])
│   ├── ChartTitle (text, $textBase, $textPrimary, fontWeight: "600")
│   └── ChartPeriod (text, $textSm, $textMuted)
├── ChartBody (frame, fill_container x fill_container, layout: horizontal, gap: 8, padding: [0, 16])
│   ├── YAxisLabels (frame, 32 x fill_container, layout: vertical, justifyContent: space_between,
│   │               alignItems: end)
│   │   └── YLabel × 4 (text, $textXs, $textMuted, content: "30M", "20M", "10M", "0")
│   └── BarsArea (frame, fill_container x fill_container, layout: horizontal,
│                 alignItems: end, gap: 8)
│       ├── GridLayer (frame, layoutPosition: absolute, x: 0, y: 0, width and height in px
│       │             from BarsArea's bounds, layout: vertical, justifyContent: space_between)
│       │   └── GridLine × 4 (frame, fill_container x 1, fill: "$borderMuted")
│       │       // built after every in-flow row, then moved to index 0 so it renders behind the bars
│       └── Bar × N (frame, fill_container x <explicit px>, fill: "$chart-1", cornerRadius: [2,2,0,0])
└── XAxisLabels (frame, fill_container x fit_content, layout: horizontal, gap: 8,
                 padding: [8, 16, 16, 56])
    └── XLabel × N (text, textGrowth: fixed-width, width: fill_container, textAlign: center,
                    $textXs, $textMuted, content: "Apr 28")
        // same count and gap as the bars, so layout aligns each label under its bar;
        // the 56px left padding is 16 + the 32px axis + the 8px gap
```

### Critical measurements

| Element | Value | Notes |
|---------|-------|-------|
| Bar width | `fill_container` in BarsArea | Equal widths from layout; never hand-placed. |
| Bar gap | `gap: 8` on BarsArea and XAxisLabels | Gap should read as ~30–40% of bar width visually. |
| Bar corner radius | `[2, 2, 0, 0]` | Top corners only. Full cornerRadius makes bars look like pills. |
| Y-axis label width | 32 px | Fixed. Labels right-aligned. |
| Grid lines | `$borderMuted`, 1 px height, `fill_container` width | Horizontal only. Never vertical. |
| Chart card height | 280 px minimum | Less and the bars become too short to read. |

### Worked ops

```
chartCard=Insert(content, {
  type: "frame", name: "BarChartCard",
  context: "API call volume per day. Bars are discrete daily buckets.",
  layout: "vertical", gap: 0,
  width: "fill_container", height: 280,
  fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8
})
chartHeader=Insert(chartCard, {
  type: "frame", name: "ChartHeader",
  layout: "horizontal", alignItems: "center", justifyContent: "space_between",
  width: "fill_container", height: "fit_content", padding: [16, 16, 12, 16]
})
chartTitle=Insert(chartHeader, {
  type: "text", name: "ChartTitle", content: "API Call Volume",
  fontSize: "$textBase", fontWeight: "600", fill: "$textPrimary"
})
chartPeriod=Insert(chartHeader, {
  type: "text", name: "ChartPeriod", content: "Last 7 days",
  fontSize: "$textSm", fill: "$textMuted"
})
chartBody=Insert(chartCard, {
  type: "frame", name: "ChartBody",
  layout: "horizontal", gap: 8, padding: [0, 16],
  width: "fill_container", height: "fill_container"
})
yAxis=Insert(chartBody, {
  type: "frame", name: "YAxisLabels",
  layout: "vertical", justifyContent: "space_between", alignItems: "end",
  width: 32, height: "fill_container"
})
for (const v of ["30M", "20M", "10M", "0"]) Insert(yAxis, { type: "text", name: "YLabel", content: v, fontSize: "$textXs", fill: "$textMuted" })
barsArea=Insert(chartBody, {
  type: "frame", name: "BarsArea",
  layout: "horizontal", alignItems: "end", gap: 8,
  width: "fill_container", height: "fill_container"
})
const days = [["Apr 28", 120], ["Apr 29", 96], ["Apr 30", 140], ["May 1", 88], ["May 2", 152], ["May 3", 110], ["May 4", 168]]
for (const [day, h] of days) Insert(barsArea, { type: "frame", name: "Bar_" + day.replace(" ", ""), width: "fill_container", height: h, fill: "$chart-1", cornerRadius: [2, 2, 0, 0] })
xLabels=Insert(chartCard, {
  type: "frame", name: "XAxisLabels",
  layout: "horizontal", gap: 8, padding: [8, 16, 16, 56],
  width: "fill_container"
})
for (const [day] of days) Insert(xLabels, { type: "text", name: "XLabel", content: day, textGrowth: "fixed-width", width: "fill_container", textAlign: "center", fontSize: "$textXs", fill: "$textMuted" })
const b = Get(barsArea, (n, c) => n.id === barsArea ? c.bounds : undefined)[0]
grid=Insert(barsArea, {
  type: "frame", name: "GridLayer", layoutPosition: "absolute", x: 0, y: 0,
  width: b.width, height: b.height, layout: "vertical", justifyContent: "space_between"
})
for (let i = 0; i < 4; i++) Insert(grid, { type: "frame", name: "GridLine", width: "fill_container", height: 1, fill: "$borderMuted" })
Move(grid, barsArea, 0)
TakeScreenshot([chartCard], "detail")
```

Bar heights are pixels proportional to the data value: `(value / max) × plot height`.

### What generic looks like

```
// WRONG: gradient fill on bars
barFill=Insert(barsArea, { fill: [{ type: "gradient", ... }] })

// WRONG: all bars same height (placeholder data with equal values)
// Every bar at height: 100 — looks like a loading state, not data

// WRONG: cornerRadius on all four corners
barFill=Insert(..., { cornerRadius: 8 })  // bars become pills

// WRONG: purple/blue gradient that matches the sidebar
// Result: the AI "signature" dashboard — recognisable in under 1 second

// WRONG: full fill_container height on bars (no variation)
// Makes the chart look like a solid rectangle
```

**Highlight-latest move:** the most recent bar gets `fill: "$chart-1"` at full opacity. Prior bars get `opacity: 0.5` on the bar node. This signals "this is the current period" without a separate legend — not all bars the same colour.

---

## Bar chart (horizontal)

Use when category labels are long or there are more than 8 categories.

### Anatomy

Same as vertical bar but rotated:

```
BarsArea (layout: vertical, justifyContent: space_between, gap: 6)
└── BarRow × N (layout: horizontal, alignItems: center, gap: 8,
                width: fill_container, height: 24)
    ├── RowLabel (text, textGrowth: fixed-width, width: 80, textAlign: right, $textXs, $textMuted)
    ├── BarTrack (frame, fill_container x 8, layout: horizontal, fill: "$surfaceMuted", cornerRadius: 4)
    │   └── BarFill (frame, <px: (value / max) × track width> x 8, fill: "$chart-1", cornerRadius: 4)
    └── ValueLabel (text, $textXs, $textMuted, content: "847K")
```

### Critical measurements

| Element | Value | Notes |
|---------|-------|-------|
| Bar track height | 8 px | Thin bars read as data. Thick bars (24+ px) look like buttons. |
| Bar fill width | explicit px based on data proportion | Calculate: `(value / max) * trackWidth`, reading the track width from its bounds. Never `fill_container`. |
| Label width | 80–120 px | Fixed; right-aligned. Adjust if labels are longer. |
| Row height | 24 px | Gives breathing room between bars. |
| Gap between rows | 6 px | Tighter = more data-dense. |

### What generic looks like

```
// WRONG: thick bars (height: 32+) — looks like a settings list, not a chart
// WRONG: no value labels — user can't read precise values
// WRONG: bars all the same width — same issue as vertical chart, looks like loading state
// WRONG: no track background — bar appears to float in space with no reference
```

---

## Line chart

### Anatomy

Layout cannot position individual data points, so line charts are the hardest chart to build in Pen. Prefer a bar chart when the data allows it. When a line is required, draw it as a `path` node with `geometry` in data coordinates and a `viewBox` that spans the data range: the viewBox stretches to fill the node box, so the path lines up with the plot as long as the node has the plot's size. Put axis labels in layout rows, never as absolutely positioned labels over the chart.

```
LineChartCard (frame, fill_container x 280, layout: vertical,
               fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8)
├── ChartHeader (same as bar chart)
├── ChartCanvas (frame, fill_container x fill_container, layout: vertical, padding: [16, 16, 0, 48])
│   └── PlotArea (frame, fill_container x fill_container, layout: vertical,
│                 justifyContent: space_between)
│       ├── GridLine × 3 (frame, fill_container x 1, fill: "$borderMuted")
│       ├── XAxis (frame, fill_container x 1, fill: "$border")   // the baseline, last in the column
│       ├── (Optional) AreaFill (path, absolute; see Area chart)
│       ├── LinePath (path, layoutPosition: absolute, x: 0, y: 0, width and height in px
│       │             from PlotArea's bounds, viewBox: data range, stroke: "$chart-1",
│       │             strokeWidth: 2, no fill)
│       └── (Optional) EventMarkers (path with the same box and viewBox, small circles
│                                    at the highlighted points only)
└── XLabels (frame, fill_container x fit_content, layout: horizontal,
             justifyContent: space_between, padding: [4, 16, 16, 48])
    └── XLabel × N (text, $textXs, $textMuted)
```

### Critical measurements

| Element | Value | Notes |
|---------|-------|-------|
| Line stroke | 2 px | 1.5 px in small multiples or sparklines. Never thinner than 1.5. |
| Grid line stroke | 1 px | `$borderMuted`. Horizontal only. 4–6 lines maximum. |
| Data point marker | 4–6 px circle | Only at event callouts, never on every point. |
| Chart padding | 16 top, 48 left (y-axis space), 16 right; x-labels in their own row below | Adjust left padding for y-axis label width. |
| Multiple series cap | 4 series maximum | Label directly at line ends, not with a legend. |

### Worked ops

```
canvas=Insert(chartCard, {
  type: "frame", name: "ChartCanvas",
  layout: "vertical", padding: [16, 16, 0, 48],
  width: "fill_container", height: "fill_container"
})
plot=Insert(canvas, {
  type: "frame", name: "PlotArea",
  layout: "vertical", justifyContent: "space_between",
  width: "fill_container", height: "fill_container"
})
for (let i = 0; i < 3; i++) Insert(plot, { type: "frame", name: "GridLine", width: "fill_container", height: 1, fill: "$borderMuted" })
Insert(plot, { type: "frame", name: "XAxis", width: "fill_container", height: 1, fill: "$border" })
xLabels=Insert(chartCard, {
  type: "frame", name: "XLabels",
  layout: "horizontal", justifyContent: "space_between",
  padding: [4, 16, 16, 48], width: "fill_container"
})
for (const m of ["Jan", "Mar", "May", "Jul"]) Insert(xLabels, { type: "text", name: "XLabel", content: m, fontSize: "$textXs", fill: "$textMuted" })
const b = Get(plot, (n, c) => n.id === plot ? c.bounds : undefined)[0]
const values = [42, 48, 45, 60, 58, 71, 66, 80]           // data, 0–100 scale
const d = values.map((v, i) => (i ? "L" : "M") + i * 10 + " " + (100 - v)).join(" ")
Insert(plot, {
  type: "path", name: "LinePath", layoutPosition: "absolute", x: 0, y: 0,
  width: b.width, height: b.height, geometry: d, viewBox: [0, 0, (values.length - 1) * 10, 100],
  stroke: "$chart-1", strokeWidth: 2, strokeLinejoin: "round"
})
TakeScreenshot([chartCard], "detail")
```

The viewBox's y runs down, so the path uses `100 - value`. Keep the y-axis range, the viewBox height, and the y-axis labels on the same scale.

### What generic looks like

```
// WRONG: line stroke 1px — disappears on high-DPI screens
// WRONG: point markers on every data point — visual noise, not signal
// WRONG: gradient fill under the line applied by default
//   → If you want an area chart, declare it explicitly (see Area chart section)
//   → A line chart with a semi-transparent fill is a different chart type
// WRONG: y-axis starting at a non-zero value without a label — misleads the reader
// WRONG: 6+ series, all the same weight — unreadable, use small multiples instead
// WRONG: legend in a box on the right — label lines directly at their endpoints
```

**For data-dense product surfaces:** lines are thinner (1.5 px), filled area optional (5–10% opacity), colour from `$chart-1` only unless a second series is genuinely needed. No point markers — they add visual noise at small sizes.

---

## Area chart

An area chart is a line chart where the region below the line is filled. Build as a line chart (above) with one additional fill path.

### The fill layer

```
// After the in-flow rows and the bounds read, before the LinePath (so it renders behind it), insert into PlotArea:
AreaFill (path, layoutPosition: absolute, x: 0, y: 0, same width, height, and viewBox as LinePath)
// geometry: the line's points, then down to the baseline and back: d + " L<lastX> 100 L0 100 Z"
// fill: "$chart-1"; opacity on the node: 0.08–0.12 (light mode), 0.15–0.20 (dark mode)
// no stroke; the LinePath above draws the edge
```

### Critical rules

- Zero baseline is mandatory. An area chart where the bottom of the fill doesn't reach zero misrepresents the data.
- When two series overlap, the front series must be semi-transparent so the one behind shows through. Use `opacity` on the path node.
- Stacked area (where series stack on top of each other) requires all series except the bottom one to use a chart library. In Pen mockups, draw each band as its own closed path in the shared viewBox.
- Do not use an area chart when the trend is the message and the area adds no information. A plain line is cleaner.

### What generic looks like

```
// WRONG: full opacity fill (blocks view of data behind it)
AreaFill=Insert(canvas, { fill: "$chart-1", opacity: 1.0 })

// WRONG: gradient fill from full colour to transparent
// → AI's go-to area chart treatment. Looks decorative, not analytical.
// → Use flat semi-transparent fill instead.
AreaFill=Insert(canvas, { fill: [{ type: "gradient", ... }] })

// WRONG: area chart where the baseline is not at zero
// The fill bottom hangs in mid-air — the data looks like it starts at a non-zero baseline
```

---

## Donut chart

### Anatomy

Donut charts are built from `ellipse` nodes. Use `fill` with `innerRadius` (0 is solid, up to 1 is hollow) to create the ring, and `startAngle` / `sweepAngle` (degrees, counter-clockwise from the right) to draw each segment. Do not fake the hole with an overlapping surface-colored ellipse and do not build the ring from a stroke.

```
DonutCard (frame, fill_container x 200, layout: vertical, gap: 8,
           fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8,
           padding: [16, 16])
├── ChartTitle (text, $textBase, $textPrimary, fontWeight: "600")
├── DonutWrapper (frame, 120 x 120, layout: horizontal, justifyContent: center, alignItems: center)
│   ├── DonutTrack (ellipse, 120 x 120, layoutPosition: absolute, x: 0, y: 0,
│   │               fill: "$surfaceMuted", innerRadius: 0.73)
│   ├── DonutSegment × N (ellipse, 120 x 120, layoutPosition: absolute, x: 0, y: 0,
│   │                     fill: "$chart-N", innerRadius: 0.73,
│   │                     startAngle: <running total>, sweepAngle: <share of 360>)
│   │   // Segments stack on the same box; each starts where the previous one ended
│   └── CentreValue (text, $text2xl, $textPrimary, fontWeight: "700")
│       // In the layout flow, so the wrapper centres it. Only one number in the centre.
└── Legend (frame, fill_container x fit_content, layout: vertical, gap: 6)
    └── LegendItem × N (layout: horizontal, gap: 8, alignItems: center)
        ├── Swatch (frame, 8 x 8, cornerRadius: 2, fill: "$chart-N")
        └── LegendLabel (text, $textSm, $textSecondary)
```

### Critical measurements

| Element | Value | Notes |
|---------|-------|-------|
| Outer ring diameter | 120 px (card), 80 px (small tile) | Scale proportionally. |
| Ring thickness | 16 px | ~13% of outer diameter, so `innerRadius` is about 0.73 at 120 px. Thinner = harder to read. Thicker = looks like a pie. |
| Donut hole diameter | outer × `innerRadius` = about 88 px | Centre value needs space; don't make the hole too small. |
| Centre value size | `$text2xl` (24 px) | One number only. No unit abbreviation that changes the meaning. |
| Maximum segments | 4 | More than 4: use a horizontal bar chart instead. |

### What generic looks like

```
// WRONG: giant number in the centre that doesn't match any segment
DonutHoleValue=Insert(hole, { content: "1,284" })
// ...but the donut shows a percentage breakdown — the number is the total,
// not readable from the segments. Confusing.

// WRONG: 6+ segments with no grouping
// → Use "Other" for anything below 5% of the total

// WRONG: equal-sized segments used as a design pattern
// → A donut where all segments are the same size communicates nothing

// WRONG: 3D donut (rendered with perspective)
// → 3D distorts area perception; the front segments look larger than the back
```

---

## Bullet graph

The bullet graph replaces gauge/speedometer dials. It shows actual vs target vs performance ranges in a compact bar.

### Anatomy

```
BulletCard (frame, fill_container x fit_content, layout: vertical, gap: 8,
            fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8,
            padding: [12, 16])
├── BulletLabel (text, $textSm, $textMuted, content: "P95 Latency")
├── BulletChart (frame, W x 20, layout: none)   // W: a fixed track width in px, e.g. 280
│   ├── Ranges (frame, W x 20, x: 0, y: 0, layout: horizontal, cornerRadius: 4, clip: true)
│   │   ├── RangePoor (frame, 0.3 × W x 20, fill: "$chartSeq-200")
│   │   │   // The "poor" performance band — leftmost, lightest shade
│   │   ├── RangeSatisfactory (frame, 0.3 × W x 20, fill: "$chartSeq-400")
│   │   │   // Mid range — medium shade, same hue
│   │   └── RangeGood (frame, 0.4 × W x 20, fill: "$chartSeq-600")
│   │       // Good range — darkest shade of the same hue
│   ├── ActualBar (frame, (actual / max) × W x 12, x: 0, y: 4, fill: "$textPrimary", cornerRadius: 2)
│   │   // The actual value — foreground bar, centred vertically in the track
│   │   // Darker, more prominent than the background ranges
│   └── TargetMarker (frame, 2 x 20, x: (target / max) × W, y: 0, fill: "$textPrimary")
│       // Vertical line at the target value. Same colour as ActualBar.
│       // Every size and position is a computed pixel number.
└── BulletValues (frame, fill_container x fit_content, layout: horizontal,
                 justifyContent: space_between)
    ├── ActualValue (text, $textSm, $textPrimary, fontWeight: "600", content: "142ms")
    └── TargetValue (text, $textXs, $textMuted, content: "Target: 120ms")
```

### Critical measurements

| Element | Value | Notes |
|---------|-------|-------|
| Track height | 20 px | Background ranges fill the full height. |
| Actual bar height | 12 px | Centred in the track (`y: 4`). Narrower than the track so ranges show around it. |
| Target marker width | 2 px | Exact pixel position = `(target / max) * trackWidth`. |
| Range proportions | Customise per metric | Typical: 0–50% poor, 50–80% satisfactory, 80–100% good. |
| Track colour | Same hue, three lightness steps | `$chartSeq-200`, `$chartSeq-400`, `$chartSeq-600`. Never three different hues. |

### Why agents get this wrong

Most agents have never seen a bullet graph described in Pen coordinates. Without this anatomy they default to:

```
// WHAT AGENTS PRODUCE BY DEFAULT:
// A progress bar with a single flat fill — no performance bands, no target marker
ProgressBar=Insert(card, { type: "frame", width: "fill_container", height: 8,
                       fill: "$chart-1", cornerRadius: 4 })
// This is not a bullet graph. It shows actual but not target, and has no performance context.

// Or worse: a speedometer dial built from arc ellipses
// → Gauges are banned. They waste space and encode data inaccurately.
```

---

## Heatmap grid (XY / calendar)

### XY heatmap anatomy

```
HeatmapCard (frame, fill_container x fit_content, layout: vertical, gap: 8,
             fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8,
             padding: [16, 16])
├── ChartTitle (text)
├── HeatmapGrid (frame, fill_container x fit_content, layout: vertical, gap: 2)
│   └── HeatmapRow × N (frame, fill_container x fit_content, layout: horizontal, gap: 2)
│       ├── RowLabel (text, textGrowth: fixed-width, width: 48, textAlign: right, $textXs, $textMuted)
│       └── HeatmapCell × M (frame, 20 x 20, cornerRadius: 2, fill: "$chartSeq-<N>")
│           // Cell fill comes from the sequential palette based on value intensity
│           // No text inside cells unless the grid is large enough to read it (cell ≥ 28px)
└── XAxisLabels (frame, fill_container x fit_content, layout: horizontal,
                 justifyContent: space_between, padding: [0, 0, 0, 48])
    └── XLabel × M (text, $textXs, $textMuted)
```

### Critical measurements

| Element | Value | Notes |
|---------|-------|-------|
| Cell size | 20 x 20 px (compact); 28 x 28 (readable) | Smaller than 16 px: labels become unreadable. |
| Cell gap | 2 px | Tighter than bar charts because cells are already contained shapes. |
| Row label width | 48 px | Fixed; right-aligned. Enough for "Mon", "23:00". |
| Sequential palette depth | 5 steps minimum | `$chartSeq-50` through `$chartSeq-900`. More steps = finer gradient. |

### Calendar heatmap anatomy (GitHub-style activity grid)

```
CalendarGrid (frame, fill_container x fit_content, layout: horizontal, gap: 2,
              alignItems: start)
└── WeekColumn × 52 (frame, fit_content x fit_content, layout: vertical, gap: 2)
    └── DayCell × 7 (frame, 12 x 12, cornerRadius: 2, fill: "$chartSeq-<N>")
    // Cells with no activity: fill "$surfaceMuted"
    // Cells with activity: fill from sequential palette proportional to intensity
```

### What generic looks like

```
// WRONG: rainbow palette on heatmap cells (different hue per value range)
// Sequential data needs a single-hue palette varying in lightness.
// Multiple hues imply categorical differences, not magnitude.

// WRONG: cells with text values when cells are 16px — unreadable

// WRONG: equal colours across all cells (no variation in intensity)
// This happens when all placeholder values are set to the same number.
// Always vary cell values to show gradient.
```

---

## Data table

Tables are charts too. They need the same care. Use the project's Table component when it has one; otherwise follow Pen's `guide/table.md` hierarchy (table, row, cell frame, content), which this anatomy applies.

### Anatomy

```
TableCard (frame, fill_container x fit_content, layout: vertical, gap: 0, clip: true,
           fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8)
├── HeaderRow (frame, fill_container x 36, layout: horizontal, fill: "$surfaceMuted", padding: [0, 16])
│   └── HeaderCell × N (frame, <column width> x fill_container, layout: horizontal, alignItems: center)
│       └── ColumnHeader (text, $textXs, fontWeight: "600", fill: "$textSecondary",
│                         letterSpacing: 0.5, content typed in capitals: "STATUS")
│       // Column widths: declare explicitly (not fill_container on all)
│       // Text columns: fill_container. Number columns: fixed (64–80 px). Status: 80–100 px.
├── TableDivider (frame, fill_container x 1, fill: "$border")
└── TableBody (frame, fill_container x fit_content, layout: vertical)
    └── DataRow × N (frame, fill_container x 44, layout: horizontal, padding: [0, 16])
        // Alternating row fill: every other row gets fill: "$surfaceMuted" with opacity 0.4 on the row
        // Or: no alternating fill, rely on row hover state + 1px dividers
        ├── TextCell (frame, fill_container x fill_container, layout: horizontal, alignItems: center)
        │   └── CellText (text, $textSm, $textPrimary)
        ├── NumberCell (frame, 80 x fill_container, layout: horizontal, alignItems: center,
        │   │           justifyContent: end)
        │   └── CellNumber (text, $textSm, $fontMono, $textPrimary)
        │       // Numbers: monospaced font, right-aligned by the cell, never left-aligned
        └── StatusCell (frame, 96 x fill_container, layout: horizontal, alignItems: center)
            └── Badge (frame, fit_content x 20, layout: horizontal, alignItems: center, padding: [0, 6],
                       cornerRadius: 10, fill: "$success-100")
                └── BadgeText (text, $textXs, fontWeight: "500", fill: "$success-700")
```

The schema has no text transform: type uppercase labels in capitals. Header cells use the same widths as the data cells below them.

### Critical rules

- **Numbers: right-aligned, monospaced.** `$fontMono` for all numeric cells. Never left-aligned numbers: decimal places won't line up and values become hard to compare.
- **Text: left-aligned.** Standard reading direction.
- **Status columns: badge with colour + text.** Never colour-only (accessibility). Badge background at 10–15% opacity of status colour; text at 700-weight of status colour.
- **Header height: 36 px.** Row height: 44 px minimum (touch target). 40 px acceptable on desktop-only products.
- **Column widths: mixed, not all fill_container.** Fixed widths for status, number, and action columns. fill_container only for the primary label/name column.
- **Dividers: 1 px `$border` between rows, OR alternating row fill, not both.** Both at once is visual noise.

### What generic looks like

```
// WRONG: all columns fill_container (columns are random widths)
// WRONG: numbers left-aligned with a system font (values don't line up)
// WRONG: status as coloured text with no background (invisible at a glance)
// WRONG: 32px row height (too small for touch, cramped on desktop)
// WRONG: no column header distinction from data rows (header lost in the table)
// WRONG: full-opacity alternating row fills that compete with status colours
```

---

## Sparkline

A sparkline is not a bar chart. Its bars are 3 to 4 px wide with explicit heights. `fill_container` bars become 40 to 60 px slabs that read as a loading skeleton.

```js
sparkId=Insert(kpiCardId, { type: "frame", name: "Sparkline", context: "Last 10 days. Bar height encodes relative volume.", layout: "horizontal", alignItems: "end", gap: 2, width: 60, height: 32 })
for (const h of [8, 12, 10, 20, 16, 24, 18, 28, 22, 32]) Insert(sparkId, { type: "frame", name: "Bar", width: 3, height: h, cornerRadius: 1, fill: "$accent" })
```

- Vary the heights to show a trend. Equal heights read as a progress bar.
- No axes, no labels, no tooltip on the sparkline itself.

```
// WRONG (the most common agent failure):
bar=Insert(sparklineArea, { width: "fill_container", height: "fill_container" })
// Result: one bar filling the entire sparkline area. Looks like a loading bar.
```

## KPI card with a hairline border

```js
cardId=Insert(rowId, { type: "frame", name: "KPICard_TotalCalls", context: "Total API calls for the selected period. Click opens the Requests view.", metadata: { type: "interactive", testId: "kpi-total-calls" }, layout: "vertical", gap: 8, padding: [16, 16, 12, 16], width: "fill_container", fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8 })
Insert(cardId, { type: "text", name: "MetricLabel", content: "Total API calls", fontSize: 13, fill: "$text-muted" })
valueRowId=Insert(cardId, { type: "frame", name: "ValueRow", layout: "horizontal", alignItems: "center", justifyContent: "space_between", width: "fill_container" })
Insert(valueRowId, { type: "text", name: "MetricValue", content: "24.7M", fontSize: 28, fontWeight: "600", fill: "$text-primary" })
Insert(valueRowId, { type: "text", name: "DeltaBadge", content: "+18%", fontSize: 12, fill: "$success" })
```

On data-dense product surfaces the hairline border is the elevation signal. Add a shadow only when the direction calls for it.

---

## General polish rules (apply to every chart)

These are the differences between "technically correct" and "looks finished".

| Detail | Wrong | Right |
|--------|-------|-------|
| Card edge | No border, floating | `stroke: "$border", strokeWidth: 1` |
| Card corner | `cornerRadius: 0` or `cornerRadius: 16` | `cornerRadius: 8` (default for data cards) |
| Chart title weight | `fontWeight: "400"` (same as body) | `fontWeight: "600"` |
| Y-axis labels | Missing entirely | Present, right-aligned, `$textXs`, `$textMuted` |
| X-axis labels | Rotated 45° | Horizontal; reduce count if they overlap |
| Grid lines | Both horizontal and vertical | Horizontal only |
| Grid line colour | `$border` (same weight as card edge) | `$borderMuted` (lighter than card edge) |
| Numbers in chart | System font, left-aligned | `$fontMono`, right-aligned |
| Data labels | Missing on bar ends | Present on the last bar or all bars when they fit |
| Tooltip | Always visible as a floating box | Invisible until hover |
| Empty chart | Blank white space | Placeholder with icon + "No data" message |
| Loading chart | Spinner in the centre | Skeleton shimmer matching chart shape |
| Chart palette | `$primary` for all series | `$chart-1` through `$chart-8`; `$primary` only for the focal series |
| Shadow | `drop_shadow` on every card | No shadow for `analytics-dashboard`; hairline border instead |

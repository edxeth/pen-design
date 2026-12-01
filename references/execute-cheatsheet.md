# Authoring cheat sheet for `execute`

This is a working summary of the traps that cost round-trips, plus the design-specific patterns this skill relies on. It is not a copy of the schema or the API. Those come from the connected server:

- `read_skill({ path: "pen-schema.md" })`: every node type and property.
- `read_skill({ path: "execute.md" })`: every function available inside `execute`.

If a property is not in that schema, it does not exist. Find another way to get the visual effect. Do not think in CSS: there is no margin, no percentage size, no `alignItems: "stretch"` or `"baseline"`, and no cascading styles.

## What `execute` code looks like

Each line is plain JavaScript calling the editing functions. Ids come back as strings and can be kept in variables. `pageId` is the id of the page you work on, read from `get_app_state` (desktop 2.0.0 and later; a new document's first page is `"page"`). Pages, and the older form of `FindEmptySpace`, are in [`runtime-tools.md`](runtime-tools.md#pages).

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
screenId=Insert(pos.parentId, { type: "frame", name: "SignIn_Desktop", x: pos.x, y: pos.y, width: 1440, height: 900, layout: "vertical", justifyContent: "center", alignItems: "center", fill: "$surface", clip: true, placeholder: true })
cardId=Insert(screenId, { type: "frame", name: "SignInCard", layout: "vertical", gap: 16, padding: 24, width: 360, cornerRadius: 12, fill: "$surface-muted", stroke: "$border", strokeWidth: 1 })
Insert(cardId, { type: "text", name: "Title", content: "Sign in", fontSize: 24, fontWeight: "700", fill: "$text-primary" })
Update(screenId, { placeholder: false })
TakeScreenshot([cardId])
```

- Targets (`parent`, `path`) are id strings or `instanceId/childId` paths. Never pass a node object; use its `.id`.
- Use loops, arrays, and helper objects for repeated structure (nav items, table rows, digits). Spread style objects that include `type`.
- Bindings are valid inside one call only. In every follow-up call, rebind the ids you need from the previous response (`cardId="<returned id>"`) or re-find the node with a `Get` visitor on a unique name. Do not assume globals survive between calls.
- Fix a failed call with `editId` + `edits`; see [`runtime-tools.md`](runtime-tools.md).

## Property differences that break copied designs

Older Pen documentation, older versions of this skill, and many pasted snippets use a different property vocabulary. The current schema is below. When you adapt any example from memory or from the web, translate it first.

| Concern | Current schema | Not valid |
|---------|----------------|-----------|
| Text content | `content` | `text`, `value` |
| Text color | `fill` on the text node (text has no default fill and is invisible without one, emoji too) | `color`, `textColor` |
| Text sizing | `textGrowth`: `auto` (single line, size from content), `fixed-width` (needs `width`, wraps), `fixed-width-height` (needs both). Without `textGrowth`, `width`/`height` are ignored | guessing text dimensions |
| Fills | A color string (`"#RRGGBB"`, `"$variable"`) or a fill object (`type`: `color`, `gradient`, `image`, `shader`, `mesh_gradient`); several fills as an array | `solid_color`, `fills` (plural) |
| Fill opacity | Hex alpha channel (`#RRGGBBAA`) | an `opacity` on a color fill |
| Stroke | `stroke` (a fill value), `strokeWidth` (number, or `{ top, right, bottom, left }`), `strokeAlignment` (`inner`/`center`/`outer`), `strokeLinecap`, `strokeLinejoin`, `strokeDash` (alternating dash and gap lengths, `[6, 4]`; frames and rectangles fit them to each side) | `stroke: { thickness, fill }`, `side`, `strokeDasharray`, `dashed: true` |
| Effects | `effect`: `{ type: "shadow", shadowType: "inner"/"outer", offset: { x, y }, blur, color }`, `{ type: "blur", radius }`, `{ type: "background_blur", radius }`; single or array. `effect: []` removes effects | `drop_shadow`, `spread` |
| Icons | `type: "icon"` with `library` (`lucide`, `feather`, `Material Symbols Outlined`/`Rounded`/`Sharp`, `phosphor`), `icon` (name), optional `weight` (100 to 700, libraries that support it), `width`, `height`, `fill` | `icon_font`, `iconFontName`, `iconFontFamily`, `iconName`, `fontSize` on icons |
| Images | A fill of `type: "image"` on a frame or rectangle. There is no image node type. Create the frame, then call `Generate` | an `image` node |
| `Generate` | Type first: `Generate("ai", nodeId, prompt)`, `Generate("stock", nodeId, query)`, `Generate("svg", nodeId, prompt)`; transforms of an existing image: `Generate("vectorize-image", nodeId, imageUrl)`, and `remove-background`/`replace-background`, which return an asset url and write no node. Every type runs in the background: the call returns at once and the result lands later, so start `ai` and `stock` as soon as the node exists and keep building. Never redraw or regenerate a result that has not landed yet; check it with a cheap read in a later call. Read `generate.md` first. Fails when unavailable: from desktop 2.0.0 `get_app_state` then lists `Generate` under `Capabilities` (it needs a signed-in user, and some apps turn it off); earlier builds show the sign-in under `Account`; a `pencil://deferred-generation/...` url means the image limit was hit, so do not retry | the older target-first argument order, and the older stock-photo mode name |
| Padding | one number, `[vertical, horizontal]`, or `[top, right, bottom, left]` (numbers or variables). `padding` exists only on frames | `paddingTop` and other single sides, `{ top, left }` objects, padding on text |
| Layout | `layout`: `none`, `vertical`, `horizontal`. `justifyContent`: `start`, `center`, `end`, `space_between`, `space_around`. `alignItems`: `start`, `center`, `end`. Frames default to `horizontal` and `fit_content`. `gap` is the main-axis gap | `flex`, `row`, `column`, `grid`, `flex_end`, `stretch`, `wrap` |
| Sizing | number, `"$variable"`, `"fit_content"`, `"fill_container"`, with fallback `"fill_container(320)"` | `"100%"`, `{ sizing: ... }`, `calc(...)`, `vh` |
| Position | `x`/`y` relative to parent top-left; ignored inside a layout parent unless `layoutPosition: "absolute"` | |
| Corner radius | one value or `[tl, tr, br, bl]` | per-corner `cornerRadiusTopLeft` and similar |
| Slots | `slot: [recommendedComponentIds]` on a frame inside a reusable component | children inside the slot in the origin |
| Pages | From schema 2.26 (desktop 2.0.0) `document` holds only `page` nodes (`name` and `children`); every other node sits on a page | a frame inserted into `document` (an error); `x`, `y`, `fill`, or `context` on a page (ignored with a warning) |
| Components | `reusable: true` on a frame, group, shape, path, text, icon, script, or `ref` (schema 2.25; earlier schemas declared it on every node type) | |
| Component instances | `type: "ref"`, `ref: <id>`, `descendants: { "<childId or unique name>": { ...overrides } }`. An entry with `type` replaces that subtree. Prefer the id returned by `Insert` | setting `id` yourself |
| Variants (sizes, states, tones) | A `variants` node whose `reusable` declares the axes, holding components whose `reusable` is an axis-to-value object; instances pick one with `variant` on the `ref` and switch with `Update(id, { variant })`. See [Variants](#variants) | sibling components picked by hand, a `variant` prop faked with booleans |
| Copying with edits | Override nested nodes through `descendants` in the same `Copy` call. Copied nodes get new ids, so later `Update` calls with old ids fail | `Update` on descendants of a fresh copy |
| Deleting inside an instance | Not possible. Set `enabled: false` on the descendant | `Delete` on instance children |
| Metadata and notes | `context` (free text for the next reader), `metadata: { type: string, ... }`; `note` nodes for annotations, with `content` and `color` only (schema 2.22 onward) | `prompt` and `context` node types, text styling on `note` |
| Variables | Names without `$`; references with `$`. Define with `SetVariables`; types `color`, `number`, `string`, `boolean`; themed values are `[{ value, theme: { axis: "value" } }]` | bare values without `{ type, value }` |
| Imports | `imports` exists in the document schema, but `execute` documents no function for it. Attach libraries in the app (Libraries tab) | writing document JSON by hand |

## Variants

A component with sizes, states, or tones is one `variants` node (schema 2.25; desktop 1.2.24 and later, CLI 0.3.17 and later). Its `reusable` lists each axis's values, first value first as the default. Each variant inside it is a component whose `reusable` maps axes to values; an axis it leaves out matches every value. An instance resolves to the first variant in document order that matches, so put specific variants before catch-alls. Insert the `variants` node and its first variant in the same call: a `variants` node without variants fails the call.

```js
buttonId=Insert(componentsId, { type: "variants", name: "Button", context: "Primary action. Sizes md and lg; disabled keeps focus and explains why nearby.", layout: "horizontal", gap: 24, padding: 24, reusable: { size: ["md", "lg"], state: ["default", "disabled"] } })
mdOffId=Insert(buttonId, { type: "frame", name: "Button_MdDisabled", reusable: { size: "md", state: "disabled" }, padding: [8, 16], cornerRadius: 8, fill: "$accent-disabled" })
Insert(mdOffId, { type: "text", name: "Label", content: "Continue", fontSize: 14, fill: "$text-on-accent" })
mdId=Insert(buttonId, { type: "frame", name: "Button_Md", reusable: { size: "md" }, padding: [8, 16], cornerRadius: 8, fill: "$accent" })
Insert(mdId, { type: "text", name: "Label", content: "Continue", fontSize: 14, fill: "$text-on-accent" })
lgId=Insert(buttonId, { type: "frame", name: "Button_Lg", reusable: { size: "lg" }, padding: [12, 24], cornerRadius: 8, fill: "$accent" })
Insert(lgId, { type: "text", name: "Label", content: "Continue", fontSize: 16, fill: "$text-on-accent" })
TakeScreenshot([buttonId])
```

```js
submitId=Insert(formId, { type: "ref", ref: buttonId, name: "SubmitButton", variant: { size: "lg" }, descendants: { Label: { content: "Create account" } } })
Update(submitId, { variant: { size: "md", state: "disabled" } })
```

- Give the same part the same `name` in every variant (`Label` above): overrides carry over to it when the variant changes.
- `variant` replaces the previous one, so list every axis that should not fall back to its first value. A nested instance switches through `descendants`: `Update(cardId, { descendants: { cta: { variant: { size: "lg" } } } })`.
- `Get` on an instance shows the `ref` and its `variant`; add `resolveInstances: true` to read the resolved subtree.
- Copying a variant into its own `variants` node adds a variant. Never delete the last variant; delete the whole `variants` node.
- The rest (refs to a variant, wrapped instances, moves) is in `execute.md`.

## Layout rules that cause silent bugs

- `fill_container` needs a layout parent. `fit_content` needs the node to have a layout.
- A `fit_content` frame is as big as its children, but hidden, absolute, and `fill_container` children do not count. A `fill_container` child gets what its siblings leave on the main axis, which in a `fit_content` frame is nothing. When no child counts, the frame keeps the size in `fit_content(N)`, or collapses to zero without one. Give at least one child a fixed size or `fit_content`.
- A table row needs a pixel `height`: its cells use `fill_container`, so a `fit_content` row collapses.
- To pin a footer to the bottom of a fixed-height frame, wrap everything above it in one frame with `height: "fill_container"`, not `justifyContent: "space_between"`.
- `x`/`y` are ignored for children of a layout parent. Only set them when the parent has `layout: "none"` or the child has `layoutPosition: "absolute"`.
- `gap` and `alignItems` do nothing on `layout: "none"`.
- To offset one child inside a layout, wrap it in a frame with padding.
- Flex layout is single-axis with no wrapping. Build grids from row frames.
- Every node is independent: nothing cascades from parent to child, except `theme`, which applies to the whole subtree. Set `fill` on every text node.
- Text has no line limit and no ellipsis. Shorten long text instead of clipping it.
- Do not create frames to fake spacing. Use `gap` and `padding`.
- Exclude default property values unless you override a non-default value inside an instance.
- All content must be visible on the canvas. There is no scrolling, so size containers to fit.

## Page hygiene

- Only screens, reusable components, major containers, and `browser` nodes belong directly on a page (directly under `document` on builds before 2.0.0). A `browser` node may also sit in a top-level frame, never in a nested one. Never put text, icons, buttons, or decorative shapes there unless the user asks.
- Put new components where the document keeps its components, such as a components page, or above the screens on the page you work on. Screens grow to the right and down.
- Create each screen as a top-level frame with `clip: true` and `placeholder: true` while you work; the canvas shows a "Generating" label on it. Set `placeholder: false` once that frame is done and its checks show no problems.
- Name a frame and its text differently (`MorningSection`, `MorningLabel`): names are not unique, so a visitor that finds a node by name should check `type` too.
- To fix a design, update the existing nodes. Do not delete the design and rebuild it.

## Chunking and screenshots (this skill's cadence)

The user watches the canvas. Build in visually meaningful chunks and look at each one.

- **One chunk is one visible unit:** a skeleton, a section, one component, one targeted fix. Hand-write roughly ten or fewer nodes per chunk; use a loop for repeated children inside the same unit.
- **End the chunk with `TakeScreenshot` of the smallest node that contains it,** in the same `execute` call. That is one round-trip per chunk. Screenshots are expensive, so never screenshot a whole page when a section will do.
- **Narrate after each screenshot** in one or two specific sentences, then continue or adjust.
- **Skip the screenshot** for edits that change no pixels: renames, `context` backfills, metadata updates. Batch those in one call.
- **Structural numbers instead of a second screenshot:** `Get(id, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""))`. `c.problems` reports `partially clipped` or `fully clipped` children. A visitor does not go inside instances unless you pass `{ resolveInstances: true }`; pass it when you check `problems` in a design built from components.
- **Three iterations on one issue without convergence:** stop and ask the user.

## Sparkline and mini-chart anatomy

A sparkline is not a bar chart. Its bars are 3 to 4 px wide with explicit heights. `fill_container` bars become 40 to 60 px slabs that read as a loading skeleton.

```js
sparkId=Insert(kpiCardId, { type: "frame", name: "Sparkline", context: "Last 12 days. Bar height encodes relative volume.", layout: "horizontal", alignItems: "end", gap: 2, width: 60, height: 32 })
for (const h of [8, 12, 10, 20, 16, 24, 18, 28, 22, 32]) Insert(sparkId, { type: "frame", name: "Bar", width: 3, height: h, cornerRadius: 1, fill: "$accent" })
```

Vary the heights to show a trend. Equal heights read as a progress bar. Position bars with layout, never with absolute elements over the chart. Prefer bar and donut charts, which the layout system can build. Line charts are hard to build because layout cannot place individual points. A donut uses a `fill` with `innerRadius` on an ellipse; with several segments, one ellipse per segment ([`chart-anatomy.md`](chart-anatomy.md)). From desktop 2.0.0 the runtime's chart rules are in `read_skill({ path: "guide/charts.md" })`.

## KPI card with a hairline border

```js
cardId=Insert(rowId, { type: "frame", name: "KPICard_TotalCalls", context: "Total API calls for the selected period. Click opens the Requests view.", layout: "vertical", gap: 8, padding: [16, 16, 12, 16], width: "fill_container", fill: "$surface", stroke: "$border", strokeWidth: 1, cornerRadius: 8 })
Insert(cardId, { type: "text", name: "MetricLabel", content: "Total API calls", fontSize: 13, fill: "$text-muted" })
valueRowId=Insert(cardId, { type: "frame", name: "ValueRow", layout: "horizontal", alignItems: "center", justifyContent: "space_between", width: "fill_container" })
Insert(valueRowId, { type: "text", name: "MetricValue", content: "24.7M", fontSize: 28, fontWeight: "600", fill: "$text-primary" })
Insert(valueRowId, { type: "text", name: "DeltaBadge", content: "+18%", fontSize: 12, fill: "$success" })
```

On data-dense product surfaces the hairline border is the elevation signal. Do not add a shadow unless the direction calls for it.

## Verifying a slice

Use numbers when a screenshot shows something off that you cannot measure (*"the gap between sections looks wrong"*). They debug; the screenshot loop stays the verification path.

1. **Locate.** Print the subtree with names and resolved bounds: `Get(cardId, (n, c) => Print(c.depth, n.id, n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height, c.problems || ""))`.
2. **Fix** in one call, for example `Update(buttonId, { fill: "$brand-green" })` and `Update(linkRowId, { padding: [8, 0, 0, 0] })`. There is no `paddingTop`; use the padding array and read the current padding first when other sides must stay.
3. **Verify structure.** Run the same visitor and confirm only the intended bounds changed.
4. **Verify properties.** `Print(Get(buttonId, { depth: 0 }))` and confirm `fill` is still `$brand-green`, not a raw hex. `Get(id, { depth: 2 })` shows more when a number looks wrong.
5. **Sign off.** `TakeScreenshot([cardId])`, scoped to the changed subtree, once.

If a call fails, read the message verbatim and patch with `editId` + `edits`. If the message names a property, check it against `pen-schema.md` from the connected server before guessing.

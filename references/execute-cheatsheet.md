# Authoring cheat sheet for `execute`

The traps that cost round-trips, and the translation of older vocabulary. The schema and the API come from the connected server (`pen-schema.md`, `execute.md`) and are not repeated here; neither are the layout and text rules of Pen's `SKILL.md`. Rebind ids at the top of every follow-up call ([`SKILL.md`](../SKILL.md#writing-execute-code)).

## Translating older snippets

Older Pen documentation, older versions of this skill, and many pasted snippets use vocabulary the current schema rejects. When you adapt an example from memory or from the web, translate it first:

| Older form | Current form |
|------------|--------------|
| `text` or `value` for text content | `content` |
| `color` or `textColor` on text | `fill` (text has no default fill and is invisible without one) |
| `solid_color` fills, `fills` (plural) | a colour string or a fill object in `fill`; several fills as an array |
| `opacity` on a colour fill | the hex alpha channel (`#RRGGBBAA`) |
| `stroke: { thickness, fill }`, `side`, `strokeDasharray`, `dashed: true` | `stroke` (a fill value), `strokeWidth` (a number or `{ top, right, bottom, left }`), `strokeDash` (`[6, 4]`) |
| `drop_shadow`, `spread` | `effect: { type: "shadow", shadowType, offset, blur, color }`; there is no spread, and `effect: []` removes effects |
| `icon_font`, `iconFontName`, `iconFontFamily`, `iconName`, `fontSize` on icons | `type: "icon"` with `library`, `icon`, `width`, `height` |
| an `image` node | an image fill on a frame or rectangle, written by `Generate` |
| the target-first `Generate` argument order, the older stock-photo mode name | type first, as `generate.md` shows |
| `Generate("stock", ...)` as the first choice for a photo | `"ai"` first; `"stock"` only as its fallback, under the conditions in `generate.md` (a second, revised `"ai"` attempt failed too; a deferred generation has not failed; a research board about real, named places or things may start with stock) |
| a hand-written glass shader for liquid glass | `effect: { type: "glass", refraction, depth, blur, tint }` on a node without an opaque fill (schema 2.28; accepted on a scratch document in desktop 2.0.3); the docs of CLI 0.3.24 and later give it too (not run headless), and CLI 0.3.23 rejects the type |
| `/** @schema 2.11 */` on a script node | the `version` that `pen-schema.md` of the connected server gives; an older one runs the output through the old format |
| `guide/design-system.md` | `guide/components.md` § Slots and § Component kits: desktop 2.0.6 no longer ships the older guide |
| `scripts-and-shaders.md`; shader and script files written with your own file tools | `execute.md` § Scripts and shaders and `goodies.md`; `ReadAsset`, `WriteAsset`, and `EditAsset` inside `execute` |
| `paddingTop` and other single sides, `{ top, left }` objects, padding on text | `padding` on a frame: one value, `[vertical, horizontal]`, or `[top, right, bottom, left]` |
| `flex`, `row`, `column`, `grid`, `flex_end`, `stretch`, `wrap` | `layout`, `justifyContent`, `alignItems` with the schema's values; single axis, no wrapping |
| `"100%"`, `{ sizing: ... }`, `calc(...)`, `vh` | a number, `"fit_content"`, `"fill_container"`, with a fallback such as `"fill_container(320)"` |
| `width: "$token"`, `height: "$token"`; a `$name` in text `content` | the number itself, or a sizing behaviour: desktop 2.0.3 rejects a variable there (`/width expected either number or sizing behavior`). `content` is plain text: a node with `"$label"` kept its bounds when the variable changed and reads back as `"$label"`. Padding, gap, radius, font size, and fills still bind variables |
| `cornerRadiusTopLeft` and other per-corner names | `cornerRadius: [tl, tr, br, bl]` |
| `prompt` and `context` node types, text styling on a `note` | a `note` with `content` and `color` only; `context` is a string property on every node |
| sibling components picked by hand, a `variant` faked with booleans | a `variants` node, and `variant` on the `ref` ([Variants](#variants)) |
| a frame inserted into `document`; `x`, `y`, `fill`, or `context` on a page | a frame inserted into a page; a page has only `name` and `children` |
| `Update("document", { themes })` to declare axes | themed values in `SetVariables` register the axes |
| `imports` written by hand | the user attaches the library in the app (Libraries tab) |
| `Update` on descendants of a fresh copy, `Delete` on instance children | `descendants` in the same `Copy` call; `enabled: false` on the descendant |

## Variants

Sizes, states, and tones of one component are one `variants` node (`execute.md` § Insert has the rules). This skill adds: put specific variants before catch-alls, because an instance resolves to the first match in document order; give the same part the same `name` in every variant so overrides carry over; and give the node and each variant a `context`.

```js
buttonId=Insert(componentsId, { type: "variants", name: "Button", context: "Primary action. Sizes md and lg; disabled keeps focus and explains why nearby.", layout: "horizontal", gap: 24, padding: 24, reusable: { size: ["md", "lg"], state: ["default", "disabled"] } })
mdOffId=Insert(buttonId, { type: "frame", name: "Button_MdDisabled", reusable: { size: "md", state: "disabled" }, padding: [14, 16], cornerRadius: 8, fill: "$accent-disabled" })
Insert(mdOffId, { type: "text", name: "Label", content: "Continue", fontSize: 14, fill: "$text-on-accent" })
mdId=Insert(buttonId, { type: "frame", name: "Button_Md", reusable: { size: "md" }, padding: [14, 16], cornerRadius: 8, fill: "$accent" })
Insert(mdId, { type: "text", name: "Label", content: "Continue", fontSize: 14, fill: "$text-on-accent" })
lgId=Insert(buttonId, { type: "frame", name: "Button_Lg", reusable: { size: "lg" }, padding: [14, 24], cornerRadius: 8, fill: "$accent" })
Insert(lgId, { type: "text", name: "Label", content: "Continue", fontSize: 16, fill: "$text-on-accent" })
TakeScreenshot([buttonId], "detail")
```

## Layout traps beyond Pen's rules

- `gap` and `alignItems` do nothing on `layout: "none"`.
- Do not create frames to fake spacing. Use `gap` and `padding`.
- A table row needs a pixel `height`: its cells use `fill_container`, so a `fit_content` row collapses (`guide/table.md`).

## Verifying a slice

Use numbers when a screenshot shows something off that you cannot measure (*"the gap between sections looks wrong"*). They debug; the screenshot loop stays the verification path.

1. **Locate.** Print the subtree with names and resolved bounds: `Get(cardId, (n, c) => Print(c.depth, n.id, n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height, c.problems || ""))`. Add `{ resolveInstances: true }` when the subtree holds instances.
2. **Fix** in one call, for example `Update(buttonId, { fill: "$brand-green" })` and `Update(linkRowId, { padding: [8, 0, 0, 0] })`. Read the current padding first when other sides must stay.
3. **Verify structure.** Run the same visitor and confirm only the intended bounds changed.
4. **Verify properties.** `Print(Get(buttonId, { depth: 0 }))` and confirm `fill` is still `$brand-green`, not a raw hex.
5. **Sign off.** `TakeScreenshot([cardId], "detail")`, scoped to the changed subtree, once.

When a property error names a property, check it against `pen-schema.md` from the connected server before guessing.

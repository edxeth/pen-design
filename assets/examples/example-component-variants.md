# Example: build a complete Button component family with all variants and states

A worked walkthrough of authoring a reusable component family in `.lib.pen`. The user has opened (or created) the library file in the pen.dev desktop app so it is the active document, and the runtime entry protocol has run (tool list, `get_app_state`, `read_skill` for the schema and `execute`). Code blocks are `execute` snippets, and each call also carries the library's `uri`. The user says:

> *"Build the Button component for our design system. Cover the variants we need (primary, secondary, destructive, ghost, icon-only) and all the states."*

This example exercises the explicit-variants pattern as a `variants` node, the `state` theme axis, slot anatomy for label and icons, and the loading-state choreography that won't shift layout. Cross-references: [`references/composition-patterns.md`](../../references/composition-patterns.md) for the explicit-variants rule and `.lib.pen` extraction rules; [`references/states.md`](../../references/states.md) for the state matrix and the two authoring conventions; `design-system/components.md` (in your project) for the project's component conventions.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: read context

Before touching the canvas, read the project's design system. The Button has to honour what's already there.

- The project's `design-system/visual-style.md` for the button shape language (rounded radius, no inner shadow, etc.).
- `design-system/tokens.md` for palette tokens (`$accent`, `$surface`, `$textPrimary`, `$danger`, `$focusRing`, `$surfaceMuted`) and type tokens (`$textBase`, `$fontMedium`).
- `design-system/components.md` for the project's component conventions, including whether the project draws states as a `state` axis on a `variants` node or as a `state` theme axis.
- the project's `design-system/accessibility.md` for the focus ring spec (2px outline, 2px offset, `$focusRing` colour).

Then load the references that govern this kind of work:

- `references/composition-patterns.md` for explicit variants over boolean prop sprawl, status workflow, and slot design.
- `references/states.md` for the state matrix, two authoring conventions, plus loading and focus-with-error edge cases.
- `references/iconography.md` for the rule that icon-only buttons need both `aria-label` and a tooltip.

## Step 2: decide the composition pattern

Per `references/composition-patterns.md` § Explicit variants: a single component whose boolean props toggle its look grows into a matrix nobody can combine safely. Build `Button_Primary`, `Button_Secondary`, `Button_Destructive`, `Button_Ghost`, and `Button_IconOnly` as five named variants of one `variants` node with a `tone` axis (the runtime's structure for sizes, states, and tones; `references/execute-cheatsheet.md` § Variants). Consumers `ref` the `Button` node and pick `variant: { tone: "ghost" }`, and can switch it later with `Update`. States stay on the `state` theme axis from step 5, because they change token values, not the shape; a project whose states change the shape adds a `state` axis to the `variants` node instead.

## Step 3: decide where it lives

Per `references/composition-patterns.md` § When to extract to `.lib.pen`: extract when the component hits 2+ uses, the composition's non-trivial, and cross-document reuse is expected. Buttons hit all three on day one. They live in `design-system.lib.pen`.

## Step 4: component status

Per `references/composition-patterns.md` § Component status workflow: ship the initial commit as `status: ready` (functional, may evolve). It'll move to `stable` after one release cycle without breaking changes.

## Step 5: declare the state tokens

Themed values live on **variables**, not on node properties. A node's `fill` array means layered fills; it cannot hold per-state values. So the `state` axis is expressed as themed variables that the variant frames reference. Read what exists first, then pass only the missing names (`SetVariables` overwrites any key you pass):

```js
Print(GetVariables())
```

```js
SetVariables({
  "btn-primary-fill": { type: "color", value: [
    { value: "$accent",      theme: { state: "default"  } },
    { value: "$accentHover", theme: { state: "hover"    } },
    { value: "$accent",      theme: { state: "focus"    } },
    { value: "$accentDark",  theme: { state: "pressed"  } },
    { value: "$accent",      theme: { state: "disabled" } },
    { value: "$accent",      theme: { state: "loading"  } }
  ] },
  "btn-ghost-fill": { type: "color", value: [
    { value: "#00000000",     theme: { state: "default"  } },
    { value: "$surfaceMuted", theme: { state: "hover"    } },
    { value: "#00000000",     theme: { state: "focus"    } },
    { value: "$surfaceSubtle", theme: { state: "pressed" } },
    { value: "#00000000",     theme: { state: "disabled" } },
    { value: "#00000000",     theme: { state: "loading"  } }
  ] },
  "btn-opacity": { type: "number", value: [
    { value: 100, theme: { state: "default" } },
    { value: 100, theme: { state: "hover" } },
    { value: 100, theme: { state: "focus" } },
    { value: 100, theme: { state: "pressed" } },
    { value: 50,  theme: { state: "disabled" } },
    { value: 100, theme: { state: "loading" } }
  ] },
  "btn-ring-color": { type: "color", value: [
    { value: "#00000000",  theme: { state: "default" } },
    { value: "#00000000",  theme: { state: "hover" } },
    { value: "$focusRing", theme: { state: "focus" } },
    { value: "#00000000",  theme: { state: "pressed" } },
    { value: "#00000000",  theme: { state: "disabled" } },
    { value: "#00000000",  theme: { state: "loading" } }
  ] },
  "btn-ring-width": { type: "number", value: [
    { value: 0, theme: { state: "default" } },
    { value: 0, theme: { state: "hover" } },
    { value: 2, theme: { state: "focus" } },
    { value: 0, theme: { state: "pressed" } },
    { value: 0, theme: { state: "disabled" } },
    { value: 0, theme: { state: "loading" } }
  ] },
  "btn-label-on": { type: "boolean", value: [
    { value: true,  theme: { state: "default" } },
    { value: true,  theme: { state: "hover" } },
    { value: true,  theme: { state: "focus" } },
    { value: true,  theme: { state: "pressed" } },
    { value: true,  theme: { state: "disabled" } },
    { value: false, theme: { state: "loading" } }
  ] },
  "btn-loading-on": { type: "boolean", value: [
    { value: false, theme: { state: "default" } },
    { value: false, theme: { state: "hover" } },
    { value: false, theme: { state: "focus" } },
    { value: false, theme: { state: "pressed" } },
    { value: false, theme: { state: "disabled" } },
    { value: true,  theme: { state: "loading" } }
  ] }
})
```

The first themed value registers the `state` axis automatically; nothing is written to the document root. A number variable bound to `opacity` is read as a percentage, so `btn-opacity` uses `100` and `50`: a value of `1` would render the button at 1% opacity. A literal `opacity` on a node stays a fraction (`0.5`). A color token can reference another token (`"$accent"`), so the state values stay tied to the project's palette. A real project would also give each token its `mode` values; they are omitted here to keep the state logic readable. Declare the full set in one call and keep it at the front of the library.

## Step 6: build the five variants in one `variants` node

The `variants` node declares the `tone` axis and lays the variants out as a group on the canvas. It must hold a variant from the start, so the call that inserts it also inserts the first variant. Two variants are shown in full (Primary and Ghost); the other three follow the same shape.

**`Button_Primary`** is the workhorse variant and comes first, so it is the default. Filled with the state-aware token, label uses `$onAccent` (the token that contrasts against accent fills, defined in `tokens.md`). The ring is an outer stroke bound to the focus-ring tokens.

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 900, height: 400, padding: 80 })
Print(pos)
family=Insert(pos.parentId, { type: "variants", name: "Button", x: pos.x, y: pos.y, layout: "horizontal", gap: "$space-6", padding: "$space-6", placeholder: true, reusable: { tone: ["primary", "secondary", "destructive", "ghost", "icon-only"] }, context: "Button component. Tones: primary, secondary, destructive, ghost, icon-only. status: ready. Each tone ships all states (default, hover, focus, pressed, disabled, loading) through the state theme axis. Uses $accent, $surface, $textPrimary, $danger tokens. Focus ring 2px, $focusRing colour." })
btnPrimary=Insert(family, { type: "frame", name: "Button_Primary", reusable: { tone: "primary" }, layout: "horizontal", alignItems: "center", justifyContent: "center", gap: "$space-2", padding: ["$space-3", "$space-5"], cornerRadius: "$radiusMd", fill: "$btn-primary-fill", opacity: "$btn-opacity", stroke: "$btn-ring-color", strokeWidth: "$btn-ring-width", strokeAlignment: "outer", context: "Primary action button. status: ready. One per view. aria-label inherited from the label text.", metadata: { type: "interactive", testId: "button-primary", aria: { role: "button" } } })
iconLeading=Insert(btnPrimary, { type: "frame", name: "Slot_IconLeading", slot: [], context: "Optional leading icon. Fill by passing an icon node through descendants. Leave empty when unused." })
label=Insert(btnPrimary, { type: "text", name: "Label", content: "Button", enabled: "$btn-label-on", fontSize: "$textBase", fontWeight: "$fontMedium", fill: "$onAccent", context: "Required label. Override with descendants.Label.content." })
iconTrailing=Insert(btnPrimary, { type: "frame", name: "Slot_IconTrailing", slot: [], context: "Optional trailing icon. Fill by passing an icon node through descendants. Leave empty when unused." })
TakeScreenshot([btnPrimary], "detail")
```

Narrate what landed (padding, label contrast on the accent fill) before building the next variant.

**`Button_Ghost`** uses a transparent resting fill, label in `$textPrimary`, hover surface in `$surfaceMuted`.

```js
family="ID_OF_FAMILY"
btnGhost=Insert(family, { type: "frame", name: "Button_Ghost", reusable: { tone: "ghost" }, layout: "horizontal", alignItems: "center", justifyContent: "center", gap: "$space-2", padding: ["$space-3", "$space-5"], cornerRadius: "$radiusMd", fill: "$btn-ghost-fill", opacity: "$btn-opacity", stroke: "$btn-ring-color", strokeWidth: "$btn-ring-width", strokeAlignment: "outer", context: "Tertiary action button. status: ready. Use for low-emphasis actions inside dense UI. Same slots as Button_Primary.", metadata: { type: "interactive", testId: "button-ghost", aria: { role: "button" } } })
ghostLabel=Insert(btnGhost, { type: "text", name: "Label", content: "Button", enabled: "$btn-label-on", fontSize: "$textBase", fontWeight: "$fontMedium", fill: "$textPrimary" })
TakeScreenshot([btnGhost], "detail")
```

`Button_Secondary` (outline `$border`, transparent fill, label `$textPrimary`), `Button_Destructive` (fill `$danger`, label `$onDanger`), and `Button_IconOnly` (square aspect, single icon slot, no label) follow the same shape, each with its `tone` value in `reusable`. Each gets its own state-aware fill token, the same padding ramp, a `context` string naming its role and status, and `metadata` with `type: "interactive"` and a default `testId` that each instance overrides with its own.

## Step 7: focus ring across all variants

Per `references/states.md` and the project's `design-system/accessibility.md`, focus is the one state you can't skip. The ring is already wired in step 6: every variant binds `stroke` to `$btn-ring-color` and `strokeWidth` to `$btn-ring-width`, so the stroke is transparent and zero-width by default and becomes a 2px `$focusRing` outer stroke on `focus`. Because the tokens are shared, the ring is identical across variants and consumers learn it once. The schema has no stroke offset; `strokeAlignment: "outer"` keeps the ring outside the fill. If the spec demands a visible 2px gap, add an outer wrapper frame with 2px padding instead of inventing an offset property.

## Step 8: loading-state choreography

Per `references/forms.md` § Submit-state choreography and `references/states.md` § Component states matrix: the loading state replaces the label with a spinner-plus-label lockup. Width has to stay constant so the surrounding layout doesn't jump.

The cleanest way is a loading group inside each variant, switched on only in the `loading` state through the boolean tokens declared in step 5 (the original label row switches off through `$btn-label-on`, so the two never stack):

```js
btnPrimary="ID_OF_BTN_PRIMARY"
loadingGroup=Insert(btnPrimary, { type: "frame", name: "Slot_Loading", layout: "horizontal", gap: "$space-2", alignItems: "center", enabled: "$btn-loading-on" })
spinner=Insert(loadingGroup, { type: "icon", name: "Spinner", library: "lucide", icon: "loader-circle", width: 16, height: 16, fill: "$onAccent" })
loadingLabel=Insert(loadingGroup, { type: "text", name: "LoadingLabel", content: "Saving...", fontSize: "$textBase", fontWeight: "$fontMedium", fill: "$onAccent" })
TakeScreenshot([btnPrimary], "detail")
```

The schema has no animation property, so the spin is a handoff note: record it in the spinner's `context` (`"Rotates continuously, 800ms linear."`). A button that hugs its content grows when `Saving...` is longer than its label, so give the variant a fixed `width`, the default variant's width read with a `Get` visitor's `c.bounds`, before the loading group switches on.

## Step 9: icon-only button accessibility

Per `references/iconography.md` § Icon-only versus paired with text: an icon-only button needs both an `aria-label` (for screen readers) and a tooltip (for sighted users who hover). Both, every time.

```js
family="ID_OF_FAMILY"
btnIconOnly=Insert(family, { type: "frame", name: "Button_IconOnly", reusable: { tone: "icon-only" }, layout: "horizontal", width: 44, height: 44, cornerRadius: "$radiusMd", alignItems: "center", justifyContent: "center", fill: "$btn-ghost-fill", opacity: "$btn-opacity", stroke: "$btn-ring-color", strokeWidth: "$btn-ring-width", strokeAlignment: "outer", context: "Icon-only button. status: ready. Square 44x44. aria-label is the action verb (e.g. 'Edit', 'Delete', 'Send'). Tooltip uses the same label on hover. Never ship without both.", metadata: { type: "interactive", testId: "button-icon-only", aria: { role: "button", label: "Override per instance with the action verb" } } })
iconSlot=Insert(btnIconOnly, { type: "frame", name: "Slot_Icon", slot: [], context: "Required icon. Pass an icon node from the project's icon library." })
TakeScreenshot([family], "detail")
```

The variant's `context` documents the `aria-label` shape so the engineer reading the design knows what to wire up.

## Step 10: slot summary

For Primary, Secondary, Destructive, and Ghost:

- `Label`: required text, content overridable through `descendants`.
- `Slot_IconLeading`: optional, hidden when empty.
- `Slot_IconTrailing`: optional, hidden when empty.

For IconOnly:

- `Slot_Icon`: required, icon node only.

Per `references/composition-patterns.md` § Slot design: each slot's purpose is documented in its `context` so consumers know what's overridable.

## Step 11: verify

Read the family's geometry, then screenshot it. A tone is picked with `variant` on an instance and a state with `theme`, so build a small review row of refs, one per state, and screenshot that row in both modes:

```js
family="ID_OF_FAMILY"
pos=FindEmptySpace(family, { width: 1200, height: 400, direction: "bottom", padding: 80 })
Get(family, (n, c) => Print(c.depth, n.name, c.bounds.width, c.bounds.height, c.problems || ""), { depth: 3 })
review=Insert(pos.parentId, { type: "frame", name: "ButtonStates_Review", x: pos.x, y: pos.y, layout: "horizontal", gap: "$space-4", padding: "$space-6", fill: "$surface", placeholder: true, context: "Review row: Button_Primary in each state. For verification, not for consumers." })
for (const st of ["default", "hover", "focus", "pressed", "disabled", "loading"]) Insert(review, { type: "ref", ref: family, variant: { tone: "primary" }, name: "Primary_" + st, theme: { state: st }, metadata: { type: "interactive", testId: "review-button-primary-" + st } })
for (const tone of ["secondary", "destructive", "ghost", "icon-only"]) Insert(review, { type: "ref", ref: family, variant: { tone }, name: "Default_" + tone, metadata: { type: "interactive", testId: "review-button-" + tone } })
TakeScreenshot([family, review], "detail")
```

The review row holds every state of the primary tone and the default state of the other four, so it covers all five variants. It gets one screenshot per `mode` value; the family itself gets no `theme`, because a `theme` on the component could carry into every instance of it. Switch the row to `dark`:

```js
review="ID_OF_REVIEW"
Update(review, { theme: { mode: "dark" } })
TakeScreenshot([review], "detail")
```

When no problems were printed and both modes look right, restore `light`, the default, screenshot again, and clear both markers, since the family's and the review row's checks are done:

```js
family="ID_OF_FAMILY"
review="ID_OF_REVIEW"
Update(review, { theme: { mode: "light" }, placeholder: false })
Update(family, { placeholder: false })
TakeScreenshot([review], "detail")
```

Per `references/states.md` § Verification, look at the worst-state cases first (focus, disabled, loading). Confirm:

- Five variants render correctly in light and dark modes. The state tokens point at mode-aware tokens (`$accent`, `$surfaceMuted`, `$focusRing`), so the dark screenshot shows real dark values; a state token with a literal value (the transparent `#00000000` fills) is the same in both modes by design.
- Six states visible per variant via the theme axis.
- Focus ring's consistent across variants (2px outer stroke, `$focusRing`).
- Loading state keeps the default variant's fixed width; the label's still readable as `Saving...`.
- IconOnly variant's `context` documents the `aria-label` shape.

## Final report to user

> *"Done. `Button` lives in `design-system.lib.pen` as a `variants` node with a `tone` axis and five variants (`Button_Primary`, `Button_Secondary`, `Button_Destructive`, `Button_Ghost`, `Button_IconOnly`), all `status: ready`; consumers pick one with `variant: { tone: ... }` on the ref. States are bound to a `state` theme axis carried by variables, so consumers activate hover/focus/pressed/disabled/loading via `theme: { state: ... }` on the ref. Focus ring's consistent across all variants (2px outer stroke, `$focusRing`). Loading state replaces the label with a spinner-plus-`Saving...` lockup at preserved width. IconOnly variant's `context` records the required `aria-label`-plus-tooltip pattern. Verified with screenshots in light and dark modes plus the focus, disabled, and loading states for Primary."*

## What this example demonstrates

- **Explicit named variants in a `variants` node** for a component family, picked with `variant` on the ref, instead of boolean props that toggle the look.
- **`state` theme axis carried by variables** (`fill`, `opacity`, stroke, and `enabled` tokens with state-conditional values) that the variants reference.
- **Slot anatomy** for label and optional leading/trailing icons; required icon slot for IconOnly.
- **Loading-state choreography** that preserves width via a sibling slot gated on `theme.state`.
- **Icon-only accessibility documented in `context`** so the engineer wires up `aria-label` and tooltip from the design.
- **Status workflow surfaced in `context`** so consumers know the family's `ready` (safe to use) rather than `draft` or `deprecated`.

See also: [`references/composition-patterns.md`](../../references/composition-patterns.md) for explicit variants and slot design rules; [`references/states.md`](../../references/states.md) for the state matrix and authoring conventions; `design-system/components.md` (in your project) for the project's required state coverage.

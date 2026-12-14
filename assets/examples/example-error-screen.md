# Example: design a 404 + offline pair

A worked walkthrough of the seven-step workflow for the prompt:

> *"Design a 404 page and an offline screen for our web app."*

Assume: the pen.dev desktop app is running, a `.pen` is already open with a populated canvas, and a `design/system.lib.pen` library is attached with `ButtonPrimary` and `LinkText` but no dedicated `ErrorBlock` component yet. Code blocks are `execute` snippets; each call also carries the document's `uri`.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Discover the runtime

List the server's tools, call `get_app_state()`, then load the runtime docs with `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`.

Result: `get_app_state` succeeds. Active document is `./design/screens.pen`. No selection. The canvas already has `LoginPage` and `DashboardPage` as top-level frames.

## Step 2: Understand aesthetic direction

Existing screens (`LoginPage`, `DashboardPage`) already on the canvas. The error pages belong to the same product shell. Load `references/states.md` — it owns the screen-level fault state taxonomy and the empty-state taxonomy, which 404 and offline both need.

Announced direction: *"match the existing product shell — plain `$surface` background, muted grey icon (not danger red), de-emphasised error code, calm copy."*

## Step 3: Load guides + inventory components

Read `read_skill({ path: "guide/web-app.md" })`. The skill's own [`references/states.md`](../../references/states.md) is the playbook for screen-level fault states.

Inventory components:

```js
Get(n => n.reusable && Print(n.id, n.name))
```

Library contains `ButtonPrimary`, `ButtonSecondary`, `LinkText`, `Input`, `Card`. No `ErrorBlock` yet. Build it as a regular frame for now and flag it at the end. Promotion to library is a user-owned decision.

## Step 4: Plan

> *"I'll add two sibling frames at 1440×900: `Page_404` and `Page_Offline`. Both use the same centred lockup: icon, title, description, CTA, and a small de-emphasised error code. I'll add a `$illustration` colour token if it isn't declared. Direction: error icons in muted grey, not danger red — these are navigational dead ends, not emergencies."*

## Step 4.5: Verify the token suite

The plan mentions `$illustration`. Confirm before binding:

```js
Print(GetVariables())
```

Prints the doc's variables. `$textMuted`, `$danger`, `$primary` are present. `$illustration` is **not** declared. Add it:

```js
SetVariables({
  illustration: { type: "color", value: [
    { value: "#A1A1AA", theme: { mode: "light" } },
    { value: "#52525B", theme: { mode: "dark"  } }
  ] }
})
```

Only the missing name is passed, so no existing token is overwritten.

The icon colour is now theme-aware and centrally controllable.

## Step 5: First `execute` call (404 page + shared lockup)

Existing frames occupy part of the canvas. The call that inserts `Page_404` also finds its place: `FindEmptySpace` anchored on `DashboardPage` with `direction: "right"` returns a free spot beside the existing screens and the `parentId` to insert into. Searching in one call and inserting in a later one would leave a gap in which the user can fill that spot.

```js
dashboard="ID_OF_DASHBOARD_PAGE"
pos404=FindEmptySpace(dashboard, { width: 1440, height: 900, padding: 80, direction: "right" })
page404=Insert(pos404.parentId, { type: "frame", name: "Page_404", layout: "vertical", justifyContent: "center", alignItems: "center", x: pos404.x, y: pos404.y, width: 1440, height: 900, padding: "$space-8", fill: "$surface", clip: true, placeholder: true, context: "404: the route matched no page. Shown inside the app shell; the only action returns to the dashboard." })
block=Insert(page404, { type: "frame", name: "ErrorBlock", layout: "vertical", justifyContent: "center", alignItems: "center", gap: "$space-5", padding: "$space-8", width: 480 })
icon=Insert(block, { type: "icon", name: "ErrorIcon", library: "lucide", icon: "circle-alert", width: 64, height: 64, fill: "$illustration" })
title=Insert(block, { type: "text", name: "Title", content: "This page doesn't exist.", textGrowth: "fixed-width", width: "fill_container", fontSize: "$text2xl", fontWeight: "700", textAlign: "center", fill: "$textPrimary" })
desc=Insert(block, { type: "text", name: "Description", content: "The link may be broken, or the page may have moved. Head back to the dashboard.", textGrowth: "fixed-width", width: "fill_container", fontSize: "$textBase", textAlign: "center", fill: "$textMuted" })
cta=Insert(block, { type: "ref", ref: "ButtonPrimary", name: "PrimaryAction", descendants: { label: { content: "Go to dashboard" } }, context: "Navigates to /dashboard.", metadata: { type: "interactive", testId: "error-404-dashboard-button", analytics: { event: "error.404_cta" } } })
code=Insert(block, { type: "text", name: "ErrorCode", content: "404", fontSize: "$textXs", textAlign: "center", fill: "$textMuted" })
```

Seven nodes. `Page_404` keeps `placeholder: true` until its own checks pass.

## Step 6a: Verify structure and screenshot (404)

```js
page404="ID_OF_PAGE404"
Get(page404, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""), { depth: 2 })
TakeScreenshot([page404], "detail")
```

Narrate:

> *"404 page on canvas. Direction match: centred block with muted grey icon, plain `$surface` background — calm, not alarming. Two non-obvious decisions. First: the icon is `$illustration` (muted grey), not `$danger` (red). Error pages in `$danger` look like alerts requiring immediate action. This page is a navigational dead end, not an emergency. `$illustration` says 'contextual' not 'urgent'. The generic default puts the icon in `$primary` or `$danger`; both are wrong. Second: the HTTP code '404' is `$textXs` at the bottom, not a large headline. The code is developer metadata. Users don't know what 404 means; what they need is the copy. Showing '404' prominently makes the error number the headline, not the resolution instruction. Drift signal: no shadow on the block. Good."*

If the description does not wrap inside the block, the text node is missing `textGrowth: "fixed-width"`. Wrapping needs `textGrowth` plus a width; a bare `width` is ignored:

```js
desc="ID_OF_DESC"
Update(desc, { textGrowth: "fixed-width", width: "fill_container" })
```

## Step 5b: Second `execute` call (offline page, copying the ErrorBlock)

The 404 checks in step 6a showed no problems, so this call first clears `Page_404`'s marker; it does not wait for the offline page. The lockup is identical. Use `Copy` and override the copy's descendants in the same call. The copy's descendants get new ids, so overrides must travel inside the `Copy` itself; later `Update` calls with the old ids would fail. Descendant keys can be unique names. The copied button gets its own `metadata`, or it would carry the 404 button's `testId`:

```js
page404="ID_OF_PAGE404"
block="ID_OF_BLOCK"
Update(page404, { placeholder: false })
posOffline=FindEmptySpace(page404, { width: 1440, height: 900, padding: 80, direction: "right" })
pageOffline=Insert(posOffline.parentId, { type: "frame", name: "Page_Offline", layout: "vertical", justifyContent: "center", alignItems: "center", x: posOffline.x, y: posOffline.y, width: 1440, height: 900, padding: "$space-8", fill: "$surface", clip: true, placeholder: true, context: "Offline: the app cannot reach the server. The action retries the last request." })
Copy(block, pageOffline, { descendants: {
  ErrorIcon:     { icon: "cloud-off" },
  Title:         { content: "You're offline." },
  Description:   { content: "We can't reach the server. Check your connection and try again." },
  ErrorCode:     { enabled: false },
  "PrimaryAction/label": { content: "Try again" },
  PrimaryAction: { context: "Retries the last request.", metadata: { type: "interactive", testId: "error-offline-retry-button", analytics: { event: "error.offline_retry" } } }
} })
```

The error code is switched off with `enabled: false` rather than set to an empty string. If a key does not resolve, read the copy with `Get` and use the ids it returns.

## Step 6b: Verify structure and screenshot (offline)

```js
pageOffline="ID_OF_PAGE_OFFLINE"
Get(pageOffline, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""), { depth: 2 })
TakeScreenshot([pageOffline], "detail")
```

Narrate:

> *"Offline page on canvas. Same lockup as 404, different icon (`cloud-off`) and copy. Non-obvious decision: copying the lockup rather than building it fresh. Structurally, 404 and offline are the same communication problem: 'we can't show you what you asked for.' The only differences are the icon and the copy. Separate lockups would diverge over time. A refinement now has to be made to both copies."*

When the printout shows no problems and the screenshot matches, clear the marker; the offline page's own checks are done:

```js
pageOffline="ID_OF_PAGE_OFFLINE"
Update(pageOffline, { placeholder: false })
```

## Step 7: Verify both modes

The screenshots so far show the default `light` mode. Each delivered page gets one screenshot per `mode` value: switch both to `dark` and screenshot them, then restore `light`, the default, and screenshot again.

```js
const frames=["ID_OF_PAGE404", "ID_OF_PAGE_OFFLINE"]
for (const id of frames) Update(id, { theme: { mode: "dark" } })
TakeScreenshot(frames)
```

```js
const frames=["ID_OF_PAGE404", "ID_OF_PAGE_OFFLINE"]
for (const id of frames) Update(id, { theme: { mode: "light" } })
TakeScreenshot(frames)
```

Narrate: *"Dark: `$illustration` drops to its darker grey and still separates from `$surface`; title, description, and button hold contrast. Light restored."* A failure in either mode is fixed before the report.

## Step 8: Surface the missing component

The lockup is now used on two pages. Surface it:

> *"The two pages share the same lockup: `ErrorBlock` (icon, title, description, CTA, optional error code). It's inside `Page_404` right now and copied into `Page_Offline`. Want me to promote it to your `design/system.lib.pen` so future error pages can reference it directly? A 403, a 500, a maintenance page all use the same shape."*

If yes: mark the `block` node `reusable: true`, then replace the copy in `Page_Offline` with a `ref` to it carrying the offline overrides; marking it reusable alone does not link the existing copy. If no: leave as-is. The two lockups are independent copies, so a later refinement must be made to both; the user decides when the overhead of promoting to library is worth it.

## Final report to user

> *"Done. Two new pages (`Page_404` and `Page_Offline`) at desktop dimensions, placed in empty canvas to the right of your existing screens, each checked in light and dark mode. Both use the same `ErrorBlock` lockup, as two independent copies until you promote it, (icon, title, description, CTA, error code). I added `$illustration` since it wasn't in your token suite: muted grey in light mode, slightly darker in dark. The icon is `$illustration`, not `$danger`; these are navigational dead ends, not alerts. Error code '404' is de-emphasised at `$textXs`. `ErrorBlock` is currently embedded; let me know if you want it promoted to your `.lib.pen`."*

---

## What this example demonstrates

- **`$illustration` for contextual icons, not `$danger`.** Error page icons in danger-red look like alerts requiring immediate action. A 404 page is a navigational dead end, not an emergency. `$illustration` (muted grey) signals "contextual information" rather than "urgent problem." The generic default puts error icons in `$primary` or `$danger`; both import the wrong urgency register into a dead-end page.

- **Error code de-emphasised, copy primary.** The HTTP code is developer metadata. At `$textXs` with `$textMuted` fill, it's present for debugging purposes without claiming visual priority. The user's primary need is the copy; the developer's secondary need is the code. Both are served by the size and colour hierarchy.

- **Shared lockup for structurally identical problems.** 404 and offline are the same design problem: "we can't show you what you asked for." Separate lockups for each would require double maintenance for what is the same pattern. Copy-with-overrides encodes the insight that these are variants of one thing.

- **`GetVariables` before adding tokens.** Checking what exists before adding `$illustration` prevents duplicate tokens with different values. The variable system is the source of truth; don't add to it without reading it first.

- **`FindEmptySpace` on a populated canvas.** Placing new frames at arbitrary coordinates risks invisible overlaps with existing work. `FindEmptySpace` returns safe coordinates and the parent to insert into; use it in the same call as the `Insert` it places, every time the canvas already has content.

For the screen-state taxonomy and the full fault-state matrix, see [`references/states.md`](../../references/states.md).

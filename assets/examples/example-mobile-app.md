# Example: design a mobile home screen + Compose flow (iOS)

A worked walkthrough of the seven-step workflow for the prompt:

> *"Design the home screen and a 'Compose' flow for a mobile app. iOS first."*

Assume: Pen desktop running, no `.pen` open, repo has a `design-system/` folder with `tokens.md`, `mobile.md`, `navigation.md`, `voice.md`, `empty-states.md`, and a `design/system.lib.pen` library that includes `IconButton`, `ButtonPrimary`, `Input`, `TabBarItem`, and `Toast`.

This example exercises:

- iOS safe-area handling on a top-level frame.
- A bottom tab bar with 4 tabs and proper home-indicator clearance.
- A Compose flow as a full sheet with detents.
- Keyboard avoidance, haptic feedback, and inline submit states.
- Cross-references: [`references/mobile-patterns.md`](../../references/mobile-patterns.md) for safe areas, sheet detents, keyboard avoidance, and haptics; [`references/file-architecture.md`](../../references/file-architecture.md) § Hierarchical naming for the multi-screen layout; [`references/states.md`](../../references/states.md) for the loading/success/failure matrix; [`assets/design-system/empty-states.md`](../design-system/empty-states.md) for the first-launch feed.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1. Discover the runtime

List the server's tools, call `get_app_state()`, then `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })`. Code blocks below are `execute` snippets, and each call also carries the document's `uri`. Library component ids and descendant keys are placeholders for what the inventory returns.

Result: succeeds. The active document is empty; say which file you are editing.

## Step 2. Locate context

- An empty `.pen` is open and active.
- No selection.
- `design-system/` exists with the relevant files.

## Step 3. Load guides + inventory components

Read `design-system/README.md`, then `design-system/mobile.md` (the project's mobile commitments: iOS first, Dynamic Type respected, native gestures preserved), `design-system/navigation.md` (commits a 4-tab bottom bar with Home, Search, Notifications, Profile), `design-system/visual-style.md`, and `design-system/tokens.md`. The skill's [`references/mobile-patterns.md`](../../references/mobile-patterns.md) is the playbook for safe areas, sheet detents, keyboard handling, and haptic conventions.

Read `read_skill({ path: "guide/mobile-app.md" })` for Pen's mobile screen structure (status bar, content wrapper, tab bar, screen height).

Inventory components and tokens:

```js
Get(n => n.reusable && Print(n.id, n.name))
Print(GetVariables())
```

Library has `IconButton`, `ButtonPrimary`, `Input`, `TabBarItem`, `Toast`. No `Sheet` reusable yet, so I'll build the Compose sheet inline and flag it as a library candidate.

## Step 4. Plan (told to user)

> *"I'll create three top-level frames at iPhone 15 dimensions (390×844): `Mobile / Home / Default / iPhone15` shows the feed with a 4-tab bottom bar; `Mobile / Compose / 01 / Sheet / Default / iPhone15` shows the Compose full-sheet at the half detent with the keyboard up; `Mobile / Compose / 02 / Confirm / Default / iPhone15` shows the post-submit toast over the home feed. Safe areas respected on every frame: `env(safe-area-inset-top)` for the status bar, `env(safe-area-inset-bottom)` for the home indicator under the tab bar. Haptics annotated in each component's `context` (selection on tab switch, success on submit, error on failure). The Compose sheet uses a `half` detent by default with `full` available via drag, per your `mobile.md`."*

## Step 4.5. Confirm the document and library

The user opens or creates the file in the app, and has attached `design/system.lib.pen` in the Libraries tab. Neither is possible through `execute`, and there is no import step to run.

## Step 4.7. Placement

Three iPhone-sized frames need about 3 × 390 plus gutters of horizontal canvas. There is no separate search call: each call that inserts a frame runs `FindEmptySpace` with that frame's size and inserts into the returned `parentId`. Home searches the page; Compose is anchored on Home and Confirm on Compose, both with `direction: "right"` and an 80px gutter, so the three sequential states sit in a row an engineer can scrub.

## Step 5a. First `execute` call (Home screen)

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 390, height: 844, padding: 80 })
home=Insert(pos.parentId, { type: "frame", name: "Mobile / Home / Default / iPhone15", layout: "vertical", x: pos.x, y: pos.y, width: 390, height: 844, fill: "$surface", placeholder: true, context: "iPhone 15 viewport. Safe areas: top inset 47px (status bar + Dynamic Island), bottom inset 34px (home indicator). Status bar is system-rendered; we leave space for it." })
statusSpacer=Insert(home, { type: "frame", name: "StatusSpacer", height: 47, width: "fill_container" })
header=Insert(home, { type: "frame", name: "Header", layout: "horizontal", justifyContent: "space_between", alignItems: "center", padding: "$space-4", width: "fill_container" })
hTitle=Insert(header, { type: "text", content: "Home", fontSize: "$textXl", fontWeight: "700", fill: "$textPrimary" })
hSearch=Insert(header, { type: "ref", ref: "IconButton", descendants: { icon: { icon: "search" } }, context: "Selection haptic on tap. Pushes Search tab.", metadata: { type: "interactive", testId: "home-search-button", aria: { label: "Search" } } })
feed=Insert(home, { type: "frame", name: "Feed", layout: "vertical", gap: "$space-3", padding: "$space-4", width: "fill_container", height: "fill_container" })
post1=Insert(feed, { type: "frame", name: "Post1", layout: "vertical", gap: "$space-2", padding: "$space-4", cornerRadius: "$radiusLg", fill: "$surfaceMuted", width: "fill_container" })
p1Title=Insert(post1, { type: "text", content: "Mira shipped a new field guide", fontSize: "$textBase", fontWeight: "600", fill: "$textPrimary" })
p1Body=Insert(post1, { type: "text", content: "Three weeks of edits, finally out the door.", fontSize: "$textSm", fill: "$textMuted" })
post2=Insert(feed, { type: "frame", name: "Post2", layout: "vertical", gap: "$space-2", padding: "$space-4", cornerRadius: "$radiusLg", fill: "$surfaceMuted", width: "fill_container" })
p2Title=Insert(post2, { type: "text", content: "Reminder: standup at 10", fontSize: "$textBase", fontWeight: "600", fill: "$textPrimary" })
p2Body=Insert(post2, { type: "text", content: "Bring the prototype on your phone, not your laptop.", fontSize: "$textSm", fill: "$textMuted" })
tabBar=Insert(home, { type: "frame", name: "TabBar", layout: "horizontal", justifyContent: "space_around", alignItems: "center", padding: ["$space-3", "$space-3", 34, "$space-3"], width: "fill_container", fill: "$surface", stroke: "$border", strokeWidth: { top: 1 }, context: "Bottom inset 34px for home indicator. Selection haptic on tab change." })
tabHome=Insert(tabBar, { type: "ref", ref: "TabBarItem", descendants: { icon: { icon: "house" }, label: { content: "Home" } }, theme: { state: "active" }, metadata: { type: "interactive", testId: "tab-home", aria: { role: "tab" }, analytics: { event: "nav.tab_select", props: { tab: "home" } } } })
tabSearch=Insert(tabBar, { type: "ref", ref: "TabBarItem", descendants: { icon: { icon: "search" }, label: { content: "Search" } }, metadata: { type: "interactive", testId: "tab-search", aria: { role: "tab" }, analytics: { event: "nav.tab_select", props: { tab: "search" } } } })
tabNotif=Insert(tabBar, { type: "ref", ref: "TabBarItem", descendants: { icon: { icon: "bell" }, label: { content: "Notifications" } }, metadata: { type: "interactive", testId: "tab-notifications", aria: { role: "tab" }, analytics: { event: "nav.tab_select", props: { tab: "notifications" } } } })
tabProfile=Insert(tabBar, { type: "ref", ref: "TabBarItem", descendants: { icon: { icon: "user" }, label: { content: "Profile" } }, metadata: { type: "interactive", testId: "tab-profile", aria: { role: "tab" }, analytics: { event: "nav.tab_select", props: { tab: "profile" } } } })
```

17 nodes. Note:

- `statusSpacer` reserves the 47px iOS top inset. The status bar itself is system-rendered.
- `tabBar`'s bottom padding of 34 (`padding: [12, 12, 34, 12]` through tokens) clears the home indicator. Labels stay visible at default text size; icon-only mode would fail Dynamic Type.
- Active tab uses the `active` theme state on `TabBarItem` (filled icon + `$accent` label). Inactive tabs render the default outlined-icon styling.
- Selection haptic documented in the tab bar's `context`.

## Step 6a. Verify structure (Home)

```js
home="ID_OF_HOME"
Get(home, (n, c) => Print(c.depth, n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height, c.problems || ""), { depth: 3 })
TakeScreenshot([home], "detail")
```

Check: status spacer at top (47px), header centered with title left and search right, feed fills the middle, tab bar pinned to the bottom with 34px clearance below the icons. No content rendering under the home indicator. Tab labels visible. Per `references/mobile-patterns.md` § Tab bars, that's the contract. With no problems printed, Home is done: the next call clears its marker before it builds anything else.

## Step 5b. Second `execute` call (Compose sheet at half detent, keyboard up)

The Compose flow uses a full sheet rather than a peek sheet, since the user is writing content and submitting. That fits the modal-shape decision in `references/mobile-patterns.md` § Bottom sheets vs modals. Default detent is `half`; the user can drag to `full` for long-form. Edge-swipe dismisses.

```js
home="ID_OF_HOME"
Update(home, { placeholder: false })
pos=FindEmptySpace(home, { width: 390, height: 844, direction: "right", padding: 80 })
compose=Insert(pos.parentId, { type: "frame", name: "Mobile / Compose / 01 / Sheet / Default / iPhone15", layout: "vertical", x: pos.x, y: pos.y, width: 390, height: 844, fill: "$scrim", placeholder: true, context: "Compose full-sheet at half detent (~50% viewport height). Keyboard is up (336px). Edge-swipe down dismisses with autosaved draft." })
backdrop=Insert(compose, { type: "frame", name: "BackdropTap", width: "fill_container", height: 86, context: "Tap to dismiss. Edge-swipe also dismisses.", metadata: { type: "interactive", testId: "compose-backdrop", aria: { label: "Close composer" } } })
sheet=Insert(compose, { type: "frame", name: "Sheet", layout: "vertical", width: "fill_container", height: 422, cornerRadius: ["$radiusXl", "$radiusXl", 0, 0], fill: "$surface", context: "Half detent. Drag handle indicates draggability to full detent." })
grabber=Insert(sheet, { type: "frame", name: "Grabber", width: 36, height: 5, cornerRadius: 2.5, fill: "$border", context: "Centered drag handle." })
sheetHeader=Insert(sheet, { type: "frame", name: "SheetHeader", layout: "horizontal", justifyContent: "space_between", alignItems: "center", padding: "$space-4", width: "fill_container" })
cancel=Insert(sheetHeader, { type: "ref", ref: "LinkText", descendants: { label: { content: "Cancel" } }, context: "Dismisses sheet. Confirms discard if draft is non-empty.", metadata: { type: "interactive", testId: "compose-cancel" } })
sheetTitle=Insert(sheetHeader, { type: "text", content: "New post", fontSize: "$textBase", fontWeight: "600", fill: "$textPrimary" })
submit=Insert(sheetHeader, { type: "ref", ref: "ButtonPrimary", descendants: { label: { content: "Post" } }, context: "Disabled until content is non-empty. Success haptic on submit. Error haptic on failure. Stays accessible above the keyboard.", metadata: { type: "interactive", testId: "compose-submit", analytics: { event: "post.submit" } } })
body=Insert(sheet, { type: "frame", name: "Body", layout: "vertical", gap: "$space-3", padding: "$space-4", width: "fill_container", height: "fill_container" })
textArea=Insert(body, { type: "ref", ref: "Input", descendants: { input: { content: "Just got back from the river ride. The new bridge path is" } }, theme: { state: "focus" }, context: "Autosaves draft locally on every keystroke. Restored on next sheet open.", metadata: { type: "interactive", testId: "compose-body-input", aria: { label: "Post text" }, validation: { required: true, errorCopy: { required: "Write something before you post." } } } })
tagRow=Insert(body, { type: "frame", name: "TagRow", layout: "horizontal", gap: "$space-2", width: "fill_container" })
tagBtn=Insert(tagRow, { type: "ref", ref: "IconButton", descendants: { icon: { icon: "tag" } }, context: "Opens tag picker.", metadata: { type: "interactive", testId: "compose-tag-button", aria: { label: "Add tags" } } })
attachBtn=Insert(tagRow, { type: "ref", ref: "IconButton", descendants: { icon: { icon: "image" } }, context: "Opens iOS image picker. Triggers permission prompt on first use.", metadata: { type: "interactive", testId: "compose-attach-button", aria: { label: "Attach image" } } })
keyboard=Insert(compose, { type: "frame", name: "Keyboard", width: "fill_container", height: 336, fill: "$surfaceMuted", context: "iOS system keyboard placeholder. Accessory bar with 'Done' to dismiss sits at its top edge." })
accessory=Insert(keyboard, { type: "frame", name: "AccessoryBar", layout: "horizontal", justifyContent: "end", padding: "$space-3", width: "fill_container" })
done=Insert(accessory, { type: "ref", ref: "LinkText", descendants: { label: { content: "Done" } }, context: "Dismisses keyboard, sheet stays at half detent.", metadata: { type: "interactive", testId: "keyboard-done" } })
```

16 nodes. Note:

- The focused text area is shown with content already typed, per the plausible-content rule in `references/distinctiveness-checklist.md` § AI tells. A blank focused input doesn't pressure-test anything.
- Submit button stays in the header row, accessible above the keyboard. Per `references/mobile-patterns.md` § Input keyboard avoidance.
- Haptics documented in `submit`'s `context`: success on post, error on failure, selection on tab switches in the wider app.
- Cancel uses the iOS-conventional left placement; submit on the right.

## Step 6b. Verify structure (Compose)

```js
compose="ID_OF_COMPOSE"
Get(compose, (n, c) => Print(c.depth, n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height, c.problems || ""), { depth: 3 })
TakeScreenshot([compose], "detail")
```

Check: sheet height 422 (half of 844), keyboard height 336, backdrop fills the gap (844 - 422 - 336 = 86 ≈ status area). The text area sits above the keyboard with no overlap. Submit button is reachable in the header row. Grabber centered horizontally.

If the sheet's text area extends under the keyboard (a common bug), it's structural:

```js
body="ID_OF_BODY"
Update(body, { height: "fill_container" })
```

The flex layout now distributes the remaining sheet height to the body, keeping the input visible. Compose keeps its marker until a clean check; the next call clears it first.

## Step 5c. Third `execute` call (post-submit confirm)

The success state per `references/states.md` is: sheet dismisses, toast appears over the home feed, success haptic fires. Frame 03 captures that moment.

```js
home="ID_OF_HOME"
compose="ID_OF_COMPOSE"
Update(compose, { placeholder: false })
pos=FindEmptySpace(compose, { width: 390, height: 844, direction: "right", padding: 80 })
confirm=Copy(home, pos.parentId, { name: "Mobile / Compose / 02 / Confirm / Default / iPhone15", x: pos.x, y: pos.y, placeholder: true, context: "Post-submit. Sheet has dismissed. Toast confirms. Success haptic fires on appearance." })
toast=Insert(confirm, { type: "ref", ref: "Toast", name: "PostedToast", layoutPosition: "absolute", x: 16, y: 60, width: 358, theme: { state: "success" }, descendants: { icon: { icon: "circle-check" }, label: { content: "Posted." } }, context: "Success haptic on appearance. Auto-dismiss after 2s. Tappable to dismiss early.", metadata: { type: "interactive", testId: "posted-toast", aria: { role: "status" } } })
```

A copy plus one insert. The toast lands just below the status bar, full-bleed minus 16px gutters. Copy is one word: *"Posted."* Specific past-tense confirmation, no exclamation, no clichés.

## Step 6c. Verify structure (Confirm)

```js
confirm="ID_OF_CONFIRM"
Get(confirm, (n, c) => Print(c.depth, n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height, c.problems || ""), { depth: 2 })
TakeScreenshot([confirm], "detail")
```

Check: home content underneath, toast at `y: 60` (clears the 47px status spacer with 13px breathing room). Toast width 358 (390 - 32 gutters). With no problems printed, clear Confirm's marker:

```js
confirm="ID_OF_CONFIRM"
Update(confirm, { placeholder: false })
```

## Step 7. Final visual sign-off

Each screen gets one screenshot per `mode` value, scoped to its own frame so the rest of the page stays out of the capture. The first call switches all three to `dark`; the second restores `light`, the default, and screenshots them again:

```js
const frames=["ID_OF_HOME", "ID_OF_COMPOSE", "ID_OF_CONFIRM"]
for (const id of frames) Update(id, { theme: { mode: "dark" } })
TakeScreenshot(frames)
```

```js
const frames=["ID_OF_HOME", "ID_OF_COMPOSE", "ID_OF_CONFIRM"]
for (const id of frames) Update(id, { theme: { mode: "light" } })
TakeScreenshot(frames)
```

Verify per screen, in both modes:

- **Home.** Status area clear. Header reads cleanly. Feed posts render with consistent spacing. Tab bar is visible above the home indicator with all four labels showing. Active tab highlighted in `$accent`.
- **Compose.** Sheet at half detent, grabber centered, keyboard occupying the bottom 336px with the accessory bar visible. Focused text area with sample content sits above the keyboard. Submit button reachable in the header.
- **Confirm.** Toast renders near the top with `$success` styling and the *"Posted."* label. Home content visible underneath.

Six screenshots: each screen in each mode. In dark, also check that `$scrim` still dims the feed behind the sheet and that the toast's `$success` styling keeps its contrast. A failure in either mode is fixed before the report.

## Step 8. Surface candidates and notes

Three notes for the user:

1. **`Sheet` is a library candidate.** The Compose sheet is currently composed from primitives. Surface it: *"The Compose sheet (grabber, header row, body, keyboard spacer) is built from primitives here. Want me to promote it to your `.lib.pen` as `Sheet` with detent variants for half, full, and peek?"*
2. **States to design separately.** The submit-loading state (sheet stays, button shows spinner), submit-failure state (sheet stays, inline error using the *"what happened. what to do."* template from `voice.md`), and the empty-feed first-launch state (per `empty-states.md`) deserve their own frames. Surface them as next steps.
3. **Mobile-specific completeness checklist.** Per `references/industry-patterns.md` § Mobile pressure test: splash screen, first-launch onboarding, permission prompts (notifications, camera), offline state (feed unavailable, draft saved locally), push notification appearance. Each gets its own frame when the user's ready.

## Final report to user

> *"Done. Three sibling frames at iPhone 15 dimensions, placed in empty canvas. `Mobile / Home / Default / iPhone15` shows the feed with a 4-tab bottom bar respecting the home indicator. `Mobile / Compose / 01 / Sheet / Default / iPhone15` shows the Compose full-sheet at the half detent with the keyboard up, submit reachable in the header, and a focused text area carrying sample content. `Mobile / Compose / 02 / Confirm / Default / iPhone15` shows the success toast over the home feed. Safe areas respected throughout (47px top, 34px bottom). Haptics documented in `context`. Verified structurally with a `Get` bounds read per page, one screenshot per page as it was built, then each page in light and dark. See the notes below for follow-ups on the `Sheet` library candidate and the unfinished submit states."*

## What this example demonstrates

- **iOS safe-area handling** on top-level mobile frames: top spacer for the status bar and Dynamic Island, bottom padding on the tab bar for the home indicator.
- **A full sheet with detents** for a compose flow, with the keyboard rendered inline so layout pressure is visible on the canvas. The submit affordance stays reachable in the header above the keyboard.
- **Haptics documented in `context`** so the engineer ships matching behaviour without a separate spec.
- **Sequential states as sibling frames** an engineer can scrub through, including the post-submit confirmation moment.

## See also

- [`references/mobile-patterns.md`](../../references/mobile-patterns.md) for safe areas, sheet detents, keyboard avoidance, and haptics.
- [`references/states.md`](../../references/states.md) for the loading, success, failure, and empty-state matrix.
- [`references/industry-patterns.md`](../../references/industry-patterns.md) § Mobile pressure test for splash, permissions, offline, and push notifications.
- [`references/file-architecture.md`](../../references/file-architecture.md) § Hierarchical naming for the `Mobile / Compose / 01 / Sheet / Default / iPhone15` shape.
- `design-system/mobile.md` and `design-system/navigation.md` (in your project) for the project's mobile and tab-bar commitments.

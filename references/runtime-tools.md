# Pen runtime tools: discovery and cookbook

The pen.dev desktop app ships its own MCP server and its own agent documentation. Both change with app releases. This file does not copy them. It tells you how to read the live versions, and it records the contracts and recipes that hold across releases.

`.pen` files are JSON with a published schema ([the .pen format](https://docs.pen.dev/for-developers/the-pen-format)), but the server reports them as encrypted and edits go only through the tools.

**The running server is the authority.** If anything below disagrees with the tool list, a tool schema, or `read_skill` output from the connected server, trust the server and say so.

## Entry protocol

Run these in order at the start of every Pen task, before designing.

1. **List the tools the server actually exposes.** Use your client's tool listing (MCP `tools/list`). Tool names may carry a client prefix such as `mcp__pen__execute` or `pen_execute`; see [`clients.md`](clients.md). Do not call a tool that is not in the list.
2. **Call `start_task` first if the list shows it.** The live 1.2.27 list does not show it: the server lists it only when started with `-enable_start_task`. Its 1.2.27 schema (read with `tools/list`; the tool was not called) says "Call before any other tool. Loads the guides the task needs and names it." and requires `skills` and `type`. Pass `skills` (paths from the runtime `SKILL.md` quick reference; `pen-schema.md` and `execute.md` are needed to read or change the canvas, plus guides such as `guide/web-app.md`) and `type: "existing"` with `canvasUri`, the `file://` URI of the document the task happens on: the file the user named, or else the active document, whose URI comes from `get_app_state`. That read is the one call allowed before `start_task`. `type` is one of `chat` (no canvas or browser), `new` (designs on the canvas of a new document; optional `canvasName`, a short kebab-case name), `existing`, or `browser` (opens the browser sidebar only); pass `new` only when the user asked for a new document. Optional: `title` (a 2-5 word session title, on the first message) and `style: true` only for a new design with no brand, colors, or design to follow (the result then lists styles for `get_style`). If the list does not show it, skip this step.
3. **Read the schema of each tool you will call.** Required parameters differ by build. From 1.2.22 the document parameter is `uri`, a `file://` URI (for example `file:///abs/path/app.pen`), required on `execute`, `browser`, `save`, and the opt-in `spawn_agents`. Builds up to 1.2.21, including the 1.2.15 baseline, required `filePath` instead. Pass the name the live schema shows.
4. **Call `get_app_state()`.** It reports the active document, selection, the signed-in account, and other essentials. From desktop 2.0.0 it also lists the document's pages and marks the active one, and it lists `Generate` under `Capabilities` when `Generate` is unavailable (see [Pages](#pages)). It errors when no document is open (see [No document open](#no-document-open)).
5. **Load the bundled runtime skill** unless `start_task` already returned these docs. Call `read_skill()` for its `SKILL.md`, then `read_skill({ path: "pen-schema.md" })` and `read_skill({ path: "execute.md" })`. Both are required reading for authoring: they define the node schema and the `execute` API for this exact build. Load others on demand. The 2.0.0 bundle (no longer identical to CLI 0.3.19's, which stays on the older API; see [`pen-cli.md`](pen-cli.md)) ships `generate.md` (images, SVG, image transforms), `scripts-and-shaders.md`, `whiteboard.md`, `competitive-research.md`, `recruiting-profiles.md`, `sitemap.md`, `pr-review.md` (GitHub PRs and their preview deployments on a whiteboard), `travel-plan.md`, `code-website.md`, and under `guide/`: `components`, `code`, `design-system`, `landing-page`, `mobile-app`, `slides`, `table`, `charts` (new in 2.0.0; it holds the chart rules that the runtime `SKILL.md` carried under Graphs), `tailwind`, `web-app`, `make-website-responsive`, `add-stacked-animations`, `whiteboard-example` (each `.md`). If `read_skill` itself needs an open document on your build, resolve step 4 first.
6. **Reconcile with this skill.** The runtime docs own the API and schema. This skill owns the design process, taste, and review discipline. Where both speak, follow the runtime for syntax and this skill for process. The runtime's chat-link rule (node names in backticks link to the node; `[Title](#nodeId)` for a shared name) works only in Pen's own chat: in any client, name frames and components in backticks exactly as the document names them, and use the `#nodeId` link form only when your reply appears in Pen's chat.

Cache nothing across app updates. Re-run the entry protocol when the app version changes or a call fails in a way the docs did not predict.

## Tool surface of desktop 2.0.0

The live `tools/list` of 2.0.0 with default arguments, plus `-help` of its server binary. Treat it as a map, not a guarantee.

| Tool | Purpose | Notes |
|------|---------|-------|
| `get_app_state` | Active document, selection, essentials. | No parameters. Errors with no document open. |
| `read_skill` | Returns the bundled runtime docs. | Optional `path`, relative to the runtime `SKILL.md`. |
| `execute` | Runs a JavaScript snippet that reads and edits the document. | Required `uri`. Either `input` (the snippet) or `editId` + `edits` (patch a failed snippet). Optional `description`: a 3-8 word imperative label shown to the user, written first. |
| `get_style` | Lists and loads visual style archetypes. | `get_style()` lists, `get_style({ name })` returns required params, `get_style({ name, params })` loads. Styles give reference values only; they do not write variables. |
| `browser` | Drives the app's integrated browser: load a page, import it to canvas, screenshot it, read DOM, send CDP commands. | Required `uri` and `action`. Optional `nodeId` drives a `browser` node in the document; without it, the browser sidebar's page. From 2.0.0, `import-to-canvas` and `screenshot-to-canvas` need `pageId`, the id of the document page the result is added to. Use for importing a live page or checking a served build. |
| `comments` | Reads and answers the review comments people left on the document (new in 2.0.0). Comments live on pen.dev, not in the `.pen` file, so `execute` cannot see them. | Required `uri` and `action`: `list` (threads with position, author, text, and attached images; filter with `status`, `nodeId`, or `threadId`; at most 8 images per call, and the rest are marked with the thread to list by `threadId`), `reply` (`threadId`, `body`), `resolve` and `reopen` (`threadId`; only the document's owner can), `create` (`body` on a `nodeId`; or at canvas coordinates `x`, `y` on the current page when `nodeId` is omitted, or on another page when `nodeId` is that page's id). Everything it posts appears under the user's name with an `[AI] ` prefix that the tool adds. Reply or resolve only when the user asks. Start a thread only for a question or decision you cannot settle yourself, one thread per node, kept short. |
| `save` | Saves the document. | Required `uri`. Absent when the server runs with `-disable_save_tool`. It writes the user's file: save when the user asks or agrees. |

Opt-in tools, absent from the default list. The server lists each only when started with its flag; do not enable one on your own:

| Tool | Flag | Notes |
|------|------|-------|
| `start_task` | `-enable_start_task` | Loads the guides the task needs and names the session. Required `skills` and `type` (`chat`, `new`, `existing`, or `browser`); optional `canvasName`, `canvasUri`, `title`, `style`. This skill passes `type: "existing"` with the active document's `canvasUri`. Call it first when listed (entry protocol step 2). The 1.2.23 bundled schema defines it and that server's `-help` had no such flag; the 1.2.24, 1.2.27, and 2.0.0 servers have it. |
| `spawn_agents` | `-enable_spawn_agents` | Required `uri` and `config`. |
| `open_canvas` | `-enable_open_canvas` | Opens a canvas next to a chat that has none. Required `type` (`new` or `existing`); optional `canvasName` (with `new`), `canvasUri` (with `existing`). In the 1.2.24, 1.2.27, and 2.0.0 servers, not in 1.2.23's `-help`. |

The app's own tool schema also defines `import_website` for hosts without the in-app browser; the 2.0.0 desktop server binary does not contain it. Use it only when the live list shows it.

Older Pen releases and older versions of this skill used a larger tool set (separate editing, screenshot, variable, and layout tools). This build does not expose them; their jobs moved inside `execute`. The mapping is in [`legacy-tool-migration.md`](legacy-tool-migration.md).

## `execute` contract

- `input` is a JavaScript snippet. All edits made by the snippet are reverted if it fails.
- **Bindings last for one call.** Variables you create (`screenId=Insert(...)`, `const`, `let`) are reliable only inside the call that made them. Live probing of desktop 1.2.15 through an ordinary MCP client (no `--conversation_id`) showed that even unkeyworded globals did not survive: a later call that used `screenId` failed with `ReferenceError`, although the earlier response had listed the binding. On 1.2.27 and 2.0.0 the opposite held: `execute.md` and every response say globals carry over, and a global set by one MCP server process was still readable from a second process. The global scope is then shared by every client of the app, so another agent's `screenId` can replace yours. Either way, do not rely on globals across calls.
- **Rebind explicitly at the top of every follow-up call.** Copy the ids from the previous response's name-to-id mapping into the new snippet (`screenId="<returned id>"`), or re-find a node by a unique name with a `Get` visitor. Keep coordinates the same way (`pos={ x: 0, y: 0 }` with the real values). Do not work around this by pinning a conversation id in the client's server arguments: that shares state between clients and changes the user's configuration.
- On failure the response includes an `editId`. Retry with `{ editId, edits: [{ find, replace }] }`, not a resent `input`. Patch again under the same `editId` until it passes.
- Warnings in a response are instructions: fix them in the next call.
- Never set `id` on nodes you create. The app assigns ids. Read them from the returned values or from `Get`.
- Do not put comments in snippets. Keep them short.
- Reading, writing, screenshots, variables, and export are all functions inside the snippet. The full list and signatures live in `read_skill({ path: "execute.md" })`. Names you can rely on seeing: `Insert`, `Copy`, `Update`, `Replace`, `Move`, `Delete`, `Generate`, `SetVariables`, `Get`, `GetVariables`, `FindEmptySpace`, `Print`, `TakeScreenshot`, `Export`, and from desktop 2.0.0 `Pages`.

## Pages

From desktop 2.0.0 (schema 2.26) a document holds pages, and each page is a separate canvas. The `execute` behaviour below was run on a scratch document in desktop 2.0.0; the `get_app_state` page list was read from the app's code, not seen in a response ([tested versions](../README.md#tested-versions)).

- `document` holds only pages. A page is a node with `type: "page"`, a `name`, and `children`. Every frame, component, note, and `browser` node sits on a page. A new document has one page, "Page 1" (the name follows the app's language), with the id `"page"`. A document from before 2.0.0 gets all its top-level nodes moved onto one such page when 2.0.0 opens it, and is saved as schema 2.26, which CLI 0.3.19 cannot read ([`pen-cli.md`](pen-cli.md)). `Insert(document, <a frame>)` fails with `Only pages can be children of the document. Put it inside one of its pages.`
- `get_app_state` lists the pages under Canvas Editor and marks the active one, the page the user sees, with `[active]`. Work on the active page unless the user names another page or asks for a new one. When what they name is only on another page, work there. When it is on several pages, ask which. "A pricing page" or "a landing page" is a screen frame, not a document page, unless the user treats it as one (renaming or reordering it).
- You cannot switch the page the user sees. When you work on another page, tell them which page to open.
- `Pages()` returns the pages in order as `{ id, name }`. Page and node names can repeat; ids are unique across the document, so target by id.
- `Insert(document, { type: "page", name })` adds a page. `Move`, `Copy`, `Update` (for the name), and `Delete` work on a page id. Components work on every page. Move components off a page before you delete it, or their instances become plain copies. Deleting the last page leaves a new empty "Page 1" with a new id. A property a page does not have (`Update(pageId, { x: 0 })`) is ignored with a warning. Add, rename, reorder, or delete a page only when the user asks.
- `FindEmptySpace(nodeId, { width, height, direction, padding })` takes the page or node first: a page id searches that page, a top-level node finds space next to it. It returns `{ x, y, parentId }`; insert into `parentId`, which is the page (for a node nested in a frame it is that frame). The older one-object form fails on 2.0.0 with `First argument of FindEmptySpace must be the id of a page to search, or of a node to place next to`. CLI 0.3.19, like desktop builds before 2.0.0, takes one object with an optional `nodeId`; its `parentId` is optional, and a top-level frame goes into `parentId`, or into `document` when there is none.
- `TakeScreenshot` and `Export` accept a page id and render everything on that page; an empty page is skipped with a warning. The `"document"` target of older builds now fails: `document` only works as the parent in `Insert`, `Move`, and `Copy`, and in `Get` with a visitor.
- In a `Get` visitor, `c.page` is the id of the page a node is on, and pages are at depth 0.

In this skill's snippets `pageId` is the id of the page you work on, and `screenId` a top-level frame on it. `pageId="page"` stands for the id you read from `get_app_state`.

## Targeting a file (`uri`)

From 1.2.22 the schema requires `uri` (a `file://` URI) on `execute`, `browser`, `save`, and the opt-in `spawn_agents`; older builds named it `filePath`.

- Pass the URI of the document you mean to operate on. Normally that is the active document reported by `get_app_state`.
- Never invent a path and never point a write at a file the user did not name. A wrong path can edit or create the wrong file.
- State the target in one sentence before the first write: *"Editing /abs/path/app.pen (the active document)."*
- What the app does with a path that is not the active document is not specified in the runtime docs. Treat it as unverified. Do not test it on a user's file.
- The app is collaborative: the user can change the document while you work. Re-read nodes before editing them and never undo user changes you did not make.

## No document open

`get_app_state` returns an error when the app has no document; on 1.2.23 (not re-checked on 1.2.27) every tool fails with `Failed to access document "". A document needs to be open in the editor to perform this action.` The runtime docs are also unavailable through `read_skill` on some builds in that state.

1. Do not fall back to the CLI, and do not edit a `.pen` file with file tools. `.pen` files are encrypted; only the tools can read them.
2. Ask the user to open an existing `.pen` file or create one in the app (New > New File on the home screen), then to tell you when it is open. Exception: an agent that has desktop-control tools and the user's permission may do this itself (New > New File, Ctrl+Shift+N).
3. After they confirm, run the entry protocol again from step 4.
4. If the user names a new file path they want created, say that creating a file by passing a new `uri` is not documented, and ask them to create it in the app.

An error naming a missing connection (for example `transport not connected to app: desktop`) is a different case: the app is not running or the server was started for another app. Tell the user to open the pen.dev desktop app. See [`clients.md`](clients.md) for wiring.

## Recipes (all are `execute` snippets)

Scope each recipe to what the task needs. These are starting points; verify names and signatures against `execute.md` from the connected server.

**Inventory components**

```js
Get(n => n.reusable && Print(n.id, n.name))
```

To see slots and addressable children of one component, read it deeply:

```js
Print(Get("<componentId>", { depth: 4 }))
```

**Read existing tokens before writing any**

```js
Print(GetVariables())
```

**Bootstrap tokens on a document that has none.** Pass only names that `GetVariables()` did not list. A key you pass overwrites that variable even when `replace` is false.

```js
SetVariables({
  surface: { type: "color", value: [
    { value: "#FAFAFA", theme: { mode: "light" } },
    { value: "#141414", theme: { mode: "dark" } }
  ] },
  "text-primary": { type: "color", value: [
    { value: "#1A1A1A", theme: { mode: "light" } },
    { value: "#F5F5F5", theme: { mode: "dark" } }
  ] }
})
```

Variable names do not start with `$`. Properties reference them with `$`: `fill: "$surface"`. Theme axes and values register automatically from themed values.

**Place a new top-level frame without overlapping** (desktop 2.0.0 form; see [Pages](#pages))

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, direction: "right", padding: 80 })
screenId=Insert(pos.parentId, { type: "frame", name: "SignIn_Desktop", x: pos.x, y: pos.y, width: 1440, height: 900, layout: "vertical", clip: true, placeholder: true })
```

**Structural check with numbers** (replaces layout snapshots):

```js
Get(screenId, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""))
```

**Find raw hex on rendered nodes** (replaces property searches). `resolveVariables` must stay off so bound values stay as `$name`:

```js
Get(screenId, n => typeof n.fill === "string" && n.fill[0] === "#" && Print(n.id, n.name, n.fill))
```

**Fix them in the same pass** by binding to the matching token:

```js
Get(screenId, n => n.fill === "#3E9D55" && Update(n.id, { fill: "$accent" }))
```

**Screenshot a finished chunk in the same call** (replaces separate screenshot calls):

```js
TakeScreenshot([cardId])
```

**Export deliverables.** For assets the user will ship or share, ask for the format when unstated and confirm the destination with the user first: Export writes files to disk. Comparison PNGs and image assets for a code build follow [`code-handoff.md`](code-handoff.md) instead.

```js
Export([screenId], "png", "./exports")
Export([screenId], "html-tailwind", "./signin.html")
```

**Library check.** Libraries are attached in the app (Libraries tab in the left sidebar), not through `execute`. See [`assets/examples/example-import-library.md`](../assets/examples/example-import-library.md).

**Known documentation conflict: component refs across files.** The runtime's component guide says a `ref` cannot point at a component in another file and that you must copy the component over. The product docs describe attached libraries whose components are placed from the Components tab and stay linked, and say that pasting a library component asks whether to import the library (link kept) or paste verbatim copies. Which of these holds for a `ref` created inside `execute` is not settled by either source. Probe it on a scratch document before relying on it: attach a library in the app, run the component inventory, and try one `Insert` of a `ref` to a library component id. If it fails, ask the user to place or paste the component into the document through the app, then inventory again. Report the result to the user; do not guess.

## Style archetypes

For a greenfield design with no stated direction, `get_style()` lists the archetypes the build ships. Load one only when it matches the direction you announced, and treat its fonts and colors as reference values to commit through `SetVariables`. Filter any default in a style that conflicts with the user's direction.

## Observed diagnostic caveat (desktop 1.2.15, not re-tested since)

On this build, `Get` visitor bounds (`ctx.bounds`) were seen to disagree with the screenshot: every child's `y` carried about 50 more than what the screenshot showed (a 844px frame with 86, 422, and 336px children fit visibly, yet the visitor reported y of 50, 136, and 558 and flagged the last child as clipped). A slot-related warning also claimed a missing flex parent that `Get` and the screenshot contradicted. Treat numeric diagnostics as subordinate to the screenshot. When they disagree, re-read once, compare with the picture, and report the discrepancy. Do not subtract a fixed offset and do not rewrite a layout that renders correctly to satisfy a diagnostic.

## Common failures

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Tool name not found | Calling a legacy name, or a client-prefixed name you guessed | Re-list tools; see [`legacy-tool-migration.md`](legacy-tool-migration.md) and [`clients.md`](clients.md) |
| `get_app_state` errors, no connection | App not running, or wrong server for the app | Ask the user to open the desktop app |
| `get_app_state` errors, no document | No document open | See [No document open](#no-document-open) |
| `execute` failure with an `editId` | Bad property, bad id, schema violation | Patch with `editId` + `edits`; read the message verbatim |
| Warning text in a success response | Layout or schema smell | Fix it in the next call |
| `ReferenceError` for a variable made in an earlier call | Bindings last for one call | Rebind the id from the previous response, or re-find the node with `Get` |
| A node you expected is missing | The user or another agent changed the document | Re-read with `Get`; do not recreate blindly |
| Text invisible | No `fill` on the text node | Set `fill`; see [`execute-cheatsheet.md`](execute-cheatsheet.md) |

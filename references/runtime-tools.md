# Pen runtime tools: discovery and cookbook

The pen.dev desktop app ships its own MCP server and its own agent documentation. Both change with app releases. This file does not copy them. It tells you how to read the live versions, and it records the contracts and recipes that hold across releases.

`.pen` files are JSON with a published schema ([the .pen format](https://docs.pen.dev/for-developers/the-pen-format)), but the server reports them as encrypted and edits go only through the tools.

**The running server is the authority.** If anything below disagrees with the tool list, a tool schema, or `read_skill` output from the connected server, trust the server and say so.

## Entry protocol

Run these in order at the start of every Pen task, before designing.

1. **List the tools the server actually exposes.** Use your client's tool listing (MCP `tools/list`). Tool names may carry a client prefix such as `mcp__pen__execute` or `pen_execute`; see [`clients.md`](clients.md). Do not call a tool that is not in the list.
2. **Call `start_task` first if the list shows it.** It is present in 1.2.23 according to the bundled tool schema ("Call before any other tool. Loads the guides the task needs and names it."); it was not confirmed with a live call. Pass `skills` (required: paths from the runtime `SKILL.md` quick reference; `pen-schema.md` and `execute.md` are needed to read or change the canvas, plus guides such as `guide/web-app.md`), `title` (a 2-5 word session title, on the first message), and `style: true` only for a new design with no brand, colors, or design to follow (the result then lists styles for `get_style`). If the list does not show it, skip this step.
3. **Read the schema of each tool you will call.** Required parameters differ by build. From 1.2.22 the document parameter is `uri`, a `file://` URI (for example `file:///abs/path/app.pen`), required on `execute`, `browser`, `spawn_agents`, and `save`. Builds up to 1.2.21, including the 1.2.15 baseline, required `filePath` instead. Pass the name the live schema shows.
4. **Call `get_app_state()`.** It reports the active document, selection, the signed-in account, and other essentials. It errors when no document is open (see [No document open](#no-document-open)).
5. **Load the bundled runtime skill** unless `start_task` already returned these docs. Call `read_skill()` for its `SKILL.md`, then `read_skill({ path: "pen-schema.md" })` and `read_skill({ path: "execute.md" })`. Both are required reading for authoring: they define the node schema and the `execute` API for this exact build. Load others on demand. The 1.2.23 bundle ships `generate.md` (images, SVG, image transforms), `scripts-and-shaders.md`, `whiteboard.md`, `competitive-research.md`, `recruiting-profiles.md`, `sitemap.md`, `travel-plan.md`, `code-website.md`, and under `guide/`: `components`, `code`, `design-system`, `landing-page`, `mobile-app`, `slides`, `table`, `tailwind`, `web-app`, `make-website-responsive`, `add-stacked-animations`, `whiteboard-example` (each `.md`). If `read_skill` itself needs an open document on your build, resolve step 4 first.
6. **Reconcile with this skill.** The runtime docs own the API and schema. This skill owns the design process, taste, and review discipline. Where both speak, follow the runtime for syntax and this skill for process.

Cache nothing across app updates. Re-run the entry protocol when the app version changes or a call fails in a way the docs did not predict.

## Tool surface of desktop 1.2.23

Read from the server binary and the bundled tool schema of 1.2.23; `save`, `execute`, and `get_app_state` were also checked live. Treat it as a map, not a guarantee.

| Tool | Purpose | Notes |
|------|---------|-------|
| `start_task` | Loads the guides the task needs and names the session. | Required `skills`; optional `title`, `style`. Call it first when listed (entry protocol step 2). |
| `get_app_state` | Active document, selection, essentials. | No parameters. Errors with no document open. |
| `read_skill` | Returns the bundled runtime docs. | Optional `path`, relative to the runtime `SKILL.md`. |
| `execute` | Runs a JavaScript snippet that reads and edits the document. | Required `uri`. Either `input` (the snippet) or `editId` + `edits` (patch a failed snippet). Optional `description`: a 3-8 word imperative label shown to the user, written first. |
| `get_style` | Lists and loads visual style archetypes. | `get_style()` lists, `get_style({ name })` returns required params, `get_style({ name, params })` loads. Styles give reference values only; they do not write variables. |
| `browser` | Drives the app's integrated browser: load a page, import it to canvas, screenshot it, read DOM, send CDP commands. | Required `uri` and `action`. Optional `nodeId` drives a `browser` node in the document; without it, the browser sidebar's page. Use for importing a live page or checking a served build. |
| `save` | Saves the document. | Required `uri`. Absent when the server runs with `-disable_save_tool`. It writes the user's file: save when the user asks or agrees. |
| `spawn_agents` | Not in the default list. | Required `uri` and `config`. Appears only when the server is started with `-enable_spawn_agents`. Do not enable it on your own. |

The app's own tool schema also defines `import_website` for hosts without the in-app browser; the 1.2.23 desktop server binary does not contain it. Use it only when the live list shows it.

Older Pen releases and older versions of this skill used a larger tool set (separate editing, screenshot, variable, and layout tools). This build does not expose them; their jobs moved inside `execute`. The mapping is in [`legacy-tool-migration.md`](legacy-tool-migration.md).

## `execute` contract

- `input` is a JavaScript snippet. All edits made by the snippet are reverted if it fails.
- **Bindings last for one call.** Variables you create (`pageId=Insert(...)`, `const`, `let`) are reliable only inside the call that made them. Live probing of desktop 1.2.15 through an ordinary MCP client (no `--conversation_id`) showed that even unkeyworded globals did not survive: a later call that used `pageId` failed with `ReferenceError`, although the earlier response had listed the binding. Do not rely on globals across calls. The 1.2.23 `execute.md` still describes globals as kept between calls; that was not re-tested on 1.2.23.
- **Rebind explicitly at the top of every follow-up call.** Copy the ids from the previous response's name-to-id mapping into the new snippet (`pageId="<returned id>"`), or re-find a node by a unique name with a `Get` visitor. Keep coordinates the same way (`pos={ x: 0, y: 0 }` with the real values). Do not work around this by pinning a conversation id in the client's server arguments: that shares state between clients and changes the user's configuration.
- On failure the response includes an `editId`. Retry with `{ editId, edits: [{ find, replace }] }`, not a resent `input`. Patch again under the same `editId` until it passes.
- Warnings in a response are instructions: fix them in the next call.
- Never set `id` on nodes you create. The app assigns ids. Read them from the returned values or from `Get`.
- Do not put comments in snippets. Keep them short.
- Reading, writing, screenshots, variables, and export are all functions inside the snippet. The full list and signatures live in `read_skill({ path: "execute.md" })`. Names you can rely on seeing: `Insert`, `Copy`, `Update`, `Replace`, `Move`, `Delete`, `Generate`, `SetVariables`, `Get`, `GetVariables`, `FindEmptySpace`, `Print`, `TakeScreenshot`, `Export`.

## Targeting a file (`uri`)

From 1.2.22 the schema requires `uri` (a `file://` URI) on `execute`, `browser`, `spawn_agents`, and `save`; older builds named it `filePath`.

- Pass the URI of the document you mean to operate on. Normally that is the active document reported by `get_app_state`.
- Never invent a path and never point a write at a file the user did not name. A wrong path can edit or create the wrong file.
- State the target in one sentence before the first write: *"Editing /abs/path/app.pen (the active document)."*
- What the app does with a path that is not the active document is not specified in the runtime docs. Treat it as unverified. Do not test it on a user's file.
- The app is collaborative: the user can change the document while you work. Re-read nodes before editing them and never undo user changes you did not make.

## No document open

`get_app_state` returns an error when the app has no document; on 1.2.23 every tool fails with `Failed to access document "". A document needs to be open in the editor to perform this action.` The runtime docs are also unavailable through `read_skill` on some builds in that state.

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
    { value: "#FAFAF7", theme: { mode: "light" } },
    { value: "#141414", theme: { mode: "dark" } }
  ] },
  "text-primary": { type: "color", value: [
    { value: "#1A1A1A", theme: { mode: "light" } },
    { value: "#F5F5F5", theme: { mode: "dark" } }
  ] }
})
```

Variable names do not start with `$`. Properties reference them with `$`: `fill: "$surface"`. Theme axes and values register automatically from themed values.

**Place a new top-level frame without overlapping**

```js
pos=FindEmptySpace({ width: 1440, height: 900, direction: "right", padding: 80 })
pageId=Insert(document, { type: "frame", name: "SignIn_Desktop", x: pos.x, y: pos.y, width: 1440, height: 900, layout: "vertical", clip: true, placeholder: true })
```

**Structural check with numbers** (replaces layout snapshots):

```js
Get(pageId, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""))
```

**Find raw hex on rendered nodes** (replaces property searches). `resolveVariables` must stay off so bound values stay as `$name`:

```js
Get(pageId, n => typeof n.fill === "string" && n.fill[0] === "#" && Print(n.id, n.name, n.fill))
```

**Fix them in the same pass** by binding to the matching token:

```js
Get(pageId, n => n.fill === "#3E9D55" && Update(n.id, { fill: "$accent" }))
```

**Screenshot a finished chunk in the same call** (replaces separate screenshot calls):

```js
TakeScreenshot([cardId])
```

**Export deliverables.** For assets the user will ship or share, ask for the format when unstated and confirm the destination with the user first: Export writes files to disk. Comparison PNGs and image assets for a code build follow [`code-handoff.md`](code-handoff.md) instead.

```js
Export([pageId], "png", "./exports")
Export([pageId], "html-tailwind", "./signin.html")
```

**Library check.** Libraries are attached in the app (Libraries tab in the left sidebar), not through `execute`. See [`assets/examples/example-import-library.md`](../assets/examples/example-import-library.md).

**Known documentation conflict: component refs across files.** The runtime's component guide says a `ref` cannot point at a component in another file and that you must copy the component over. The product docs describe attached libraries whose components are placed from the Components tab and stay linked, and say that pasting a library component asks whether to import the library (link kept) or paste verbatim copies. Which of these holds for a `ref` created inside `execute` is not settled by either source. Probe it on a scratch document before relying on it: attach a library in the app, run the component inventory, and try one `Insert` of a `ref` to a library component id. If it fails, ask the user to place or paste the component into the document through the app, then inventory again. Report the result to the user; do not guess.

## Style archetypes

For a greenfield design with no stated direction, `get_style()` lists the archetypes the build ships. Load one only when it matches the direction you announced, and treat its fonts and colors as reference values to commit through `SetVariables`. Filter any default in a style that conflicts with the user's direction.

## Observed diagnostic caveat (desktop 1.2.15, not re-tested on 1.2.23)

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

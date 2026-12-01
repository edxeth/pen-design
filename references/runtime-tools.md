# Pen runtime tools: notes and recipes

Pen's own docs (`read_skill`) and the live tool descriptions define the API, the schema, and every tool parameter, and the agent reads them on every task. This file holds only what they do not say: the opt-in tools, this skill's policies on top of the tools, behaviour observed in the running app, and recipes. If anything here disagrees with the connected server, trust the server and say so.

`.pen` files are JSON with a published schema ([the .pen format](https://docs.pen.dev/for-developers/the-pen-format)), but the server reports them as encrypted and edits go only through the tools.

## Entry protocol notes

The protocol itself is in `SKILL.md`. Around it:

- Tool names may carry a client prefix such as `mcp__pen__execute` or `pen_execute`; see [`clients.md`](clients.md).
- The document parameter is `uri`, a `file://` URI; builds before 1.2.22 called it `filePath` ([`legacy-tool-migration.md`](legacy-tool-migration.md)). Pass the name the live schema shows.
- If `read_skill` itself refuses without an open document, resolve `get_app_state` first (see [No document open](#no-document-open)).
- Pen's chat-link rule (`[Title](#nodeId)` for a shared name) works only in Pen's own chat. In any other client, name frames and components in backticks exactly as the document names them.
- Cache nothing across app updates. Re-run the entry protocol when the app version changes or a call fails in a way the docs did not predict.

## What this skill adds to the tools

The tool descriptions are always visible; these are the policies and observations on top of them.

| Tool | Policy and observed behaviour |
|------|-------------------------------|
| `get_style` | For a greenfield design with no stated direction. Load an archetype only when it matches the direction you announced, treat its fonts and colours as reference values to commit through `SetVariables` (after `GetVariables`), and drop any default that conflicts with the user's direction. |
| `browser` | Imports a live page or checks a served build; for code builds see [`code-handoff.md`](code-handoff.md). |
| `save` | It writes the user's file: save when the user asks or agrees. |

**Opt-in tools.** `start_task`, `spawn_agents`, and `open_canvas` are absent from the default list; the server lists each only when started with its flag (`-enable_start_task`, `-enable_spawn_agents`, `-enable_open_canvas`). Do not enable one on your own. `start_task` is entry protocol step 2. `open_canvas` is no way out of failure 2: on desktop 2.0.0 with no document open it answered, like `start_task`, that a document needs to be open in the editor. The app's tool schema also defines `import_website` for hosts without the in-app browser; the 2.0.0 desktop server does not contain it, so use it only when the live list shows it.

Older Pen releases exposed a larger tool set; their jobs moved inside `execute` ([`legacy-tool-migration.md`](legacy-tool-migration.md)).

## `execute` contract

- **The global scope is shared.** On desktop 2.0.0 a global set in one call is readable in later calls and from a second server process, so every client of the app shares one scope and another agent's `screenId` can replace yours.
- **Rebind explicitly at the top of every follow-up call.** Copy the ids from the previous response's name-to-id mapping into the new snippet (`screenId="<returned id>"`), or re-find a node by a unique name with a `Get` visitor. Keep coordinates the same way (`pos={ x: 0, y: 0 }` with the real values). Do not pin a conversation id in the client's server arguments: that shares state between clients and changes the user's configuration.

## Pages

`execute.md` documents pages. Observed on desktop 2.0.0 beyond it ([tested versions](../README.md#tested-versions)):

- A new document's first page is named "Page 1" in the app's language. A document from before 2.0.0 gets all its top-level nodes moved onto one page when 2.0.0 opens it, and is saved as schema 2.26, which CLI 0.3.19 cannot read ([`pen-cli.md`](pen-cli.md)).
- `get_app_state` lists the pages under Canvas Editor and marks the active one with `[active]`.
- `Insert(document, <a frame>)` fails with `Only pages can be children of the document. Put it inside one of its pages.` The one-object `FindEmptySpace` of older builds fails with `First argument of FindEmptySpace must be the id of a page to search, or of a node to place next to`, and `TakeScreenshot(["document"])` fails; pass a page id.
- A property a page does not have (`Update(pageId, { x: 0 })`) is ignored with a warning.
- Add, rename, reorder, or delete a page only when the user asks.

In this skill's snippets `pageId` is the id of the page you work on, and `screenId` a top-level frame on it. `pageId="page"` stands for the id you read from `get_app_state`.

## Targeting a file (`uri`)

- Never point a write at a file the user did not name or that is not the active document. A wrong path can edit or create the wrong file.
- State the target in one sentence before the first write: *"Editing /abs/path/app.pen (the active document)."*
- What the app does with a path that is not the active document is not specified in the runtime docs. Treat it as unverified. Do not test it on a user's file.

## No document open

`get_app_state` returns an error when the app has no document, and the other tools fail with `Failed to access document "". A document needs to be open in the editor to perform this action.` `read_skill` is unavailable in that state on some builds.

1. Do not fall back to the CLI, and do not edit a `.pen` file with file tools. `.pen` files are encrypted; only the tools can read them.
2. Ask the user to open an existing `.pen` file or create one in the app (New > New File on the home screen), then to tell you when it is open. Exception: an agent that has desktop-control tools and the user's permission may do this itself (New > New File, Ctrl+Shift+N).
3. After they confirm, run the entry protocol again.
4. If the user names a new file path they want created, say that creating a file by passing a new `uri` is not documented, and ask them to create it in the app.

An error naming a missing connection (for example `transport not connected to app: desktop`) is a different case: the app is not running or the server was started for another app. Tell the user to open the pen.dev desktop app. See [`clients.md`](clients.md) for wiring.

## Recipes (all are `execute` snippets)

**Find raw hex on rendered nodes.** `resolveVariables` must stay off so bound values stay as `$name`:

```js
Get(screenId, n => typeof n.fill === "string" && n.fill[0] === "#" && Print(n.id, n.name, n.fill))
```

**Fix them in the same pass** by binding to the matching token; repeat for `stroke`:

```js
Get(screenId, n => n.fill === "#3E9D55" && Update(n.id, { fill: "$accent" }))
```

**Export deliverables.** For assets the user will ship or share, ask for the format when unstated and confirm the destination with the user first: `Export` writes files to disk. Comparison PNGs and image assets for a code build follow [`code-handoff.md`](code-handoff.md) instead.

**Library check.** Libraries are attached in the app (Libraries tab in the left sidebar), not through `execute`. See [`assets/examples/example-import-library.md`](../assets/examples/example-import-library.md).

### Component refs across files

A known documentation conflict. The runtime's component guide says a `ref` cannot point at a component in another file and that you must copy the component over. The product docs describe attached libraries whose components are placed from the Components tab and stay linked, and say that pasting a library component asks whether to import the library (link kept) or paste verbatim copies. Which of these holds for a `ref` created inside `execute` is not settled by either source. Probe it on a scratch document before relying on it: attach a library in the app, run the component inventory, and try one `Insert` of a `ref` to a library component id. If it fails, ask the user to place or paste the component into the document through the app, then inventory again. Report the result to the user; do not guess.

## Common failures

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Tool name not found | Calling a legacy name, or a client-prefixed name you guessed | Re-list tools; see [`legacy-tool-migration.md`](legacy-tool-migration.md) and [`clients.md`](clients.md) |
| `get_app_state` errors, no connection | App not running, or wrong server for the app | Ask the user to open the desktop app |
| `get_app_state` errors, no document | No document open | See [No document open](#no-document-open) |
| `ReferenceError` for a name from an earlier call | It was declared with `const` or `let`, or its call failed and was reverted | Rebind the id from the previous response, or re-find the node with `Get` |
| `Get` bounds disagree with the screenshot | A diagnostic error (seen on desktop 1.2.15) | Re-read once, compare with the picture, and report the discrepancy. Do not subtract an offset or rewrite a layout that renders correctly to satisfy a number |
| A warning about a slot or a missing flex parent that `Get` and the screenshot contradict | A false warning (seen on desktop 1.2.15) | Re-read once, compare with the screenshot, and report it. Do not rewrite a layout that renders correctly to silence the warning |

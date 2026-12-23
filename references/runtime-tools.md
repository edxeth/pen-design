# Pen runtime tools: notes and recipes

Pen's own docs (`read_skill`) and the live tool descriptions define the API, the schema, and every tool parameter, and the agent reads them on every task. This file holds only what they do not say: the opt-in tools, this skill's policies on top of the tools, behaviour observed in the running app, and recipes. If anything here disagrees with the connected server, trust the server and say so.

`.pen` files are JSON with a published schema ([the .pen format](https://docs.pen.dev/for-developers/the-pen-format)), but the server reports them as encrypted and edits go only through the tools.

## Entry protocol notes

The protocol itself is in `SKILL.md`. Around it:

- Tool names may carry a client prefix such as `mcp__pen__execute` or `pen_execute`; see [`clients.md`](clients.md).
- The document parameter is `uri`, a `file://` URI; builds before 1.2.22 called it `filePath` ([`legacy-tool-migration.md`](legacy-tool-migration.md)). Pass the name the live schema shows.
- `read_skill` refuses (`Failed to access document ""`) while the app has no active document, also after `execute` opened one by `uri` in the background. It accepts a `uri` argument that its schema does not list: `read_skill({ uri, path })` with the target's URI works (seen on desktop 2.0.1).
- Pen's chat-link rule (`[Title](#nodeId)` for a shared name) works only in Pen's own chat. In any other client, name frames and components in backticks exactly as the document names them.
- Cache nothing across app updates. Re-run the entry protocol when the app version changes or a call fails in a way the docs did not predict.

## What this skill adds to the tools

The tool descriptions are always visible; these are the policies and observations on top of them.

| Tool | Policy and observed behaviour |
|------|-------------------------------|
| `get_style` | For a greenfield design with no stated direction. Load an archetype only when it matches the direction you announced, treat its fonts and colours as reference values to commit through `SetVariables` (after `GetVariables`), and drop any default that conflicts with the user's direction. |
| `browser` | Imports a live page or checks a served build; for code builds see [`code-handoff.md`](code-handoff.md). |
| `open_document` | Listed by default from desktop 2.0.4. Opens or creates the file at a `file://` uri, and `execute` works on it at once. Create the folder first: a missing one fails with `ENOENT`. It moves the app's focus to that document; `execute` on an open document does not. Create a document only where the entry protocol says to (`SKILL.md` step 5, [No document open](#no-document-open)). |
| `close_document` | Listed by default from desktop 2.0.4. Close only documents you opened for the task, never one the user had open. `save` first, or leave the document open when the user has not agreed to a save: it normally refuses unsaved changes, but once closed a new, never-saved file right after an edit and lost that edit. |
| `save` | Desktop 2.0.3 wrote a scratch file within half a minute of `execute` calls, without any `save` (auto-save; the pen.dev changelog of Dec 10 names a setting that turns it off), so treat every edit as an edit to the user's file and be as sure of the target before `execute` as before `save`. With auto-save off, or before it has run, the edit is only in the app. Call `save` when the user asks or agrees. |

**Opt-in tools.** `start_task`, `spawn_agents`, and `open_canvas` are absent from the default list; the server lists each only when started with its flag (`-enable_start_task`, `-enable_spawn_agents`, `-enable_open_canvas`). Do not enable one on your own. `start_task` is entry protocol step 2. `open_canvas` is no way out of failure 2: on desktop 2.0.0 with no document open it answered, like `start_task`, that a document needs to be open in the editor, and with one open it answers "This chat already has a canvas". Pen's `SKILL.md` names `import_website` for hosts without the in-app browser; the 2.0.3 and 2.0.4 desktop servers do not list it, with or without the opt-in flags, so use it only when the live list shows it. On desktop 2.0.3 and 2.0.4 the schema of `start_task` requires `skills`, `direction`, `outline`, and `type`.

Older Pen releases exposed a larger tool set; their jobs moved inside `execute` ([`legacy-tool-migration.md`](legacy-tool-migration.md)).

## `execute` contract

- **Globals are kept per document and client name.** On desktop 2.0.4 every session of one client (all Pi sessions, for example) shares them within a document, so another agent's `screenId` can replace yours there. Other documents, and clients with another name, do not see them.
- **Rebind explicitly at the top of every follow-up call.** Copy the ids from the previous response's name-to-id mapping into the new snippet (`screenId="<returned id>"`), or re-find a node by a unique name with a `Get` visitor. Keep coordinates the same way (`pos={ x: 0, y: 0 }` with the real values). Do not pin a conversation id in the client's server arguments: that shares state between clients and changes the user's configuration.

## Parallel agents

Several agents can use one running app at the same time; each client session starts its own server process.

- **One file per agent.** Give each agent the full path of its own `.pen` file, and pass that `uri` in every call. On desktop 2.0.4, 450 rapid `execute` calls from three clients on three files all succeeded.
- **Avoid two agents in one file.** Of about 700 overlapping `execute` calls on one file, 1 to 2% failed with `Cannot destructure property 'context' of 'e'` and were not applied. If it must be one file, give each agent its own top-level frame, and handle that error as in [Common failures](#common-failures).

## Pages

`execute.md` documents pages. Observed on desktop 2.0.0 beyond it ([tested versions](../README.md#tested-versions)):

- A new document's first page is named "Page 1" in the app's language. A document from before 2.0.0 gets all its top-level nodes moved onto one page when 2.0.0 opens it, and is saved in the app's schema. Desktop 2.0.3 saves schema 2.28, which CLI 0.3.23 (schema 2.26) refuses to open. CLI 0.3.24 has schema 2.28 and opened a hand-written 2.28 file; a file saved by the app was not tried ([`pen-cli.md`](pen-cli.md)).
- `get_app_state` lists the pages under Canvas Editor and marks the active one with `[active]`. On desktop 2.0.3, with a document that `execute` had opened by `uri` as the only one, it listed just the open document, so read pages with `Pages()`.
- `Insert(document, <a frame>)` fails with `Only pages can be children of the document. Put it inside one of its pages.` The one-object `FindEmptySpace` of older builds fails with `First argument of FindEmptySpace must be the id of a page to search, or of a node to place next to`, and `TakeScreenshot(["document"])` fails; pass a page id.
- A property a page does not have (`Update(pageId, { x: 0 })`) is ignored with a warning.
- Add, rename, reorder, or delete a page only when the user asks.

In this skill's snippets `pageId` is the id of the page you work on, and `screenId` a top-level frame on it. `pageId="page"` stands for the id you read from `Pages()`.

## Targeting a file (`uri`)

- Never point a write at a file the user did not name or that is not the active document. A wrong path can edit or create the wrong file.
- State the target in one sentence before the first write: *"Editing /abs/path/app.pen (the active document)."*
- A call with the `uri` of an existing `.pen` file that is not open opens it in the running app, also while other documents are open; later calls and `save` act on that file (seen on desktop, 2026-12-07). A `uri` with no file on disk opens an in-memory document that `save` reports as saved but never writes. To create a file, use `open_document` where it is listed, else create an empty file first.

## No document open

`get_app_state` answers `No document is open` (an error on older builds), and `read_skill` and other document tools fail with `Failed to access document "". A document needs to be open in the editor to perform this action.` `read_skill` is unavailable in that state on some builds.

1. Do not fall back to the CLI, and do not edit a `.pen` file with file tools.
2. When the user named a file, pass its `file://` URI to `execute`: the app opens it (see [Targeting a file](#targeting-a-file-uri)).
3. When the user named none, use the project's `.pen` file (`git ls-files '*.pen'`, or `find` outside Git); with several, the one that fits the task. When none fits, create one next to them, else `docs/design/<topic>.pen`, with `open_document`, or as an empty file where that tool is not listed, and pass its URI. An empty file (`: > <path>`) becomes a valid document once `execute` has edited it and the app has saved: on `save`, or on desktop 2.0.3 through auto-save, which wrote it within half a minute of the edits.
4. Run the entry protocol again.

## App not reachable

`transport not connected to app: <name>` means the server cannot reach the socket of the app its `--app` argument names: `~/.pencil/socket/pencil-<name>.sock`, so `pencil-desktop.sock` for `--app desktop`. The server builds that file name from the argument (`pencil-%s.sock` in the Linux and macOS servers of 2.0.4). Any Pen build works, the stock app or another build, as long as it is the one that opens that socket.

- **App not running.** Start it detached from your shell and poll `get_app_state` for up to a minute. On Linux run the launcher the user starts Pen with, usually `pen-dev` (`setsid -f pen-dev >/dev/null 2>&1 < /dev/null`); on macOS run `open -a Pen` (`Pen.app`, or `Pencil.app` for older installs; `open` returns at once). Then open documents by `uri`; a file argument at start did not open the file on desktop 2.0.1.
- **A socket with another name appeared.** The launcher started a build that runs under another app name than the server's `--app`, for example `pencil-desktop-dev.sock` while the server waits for `pencil-desktop.sock`. Both are working Pen apps; they are only not wired to each other. Tell the user which socket appeared and which one the server waits for, and let them choose between starting the build the server names and changing the server's `--app` to the running build's name ([`clients.md`](clients.md)). Do not change the client's config on your own.
- **App running, socket file gone.** A second launch (`pen-dev <file>` while the app runs) deletes the socket file. Servers already connected keep working; every server started afterwards fails until the app restarts. Never launch the app while it runs; open files by `uri` instead. On macOS `open -a Pen` brings a running app to the front instead of starting a second one, so never start one with `open -n` or with the executable inside the bundle. To recover, stop the app hard (`pkill -9 -x pen` on Linux, `pkill -9 -x Pen` on macOS, the stock builds' process names) and start it again as above: a normal quit with unsaved changes opens a save dialog on the user's screen, while after a hard stop the app restores its tabs and unsaved changes from its backup (seen on desktop 2.0.1 on Linux, 2026-12-07).
- **Socket present.** Check the server wiring in [`clients.md`](clients.md).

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
| `get_app_state` errors, no connection | App not running, a second launch deleted its socket, a build with another app name running, or wrong server for the app | See [App not reachable](#app-not-reachable) |
| `get_app_state` errors, no document | No document open | See [No document open](#no-document-open) |
| `STOP. Do not continue. The user's pen.dev plan usage limit has been reached...` | The pen.dev plan's MCP usage limit for the billing period (seen on desktop 2.0.4 from `read_skill`, while `get_app_state` and `open_document` still worked, and on CLI 0.3.24) | Tell the user that the plan limit blocks design work and stop. Do not retry, and do not edit the `.pen` file another way |
| `Cannot destructure property 'context' of 'e' as it is undefined` from `execute` | Another client edited the same document at that moment; the call was not applied (desktop 2.0.4) | Check with `Get` that nothing landed, then send the same call again |
| `ReferenceError` for a name from an earlier call | It was declared with `const` or `let`, its call failed and was reverted, or the document was closed since | Rebind the id from the previous response, or re-find the node with `Get` |
| `Get` bounds disagree with the screenshot | A diagnostic error (seen on desktop 1.2.15) | Re-read once, compare with the picture, and report the discrepancy. Do not subtract an offset or rewrite a layout that renders correctly to satisfy a number |
| A warning about a slot or a missing flex parent that `Get` and the screenshot contradict | A false warning (seen on desktop 1.2.15) | Re-read once, compare with the screenshot, and report it. Do not rewrite a layout that renders correctly to silence the warning |

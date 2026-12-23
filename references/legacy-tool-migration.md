# Legacy tool migration (explanation only)

**This file is a migration explanation. It deliberately names tools that the current desktop build does not expose. Nothing here is a call you should make, except where a row says the live list shows the tool again.** Use it when you meet an older prompt, a saved snippet, a teammate's note, or a doc written for the earlier Pen/Pencil MCP surface, and need to translate it.

Older Pen releases exposed a set of separate tools; current builds moved their jobs into `execute` functions. The live tool list and `execute.md` give the current side of every row; see [`runtime-tools.md`](runtime-tools.md).

## Tool mapping

| Older tool | Now |
|------------|-----|
| `get_editor_state` | `get_app_state()` for the document and essentials, `Selection()` and `Pages()` inside `execute` for the selection and the pages. `read_skill()` replaces the old "load the schema once" step |
| `get_guidelines` (guides) | `read_skill({ path: "guide/<name>.md" })`, for example `guide/web-app.md`, `guide/design-system.md` |
| `get_guidelines` (styles) | `get_style()`, `get_style({ name })`, `get_style({ name, params })` |
| `batch_design` | `execute` with a JavaScript snippet (the document parameter was `filePath` before 1.2.22, `uri` since). Same function names (`Insert`, `Copy`, `Update`, `Replace`, `Move`, `Delete`). Single-letter aliases never existed |
| `batch_get` | `Get(path, options)` or `Get(visitor)` inside `execute`, printed with `Print` |
| `get_variables` | `Print(GetVariables())` |
| `set_variables` | `SetVariables({ name: { type, value } })`, merge by default |
| `snapshot_layout` | `Get(id, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""))` |
| `get_screenshot` | `TakeScreenshot([id])`, at the end of the same `execute` call |
| `find_empty_space_on_canvas` | `FindEmptySpace` inside `execute`; its one-object form `FindEmptySpace({ width, height, nodeId })` is that of builds before desktop 2.0.0 and of CLI 0.3.19; CLI 0.3.23 takes the page or node id first, like the desktop |
| `search_all_unique_properties` | A `Get` visitor that collects values, for example every raw hex fill |
| `replace_all_matching_properties` | A `Get` visitor that calls `Update` on matches |
| `export_nodes`, `export_html` | `Export` inside `execute`, with image and HTML formats |
| `open_document` | Absent from the desktop server up to 2.0.3; desktop 2.0.4 lists it by default ([`runtime-tools.md`](runtime-tools.md)). Follow the entry protocol in `SKILL.md`: pass the target's `uri` to `execute` |

## Behavior differences worth knowing

- **The document parameter is required.** Older notes said it was ignored and that only one document could be active. Do not rely on either claim. See "Targeting a file" in [`runtime-tools.md`](runtime-tools.md).
- **Globals.** Older notes said unkeyworded assignment keeps values between calls. On desktop 1.2.15 it did not; on 2.0.0 and later it does, but agents in the same document can share the scope ([`runtime-tools.md`](runtime-tools.md#execute-contract)). Either way, rebind ids from the previous response in every call.
- **Tokens:** the old `Update("document", { themes })` step never worked as a way to declare axes. Themed values passed to `SetVariables` register axes automatically.
- **Imports:** the old advice to edit the document JSON by hand is wrong for this build: `.pen` files are encrypted and only the tools can read them. Attach libraries in the app.
- **Property names changed.** Translate them with the table in [`execute-cheatsheet.md`](execute-cheatsheet.md#translating-older-snippets).
- **Export HTML and variables:** older notes said one MCP server had `export_html` and the other `set_variables`. Both are now `execute` functions on the desktop server.

## CLI naming

The canonical package and command are `@pen.dev/cli` and `pen`. The older `@pencil.dev/cli` package and `pencil` command, the `PENCIL_CLI_KEY` variable, and the `~/.pencil/` config directory are legacy names. The CLI today reads `PEN_CLI_KEY` and `PEN_AGENT_API_KEY`, and still stores its session under `~/.pencil/`. Details: [`pen-cli.md`](pen-cli.md).

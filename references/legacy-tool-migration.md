# Legacy tool migration (explanation only)

**This file is a migration explanation. It deliberately names tools that the current desktop build does not expose. Nothing here is a call you should make.** Use it when you meet an older prompt, a saved snippet, a teammate's note, or a doc written for the earlier Pen/Pencil MCP surface, and need to translate it.

Older Pen releases exposed a set of separate tools. The 1.2.x desktop build exposes `get_app_state`, `read_skill`, `execute`, `get_style`, and `browser`, and moved the rest into `execute` functions. Always confirm against the live tool list; see [`runtime-tools.md`](runtime-tools.md).

## Tool mapping

| Older tool | Now |
|------------|-----|
| `get_editor_state` | `get_app_state()` for the document, selection, and essentials. `read_skill()` replaces the old "load the schema once" step |
| `get_guidelines` (guides) | `read_skill({ path: "guide/<name>.md" })`, for example `guide/web-app.md`, `guide/design-system.md` |
| `get_guidelines` (styles) | `get_style()`, `get_style({ name })`, `get_style({ name, params })` |
| `batch_design` | `execute({ uri, input })` (`filePath` before 1.2.22). Same function names (`Insert`, `Copy`, `Update`, `Replace`, `Move`, `Delete`), plus plain JavaScript. Single-letter aliases never existed |
| `batch_get` | `Get(path, options)` or `Get(visitor)` inside `execute`, printed with `Print` |
| `get_variables` | `Print(GetVariables())` |
| `set_variables` | `SetVariables({ name: { type, value } })`, merge by default |
| `snapshot_layout` | `Get(id, (n, c) => Print(n.name, c.bounds.width, c.bounds.height, c.problems || ""))` |
| `get_screenshot` | `TakeScreenshot([id])`, at the end of the same `execute` call |
| `find_empty_space_on_canvas` | `FindEmptySpace(nodeId, { width, height, direction, padding })` from desktop 2.0.0, where `nodeId` is a page or a top-level node; `FindEmptySpace({ width, height, direction, padding, nodeId })` on builds before 2.0.0 and on CLI 0.3.19 |
| `search_all_unique_properties` | A `Get` visitor that collects values, for example every raw hex fill |
| `replace_all_matching_properties` | A `Get` visitor that calls `Update` on matches |
| `export_nodes`, `export_html` | `Export(nodeIds, format, outputPath)`; formats include `png`, `jpeg`, `webp`, `pdf`, `svg`, `html-tailwind`, `html-css` |
| `open_document` | Never existed on the desktop server. The user opens or creates the file in the app |

## Behavior differences worth knowing

- **The document parameter is required** on `execute` and `browser`: `uri` (a `file://` URI) from 1.2.22, `filePath` before. Older notes said it was ignored and that only one document could be active. Do not rely on either claim. See "Targeting a file" in [`runtime-tools.md`](runtime-tools.md).
- **Ids are app-generated.** Never set `id` on new nodes.
- **Each `execute` call has its own scope.** Older notes said unkeyworded assignment keeps values between calls. That did not hold on desktop 1.2.15 through a normal client, so rebind ids from the previous response in every call.
- **Failed snippets are patched, not resent.** Use `editId` + `edits`.
- **Tokens:** the old `Update("document", { themes })` step never worked as a way to declare axes. Themed values passed to `SetVariables` register axes automatically.
- **Imports:** the old advice to edit the document JSON by hand is wrong for this build: `.pen` files are encrypted and only the tools can read them. Attach libraries in the app.
- **Property names changed.** See the table in [`execute-cheatsheet.md`](execute-cheatsheet.md): `icon_font` became `icon`, stroke objects became `stroke` + `strokeWidth`, `solid_color` fills became plain color strings.
- **Export HTML and variables:** older notes said one MCP server had `export_html` and the other `set_variables`. Both are now `execute` functions on the desktop server.

## CLI naming

The canonical package and command are `@pen.dev/cli` and `pen`. The older `@pencil.dev/cli` package and `pencil` command, the `PENCIL_CLI_KEY` variable, and the `~/.pencil/` config directory are legacy names. The CLI today reads `PEN_CLI_KEY` and `PEN_AGENT_API_KEY`, and still stores its session under `~/.pencil/`. Details: [`pen-cli.md`](pen-cli.md).

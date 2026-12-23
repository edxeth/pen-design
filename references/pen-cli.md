# `@pen.dev/cli` reference (headless use)

The CLI runs the Pen editor engine without a GUI. Use it only when the user asks for headless work or the context is unambiguously headless (CI, scripted batch, bulk export). The installed `pen --help` and `pen interactive --help` are authoritative for commands, flags, and environment variables; this file records what they do not say, as of CLI 0.3.26 ([tested versions](../README.md#tested-versions)). Online docs: <https://docs.pen.dev/for-developers/pen-cli>.

Canonical names are the package `@pen.dev/cli` and the command `pen`. The older `@pencil.dev/cli` package and `pencil` command are legacy aliases.

## No silent fallback

This skill's default is live editing in the desktop app, where the user watches the canvas. When the desktop server is unreachable, **stop and tell the user**. Do not start the CLI on your own. Reasons:

1. The user expects to see changes in the editor they have open. A headless run is invisible to them.
2. The CLI uses its own credentials (a stored session or API keys) and may bill an AI provider. Never log in, set keys, or start generation unprompted.
3. A CLI run writes a file. The open document does not update, and reconciling the two later is error-prone.

If the user explicitly directs you to the CLI ("run pen with --in and --out"), follow them. The rule is "no automatic fallback", not "never use it". Never run `pen login`, `pen codex-login`, or any prompt-driven agent run (`--prompt`) without an explicit request, because they authenticate or spend money.

## When CLI vs desktop

| Situation | Use | Why |
|-----------|-----|-----|
| The user is editing live in the desktop app | Desktop server (`execute`) | Live sync and screenshots after each chunk |
| Interactive design session | Desktop server | The CLI is invisible and one-shot |
| CI job, no desktop app | CLI | No GUI available |
| Batch of files | CLI, one `pen` command per file | `--tasks` stopped after the first successful task on an earlier CLI (not rechecked on 0.3.23 or later) |
| Bulk export to PNG, JPEG, WEBP, PDF, SVG | CLI `--export` | Writes files directly |
| "Design this without opening the editor" | CLI | Explicit headless intent |
| Human in the loop but wants headless | Ask first | The CLI needs credentials and writes elsewhere |

## Install and requirements

- Node.js 22.19 or newer. Do not install the CLI on the user's machine unless asked.
- Check: `pen version`.

## Authentication

`pen --help` lists the methods and their precedence. Beyond it: `pen login` stores its session in `~/.pencil/session-cli.json`, and provider keys such as `GEMINI_API_KEY` and `XAI_API_KEY` (from the package README) serve Pi providers. Keys belong in the environment or CI secrets, never in files in the repo.

Headless Pen tools are subject to the user's pen.dev plan limits. With a free plan that had used its MCP days for the billing period, every `execute` call on CLI 0.3.24 and 0.3.26, and `read_skill` on 0.3.24, failed with `Error: STOP. Do not continue. The user's pen.dev plan usage limit has been reached...` while `save()` still wrote the file. Tell the user and stop the headless work; do not edit the `.pen` file another way.

## Agent mode

One-shot AI generation: `pen --in input.pen --out output.pen --prompt "..."`. Flags are in `pen --help`. What it does not say:

- `--tasks` exited after the first successful task on an earlier CLI (not rechecked on 0.3.23 or later), so run one command per task.
- `--prompt-file` attaches an image or a text file to the prompt; it is not the prompt text. `--export` takes a file path, not a format name: the format comes from `--export-type` (`png` by default), not from the file's extension, so `--export hero.jpg` alone writes a PNG. `--export-node <id>` picks the node or page to export (default: the first page with content). A failed export prints `Failed to export: ...` and ends the command with exit status 1 (seen with an unknown node id).
- `pen --in design.pen --export design.png --export-scale 2` exports without a prompt.
- The parser can silently ignore flags it does not know, so confirm every flag against `pen --help` before relying on it. `--export-dir`, `--temperature`, `--parallel`, and `--debug` are not supported.

## Interactive mode

```bash
pen interactive --app <name> [--in <file.pen>]      # connect to a running pen.dev app, for example "desktop"
pen interactive --in <file.pen> [--out <file.pen>]  # headless: edit a file with no app
pen interactive --out <file.pen>                    # headless, on an empty canvas
```

Without `--out`, `save()` writes to the `--in` file itself. Pass `--out` when the input must stay as it is.

`pen interactive --help` documents the shell, its helpers, and its tool calls. `pen interactive --app desktop --in <file>` does not switch the document the desktop app has open; trust `get_app_state` for the true active document.

**CLI 0.3.23 runs the page API; CLI 0.3.24 also has the desktop's schema.** On CLI 0.3.23, `Pages()`, `Selection()`, `FindEmptySpace(pageId, { width, height })`, a frame inserted into a page, `TakeScreenshot` with `"detail"`, and `ReadAsset`, `WriteAsset`, and `EditAsset` work headless as `execute.md` describes, and the forms of before desktop 2.0.0 fail with the desktop's errors (run on a scratch file). The docs of CLI 0.3.24 and 0.3.26 describe the same API, but no `execute` call ran on either (see the plan limit under Authentication). CLI 0.3.19 and older still run the earlier API: one-object `FindEmptySpace`, no pages, frames inserted into `document`. CLI 0.3.26 has schema 2.28 too, like desktop 2.0.6. CLI 0.3.24 has it, like desktop 2.0.3 and 2.0.4: its bundled docs give the `glass` effect and a `width`, `height`, and text `content` that take no variable, it saves 2.28, and it opened a hand-written 2.28 file with a page and a frame without an error and saved both nodes back (headless, with `save()` only; whether the frame's properties survived, and a file saved by the desktop app, were not checked). CLI 0.3.23 (schema 2.26) rejects `effect: { type: "glass" }`, and it refuses to open a 2.28 file with `Document is not valid: /version - expected "2.26", got "2.28"`, `Unsupported file format: 2.28`, and `Failed to open document` (run on a copy of a scratch file saved by the 2.0.3 app). When a headless run stops at start with this error, tell the user that the CLI is older than the file's schema, and do not work around it. CLI 0.3.19 was worse: on a 2.26 file it opened an empty document instead, and a save over the original would have lost the design.

The CLI's own packaged `SKILL.md` recommends the CLI as the first choice for agents. This skill's default is different on purpose: when the user is working in the desktop app, edit live there. Use the CLI's guidance only inside an explicitly headless task.

## CI example

```yaml
- run: npm install -g @pen.dev/cli
- run: pen --in design/hero-template.pen --out design/out/hero.pen --prompt "Generate a hero for ${{ github.head_ref }}" --export design/exports/hero.png --export-scale 2
  env:
    PEN_CLI_KEY: ${{ secrets.PEN_CLI_KEY }}
```

Add `PEN_AGENT_API_KEY` or `ANTHROPIC_API_KEY` as a secret when the run uses a provider that needs one.

## Limits of headless use

- No live editor sync: a CLI run does not update the desktop app's open document.
- Exports render the file's declared themes and sizes, not what the user currently sees on screen.
- Two runs on the same `.pen` race. The second overwrites the first.
- Generation is one-shot. Iteration means running again.
- Headless work has no canvas the user can watch, so the screenshot-after-each-chunk cadence of this skill does not apply.

## See also

- [`runtime-tools.md`](runtime-tools.md): the desktop server's tools and the entry protocol.
- [`legacy-tool-migration.md`](legacy-tool-migration.md): old CLI and tool names.
- [Pen docs](https://docs.pen.dev).

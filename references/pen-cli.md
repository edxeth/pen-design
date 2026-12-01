# `@pen.dev/cli` reference (headless use)

The CLI runs the Pen editor engine without a GUI. Use it only when the user asks for headless work or the context is unambiguously headless (CI, scripted batch, bulk export). The installed `pen --help` and `pen interactive --help` are authoritative; this file is a map of the surface as of CLI 0.3.19 (the version this skill release was checked against; see [tested versions](../README.md#tested-versions)). Online docs: <https://docs.pen.dev/for-developers/pen-cli>.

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
| Batch of files | CLI, one `pen` command per file | `--tasks` currently stops after the first successful task |
| Bulk export to PNG, JPEG, WEBP, PDF, SVG | CLI `--export` | Writes files directly |
| "Design this without opening the editor" | CLI | Explicit headless intent |
| Human in the loop but wants headless | Ask first | The CLI needs credentials and writes elsewhere |

## Install and requirements

- Node.js 22.19 or newer.
- `npm install -g @pen.dev/cli`, or the equivalent with another package manager. Do not install it on the user's machine unless asked.
- Check: `pen version`.

## Authentication

| Method | Use |
|--------|-----|
| `pen login` | Interactive (browser, email + password, or email + OTP). Stores a session in `~/.pencil/session-cli.json` |
| `PEN_CLI_KEY` | CI/CD key scoped to an organization. Takes precedence over a stored session |
| `PEN_AGENT_API_KEY` | Key for the selected agent. Takes precedence |
| `ANTHROPIC_API_KEY` | Anthropic key for Claude agents |
| `pen codex-login` / `pen codex-logout` | ChatGPT sign-in for `--agent codex` or `gpt-*` models |
| `pen status` | Show the auth method and account |

Other environment variables from `pen --help`: `PEN_API_BASE`, `PEN_WEB_BASE`, `PEN_CURSOR_HTTP1`, `DEBUG`; the README adds provider keys such as `GEMINI_API_KEY` and `XAI_API_KEY` for Pi providers. Keys belong in the environment or CI secrets, never in files in the repo.

## Agent mode

One-shot AI generation. Input file in, output file out.

```bash
pen --in input.pen --out output.pen --prompt "Add a pricing section below the hero"
```

| Flag | Purpose |
|------|---------|
| `--in`, `-i <path>` | Input `.pen` file. Optional; an empty canvas is used when omitted |
| `--out`, `-o <path>` | Output `.pen` path. Required unless only exporting |
| `--prompt`, `-p <text>` | Instruction for the agent |
| `--prompt-file`, `-f <path>` | Attach an image (png, jpeg, gif, webp) or text file to the prompt. Repeatable. It is not the prompt text |
| `--library`, `-l <path>` | Import a `.lib.pen` library before the run: a path, a `file://` URI, or a built-in library such as `pencil:shadcn.lib.pen`. Repeatable |
| `--agent <type>` | `claude` (default), `codex`, or a Pi provider such as `google`, `xai`, `openrouter`, used when `--model` is omitted (`gemini` is no longer listed) |
| `--model`, `-m <id>` | Model id; the agent is inferred. `--list-models` (for example `pen --list-models --agent claude`) lists models and exits |
| `--custom`, `-c` | Use a custom Claude model config |
| `--effort <level>` | Reasoning effort |
| `--usage <path>` | Write token usage and cost to JSON |
| `--repo`, `-C <path>` | Local folder used as the agent's working directory |
| `--workspace <slug>` | Select the cloud workspace; `--list-workspaces` lists them |
| `--tasks`, `-t <path>` | JSON tasks file `{ "tasks": [ { "in", "out", "prompt" } ] }`. Currently exits after the first successful task, so use one command per task |
| `--export`, `-e <path>` | Export an image of the result to this file path (not a format name) |
| `--export-scale <n>` | Scale factor, default 1 |
| `--export-type <type>` | `png` (default), `jpeg`, `webp`, `pdf`, `svg` |
| `--preview-output <path>`, `--enable-preview` | Save a preview PNG after each design change |
| `--verbose`, `-v`, `--verbose-mcp`, `--max-failed-calls <n>` | Diagnostics and a failure cap |

`pen --in design.pen --export design.png --export-scale 2` exports without a prompt. The parser can silently ignore flags it does not know, so confirm every flag against `pen --help` before relying on it. Do not pass `--export-dir`, `--temperature`, `--parallel`, or `--debug`; they are not supported.

## Interactive mode

```bash
pen interactive --app <name> [--in <file.pen>]      # connect to a running pen.dev app, for example "desktop"
pen interactive --out <file.pen> [--in <file.pen>]  # headless: edit a file with no app
```

The shell calls the same tools as the desktop server with JavaScript-style arguments:

```text
pen > read_skill()
pen > read_skill({ path: "pen-schema.md" })
pen > read_skill({ path: "execute.md" })
pen > get_app_state()
pen > execute({ input: 'Get(n=>n.reusable&&Print(n.id,n.name))' })
pen > save()
```

The file path is injected automatically. Shell helpers: `save()`, `exit()`, `import_library({ path })`, `remove_library({ id })`, `list_libraries()`. `pen interactive --app desktop --in <file>` does not switch the document the desktop app has open; trust `get_app_state` for the true active document.

**CLI 0.3.19 runs the API of before desktop 2.0.0.** Its bundled docs are schema 2.25 and its engine has no pages: `Pages` is not defined, `FindEmptySpace` takes one object (`FindEmptySpace({ width, height, nodeId })`) and rejects the 2.0.0 form with `FindEmptySpace expects an object with width and height properties!`, and a top-level frame is inserted into `document`, or into the `parentId` that `FindEmptySpace` returns when it returns one (the first three run headless on a scratch file). The snippets in this skill use the desktop 2.0.0 forms, so translate them for a headless run, and read `execute.md` from the CLI itself first. CLI 0.3.19 cannot read a document saved by desktop 2.0.0: it reports `Document is not valid: /version - expected "2.25", got "2.26"` and `Unsupported file format: 2.26`, then opens an empty document instead (run on a scratch copy). Desktop 2.0.0 saves every document it opens as 2.26, so do not run CLI 0.3.19 on a file the 2.0.0 app has saved: it would work on an empty document, and a save over the original would lose the design.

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

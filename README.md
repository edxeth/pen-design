# pen-design

Design and edit UI in pen.dev (`.pen`) files through the pen.dev desktop app's MCP server. Pen was formerly Pencil. This skill was called `pencil-design` until v1.0.1 and is `pen-design` from v2.0.0.

The skill is environment-agnostic: it works on Linux and macOS and in any agent client that speaks MCP. It teaches the design process, taste, and review discipline, and it reads the live tool list and runtime docs from the connected app instead of freezing them.

## Install

```bash
npx skills add edxeth/pen-design
```

Works with any agent on [skills.sh](https://skills.sh).

## Connect the desktop app

The agent needs the pen.dev desktop app running and its MCP server registered as a stdio server. `scripts/pen-server.sh` finds the app's bundled server on Linux (packaged install, tarball, running AppImage) and macOS (`Pen.app`, legacy `Pencil.app`). Set `PEN_MCP_SERVER` to the server binary to use a custom location or to choose between several installs. Client-specific setup (Pi and its two MCP implementations, Codex, Claude Code) is in [`references/clients.md`](references/clients.md).

## Tested versions

This is the one place that records which software versions this skill release was tested against. Other documents link here instead of repeating it.

**Current baseline (unreleased, after skill v2.5.0)**

| Component | Baseline version | What was verified |
|-----------|----------------|-------------------|
| pen.dev desktop app | [2.0.6](https://github.com/highagency/pen-desktop-releases/releases/tag/v2.0.6) | Live, with the MCP server of the official Linux x86_64 release over stdio, no app running: `tools/list` (the same 9 default tools as 2.0.4), the same list with the three opt-in flags (12 tools, no `import_website`), the schemas of the opt-in tools (`start_task` still requires `skills`, `direction`, `outline`, and `type`), and the flag names of the server's `-help` (the same as 2.0.4). Static: the bundled runtime docs, equal to CLI 0.3.26's and diffed whole against CLI 0.3.24's (schema still 2.28; `guide/design-system.md` removed, its content now in `guide/components.md`; `guide/code.md` and `guide/tailwind.md` rewritten); the pen.dev changelog, which stops at 2.0.2 (Dec 10); Discord #🚀announcements, which names nothing after 2.0.3. Not run: everything that needs the running 2.0.6 app, so `execute`, `save`, `open_document`, `close_document`, `read_skill`, `get_style`, `browser`, `comments`, `start_task`, `open_canvas`, `spawn_agents`, and `Generate`; library `ref`s with an alias prefix, inserting into a slot, `Generate("icons")`, and the dropping of text decoration are from the docs only. `get_app_state` was not run either. The behaviour that this skill records as seen on 2.0.4 and older was not rechecked; the 2.0.4 notes on parallel agents, globals, `open_document`, and `close_document` come from a build that runs under another app name, not from the official release. |
| `@pen.dev/cli` (optional) | [0.3.26](https://www.npmjs.com/package/@pen.dev/cli/v/0.3.26) | Live, headless with `pen interactive` on a scratch file: `save()` writes schema 2.28; every `execute` call failed with the pen.dev plan's usage-limit error (a free plan past its MCP days for the billing period); `pen version`. Static: the npm tarball's bundled runtime docs, diffed whole against 0.3.24's. Not run, because of that limit: every `execute` check on 0.3.24 and 0.3.26, and `read_skill` on 0.3.26. The 0.3.23 runs recorded in `references/pen-cli.md` stand. Also not run: opening an existing file, prompt-driven generation (`--prompt`), `--tasks`, `--app desktop`, `--export`, and the library commands of the shell. |
| pen.dev desktop app, app handling | 2.0.1, Linux x86_64 only | Live on a Hyprland desktop, on its own MCP server over stdio and with a real agent (Opus, 18 scenarios: app closed, open with no document, another document active, the named file open in the background or active, socket file deleted, each with a named, a named-but-missing and an unnamed target): opening a document by `uri`, an empty file becoming a document, a second launch deleting the socket, a hard stop restoring unsaved changes, `read_skill` taking `uri`. Not tested on macOS or Windows. |

The v2.5.0 baseline was desktop 2.0.4 with CLI 0.3.24, and the v2.4.0 baseline desktop 2.0.3 with CLI 0.3.23. Earlier baselines are recorded in [`CHANGELOG.md`](CHANGELOG.md).
The CLI requires Node.js 22.19 or newer; the local checks used Node.js 26.12.1. This is a runtime requirement, not a claim that every supported Node version was tested. The default desktop MCP workflow needs neither Node.js nor the CLI package.

Platform coverage:

- The MCP server resolver supports Linux and macOS. Linux x86_64 was run against a real install. Linux aarch64 and macOS (arm64, x86_64) are covered by filesystem fixtures only. No real macOS machine was used. The macOS launch and recovery steps in `references/runtime-tools.md` (`open -a Pen`, the process name `Pen`, the socket name) come from the official 2.0.4 macOS release (`Pen.app` and its bundled server), not from a run on a Mac.
- The visual agent evals in `evals/` were not run for this release.

This table is a tested baseline, not a promise about other versions. Other versions may work. The skill reads the live tool list and runtime docs on every task, so small differences should show up as discovery results rather than silent failures. The skill never installs, upgrades, or downgrades Pen or the CLI by itself.

**Check your versions**

- Desktop app: the version of your installed app (for example your package manager's record, or the release you downloaded). `get_app_state` and the tool list show what the connected server exposes.
- CLI: `pen version`.
- Runtime contract: `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })` return the documentation of the version you are connected to. Use those docs to inspect the installed API, and reconcile them with the observed-behavior notes in `references/runtime-tools.md`.

**Older versions:** desktop builds before 2.0.0 have no pages, and older ones expose a different tool set ([`references/legacy-tool-migration.md`](references/legacy-tool-migration.md)). The old `@pencil.dev/cli` package is deprecated; the optional CLI baseline uses `@pen.dev/cli`.

**If your versions differ from the baseline**

1. Compare the live tool list and runtime docs with `references/runtime-tools.md` and `references/execute-cheatsheet.md`.
2. Back up your designs before any large edit.
3. Do not install a different Pen or CLI version without explicit approval from the user who owns the machine. If you want to reproduce the baseline, use the exact links above.

## Verify

```bash
sh tests/run.sh
```

Runs the resolver tests and the static document checks. Details and limits are in [`tests/README.md`](tests/README.md). The visual agent evals in [`evals/`](evals/README.md) are separate: they need a live agent session and a human reviewing the result in the app.

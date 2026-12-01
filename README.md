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

**Baseline after v2.2.0 (unreleased)**

| Component | Baseline version | What was verified |
|-----------|----------------|-------------------|
| pen.dev desktop app | [2.0.0](https://github.com/highagency/pen-desktop-releases/releases/tag/v2.0.0) | Live, with the installed Linux x86_64 build (AUR `pen-dev-bin` 2.0.0-1) and its MCP server over stdio: `tools/list` (7 tools: `browser`, `comments`, `execute`, `get_app_state`, `get_style`, `read_skill`, `save`), the same list with the three opt-in flags (10 tools), every tool's schema, and the server's `-help`; and in an isolated instance with a throwaway profile, on a scratch document made by CLI 0.3.19 and opened by the app: `Pages()`, `FindEmptySpace` with a page id and with a top-level frame, the errors of the older `FindEmptySpace` form and of a frame inserted into `document`, a page added, renamed, moved, copied, and deleted, `c.page` in a `Get` visitor, `TakeScreenshot` of a page, of an empty page, and of `"document"`, globals across calls, `save` (the file is schema 2.26), and `comments` `list` (no threads); and in the app with its normal profile, signed out, on a scratch document: `get_app_state` (pages with `[active]`, and `Generate` listed as unavailable under `Capabilities`), `read_skill`, and one `execute` call that added a text node. Static: the bundled runtime docs, diffed against CLI 0.3.19's; the app's code for the migration of older documents onto one page, and the 8-image limit of `comments`; the pen.dev changelog of Nov 30. Not run: `open_canvas` and `start_task` (each answered that a document needs to be open in the editor), `get_style`, `browser`, `Generate`, `spawn_agents`, and `comments` beyond `list`; a document created in the app itself. |
| `@pen.dev/cli` (optional) | [0.3.19](https://www.npmjs.com/package/@pen.dev/cli/v/0.3.19) | Unchanged version. Run headless with `pen interactive --out` on an unsaved scratch file: `Pages` is not defined, `FindEmptySpace({ width, height })` works, `FindEmptySpace("page", { ... })` is rejected, and a frame inserts into `document`, so the CLI runs the API of before desktop 2.0.0 (schema 2.25). On a scratch copy saved by desktop 2.0.0 it reports `Unsupported file format: 2.26` and opens an empty document. Static: the npm tarball's bundled runtime docs. Not run: prompt-driven generation (`--prompt`). |

The v2.2.0 baseline was desktop 1.2.27 and CLI 0.3.19, with the same bundled runtime docs in both: a live run in the app (tool list of 6 tools, `get_app_state`, and on a scratch document variants, `variant` switching, `strokeDash`, and a relative `browser` url) and the same node checks headless. The v2.1.0 baseline was desktop 1.2.23 (static inspection plus a live `get_app_state` and the `save` and `execute` schemas) and CLI 0.3.16 (static inspection of the tarball). The v2.0.0 baseline was a live MCP run on desktop 1.2.15 (tool list, `get_app_state`, `read_skill`, `execute`) and CLI 0.3.10.
The CLI requires Node.js 22.19 or newer; the local checks used Node.js 26.12.1. This is a runtime requirement, not a claim that every supported Node version was tested. The default desktop MCP workflow needs neither Node.js nor the CLI package.

Platform coverage:

- The MCP server resolver supports Linux and macOS. Linux x86_64 was run against a real install. Linux aarch64 and macOS (arm64, x86_64) are covered by filesystem fixtures only. No real macOS machine was used.
- The visual agent evals in `evals/` were not run for this release.

This table is a tested baseline, not a promise about other versions. Other versions may work. The skill reads the live tool list and runtime docs on every task, so small differences should show up as discovery results rather than silent failures. The skill never installs, upgrades, or downgrades Pen or the CLI by itself.

**Check your versions**

- Desktop app: the version of your installed app (for example your package manager's record, or the release you downloaded). `get_app_state` and the tool list show what the connected server exposes.
- CLI: `pen version`.
- Runtime contract: `read_skill()`, `read_skill({ path: "pen-schema.md" })`, and `read_skill({ path: "execute.md" })` return the documentation of the version you are connected to. Use those docs to inspect the installed API, and reconcile them with the observed-behavior notes in `references/runtime-tools.md`.

**Known older-version mismatch:** Desktop 1.2.1 exposed the legacy nine-tool API, not the API used by this release. Use the desktop baselines above for a reproducible setup. A different 1.2.x version is not automatically compatible. The old `@pencil.dev/cli` package is deprecated; the optional CLI baseline uses `@pen.dev/cli`.

**If your versions differ from the baseline**

1. Compare the live tool list and runtime docs with `references/runtime-tools.md` and `references/execute-cheatsheet.md`.
2. Back up your designs before any large edit.
3. Do not install a different Pen or CLI version without explicit approval from the user who owns the machine. If you want to reproduce the baseline, use the exact links above.

## Verify

```bash
sh tests/run.sh
```

Runs the resolver tests and the static document checks. Details and limits are in [`tests/README.md`](tests/README.md). The visual agent evals in [`evals/`](evals/README.md) are separate: they need a live agent session and a human reviewing the result in the app.

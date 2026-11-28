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

**Baseline after v2.1.0 (unreleased)**

| Component | Baseline version | What was verified |
|-----------|----------------|-------------------|
| pen.dev desktop app | [1.2.27](https://github.com/highagency/pen-desktop-releases/releases/tag/v1.2.27) | Live, with the running Linux x86_64 tarball build and its MCP server over stdio: `tools/list` (6 tools: `browser`, `execute`, `get_app_state`, `get_style`, `read_skill`, `save`), `get_app_state`, and on an unsaved scratch document a `variants` node with two axes and two variants, a `ref` with `variant`, a switch with `Update`, `strokeDash` on a frame (also screenshotted), and a `browser` node with a relative `url` (resolved against the document's folder), each read back with `Get`, then deleted; `save` was not called. Static: the bundled runtime docs (identical to CLI 0.3.19's) and the server's `-help`. Not run: `Generate`, `browser` page actions beyond one CDP read, `start_task`, `open_canvas`, `spawn_agents`. 1.2.27 has no release notes; the 1.2.24 to 1.2.26 changes come from the pen.dev changelog of Nov 24. |
| `@pen.dev/cli` (optional) | [0.3.19](https://www.npmjs.com/package/@pen.dev/cli/v/0.3.19) | Run: `pen version`, `pen --help`, and `pen interactive --help` (help text identical to 0.3.16's), and the same five node checks headless with `pen interactive --out` on an unsaved scratch file (the relative `url` read back, not loaded). Static: the npm tarball's bundled runtime docs, diffed against 0.3.16. Prompt-driven generation (`--prompt`) was **not** run. |

The v2.1.0 baseline was desktop 1.2.23 (static inspection plus a live `get_app_state` and the `save` and `execute` schemas) and CLI 0.3.16 (static inspection of the tarball). The v2.0.0 baseline was a live MCP run on desktop 1.2.15 (tool list, `get_app_state`, `read_skill`, `execute`) and CLI 0.3.10.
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

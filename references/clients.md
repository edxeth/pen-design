# Wiring the Pen MCP server into your agent client

The skill itself is client-agnostic. This file covers how to register the desktop app's MCP server in a client and how that client names the tools. Anything that speaks MCP over stdio works.

## The server entry

Register a stdio server under any key you like. This skill uses `pen` in its examples; the key only appears in your client's tool names, so if you pick another key, substitute it wherever `pen` appears below. The command is the resolver script shipped in this skill, which finds the desktop app's bundled MCP server for the current OS and architecture:

```json
"pen": {
  "command": "sh",
  "args": ["<absolute-path-to-this-skill>/scripts/pen-server.sh", "--app", "desktop"]
}
```

- Use the absolute path of the skill directory on the machine. Do not copy another machine's path.
- `--app desktop` and any other arguments are forwarded to the app's server unchanged (`mcp-server -help` lists them; on 2.0.4 and 2.0.6: `-app`, `-agent`, `-conversation_id`, `-enable_open_canvas`, `-enable_spawn_agents`, `-enable_start_task`, `-in_app`; 2.0.4 dropped `-disable_save_tool`, which 1.2.27 to 2.0.3 listed, and added `-in_app`). A registration that still passes `-disable_save_tool` stops the 2.0.4 server at start with `flag provided but not defined: -disable_save_tool` (exit status 2); remove the flag from it. Leave the `-enable_*` flags off unless the user asks for them.
- The pen.dev desktop app must be running. The server connects to its editor socket, `~/.pencil/socket/pencil-<name>.sock`, where `<name>` is the `--app` value: `desktop` for the stock app. A Pen build that runs under another app name opens a socket with that name; pass its name to `--app` instead.
- Do not use the MCP binary that ships inside the `@pen.dev/cli` npm package for live editing. It is a different build for headless use.

### How the resolver picks a binary

See the header of [`../scripts/pen-server.sh`](../scripts/pen-server.sh) for the exact rules. In short:

| Platform | Searched |
|----------|----------|
| Linux (x86_64, aarch64) | `/opt/pen-dev` (packaged install), the directory of the `pen-dev` launcher on `PATH` (tarball or custom install), `/tmp/.mount_*` (a running AppImage) |
| macOS (arm64, x86_64) | `Pen.app` and legacy `Pencil.app` in `/Applications` and `~/Applications` |
| Anything else | Rejected with an error |

If it finds none, or finds more than one distinct install, it exits with a message instead of guessing. Remove the stale install, or set `PEN_MCP_SERVER` to the full path of the server binary to choose one explicitly (also the way to use a custom install location):

```json
"pen": {
  "command": "sh",
  "args": ["<skill dir>/scripts/pen-server.sh", "--app", "desktop"],
  "env": { "PEN_MCP_SERVER": "/path/to/app/resources/app.asar.unpacked/out/mcp-server-linux-x64" }
}
```

## Tool names by client

Always list the tools and use the names your client shows. Typical shapes for the server key `pen`:

| Client | Tool name shape for `execute` |
|--------|-------------------------------|
| Pi built-in MCP | `mcp__pen__execute` |
| Pi with `pi-mcp-adapter` | Through the `mcp` proxy tool (`mcp({ tool: "pen_execute", args: ... })`), or a direct tool when `directTools` is configured |
| Claude Code | `mcp__pen__execute` |
| Codex and others | The client's own namespacing; list tools to see it |

## Pi

Pi has two MCP implementations. Which one runs decides which file and which keys apply.

| | Built-in MCP | `pi-mcp-adapter` extension |
|--|--------------|-----------------------------|
| User config | `~/.pi/agent/mcp.json` | `~/.pi/agent/mcp-adapter.json` (adapter settings and servers); the adapter also reads `~/.pi/agent/mcp.json`, `~/.config/mcp/mcp.json`, and `~/.agents/mcp.json` |
| Project config | `.pi/mcp.json` (trusted projects only) | `.mcp.json` and `.pi/mcp-adapter.json` (trust required) |
| Exposure keys | `exposure` (`codemode`, `deferred`, `direct`, `hidden`) and `toolExposure` | `directTools` (`true`, `"search"`, `false`, or a list of tool names), `excludeTools`, `includeTools` |
| Applies when | The adapter is not installed and `builtin:mcp` is not disabled | The adapter is installed. It replaces the built-in MCP and turns it off in `settings.json` (`"-builtin:mcp"`) |

- `directTools` is adapter-only. Putting it in a file that only the built-in reads has no effect. The built-in has no `directTools` key.
- When the adapter is installed, Pi does not connect servers from `mcp.json` itself. The adapter reads that file and translates `exposure` to `directTools`.
- Skills are loaded from `~/.agents/skills/` and `~/.pi/agent/skills/`. After adding or editing the server entry or this skill, run `/reload` in the session. Use `pi mcp list` (built-in) or `/mcp` (either implementation) to check that `pen` is connected.
- Pi tells the model about skills by name and description and loads `SKILL.md` on demand. This skill does not set `disable-model-invocation`, so it can be selected automatically. Force it with `/skill:pen-design`.

Check which one you have before editing: if `~/.pi/agent/settings.json` lists `pi-mcp-adapter` under `packages` and `-builtin:mcp` under `extensions`, the adapter owns MCP.

## Codex

Codex discovers skills from its `skills/` directories and exposes MCP tools under its own names. Tool-name differences for non-MCP wrapper tools are in [`codex-tools.md`](codex-tools.md). Register the `pen` server in Codex's MCP configuration with the same command and arguments as above.

## Claude Code and other clients

Add the same server entry to the client's MCP config (for Claude Code, `claude mcp add` or a project `.mcp.json`). Tool names follow the client's convention. The desktop app can also write a `pencil` server entry itself into the configs of the integrations the user enables in its settings (Claude Code, Codex, Claude Desktop, OpenCode, Kiro, Antigravity, and others); with that entry, tool names carry `pencil` instead of `pen`.

## Headless alternative

If the user explicitly wants no desktop app, use the CLI instead: [`pen-cli.md`](pen-cli.md).

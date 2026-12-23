# AGENTS.md

Public agent skill for designing in pen.dev. Everything outside `.pi/` ships to its users.

- Keep the skill working the same on the official Pen app and on modified builds. Never make a step depend on one build's install path, launcher, `--app` name, or socket name: take them from the connected server or the user's client config, as `references/runtime-tools.md` § App not reachable does.
- Check Pen behaviour on the official release before recording it in shipped files; when it was seen on another build only, say so in `README.md` § Tested versions. Never mention the maintainer's own Pen build or machine in shipped files.
- Use the `skill-creator` skill for every change to what the skill tells agents: snapshot the old version, edit, then compare old and new on cases from `evals/evals.json`.
- Put skill snapshots and eval workspaces in `/tmp`, not beside this directory: a copy under `~/.agents/skills` loads as a second `pen-design`.

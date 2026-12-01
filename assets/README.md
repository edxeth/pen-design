# `assets/`

Bundled supplementary content that ships with the `pen-design` skill. Two subfolders:

| Subfolder | Purpose | Loaded |
|-----------|---------|--------|
| `examples/` | **Worked walkthroughs the agent reads on demand.** Not copied into user projects. They show how to perform a workflow (greenfield design, using a library, scaffolding `design-system/`, error screens, multi-step flows, dashboards, and so on). The code in them is illustrative `execute` code in the desktop 2.0.0 form (`pageId="page"` stands for the id of the page you work on, from `get_app_state`; the examples assume a document whose default mode is `light`, so after a mode check they set `light` back, where a real task sets back the `theme` the frame had before): library component ids, descendant keys, and theme axes are placeholders for what the live inventory returns. | At runtime, on demand, by the agent |
| `design-system/` | **Optional Markdown templates users copy into their own project's `design-system/` folder.** Shipped templates: `README.md`, `CUSTOMISING.md`, `visual-style.md`, `accessibility.md`, `empty-states.md`, `file-architecture.md`, `forms.md`, `micro-interactions.md`, `navigation.md`, `onboarding.md`, `search.md`. The agent never reads or applies them automatically. | Only when the user or a worked example copies them |

If you're adding a new file:
- It belongs in `examples/` if it documents **how the skill should perform a workflow** (illustrative, not authoritative).
- It belongs in `design-system/` if it is a **template a project owner fills in and keeps**.
- Authoritative platform and technical reference docs (the tool surface, the execute cheat sheet, the CLI, client wiring) belong in the sibling `references/` folder, not here. The schema and the `execute` API are not copied anywhere in this skill: read them from the connected server with `read_skill`.

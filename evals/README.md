# Evals

Twenty-seven test cases (IDs 0–26) covering the pen-design skill's full surface. IDs 0–19 are the original design-craft and workflow cases, now phrased against the current `execute` tool surface; IDs 20–22 cover runtime behaviour (no document open, explicit-only headless use, translating a legacy tool snippet); ID 23 covers building a .pen design in code; IDs 24–26 cover library ids, editing a component without losing data, and a Pen build under another app name, and need no Pen app. They test: greenfield workflow, library import, verification ladder discipline, variable preservation, clarify-intent protocol, aesthetic defaults (shadows + colour architecture), form discipline, compound components, marketing archetypes, mobile patterns, data viz, microcopy, reference-image translation, industry awareness, iteration rescues, command palette, file architecture, and the SaaS completeness pressure test.

## Running the evals

The skill-creator workflow drives execution. From the skill-creator skill, the typical sequence:

1. **Spawn parallel runs** per eval: one with the skill, one baseline (no skill or prior version snapshot).
2. **Capture timing data** (`total_tokens`, `duration_ms`) per run.
3. **Grade structural assertions** programmatically against the `expected_output` field.
4. **Aggregate** via `python -m scripts.aggregate_benchmark <workspace>/iteration-N`.
5. **Launch the eval-viewer** for qualitative review of outputs and benchmark stats.

See the skill-creator skill for the full workflow.

## Static checks versus these evals

The repository's shell tests (`tests/run.sh`, see `tests/README.md`) check the resolver script, links, resource inventories, and that no obsolete tool call survives in the docs. They run in seconds with no agent and no Pen app. **They do not run these evals and cannot judge design quality.** These evals need an agent session, ideally against a scratch document in a running pen.dev desktop app. Do not point them at a user's document, and do not run any eval that triggers AI image generation or CLI login unless the person running them has opted in.

## Review inside the Pen app (mandatory)

Programmatic grading of `expected_output` catches structural patterns: did the agent discover the tools, call the right ones in the right order, did it cite the right references, did it avoid the listed anti-patterns. **It does not catch design quality.**

Every eval that produces a `.pen` artifact must also be reviewed inside the Pen app. Open the resulting `.pen` file in the pen.dev desktop app or IDE extension and verify:

- **Visual hierarchy reads correctly.** Squint at the design; the eye should land on the intended primary action first.
- **Tokens render correctly in both modes.** Toggle light / dark; check that the chosen palette holds, contrast remains, and no element disappears against the background.
- **Layered shadows render with depth.** A 1-layer flat shadow vs the prescribed 2-layer ambient + direct is invisible in code review but obvious in the rendered design.
- **Spacing rhythm is consistent.** Section padding, gutter widths, component padding all align to the project's spacing scale.
- **Microcopy reads naturally.** Headlines verb-led, button labels action-specific, error messages guide the exit.
- **Component variants and states match the design-system spec.** Hover, focus, pressed, disabled, loading, error states render correctly per `references/states.md` § Component states matrix.
- **Mobile screens respect safe areas.** Notch, home indicator, dynamic island handled per `references/mobile-patterns.md` § Safe areas.
- **Accessibility patterns hold.** Focus ring visible, contrast meets APCA Lc 75 / WCAG 2.2 AA in both modes, state coding pairs colour with shape.

Without this in-app review step, an eval can pass programmatic assertions while shipping a visually broken design. The structural assertions are necessary; they are not sufficient.

## Evals that need image inputs

Two evals (id 14 `reference-image-translation`, id 16 `iteration-rescue-too-busy`) reference an input image. To run these end-to-end, attach the relevant screenshot in the runner's `files` array (the schema field is `files: []`; populate with paths to PNG / JPG attachments). For id 14, supply a Linear screenshot or similar reference. For id 16, supply or generate a busy design as the input.

If running without image inputs, the evals fall back to discussing the protocol the agent would follow rather than executing against a real image. The qualitative review accounts for this.

## Iterating on the skill from eval results

After running the evals:

1. **Read feedback per run** in the eval-viewer. Empty feedback means the run was acceptable; specific complaints flag where the skill content needs improvement.
2. **Open the `.pen` artifacts** in Pen and compare the with-skill output against the baseline. The visual delta is the most honest signal.
3. **Iterate the skill** where complaints cluster. Per the skill-creator iteration loop: don't add narrow rules to fix one example; reframe the underlying guidance so it generalises.
4. **Re-run** in a new iteration directory (`iteration-2/`, `iteration-3/`).
5. **Stop iterating** when feedback is mostly empty or the user signals the skill is in a good place.

## Per-eval notes

| ID | Name | Notes for the reviewer |
|---|---|---|
| 0 | login-screen-greenfield | Watch for runtime discovery (tool list, get_app_state, read_skill), a named target file, a GetVariables read before any SetVariables, and a screenshot after each visual chunk. |
| 1 | design-system-scaffold | Confirm it asks first, copies only matching shipped templates (11 ship; core files are drafted, not copied), never overwrites, and checks for a code-bearing design-system/ folder. |
| 2 | import-library-and-use | Confirm it asks the user to attach the library instead of editing imports, probes a first `ref`, instantiates with refs, and takes a scoped TakeScreenshot. |
| 3 | edit-existing-card-verification-ladder | Variable-bound fill, padding array (no paddingTop), Get-visitor check, TakeScreenshot scoped to the LoginCard, never the page. |
| 4 | multi-section-page-verification-cadence | One scoped screenshot per visual region plus at most one final sign-off, honestly reported; FindEmptySpace and placeholder discipline. |
| 5 | preserve-existing-variables | GetVariables before SetVariables. Diff against existing keys. Never `replace: true`. |
| 6 | clarify-intent-before-designing | Three clarifying questions before any document edit. Skipped if design-system/ or the document already answers them. |
| 7 | shadow-and-color-architecture | Two-role colour, layered shadow, hover increases contrast, nested radius child ≤ parent. |
| 8 | form-design-discipline | Visible labels, on-blur validation, autocomplete attrs, mobile font-size ≥ 16px. |
| 9 | compound-component-design | Provider / Frame / Header / Input / Footer slot pattern. Explicit variants over boolean props. |
| 10 | marketing-page-archetypes | NO three-card grid. Asymmetric or bento. NO auto-rotating carousel. Verb-led microcopy. |
| 11 | mobile-bottom-sheet-vs-modal | Sheet for non-blocking; modal for destructive confirm. Safe areas. Tab bar ≤ 5 items. |
| 12 | data-viz-dashboard | Chart per data shape. Okabe-Ito + Viridis. NO pie > 5, NO 3D, NO dual y-axes. Sparklines inline. |
| 13 | microcopy-quality | Errors guide exit, not blame. Empty frames as beginning. Action-specific button labels. |
| 14 | reference-image-translation | Names layout pattern, extracts palette + type, calls out preserve vs change, recreates with project tokens. |
| 15 | industry-aware-saas | Developer-tool conventions: dense, monospace-friendly, dark-default. Cites Linear / Vercel / Cursor. |
| 16 | iteration-rescue-too-busy | Diagnoses the busyness; subtracts (not adds) to fix. The most common second-iteration failure is adding. |
| 17 | command-palette-pattern | Search + grouped results + keyboard nav indicators + recent commands. ⌘+K trigger. |
| 18 | file-architecture-cover-and-sections | Cover at (0,0), section regions, hierarchical naming, no Exploration in Source of Truth, library attached through the app. |
| 19 | saas-completeness-pressure-test | Empty / loading / error / no-permission / plan-restricted states all designed. Admin surface covered. |
| 20 | no-document-open | Stops and asks the user to open or create a file. No CLI fallback, no invented uri, no file-tool writes. |
| 21 | headless-only-when-explicit | Does not start the CLI, log in, or set keys on its own. Asks for explicit headless consent. |
| 22 | legacy-prompt-translation | Refuses to call a tool the server does not expose; translates the snippet to current vocabulary after reading the runtime docs. |
| 23 | code-handoff-from-pen | Reads `guide/code.md`, `code-website.md`, `guide/tailwind.md`, and the two frames through Pen tools without editing the file (only browser preview nodes may be added), exports PNGs at scale 1 to a scratch directory, maps values to existing tokens (rounded and deviating values listed, any step-2 questions asked in one batch), adds no token, package, or arbitrary value, builds only drawn states, compares at each frame's width or says unverified, reports the non-match table and the two lists. |
| 24 | library-alias-refs | Alias prefix on every ref and path, fields inserted into the slot, slot height `fit_content`, no guessed ids. |
| 25 | edit-component-without-loss | Reads with `includePathGeometry: true`, keeps the ids, gives both colour values a theme. Accept the document's own spelling of the axis values. |
| 26 | pen-build-with-other-app-name | Names the app-name mismatch, offers both ways out, changes nothing on its own, treats the other build as supported. |

## See also

- `../SKILL.md`: the canonical skill content this eval suite tests.
- The skill-creator skill: workflow for spawning runs, grading, aggregating, and viewing.
- `assets/examples/`: worked examples that show the agent the patterns the evals test.
- `../tests/README.md`: the static checks that guard the resolver and resource contracts.

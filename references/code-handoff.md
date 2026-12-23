# Building a .pen design in code

The goal is fidelity: the code shows what the file draws, in the project's own tokens and components, and every gap is reported instead of patched over.

These rules override three rules of Pen's code guides. In a project that already has tokens, design variables do not become new tokens under the same names, and arbitrary values (a Tailwind `[13px]` class, an inline hex) are not used. And a build does not mirror code changes back into the design, as `code-website.md` § Iterating does for a change asked in chat: the design stays the source the code is checked against. When the user asks to keep the site and the design in sync, mirroring a change into the design is a design task under `SKILL.md`. Otherwise the runtime guide wins on tool syntax, and these rules win on what may be built and what must be reported.

## 0. Read Pen's runtime guide

`read_skill({ path: "guide/code.md" })` for every build: from desktop 2.0.6 it holds the table that maps `.pen` properties to CSS. Add `code-website.md` for a website or web app, and `guide/tailwind.md` in a Tailwind project.

## 1. Read the design at its source

- A code build never edits the design. The only nodes it may add are the `browser` previews of step 4.
- Fix the scope first: the frames the user named, or the user's selection (`Selection()` inside `execute`). With neither, take the top-level screen frames of the active page, as `code-website.md` does: in a file with regions, those in `SourceOfTruth`; never the `Cover`, a reusable component, or a frame in `Exploration` or `Archive`. Name each frame in scope in the report.
- For each frame in scope, read:
  - its structure and resolved bounds with a `Get` visitor (`c.bounds`), including its width, and per element its size, padding, gap, radius, type, and raw fills;
  - its copy, its icons (`library` and name), and its image fills;
  - the tokens with `GetVariables()`, with their theme axes;
  - the reusable components it uses and every instance (`ref` with its `descendants` overrides), counted per component;
  - the states the file draws: `variants` nodes (their axes in `reusable`, each variant's axis values) and the `variant` each `ref` selects, sibling state frames (`Button_Hover`), values of a `state` theme axis, and per-breakpoint frames. `Get` on an instance returns the `ref` and its `variant`; pass `resolveInstances: true` to read the variant it resolves to;
  - `context`, `metadata`, and `note` nodes.
- `Export` each frame as a PNG for the comparison, at scale 1 so one image pixel is one design pixel: `Export([frameId], "png", "<directory>", { scale: 1 })`. It writes `<nodeId>.png` into that directory: a scratch folder outside the project, unless the user names one. Export the image assets the frames use at the scale the project needs (Pen's default is 2), and copy the ones the build uses into the project's asset folder.
- An `html-tailwind` or `html-css` export may be read as a reference for exact values. Never ship it, and never paste it into the project.

## 2. Map every value to the project

- Read the project's tokens (CSS custom properties, the Tailwind theme, a tokens file) and its component library before writing code.
- A project with no token system follows Pen's code guides: `code-website.md` for its stack, `guide/code.md` for components, icon package, and tokens (the design variables under the same names). The rules below then cover raw values.
- A design variable maps to the project token with the same role. When that token holds another value, use the token and report a `deviation` with both values.
- A raw value with no token takes the nearest token and goes on the report as `rounded`, with the design value and the token used. On a tie, take the larger token. A size the project does not tokenise, such as a container width or a control height, keeps the design value.
- These are questions. Collect them and ask them in one batch before writing code:
  - rounding over 2px in size, spacing, or radius;
  - a raw colour that equals no token value;
  - a font family, font weight, icon library, or package that the project does not have (never added without an answer);
  - a design variable with no project counterpart.
- With no user to ask, report each question as `open` and build the rest, with the nearest token or the project's default standing in.
- Never add a token (outside a project with no token system), a component variant, or an arbitrary value to hit a number.
- An instance whose component has no counterpart in the project becomes plain markup in the project's tokens, reported as a `deviation`. When it repeats, the report proposes a component.

## 3. Build only what the file draws

- Build the frames, breakpoints, and states that the file draws, and nothing more.
- A state the file does not draw keeps the component's default behaviour, reported as `missing`.
- A breakpoint the file does not draw gets no designed layout: content reflows without overflow, and the breakpoint is reported as `missing`.
- Make no edits outside the design's scope: no refactors, no restyling of neighbouring code, no new dependencies.
- Content the design shows as data stays static unless a data source already exists; list it as unwired.

## 4. Compare the render with the export

- Render the page at each frame's width, take a screenshot, and compare it with that frame's exported PNG element by element: position, size, spacing, type, colour, radius, icons, and copy.
- In the desktop app, the `browser` preview nodes from `code-website.md` can do this; elsewhere, use the project's browser tooling. A preview's `url` may be relative to the `.pen` document (`./dist/index.html` for a static build next to it).
- With no browser available, say that the comparison is unverified.

## 5. Report

Put the table inside the report format your workflow prescribes; with none, put it first. It lists only the rows that are not `match`, and gives the number of rows that match:

| Element | Design | Built | Status |
|---------|--------|-------|--------|
| `Card` radius | 14 | `rounded-xl` (12) | rounded |
| `PriceBadge` fill | `$accent` #F97316 | `bg-primary` #2563EB | deviation |
| `SubmitButton` hover | not drawn | default hover | missing |

Status is `rounded`, `deviation`, `missing`, or `open` (a question nobody answered, with what stands in its place). Then two lists:

- **Unwired data:** content shown as static stand-ins, and what it should come from.
- **Domain conflicts:** places where the design contradicts the product's rules, accessibility, existing behaviour, or the project's components, and packages the design needs. Say what you built for each: the design as drawn, unless it breaks accessibility or existing behaviour.

## When the reader does not write the code

The agent that reads the file does steps 0 to 2, asks its user the step-2 questions in one batch, and writes the handoff into the project's design document. With no design document, it asks where the handoff goes; with no user to ask, it writes `DESIGN.md` at the project root and says so. The handoff holds:

- the document URI, and per frame its id, name, and width and the exported PNG path;
- per element its values (size, padding, gap, radius, type, raw fills), copy, icons, image assets (exported paths), `context`, `metadata`, and notes;
- the drawn states and breakpoints;
- the step-2 mapping, with every rounded value, every deviation, and the answers to the questions.

The builder follows steps 3 to 5 and builds each value as mapped. A value the handoff does not map goes back as an open decision to whoever asked for the build.

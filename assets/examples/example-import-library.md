# Example: use a `.lib.pen` library and its components

User says:

> *"Use the design library at `design/system.lib.pen` and add a login form using the Button and Input components."*

A `.pen` file is already open in the pen.dev desktop app. It is not yet known whether the library is attached to it.

The code blocks are `execute` snippets; every call also carries the document's `uri`. Libraries are attached in the app, not through `execute`: there is no documented function for editing a document's `imports`, and `.pen` files are encrypted, so they must never be edited by hand. This example shows the workflow that follows from that.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Discover the runtime

List the server's tools, then run:

```
get_app_state()
read_skill()
read_skill({ path: "pen-schema.md" })
read_skill({ path: "execute.md" })
read_skill({ path: "guide/components.md" })
```

`get_app_state` succeeds and reports the active document. Say which file you will edit: *"Editing /work/app/login.pen (the active document)."*

## Step 2: Check whether the library's components are already available

Run the component inventory:

```js
Get(n => n.reusable && Print(n.id, n.name))
```

Two outcomes:

- **The library components appear** (for example `ButtonPrimary`, `ButtonSecondary`, `Input`, `Textarea`, `Card`). The library is attached. Go to step 4.
- **Only local components appear, or none.** The library is probably not attached. Go to step 3.

Also check that `design/system.lib.pen` exists in the project (a directory listing with your file tools; this is the library file's location, not the document's contents). If it does not exist, tell the user the path is stale and ask what to do.

## Step 3: Ask the user to attach the library

> *"`design/system.lib.pen` isn't attached to this document, and I can't attach it from here. In the app, open the Libraries tab in the left sidebar, click `+` beside Imported Libraries, and choose `design/system.lib.pen`. Tell me when it's done."*

Wait for the answer, then run the inventory again. Do not try to add an `imports` entry yourself and do not rebuild the library's components from primitives.

Library ids carry the import's alias as a prefix (`ui:button`), in `ref` and in every path below the instance ([library refs](../../references/runtime-tools.md#component-refs-across-files)). If an `Insert` of a `ref` with the id exactly as the inventory printed it still fails, do not work around it by rebuilding the component. Ask the user to place the component from the Components tab (or paste it and choose "Yes, import" to keep the link), then inventory again.

## Step 4: Read what the library offers

Read tokens and one component deeply before building:

```js
Print(GetVariables())
Print(Get("Input", { depth: 4 }))
```

Note the descendant keys (`label`, `input`, and so on), any slots, and the theme axes. The snippets below use placeholder names: replace them with the names you read, alias prefix included, for component ids (`ui:Input`), variables (`$ui:surface`), and the theme axis (`"ui:mode"`). A colour bound to a wrong variable name draws black without a warning.

## Step 5: Plan and tell the user

> *"Library attached. I'll add a 360px form to your current page with email + password `Input` instances and a `ButtonPrimary` instance for submit. The form uses a 1px hairline border and no shadow, consistent with a utility form rather than a marketing card."*

## Step 6: Build the form

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 360, height: 420, padding: 80 })
form=Insert(pos.parentId, { type: "frame", name: "LoginForm", x: pos.x, y: pos.y, layout: "vertical", gap: "$space-4", padding: "$space-6", width: 360, cornerRadius: 12, fill: "$surface", stroke: "$border", strokeWidth: 1, placeholder: true })
title=Insert(form, { type: "text", name: "Title", content: "Sign in", fontSize: "$text2xl", fontWeight: "700", fill: "$text" })
email=Insert(form, { type: "ref", ref: "Input", name: "EmailField", descendants: { label: { content: "Email" } }, metadata: { type: "interactive", testId: "signin-email-input", validation: { required: true, errorCopy: { required: "Enter your email." } } } })
pwd=Insert(form, { type: "ref", ref: "Input", name: "PasswordField", descendants: { label: { content: "Password" } }, metadata: { type: "interactive", testId: "signin-password-input", validation: { required: true, errorCopy: { required: "Enter your password." } } } })
submit=Insert(form, { type: "ref", ref: "ButtonPrimary", name: "SubmitButton", descendants: { label: { content: "Sign in" } }, metadata: { type: "interactive", testId: "signin-submit-button", analytics: { event: "auth.signin_attempt" } } })
TakeScreenshot([form], "detail")
```

Three non-obvious decisions in this form spec:

- **Width 360px, not 400px or wider.** 360px is the compact utility width for a login form. Wider reads as a landing-page card. The difference is subtle but changes the register.
- **Hairline border, no shadow.** `stroke: "$border", strokeWidth: 1` with no `effect` property. A drop shadow shifts a utility form into the marketing-page register. The generic default adds a shadow; this spec does not.
- **`$text2xl` / 700 for the title, not a display scale.** A login form is a utility action. Display-scale headings make it read as a marketing surface.

Placeholder text and input values depend on how the real `Input` component exposes them; set them through the descendant key you found in step 4.

## Step 7: Verify (structural first, then visual)

Confirm the refs resolved and bound correctly before reading the screenshot:

```js
form="ID_OF_FORM"
Get(form, (n, c) => Print(c.depth, n.id, n.name, n.type, n.ref || "", c.problems || ""), { resolveInstances: true })
```

If a `ref` shows no resolved children, or the component id is wrong, the library is not attached or the id was misread. Fix and retry before judging the picture.

If the refs resolved, look at the screenshot from step 6: verify fonts, the primary colour from the library's variables, and overall rhythm. Confirm the form has the hairline border and no shadow. Do not screenshot the whole page when the form subtree is what changed.

That screenshot shows the default `light` mode. The form gets one per `mode` value, so switch it to `dark`:

```js
form="ID_OF_FORM"
Update(form, { theme: { mode: "dark" } })
TakeScreenshot([form], "detail")
```

When the library's dark values hold (title, labels, and the hairline border stay visible against `$surface`), restore `light`, screenshot it, and clear the marker, since the form's checks are done:

```js
form="ID_OF_FORM"
Update(form, { theme: { mode: "light" }, placeholder: false })
TakeScreenshot([form], "detail")
```

## What this example demonstrates

- **Discover first.** The component inventory, not the user's wording, tells you whether the library is attached.
- **The app owns library attachment.** The agent asks; it does not edit the file.
- **Refs, not lookalikes.** Library components are instantiated with `ref` nodes so they stay linked to the library.
- **Structure before pixels.** A resolved-instance read is cheaper than a screenshot for catching a wrong id.

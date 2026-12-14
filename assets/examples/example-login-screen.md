# Example: design a login screen

A worked walkthrough for the prompt:

> *"Design a login screen in pen"*

Assume: the pen.dev desktop app is running with an empty, active `.pen` document, and the user has already attached a `design/system.lib.pen` library (Libraries tab) with `Input`, `ButtonPrimary`, and `LinkText` components. Every code block is an `execute` snippet; each call also carries the document's `uri`. Component ids below (`"Input"`, `"ButtonPrimary"`, `"LinkText"`) stand for the real ids you read from the inventory.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Discover the runtime

List the server's tools, then:

```
get_app_state()
read_skill()
read_skill({ path: "pen-schema.md" })
read_skill({ path: "execute.md" })
```

`get_app_state` succeeds and reports the active, empty document. Say which file you are editing: *"Editing /work/app/login.pen (the active document)."*

## Step 2: Understand aesthetic direction

The user hasn't given a screenshot or brand reference. Infer from context: this is a B2B data product's auth gate. The design should feel like the product itself — utility-first, no marketing register.

Announced direction: *"utility login for a data product: compact title scale, centred form card with hairline border and no shadow, no hero language."*

## Step 3: Load guidelines and inventory

Read `read_skill({ path: "guide/web-app.md" })`.

Inventory components and tokens:

```js
Get(n => n.reusable && Print(n.id, n.name))
Print(GetVariables())
```

Components: `Input`, `ButtonPrimary`, `LinkText`. Token list includes: `$surface`, `$surfaceMuted`, `$text`, `$textMuted`, `$border`, `$primary`, `$space-2` through `$space-8`, `$radiusLg`, `$text2xl`, `$textBase`.

## Step 4: Plan

> *"I'll build `LoginPage` at 1440×900: a 360px form card centred on the page with a title, subtitle, email and password `Input` instances, `ButtonPrimary` for submit, `LinkText` for 'Forgot password?'. Direction: utility scale — hairline border on the card, no shadow, `$text2xl` title, not a hero heading."*

## Step 4.5: Confirm the document, tokens, and library

The user opens or creates the file in the app; the server has no tool for that. The library is already attached, so there is no import step. The tokens in the inventory already declare light and dark values, so the `mode` axis exists. If it did not, the first themed `SetVariables` call would register it; nothing is written to the document root.

No rendered change; no screenshot needed.

## Step 5a: Place the page and the form card

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
screen=Insert(pos.parentId, { type: "frame", name: "LoginPage", x: pos.x, y: pos.y, layout: "vertical", justifyContent: "center", alignItems: "center", padding: "$space-8", width: 1440, height: 900, fill: "$surface", clip: true, placeholder: true })
form=Insert(screen, { type: "frame", name: "Form", layout: "vertical", gap: "$space-4", padding: "$space-6", width: 360, cornerRadius: 12, fill: "$surfaceMuted", stroke: "$border", strokeWidth: 1 })
```

The snippet ends with a screenshot of the page:

```js
screen="ID_OF_SCREEN"
TakeScreenshot([screen], "detail")
```

Narrate:

> *"The 1440×900 page is on canvas with the 360px form card centred. Direction match: hairline border visible, no shadow — the card separates from the background without claiming elevation. No AI-default drift to fix: the generic trap here is adding `effect: { type: 'shadow', blur: 8, ... }` to the card, which I have not done."*

If the card sits off-centre, the page frame is not the size you think. Read the numbers instead of guessing:

```js
screen="ID_OF_SCREEN"
Get(screen, (n, c) => Print(n.name, c.bounds.x, c.bounds.y, c.bounds.width, c.bounds.height))
```

## Step 5c: Add the title block

```js
form="ID_OF_FORM"
title=Insert(form, { type: "text", name: "Title", content: "Sign in", fontSize: "$text2xl", fontWeight: "700", fill: "$text" })
sub=Insert(form, { type: "text", name: "Subtitle", content: "Welcome back. Enter your details below.", fontSize: "$textBase", fill: "$textMuted" })
```

Screenshot the form with `TakeScreenshot([form], "detail")`. Narrate:

> *"Title and subtitle landed. Non-obvious decision: `$text2xl` / 700, not a display or hero scale. At `$text3xl`, the heading would outweigh the form fields and make the page read as a marketing surface. `$text2xl` is compact enough to feel functional. `$space-4` gap reads right at 16px."*

## Step 5d: Add the inputs

```js
form="ID_OF_FORM"
email=Insert(form, { type: "ref", ref: "Input", name: "EmailField", descendants: { label: { content: "Email" }, input: { content: "you@example.com" } }, metadata: { type: "interactive", testId: "signin-email-input", validation: { required: true, errorCopy: { required: "Enter your email.", format: "Enter an email like name@example.com." } } } })
pwd=Insert(form, { type: "ref", ref: "Input", name: "PasswordField", descendants: { label: { content: "Password" }, input: { content: "••••••••" } }, metadata: { type: "interactive", testId: "signin-password-input", validation: { required: true, errorCopy: { required: "Enter your password." } } } })
```

The descendant keys (`label`, `input`) and the property that holds a placeholder depend on the real component: read it with `Print(Get("Input", { depth: 4 }))` first. Screenshot the form. Narrate:

> *"Both inputs are library `Input` instances. Non-obvious decision: component refs, not raw frames. The generic default is a frame + text label pair, which bypasses your component's error variant. When the engineer adds email-taken validation, the raw primitive requires a rebuild; the `Input` ref just needs a descendants override on its error child."*

## Step 5e: Add the submit and forgot-password link

```js
form="ID_OF_FORM"
submit=Insert(form, { type: "ref", ref: "ButtonPrimary", name: "SubmitButton", descendants: { label: { content: "Sign in" } }, metadata: { type: "interactive", testId: "signin-submit-button", analytics: { event: "auth.signin_attempt", props: { method: "password" } } } })
forgot=Insert(form, { type: "ref", ref: "LinkText", name: "ForgotPasswordLink", descendants: { label: { content: "Forgot password?" } }, metadata: { type: "interactive", testId: "signin-forgot-password-link" } })
```

Screenshot the form. Narrate:

> *"Submit and link are placed. The link is left-aligned by default, creating a left-pull against the centred card. Fixing before moving on."*

## Step 5f: Adjust the link alignment

```js
form="ID_OF_FORM"
forgot="ID_OF_FORGOT"
Update(forgot, { width: "fill_container", justifyContent: "center" })
TakeScreenshot([form], "detail")
```

Narrate:

> *"Link centred. Non-obvious decision: stretch the link instance across the form with `fill_container` and centre its content with `justifyContent`, rather than adding a wrapper frame. The form is a vertical layout, so no new layout element is needed."*

## Step 6: Final pass

Five accessibility checks:

- **Contrast.** `$text` on `$surfaceMuted` passes 4.5:1 in light mode. Switch to dark mode and screenshot:

  ```js
  screen="ID_OF_SCREEN"
  Get(screen, (n, c) => c.problems && Print(n.name, c.problems), { resolveInstances: true })
  Update(screen, { theme: { mode: "dark" } })
  TakeScreenshot([screen], "detail")
  ```

  Narrate: *"Dark mode: title and subtitle legible, card surface picks up `$surfaceMuted` dark value, button keeps its hue, focus styles from the library hold. Every colour is a `$variable` with both values, so no raw-hex values need updating."*

- **Hit targets.** `ButtonPrimary` declares 44×44 minimum in the library.
- **Colour-not-only signal.** No error or success states present yet.
- **Semantic names.** `LoginPage`, `Form` correct; `email`, `pwd`, `submit`, `forgot` are bindings. Verify no default `Frame` names survived.
- **Focus states.** Inherited from `Input` and `ButtonPrimary`.

Pass. Switch back to light mode, the default, screenshot it, and clear the placeholder, now that the frame's checks show no problems:

```js
screen="ID_OF_SCREEN"
Update(screen, { theme: { mode: "light" }, placeholder: false })
TakeScreenshot([screen], "detail")
```

## Final report to user

> *"Done. `LoginPage` at 1440×900, 360px form card centred with `Input` instances for email and password, `ButtonPrimary` for submit, `LinkText` for the forgot-password link. Hairline border, no shadow, `$text2xl` title scale. Six build chunks with a screenshot after each, plus a dark-mode and a restored light-mode screenshot at the final pass. Every input, the button, and the link carry `metadata` with a `testId`. Existing tokens and the attached library reused; every colour resolves through your tokens."*

---

## What this example demonstrates

- **Direction drives the card spec.** The card has a 1px `$border` stroke and no shadow because the stated direction was utility-first, no elevation chrome. A drop shadow shifts the card into the marketing-page register. One absent property, `effect`, is the difference between the two registers.

- **Form card width is not arbitrary.** 360px is the compact utility width for a login form. 400px and wider reads as a landing-page card. The difference is subtle: at 360px, the form reads as a tool; at 480px, it reads as a feature.

- **Title scale signals intent.** `$text2xl` / 700 for a utility screen, not display or hero scale. At `$text3xl`, the heading competes with the form fields and makes the login page read as a marketing surface.

- **Component refs preserve future states.** Using `Input` and `ButtonPrimary` library refs means error states, loading states, and focus rings are already specified at the component level. Raw primitives require rebuilding for every state variant.

- **Tokens first.** Before any frame placement, the themed variables exist (declared once with `SetVariables`, which registers the `mode` axis automatically). No raw hex in the design; every colour resolves through a variable.

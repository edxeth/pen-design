# Example: design a three-tier pricing table with highlighted recommended tier

User says:

> *"Build the pricing page. Free, Pro, Team tiers. Highlight Pro as recommended. Layered shadows, two-role colour."*

This example shows the agent designing a three-tier pricing table with the highlighted-tier treatment, layered shadows, and a feature comparison.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Read context

```js
get_app_state()
read_skill()
read_skill({ path: "pen-schema.md" })
read_skill({ path: "execute.md" })
read_skill({ path: "guide/landing-page.md" })
Get(n => n.reusable && Print(n.id, n.name))
Print(GetVariables())
```

The agent reads the project's `design-system/visual-style.md`, `tokens.md`, and `voice.md` (for pricing copy tone). Loads `references/layout-patterns.md` § Pricing tables and `references/layout.md` § Elevation and corner radius.

## Step 2: Pick the pricing pattern

Per `references/layout-patterns.md` § Pricing tables, four shapes:

- **Three-tier (Free / Pro / Team)**: SaaS with a clear progression. Default for B2B SaaS.
- **Single-tier with feature comparison**: single product, single price.
- **Usage-based**: pricing scales with consumption.
- **Enterprise contact**: top tier is 'Contact us'.

The user named three tiers (Free / Pro / Team). Use three-tier with Pro highlighted.

## Step 3: Plan the layout

Three pricing cards in a row, equal width. Pro tier in the middle, highlighted. Each card:

- Header: tier name + monthly price + 'per user / month' or 'flat rate'.
- Primary action button.
- Feature list (4-8 items per tier; checkmark + feature name).
- Optional secondary CTA below the feature list.

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 1440, height: 900, padding: 80 })
Print(pos)
screen=Insert(pos.parentId, { type: "frame", name: "Marketing_Pricing", x: pos.x, y: pos.y, width: 1440, layout: "vertical", alignItems: "center", padding: 64, gap: 48, fill: "$bg", clip: true, placeholder: true, context: "Three-tier pricing (Free / Pro / Team). Pro is the highlighted recommended tier: coloured border using $accent, layered shadow (ambient + direct), 'Most popular' badge. Don't combine all four treatments; coloured border + badge is the chosen pair." })
Insert(screen, { type: "text", name: "Heading", content: "Pricing", fontFamily: "$fontDisplay", fontWeight: "700", fontSize: 40, fill: "$textPrimary" })
Insert(screen, { type: "text", name: "Subheading", content: "Pick the plan that fits your team. All plans include unlimited projects.", fontSize: 16, fill: "$textSecondary" })
row=Insert(screen, { type: "frame", name: "PricingRow", layout: "horizontal", gap: 24, alignItems: "start" })
```

## Step 4: Build the Free tier

Plain card, no highlight. Use `Card_Pricing` with default treatment.

```js
row="ID_OF_ROW"
free=Insert(row, { type: "ref", ref: "Card_Pricing", name: "Tier_Free", descendants: { Tier: { content: "Free" }, Price: { content: "$0" }, Period: { content: "forever" }, Description: { content: "For trying things out." }, CtaLabel: { content: "Start free" } }, metadata: { type: "interactive", testId: "pricing-free-cta", analytics: { event: "pricing.cta_click", props: { tier: "free" } } } })
freeFeatures=Replace(free + "/Features", { type: "frame", name: "Features", layout: "vertical", gap: 8, width: "fill_container" })
for (const f of ["Up to 3 projects", "Unlimited members", "Community support", "1 GB storage"]) Insert(freeFeatures, { type: "text", name: "Feature", content: "✓ " + f, fontSize: 14, fill: "$textPrimary" })
TakeScreenshot([free], "detail")
```

## Step 5: Build the Pro tier (highlighted)

Per `references/layout-patterns.md` § Pricing tables: the highlighted tier carries a coloured border (one accent), a layered shadow, a slight scale-up, or a badge. Don't combine all four. Coloured border + badge is the canonical pair (per the user's brief).

```js
row="ID_OF_ROW"
cardHL="ID_OF_CARD_PRICING_HIGHLIGHTED"
pro=Insert(row, { type: "ref", ref: cardHL, name: "Tier_Pro", metadata: { type: "interactive", testId: "pricing-pro-cta", analytics: { event: "pricing.cta_click", props: { tier: "pro" } } } })
proFeatures=Replace(pro + "/Features", { type: "frame", name: "Features", layout: "vertical", gap: 8, width: "fill_container" })
for (const f of ["Everything in Free", "Unlimited projects", "Priority support", "100 GB storage", "Custom roles & permissions", "Audit log"]) Insert(proFeatures, { type: "text", name: "Feature", content: "✓ " + f, fontSize: 14, fill: "$textPrimary" })
TakeScreenshot([pro], "detail")
```

The Pro instance needs `Card_Pricing_Highlighted` to exist first (`cardHL` above is its id). If the library does not have it, define it before running the Pro call, in the library document:

```js
pageId="page"
pos=FindEmptySpace(pageId, { width: 360, height: 900, padding: 80 })
cardHL=Insert(pos.parentId, { type: "frame", name: "Card_Pricing_Highlighted", reusable: true, x: pos.x, y: pos.y, layout: "vertical", gap: 16, padding: 32, width: 360, cornerRadius: 12, fill: "$surface", stroke: "$accent", strokeWidth: 2, effect: [{ type: "shadow", shadowType: "outer", offset: { x: 0, y: 1 }, blur: 2, color: "#0000000A" }, { type: "shadow", shadowType: "outer", offset: { x: 0, y: 8 }, blur: 24, color: "#00000014" }], placeholder: true, context: "Highlighted pricing card. Coloured border ($accent, 2px). Layered shadow (ambient + direct, two layers minimum per references/layout.md § Elevation and corner radius). 'Most popular' badge at the top of the card. Hover lift is a handoff note (no motion in the file). Status: ready." })
badge=Insert(cardHL, { type: "frame", name: "PopularBadge", layout: "horizontal", padding: [4, 12], cornerRadius: 999, fill: "$accent" })
Insert(badge, { type: "text", name: "BadgeLabel", content: "Most popular", fontSize: 12, fontWeight: "500", fill: "$bg" })
Insert(cardHL, { type: "frame", name: "Features", layout: "vertical", gap: 8, width: "fill_container", slot: [] })
Get(cardHL, (n, c) => c.problems && Print(n.name, c.problems))
TakeScreenshot([cardHL], "detail")
```

With no problems printed and the screenshot showing the border and badge, the component is done; clear its marker before the Pro call uses it:

```js
cardHL="ID_OF_CARD_PRICING_HIGHLIGHTED"
Update(cardHL, { placeholder: false })
```

Two-role colour per `references/color-and-contrast.md` § Defaults when no direction is given (and `references/colour-palettes.md` § Two-role architecture refresher): the card uses `$surface` (neutral) for the base + `$accent` (one hue) for the border. Don't add a second accent for the badge; the badge uses the same `$accent`.

## Step 6: Build the Team tier

Plain card, similar to Free but with more features.

```js
screen="ID_OF_SCREEN"
row="ID_OF_ROW"
team=Insert(row, { type: "ref", ref: "Card_Pricing", name: "Tier_Team", descendants: { Tier: { content: "Team" }, Price: { content: "$24" }, Period: { content: "per user / month" }, Description: { content: "For teams that need scale." }, CtaLabel: { content: "Contact sales" } }, metadata: { type: "interactive", testId: "pricing-team-cta", analytics: { event: "pricing.cta_click", props: { tier: "team" } } } })
teamFeatures=Replace(team + "/Features", { type: "frame", name: "Features", layout: "vertical", gap: 8, width: "fill_container" })
for (const f of ["Everything in Pro", "SSO + SCIM", "SLA 99.9%", "Dedicated CSM", "Custom contract", "1 TB storage"]) Insert(teamFeatures, { type: "text", name: "Feature", content: "✓ " + f, fontSize: 14, fill: "$textPrimary" })
TakeScreenshot([screen], "detail")
```

## Step 7: Microcopy pass

Per `references/microcopy.md` § Buttons / CTAs: action-specific verbs.

- Free CTA: 'Start free' (specific to the action).
- Pro CTA: 'Start Pro trial' (mentions the tier; differentiates from Free).
- Team CTA: 'Contact sales' (the right action for enterprise tier).

Avoid 'Get started' (too generic), 'Continue' (means nothing in pricing context), 'Buy now' (too transactional for SaaS).

Per `references/microcopy.md` § Headlines: descriptions are benefit-focused and specific. 'For growing teams' is fine; 'For better collaboration' is generic.

## Step 8: Feature comparison (optional)

If the user wants a feature-by-feature comparison below the three cards, build a comparison table:

- One row per feature.
- Three columns (Free / Pro / Team) with checkmarks (`✓`) where included.
- Use `$textPrimary` for ✓; `$textMuted` for `–` (not included).

Per `references/data-viz.md` § Pairing colour with shape: don't rely on colour alone. The checkmark shape is the primary signal.

## Step 9: Optional: monthly / yearly toggle

Many SaaS pricing pages include a billing-period toggle. If the project ships one:

- Toggle above the three cards: 'Monthly | Yearly (Save 20%)', created with `metadata` such as `{ type: "interactive", testId: "pricing-billing-period", aria: { role: "radiogroup" } }`.
- Active state: filled background using `$accent`.
- Yearly prices show with monthly equivalent and the savings.
- Toggle state in URL (`?billing=yearly`) per `references/flows.md` § Deep links & shareable URLs.

## Step 10: Mobile layout

The three cards stack vertically on mobile (≤ 768px). The highlighted Pro card stays highlighted; in a vertical stack, position it second so it's still in the middle of the visual flow.

The badge stays in place; the layered shadow renders the same.

## Step 11: Verify in both modes

The pricing frame gets one screenshot per `mode` value. First the problem read and `dark`:

```js
screen="ID_OF_SCREEN"
Get(screen, (n, c) => c.problems && Print(n.name, c.problems), { resolveInstances: true })
Update(screen, { theme: { mode: "dark" } })
TakeScreenshot([screen], "detail")
```

With no problems printed and the dark screenshot clean, restore `light`, the default, screenshot it, and clear the marker, since the frame's checks are done:

```js
screen="ID_OF_SCREEN"
Update(screen, { theme: { mode: "light" }, placeholder: false })
TakeScreenshot([screen], "detail")
```

Confirm, in both modes:
- Pro tier has both the coloured border and the badge (the chosen pair).
- Layered shadow visible (two layers; the depth reads as cared-for).
- Two-role colour: only `$surface` and `$accent` used; no third hue competing.
- CTA copy is action-specific (no 'Get started').
- Mobile stack puts Pro second.
- Dark mode: shadow direction adjusted (per `references/colour-palettes.md` § Dark-mode-first variations: elevated surfaces lighter, not darker).

## See also

- `references/layout-patterns.md` § Pricing tables.
- `references/colour-palettes.md` § Two-role architecture refresher.
- `references/microcopy.md` § Buttons / CTAs, § Headlines.
- `references/data-viz.md` § Pairing colour with shape (for the feature comparison checkmarks).
- `references/layout.md` § Elevation and corner radius; `references/color-and-contrast.md` § Defaults when no direction is given.
- The project's `design-system/visual-style.md`: its chosen style and palette.
- `design-system/components.md`: `Card_Pricing` and `Card_Pricing_Highlighted` definitions.
- `design-system/voice.md`: pricing-related microcopy tone.

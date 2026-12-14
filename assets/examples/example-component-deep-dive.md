# Example: reading and using a component from a .pen file

**Task:** "Build a product listing using our card component."

This example walks through the full cycle: discover → inspect → understand → instantiate in three ways → set a state. Reference `references/component-anatomy.md` for the rules behind each step.

Code blocks are `execute` snippets (each call also carries the document's `uri`). Component ids such as `CardPrimary` are readable placeholders: real ids are random strings that the app generates, so copy them from the inventory output and keep them in variables.

---

> Snippets that continue earlier work rebind ids and coordinates at their top (`home="ID_OF_HOME"`, `pos={ x: 0, y: 0 }`); replace each placeholder with the real value ([why](../../SKILL.md#writing-execute-code)).

## Step 1: Inventory — find what's available

```js
Get(n => n.reusable && Print(n.id, n.name))
```

**Response (excerpt):**

```text
CardPrimary Card / Primary
ImageBlock Image / Block
ButtonPrimary Button / Primary
```

`CardPrimary` looks like a match. The user said "card component" and `CardPrimary` is the only card here. `ImageBlock` is also available — relevant because `CardPrimary` may have an image slot.

---

## Step 2: Deep read — understand the component before using it

The inventory prints only ids and names. Before instantiating, read deeply enough to see all the children that become valid `descendants` keys:

```js
Print(Get("CardPrimary", { depth: 4 }))
```

**Response:**

```jsonc
{
  "id": "CardPrimary",
  "type": "frame",
  "reusable": true,
  "width": 320,
  "children": [
    {
      "id": "thumbnail",
      "type": "frame",
      "slot": ["ImageBlock"],
      "width": 320,
      "height": 200
    },
    {
      "id": "body",
      "type": "frame",
      "children": [
        { "id": "title",    "type": "text", "content": "Card title" },
        { "id": "subtitle", "type": "text", "content": "Supporting text" }
      ]
    },
    {
      "id": "footer",
      "type": "frame",
      "children": [
        { "id": "cta", "type": "ref", "ref": "ButtonPrimary" }
      ]
    }
  ]
}
```

---

## Step 3: Read the output — build your mental map

From the response above:

| What you see | What it means |
|-------------|---------------|
| `thumbnail` has `slot: ["ImageBlock"]` | This is a content hole — fill it by replacing the slot node in the instance |
| `title` is a `text` node | Override `content`; its key is `"title"`, although it sits inside `body` |
| `subtitle` is a `text` node | Same — override `content` |
| `cta` is a `ref` to `ButtonPrimary` | A nested instance: reach its label with `"cta/<label id in ButtonPrimary>"` |
| No `variants` axes, no `state` theme | The card has no designed states (see Step 5) |

**Valid `descendants` keys for this component** (slashes only reach into the nested instance; `"body/title"` would be wrong):

```
"thumbnail"       → the slot frame (replace it to fill the slot)
"body"            → the body container
"title"           → the title text
"subtitle"        → the subtitle text
"footer"          → the footer container
"cta"             → the nested ButtonPrimary instance
"cta/label"       → the label inside it (label is its id in ButtonPrimary, read with Print(Get("ButtonPrimary", { depth: 2 })))
```

---

## Step 4: Three instantiation patterns

### Pattern 1 — simple content overrides

The most common case: you only need to change text values.

```js
screen="ID_OF_SCREEN"
listings=Insert(screen, { type: "frame", name: "Listings", layout: "horizontal", gap: 16 })

card1=Insert(listings, {
  type: "ref", ref: "CardPrimary", name: "EspressoMakerCard",
  metadata: { type: "interactive", testId: "product-card-espresso-maker", analytics: { event: "product.cta_click" } },
  descendants: {
    title:       { content: "Espresso Maker" },
    subtitle:    { content: "$89.99" },
    "cta/label": { content: "Shop now" }
  }
})
TakeScreenshot([card1], "detail")
```

No image in this instance — the slot stays empty. The card carries a `cta` button, so the instance gets `metadata` in the call that creates it, like every interactive node.

---

### Pattern 2 — filling a slot

Put `ImageBlock` into the `thumbnail` slot. A slot is filled by replacing the slot node inside the instance with a container, then inserting into that container. Insert the instance first, then read the ids you need from the component:

```js
listings="ID_OF_LISTINGS"
card2=Insert(listings, {
  type: "ref", ref: "CardPrimary", name: "FrenchPressCard",
  metadata: { type: "interactive", testId: "product-card-french-press", analytics: { event: "product.cta_click" } },
  descendants: {
    title:    { content: "French Press" },
    subtitle: { content: "$34.99" }
  }
})
thumbFill=Replace(card2 + "/thumbnail", { type: "frame", name: "Thumbnail", width: 320, height: 200 })
Insert(thumbFill, { type: "ref", ref: "ImageBlock", name: "FrenchPressImage" })
TakeScreenshot([card2], "detail")
```

`Replace` on the instance path swaps the slot node for a new container; the `ImageBlock` ref then goes inside it with a plain `Insert`. Set the image on the `ImageBlock`'s own image-bearing child (a fill of `type: "image"`, never a `src` property). If a descendant key such as `thumbnail` is a name that is not unique in the component, use the node's id instead.

---

### Pattern 3 — nested instance override

Use the `/` path syntax to reach into the nested `ButtonPrimary` instance:

```js
listings="ID_OF_LISTINGS"
card3=Insert(listings, {
  type: "ref", ref: "CardPrimary", name: "ColdBrewCard",
  metadata: { type: "interactive", testId: "product-card-cold-brew", analytics: { event: "product.add_to_cart" } },
  descendants: {
    title:       { content: "Cold Brew Kit" },
    subtitle:    { content: "$52.00" },
    "cta/label": { content: "Add to cart" }
  }
})
TakeScreenshot([card3], "detail")
```

`"cta/label"` works because `cta` is a component instance. Ordinary frames such as `footer` never appear in a key. **Correction:** earlier versions of this example used `"body/title"` and `"footer/cta"`; slashes are only for nested instances.

---

## Step 5: State variant — loading skeleton

When the product data is loading, the card needs a `loading` state. `CardPrimary` has no `variants` axes and `GetVariables()` lists no `state` theme, so it has no designed states: a `theme: { state: "loading" }` on the ref would change nothing. Either ask the user to add a `state` axis to the card (a `variants` node, [`references/component-anatomy.md`](../../references/component-anatomy.md#component-states-in-instances)), or, when the card is a `variants` node with a `state` axis, pick the state with `variant`:

```js
listings="ID_OF_LISTINGS"
cardLoading=Insert(listings, { type: "ref", ref: "CardPrimary", name: "LoadingCard", variant: { state: "loading" } })
TakeScreenshot([cardLoading], "detail")
```

---

## What this example demonstrates

| Concept | Where shown |
|---------|-------------|
| Inventory with a `Get` visitor | Step 1 |
| Deep read with `Get(..., { depth: 4 })` | Step 2 |
| Reading the tree to find slot, paths, states | Step 3 |
| Content-only override | Pattern 1 |
| Slot fill with `Replace` on the instance path, then `Insert` | Pattern 2 |
| Nested-instance `/` path | Pattern 3 |
| Checking for designed states before picking one | Step 5 |

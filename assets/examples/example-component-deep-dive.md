# Example: reading and using a component from a .pen file

**Task:** "Build a product listing using our card component."

This example walks through the full cycle: discover → inspect → understand → instantiate in three ways → set a state. Reference `references/component-anatomy.md` for the rules behind each step.

Code blocks are `execute` snippets (each call also carries the document's `uri`). Component ids such as `CardPrimary` are readable placeholders: real ids are random strings that the app generates, so copy them from the inventory output and keep them in variables.

---

> **Rebinding between calls.** Variables do not reliably survive from one `execute` call to the next (observed on desktop 1.2.15 through a normal MCP client). A snippet that continues earlier work therefore starts with a preamble that rebinds what it needs as literals, for example `home="ID_OF_HOME"` or `pos={ x: 0, y: 0 }`. Replace each placeholder with the id (from the previous response's name-to-id mapping, or found with a `Get` visitor on a unique name) or the coordinates the earlier call actually produced. Bindings made inside one snippet work normally.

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
  "theme": { "state": "default" },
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
        { "id": "cta", "type": "text", "content": "Learn more" }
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
| `body/title` is a `text` node | Override `content` to change the label |
| `body/subtitle` is a `text` node | Same — override `content` |
| `footer/cta` is nested under `footer` | Path is `"footer/cta"`, not `"cta"` alone |
| `theme: { state: "default" }` | Component has a `state` axis — other states like `"loading"` may be available |

**Valid `descendants` paths for this component:**

```
"thumbnail"       → the slot frame (replace it to fill the slot)
"body"            → the body container
"body/title"      → the title text
"body/subtitle"   → the subtitle text
"footer"          → the footer container
"footer/cta"      → the CTA text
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
  descendants: {
    "body/title":    { content: "Espresso Maker" },
    "body/subtitle": { content: "$89.99" },
    "footer/cta":    { content: "Shop now" }
  }
})
TakeScreenshot([card1])
```

No image in this instance — the slot stays empty.

---

### Pattern 2 — filling a slot

Put `ImageBlock` into the `thumbnail` slot. A slot is filled by replacing the slot node inside the instance with a container, then inserting into that container. Insert the instance first, then read the ids you need from the component:

```js
listings="ID_OF_LISTINGS"
card2=Insert(listings, {
  type: "ref", ref: "CardPrimary", name: "FrenchPressCard",
  descendants: {
    "body/title":    { content: "French Press" },
    "body/subtitle": { content: "$34.99" }
  }
})
thumbFill=Replace(card2 + "/thumbnail", { type: "frame", name: "Thumbnail", width: 320, height: 200 })
Insert(thumbFill, { type: "ref", ref: "ImageBlock", name: "FrenchPressImage" })
TakeScreenshot([card2])
```

`Replace` on the instance path swaps the slot node for a new container; the `ImageBlock` ref then goes inside it with a plain `Insert`. Set the image on the `ImageBlock`'s own image-bearing child (a fill of `type: "image"`, never a `src` property). If a descendant key such as `thumbnail` is a name that is not unique in the component, use the node's id instead.

---

### Pattern 3 — nested path override

Use the `/` path syntax to reach `footer/cta` — a node two levels deep:

```js
listings="ID_OF_LISTINGS"
card3=Insert(listings, {
  type: "ref", ref: "CardPrimary", name: "ColdBrewCard",
  descendants: {
    "body/title":    { content: "Cold Brew Kit" },
    "body/subtitle": { content: "$52.00" },
    "footer/cta":    { content: "Add to cart" }
  }
})
TakeScreenshot([card3])
```

`"footer/cta"` works because `cta` is a child of `footer`. Using `"cta"` alone would fail — it's not a direct child of `CardPrimary`.

---

## Step 5: State variant — loading skeleton

When the product data is loading, show the card in `loading` state. The component has `theme: { state: "default" }` in its definition, which means it has a `state` axis. Pass `theme` on the ref node:

```js
listings="ID_OF_LISTINGS"
cardLoading=Insert(listings, {
  type: "ref", ref: "CardPrimary", name: "LoadingCard",
  theme: { state: "loading" }
})
TakeScreenshot([cardLoading])
```

No `descendants` needed — the component's `loading` state is a designed variant that handles its own visual treatment. Don't mix state with content overrides unless you've verified the component handles it (check the design-system docs or the component structure for a `skeleton` child).

---

## What this example demonstrates

| Concept | Where shown |
|---------|-------------|
| Inventory with a `Get` visitor | Step 1 |
| Deep read with `Get(..., { depth: 4 })` | Step 2 |
| Reading the tree to find slot, paths, states | Step 3 |
| Content-only override | Pattern 1 |
| Slot fill with `Replace` on the instance path, then `Insert` | Pattern 2 |
| Nested `/` path syntax | Pattern 3 |
| Activating a theme state on a ref | Step 5 |

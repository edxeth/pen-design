# Component anatomy — reading and using existing components

Before you can use a component well, you need to read it. This reference covers how to inspect a component's internal structure from a `Get` response, identify its slots and configurable children, build valid `descendants` paths, and activate component states in instances.

Load this when: you've found a component during inventory but haven't used it before, an `execute` call with `descendants` is erroring on an unknown key, or you need to fill a slot and aren't sure of the syntax.

---

## Reading a component's structure

After inventory surfaces a component, inspect it deeply before instantiating:

```js
Print(Get("ComponentId", { depth: 4 }))
```

`depth: 4` is the right depth for most components — shallow enough to be cheap, deep enough to see nested children that become valid descendant paths.

**Fields to scan in the result:**

| Field | What it tells you |
|-------|------------------|
| `id` | The component's own id — used in `ref: "id"` when instantiating |
| `children` | Direct children whose `id` values are top-level `descendants` keys |
| `slot` | Present on frame nodes that are content holes (see § Slots below) |
| `reusable` | Confirms you're looking at a component definition, not an instance. On a `variants` node it lists the axes and their values (first value is the default); on a variant inside it, the axis values that variant answers. Instantiate the `variants` node with `variant` ([`execute-cheatsheet.md`](execute-cheatsheet.md#variants)) |
| `theme` | Key-value pairs showing which theme axes the component uses (its states — see § States below) |
| `type` | The kind of node (`text`, `frame`, `icon`, `ref`, etc.) — tells you what properties are valid to override |

**Mental scan order:**

1. Identify top-level children — their `id` values are your primary `descendants` keys.
2. For each child, check for `slot` (content hole) or nested `children` (deeper paths).
3. Note any `theme` values — those are the component's active state options.
4. Look at `content`, `icon`, or other value fields on text/icon nodes — these are the properties you'll typically override per instance.

**Example component structure returned by `Get`:**

```jsonc
{
  "id": "ButtonPrimary",
  "type": "frame",
  "reusable": true,
  "theme": { "state": "default" },
  "children": [
    {
      "id": "iconWrap",
      "type": "frame",
      "children": [
        { "id": "icon", "type": "icon", "library": "lucide", "icon": "arrow-right" }
      ]
    },
    { "id": "label", "type": "text", "content": "Button" }
  ]
}
```

From this read you know:
- `label` and `iconWrap` are top-level `descendants` keys
- `icon` is nested inside `iconWrap` → reachable as `"iconWrap/icon"`
- The component has a `state` theme axis with `"default"` active

---

## Identifying and filling slots

A slot is an empty `frame` inside a component, marked with the `slot` property:

```jsonc
{ "id": "mediaArea", "type": "frame", "slot": ["ImageBlock", "VideoBlock"] }
```

The array is a list of *suggested* component ids that fit the slot — it's advisory, not a constraint. The slot itself must be empty in the origin component (no children). You fill it at the point of instantiation via `descendants`.

**Filling a slot.** An instance (`ref` node) has no `children` of its own, so you cannot pass `children` in `descendants` to fill a slot. Replace the slot node inside the instance with a container, then insert into the container:

```js
cardId=Insert(listingsId, { type: "ref", ref: "CardPrimary", name: "EspressoCard" })
mediaId=Replace(cardId + "/mediaArea", { type: "frame", name: "Media", width: 320, height: 200 })
Insert(mediaId, { type: "ref", ref: "ImageBlock", name: "EspressoImage" })
```

Inserting a primitive works the same way:

```js
Insert(mediaId, { type: "rectangle", name: "MediaPlaceholder", width: 320, height: 200, fill: "$surface2" })
```

**Key rules:**
- `Replace(instanceId + "/slotId", {...})` swaps the slot node for new content. It returns the id of the replacement, which is the parent for further `Insert` calls.
- The replacement is a complete node (it needs `type`), not a property patch.
- An entry in `descendants` that includes `type` also replaces the subtree, but it must carry the complete replacement tree.

---

## Mapping descendant keys

Every `id` in a component's tree is a potential `descendants` key. The runtime also accepts a descendant's name when it is unique inside the component; use the id or path when a name matches several nodes. Copy ids from a `Get` of the component, never invent them. The rules for building paths:

**Direct child — use its id as-is:**

```jsonc
"descendants": {
  "label": { "content": "Sign in" }
}
```

**Nested child — join ids with `/`:**

```jsonc
"descendants": {
  "iconWrap/icon": { "icon": "log-in" }
}
```

**Arbitrarily deep — keep joining:**

```jsonc
"descendants": {
  "header/avatar/badge": { "enabled": false }
}
```

Build paths left-to-right by following the tree: parent id `/` child id `/` grandchild id.

**Three things a descendant entry can do:**

| Intent | How |
|--------|-----|
| Override properties | Pass only the properties to change: `{ "content": "New label" }` |
| Replace the node entirely | Include `type` in the entry: `{ "type": "icon", "library": "lucide", "icon": "check" }` |
| Replace a subtree with a complete new tree | Include `type` and the full node: `{ "type": "frame", "name": "Content", "children": [{ "type": "text", "content": "Hi", "fill": "$text" }] }` |

**Worked trace — three paths from one tree:**

```
CardPrimary
├── thumbnail (frame, slot)
├── body (frame)
│   ├── title (text)
│   └── subtitle (text)
└── footer (frame)
    └── cta (text)
```

Valid `descendants` keys from this tree:

```
"thumbnail"           → the slot frame
"body"                → the body wrapper
"body/title"          → the title text node
"body/subtitle"       → the subtitle text node
"footer/cta"          → the call-to-action text
```

`"title"` alone is **not** a valid key here — `title` is nested under `body`, so the path must be `"body/title"`.

---

## Discoverable properties

When you override a descendant, the valid properties depend on the node's `type`. Read the node's current values from the `Get` response to know what type it is and what's safe to pass.

**Common overrides by node type:**

| Node type | Commonly overridable properties |
|-----------|--------------------------------|
| `text` | `content`, `fill`, `fontSize`, `fontWeight`, `enabled` |
| `icon` | `icon`, `library`, `fill`, `width`, `height`, `enabled` |
| `frame` | `width`, `height`, `fill`, `cornerRadius`, `enabled`, `children` |
| `rectangle` | `fill` (including an image fill), `width`, `height`, `enabled` |
| `ref` | `ref` (swap to a different component), `descendants`, `theme` |

**At the top-level ref node**, the properties you can pass are those on the root frame itself (`width`, `height`, `x`, `y`, `theme`, `enabled`, `context`) plus `descendants`. You cannot override internal children directly on the ref — use `descendants` for that.

**Reading current values as a type hint:** if the origin has `"content": "Button"` on a text node, you know `content` is a string. If it has `"icon": "arrow-right"`, you know that field takes an icon name string. Match the type you see, not what you guess.

---

## Component states in instances

Components express their interactive states via theme axes. When a component has `"theme": { "state": "default" }` in its definition, it supports a `state` axis with at least one value — and likely others.

**Discovering available states:**

The `Get` result shows the *active* state, not all possible states. To see all values the axis supports, read the document's variables with `Print(GetVariables())` (which lists the declared theme axes) or check `get_app_state`. In practice, common state values are: `default`, `hover`, `focus`, `pressed`, `disabled`, `loading`, `error`, `success`, `skeleton`. Not every component implements all of them — verify against the tree rather than assuming.

**Setting a state in an instance:**

Pass `theme` on the `ref` node to activate a different state:

```jsonc
{
  "type": "ref",
  "ref": "ButtonPrimary",
  "theme": { "state": "disabled" },
  "descendants": {
    "label": { "content": "Please wait" }
  }
}
```

**Setting a state on a specific descendant** (when only part of the component should change state):

```jsonc
"descendants": {
  "iconWrap": { "theme": { "state": "loading" } }
}
```

**Caution:** Not all components have a `state` theme axis. A component without `theme` in its structure has no states to set — passing `theme` on the ref will create a new axis rather than toggling a designed state, which is usually wrong. Always verify from the `Get` output before setting theme values.

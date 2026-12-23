# Component anatomy: reading and using existing components

Before you can use a component well, you need to read it. Load this when inventory found a component you have not used, an `execute` call with `descendants` fails on a key, or you need to fill a slot or pick a state. The mechanics (`ref`, `descendants`, `variant`, `Replace` on an instance path) are in `execute.md` and in `read_skill({ path: "guide/components.md" })`; this file is how to read a component and choose the override.

## Reading a component's structure

After inventory surfaces a component, inspect it deeply before instantiating:

```js
Print(Get("ComponentId", { depth: 4 }))
```

`depth: 4` is cheap and deep enough to see the children you will override. Scan the result in this order:

1. **`reusable`.** `true` marks a component. On a `variants` node it lists the axes and their values (the first value is the default), and those axes are the component's designed sizes, states, and tones; on a variant inside it, the axis values that variant answers.
2. **Children ids and names.** These are your `descendants` keys. Note which children are `ref` nodes: only a nested instance needs a slash path.
3. **`slot`** on a frame marks a content hole; its array lists recommended component ids, advice rather than a constraint.
4. **`type`** of each child tells you which properties you can override (`pen-schema.md`). Read the current values as type hints: `"content": "Button"` takes a string, `"icon": "arrow-right"` an icon name.
5. **`theme`** on the component pins a theme axis value (such as `mode`) for its subtree. It is not a list of states.

**Example component structure returned by `Get`:**

```jsonc
{
  "id": "CardPrimary",
  "type": "frame",
  "reusable": true,
  "children": [
    { "id": "thumbnail", "type": "frame", "slot": ["ImageBlock", "VideoBlock"] },
    { "id": "body", "type": "frame", "children": [
      { "id": "title", "type": "text", "content": "Title" },
      { "id": "subtitle", "type": "text", "content": "Subtitle" }
    ] },
    { "id": "footer", "type": "frame", "children": [
      { "id": "cta", "type": "ref", "ref": "ButtonPrimary" }
    ] }
  ]
}
```

(Readable ids stand in for the random ids the app generates.)

## Descendant keys

A key is a descendant's id, or its name when the name is unique inside the component. Slashes appear only to reach into a nested component instance: the nested instance's id, `/`, then the id of the node inside its component. Ordinary layer nesting needs no path. From the tree above:

```
"thumbnail"     → the slot frame
"body"          → the body wrapper
"title"         → the title text, although it sits inside body
"subtitle"      → the subtitle text
"cta"           → the nested ButtonPrimary instance itself
"cta/<labelId>" → the label inside that ButtonPrimary instance (the label's id in ButtonPrimary)
```

`"body/title"` is wrong: `body` is a frame, not an instance. Copy ids from a `Get` of the component; never invent them.

**What an entry does depends on `type`:**

| Entry | Effect |
|-------|--------|
| No `type`: `{ "content": "New label" }` | Overrides those properties of the descendant |
| With `type`: `{ "type": "icon", "library": "lucide", "icon": "check" }` | Replaces the descendant with this node |
| With `type` and `children`: `{ "type": "frame", "name": "Content", "children": [ ... ] }` | Replaces the descendant with this complete tree |

At the instance itself, pass properties of the component's root (`width`, `height`, `x`, `y`, `theme`, `enabled`, `context`) next to `descendants`. `Update` cannot change `ref`: to swap a nested instance for another component, replace it with a `type: "ref"` entry or `Replace(instanceId + "/" + nestedId, { type: "ref", ref: otherId })`.

## Filling a slot

Insert into the empty slot through the instance path:

```js
cardId=Insert(listingsId, { type: "ref", ref: "CardPrimary", name: "EspressoCard" })
Insert(cardId + "/thumbnail", { type: "ref", ref: "ImageBlock", name: "EspressoImage", width: "fill_container", height: "fill_container" })
```

A slot often has a fixed size for its empty state. When its content can outgrow it, such as form fields, set the slot to `fit_content` along the side that grows; `fill_container` children do not count there, so give them a size of their own on that side.

A frame that already has children in the component refuses an `Insert`: update or replace those children instead. Replace the slot itself only when an older build refuses the `Insert`, because a replacement drops the slot's own size, padding, and layout. Hide a slot you do not use with `enabled: false`. (`guide/components.md` of desktop 2.0.6; not run here.)

Prefer the slot's recommended components. Leave the slot itself empty in the origin component.

## Component states in instances

A component's designed states come in one of two forms. Find out which before you set anything:

- **A `state` axis on a `variants` node** (the runtime's structure). Pick the state with `variant` on the `ref` and switch it with `Update(instanceId, { variant: { state: "disabled" } })`; list every axis that should not fall back to its first value.

  ```jsonc
  { "type": "ref", "ref": "Button", "variant": { "state": "disabled" }, "descendants": { "label": { "content": "Please wait" } } }
  ```

- **A `state` theme axis**: the component's colours bind variables whose values are themed on `state`. `Print(GetVariables())` lists the axis under `themes`. Pick the state with `theme: { state: "disabled" }` on the `ref`, or on one descendant when only that part changes. A `theme` value for an axis no bound variable uses changes nothing.

A component with neither has no designed states. Build them before you rely on them ([`states.md`](states.md)); the accessibility gate in `SKILL.md` requires default, hover, focus, and disabled.

# css

Style sheets, selectors, the cascade and computed styles. `src/style.kova` and `src/tables.kova` hold what layout and
painting read.

## The style engine

```kova
var e: css::StyleEngine = css::StyleEngine.new(document, css::Environment.desktop(1280.0, 720.0, 1.0))
var states: css::NodeStates = css::NodeStates.new()
e->load_style_elements(mut d)              // the `<style>` elements, for pages without someone who loads sheets; or:
let sheet: u32 = e->add_sheet(mut d.atoms, text, media, address, quirks)
e->set_owner(sheet, element)               // the `<style>` or `<link>`: `@scope {}` without a start begins around it
e->set_sheets(d, root, [sheet])            // the sheets of the document or of a shadow root, in their order
e->set_import(rule, sheet)                 // what an `@import` rule brought
e->set_environment(environment)            // size, scale, `dark`, `reduced_motion`, `print`…
e->update(mut d, mut states)               // after anything changed; nothing to do costs nothing

e.style_id(node) StyleId                   // 0: no box, it or something above it is `display: none`
e.style(node) Style    e.style_at(id) Style    e.styles
e.before(node)  e.after(node)  e.marker(node)  e.pseudo_id(node, css::PseudoElement.Placeholder)   // 0: none
e.tables                                   // StyleTables, which the ids in a `Style` name
e.changes                                  // List<StyleChange { node, pseudo, before, after, kind }>: whoever lays out empties it
e.containers                               // the size of each size container, put there by layout

e->computed_text(d, states, node, pseudo, property, used) ?String    // getComputedStyle
css::computed_names()  css::wants_box(property)
```

- Lengths in a `Style` are in pixels of the screen: `zoom` is applied to them, and `Environment.scale` is a zoom above
  the root's (`Style.zoom` has both). `computed_text` takes them out again; what layout puts in `containers` and
  `UsedBox` is in pixels of the screen too. All its fields are physical and used as they are: borders without a style
  have no width, `display` is blockified, `overflow` pairs are settled, `decorations` holds the lines of ancestors.
- `Environment.desktop` takes the screen to be as large as the viewport: `screen_width` and `screen_height` are for a
  window or a frame that is smaller.
- `overflow_clip_box` is the box that `overflow_clip_margin` is counted from.
- Equal styles have one `StyleId`, and equal lists one id in `StyleTables`: comparing ids compares them.
- `appearance` of controls is `Auto`, as in Chromium: the element's name and type say which control it is.
- `noscript` has no style while the environment has `scripting`.
- An element that isn't in the tree has no style. Slots and shadow trees are walked as the flat tree.
- `e.style_at(0)` is the style of the initial values.

### What is styled again

`update` reads `dom.mutations`, `dom.reslotted` and what changed in `states`, and styles only the elements a change can
reach: each class, id, attribute, state and place among siblings has an entry in `effects.kova` that says which way the
rules that name it reach (the element, what is below, siblings) and which keys an element must have to be reached.
`:has()` works the same way from the other end. `notice.test.kova` compares it with styling everything again on random
trees, sheets and changes.

**Whoever drains `dom.mutations` calls `e->notice(d, mut states)` first.** Records drained without it are seen (their
numbers jump), and everything is matched again. So does whoever calls `d->release(node)`: else the records name nodes that are
gone, and everything is matched again too.

### The CSSOM

```kova
e.sheet_top(sheet) u32                      // the rule that holds the top rules of a sheet: e.rule(it).children
e.rule(rule) css::Rule                      // kind, parent, children; ids stay
e->rule_text(d.atoms, rule)                 // cssText, as Chromium writes it
e->insert_rule(mut d.atoms, …) u32!css::CssError    e->delete_rule(parent, at) !css::CssError
e->inline_block(d, node) u32                // `element.style`: a block, read and changed with the `block_…` functions
e->set_inline(mut d, node, block)
e->supports(name, value)  e->supports_condition(mut d.atoms, text)
e->media(text) u32  e.media_matches(query)  e.media_text(query)
e->font_faces() List<css::FontFace>
e->font_descriptors(rule)  e->set_font_descriptor(rule, name, value) bool  e->set_font_text(rule, text)   // `@font-face`'s style
e->palette_rule(rule)  e->feature_families(rule)                  // `@font-palette-values`, `@font-feature-values`
css::style_names()  css::is_descriptor(name)                      // every name a CSSStyleDeclaration answers to
```

`cmd/rules` compares the rules of 156 sheets (2 differ: `@page` margin rules and `(width: 0)`) and 44 insertions (none
differ) with Chromium's.

### What the engine asks for

- **Sizes of containers.** `e.containers->put(node, css::ContainerSize{…})` after layout; the next `update` styles again
  only what asked for the size of one that is another now (`@container`, `cqw` and the like).
- **Measures of fonts**, for `ch`, `ex`, `cap`, `ic`, `lh` and `rch`…: `e.wanted_metrics` lists the fonts the last
  `update` had to guess (`FontKey { family, size, weight, stretch, style }`, the fields of `Style`). Answer each with
  `e->set_font_metrics(key, css::FontMetrics{ zero_width, ideograph_width, x_height, cap_height, line_height })`, in
  pixels of `key.size` and not rounded, empty the list and call `update` again, until nothing is wanted (a size in `ch`
  may ask for one more font). `e->fonts_changed()` when fonts came or went.

### What a change means

`StyleChange.kind` is `Tree` (other boxes), `Layout` (other sizes or places) or, once the caller sets `e.tells_paint`,
`Paint`: every box stays where it is and only looks or behaves otherwise. The boxes still name the old `StyleId` then, so
the caller has to give them the new one before it paints.

### Transitions and animations

```kova
e->animate(d, now, begins)                   // a frame: moves everything to `now` (ms), and begins what new styles ask for
e.is_moving() bool    e.next_motion() ?f64   // whether another frame is wanted, and when at the latest
e.motions                                    // events that wait, and every animation with its times and its effect
```

Transitions, `@starting-style`, `transition-behavior`, `@keyframes`, every `animation-…` property, additive and accumulated
effects, and what `element.animate()` needs (`src/scripted.kova`): one model for all three, and `packages/web/src/animations*.kova`
puts the Web Animations API on it. A frame styles only what moves; what only paints otherwise (opacity, colours) is told as
`Paint`, and a transform moves no box but its own.

`kova run cmd/motion` compares how 1,689 pairs of values mix at seven places with Chromium: 1,481 are equal to the letter as
animations and 1,630 as transitions. What is left is `calc-size()`, `path()` with other commands and sums of unlike filters.

### Highlights, addresses, files

- `::first-letter`, `::first-line` and `::marker` take only the properties of `tools/places.txt`. The style of a first letter is
  made at the end of `update`, when all below its block has one: its parent is the element whose text the letter is in, which
  `src/first_letter.kova` finds on the tree of nodes. When that text or an element on the way to it changes, the letter's style
  is among the `changes`.
- A `use` element shows a copy, in which everything has a style of its own: it inherits from the `use` element, and selectors see
  nothing above or beside the copy. `e.copy_of(within, user) u32` numbers the copy that `user` shows, itself standing in the
  copy `within` (0 is the document); 0 is no copy, as when an element would show itself. `e.copied(copy)` is the element it was
  made from and `e.style_in(copy, node) StyleId` the style there. The numbers hold until the next `update`, after which `changes`
  names the `use` elements of the document that show something else, with their own style before and after. Nothing moves inside
  of a copy: animations and transitions there show the style of the rules. `:host` finds nothing in one.
- What a `use` element shows of another file (`Dom.set_far_use`) is such a copy as well. Of the styles there hold the file's own
  `style` elements, once `e->load_far_styles(d, document, address)` read them, and the attributes; the page's sheets say nothing,
  but what the `use` element has is inherited. Its media rules see a window without a size, light and without a pointer.
  What it refers to there (gradients, `clipPath`, `mask`, `pattern`, `marker`, `filter`, all in them) isn't in the copy and has the
  styles that it has in the file, told by `e.style_id(node)` and `e.style_in(0, node)`, and for `use` elements in it by
  `e.copy_of(0, user)`. No viewport there has a width, and fonts are 1px large until the file gives a size.
- `e->highlight_id(d, states, node, name) StyleId` is the style of `::highlight(name)` on an element, 0 when no rule there or
  above has one; `::selection` is the pseudo-element `Selection`. Both inherit from the parent's highlight and not from the
  element. `t.gives_color(style)` tells whether it has a colour for the text or leaves the element's.
- What the built-in controls are made of are pseudo-elements too: `e.pseudo_id(field, PseudoElement.SpinButton)` is the style
  of `::-webkit-inner-spin-button`. They have a style only once a rule of the page names a part of that control, and then all
  of its parts have one; with 0 a control looks as it always does. Each inherits from the part around it
  (`SliderContainer` > `SliderTrack` > `SliderThumb`; `DatetimeEdit` > `DatetimeFields` > `DatetimeYear`), and the rules of
  Chromium's own sheet are in it. `display` is `None` for the parts of a `progress` that the browser draws by itself. For
  `PickerIndicator`, `appearance: Auto` is the browser's icon, which goes where `background-size` and `padding` put it. How
  long a value is (`ProgressValue`, `MeterOptimum`…) and the colour of `ColorSwatch` are the control's to say.
  `kova run --release cmd/parts` compares them with `tests/control_parts.tsv`.
- Such a part has states of its own, as `::file-selector-button` and the parts of scroll bars do:
  `states->set_part(field, PseudoElement.SliderThumb, STATE_HOVER, true)` is `::-webkit-slider-thumb:hover`.
- `e->set_base(address)` is the document's address. Every `url()` in a `Style` is absolute, against its sheet or the document.
- `e.tables.wanted_files` grows by the addresses that something shows. What only elements with `display: none` name isn't there.

### Speed

`kova run --release cmd/bench -- page.html sheet.css` on the 342 KB of CSS of a Tailwind application (one core):

| | this engine | Chromium 145 |
| --- | --- | --- |
| parse the sheet | 1.1 ms | |
| index its rules | 0.4 ms | |
| first pass, 2,082 elements, 348 styles | 2.8 ms | 14.6 ms |
| first pass, 2,077 elements, 1,887 styles | 7.3 ms | 27.5 ms |
| one class changed | 0.007 ms | |
| one element hovered | 0.003 ms | |
| one element more | 0.005 ms | |

### Compared with Chromium

`tools/compare.py tests/*.html [dark]` compares every longhand of every element with what `getComputedStyle` gives in
Chromium 145 (`cmd/computed` prints ours). `tests/defaults.html` has every HTML element and input type.

The web platform tests run in `packages/web/cmd/wpt`. Of what Chromium passes, on 2026-12-28:

| | We pass | Chromium passes |
| --- | --- | --- |
| `css/css-transitions` | 2,948 | 2,954 |
| `css/css-animations` | 1,215 | 1,220 |
| `web-animations` | 3,841 | 3,848 |
| `css/css-variables` | 508 | 508 |
| `css/css-fonts` | 8,170 | 8,266 |
| `css/css-properties-values-api` | 897 | 1,227 |
| `css/selectors` | 5,047 | 5,056 |
| `css/cssom` | 3,747 | 3,833 |
| `css/css-color` | 10,971 | 10,992 |
| `css/css-cascade` | 1,515 | 1,578 |
| `css/css-conditional` | 2,723 | 3,090 |
| `css/css-pseudo` | 655 | 746 |
| `css/css-values` | 6,245 | 9,039 |

What is missing: the CSS Typed OM (324 tests of registered properties), scroll-driven timelines and their ranges in keyframes
(`entry 10%`), ranges in `style()` (`style(--a > 10px)`), `sibling-index()` as a number, `math-depth` and `font-size: math`, `-webkit-gradient()`, `calc-size()`.

`kova run cmd/values` compares how 8,135 values are parsed and written with what Chromium made of them (8,114 are the same),
`kova run cmd/blocks -- --computed` 2,951 computed ones (23 differ).

`cmd/fuzz` looks for texts that a parser never finishes: pieces of sheets, selectors and documents joined at random and read as a
sheet, a `style` attribute, a condition and HTML. `cmd/fuzz values` animates between two values of a property, one animation on
top of another, and looks for a pair with nothing right between them. On 2026-12-28 they and the Web Platform Tests found three
loops without an end, one of which had taken 65.9 GB, and an index past the end of an interpolated `inset()`. It mixes in numbers
that no field holds, `1e999` and `calc(infinity)` among them. Run it with a cap on memory and a timeout, and only from a build with
bounds checks, as the release settings here have them: without checks it only finds loops. 3,700,000 pairs and 300,000 texts
passed on that day.

## Selectors without a style engine

```kova
let found: css::Selectors!css::SelectorError = css::parse_selectors(text, mut d.atoms)   // compiled for this Dom's names
x.matches(d, node, scope, states) bool       // scope 0: `:scope` is the root element
x.first(d, root, states) dom::NodeId         // querySelector: 0 is none; `root` is `:scope`; shadow trees aren't entered
x.all(d, root, states) List<dom::NodeId>     // querySelectorAll
x.closest(d, node, states) dom::NodeId
```

`css::NodeStates.new()` is an empty table and right without a page: what the tree and the attributes tell (`:checked`,
`:disabled`, `:placeholder-shown`, `:link`, `:lang()`, `:empty`…) comes from there. A page fills it:
`states->set(node, css::STATE_HOVER, true)`. Form states (`STATE_CHECKED`, `STATE_INVALID`…) count once
`STATE_FORM_KNOWN` is set for the node. With `dir=auto` a field runs the way its value does: that is the `value` attribute, or
the text in a `textarea`, until `states->set_value_direction(node, value)` tells what it holds.

# layout

Boxes and their geometry, as Chromium 145's LayoutNG makes them, to 1/64 px. It reads a `dom::Dom`, computed
`css::Style`s and a `gfx::FontSystem`, and leaves plain lists that `paint` and the bindings walk.

## State

| Part | State |
|---|---|
| Block, floats, margin collapsing, inline, bidi, replaced, form controls, flex, positioned, relative, transforms | there |
| Grid with subgrids | done |
| Tables, with collapsed borders | done |
| `fieldset` and `legend` | done |
| Columns | rows, balancing, spanning boxes, breaks; not between the rows of tables, flex containers and grids |
| Scrollable overflow, scroll ranges, sticky offsets | done |
| Hit tests, carets, `offset*`, `client*`, `scrollIntoView` | in `web`, from the lists below |
| The inside of an SVG drawing | asked for, not laid out, but for HTML in `foreignObject`: see Drawings |
| Incremental updates | done: keep one `Layout` and tell it what changed, see below |

## An update

```kova
var l: layout::Layout = layout::Layout.new()
// `styles` implements `layout::StyleSource`; `contents` tells natural sizes, typed text and the top layer.
l->update(d, document, styles, contents, mut fonts, 800.0, 600.0)
let r: layout::Bounds = l.bounding_rect(node)      // getBoundingClientRect, px
```

`Fonts` is the caller's (`Fonts.over(system)`) and is lent for the time of the call. `Fonts.changed()` after a font of the
page arrives. Scrolling asks for no layout: see below.

On a phone whose window shows a page wider than itself, `l->fixed_viewport(width, height)` tells the larger size that
`position: fixed` goes by (`innerWidth` and `innerHeight` there), and another `update` places those boxes anew. The
initial containing block and `vw` stay the size given to `update`.

## Changes

`l.version` counts the updates that did more than paint: while it stands still, no box moved or came.

Keep the same `Layout` and call `update` again: it makes the boxes of what changed, lays out those and the boxes their
sizes reach, and gives what a new `Layout` would. It returns at once when nothing changed. Before it:

- `l->styles_changed(engine.changes)` after each `StyleEngine.update`, before the changes are cleared.
- `l->contents_changed(node)` when `Contents` says something else of a node: a natural size, a typed text, a chosen
  option, a fraction, an `object` or `embed` that has nothing to show (`fallbacks`: it is an ordinary element with its
  children then). Changes of `contents.top_layer` are found without it.
- `l->picture_changed(source, address)` when `Contents.pictures`, `drawings` or `loading` do, for an image of `content` or
  `list-style-image`.
- `l->fonts_changed()` with `Fonts.changed()`.
- `l->notice(d)` by whoever drains `Dom.mutations`, before draining. `update` calls it too. When records were drained
  unseen, all boxes are made again.
- `l->all_changed()` when in doubt.

Box ids, style indexes and line sets are used again after a change: keep none of them over an `update`. `generations`
tell a node id that was given to another node.

A page like an application's, with the 174 KB of CSS of a Tailwind application (`churn <fonts> --time sheet.css rows`,
release build, one core, without the time of the style engine):

| | 3,086 nodes | 4,994 nodes |
|---|---|---|
| First layout | 3.3 ms | 5.5 ms |
| One text | 0.12 ms | 0.19 ms |
| Padding of one element | 0.12 ms | 0.19 ms |
| Row put in, or taken out | 0.13 ms | 0.20 ms |
| One transform after another | 0.004 ms | 0.006 ms |
| Colour of one element | 0.001 ms | 0.003 ms |
| Nothing | 0 | 0 |

Measured on a quiet machine before release builds checked their sums, which costs 10 to 20% (both builds in turn).

A table of 200 rows and 7 columns (`--table`, 4,424 nodes) takes 3.5 ms at first and 0.4 ms after a new text, since the rows
below are placed again.

`cmd/churn` changes random pages step by step, and compares each step with a new `Layout`, box by box and line by line
(`Layout.difference_from`): all 160,000 changes on 8,000 pages (`churn <fonts> 1 8000 20`), one in eight in quirks mode, leave
what a new layout has.

## Coordinates

- `i32` in 1/64 px, physical (x to the right, y down), in the fields `x y w h` of `Geometry`, `Fragment`, `Line`, `Rect`.
  `Bounds`, `Quad` and `Matrix` are `f64` px.
- `Geometry.x, y` is the corner of the **border box** from the corner of the border box of `Geometry.container` (a box
  id; 0 for the root). The container is the block that laid the box out, for out-of-flow boxes their containing block:
  not always `tree.parent(b)`.
- `Fragment` and `Line` are from the corner of the border box of the block that holds the lines.
- Not baked in: relative and sticky offsets (`l.place_of(b)` is `Geometry.x, y` with them), scroll offsets, transforms.

## Boxes: `Layout.tree`

`tree.root` is the viewport's box; the box of `html` is in it, and the boxes of the top layer after that. Walk in tree
order with `tree.first(b)`, `tree.next(b)`, or `tree.next_box(b, top)`; 0 ends. `box_of(node)` goes from a node to its
box. For a box `b`: `tree.kind(b)`, `tree.part(b)`, `tree.boxes[b].node`, `tree.has(b, FLAG)`, and `tree.style(b)`, the
`BoxStyle` layout reads, whose `id` is the `css::StyleId` for all else.

- `part` says whether the box paints its style's background, border and so on: `Main`, `Before`, `After`, `Marker`,
  `Placeholder`, `Backdrop`, `FirstLetter` do. `Anonymous`, `BlockInInline`, `DetailsContent`, `FieldsetContent` and the insides of
  controls stand for no style of their own, unless `tree.is_styled_part(b)`: see Controls.
- `kind == Text`, `Inline`, `Break`, `WordBreak` have **no geometry**: they are fragments of their block's lines.
- `::first-letter` cuts a text in two. The box of the text node (`box_of`) keeps the rest: `boxes[b].extra` is the byte
  of the node's data where it starts. Right before it stands `tree.pseudo_box(element, Pseudo.FirstLetter)`, `Inline` or a
  floating `Block`, with a `Text` of the same node that has the bytes before: `tree.letter_of(b)`, 0 when nothing was cut.
  `append_quads` of the text gives those of both. The letter has the style that `css` works out from the element; Chromium
  has it inherit from the element that the text is in, which shows when a paragraph starts with, say, `<b>`.
- `kind == Replaced` is `img`, `canvas`, `video`, `iframe`, a root `svg`: the contents go in its content box. Only an
  `svg` may have children: see `foreignObject` under Drawings.
- An image that failed has the flag `FAILED` and is a block: its anonymous `Replaced` child, 16 x 16, is the place of the
  broken picture's sign, and its text a generated `Text`. One with a size of its own and nothing to say is `Replaced` itself.

`Layout.work.geo[b]` is a box's `Geometry`: border box, used `margin`, `border`, `padding` (top, right, bottom, left)
and the space of scroll bars (always 0 in headless Chromium, which hides them). What `scrollbar-gutter: stable` keeps free
is not in there but in `work.padding_box(tree, b)`; that of the root element is the viewport's, `tree.view_gutter`.
`work.is_laid_out(b)` is false for boxes that take no part, such as the contents of a closed `details`.

An element with `display: contents` has no box. Text right in it that looks otherwise than text of the nearest box would
stands in an anonymous `Inline` box with the element's style.

### Controls

The control's own box is a block, or a flex container for a `select` and a range. Inside, all of the control's `node`:

- Text fields: `InnerEditor`, whose lines are the value, and `Placeholder` before it while the value is empty, with the
  style of `::placeholder` and its text on the same baseline. `search`, `number` and a field with a `list` have the
  editor in an anonymous flex box, with a `ClearButton`, `SpinButton` or `Picker` beside it: Chromium shows the first
  two only under the pointer or with the focus, and they take their room always.
- Dates and times: in the same row an `InnerEditor`, with an anonymous inline box for each part that can be changed and
  texts between them, and the `Picker`. `Contents.values` has the text as the user reads it; without one the empty
  field's hint is shown.
- `select`: `InnerEditor` is the label's box, which cuts the text off before the arrow. A list box has its options as
  blocks. An `option` holds one generated `Text` with its label (`option_label`): elements in it have no boxes. An
  `optgroup` has an anonymous block with its label above its options.
- Ranges: `Track`, and in it `Thumb`, placed by `Contents.fractions` or else by the value and `min`, `max`, `step`.
  With a `list`, and with `appearance: slider-vertical` in horizontal writing, an anonymous flex box is around the track.
  Which way the values grow is what the style of the thumb's own box says (`wd`), not that of the control.
- Files: `InnerButton` and the text after it.
- `progress` and `meter`: nothing.

`::before` and `::after` of checkboxes, radios, ranges, files, dates and times are children of the control's box too, beside
what is listed here.

Once a rule of the page names a part of a control (`::-webkit-slider-thumb` and its like), `css` has a style for each part
of that control, `Pseudo.Inside`, and the control gets the tree that Chromium has inside, box by box. These boxes have a
style of their own (`tree.is_styled_part(b)`), and `tree.control_part(b)` is the pseudo-element. New parts among them:
`SliderFrame` around `Track`; `FieldFrame` around the editor and what is beside it; `DateFrame` with an `InnerEditor` of
inline boxes, `DateField` for a value and `DateSign` for what stands between two; `SwatchFrame` and `Swatch`;
`GaugeFrame`, `GaugeBar`, `GaugeValue`. A part with `display: none` or `contents` has no box. What Chromium sets whatever
the rules say is set here as well: the size of a thumb that it draws, the width of a date, the length of a value.

A field shows the arrow of its `list` only while the `datalist` has an option that can be chosen, and a range with a list
is 22 px high for the ticks.

`cmd/controls` compares all of these with Chromium's shadow trees on `testdata/controls/*.html` (`oracle/controls.sh`
asks for them again), and `cmd/compare` those that are shown on any page: `p` lines of a dump. `pages.py --controls` makes
random controls with random rules for their parts: all 800 pages of the seeds 40000 to 40299 and 50000 to 50499 are equal,
box by box.

### Fieldsets

A box of kind `Fieldset` holds the legend that is shown, with the flag `LEGEND`, and then a box of part `FieldsetContent`
with everything else, which has the padding, the scroll bars and the inner `display`. The style of the fieldset's own box
shows its overflow whatever the element's says (`is_scroller` still tells); `l.scroller_of(node)` is the box that scrolls.
The border is drawn from the middle of the legend and left open behind it, by whoever paints.

### Tables

Kinds `Table`, `TableSection`, `TableRow`, `TableCell`, `TableColumnGroup`, `TableColumn`, and captions, which are blocks. The
`Geometry` of the `Table` box has its captions in it: a table's background and borders go around its grid alone, and
`l.work.table_of_box(b)`, a `TableState`, says where that is and all else that isn't in the boxes:

- `grid_start`, `grid_size`: the grid on the block axis (y and height, unless the table is written vertically), from the
  corner of the border box. On the inline axis the grid is as wide as the box.
- `rows` and `cells` in the order they are shown (header first, footer last); `columns`, whose `offset` counts from the
  inline start of the grid's content, border spacing included.
- Sections, rows and columns have a `Geometry`. That of a `col` or `colgroup` is in the table, over all of its columns: their
  backgrounds are painted in each cell, as those of rows and sections are. `Geometry.border` of such parts is what their style
  says; nothing paints it.
- A row or cell with `HIDDEN_PART` in `Geometry.flags` isn't painted or hit, nor is what is in it.
- `borders` when `border-collapse` is `collapse`: then `Geometry.border` of table and cells is half of the lines around them,
  which are drawn once, over the cells: `l.collapsed_lines(b)` lists them, each with its middle line in the table's box, its
  `width`, and in `edge` the `box` and `side` whose style has the line's look. Where lines meet, the wider one goes through,
  then the one of higher `rank`, then of lower `edge.order`.

### Columns

A box with columns (the flag `MULTICOL`) has its children in flow, and floats, in one tall strip as wide as a column. Their
`Geometry` is in the strip, which can be taller than the box; that of out-of-flow boxes that the container holds is where they
are shown. `work.column_flow(tree, box)` tells how the strip is shown, and is null for other boxes:

- `flow.pieces(size)`, for a container of `size`, are the pieces of the strip in their order: a column, or a box that spans
  all columns (`is_spanner`). `shown` is where the piece is in the container, and what lies at `p` in the strip is shown at
  `p + by`, in any writing mode. To paint, draw the subtree once for each piece with `by` added, clipped at the piece's ends
  along the blocks (columns to the sides aren't clipped between them).
- `flow.parts` are the rows of columns and the spanning boxes, `flow.columns_in(size)` the rects of the columns alone.
  `work.column_shift(tree, container, child, box, rect)` is how far the part of a child with that rect, in the strip, is from
  where it is shown.
- `LINE_AT_COLUMN_END` tells that a line without height stands at the end of a column, where its offset in the strip is also
  the start of the next one.
- `bounding_rect`, `client_rects`, `append_quads`, scroll extents and static positions know about columns already: a box that
  is cut has a rect for each piece, and one without height where only its contents go on.

Nothing is laid out again for a cut: `src/columns.kova` moves what is laid out. Replaced elements, scroll containers, lines and
`break-inside: avoid` aren't cut. Flex containers, grids, tables and columns in columns aren't cut either while they fit in a
column, where Blink breaks between their rows.

## Lines: `LineSet`

A block with `INLINE_CHILDREN` holds lines: `l.line_set(b)`, and `l.items_of(b)`, the text and items they were made of.

- `lines[i]`: the line box, its `baseline` from its top, and `first ..< end`, its fragments. `LINE_EMPTY` lines have no
  height.
- `fragments` are in the order in which a line is painted: an inline box comes before what is in it, and `inside` says
  how many of the following fragments that is. `fragments[0]` is none. `next` leads to the same box's next fragment
  (`work.first_fragment[box]` is the first); `FRAGMENT_LEFT` and `FRAGMENT_RIGHT` say whether the box's edge is on it.
- Inline boxes that show nothing have no fragment. Those with a background, border, padding, margin, shadow, outline, a
  position or a stacking context of their own have one on each line.

| `kind` | what to paint |
|---|---|
| `Text` | `start ..< end` bytes of `items_of(b).content()`, on the baseline `y + text_baseline(b, f)` |
| `Box` | background and border of the inline box, in the fragment's rect |
| `Atomic` | the box `f.box`, with its own `Geometry` and contents, as if it were a stacking context |
| `BlockInside` | the box `f.box`: blocks that stand inside an inline box |
| `Hyphen`, `Ellipsis` | what was added at the end of the line, shaped without `letter-spacing`; `f.box` is the text or `<br>` it follows, and it counts in the rects of the inline boxes around that |

Relative and sticky offsets aren't in the fragments: a fragment of an inline box, or of a text in it, is painted moved by
`l.inline_shift(box)` (of the text's parent), which sums them up to the block.

Skip fragments with `FRAGMENT_HIDDEN` (cut by `text-overflow`) and `FRAGMENT_UNPAINTED` (an inline box where it
stands around a block). Floats and out-of-flow boxes among the text have no
fragment: they are boxes of the tree, with a `Geometry`.

**Glyphs.** `l.append_glyphs(b, f, mut fonts, mut runs)` shapes a fragment into `gfx::GlyphRun`s, in visual order. The
pen starts at `f.x` on the baseline; advances have letter, word and justification spacing in them. `fragment_style(b, f)`
has the style. Text of a vertical writing mode comes as in a horizontal line, to be turned a quarter around the
fragment's top right corner.

**List markers.** An outside marker is a `Marker` box, first child of its item, with lines of its own; an inside one is
inline. A disc, circle, square or disclosure triangle is a `Text` fragment for which `symbol_rect(b, f)` gives the
rect to draw it in, `symbol_sign(f)` which it is, and `append_glyphs` nothing. An image of `list-style-image` is a `Replaced` box
in the marker. A `::before` or `::after` that is a list item has a `Marker` as its own first child, which
`tree.pseudo_box(node, Pseudo.Marker)` doesn't find: that is the element's.

**Counters.** `src/counting.kova` follows Blink's `CountersAttachmentContext` and `ListItemOrdinal`, which know nothing of
each other: the number in a marker and `counter(list-item)` can differ. In Chromium the counter also depends on when it is
written: with the boxes of a new document it takes no notice of `value`, and a `reversed` list without `start` begins at 1;
as soon as anything in the document has counters written again, both are right. `tree.recounted` says which of the two it is;
set it on a layout that is to be equal to one that has seen changes. The predefined counter styles are all there, as measured
(`src/testdata/counter_styles.txt`); `@counter-style` has no effect yet.

**Images of styles.** `content: url()` and `list-style-image` make `Replaced` boxes: `tree.shown_images` has the place in
`StyleTables.images` of what each shows, also for an element whose `content` is an image alone, which shows that instead of
its contents. Tell the natural size of a picture in `Contents.pictures`, by the address in the style, once it has loaded, and
call `l->picture_changed(source, address)`. Until then it has no size, and a list item has the sign of its
`list-style-type`; it stays so when the picture fails. An address in `Contents.loading` keeps the item's place for the image
instead, with no size, as Chromium does until it knows. Chromium then gives the sign the margins of an image until the item's
style changes; here it has its own. Gradients need nobody to tell. The density in an `image-set()` doesn't count for the
addresses in `Contents.drawings`, which are SVG.

## Scrolling, clips, transforms

On the way down from a box to a box it contains: add `l.place_of(child)`; take away `scroll_of(b)` when
`tree.style(b).scroll_container` (for the viewport, unless the child is `fixed`); and turn by `own_transform(child)`,
a matrix about the child's own border box. `tree.transforms[style.transform]` has `perspective`, its origin and
`preserve_3d` for the container's part.

`work.padding_box(tree, b)` is what `overflow` clips to (`style.overflow_x`, `overflow_y`; `overflow_clip_margin` widens
it for `clip`). A box is clipped by the scrollers between it and its container only when they are on its chain of
`Geometry.container`s. Radii and `clip-path` are the style's.

`l.scroll_range(b)`, in whole px: `w` and `h` are `scrollWidth` and `scrollHeight` of any box, `min_x ..= max_x` and
`min_y ..= max_y` where a scroll container can be scrolled to (below 0 where its contents overflow to the left or to the
top). `exact_w` and `exact_h` are the sizes in 1/64 px, before they are rounded. `tree.root` is the viewport. `l->scroll_to(node, x, y)` goes as near to an offset as it can, on whole px, and says
whether that moved it; `scroller_of(node)` is the box it moves. `update` pulls back what is scrolled too far and lists it
in `pulled_back`. `work.overflow[b]` is the scrollable overflow rect behind it all, from the corner of the border box.

`l.place_of(b)` has the sticky offset for where things are scrolled to right now (`l.sticky_offset(b)` alone): walk
again after a scroll.

`BoxStyle` also has what orders painting: `position`, `float`, `visibility`. Ask the tree what makes a stacking context,
`l.tree.stacks(b)`, and where it stands among the others, `l.tree.z_of(b)`: the items of flex containers and grids take
`z-index` without a position, and `contain` means nothing for inline boxes and rows, which no style tells. For the same reason
`tree.holds_absolute(b)` and `tree.holds_fixed(b)` say what is placed in a box, not `contains_absolute` and `contains_fixed`
of its style alone.

## Drawings

What is inside an `svg` has no boxes, but for HTML. `Drawings` answers for it from the tree and the styles, when asked, so that a page
pays nothing for its icons; `update` only measures texts and pictures (`l.drawn`). It borrows its parts, so write it where
it is used:

```
layout::Drawings{ layout: l, dom: d }.bounding_rect(source, node)
```

- `bounding_rect` is that of any element, with a box or in a drawing; `quad` is the turned shape in the window, null for
  what isn't shown (nothing in `defs`, `symbol`, `clipPath` is: no client rects).
- `bbox` is `getBBox()`, `near_matrix` `getCTM()`, `screen_matrix` `getScreenCTM()`.
- `hit(source, box, x, y)`, with px from the corner of the border box of an outermost `svg`: the topmost element there by
  `pointer-events`, fills, strokes and clip paths, and its text node. `element` is 0 where only the `svg` itself is.
  What a `use` shows counts as the `use`. `hits(source, box, x, y, true)` gives all that is there, from the top down, with
  each `foreignObject` at its place in the order wherever the point is: its box is hit as any other.
- `spot(source, node)` is where an element draws: `matrix` from its units to px of the `svg`'s box, and the size of the
  nearest viewport for percentages. `outline` is the path of a shape in its own units, `pen` its stroke, `extent` the box
  around it, `stroked_extent` the same with strokes: what `transform-box` calls `fill-box` and `stroke-box`. Both are null
  for what counts for nothing in a group; `own_extent` is the box of the element for itself, also when it is empty. Make a
  `Spot.at(matrix, w, h, copy)` for what stands in no drawing: the parts of a clip path, a mask, another file.
- `l.drawn.texts` holds the pieces of each `text` with their baselines; in a `textPath` a piece is one character. Those past
  the ends of their path have none: they count in `bbox` and are characters of size 0, as in Chromium.
- What a `use` shows is a copy with styles of its own. `Spot.copy` tells which one a spot is in, 0 for the document: ask
  `source.style_in(at.copy, node)` for the style of what is drawn there, and go into a `use` only where
  `source.copy_of(at.copy, node)` isn't 0. That is the copy inside, also when its original stands in a tree that isn't shown.
- `characters(source, fonts, node)` are those of a `text` or a part of one, one entry for each UTF-16 unit, with how far
  along its piece each starts and ends: for `getStartPositionOfChar` and the like.

Each `foreignObject` that shows has a box, `tree.is_island(b)`: a block, a child of the box of the outermost `svg`, that
holds all boxes in it, the fixed ones too. Its transform takes it into the drawing, so that whoever goes through boxes and
their transforms (rects, layers, hits) needs nothing else. `tree.islands` lists them. Only their order among the shapes is
the drawing's: a shape after a `foreignObject` covers it. `hit` leaves them out.

Missing: vertical text, `baseline-shift`, basic shapes in `clip-path` for hits. `cmd/drawings` compares rects, boxes,
matrices, the ends of characters and a grid of hits with what Chromium said of `testdata/drawings/*.html`: all are equal
but the characters of right-to-left text, which stay in the order they are written in (`oracle/drawings.sh` asks it again).

`path_of_data(text)` reads a path as it is painted, with arcs as conics; `path_of_data_in_cubics(text)` as Blink measures it
(`getTotalLength`, `getPointAtLength`), with cubic curves for arcs.

## Checked against Chromium

`cmd/compare/dump.sh` has Chromium (in the oracle's container) write down pages: their tree, computed styles and rects.
`cmd/compare/compare.sh` lays them out with those same styles, so that only layout is under test, and lists what differs
by more than 1/64 px:

```
node cmd/compare/list.mjs css-flexbox > pages
cmd/compare/dump.sh ../../.suites/wpt /var/tmp/dumps < pages
kova build && cmd/compare/compare.sh /var/tmp/dumps results < pages            # --scroll: scrollWidth and scrollHeight
kova-out/dev/compare --show --tree /var/tmp/dumps/css/css-flexbox/x.html.dump   # one page
```

With `--cascade --dumps <dir> --root <dir of the sheets>` the pages are styled by `css` from their own sheets, and the sizes of
containers and fonts go back to it as in a page.

Pages of `.suites/wpt/css` that need no script, with the rects of **all** their elements equal:

| Folder | Pages | Equal |
|---|---|---|
| css-flexbox | 1166 | 99.7% |
| css-text | 1498 | 90.7% |
| css-display | 218 | 97.2% |
| css-sizing | 585 | 99.1% |
| css-overflow | 617 | 90.0% |
| CSS2 | 8725 | 99.2% |
| css-align | 181 | 97.8% |
| css-position | 124 | 98.4% |
| css-grid | 1864 | 98.0% |
| css-tables | 157 | 98.7% |
| css-lists | 218 | 99.1% |
| css-pseudo | 351 | 96.3% |
| css-ui | 1251 | 99.7% |

Random pages of about 25 elements, which mix all kinds of layout and the properties that change geometry (a seed gives the
same page each time):

```
python3 cmd/compare/pages.py 20001 1000 /var/tmp/random > pages             # --columns: multi-column blocks as well
```

Of the 1,000 pages of the seeds 20001 to 21000, none of which was looked at to correct anything, 99.1% are equal in every
element; with `--columns`, 74% of 500 (30001 to 30500): tables, flex containers and grids aren't cut between their rows.
Ideographs in vertical lines are left out: they stand upright in Chromium, which layout doesn't do yet.

All 56 pages saved from a real web app (light, dark, desktop, phone) are equal in every element, with Chromium's styles and with
our own cascade.

On the pages whose rects are all equal, `scrollWidth` and `scrollHeight` of all elements are equal as well on 99.6%. Of the
111 pages of `css-position/sticky`, scrolled by their scripts, 110 are equal.

## Left out

- `::first-line`: the text is laid out in the style of its block (14 pages of the folders above). It takes styles from `css`
  for the inline boxes of that line, which inherit from the pseudo-element, items shaped a second time with these, and
  fragments that tell `paint` which of the two they have.
- `::before` and `::after` of `progress`, `meter` and `<input type=color>`, which move them by 1 px or stand in them.
- `::scroll-marker`, `::scroll-button` and `scroll-marker-group`, which are most of what differs in `css-overflow`, and
  `display: grid-lanes`, most of `css-grid`.
- `@counter-style`, which `css` keeps as a text.
- An `::after` of an element with `display: contents` in an inline box stands where it is written; Chromium puts it behind
  everything else in that box.
- Automatic hyphenation: `hyphens: auto` breaks where `manual` does. It needs a field in `css`, which only knows `none`, and
  Chromium's dictionaries (`hyphen-data/hyph-*.hyb` beside its binary).
- `text-autospace`, ruby.
- Upright letters in vertical lines: they lie on their side. `gfx` can shape and draw them (`TextOptions.upright`, one call for
  each stretch of one orientation); here the table of which characters stand (UTR50), `text-orientation` and runs split by it
  are missing. Vertical text in drawings.
- Breaks between the rows of tables, flex containers and grids that stand in columns, and inside of columns in columns.
- Rects of what `content-visibility: hidden` or a closed `<details>` skips: Chromium lays it out when a script asks, here it
  has none (`tree.boxes` are there, `work.is_laid_out(b)` is false).
- Text shown by a `<use>` stands as it is measured in the document: with other styles in the copy it isn't measured again,
  and from an `svg` with `display: none` it has no box and no hits. Shapes there have both.

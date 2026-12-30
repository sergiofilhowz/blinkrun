# paint

A laid out page as pixels, the ones Chromium 145 makes in software (`headless_shell` of Playwright 1.58 on Linux). It reads a
`layout::Layout`, a `dom::Dom` and computed styles, leaves a display list of plain data, and paints any part of that list at any
scale with `gfx`.

## How to use it

```kova
let list: paint::DisplayList = paint::record(l, d, styles, state, mut fonts)
// `area` in CSS px of the page, `scale` device px for each; `under` is what lies below the page, CLEAR for none.
let picture: gfx::Surface = list.draw_with(area, scale, gfx::WHITE, state, mut fonts)
```

- `styles` is the `layout::StyleSource` that layout had. `fonts` are lent for the time of the call.
- `list.width`, `list.height` are the viewport, `list.ground` is all that can be scrolled to: the `area` of a full page.
- A list stays good until layout, a style, a scroll offset or `State` changes. It keeps nothing of the page.

`State` is what neither layout nor styles know:

| Field | What it is |
|---|---|
| `pictures`, `by_address`, `by_node` | decoded pictures; of `url()`s by the computed address; of `img`, `canvas`, `video` by element |
| `keys` | a number for each picture, by the same places, so that comparing two lists needn't read its px |
| `drawings`, `drawing_by_address`, `drawing_by_node` | pages recorded on their own: SVG images, child frames |
| `naturals`, `resized` | the sides and ratio an SVG says it has, and drawings laid out in sizes that a list asked for |
| `broken` | images that failed |
| `controls`, `colors` | checked, focused, hovered, pressed, how far a progress is, what an `input type=color` shows; without an entry the attributes tell |
| `selected`, `active` | the marked bytes of text nodes with the style of their highlight; grey when the page isn't the active one |
| `caret_node`, `caret` | an empty `caret` with a `caret_node` is a hidden caret: it still parts the text around it into layers |

An SVG that fills a box of other proportions has to be laid out in the size of that box. `list.wanted` names such drawings and
their sizes; the caller lays them out, puts them into `drawings` and `resized`, and records once more. Until then they are
stretched.

Scroll offsets are layout's (`Layout.scrolls`). Animations are the style engine's: paint shows the styles it is given.

### What changed since

For the frames of a video, and for a screenshot that waits until a page stands still:

```kova
let now: paint::Prints = list.prints(state, true)
let parts: List<raster::Rect> = now.changes_since(before, area)
list.redraw(mut picture, parts, area, scale, gfx::WHITE, state, mut fonts)
```

`Prints` are 64-bit digests of all marks and the px they can touch; `parts` is empty when nothing moved. Curves that lie across the
edge of a part may differ from a whole picture by up to 11 levels.

## How it is made

| File | |
|---|---|
| `paint.kova`, `walk.kova`, `places.kova` | the walk through stacking contexts and phases; where each box is, below which transform, clip and effect |
| `list.kova`, `recorder.kova` | the list: chunks of marks below one node each of a transform, a clip and an effect tree, as Blink's property trees |
| `chunks.kova` | where one chunk ends and the next begins |
| `compositing.kova` | which chunks cc would put into one layer: that decides whether text gets the colours of subpixels |
| `laid.kova` | layers that don't lie on the px of the screen: painted in their own space, then drawn |
| `background`, `gradients`, `borders`, `border_*`, `shadow`, `outline`, `outline_rects`, `rounds`, `tables`, `fieldsets`, `masks`, `effects` | boxes |
| `text`, `ink`, `decoration`, `emphasis`, `selection`, `caret`, `spaces` | text, `svg_selection` for that of drawings |
| `replaced`, `broken_sign` | images, canvases, frames, and what stands for a picture that failed |
| `controls`, `gauges`, `sliders`, `field_icons` | form controls as `NativeThemeBase` draws them |
| `orders` | what `order` does to the items of flex boxes and grids, and to what is positioned in them |
| `svg*`, `shapes`, `number_lists` | drawings and `clip-path` |
| `raster`, `reach`, `matrices`, `stencil`, `covers` | playing a list; what lies below something opaque or outside is left out |
| `digest`, `prints`, `changes` | what changed since |
| `page/` | a page out of a file, for the programs and the tests: not for others |

Things of Chromium that aren't in any specification and cost the most to find:

- Text has the colours of subpixels only in a layer whose ground is opaque below all of its text. Which boxes share a layer
  follows from `PaintArtifactCompositor`: scrolling boxes with an opaque ground, `position: fixed` and `sticky` in what scrolls,
  `will-change`, running animations, backdrops and what overlaps them. `compositing.kova` does the same steps with the same limits.
- A layer that starts on a fraction of a px is painted there, its letters too, but `will-change: transform` starts on whole px.
- A layer that is turned or stretched is painted upright in its own space, at the scale it is shown at (with `will-change:
  transform` at least at the page's, unless it is shown at less than a quarter of that), tile by tile, and its px are mixed when
  it is drawn; so is a layer without text that is only moved by a part of a px. A move in the plane alone makes no layer: it is
  taken into the one around.
- Skia follows a curve from where the tile begins, so the tiles show in the px of curves, by up to 90 levels. A layer below
  512x512 px of its own (not of the screen) is one tile; others are cut every 254 px, or every 510 if one side is below 256.
  The tiles begin where something is painted in the layer, at a multiple of 128 px, not where the layer does
  (`PictureLayerTiling::ComputeTilingRect`).
- How large a layer is counts without what can never be seen or scrolled to (`GeometryMapper::VisibilityLimit`), also when two
  layers are only joined if they leave less than 10,000 px² empty, in the space of the nearest transform that both are in. So
  what is turned stays a layer of its own, and soft, more often in a high box that scrolls. An `svg` always has a transform of its own, so that it is in
  one chunk with its drawing.
- The text of a chunk is sharp or grey as a whole. A chunk ends where transform, clip or effect change, and around what a
  positioned box or stacking context paints itself when that has two such boxes in it, is far from what the chunk has, or
  differs from it in `pointer-events: none` (`PaintLayerPainter`'s `ShouldCreateSubsequence`).
- What has a `mix-blend-mode` mixes with its stacking context, which is a group of its own then. It is in one layer with what
  lies below it, however much room is empty between them, unless that is in two layers already: then it is a layer that cc mixes.
- A layer of one colour has no picture. It ends where it ends, within a px too, as do all layers in one tile that aren't on whole
  px; cc cuts them by whole px of their own, so that a clip as large as the layer cuts nothing.
- An opaque ground counts no longer once a rounded clip lies between it and the layer, not even its middle; and of one
  display item only the first 8 steps are looked at, up to the first clip that ends. The ground of a `thead` or `tr` is one
  item: text on it turns grey from the ninth cell on, with collapsed borders from the second.
- Filters of SVG count in linear light unless `color-interpolation-filters` says otherwise, and from the corner of an HTML
  box on whole px, which only `feTurbulence` shows.
- A clip around a whole layer cuts it when cc puts the layers together (`src/around.kova`): a rect at whole px (floor and
  ceil), a rounded one once for all that is in the layer, and only in those tiles that touch one of its corners; the
  others keep all of their px along the sides. Within a layer each mark is cut, with soft edges.
- The ground of a box that scrolls is painted with what is in it, from a whole px on and never rounded, if it is one colour
  and the borders are solid and opaque (or there are none), or if all of it is `background-attachment: local`; an opaque
  one under other borders is painted in both places; any other stays with the box (`src/grounds.kova`). Lists of options
  (`<select multiple>`) are never layers.
- A ground that a child covers wholly isn't painted (four boxes deep, the child without a radius or a layer of its own),
  which shows at the corners of rounded clips.
- `will-change: transform` turns text grey in all that is below it, also in layers of their own.
- Under a turn or a skew, a layer with a blur, a drop shadow or an SVG filter is painted upright, at the size it is seen in, and
  the finished picture is turned, which leaves all in it a little soft (`Mapping::decomposeCTM`). Filters at the end that only
  change colours are done when it is drawn, on px that are mixed already. Layers with colour filters alone are painted turned
  (`src/upright.kova`).
- A mask covers what the filters made of an element: they have an effect of their own within the one that is masked.
- One filter leaves text sharp, `hue-rotate` and two filters don't.
- An `svg` in a page starts on a whole px, but what is in it isn't stretched to whole px; only a drawing that is the document is.
- Text in an SVG image is as sharp as the page's text would be there; in a tile that is repeated it is grey.
- What a filter primitive makes ends at its subregion, and nothing else cuts it: neither at a fraction of a px, for the regions go
  out to whole px, nor at the filter's own region a second time. Tables of `feComponentTransfer` cut values, they don't round them.
- `svg_filters.kova` tells what comes down to a row of filters or a plain shadow, which is to the bit; all other filters go to
  `gfx::Filter.Graph` as they are written (`svg_graphs.kova`, `svg_primitives.kova`).
- The element that a `feImage` names is recorded and painted on its own, on the px of the page, and goes into the graph as a picture.
  It keeps its units, unless something in it follows the viewport: percentages do, and any text. Then all of it is made as much
  smaller as the primitive's part is.
- A displacement map that tells of `currentcolor` or of an element of the document moves nothing (`OriginTainted`).
- A selection is as high as its line and its text together. Without lines on the text, what isn't selected lies below the ground,
  what is selected above it, and where letters reach out of the ground they keep their own colour. With lines, each part of the text is
  cut at whole px, letters and all. The browser's two colours count until a rule sets one of them; `::selection` takes the
  edges of letters away; on an image an opaque ground becomes translucent (`Color::BlendWithWhite`). A canvas and a drawing in the
  page aren't tinted (`CanBeSelectionLeaf`).
- Highlights lie over each other one by one, each with its grounds and then its shadows, all below the text. `currentcolor` in one
  is the colour that the text has as far as that one. Lines of the element are painted once, in the colour of the selected text; a
  highlight adds its own.
- A fragment that is marked as a whole is as wide as itself, tabs included; a break or a preserved newline has the width of a space,
  but not the last `<br>` of the page.
- Selected text in a drawing keeps its paints unless `::selection` sets `fill` or `stroke`. Shadows of text there are as far away in
  px of the screen as they are told in units, however large the drawing is seen.
- Letters of size 0 and boxes that nothing is seen of don't keep a layer for sharp text.
- A layer for a filter reaches as far as Blink takes its marks to go: the curves' own box, in whole units of the drawing. Skia
  cuts curves at the layer's sides, so a larger layer has other px.
- Texts of drawings stand where layout puts them (`layout.drawn.texts`); paint only shapes them again, at the size they're seen in.
- Where a curve turns by exactly a quarter, the last bit of its numbers decides whether Skia follows it with one curve or two, which
  is up to 70 levels at small corners. So paths are summed up and mapped in `f32`, in Skia's order; six digits of a path in a style
  were enough to be wrong.
- The text of a `select` ends at whole px of its content box, before the arrow (`LayoutBox::HasControlClip`), also without a look of
  its own (`appearance: none`). That of a text field ends at the padding box of its inner editor, which is what scrolls.
- The arrow of a `select` is in the middle of a box 15 px wide, cut to whole px (`SetupMenuListArrow`).
- The ring of `outline: auto` has a radius of 3 px, or 2 around checkboxes, buttons and text fields that keep their native look
  (`GetFocusRingCornerRadii`); around a radio it is a circle.
- `outline: auto` is drawn whatever its width, and goes around the box and what sticks out of it (lines of text, atomics, floats,
  blocks), not around markers and, but for links, not around what is placed out of the flow; a box that cuts its overflow keeps
  the ring to itself. The outline of an inline box goes around the atomics in it too.
- Several rectangles make one region, whose loops start where the first of its bands ends (`SkRegion::getBoundaryPath`): a corner
  below such a point has less room for its radius. The inner edge is cut out with its winding, so an outline pulled in beyond the
  middle stays filled where it crosses itself, and `outline-offset` pulls in no further than the middle.
- A border with `inset`, `outset`, `ridge` or `groove` whose colour is `currentcolor`, said or not, is drawn from
  rgb(238, 238, 238), in tables too; outlines and column rules have the colour of the text.
- A layer in one colour has no picture (`SolidColorLayer`): it is filled as a rectangle, which rounds in another way.
- Overflow is cut with round corners only where both axes clip, and only then `overflow-clip-margin` counts, which moves the
  corners out as a shadow's spread does. A table with collapsed borders or a caption is cut at its whole box.
- A table paints its captions above, its header, bodies and footer, and then the captions below, whatever their order in the
  document.
- `content-visibility: hidden` on anything of a drawing leaves out what is in it; a shape shows itself.
- A box that scrolls is a layer when the first that is painted inside of it, before anything positioned that belongs to another
  context, is an opaque ground for all that it scrolls to; whether there is text isn't asked (`ComputeNeedsCompositedScrolling`).
  `will-change`, a hidden backface and 3D make it one anyway.
- An image that fills a round box counts from the box on whole px, others from where the box really is. Which way it is taken
  changes the px of its edges, also of gradients (`PaintFastBottomLayer`).
- The `x` and `y` of a `use` move its clip path and its mask as well, as if they stood in its `transform`; for `transform-box`
  they don't count.
- The parts of controls that a rule names (`Tree.is_styled_part`) are boxes like others. The thumb of a range is drawn by the browser
  while the range or the thumb has its `appearance`, whatever ground it is given; the arrows of a number and the cross of a
  search while they have their own. The track of the browser lies below that of the page, and ends below the thumb where that is laid
  out. The picture of a calendar is part of the ground of its button.
- An accent with less than 3:1 of contrast to what lies beside it turns a control to the colours of the other scheme, where that is
  better: beside white for a box to check, beside `#EFEFEF` for a track. What is seen through an accent is the browser's ground.
- A layer with `background-attachment: local` that is painted with its box is cut at the padding box, round corners included, whatever
  its `background-clip`; the content box is that of all that can be scrolled to. Where lines run to the left it counts from the
  box all the same, not from where the contents begin.
- An effect is cut as its box is, unless something in it is positioned outside and cut less
  (`EffectCanUseCurrentClipAsOutputClip`).
- Positioned boxes and stacking contexts of one `z-index` come in the `order` of the items that they are or are right in; an item out
  of the flow counts as 0 (`paint_layer_stacking_node.cc`).
- The button of a file input is painted as its own `::file-selector-button` as soon as that has a ground or border of the page.
- Outlines in drawings go around the shape with its line, miter included, in the element's own units; an inner `svg` counts what
  is in it and not its size.
- Lines under text leave out letters by their own bounds: dotted and dashed ones begin at a whole px, waves count their swing
  (`DecorationLinePainter::Bounds`).
- Pictures aren't cut to their box, unless it has round corners: only the part that is in it is drawn (`ImagePainter`). Canvases and
  videos are cut. A clip as well as the picture's own soft sides would count the px at the sides twice.
  The `image` of a drawing isn't cut either (`SVGPreserveAspectRatio::TransformRect`).
- An SVG image is laid out in the size of the box it fills, where its own `preserveAspectRatio` counts, and is cut at whole px
  around that: only the drawing itself is soft at the sides (`SVGImage::DrawInternal`). That size is the exact one, to 1/64 px;
  its `svg` then takes the nearest whole px, and it is those that are stretched over the box
  (`SVGImageForContainer`, `CalculateResidualScale`). Its letters are made for the size they are seen in, but without that
  last stretch, so a drawing with text is laid out anew also where the ratio fits.
- A drawing that is the document is cut at its own sides once more, softly, for that is what the page is seen through.
- Letters in a drawing are written at their place times the factor they are seen at, under a matrix that only scales back. Where
  32 bits round that decides which px a baseline halfway between two of them comes to lie on.
- An SVG image that repeats is painted once, in as many whole px as a tile begins, and repeated without mixing px
  (`SVGImage::DrawPatternForContainer`).
- A picture file that would be less than half a px large isn't drawn.
- Corners without room beside each other, as those of a padding edge can be, are cut one by one (`RoundedInnerRectClipper`).
- The canvas has the ground of the root, but neither its transform nor its text; it doesn't take that of a body when one of the
  two has `contain` or the like.
- `background-attachment: fixed` is `scroll` under a transform.
- Nothing is seen of what is under a transform without an inverse, `scale: 1 1 0` too.
- What a `use` element shows of another file looks for its addresses there, and those it inherits in the page.
- With `background-size: contain` the side that doesn't fill the area is of whole px; with `cover` and lengths it isn't.
- A `rect` of a drawing that has no round corners is stroked as a frame, whose corners are filled; paths of thin lines leave them out.
  The clip of a `marker` has hard sides.
- A border side that is there but has no style still counts when Blink asks whether the borders hide the ground's edges
  (`BorderEdge::ObscuresBackgroundEdge`). Sides of different opacity are painted in groups, the most opaque ones last. Dotted sides of
  at most 3 px end with whole dots.
- What `use` shows is styled for each copy (`source.style_in`); gradients and patterns in a drawing that isn't displayed paint nothing.
- Blink snaps each box to px by its edges, not by its size; the border of a rounded box moves with it, a blurred shadow doesn't.

## Compared with Chromium

```sh
tools/compare.sh cases                       # small pages, one for each feature
tools/compare.sh /path/of/pages              # any static pages; `<!-- shot {"width": 390, "dark": true} -->` says how
kova-out/dev/dump --fonts ../../fonts page.html        # the list in words: why something has no colours, or isn't there
kova-out/release/bench --fonts ../../fonts page.html   # times
kova-out/release/frames --fonts ../../fonts a.html b.html …  # goes from page to page and paints only what changed
```

A px is *seen* when pixelmatch counts it at Playwright's threshold of 0.2.

On 2026-12-28, of the 139 cases in `cases/` 47 are equal to the bit, 127 have no seen px and 137 at most 25. Of 56 pages saved from
a real web app (light, dark, desktop, phone) none has a seen px, 2 are equal. A long document of text
(1280×3300, two columns, five themes, words not hyphenated) has 6 seen px in one theme and none in the others. What is left in the cases: room for emphasis
marks and markers of `details` (layout), hinting of letters turned by a quarter and upright ones in vertical lines (gfx), and what
is missing here.

What is missing:

- Drawing in perspective: `rotateX`, `rotateY`, `perspective` and `preserve-3d` are flattened.
- `feImage` with the file of a drawing: the filter is left out.
- `corner-shape`, `caret-shape`, and the lines of the spelling checker.
- In drawings: text on a path, patterns under a turn (each tile is painted, Skia
  repeats a picture of one), and double shadows of text with lines.
- Not of this package, but seen in its pictures: upright glyphs in vertical lines (gfx, layout), `::first-line` and `hyphens: auto` (layout),
  and the other face that Chromium takes for `monospace` when a full page picture is higher
  than the viewport (play).
- Scrollbars, which headless Chromium hides for screenshots anyway.

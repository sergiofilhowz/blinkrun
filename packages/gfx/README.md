# gfx

Fonts, text, shapes, pictures and px for Blinkrun, with the results of Chromium 145 on Linux without a GPU: Skia, FreeType (and
Skrifa, for the fonts of pages), HarfBuzz and fontconfig are the reference. It depends on `std` only.

## Modules

| Module | What it does |
| --- | --- |
| `gfx` | `FontSystem` (choice of fonts, metrics, shaping), `Painter`, `Surface`, gradients, patterns, filters, blend modes, pictures |
| `gfx::raster` | Paths, matrices, round rects, strokes and dashes, coverage by Skia's analytic anti-aliasing, hit tests, places along a path |
| `gfx::shape` | Shaping with GSUB, GPOS and `kern` |
| `gfx::sfnt` | TrueType, OpenType and collections: tables, outlines (glyf and CFF), variations, the interpreter for instructions, CBDT |
| `gfx::autofit` | FreeType's autohinter |
| `gfx::woff`, `gfx::brotli`, `gfx::inflate`, `gfx::deflate` | WOFF and WOFF2, and what they need; the decoders also take their input piece by piece |
| `gfx::codec` | PNG, JPEG, GIF, WebP, BMP and ICO in; PNG, JPEG and WebP without loss out |

## Text

```kova
var fonts = try gfx::FontSystem.open(["/usr/share/fonts"], io)
let set: gfx::FontSet = fonts->select(["Inter", "sans-serif"], 400.0, false, 100.0, "en")
let m: gfx::Metrics = fonts->metrics(set, 16.0)   // m.ascent, m.descent, m.line_spacing, …
let options = gfx::TextOptions{ letter_spacing: 0.5, .. }
let width: f32 = fonts->width(set, 16.0, "Hello", options)
var runs = List<gfx::GlyphRun>.new()
fonts->shape(set, 16.0, "Hello 漢字 😀", options, mut runs)
```

- `shape` gives one run for each font that was needed, in visual order. It takes text of one direction and one style; bidi and
  line breaks are `text`'s and `layout`'s. Results are cached by text, set, size and options.
- `getBoundingClientRect` of a span gives `width` rounded up to 1/64 px.
- Features: `fonts->features([shape::Feature{ tag: sfnt::tag("tnum"), value: 1 }])` gives the number for `TextOptions.features`.
  `smcp` and `c2sc` are made up from smaller capitals where the font has none.
- Fonts of a page: `add_scope`, `add_face(bytes)` (TrueType, OpenType, WOFF, WOFF2), `declare(scope, WebFace{ … })`, `select_in`. A
  face that is still loading is `PENDING_FACE + n`; `take_wanted` gives the numbers of those that text would have used.
- `TextOptions.upright` is for the letters of a vertical line that stand (`text-orientation: upright`, or `mixed` with characters that
  aren't turned): call `shape` once for each stretch of one orientation. Advances, letter and word spacing lead down then, and `width` is
  how far. The pen of `draw_glyphs` is on the page, not on a turned one: x is the text's alphabetic baseline (for `vertical-rl` the right
  edge of the text less its ascent), y the top plus the advances so far. Each `GlyphRun` says `upright` too. Which characters stand is up to the caller.
- `set_dense(true)` before choosing fonts for a `deviceScaleFactor` above 1.

## Painting

```kova
var p = gfx::Painter.new(1280, 720)
p->clear(gfx::WHITE)
let blue: gfx::Paint = gfx::Paint.solid(gfx::Color.from_bytes(20, 90, 200, 255))
let card = raster::Rect{ left: 20.0, top: 20.0, right: 220.0, bottom: 120.0 }
p->fill_round_rect(raster::RoundRect.even(card, 8.0), blue)
var pen: f32 = 30.0
for run in runs {
    p->draw_glyphs(mut fonts, run, pen, 60.0, blue, true)   // y is the baseline
    pen += run.advance
}
let picture: gfx::Surface = p->finish()
let png: List<u8> = picture.encode_png()
```

- `save`, `restore`, `transform`, `clip_rect`, `clip_round_rect`, `clip_path`, `begin_layer` (opacity, blend mode, filters, what
  `backdrop-filter` needs) work as in Skia; `restore` ends a layer.
- `clip_once` cuts what is drawn until `restore` as a whole, as cc cuts a layer with round corners when it puts it on the page: under
  `clip_round_rect` two grounds let less through at an edge at half a px (.75) than one (.5). It paints in full and mixes with what was
  there before at the end, so it is no layer and text keeps its colours; `surface()` shows the cut after `restore` only.
- `Filter.Noise` is SVG's `feTurbulence`: it takes the place of what the layer holds, inside its `region`, and counts from the point (0, 0) of
  the matrix the layer began with. SVG's filters count in linear light unless told otherwise: put `Filter.ToLinear` before those that look
  at the element and `Filter.FromLinear` after the last. `Filter.Table` is `feComponentTransfer`, whose functions Blink writes into tables
  of 256 bytes without rounding: a slope of 0.5 makes 50 of 101.
- `Filter.Luma` is for luminance masks (SVG's `mask`, `mask-mode: luminance`): give it to the mask's layer, with `Blend.DestinationIn`.
  Unlike SVG's `luminanceToAlpha` (`Filter.luminance_to_alpha()`), it counts alpha in: half transparent white lets half through.
- `Filter.Crop` is the subregion of an SVG primitive: put one behind each. A primitive without `x`, `y`, `width` and `height` of its own takes
  the subregion of what it is given, unless that is the element itself or a tile.
- `Filter.Graph` is for SVG filters whose primitives feed each other: each `FilterNode` says what it `does`, which `inputs` it takes, where it
  ends (`region`) and whether it counts in `linear` light, for which its inputs are turned and the result turned back. A row of filters goes
  into `Primitive.Plain`. `feComposite` is `Primitive.Blend` (`SourceIn`, `Xor`, `Plus` for `lighter`, …), but for `arithmetic`. Always give `bounds`,
  the box of the element: moves by parts of a px and lights depend on it. Each other primitive of SVG has a variant of its own. `Displace` takes the picture
  and then the map. `Convolve` wants the divisor that is left when `0` or none was written, and `Light` is `feDiffuseLighting` when its `exponent`
  is null. `Image` lays the px `from` of a picture into `to`, as `preserveAspectRatio` has cut both.
- `add_gradient` and `add_pattern` give a number for `Paint.shaded`. Pages dither gradients (`Paint.dither`) and canvases don't.
- `draw_image` has `Sampling`: `Quality.Medium` is what pages get; `apart: false` and `live: true` are for canvases.
- `draw_shadow`, `fill_blurred` and `draw_blurred_glyphs` are shadows, the last with the `lcd` of the text itself, whose subpixels it blurs; `draw_projected` draws a layer with a 3D transform.
  One that is nothing but one colour goes to `fill_projected`: Chromium fills those, which rounds their edges in another way.
- The last argument of `draw_glyphs` allows the colours of subpixels. Chromium has them only on opaque ground outside of layers.
- `Path.length(scale)` and `Path.spot_at(distance, scale)` with a scale of 1000 are SVG's `getTotalLength` and `getPointAtLength`.
- `set_tile_grid(gfx::TileGrid{ step: 254, left: 0, top: 0, right: 1280, bottom: 2560 })` says where the composited layer lies that is
  drawn next, in px of the picture; `set_tiles(254)` is short for one as large as the picture. Layers of up to 512×512 px have no
  tiles: `step: 0`. Paths, strokes and clips are then cut and dither patterns begin as in Chromium's tiles.
- `Path.arc_to(rx, ry, degrees, large, sweep, x, y)` is the `A` of SVG's path data, in conics as Skia makes them.
- Px are premultiplied RGBA, `u32`, red in the lowest byte.

## How Chromium chooses and measures fonts

As found with `tools/oracle` in Playwright's image; the scripts in `oracle/` check it.

- **Families.** Arial, Helvetica and `sans-serif` are Liberation Sans, Times and `serif` Liberation Serif, Courier Liberation Mono.
  `monospace` is WenQuanYi Zen Hei Mono, `system-ui` WenQuanYi Zen Hei. Unknown names are skipped; the standard font comes last.
- **Fallback** goes by character: WenQuanYi Zen Hei, Loma, IPAGothic, FreeSans, FreeSerif, FreeMono, Liberation, Unifont. The language
  changes the order for Japanese, Chinese, Korean and Arabic. Emoji take Noto Color Emoji unless a listed font has them.
  A letter that none of these has comes from any font of the machine that has it, one without serifs rather than another. With this machine's
  Noto fonts beside those of the image, and without Unifont, which has nearly every letter, 1,316 of 1,324 letters of 113 scripts are as wide
  as in Chromium and, but for these, from the same font: Sinhala, which Chromium takes from Noto Serif Sinhala, four numbers of Coptic (from
  Noto Sans Symbols 2), and ten rare Latin letters in bold and italic, where `serif` is another font. Of 1,320 lines of words 1,318 are equal.
- **Sizes** are cut to 1/100 px, then to 1/64.
- **Advances.** Fonts of the system that a page names have fractional advances, without hinting. Fonts of the page and fallback fonts are hinted
  and have whole px; after kerning each is rounded again. `text-rendering: geometricPrecision` and dense screens turn hinting off for the former.
- **Hinting** of the page's fonts is that of Skrifa: their instructions when they have any, else the autohinter; CFF by Adobe's hinter.
  Of the fonts of the system all have theirs from the autohinter, but WenQuanYi Zen Hei and, up to 18 px, IPAGothic and IPAPGothic, which have none.
- **Upright letters** in vertical lines lead by their height in `vmtx`, else by the rounded ascent and descent together. Their middle, half of the
  width in `hmtx`, is on the middle between ascent and descent. They hang from the height that `VORG` tells, unless it names no glyph at all; else
  from the top of the glyph's box in whole px and its bearing in `vmtx`; else from the ascent. Fonts with whole px have that origin rounded, half a
  px up. Kerning and what else belongs to horizontal lines is off, `vert` is on, and where a font has no `vert`, Unicode's characters for vertical
  punctuation (U+FE10 to U+FE48) stand in, if the font has them.
- **Heights.** Ascent and descent come from `hhea`, or from `OS/2` when the font asks for that, each rounded. A line is as high as the
  rounded ascent, descent and line gap together.
- **Bold and italic** are made up when the face lacks them: bold from a weight of 600 on, by a stroke round the outline; italic by a slant of 1/4.
- **Latin-1.** A left-to-right paragraph without a character above U+00FF is Latin from end to end (`TextOptions.latin`), its digits too. Else
  digits without letters around them belong to no script, which some fonts kern in another way.
- **Spacing** is cut to 1/65536 px and not applied to scripts whose letters join, though it turns ligatures off there too.
- **Contrast** follows the colour of the text. For a gradient that is the mean of its stops, wherever they stand; for a pattern, middle gray.
- **Colours of subpixels**: 5 bits a channel, contrast 0.2, gamma 1.1875, four places in a px for fonts of the system and whole px for others.

How it paints:

- **Tiles.** Layers are drawn in tiles of 256 px that overlap by two; the outer px of each aren't shown. A path that leaves a tile is
  cut at its sides, which moves its edges a little: a px near a corner was off by up to 82 before `gfx` did the same. Places count from
  the tile's corner; counted from the page's, 32-bit floats lack the digits from 1,000 px on.
- **Layers with filters** cut paths elsewhere than the tile does: at the tile's sides moved out by what the filters look at on that side
  (three sigmas, a shadow's way back and a px more), and at the bounds of the layer. Blink gives Skia the box of what is drawn, for which a
  shape counts with its tight bounds: the points of curves often lie outside of it, and the px of such curves are others than without the
  filter. So the bounds given to `begin_layer` should be those of Blink, not only large enough.
- **Sides of layers with round corners** at parts of a px: a layer of one colour has its share of the px there; one of more colours is an
  image, whose sides end at the nearest whole px (half a px goes down and right), and only then the round shape cuts. `clip_once` does the
  second; whoever draws adds a `clip_rect` at whole px before it for images (`page.py once` does).
- **Layers under a clip** with soft edges are blended with one rounding when the rows of the clip are full and alike from the layer's top to
  one below its bottom, else with another. `opacity` round a single box is no layer there, tile by tile.
- **Filters of colours** in a row (matrices, slopes, linear light) are joined and rounded once at the end; blurs, shadows and noise have
  whole bytes before and after them.
- **Graphs of filters**: what changes colours only waits for the next primitive that touches px, so that a sum or a blend of it is counted in
  real numbers, unless it is seen that a subregion cuts it. A flood is a colour with its own alpha: in sRGB it is rounded where it is laid
  down, in linear light it isn't. `feMerge` draws pictures by Skia's older way, `feBlend` and `feComposite` by its pipeline. Between two
  `arithmetic`s colours may be brighter than their alpha. An `feOffset` that isn't of whole px takes the nearest px. The edges of the
  picture it moves are smooth where that is drawn, after its colours: at the end, for `feMerge`, for another such offset, and for a blend or a
  blur that looks beyond it when a tile, or what the blend can make something of, cuts it (`where_cut`). That picture ends where the element
  or what comes out of the whole filter does, whichever is farther.
  `feTile` repeats the whole px that are all in the subregion. The layer is as large as the element and what comes out of the filter
  together, and ink beyond the box of a curve ends there; a flood without alpha makes it no larger.
- **Primitives that count with neighbours.** `feConvolveMatrix` counts px of the screen, whatever the scale; kernels of 28 numbers and more are
  kept in bytes, those of more than 256 give nothing, and its edges are those of the subregion cut to whole px. With `preserveAlpha` a px beside
  the subregion has the alpha of the one that stands for it. `feDisplacementMap` takes the px before when it falls between two. In a tile where
  the map has nothing the whole picture moves by half of the scale the other way, which is a slip of Skia's. Lights take the slope from px of the
  screen too; at an edge of the input that is also one of the subregion, or of what those behind it can make something of (`feComposite` with `in`),
  the last px goes on, at any other lies nothing.
- **`feImage`** that is drawn, as last or by `feMerge`, and ends between whole px is a canvas picture of high quality. One that another primitive
  looks up, or that is cut inside of a px, is mixed from sixteen px where it grows both ways and else from four, however small it gets. Growing is
  counted without the scale of the page.
- **Without smoothing** (`Paint.smooth`, the last argument of `clip_path`; `shape-rendering: crispEdges`, the frames of native fields) a px
  is in when its middle is, by edges whose ends are cut to 1/64 px. That is not coverage of a half: the inner corner of a field's frame
  has its px empty. Strokes of less than a px both ways are then lines of whole px with a paler ink. Blink smooths them all the
  same when their caps or joins aren't `butt` and `miter`, or when an uneven matrix leaves them a px or more one way.
- **Sides of boxes** lie on the nearest 1/256 px. A px that is covered in part is rounded in three ways: a colour as before, a picture laid
  over by Skia's older way (`SkBlendARGB32`), and all else by the pipeline, which fades the source or goes a part of the way (`Blend.partly`).
- **Pictures and patterns** have three roads (`road.kova`). The older way is for upright ones whose edges are alike and that are laid over:
  it takes px in steps of 1/16 and rounds down at each step. The pipeline in bytes, for the rest that ends at its edges, takes them in 1/65536
  and rounds up. The one in real numbers rounds once at the end: patterns that repeat one way only, are turned or were recorded
  (`Tiling.exact`), and pictures mixed from sixteen px or from two sizes. Any blend mode but source-over leaves the older way, also
  `Blend.Source`, with which cc draws opaque layers.
- **Blend modes** that Skia has in bytes round each in its own way (`Blend.byte`); the others are real numbers.
- **Letters under a matrix** take it in steps of 1/1024; their places don't. A pen draws in the space of the text, and the outline is
  filled in the coordinates of the letter's own mask, for negative places are cut the other way.
- **Noise** is cut to its region, out to whole px, before the next filter. Blink stops after 9 octaves, takes both frequencies for 0 when one
  is below, and cuts the seed and the size of the tile to whole numbers.
- **The dither pattern** of a gradient begins at the corner of its tile, or of the layer it is in. A layer with filters begins a px before
  its content, or as far before the tile as the filters look: `begin_layer` needs the content's box for this. Paths count from that corner
  too. In a graph the way that leads furthest says how far, an offset to the right less to the right.
- **Sides of shapes in one colour**: where a row of a path has two px in part at a side, Skia's brush rounds them in its own way
  (`blitAntiH2`), so that a colour that isn't black gets an alpha one less. In a shadow whose matrix makes alpha 127 times as strong that is
  half of a px.

## Results

Against Chromium 145. Differences of px are of 255. Text, as measured by the scripts in `oracle/`:

| What | Result |
| --- | --- |
| Widths and heights of Latin, Greek and Cyrillic text in 14 families | 3,000 of 3,000 equal |
| Mixed scripts and emoji, with fallback | 2,962 of 3,000 |
| Devanagari, Bengali, Gujarati, Gurmukhi, Tamil, Telugu, Kannada, Malayalam, Oriya, Khmer and Burmese in Noto Sans and Serif | widths of 3,300 of 3,300 lines equal |
| Geist (variable, WOFF2), with features and spacing | 1,492 of 1,500 |
| Small capitals | 1,499 of 1,500 |
| Shadows of text, blurred by 1 to 12 px | at most 4, mostly 1 |
| Drawn text in 7 fonts | at most 8; FreeSans 29, with 9 px of 70,779 off by more than 16 |
| Text turned by a quarter, `deviceScaleFactor` 1 and 2 | at most 16 |
| Upright text in 7 families of the system, nine sizes, all scripts mixed | lengths 400 of 400; at most 13, in emoji at 13.5 px, else alike |
| The same in 5 files as fonts of the page, three of them with `VORG` | lengths 400 of 400; 378 texts at most 8, see what is missing |

Random drawings on a canvas of 100×100, 200 of each kind (`oracle/canvas.py KIND 9 200`):

| Kind | Mean | Largest | Drawings with a px off by more than 8 |
| --- | --- | --- | --- |
| Boxes as paths | 0 | 0 | 0 |
| Rectangles | below 0.0001 | 1 | 0 |
| Polygons, curves, circles, round rectangles | below 0.0001; 791 of 800 alike to the last px | 2 | 0 |
| Parts of ellipses, turned shapes | below 0.0001; 395 of 400 alike | 25 | 1 of 400 |
| Lines, hairlines, frames | up to 0.006 | 6 | 0 |
| Strokes, dashes | 0.001 | 11 | 1 of 400 |
| Clips by one or two shapes | 0.004 | 48 | 9 |
| Gradients | 0.14 | 2 | 0 |
| Blend modes and compositing | 0.15 | 25 | 7 |
| Pictures, without smoothing | 0.001 | 107 | 16 |
| Pictures, smoothed, five ways | up to 0.002 | 35 | 18 of 1,000 |
| Patterns | 0.001 | 55 | 4 |
| Translucent pictures and patterns over colours (`veils`) | 0.001 | 37 | 1 |
| Pictures and patterns with other blend modes (`mixes`) | 0.011 | 82 | 8 |
| Shadows | up to 0.012 | 27 | 2 of 800 |

Random parts of pages, 200 of each kind on one page of 1280×4000 in tiles (`oracle/page.py KIND 5 200`):

| Kind | Mean | Largest | Parts with a px off by more than 8 |
| --- | --- | --- | --- |
| Icons: SVG paths with arcs, filled and stroked | 0.0002 | 26 | 2 |
| The same without smoothing, half of them turned or stretched (`crisp`, seeds 5 to 7) | up to 0.0004 | 247 | 6 of 600, by 1 to 11 px |
| Boxes with round corners, filled or as clips | below 0.0001 | 5 | 0 |
| Layers with `opacity` in such boxes | 0.0005 | 1 | 0 |
| Filters, `backdrop-filter`, gradients | up to 0.002 | 2 | 0 |
| SVG filters: noise, colours, blur, in linear light or not | 0.001 | 8 | 0 |
| One to four SVG primitives in a row, each with a subregion | 0.006 | 2 | 0 |
| Graphs of one to five filters that feed each other, moved by whole px (`graphs` with `WHOLE=1`, 800 of seed 7) | 0.0025 | 3 | 0 |
| The same moved by parts of a px | 0.002 | 51 | 3 of 800 |
| The same on a page 1.5 times as large | 0.004 | 142 | 5 of 800 |
| `feDisplacementMap` alone (`ONLY=displace MOST=1`, 400 of seed 1), at scales of 1, 1.5 and 2 | 0 | 0 | 0 |
| `feConvolveMatrix` alone, at the same scales | up to 0.002 | 13 | 1, 2 and 1 of 400 |
| Lights alone, at the same scales | 0.001 | 9 | 2, 0 and 0 of 400 |
| `feImage` alone, at the same scales | up to 0.009 | 50 | 7, 20 and 6 of 400 |
| Graphs of one to five of all primitives (800 of seed 3) | 0.007 | 159 | 22 of 800 |
| Shadows outside and inside of shapes as design programs write them in SVG (`effects`, 200 of seed 1) | 0.002 | 2 | 0 |
| The same on a page twice as large, and 1.5 times (`SCALE`) | 0.003, 0.002 | 1, 88 | 0, 4 of 200, by 1 to 8 px |
| Several grounds in a layer with round corners, some at parts of a px | 0.015 | 49 | 4 |
| Texts of drawings filled with a colour or a gradient, or stroked | below 0.0001 | 1 | 0 |
| Icons with a shadow or a small blur | 0.0004 | 46 | 11 |
| Box shadows | 0.008 | 34 | 1 |
| Stripes at 45° whose edges run through the middles of px | 0.008 | 196 | 12 |

Letters with coloured subpixels, black on white, are Chromium's to the last px: 78 letters at four parts of a px in eight sizes from 13 to 24 px,
in Liberation Serif, Sans and Mono (`oracle/subpixels.py`).

Pictures with colours of another space are turned to sRGB as they are decoded: ICC profiles with primaries and curves or tables of light in PNG,
JPEG and WebP, those of gray, and `cICP`, `sRGB`, `gAMA` and `cHRM` in PNG. Of 242 files with all kinds of profiles, good and broken ones, 173 are
Chromium's to the last px; 63 have some off by 1, mostly fewer than 20 px (the last bit of a float), and one of 16 bits with a table has 15 % off by up to
6. The other 5 are of the kinds listed as missing. The conversion takes 20 ns for a px (`oracle/pictures.py`).

What is off in the tables is a px or a few at an edge: Skia chooses there by the last bit of a float. With other seeds the largest differ. The outlines of
strokes along lines and quadratic and cubic curves have the same bits as Skia's. `feDisplacementMap` makes more of it: a colour that is off by 1 may
take another px, and where Chromium's tiles meet each has moved its own picture.

Times on an idle core: opening the fonts 0.95 ms; shaping 20 characters 1.3 µs, 0.02 µs when seen before; a screen of 1280×720 with 12
shadowed cards and 116 lines of text 9.7 ms, 3.0 ms when its glyphs are cached; its PNG 7.3 ms. On a layer of that size `feDisplacementMap` takes
10 ms, a kernel of 3 × 3 21 ms, a light from afar 15 ms and one from a point 73 ms. In a round of 386 specs of a real suite `gfx` and
what it calls take 0.8 % of the CPU time, about 2 s of 260: more than half of that writes WebP, PNG and JPEG.

`kova test` compares 400 texts, ten lines of drawn text and eight that stand upright, a sheet of 16 drawings and rows of px with what Chromium made of them. The first three need
`fonts/`.

## Tools

`cmd/measure` measures lines of text, `cmd/draw` draws commands, `cmd/compare` compares two pictures, `cmd/picture` and `cmd/unwoff` read
files, `cmd/bench` and `cmd/paintbench` take times. The scripts in `oracle/` put them beside Chromium:

```sh
kova build --release cmd/draw && kova build --release cmd/measure
python3 oracle/text.py 1                  # widths; also web.py, fallback.py, caps.py, ink.py
python3 oracle/canvas.py strokes 1 200    # drawings; needs numpy and Pillow, as type.py and page.py do
python3 oracle/subpixels.py "Liberation Serif" 13,16,18
python3 oracle/upright.py 1 400           # upright letters: lengths and px
python3 oracle/pictures.py photo.jpg      # files as `cmd/picture` and Chromium read them
python3 oracle/sentences.py               # writes the test data anew; also sheet.py and letters.py
```

`cmd/glyphs` shapes lines with a font file, and `oracle/shapes.py FILE.ttf WORDS.txt` sets its glyphs, letters and places beside those of the
HarfBuzz of the machine, which nothing else here loads.

## What is missing

- Sinhala, Tibetan, Javanese and the other scripts that HarfBuzz gives to its Universal Shaping Engine: their signs stay where they are
  written. Arabic in fonts without GSUB.
- `font-variant-caps: unicase`, optical sizes chosen by themselves, sbix and COLR glyphs.
- A layer with filters is drawn once for all tiles. In Chromium each tile has its own, so the shadow of what lies behind its side is of that
  layer: near the sides of tiles a few px of curves differ.
- `Filter.Graph`: at scales that aren't whole, edges that it erodes, or moves by parts of a px, are a px off here and there. An `feImage` of an
  element of the page has to come as a picture.
- Letters filled with a pattern have no colours of subpixels. Those drawn with a pen differ in a few px by at most 4.
- Pictures from the two roads that end in real numbers are rounded to bytes before a blend mode other than source-over.
- AVIF. Colour profiles that are tables of colours (A2B: all of CMYK, some of printers and scanners), the curves of bright displays (PQ and HLG
  in `cICP`) and what BMP files say about their colours. WebP is written without loss, so files of photos are larger than Chromium's.
- Marks in fonts without `GPOS` stay where the font has them: HarfBuzz puts them over or under the letter by its box.
- The digits of Noto Sans CJK as a font of the page, hinted by its CFF hints, differ in some px; its letters and ideographs don't.
- Characters that show nothing (U+00AD, U+200B to U+200F, U+2060 to U+2064, U+FEFF, variation selectors) always without glyph and width, and
  control characters as the dashed boxes of Chromium's last font.
- `::first-letter` inside of a cluster, for which letters have to be shaped with what is around them.
- `font-variant-emoji` and U+FE0E, `text-spacing-trim` and `text-autospace` (`halt`, `vhal`, `chws`), `font-size-adjust`, `font-synthesis`,
  `font-palette`.
- Kernels (`Primitive.Convolve`) on a layer that is turned: edges are off by up to 65, and by up to 42 in letters with a gradient whose
  subregion begins at a part of a px.
- Text under a `transform` keeps the coloured fringe left of its first letter, which Chromium cuts off; mirrored text that of its last too.

## Origins

- `autofit` derives from FreeType's autohinter and the CFF hinter from its `psaux` module (FreeType License; the latter by Adobe).
- `raster` and the painter follow Skia's algorithms (BSD, Google).
- The interpreter for TrueType instructions is ported from Skrifa (MIT or Apache 2.0), which follows FreeType.
- WebP is ported from libwebp (BSD, Google). JPEG has the arithmetic and tables of libjpeg-turbo (IJG and BSD).
- `src/testdata/page.woff2` is a part of Geist (SIL Open Font License, beside it).

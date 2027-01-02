# Pixels

How a screen of an app becomes a picture, what is drawn as on Apple's simulator and what isn't yet, and how the two are compared. The bytes between Swift and Kova are in [packages/ios/LIST.md](../packages/ios/LIST.md).

## How a picture is made

1. The modules write what is to be seen into a `DisplayList` (`modules/CoreGraphics/DisplayList.swift`): layers of QuartzCore, a `CGContext`, and the boxes of SwiftUI all write the same operations. Nothing in Swift touches a pixel.
2. `DisplayList.image` hands the list to the painter, in one place. Under `blinkrun ios` that is a call in the same process. Where the modules run without it, as in a small program of the `swift` command, a painter is started beside it (`BLINKRUN_IOS_PAINT`).
3. `packages/ios/src/paint` reads the list and paints it with `packages/gfx`. A picture stays with the painter under a number, and its px come to the app only when it asks for them.

What a view of SwiftUI wrote is kept until its tree changes (`modules/SwiftUI/Keeping.swift`), so a picture costs what has changed. A view that is given the same again is neither asked for its body nor measured.

## Edges, corners and gradients

Measured on Apple's simulator px by px; on these the gallery's shapes, layers and gradients are the same to a level or two.

- **Edges**: what says what it is (a rectangle, a round one, an ellipse, a layer with round corners) fades by the distance of its edge, evenly, over as much as a px reaches across it: 1 px upright, 1.41 at 45 degrees. In a corner both edges count, as their product. A path covers as much of a px as it does: `packages/gfx/src/raster/exact.kova` does both. So a `Path` of SwiftUI keeps what it is until something is added to it. The browser goes on as Skia does.
- **Layers** that are turned have hard edges unless `allowsEdgeAntialiasing` or `shouldRasterize` say otherwise; round ones at a fraction of a px touch only px whose middle lies in them.
- **Round corners** of layers have one curve, whatever `cornerCurve` says. Shapes of SwiftUI and the key caps of the keyboard have that of a path where their corners differ. Where a side is less than half again as long as its two corners, its edge lies between a circle's and that curve, by as much at every place as there is room. A line along a rectangle whose corners are alike lies between a larger and a smaller one of it, each with the curve of its own radius (`packages/ios/src/paint/corner.kova`); any other line covers what it covers, however thin it is.
- **Dashes** begin where Apple's do: in the middle of the right side for what Core Graphics and SwiftUI make round, after the first corner for a `UIBezierPath`, and go round with the clock. Curves are measured as on a phone too, in halves until their points lie within a px of a line's, so that a dash is where it is there after many others.
- **Gradients** of SwiftUI have one step between two colours, half of the way in Oklab; the way there and on goes by the roots of 2.2 of what the eye's three kinds of cells get. One has 256 places, so that beyond its ends there is the colour of half a place. Around a point the last colour meets the first one over one place; of more than a turn the end is seen, and one that goes back jumps from the last to the first. Angular and elliptical ones are made in a square and stretched to their room, and so are all of a `CAGradientLayer`: from corner to corner, the two others have the colour of the middle. There places that go back are left out, those beyond the ends are cut and not moved, one colour alone is nothing, and a step between two colours fades over one px.
- That is so where a gradient fills a box, a round one or an ellipse. Along lines another renderer makes it: in eight steps of Oklab, straight between them, without a seam and not stretched. Here words, symbols and other paths have that as well, which isn't measured yet.
- **Pictures** that get smaller are mixed from the four px around each place, and never from more, however small they get: in layers, image views and `Image`. What a `CGContext` or an image renderer draws is weighed by a Lanczos window as wide as the picture shrinks, and `.interpolation(.high)` takes the middle of four places. `.trilinear` mixes two halves of halves, with `minificationFilterBias`. The qualities of a `CGContext` other than the default, and pictures that it turns, aren't measured.

## Letters and symbols

San Francisco can't be shipped. **Inter** stands for it, with Apple's widths, line heights and weights as the simulator gives them; letters that Inter lacks come from this machine's fonts. Words of the same length break in the same places, and the forms of the letters differ.

A font of the system's says in its descriptor what it is for and how large it is, and no name, as on Apple's (`Systems.swift`): asking for `.SFUI-Regular` by name finds Times New Roman there too. Wider and narrower letters (`UIFont.Width`, `Font.width`) have widths and pairs of their own (`Widths.swift`, which `tools/widths.py` writes); their forms are the usual ones, drawn wider or narrower.

The 305 fonts that an iPhone has by name, ten of which it doesn't list, can't be shipped either. Their names, heights, widths and kerning are tables of ours (`modules/CoreText/FaceTables.swift`, which `tools/faces.py` writes from what the simulator says); the letters are those of a font of this machine that is like it, as high and as wide as the font says: Liberation Sans for Helvetica, Liberation Serif for Times New Roman, and so on (`likes_of` in `packages/ios/src/paint/fonts.kova`), or Inter where there is none. A name that no font has finds Helvetica, or nothing from `UIFont(name:size:)`. Letters that such a font lacks come from one like it, as on Apple's: Times New Roman for those with serifs, Courier New for those of one width, Helvetica for the others. The room that a font wants between lines counts only where one writes.

The room of every system symbol follows Apple's own law (`SymbolLaw.swift`): three measured weights of each of the 9,649 names, and all others mixed from them. At the sizes that apps use, 9 of 77,192 compared measures aren't Apple's. Names of before are known, and `UIImage(systemName:)` has the same room for them. Which layers a symbol has, which colours are its own, which steps a variable value lights, which way it faces from right to left and what it is called are facts of the same table.

The drawings are ours (`packages/ios/symbols/drawings.txt`, 2,400 written ones in a small language that `SymbolParts.swift` explains), and by rule they make 8,907 of the names. Each fills the box that Apple's ink takes, its worst side a third of a hundredth of the letters' size away on average; the lines in it are our own, so a symbol says the same and is not the same picture. The others show what their name begins with, a car for a car's lamp, or a plain frame, in the right size, and say so once on the console; `packages/ios/tools/symbol_sheet.py --missing` lists them. All of it is one packed table in the program (`packages/ios/tools/symbols.py`, 199 KB), of which a question unpacks the blocks that it needs.

Symbols move (`SymbolMoves.swift`): bounce, wiggle, rotate, breathe, pulse, variableColor, scale, appear, disappear and replace, and where they come to rest is as on a phone. The symbols of an app's own catalogue are read and drawn as they are.

## Controls dressed in pictures

Measured with `ios-pixels-dressed`. A stepper keeps its pictures and shows none of them. A progress bar stays 4 pt high and stretches its pictures over its part, with square ends; a colour said after a picture takes its place. Segments are as high as their ground's picture and have no plate then; each shows the picture of its state, which goes on under its neighbours by its caps and is cut, so that its edges are seen only at both ends of the whole; a divider's width is a gap between all of them. A slider with a picture of its track looks as it did before there was glass: 3 pt less at each end, a track of 4 pt (or as high as the higher of two pictures), each picture over all of it and cut at the middle of a round thumb of 27 pt. Dots of pages that are pictures show only their shape, 8 pt apart, and a dot that says how far its page is takes the room of two. Where a picture is smaller than its caps, these share the room there is. Pictures in menus are no larger than 36 x 30. Not measured: a thumb of the old kind away from the middle, pictures for what is disabled or held, the ground behind dots in the dark.

## Glass beside glass, and ink on materials

Measured with `ios-pixels-melt` and `ios-pixels-half`:

- **Necks** (`modules/UIKit/Melting.swift`). In a container each piece is a distance from every point. Where two distances `a < b` are nearer to each other than `k`, the piece ends at `a - (k - b + a)² / 4k = 0`, with `k = spacing · (1 - cos) / 2` of the angle between the two ways out. So pieces that face each other meet from half the spacing on, and one that lies on another bulges nowhere. The spacing is 8 points where none is said. All necks are within 0.1 points of Apple's.
- **Who melts.** A container within another has its own spacing, and regular and clear glass keep apart. A tint lies over what has none, and a later one over an earlier one: to 1.3 points beyond the middle, where it ends softly (1.8 points).
- **Corners.** `UIGlassEffect` is a rectangle until the view says how round it is, by its layer or its `cornerConfiguration`, cut or not. A blur is round only where the view cuts.
- **Coming and going** with a `glassEffectID`. Before anything moves, the nearest other piece is looked for. Nearer than the spacing, the new piece comes from that one's middle and from a fifth of its size, as the animation goes; what lies on it is as opaque as it is far on its way, and blurred by 9 points at first. Going, it is the same the other way. Farther away a piece that goes stays, grows by a fifth, and is pale by the third power. A name that is in both branches of an `if` is one piece, which is the new one at once.
- **Levels on a material.** Words and symbols with a level make their colour of what they lie on: a line of its brightness, and its own colour made stronger or weaker (`Looks.lit`, for two kinds of material in both looks). Shapes have other lines by the same names. In SwiftUI that holds for what a `background(.someMaterial)` is under, and what an app says as a colour stays. `UIVibrancyEffect` has the same lines; made without a style it is the one from before: 2.77 times what is below on dark blurs, 1.664 times less 0.664 on light ones.
- In a `drawingGroup` a material finds nothing below and is black.

## From one picture to another

`CATransition` and `UIView.transition`, measured at six moments each (`modules/QuartzCore/Drawing.swift` and `Curl.swift`):

- What was there is what was seen last, also when the transition is added after the change that it is to show. Layers that were on the screen keep a diary of what became another since the last picture (`Frame.changed`), and a transition reads it backwards.
- **Push, move in, reveal**: the new one is all there half of the way on, and from there the old one goes. `.fromTop` comes from below. Nothing is clipped at the layer's own edge.
- **Flips**: one plate turns, as far back as its near edge needs to stay as large as it was, seen from one and a half times its width and height together, and darker by one and a half times the part of the half turn that it has made.
- **Curls**: the page goes around a cylinder of .568 of its diagonal, whose axis begins at 45 degrees and gets flatter; its back is paper that lets a little of the front through. Measured on one size only, and its shadows are near and no more.
- A screen that comes by turning over (`.flipHorizontal`) takes .75 s and turns to the left, which isn't measured.

## Who moves a view

Of SwiftUI, by 28 views that stand at a part of their way for ever (`Box.moved`, `MovesEffect`):

- Where a view is, and how large, goes by what is said for the view itself. So `v.animation(a, value:).offset(x:)` goes by `a`, as do a padding, a frame, a `position` and a stack around it, and `v.animation(nil, value:).offset(x:)` is there at once within any animation. Of two views in a stack that is moved each goes by its own, and a ground that is said after the animation goes without it.
- `v.animation(a) { $0.offset(x:) }` doesn't move by `a`: the closure's animation is for what it makes of the looks (`opacity`, `scaleEffect`), and the view itself isn't in it.
- `geometryGroup()` goes as one, by what is said around it. So do `scaleEffect`, `rotationEffect`, `opacity` and `visualEffect`, each by what is said where it stands.

## Time and particles

- A layer has a beginning and an end also where its `speed` is 0, but for the `duration`, which doesn't count then. It is still there at the very end, and a mask is always there.
- A layer keeps the cells it is given as they are then. `setValue(_:forKeyPath:)` by a cell's name reaches them, a change of the cell itself doesn't, and an equal copy goes on as the same cell.
- A cell's `timeOffset` shifts who is born, not how old: behind, each comes later and is as old then; ahead, none comes at all. A layer whose `birthRate` was 0 is, once it isn't, as if it never had been.

## What is lifted over a menu

- A view is lifted as it is, 26 points larger but at most by .15, with corners of 15 (of 26 for a row of a card, which leaves its place in the list). It has no ground unless a `UIPreviewParameters` of the app says one, whose own is white; its shadow (22 points, .3) is that of what is seen of it, or of `shadowPath`.
- The menu is in the middle of it if that is less than 10 points from the middle of the screen, and else begins at its left or ends at its right edge, whichever is farther from the middle.

## Going back under a finger

`PagePull`, `PageEdge` and `PagePan` (`modules/UIKit/Pulling.swift`) serve the stacks of UIKit and of SwiftUI. Measured on an iPhone 17:

- There are two recognizers. One takes a finger that comes down less than 5 points from the side and begins after 15; the other takes it anywhere and begins after 30, unless a slider or something that scrolls to the side lies under the finger. Turning `interactivePopGestureRecognizer` off leaves the second one on, which then takes the edge too. Without a button that leads back neither begins.
- The screen follows a little late: each step begins 21 ms after the finger's and takes 42. Let go, it goes on by a spring (response .3, damping .85) that begins at rest, unless the finger was quick and hardly anything had moved.
- The screen below hears that it appears with the layout after the gesture began. A `NavigationStack` changes its path as the finger lets go, and the screen above disappears at the end. One that comes back says nothing at all of its path; in UIKit both screens hear the whole way back, with a coordinator that says it was cancelled.
- The screen leaves from .455 of the width on, or where the finger is faster than 465 points a second as it lifts. Apple's asks for more, and for how much by no rule that could be seen (700 weren't enough, 590 were), where the finger lifts within a millisecond of its last step, as those of tests often do.
- From the edge it begins up to 50 degrees askew (60 are too many), from elsewhere up to 30 (40 are too many).

A `NavigationStack` has a `UINavigationController` that apps find from a controller of their own in it (`modules/SwiftUI/Stacked.swift`): its recognizers, how many screens it has, going back and hiding the bar work; a controller of UIKit's that is pushed on it is `unready`.

## Named styles

The second of several styles that are given (`foregroundStyle(a, b)`) is what `.secondary` fills with, and the last one goes on for all below; of one alone they are paler steps. What a `Text` says of its own words (`Text(…).foregroundStyle(.secondary)`) is always a paler first. A view says its step once: a second `.secondary` inside isn't paler. `Color.primary` and `Color.secondary` are the label colours of UIKit, and words in the rows of a list have black or white at .5, .25 and .18 instead. `.placeholder` looks as `.secondary` does, and `.selection` is the accent colour whatever the tint is.

## What draws

- **SwiftUI**: text, images, shapes, gradients (linear, radial, elliptical, angular), materials, glass, masks, blends, 3D turns, `Canvas` with its filters, layers and views, text renderers; stacks, grids, lists, forms, scroll views; buttons, toggles, sliders, steppers, pickers, date pickers, menus, fields, search; navigation and tab bars, toolbars, sheets, alerts, popovers; transitions, animations, keyframes, matched geometry; drag and drop.
- **UIKit**: views, labels, text views with selection, loupe and handles, controls, bars, sheets, alerts, menus, scroll views, date pickers, drag and drop.
- **Layers**: shapes, gradients, words, replicators, particles, rooms of three dimensions, parts of something larger; lines and columns of CoreText.
- **Around it**: status bar, home indicator, keyboard, light and dark, right to left. Apple's simulator shows the home indicator only now and then when a test or `simctl` drives it: in about one launch of ten, by no rule that an app has a part in, and sometimes it fades within three seconds. So the pictures of tests and of `shot` are without it, and the live screen has it, as a phone in somebody's hand.
- **Pictures**: `ImageRenderer`, `UIGraphicsImageRenderer`, `render(in:)`, `drawHierarchy`, `pngData`, `jpegData`; PNG, JPEG, WebP, GIF, TIFF, BMP and HEIC (its pictures, tiles, films and opacity) are read by Kova, and all of them but WebP are written; AVIF is neither.

## What doesn't, and says so

The program ends with code 86 and the name of what it was asked for. It never shows something else in silence.

- Layers: their `filters` and the compositing filters that aren't blend modes, transitions by names that Apple doesn't document (a page that curls aside), an animation of a key it doesn't know, particles with other contents than a `CGImage`.
- Text: more than 2048 different emoji in lines of CoreText, columns of CoreText in a shape with a hole or around others, and tabs there that end or centre words.
- SwiftUI: the backdrop of a `Canvas` for anything but to fill a path, a symbol in gradients of its colours, the ground behind the dots of pages, default toolbar items other than the search field, tokens and suggestions of a search field, a table with room for a second column.
- UIKit: compiled nibs and storyboards, pictures of an app's own for search bars, the effects of the lines of tables and lists, a `UIPageViewController` whose pages curl and a screen that comes as one (`.partialCurl`).
- The keyboard of emoji, writing by voice, some return keys, and in the menu over a selection what belongs to other apps: Look Up, Translate, Share….
- Films and sound: the picture of a film, `AVPlayer` and `AVSampleBufferDisplayLayer`.
- Web pages, a second scene, a `CGImage` with 16 bits a part, and of PDF and SVG what `unready` names.

Not measured yet: effects behind cells and buttons, as the lines of tables and lists and over what a screen grows out of; the shadows that a style brings (`.shadow(.inner(…))`) on words, signs and lines; recognizers of UIKit's on views of SwiftUI's; a blur that is `opaque` (drawn with the edges of its view, a mirror image beyond them and black where the view has nothing); what an empty field asks for in looks of its own, and where that is in one that grows; layers whose y goes up, and what stands upright in them; pictures in menus that an app drew itself; the turns in space and the backdrop of a `Canvas`; how previews of menus look on a dark ground, and where a field with a picture in it pushes its words; what a tint makes of glass over other grounds than a dark grey; glass that comes where none is near, that has no `glassEffectID`, or that lies in a stack which comes as one; glass under a finger that isn't a button's stays as it is; labels in UIKit's glass keep their colours.

Known to differ, and drawn all the same: a submenu is there at once, without its motion; a month of a calendar changes without one; words that are dropped are drawn twice for most of a second on Apple's, in their text and on the plate that goes, and here the plate goes at once; the particles of a layer have a chance of their own, so each is elsewhere than on Apple's; `allowsEdgeAntialiasing` holds for all edges, whatever `edgeAntialiasingMask` says; `disablesGroup` and `opaque` do nothing to the filters of a canvas; the loupe has no coloured rim; the forms of emoji are the machine's; in a window without a scene a `NavigationStack`, a `UINavigationController` and a `TabView` lay out what they show, and Apple's never get to it.

## The gallery

`gallery/` is an app with a screen for each of these things (`App/GalleryApp.swift` has their names). `SCREEN` says which one is shown:

```bash
SCREEN=colours blinkrun ios shot ios/gallery -o colours.png [--dark]
```

`Shots/main.swift` takes them all, and has steps of its own for what needs a finger. It is run by the compiler of `packages/swift`:

```bash
cd packages/swift && kova build --release cmd/swift && (cd ../ios && kova build --release cmd/paint)
BLINKRUN_IOS_PAINT=../ios/kova-out/release/paint kova-out/release/swift --lib=../../ios/lib --lib=../../ios/modules --lib=<folder with Gallery/, a copy of App/> ../../ios/gallery/Shots/main.swift -- <out> [dark] [name[~more][:step,…]]…
```

A step is a name or a place to tap (`120x300`), or one of these:

| Step | |
| --- | --- |
| `hold=` `press=` `twice=` `left=` `right=` | a long press, a finger that stays down, two taps, a swipe; of a name or a place |
| `flick=AxBxCxDxSPEED` | from A, B to C, D, so many points a second, and it lets go on the way |
| `pull=` `carry=` | the same, and it stays there; `carry` after a long press |
| `drop` | every finger lets go |
| `type=words` | on the keys; `RETURN` ends a line |
| `wait` | a third of a second |
| `film=SECONDS` | as the last step: pictures as fast as they come, each with its moment |

`LINE=1` shows the line at the bottom of the screen, `PART=1` keeps what moves where it is at that moment, and `MEASURE=<folder>` has the screens that measure something write it there.

## Comparing

A picture of Apple's simulator is taken on a Mac with the same gallery (`xcrun simctl io <id> screenshot`, status bar at 9:41) and stays out of the repository. Then:

```bash
cd packages/ios && kova build --release cmd/compare
kova-out/release/compare ours.png theirs.png out.png
```

It says how many px in a hundred are wrong and where the worst places are, in points; `out.png` has ours, theirs and what is wrong side by side. A px counts when nothing like it is within 4 px: letters of another form pass, a box that is a point off doesn't.

## Variables

| | |
| --- | --- |
| `BLINKRUN_IOS_LIBRARY=<folder>` | `lib` and `modules` are read from there (`<repo>/ios`), and not those that the program has in it: to change them without building it |
| `BLINKRUN_IOS_PAINT=<file>` | the painter, where it isn't in the same process |
| `BLINKRUN_LOOK=dark` | the look that an app begins with |
| `BLINKRUN_CHECK_KEPT=1` | every picture is written twice, and an old part that was kept is told; with `stop` the app ends there |

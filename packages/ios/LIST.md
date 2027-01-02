# The display list

What an app shows, as bytes. `ios/modules` write it (`CoreGraphics/DisplayList.swift`), `packages/ios/src/paint` reads it and makes the picture. The two know nothing else of each other.

Everything is a word of 32 bits, little-endian: a whole number without sign (`u`), a number with a fraction (`f`, IEEE 754), or a colour, which is four `f`: red, green, blue and alpha in sRGB, not multiplied by alpha; what lies
outside of 0…1 is a colour sRGB doesn't have. Lengths are in points, x to the right and y down.

A list is a **header** of 6 words, then operations until the bytes end.

| Word | |
| --- | --- |
| `u` | `0x4C534F49`, the letters `IOSL` |
| `u` | the version, 1 |
| `u` `u` | width and height of the picture in px |
| `f` | px per point |
| `u` | flags: 1 the picture starts black instead of clear |

An **operation** is a word that says which, a word that says how many words follow, and those. A reader refuses an operation it doesn't know, one that is too short and one that is too long: nothing is left out in silence.

## Operations

| | Name | Words |
| --- | --- | --- |
| 1 | save | none |
| 2 | restore | none. Ends the last `save`, `layer` or `turned`, with its matrix and its clip |
| 3 | transform | `a b c d tx ty`: what follows goes through this matrix first |
| 4 | clip | a rule, with 256 added where its edges aren't smoothed, a shape: what follows is only seen inside of it |
| 5 | layer | a blend, an opacity, `u` whether bounds follow, the bounds (`x y width height`), `u` how many filters, the filters. What follows is drawn by itself; `restore` lays it down. Without bounds the painter finds out by itself how much room it takes |
| 6 | turned | `x y width height`, then 9 `f`: a matrix of three rows, `u` 1 where its edges are smoothed. What follows is drawn on a picture with these bounds, which `restore` lays down through the matrix: x is `(m0 x + m1 y + m2) / (m6 x + m7 y + m8)` |
| 7 | backdrop | `u` how many filters, the filters, a rule, a shape: what was painted so far goes through the filters, inside of the shape. At its edge the filters see it mirrored. It sees through layers that are open, down to the ground |
| 8 | fill | a rule, a blend, an opacity, a paint, a shape |
| 9 | stroke | width, miter limit, `u` cap (0 butt, 1 round, 2 square), `u` join (0 miter, 1 round, 2 bevel), the dash's phase, `u` how many dashes, the dashes, a blend, an opacity, a paint, a shape |
| 10 | shadow | `dx dy sigma`, a colour, `u` 1 to leave out what lies under the shape itself, 2 to turn it inside out: it lies all around the shape then, as far as four sigmas from its box, as what falls into a hole with that edge, a rule, a shape |
| 11 | image | `u` the image, `x y width height` of the part of it in px, `x y width height` of where it goes, `u` how px are found (see below; with 256 added where its edges aren't smoothed, 512 where it goes on past them with its last px, for a clip that lies on them), a blend, an opacity, `u` whether a colour follows, the colour: the image is then a stencil for it |
| 12 | letters | `u` the font, `f` size, `u` flags (1 every letter is fitted to its advance, 2 a line to draw along the letters follows, 4 each cluster is an emoji: a picture in a square whose lower left corner is at its place and that is as wide as its advance), the width of that line if there is one, a blend, an opacity, a paint, `u` how many clusters, for each `u` bytes, `x y advance`, then the UTF-8 of all, filled up to a word |
| 13 | glyphs | `u` the font, `f` size, a blend, an opacity, a paint, `u` how many, for each `u` the glyph, `x y` |
| 14 | glass | a glass, a shape: what was painted so far is seen through it, as by `backdrop` |
| 15 | if light | `x y width height`, `f` a limit, `u` how many words: those that follow are left out unless what is painted there so far is brighter on the whole, from 0 to 1 |
| 16 | go on | `u` how many words that follow are left out |
| 17 | veil | `x y width height`, a veil: what was painted so far there gets blurred and toned, more or less so by its height. Nothing beyond the rectangle is seen in the blurs, nor does it count as dark |
| 22 | put by | `u` a number, `x y width height`, a colour (`r g b`), `f` a sigma: what was painted so far there is kept under the number, over the colour where it is seen through, and blurred, for a veil that comes later in the list |
| 20 | font | `u` the number it gets, `u` kind (0 a file, 1 the system's, 2 the system's with one width, 3 rounded, 4 one by the name of its family, whose letters the machine's fonts stand in for), weight (`f`, 400 is regular), `f` slant (the tangent), `u` how many axes, for each `u` the tag and `f` the value, `u` bytes, the file filled up to a word; of kind 4 the family's name. Its axes are `capH`, how high its capitals are as a part of its size, `ital`, 1 if its letters lean by themselves, and `serf`, 1 if they have serifs. Kinds 1, 2 and 3 have `ital`, 1 if their letters lean, `tnum`, 1 if their digits are all as wide, and `wdth`, how much wider than usual or narrower they are |
| 21 | stand | `u` how letters stand from here on: 0 as on an iPhone, which puts pens on whole px, or on halves and thirds for small letters, and the line that they stand on lower to a whole one; 1 where the pens are; 2 on whole px, small ones too. `f` how many px a unit has here in the picture that a layer keeps of what it draws, or 0 to leave that as it is: letters stand on the px of that, and are laid down with it. `restore` ends both |

Fonts stay after the list that brought them, for all that are painted by the same painter: a file goes over once. Pictures aren't in lists: the painter keeps them under the numbers that lists name, whether they came as files, as px or were painted
there. `src/paint/answer.kova` and `src/screen.kova` say how it is asked to.

## What they are made of

- A **rule**: `u`, 0 what the outline winds around, 1 even-odd.
- A **shape**: `u` kind, then
  - 0 a rectangle: `x y width height`;
  - 1 a rounded one: `x y width height`, the radii of the corners from the top left clockwise, `u` 0 for circles, 1 for the system's continuous corners (which are a little other ones where round corners differ);
  - 2 an ellipse: `x y width height`;
  - 3 a path: `u` steps, `u` points, the steps a byte each and filled up to a word (0 move, 1 line, 2 a curve with one control point, 3 with two, 4 close), then `x y` of the points in the order of drawing: control points first.
- A **paint**: `u` kind, with 256 added where edges aren't smoothed, then
  - 0 a colour;
  - 1 a linear gradient, `x y` where it starts and where it ends;
  - 2 a radial one, `x y radius` of the circle where it starts and of the one where it ends;
  - 3 an angular one, `x y` of its middle and `f` where it starts in radians, clockwise from the right;
  - 4 a picture that repeats: `u` its number, `u` how px are found, of which only 0 and 1 are told apart.
  - 5 what was painted so far, seen through filters: `u` how many, the filters, `x y width height` of the room at whose edges they see it mirrored. Nothing follows.

  A gradient goes on with a matrix (`a b c d tx ty`) from its own space to that of the shape, `u` flags (1 what lies before the start is painted too, 2 what lies after the end), `u` how many stops, for each `f` where and a colour. A
  picture goes on with the matrix alone.
- **How px are found** in a picture: `u`, 0 the nearest, 1 mixed from the four around, however small it is drawn (as layers do it), 2 where it is drawn smaller every px weighs all that it covers (as contexts do it), 3 where it is drawn smaller the mean of
  four places in each px, 4 where it is drawn smaller between the sizes of the picture halved over and over: an `f` follows, how many halves further down, 5 mixed from the four around in the steps of Core Graphics (eight from px to px, smaller near one than half way between two), 6 the same, and where it is drawn smaller the mean of all that a px covers. Where it isn't drawn smaller 3 and 4 are 1, and 2 is 5. With 65536 times 1 or 2 added the picture is drawn larger by
  way 0 or 1, whatever it is for smaller.
- A **blend**: `u`, the number of `CGBlendMode`, from 0 for `normal` to 27 for `plusLighter`.
- An **opacity**: `f`, 0 to 1.
- A **filter**: `u` kind, then 0 a blur: `f` sigma; 1 colours: 20 `f`, four rows for red, green, blue and alpha with a column for each and one that is added; 2 a shadow under all: `dx dy sigma`, a colour; 3 light becomes alpha; 4 a **tone**: `f` chroma, four `f`
  `c0…c3`, three `f` to add. With `y` the light of a colour, 0 to 1, each of its parts `x` becomes `c0 + c1 y + c2 y² + c3 y³ + chroma (x − y)` and what is added for it; 5 a threshold: two `f`, and what is as opaque as
  the first or up to the second is wholly there, nothing else is; 6 into linear light; 7 back from it; 8 a shadow of another kind: `dx dy sigma`, a colour, a blend, `u` flags (1 it lies over what casts it, mixed by the blend; 2 it is there alone; 4 it is where
  what casts it isn't); 9 a blur with firm edges: `f` sigma, in a layer that says its bounds, outside of which it sees a mirror image of what is inside.
- A **veil**: of a mixture as of glass the sigma of the wide blur, how far each colour goes from that towards a narrow one where that is brighter and where it is darker, and the tone (`f` chroma, `c0…c3`, three to add); `f` how much there is of all of it, 0 to 1; `u` the number under which something was `put by`, or 0, and how much of its colour and of its light are added there in place of the three; `u` how many narrow blurs are made and the sigma of each, from
  the smallest on (any sigma between two is mixed from them, and 0 is what is there itself); `u` how many heights, from the top down, and for each five `f`: where it is, the sigma of what is seen plainly, that of the narrow blur in the mixture, how much there is of the mixture and how much of the tone. Between two heights all goes evenly.
- A **glass**: the sigma of a wide blur and of a narrow one, how far each colour goes from the wide one towards the narrow one where that is brighter and where it is darker, `f` chroma, `f` soft (the chroma is less by it the brighter what is below: `chroma - soft * brightness`), the rest of a tone (`c0…c3`, what is added), how far in from the edge its
  lens reaches and how far that bends the narrow blur at the edge, the light of the line on edges that look up or down and of the glow at the top and the bottom of the whole, how much more there is of the line and of the glow (each an `f`) over white than over black, how dark the hair around it is at the sides and then above and below (each two `f`: over black, and how much that changes up to white), `u` flags: 1 some of the
  colour comes from farther away: the sigma of a third blur follows, how much farther out than its own place a px at the edge sees it (less up to as far inside), how much of it there is where the mixture of the two others has a brightness (`c0…c3` as in a tone), and how much of that share holds for the brightness too; 2 the app gave the glass a colour, which lies over what it is
  without that: `f` how opaque it is, `u` 1 the hair around the glass has it too, red, green and blue over a glass that is dark and then over one that is light, `f` how far it is from the one to the other where the glass is black and `f` how much farther where it is white, `f` how much of the glass's own colour is seen.

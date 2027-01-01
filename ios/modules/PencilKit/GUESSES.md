# What is guessed here

What we know only from Apple's documentation, until Apple's simulator has said so. A line that was measured is struck out, with what came of it.
The question is `ios-charts-pencil`; the case is in brackets.

- The least, most and usual widths of inks and erasers, and which version of the format each needs [inks]
- How much a marker, a pencil, a crayon and a watercolour cover; they are drawn as plain colour here, without grain [looks]
- Beyond its first and last point a curve goes on as straight as it came, so that it begins and ends on them [curve]
- `interpolatedPoints(by:)` ends with the last point [curve]
- `renderBounds` is what the dots of the pen cover, and `bounds` of nothing is `.null` [bounds]
- What `convertColor` makes of a colour for the dark: as light as it was dark, of the same hue [colors]
- A finger's points are the points of the curve; all are as wide as the tool, with full force and opacity, upright [finger]
- The change is told once, at the next turn of the main queue, also for what the app set itself [finger]
- The eraser `.bitmap` splits a stroke into strokes of their own (Apple's may keep it and mask it); `.vector` takes all that it touches [erase]
- One finger draws and two move the paper, unless only the pencil may draw [finger]

Not there: the palette of `PKToolPicker` isn't drawn and the lasso and the ruler do nothing, which is said once in the log. A drawing is written down in a form
of our own, since Apple's isn't documented: one that Apple's PencilKit wrote says `unready`.

# What is not measured in Swift Charts

Some 220 pictures and 13 trees of Apple's simulator were compared; they are the same but for the letters' edges. What follows was not asked, or not answered yet (`ios-charts-laws4`).

- The signs of the fourth and later kinds on a line (circle, square, triangle are measured), and whether `Circle()` or a view on a line hides the line under it as the signs of `BasicChartSymbolShape` do.
- From which number on an axis says 1.0E6 and below which 1.0E-5: 400,000 and 0.0001 are written out, 4,000,000 and 0.000004 are not.
- Dates on an axis that goes up: with a `unit` the first is at the top, and without one at the bottom until that is known.
- `angularInset` of a full circle: an inset of 6 moves the sides by 5 at Apple's and by 6 here; one of 1.5 in a ring is the same.
- How many decimals the values have that are heard, where a scale isn't from 0 to 10; what is heard of charts with marks of several kinds, or that scroll.
- A chart that scrolls both ways says so (`unready`), and so does a chart in space beyond its first look.

# Places.bin

Where the letters of an iPhone's system font have their ink: for each letter the left and the lower edge, the width and the height of its box, as whole numbers of 2048ths of the font's
size. There are numbers only, of 425 letters in twenty fonts (regular, the lightest and the heaviest, upright and slanted, at 17 and at 48 points; round ones; those as wide as each other).
No outline, no picture, no file and no text of Apple's is in it, and none can be made of it.

How they were got: a small app of ours ran in Apple's simulator of iOS 27 and asked Core Text, with the public functions `CTFontGetBoundingRectsForGlyphs` and
`CTFontGetAdvancesForGlyphs`, for the box of one letter after the other. Some of the slanted, the lightest and the heaviest ones weren't asked for and were reckoned out of the others.

What they are for: our own letters, which are Inter's and Geist Mono's, are each put into the box that is told here, so that the ink is where an iPhone has it. How far the pen goes on after a
letter isn't from here (`ios/modules/CoreText`), so lines are as wide and break where they do with and without the file.

It can be left out. Nothing else needs it: then letters are where their own fonts have them.

    python3 packages/ios/tools/places.py ANSWER-FOLDER    # makes it anew
    python3 packages/ios/tools/places.py --none           # takes it away

Build `packages/ios` after either.

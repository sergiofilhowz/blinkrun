// Symbols of our own, for the names that apps use most. They stand for the same things as Apple's and aren't copies of them: what they have
// in common is the room that they take. SymbolParts.swift says how a line is read. A line that starts with = is another one, turned by a
// quarter for each >, or as in a mirror with |. Sorted by name, as a line is looked for in the middle first.

nonisolated let symbolDrawings: StaticString = """
    2h T2h 0 0 70 f
    abs TABS 0 0 70 f
    ac TAC 0 0 70 f
    accessibility O 50 50 46 s O 50 24 6.5 f M 26 39 C 40 43 60 43 74 39 M 50 42 V 56 M 38 80 L 45 56 H 55 L 62 80 s
    airplane M 104 49.5 C 104 44 98 41 88 41 H 70 L 46 6 Q 44 4 40 4 H 36 L 48 41 H 26 L 14 28 H 6 L 12 49.5 L 6 71 H 14 L 26 58 H 48 L 36 95 H 40 Q 44 95 46 93 L 70 58 H 88 C 98 58 104 55 104 49.5 Z g 5
    airplane.arrival =airplane.departure
    airplane.departure M 8 34 L 18 30 L 34 42 L 54 32 L 28 8 L 42 4 L 78 22 L 104 12 C 116 8 122 22 110 28 L 32 62 C 24 64 18 58 8 34 Z g 4 M 6 88 H 118 s
    airplay.audio M 24 74 L 50 48 Q 54 46 58 50 L 82 74 Q 86 80 78 80 H 26 Q 18 80 24 74 Z f A 52 48 20 140 400 s A 52 48 34 130 410 s A 52 48 48 130 410 s
    airplay.video M 22 74 H 16 Q 4 74 4 62 V 16 Q 4 4 16 4 H 98 Q 110 4 110 16 V 62 Q 110 74 98 74 H 92 s M 32 86 L 54 58 Q 57 55 60 58 L 82 86 Q 86 93 78 93 H 36 Q 28 93 32 86 Z f
    alarm O 47 54 42 s M 47 30 V 56 L 62 66 t M 6 24 C 6 12 14 5 26 5 M 88 24 C 88 12 80 5 68 5 s M 18 84 L 8 98 M 76 84 L 86 98 s
    alt M 4 84 L 34 5 H 42 L 66 84 H 96 M 64 5 H 96 s
    american.football M 4.5 94.5 C -2 40 40 -2 94.5 4.5 C 101 59 59 101 4.5 94.5 Z s M 34 65 L 65 34 M 36 50 L 49 63 M 50 36 L 63 49 M 43 43 L 56 56 t M 5 62 L 37 94 M 62 5 L 94 37 t
    ant E 40.5 22 13 13 s E 40.5 50 11 12 s E 40.5 88 16 24 s M 32 12 L 22 4 M 50 12 L 60 4 M 30 46 L 12 38 L 8 20 M 52 46 L 70 38 L 74 20 M 30 56 H 12 L 4 66 M 52 56 H 70 L 78 66 M 28 76 L 12 86 V 106 M 54 76 L 70 86 V 106 s
    antenna.radiowaves.left.and.right O 52 40 9 f M 52 48 V 88 s %1/2 A 52 40 25 128 232 s A 52 40 25 -52 52 s %2/2 A 52 40 45 130 230 s A 52 40 45 -50 50 s
    app R 4 4 82 83 20 s
    app.dashed M 4 22 Q 4 4 22 4 M 36 4 H 54 M 68 4 Q 86 4 86 22 M 86 36 V 54 M 86 68 Q 86 86 68 86 M 54 86 H 36 M 22 86 Q 4 86 4 68 M 4 54 V 36 s $ 22 22 46 46
    apple.logo M 39 28 C 50 20 74 22 76 48 C 77 72 62 92 52 92 C 46 92 44 89 39 89 C 34 89 32 92 26 92 C 16 92 1 72 2 48 C 4 22 28 20 39 28 Z g 3 M 39 24 C 39 12 46 4 56 2 C 57 14 50 22 39 24 Z g 2
    apple.terminal R 4 4 107 82 14 s M 19 24 L 33 35 L 19 46 M 42 48 H 62 s
    appletv R 4 4 89 89 20 s O 34 48 8 f M 50 38 V 54 Q 50 59 56 58 M 44 42 H 56 M 64 42 L 71 58 L 78 42 t
    applewatch R 8 22 50 60 14 s M 17 22 L 20 9 Q 21 4 26 4 H 40 Q 45 4 46 9 L 49 22 M 17 82 L 20 95 Q 21 100 26 100 H 40 Q 45 100 46 95 L 49 82 s M 67 42 V 54 s $ 18 34 31 36
    archivebox R 4 4 90 24 6 s M 11 28 V 72 Q 11 86 25 86 H 73 Q 87 86 87 72 V 28 s M 36 46 H 62 s $ 26 38 46 40
    archivebox.fill R 0 0 98 27 7 f M 8 32 H 90 V 72 Q 90 90 72 90 H 26 Q 8 90 8 72 Z f R 31 40 36 11 5.5 i
    arrow.2.circlepath =arrow.trianglehead.2.clockwise.rotate.90
    arrow.2.squarepath M 28 72 V 26 Q 28 9 45 9 H 76 M 93 20 V 64 Q 93 81 76 81 H 45 s M 10 62 L 28 84 L 46 62 Z g 3 M 75 28 L 93 6 L 111 28 Z g 3
    arrow.backward =arrow.left
    arrow.backward.to.line =arrow.left.to.line
    arrow.branch =arrow.trianglehead.branch
    arrow.clockwise A 43.5 62 39 -62 200 s M 40 4 L 62 24 L 42 46 s
    arrow.counterclockwise =arrow.clockwise |
    arrow.down =arrow.up >>
    arrow.down.backward =arrow.down.left
    arrow.down.backward.and.arrow.up.forward =arrow.down.left.and.arrow.up.right
    arrow.down.document @document 0 0 82 105 M 41 50 V 84 M 26 70 L 41 85 L 56 70 s
    arrow.down.document.fill @document.fill 0 0 82 105 M 41 52 V 86 M 26 72 L 41 87 L 56 72 k 1
    arrow.down.forward =arrow.down.right
    arrow.down.forward.and.arrow.up.backward =arrow.down.right.and.arrow.up.left
    arrow.down.left =arrow.up.right >>
    arrow.down.left.and.arrow.up.right =arrow.down.right.and.arrow.up.left |
    arrow.down.right =arrow.up.right >
    arrow.down.right.and.arrow.up.left M 4 4 L 39 39 M 12 40 H 40 V 12 M 90 91 L 54 55 M 81 54 H 53 V 82 s
    arrow.down.to.line =arrow.up.to.line >>
    arrow.down.to.line.compact =arrow.up.to.line.compact >>
    arrow.forward =arrow.right
    arrow.forward.to.line =arrow.right.to.line
    arrow.left =arrow.up >>>
    arrow.left.and.right M 4 30 H 92 M 30 4 L 4 30 L 30 56 M 66 4 L 92 30 L 66 56 s
    arrow.left.arrow.right M 88 29 H 5 M 30 4 L 4 29 L 30 54 M 7 86 H 90 M 65 61 L 91 86 L 65 111 s
    arrow.left.to.line =arrow.up.to.line >>>
    arrow.left.to.line.compact =arrow.up.to.line.compact >>>
    arrow.merge =arrow.trianglehead.merge
    arrow.right =arrow.up >
    arrow.right.to.line =arrow.up.to.line >
    arrow.right.to.line.compact =arrow.up.to.line.compact >
    arrow.trianglehead.2.clockwise =arrow.trianglehead.2.clockwise.rotate.90 >
    arrow.trianglehead.2.clockwise.rotate.90 M 20 46 C 22 22 40 5 60 5 C 76 5 90 14 97 28 M 99 54 C 97 78 79 95 59 95 C 43 95 29 86 22 72 s M 78 26 H 116 L 99 50 Z g 3 M 41 74 H 3 L 20 50 Z g 3 $ 36 27 47 46
    arrow.trianglehead.2.counterclockwise =arrow.trianglehead.2.clockwise |
    arrow.trianglehead.2.counterclockwise.rotate.90 =arrow.trianglehead.2.clockwise.rotate.90 |
    arrow.trianglehead.branch M 46 92 V 50 C 46 36 20 40 20 22 M 46 50 C 46 36 72 40 72 22 s M 20 0 L 36 24 H 4 Z g 3 M 72 0 L 88 24 H 56 Z g 3
    arrow.trianglehead.clockwise A 50 60 45 -62 210 s M 48 1 L 74 20 L 49 38 Z g 3 $ 24 36 52 48
    arrow.trianglehead.clockwise.rotate.90 =arrow.trianglehead.clockwise >
    arrow.trianglehead.counterclockwise =arrow.trianglehead.clockwise |
    arrow.trianglehead.counterclockwise.rotate.90 =arrow.trianglehead.counterclockwise >>>
    arrow.trianglehead.merge M 4 92 C 4 66 30 62 30 40 M 56 92 C 56 66 30 62 30 40 V 26 s M 30 0 L 46 25 H 14 Z g 3
    arrow.trianglehead.pull O 11 86 7 s M 11 78 V 24 s M 11 0 L 24 22 H -2 Z g 3 O 39 86 7 s M 39 78 V 34 Q 39 20 28 20 s
    arrow.trianglehead.swap M 20 92 C 20 60 76 50 76 20 M 76 92 C 76 74 66 64 57 58 M 20 20 C 20 34 28 42 37 48 s M 20 0 L 37 24 H 3 Z g 3 M 76 0 L 93 24 H 59 Z g 3
    arrow.trianglehead.turn.up.right M 5 86 V 48 Q 5 28 23 28 H 42 s M 42 8 L 70 28 L 42 48 Z g 5
    arrow.trianglehead.turn.up.right.circle @circle 0 0 100 100 @arrow.trianglehead.turn.up.right 26 26 46 42
    arrow.turn.down.left =arrow.turn.down.right |
    arrow.turn.down.right M 5 4 V 32 Q 5 46 19 46 H 86 M 60 18 L 88 46 L 60 74 s
    arrow.turn.left.down =arrow.turn.right.down |
    arrow.turn.left.up =arrow.turn.right.up |
    arrow.turn.right.down =arrow.turn.up.right >
    arrow.turn.right.up =arrow.turn.down.right >>>
    arrow.turn.up.left =arrow.turn.up.right |
    arrow.turn.up.right M 5 74 V 46 Q 5 32 19 32 H 86 M 60 4 L 88 32 L 60 60 s
    arrow.up M 37 89 V 5 M 4 38 L 37 4 L 70 38 s
    arrow.up.and.down =arrow.left.and.right >
    arrow.up.and.down.and.arrow.left.and.right M 60 5 V 115 M 5 60 H 115 M 44 20 L 60 4 L 76 20 M 44 100 L 60 116 L 76 100 M 20 44 L 4 60 L 20 76 M 100 44 L 116 60 L 100 76 s
    arrow.up.arrow.down M 29 88 V 5 M 4 30 L 29 4 L 54 30 M 86 8 V 91 M 61 66 L 86 92 L 111 66 s
    arrow.up.backward =arrow.up.left
    arrow.up.backward.and.arrow.down.forward =arrow.up.left.and.arrow.down.right
    arrow.up.document @document 0 0 82 105 M 41 86 V 52 M 26 66 L 41 51 L 56 66 s
    arrow.up.document.fill @document.fill 0 0 82 105 M 41 88 V 54 M 26 68 L 41 53 L 56 68 k 1
    arrow.up.forward =arrow.up.right
    arrow.up.forward.and.arrow.down.backward =arrow.up.right.and.arrow.down.left
    arrow.up.left =arrow.up.right |
    arrow.up.left.and.arrow.down.right M 37 38 L 5 5 M 4 32 V 4 H 32 M 56 56 L 88 89 M 61 90 H 89 V 62 s
    arrow.up.right M 5 68 L 67 6 M 22 5 H 68 V 51 s
    arrow.up.right.and.arrow.down.left =arrow.up.left.and.arrow.down.right |
    arrow.up.to.line M 4 4 H 70 M 37 98 V 20 M 6 51 L 37 19 L 68 51 s
    arrow.up.to.line.compact M 4 4 H 70 M 37 82 V 20 M 6 51 L 37 19 L 68 51 s
    arrow.uturn.backward =arrow.uturn.left
    arrow.uturn.down =arrow.uturn.left >>> |
    arrow.uturn.forward =arrow.uturn.right
    arrow.uturn.left M 32 4 L 5 31 L 32 58 M 6 31 H 60 C 78 31 88 42 88 58 C 88 76 78 88 60 88 H 32 s
    arrow.uturn.right =arrow.uturn.left |
    arrow.uturn.up =arrow.uturn.left >
    arrowshape.backward =arrowshape.left
    arrowshape.down =arrowshape.right >
    arrowshape.forward =arrowshape.right
    arrowshape.left =arrowshape.right |
    arrowshape.right M 50 8 L 94 46 Q 97 49 94 52 L 50 90 Q 46 92 46 87 V 68 H 10 Q 4 68 4 62 V 36 Q 4 30 10 30 H 46 V 11 Q 46 6 50 8 Z s
    arrowshape.turn.up.backward =arrowshape.turn.up.left
    arrowshape.turn.up.backward.2 =arrowshape.turn.up.left.2
    arrowshape.turn.up.forward =arrowshape.turn.up.right
    arrowshape.turn.up.left M 46 8 L 6 44 Q 3 47 6 50 L 46 86 Q 50 88 50 83 V 66 C 76 66 90 72 104 90 C 102 56 84 30 50 28 V 11 Q 50 6 46 8 Z s
    arrowshape.turn.up.left.2 M 66 8 L 30 44 Q 27 47 30 50 L 66 86 Q 70 88 70 83 V 66 C 96 66 110 72 124 90 C 122 56 104 30 70 28 V 11 Q 70 6 66 8 Z s M 42 10 L 6 44 Q 3 47 6 50 L 42 84 s
    arrowshape.turn.up.left.fill M 46 8 L 6 44 Q 3 47 6 50 L 46 86 Q 50 88 50 83 V 66 C 76 66 90 72 104 90 C 102 56 84 30 50 28 V 11 Q 50 6 46 8 Z g 8
    arrowshape.turn.up.right =arrowshape.turn.up.left |
    arrowshape.up =arrowshape.right >>>
    arrowtriangle.backward =arrowtriangle.left
    arrowtriangle.down =arrowtriangle.up >>
    arrowtriangle.forward =arrowtriangle.right
    arrowtriangle.left =arrowtriangle.up >>>
    arrowtriangle.left.and.line.vertical.and.arrowtriangle.right M 50 20 Q 50 16 46 18 L 7 47 Q 4 50 7 53 L 46 82 Q 50 84 50 80 Z s M 72 4 V 96 s M 94 20 Q 94 16 98 18 L 137 47 Q 140 50 137 53 L 98 82 Q 94 84 94 80 Z s
    arrowtriangle.right =arrowtriangle.up >
    arrowtriangle.right.and.line.vertical.and.arrowtriangle.left M 4 20 Q 4 16 8 18 L 47 47 Q 50 50 47 53 L 8 82 Q 4 84 4 80 Z s M 72 4 V 96 s M 140 20 Q 140 16 136 18 L 97 47 Q 94 50 97 53 L 136 82 Q 140 84 140 80 Z s
    arrowtriangle.up M 31 9 Q 38 0 45 9 L 74 62 Q 80 75 66 75 H 10 Q -4 75 2 62 Z s
    aspectratio R 4 4 107 82 14 s M 18 34 V 18 H 36 M 79 72 H 97 V 56 s
    asterisk M 40 4 V 84 M 4 24 L 76 64 M 76 24 L 4 64 s
    at M 72 30 V 58 C 72 78 97 76 97 52 C 97 24 78 4 51 4 C 23 4 4 24 4 52 C 4 80 23 100 51 100 C 62 100 70 97 77 92 s O 51 52 21 s
    atom E 53 59 18 54 s M 99.8 86 C 95 94 70 86 44 71 C 18 56 2 40 6.2 32 C 11 24 36 32 62 47 C 88 62 104 78 99.8 86 Z s M 6.2 86 C 11 94 36 86 62 71 C 88 56 104 40 99.8 32 C 95 24 70 32 44 47 C 18 62 2 78 6.2 86 Z s O 53 59 6 f
    australiandollarsign TA$ 0 0 70 f
    australsign T₳ 0 0 70 f
    backpack M 12 40 C 12 20 24 12 44 12 C 64 12 76 20 76 40 V 92 Q 76 104 64 104 H 24 Q 12 104 12 92 Z s M 32 12 C 32 2 56 2 56 12 M 12 70 H 76 M 54 64 V 78 M 30 34 H 58 s
    backward =forward |
    backward.end =forward.end |
    bag M 14 28 H 73 Q 80 28 81 35 L 83 82 Q 84 94 72 94 H 15 Q 3 94 4 82 L 6 35 Q 7 28 14 28 Z s M 27 40 V 20 C 27 10 34 4 43.5 4 C 53 4 60 10 60 20 V 40 s $ 22 46 43 38
    bag.fill M 14 28 H 73 Q 80 28 81 35 L 83 82 Q 84 94 72 94 H 15 Q 3 94 4 82 L 6 35 Q 7 28 14 28 Z g 8 M 27 28 V 20 C 27 10 34 4 43.5 4 C 53 4 60 10 60 20 V 28 s M 27 32 V 42 M 60 32 V 42 k 1
    bahtsign T฿ 0 0 70 f
    balloon M 31.5 94 C 14 86 4 64 4 42 C 4 18 16 4 31.5 4 C 47 4 59 18 59 42 C 59 64 49 86 31.5 94 Z M 31.5 100 C 26 112 38 116 31.5 129 s M 16 38 C 16 28 22 20 30 20 t
    balloon.2 @balloon 0 0 54 112 @balloon 42 22 52 112
    bandage M 64 8 L 104 48 Q 112 58 104 68 L 68 104 Q 58 112 48 104 L 8 64 Q 0 54 8 44 L 44 8 Q 54 0 64 8 Z M 28 26 L 86 84 M 84 28 L 26 86 s O 56 46 3.6 f O 56 66 3.6 f O 46 56 3.6 f O 66 56 3.6 f
    banknote R 4 4 121 73 12 s O 64.5 40.5 16 s O 22 40.5 4.5 f O 107 40.5 4.5 f
    barcode M 4 4 V 71 M 18 4 V 58 M 32 4 V 58 M 47.5 4 V 71 M 62 4 V 58 M 77 4 V 58 M 91 4 V 71 s
    barcode.viewfinder @viewfinder 0 0 96 96 M 24 28 V 68 M 36 28 V 68 M 60 28 V 68 M 72 28 V 68 t M 48 28 V 68 w 1.6
    baseball O 50 50 46 s M 16 22 C 36 36 36 64 16 78 M 84 22 C 64 36 64 64 84 78 s
    basket M 4 36 H 112 L 102 84 Q 100 92 91 92 H 25 Q 16 92 14 84 Z s M 30 36 L 46 4 M 86 36 L 70 4 M 36 54 L 40 76 M 58 54 V 76 M 80 54 L 76 76 s
    basketball O 50 50 46 s M 50 4 V 96 M 4 50 H 96 M 17 19 C 38 36 38 64 17 81 M 83 19 C 62 36 62 64 83 81 t
    bathtub M 14 42 V 14 C 14 0 40 0 42 12 M 30 16 H 54 M 4 44 H 125 V 48 C 125 62 112 68 98 68 H 31 C 17 68 4 62 4 48 Z M 24 68 L 20 74 M 104 68 L 108 74 s
    battery.0percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f
    battery.100percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 100 38 7 f
    battery.100percent.bolt @battery.100percent 0 0 145 66 M 72 12 L 52 36 H 64 L 58 54 L 80 30 H 68 Z h g 2
    battery.25percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 27 38 7 f
    battery.50percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 50 38 7 f
    battery.75percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 75 38 7 f
    batteryblock M 4 26 Q 4 14 16 14 H 99 Q 111 14 111 26 V 68 Q 111 80 99 80 H 16 Q 4 80 4 68 Z M 20 14 V 4 H 36 V 14 M 79 14 V 4 H 95 V 14 s M 20 46 H 42 M 73 46 H 95 M 84 35 V 57 s
    bed.double M 5 78 V 46 Q 5 36 15 36 H 125 Q 135 36 135 46 V 78 M 5 60 H 135 M 18 36 V 14 Q 18 4 28 4 H 112 Q 122 4 122 14 V 36 s M 32 35 V 28 Q 32 21 39 21 H 56 Q 63 21 63 28 V 35 M 77 35 V 28 Q 77 21 84 21 H 101 Q 108 21 108 28 V 35 s
    bell M 12 77 Q 4.5 77 4.5 70 C 4.5 64 17 58 17 40 C 17 18 29 8 46 8 C 63 8 75 18 75 40 C 75 58 87.5 64 87.5 70 Q 87.5 77 80 77 Z s M 32 86 Q 34 102 46 102 Q 58 102 60 86 Z f $ 28 24 36 38
    bicycle O 32 66 28 s O 126 66 28 s M 32 66 L 58 24 H 108 L 76 66 Z L 50 8 M 38 6 H 62 M 76 66 H 32 M 126 66 L 100 5 H 116 s
    binoculars M 10 50 L 22 16 Q 25 4 36 4 Q 48 4 48 16 V 24 H 77 V 16 Q 77 4 89 4 Q 100 4 103 16 L 115 50 M 48 24 V 62 M 77 24 V 62 M 48 42 H 77 s O 26 66 22 s O 99 66 22 s
    bird M 4 36 L 26 28 C 30 8 60 0 74 18 C 82 28 84 40 92 52 L 110 84 H 90 L 74 76 C 60 96 30 90 24 66 C 20 54 24 48 24 40 Z s M 50 92 V 122 M 66 90 V 122 M 40 124 H 78 M 44 46 C 44 64 56 72 72 74 s O 44 24 4 f
    birthday.cake M 8 100 V 62 Q 8 50 20 50 H 92 Q 104 50 104 62 V 100 M 4 102 H 108 M 8 74 C 20 86 28 86 40 74 C 50 86 62 86 72 74 C 84 86 92 86 104 74 M 32 50 V 28 M 56 50 V 28 M 80 50 V 28 s O 32 12 5 f O 56 12 5 f O 80 12 5 f
    bitcoinsign T₿ 0 0 70 f
    bold M 0 0 H 32 C 56 0 58 28 40 34 C 64 39 62 71 33 71 H 0 Z f M 15 13 H 30 C 41 13 41 29 30 29 H 15 Z x M 15 42 H 32 C 46 42 46 58 32 58 H 15 Z x
    bolt M 46 5 L 5 62 L 33 62 L 24 105 L 65 46 L 37 46 Z s
    bolt.batteryblock M 4 26 Q 4 14 16 14 H 99 Q 111 14 111 26 V 68 Q 111 80 99 80 H 16 Q 4 80 4 68 Z M 20 14 V 4 H 36 V 14 M 79 14 V 4 H 95 V 14 s M 62 24 L 42 50 H 55 L 50 70 L 72 44 H 59 Z g 3
    bolt.horizontal M 130 34 L 50 5 L 50 31 L 5 31 L 85 55 L 85 34 Z s
    book M 54.5 18 C 44 6 20 2 4.5 10 V 78 C 20 70 44 74 54.5 86 C 65 74 89 70 104.5 78 V 10 C 89 2 65 6 54.5 18 V 86 s
    book.closed M 16 101 C 8 101 4 95 4 88 V 19 C 4 10 10 4 19 4 H 70 Q 78 4 78 12 V 78 H 17 C 0 78 0 101 17 101 H 78 M 72 79 V 100 s $ 22 16 42 46
    book.closed.fill M 16 101 C 8 101 4 95 4 88 V 19 C 4 10 10 4 19 4 H 70 Q 78 4 78 12 V 78 H 17 C 0 78 0 101 17 101 Z g 8 M 78 101 H 16 M 74 78 V 101 s M 20 89.5 H 66 y
    book.fill M 50 20 C 40 8 20 4 4.5 12 V 78 C 20 70 40 74 50 84 Z g 8 M 59 20 C 69 8 89 4 104.5 12 V 78 C 89 70 69 74 59 84 Z g 8
    book.pages M 12 4 H 76 Q 84 4 84 12 V 98 Q 84 106 76 106 H 12 Q 4 106 4 98 V 12 Q 4 4 12 4 Z s M 22 26 H 66 M 22 42 H 66 M 22 58 H 66 M 22 74 H 48 t
    bookmark M 4 16 Q 4 4 16 4 H 50 Q 62 4 62 16 V 101 L 33 76 L 4 101 Z s
    books.vertical R 4 17 18 84 4 t R 33 34 20 67 4 t R 65 4 19 97 4 t M 92 22 L 108 20 L 119 98 L 103 101 Z t M 35 49 H 51 M 35 86 H 51 t
    books.vertical.fill R 0 13 25 92 6 f R 29 30 28 75 6 f R 61 0 27 105 6 f M 92 22 L 109 19 L 121 100 L 104 103 Z g 6 M 37 44 H 49 M 37 91 H 49 y
    box.truck =truck.box
    brain M 64 16 C 56 2 36 2 32 18 C 18 18 10 32 16 44 C 2 54 4 76 20 82 C 24 98 48 102 60 90 L 64 88 C 78 104 104 100 108 82 C 124 76 126 54 112 44 C 118 32 110 18 96 18 C 92 2 72 2 64 16 Z s M 64 18 V 88 M 34 20 C 36 30 46 30 48 38 M 20 48 C 32 46 36 56 32 64 M 48 86 C 50 74 44 70 38 70 M 94 20 C 92 30 82 30 80 38 M 108 48 C 96 46 92 56 96 64 M 80 86 C 78 74 84 70 90 70 t
    brazilianrealsign TR$ 0 0 70 f
    briefcase R 4 18 105 72 13 s M 36 18 V 14 Q 36 4 46 4 H 67 Q 77 4 77 14 V 18 s M 4 50 C 36 62 77 62 109 50 M 56.5 52 V 64 s
    bubble M 4 47 C 4 20 24 4 54 4 C 84 4 104 20 104 47 C 104 74 84 90 54 90 C 48 90 43 89.5 38 88 C 32 93 24 97 17 97 C 13 97 12 94 14 91 C 17 86 18 82 18 78 C 9 71 4 60 4 47 Z s $ 24 24 60 46
    bubble.and.pencil M 64 24 C 60 23 56 23 53 23 C 23 23 4 39 4 66 C 4 79 9 90 18 97 C 18 101 17 105 14 110 C 12 113 13 116 17 116 C 24 116 32 112 38 107 C 43 108.5 48 109 54 109 C 84 109 103 92 103 66 C 103 62 102.6 58 102 55 s @pencil 52 0 71 72
    bubble.left M 4 47 C 4 20 24 4 54 4 C 84 4 104 20 104 47 C 104 74 84 90 54 90 C 48 90 43 89.5 38 88 C 32 93 24 97 17 97 C 13 97 12 94 14 91 C 17 86 18 82 18 78 C 9 71 4 60 4 47 Z s $ 24 24 60 46
    bubble.left.and.bubble.right M 30 70 C 14 64 4 54 4 38 C 4 17 20 4 46 4 C 72 4 88 17 88 36 s M 24 68 C 24 76 21 80 17 84 C 15 87 17 89 20 89 C 28 89 36 86 42 82 s M 136 72 C 136 53 121 42 98 42 C 74 42 60 53 60 72 C 60 91 74 102 98 102 C 102 102 106 101.6 110 101 C 115 105 120 108 127 108 C 131 108 131 105 129 102 C 127 99 126 96 126 93 C 133 88 136 81 136 72 Z s
    bubble.left.and.bubble.right.fill M 4 38 C 4 17 20 4 46 4 C 70 4 85 15 88 32 C 64 34 50 48 50 70 C 50 72 50 74 50.5 76 C 49 76 47 76 46 76 C 40 82 30 88 20 88 C 17 88 15 86 17 83 C 21 79 23 74 23 69 C 10 63 4 53 4 38 Z g 8 #2 M 136 72 C 136 53 121 42 98 42 C 74 42 60 53 60 72 C 60 91 74 102 98 102 C 102 102 106 101.6 110 101 C 115 105 120 108 127 108 C 131 108 131 105 129 102 C 127 99 126 96 126 93 C 133 88 136 81 136 72 Z g 8
    bubble.left.and.exclamationmark.bubble.right @bubble.left.and.bubble.right 0 0 140 112 M 98 55 V 75 t O 98 87 4.5 f
    bubble.left.and.text.bubble.right @bubble.left.and.bubble.right 0 0 140 112 M 76 64 H 120 M 76 76 H 106 t
    bubble.middle.bottom M 54 97 C 51 97 47 93 42 88 C 18 85 4 70 4 47 C 4 20 24 4 54 4 C 84 4 104 20 104 47 C 104 70 90 85 66 88 C 61 93 57 97 54 97 Z s
    bubble.middle.top =bubble.middle.bottom >>
    bubble.right =bubble.left |
    building M 4 111 V 18 Q 4 4 18 4 H 52 Q 66 4 66 18 V 111 Z s M 24 22 H 26 M 44 22 H 46 M 24 40 H 26 M 44 40 H 46 M 24 58 H 26 M 44 58 H 46 w 1.4 M 25 110 V 82 H 45 V 110 s
    building.2 M 62 110 H 14 Q 4 110 4 100 V 14 Q 4 4 14 4 H 52 Q 62 4 62 14 Z s M 64 42 H 82 Q 91 42 91 52 V 100 Q 91 110 81 110 H 64 s M 22 24 H 24 M 42 24 H 44 M 22 42 H 24 M 42 42 H 44 M 22 60 H 24 M 42 60 H 44 w 1.4 M 76 62 H 77 M 76 80 H 77 w 1.4 M 24 109 V 84 H 42 V 109 s
    building.2.fill M 58 110 H 46 V 86 H 20 V 110 H 14 Q 4 110 4 100 V 14 Q 4 4 14 4 H 48 Q 58 4 58 14 Z g 8 M 70 44 H 82 Q 91 44 91 54 V 100 Q 91 110 81 110 H 70 Z g 8 M 20 24 H 24 M 38 24 H 42 M 20 42 H 24 M 38 42 H 42 M 20 60 H 24 M 38 60 H 42 k 1.2 M 79 62 H 81 M 79 80 H 81 k 1.2
    building.columns M 4 32 L 51 6 Q 54.5 4 58 6 L 105 32 V 38 H 4 Z s M 18 40 V 82 M 42 40 V 82 M 67 40 V 82 M 91 40 V 82 M 11 86 H 98 M 4 100 H 105 s O 54.5 24 4 f
    building.columns.fill M 4 30 L 51 6 Q 54.5 4 58 6 L 105 30 V 38 H 4 Z g 8 M 20 46 V 78 M 43 46 V 78 M 66 46 V 78 M 89 46 V 78 w 1.5 M 11 86 H 98 M 4 100 H 105 s O 54.5 24 5 i
    bus M 4.5 24 C 4.5 8 24 4.5 54.5 4.5 C 85 4.5 104.5 8 104.5 24 V 90 Q 104.5 96 98 96 H 11 Q 4.5 96 4.5 90 Z s M 5 62 H 104 M 24 16 H 85 M 16 98 V 104 Q 16 110 22 110 H 26 Q 32 110 32 104 V 98 M 77 98 V 104 Q 77 110 83 110 H 87 Q 93 110 93 104 V 98 s O 25 79 6 f O 84 79 6 f
    bus.doubledecker @bus 0 0 109 114 M 5 36 H 104 t
    bus.fill M 2 24 C 2 6 22 2 53.5 2 C 85 2 105 6 105 24 V 96 Q 105 101 99 101 H 92 V 106 Q 92 113 85 113 H 82 Q 75 113 75 106 V 101 H 32 V 106 Q 32 113 25 113 H 22 Q 15 113 15 106 V 101 H 8 Q 2 101 2 96 Z f R 12 24 83 40 7 i M 36 13 H 71 j O 24 81 7 i O 83 81 7 i
    cabinet R 4 4 71 104 12 s M 5 56 H 75 M 32 28 H 47 M 32 80 H 47 s
    cable.connector R 8 4 16 26 4 t M 4 30 H 28 V 80 H 4 Z M 16 82 V 107 s
    cable.connector.horizontal =cable.connector >
    calendar R 4.5 4.5 88 82 14 s M 5 27 H 92 s R 20 40 9 9 2 f R 36 40 9 9 2 f R 52 40 9 9 2 f R 68 40 9 9 2 f R 20 54 9 9 2 f R 36 54 9 9 2 f R 52 54 9 9 2 f R 68 54 9 9 2 f R 20 68 9 9 2 f R 36 68 9 9 2 f R 52 68 9 9 2 f $ 24 36 50 42
    camera M 17 17 H 34 L 41 8 Q 44 4.5 49 4.5 H 71 Q 76 4.5 79 8 L 86 17 H 103 Q 115.5 17 115.5 29.5 V 77 Q 115.5 89.5 103 89.5 H 17 Q 4.5 89.5 4.5 77 V 29.5 Q 4.5 17 17 17 Z s O 60 53 21 s O 98 34 5 f
    camera.aperture O 50 50 46 s M 96 50 55.2 69.3 M 73 89.8 35.9 64.1 M 27 89.8 30.7 44.8 M 4 50 44.8 30.7 M 27 10.2 64.1 35.9 M 73 10.2 69.3 55.2 s
    camera.filters O 50 32 28 s O 32 62 28 s O 68 62 28 s
    camera.macro M 56 38 C 40 20 52 4 56 4 C 60 4 72 20 56 38 M 56 38 C 34 44 20 30 24 18 C 40 16 52 24 56 38 M 56 38 C 78 44 92 30 88 18 C 72 16 60 24 56 38 s M 56 38 V 100 M 56 100 C 56 72 32 64 4 66 C 8 90 30 102 56 100 C 82 102 104 90 108 66 C 80 64 56 72 56 100 s
    capslock M 51.5 4 L 96 46 Q 100 51 93 51 H 74 V 66 Q 74 74 66 74 H 37 Q 29 74 29 66 V 51 H 10 Q 3 51 7 46 Z s R 29 86 45 13 3 s
    capsule M 47 4 H 79 C 102.7 4 122 23.3 122 47 C 122 70.7 102.7 90 79 90 H 47 C 23.3 90 4 70.7 4 47 C 4 23.3 23.3 4 47 4 Z s
    capsule.portrait =capsule >
    captions.bubble @bubble 0 0 108 101 M 26 42 H 46 M 58 42 H 82 M 26 58 H 58 M 70 58 H 82 t
    car M 16 40 L 26 14 Q 29 4.5 40 4.5 H 76 Q 87 4.5 90 14 L 100 40 M 16 40 C 8 42 4.5 48 4.5 56 V 74 Q 4.5 78 8 78 H 108 Q 111.5 78 111.5 74 V 56 C 111.5 48 108 42 100 40 Z s M 12 80 V 84 Q 12 87 15 87 H 20 Q 23 87 23 84 V 80 M 93 80 V 84 Q 93 87 96 87 H 101 Q 104 87 104 84 V 80 s O 26 58 6 f O 90 58 6 f M 42 62 H 74 t
    car.fill M 14 36 L 24 12 Q 27 2 38 2 H 78 Q 89 2 92 12 L 102 36 C 110 39 114 46 114 54 V 84 Q 114 91 107 91 H 102 Q 95 91 95 84 V 80 H 21 V 84 Q 21 91 14 91 H 9 Q 2 91 2 84 V 54 C 2 46 6 39 14 36 Z f M 24 33 L 31 16 Q 33 11 38 11 H 78 Q 83 11 85 16 L 92 33 Z i O 24 57 7 i O 92 57 7 i M 42 60 H 74 j
    car.side M 4.5 48 C 4.5 38 14 33 32 31 L 58 11 Q 68 4.5 80 4.5 H 108 Q 120 4.5 128 11 L 146 31 C 164 33 170 38 170 49 V 58 Q 170 63 164 63 H 154 M 114 63 H 64 M 26 63 H 10 Q 4.5 63 4.5 58 Z M 88 5 V 30 M 36 32 H 146 s O 45 62 13 s O 133 62 13 s
    carrot M 30 42 C 44 30 60 44 52 60 C 44 76 24 92 6 98 C 10 78 20 54 30 42 Z s M 52 36 C 52 18 66 8 78 4 C 76 12 78 18 72 28 C 82 22 90 24 98 24 C 92 40 78 48 62 46 s
    cart M 4.5 5 H 17 Q 22 5 23 10 L 34 62 Q 36 70 44 70 H 96 s M 25 18 H 103 Q 109.5 18 108 25 L 101 49 Q 99.5 54.5 94 55 L 33 58 s O 45 88 8 f O 89 88 8 f
    cart.fill M 4.5 5 H 17 Q 22 5 23 10 L 34 62 Q 36 70 44 70 H 96 s M 25 18 H 103 Q 109.5 18 108 25 L 101 49 Q 99.5 54.5 94 55 L 33 58 Z g 8 O 45 88 8 f O 89 88 8 f
    case R 4 18 105 72 13 s M 36 18 V 14 Q 36 4 46 4 H 67 Q 77 4 77 14 V 18 s
    cat M 20 60 C 14 40 16 18 20 6 C 32 10 42 18 46 24 C 60 20 74 20 88 24 C 92 18 102 10 114 6 C 118 18 120 40 114 60 C 116 92 92 109 67 109 C 42 109 18 92 20 60 Z s O 46 60 5.5 f O 88 60 5.5 f M 60 76 H 74 L 67 84 Z g 3 M 20 74 L 4 70 M 22 86 L 6 90 M 114 74 L 130 70 M 112 86 L 128 90 t
    cedisign T₵ 0 0 70 f
    centsign T¢ 0 0 70 f
    chair M 16 50 V 12 Q 16 4 24 4 H 56 Q 64 4 64 12 V 50 M 8 50 H 72 V 68 H 8 Z M 12 68 V 104 M 68 68 V 104 s
    chair.lounge M 10 10 L 30 60 H 110 M 30 60 L 18 92 M 100 60 L 110 92 s
    character M 4 69 L 29.5 4 L 55 69 M 13 46 H 46 s
    character.book.closed @book.closed 0 0 82 105 @character 26 20 32 38
    character.cursor.ibeam M 4.5 84 L 29.7 18.5 L 55 84 M 13 62 H 46.5 s M 65 4 H 94 M 79.5 4 V 98 M 65 98 H 94 t
    character.textbox M 30 86 H 16 Q 4 86 4 74 V 16 Q 4 4 16 4 H 30 M 90 86 H 104 Q 116 86 116 74 V 16 Q 116 4 104 4 H 90 s M 36 66 L 60 20 L 84 66 M 45 50 H 75 s
    characters.lowercase Tabc 0 0 70 f
    characters.uppercase TABC 0 0 70 f
    chart.bar R 4 52 24 36 4 s R 50 30 24 58 4 s R 96 4 24 84 4 s
    chart.bar.fill R 0 50 33 41 5 f R 45 27 33 64 5 f R 90 0 33 91 5 f
    chart.bar.xaxis M 4 86 H 105 s R 14 46 17 28 3 f R 46 26 17 48 3 f R 78 4 17 70 3 f
    chart.bar.xaxis.ascending =chart.bar.xaxis
    chart.bar.yaxis M 5 4 V 91 s R 14 8 32 17 3 f R 14 39 56 17 3 f R 14 70 82 17 3 f
    chart.dots.scatter M 4 4 V 72 Q 4 86 18 86 H 101 s O 30 58 6 f O 50 40 6 f O 72 52 6 f O 88 20 6 f O 34 24 6 f
    chart.line.downtrend.xyaxis M 4 4 V 72 Q 4 86 18 86 H 101 s M 20 18 L 42 40 L 58 26 L 92 62 M 70 64 H 94 V 40 s
    chart.line.flattrend.xyaxis M 4 4 V 72 Q 4 86 18 86 H 101 s M 20 44 H 90 M 76 28 L 92 44 L 76 60 s
    chart.line.uptrend.xyaxis M 4 4 V 72 Q 4 86 18 86 H 101 s M 20 64 L 42 42 L 58 56 L 92 20 M 70 18 H 94 V 42 s
    chart.pie A 48 52 44 0 270 M 48 8 V 52 H 92 s M 60 4 C 80 4 96 20 96 40 H 60 Z s
    chart.pie.fill M 46 54 V 8 A 46 54 46 -90 -360 L 46 54 Z f M 55 0 V 44 H 99 C 99 20 79 0 55 0 Z f
    chart.xyaxis.line M 4 4 V 72 Q 4 86 18 86 H 101 s M 20 62 L 44 38 L 60 52 L 92 18 s
    checklist M 4 22 L 13 32 L 30 9 M 4 80 L 13 90 L 30 67 s M 50 20 H 105 M 50 78 H 105 s
    checklist.checked O 16 18 16 f O 16 81 16 f M 9 18 L 14 23 L 23 12 y M 9 81 L 14 86 L 23 75 y M 48 18 H 105 M 48 81 H 105 s
    checklist.unchecked O 16 18 12.5 s O 16 81 12.5 s M 48 18 H 105 M 48 81 H 105 s
    checkmark M 4 50 L 29 80 L 80 4 s
    checkmark.seal M 41.8 12.4 C 47.3 1 64.7 1 70.2 12.4 C 81.3 6.4 95.4 16.6 93.1 29.1 C 105.6 30.7 111 47.3 101.8 56 C 111 64.7 105.6 81.3 93.1 82.9 C 95.4 95.4 81.3 105.6 70.2 99.6 C 64.7 111 47.3 111 41.8 99.6 C 30.7 105.6 16.6 95.4 18.9 82.9 C 6.4 81.3 1 64.7 10.2 56 C 1 47.3 6.4 30.7 18.9 29.1 C 16.6 16.6 30.7 6.4 41.8 12.4 Z s M 37 57 L 50 73 L 76 37 s
    checkmark.shield @shield 0 0 81 99 M 25 50 L 36 63 L 57 33 s
    chevron.backward =chevron.left
    chevron.compact.down M 4 4 L 43.5 21 L 83 4 s
    chevron.compact.left M 21 4 L 4 43.5 L 21 83 s
    chevron.compact.right M 4 4 L 21 43.5 L 4 83 s
    chevron.compact.up M 4 21 L 43.5 4 L 83 21 s
    chevron.down M 4 4 L 42.5 45 L 81 4 s
    chevron.down.2 M 4 4 L 42.5 42 L 81 4 M 4 46 L 42.5 84 L 81 46 s
    chevron.forward =chevron.right
    chevron.left M 44 4 L 4 43 L 44 82 s
    chevron.left.2 M 44 4 L 4 43 L 44 82 M 88 4 L 48 43 L 88 82 s
    chevron.left.chevron.right M 40 4 L 4 42.5 L 40 81 M 77 4 L 113 42.5 L 77 81 s
    chevron.left.forwardslash.chevron.right M 36 15 L 4 47 L 36 79 M 101 15 L 133 47 L 101 79 M 80 4 L 57 90 s
    chevron.left.to.line =chevron.right.to.line |
    chevron.right M 4 4 L 44 43 L 4 82 s
    chevron.right.2 M 4 4 L 44 43 L 4 82 M 48 4 L 88 43 L 48 82 s
    chevron.right.to.line M 4 4 L 38 42.5 L 4 81 M 52 4 V 81 s
    chevron.up M 4 45 L 42.5 4 L 81 45 s
    chevron.up.2 M 4 42 L 42.5 4 L 81 42 M 4 84 L 42.5 46 L 81 84 s
    chevron.up.chevron.down M 4.5 33 L 32.5 5 L 60.5 33 M 4.5 62 L 32.5 90 L 60.5 62 s
    chevron.up.square @square 0 0 90 91 @chevron.up 24 32 42 24
    chineseyuanrenminbisign T¥ 0 0 70 f
    circle O 50 50 46 s
    circle.bottomhalf.filled O 50 50 46 s A 50 50 46 0 180 Z f
    circle.dashed A 50 50 46 -99.9 -80.1 A 50 50 46 -63.9 -44.1 A 50 50 46 -27.9 -8.1 A 50 50 46 8.1 27.9 A 50 50 46 44.1 63.9 A 50 50 46 80.1 99.9 A 50 50 46 116.1 135.9 A 50 50 46 152.1 171.9 A 50 50 46 188.1 207.9 A 50 50 46 224.1 243.9 s $ 25 25 50 50
    circle.dotted O 49.5 5.5 5.5 O 71.5 11.4 5.5 O 87.6 27.5 5.5 O 93.5 49.5 5.5 O 87.6 71.5 5.5 O 71.5 87.6 5.5 O 49.5 93.5 5.5 O 27.5 87.6 5.5 O 11.4 71.5 5.5 O 5.5 49.5 5.5 O 11.4 27.5 5.5 O 27.5 11.4 5.5 f $ 25 25 50 50
    circle.grid.2x2 O 22 22 18 s O 71 22 18 s O 22 72 18 s O 71 72 18 s
    circle.grid.3x3 O 12 12 9 s O 50 12 9 s O 88 12 9 s O 12 48.5 9 s O 50 48.5 9 s O 88 48.5 9 s O 12 85 9 s O 50 85 9 s O 88 85 9 s
    circle.grid.cross O 57 18 14 s O 18 58 14 s O 96 58 14 s O 57 99 14 s
    circle.grid.cross.down.filled @circle.grid.cross 0 0 114 117 O 57 99 14 f
    circle.grid.cross.left.filled @circle.grid.cross 0 0 114 117 O 18 58 14 f
    circle.grid.cross.right.filled @circle.grid.cross 0 0 114 117 O 96 58 14 f
    circle.grid.cross.up.filled @circle.grid.cross 0 0 114 117 O 57 18 14 f
    circle.lefthalf.filled O 50 50 46 s A 50 50 46 90 270 Z f
    circle.righthalf.filled O 50 50 46 s A 50 50 46 -90 90 Z f
    circle.tophalf.filled O 50 50 46 s A 50 50 46 180 360 Z f
    circlebadge O 37.5 37.5 33.5 s
    circlebadge.2 O 37.5 37.5 33.5 s O 64 37.5 33.5 h s
    clear R 4 4 82 82 14 s M 29 29 L 61 61 M 61 29 L 29 61 s
    clipboard M 24 14 H 18 Q 4 14 4 28 V 100 Q 4 114 18 114 H 64 Q 78 114 78 100 V 28 Q 78 14 64 14 H 58 s M 24 24 V 16 Q 24 11 30 11 C 31 2 51 2 52 11 Q 58 11 58 16 V 24 Z s $ 20 46 42 52
    clipboard.fill M 18 14 Q 4 14 4 28 V 100 Q 4 114 18 114 H 64 Q 78 114 78 100 V 28 Q 78 14 64 14 Z g 8 M 18 18 V 26 Q 18 32 24 32 H 58 Q 64 32 64 26 V 18 k 1 M 26 24 V 16 Q 26 11 31 11 C 32 2 50 2 51 11 Q 56 11 56 16 V 24 Z g 6
    clock O 50 50 46 s M 50 21 V 52 H 28 t
    clock.arrow.trianglehead.2.counterclockwise.rotate.90 A 56 50 45 -165 -20 s A 56 50 45 15 160 s M 56 25 V 52 H 74 t M 0 34 L 24 38 L 9 57 Z g 3 M 112 66 L 88 62 L 103 43 Z g 3
    clock.arrow.trianglehead.counterclockwise.rotate.90 A 56 50 45 -165 150 s M 56 23 V 52 H 76 t M 0 34 L 24 38 L 9 57 Z g 3
    clock.fill #2 O 50 50 50 f #1 M 50 20 V 52 H 28 k 0.9
    cloud M 29 73 C 14 73 4 64 4 52 C 4 41 12 33 23 32 C 26 15 38 4 54 4 C 69 4 81 13 85 27 C 100 26 113 36 113 50 C 113 64 103 73 88 73 Z s $ 32 34 52 32
    cloud.bolt M 30 73 C 14 73 4 64 4 52 C 4 41 12 33 23 32 C 26 15 38 4 54 4 C 69 4 81 13 85 27 C 100 26 109 36 109 50 C 109 64 99 73 86 73 s M 62 48 L 42 78 H 56 L 48 108 L 72 74 H 58 Z g 4
    cloud.bolt.rain M 30 73 C 14 73 4 64 4 52 C 4 41 12 33 23 32 C 26 15 38 4 54 4 C 69 4 81 13 85 27 C 100 26 109 36 109 50 C 109 64 99 73 86 73 s M 62 48 L 42 78 H 56 L 48 108 L 72 74 H 58 Z g 4 M 30 84 L 20 106 M 92 84 L 82 106 s
    cloud.drizzle @cloud 0 0 112.3 73.9 M 32 84 L 28 92 M 56 84 L 52 92 M 80 84 L 76 92 s M 44 100 L 40 108 M 68 100 L 64 108 M 92 100 L 88 108 s
    cloud.fog @cloud 0 0 112.3 73.9 M 22 88 H 92 M 34 106 H 80 s
    cloud.hail @cloud 0 0 112.3 73.9 M 41 82 L 35 94 M 65 82 L 59 94 M 89 82 L 83 94 s O 30 106 5 f O 54 106 5 f O 78 106 5 f
    cloud.heavyrain @cloud 0 0 112.3 73.9 M 33 84 L 19 112 M 53 84 L 39 112 M 73 84 L 59 112 M 93 84 L 79 112 s
    cloud.rain @cloud 0 0 112.3 73.9 M 40 84 L 28 108 M 64 84 L 52 108 M 88 84 L 76 108 s
    cloud.sleet @cloud 0 0 112.3 73.9 M 44 84 L 32 108 M 88 84 L 76 108 s O 58 90 5 f O 54 106 5 f
    cloud.snow @cloud 0 0 112.3 73.9 O 32 88 5 f O 56 88 5 f O 80 88 5 f O 44 106 5 f O 68 106 5 f
    cloud.sun M 49 96 C 30 96 18 87 18 73 C 18 60 28 52 41 51 C 44 34 58 23 74 23 C 89 23 101 32 105 48 C 123 47 138 58 138 72 C 138 87 125 96 108 96 Z s M 84 18 C 92 11 104 11 112 16 C 124 23 127 32 125 42 s M 94 2 V 3 M 118 5 L 117 6 M 136 18 L 135 19 M 140 40 H 139 s
    coat =tshirt
    coloncurrencysign T₡ 0 0 70 f
    comb M 4 20 L 20 4 L 108 92 L 92 108 Z M 12 30 L 4 62 M 26 44 L 12 82 M 40 58 L 28 94 M 54 72 L 44 102 M 68 86 L 60 108 s
    command M 30 30 V 17 C 30 9 25 4 17 4 C 9 4 4 9 4 17 C 4 25 9 30 17 30 H 75 C 83 30 88 25 88 17 C 88 9 83 4 75 4 C 67 4 62 9 62 17 V 75 C 62 83 67 88 75 88 C 83 88 88 83 88 75 C 88 67 83 62 75 62 H 17 C 9 62 4 67 4 75 C 4 83 9 88 17 88 C 25 88 30 83 30 75 Z s
    compass.drawing O 50 12 8 s M 46 20 L 18 96 M 54 20 L 82 96 M 24 62 C 40 72 62 72 78 60 s
    control M 4 44 L 42.5 4 L 81 44 s
    cooktop R 4 4 108 88 13 s O 36 34 13 s O 80 34 13 s O 36 66 8 s O 80 66 8 s
    cpu R 16 16 66 66 12 s R 32 32 34 34 6 s M 34 4 V 15 M 49 4 V 15 M 64 4 V 15 M 34 83 V 94 M 49 83 V 94 M 64 83 V 94 M 4 34 H 15 M 4 49 H 15 M 4 64 H 15 M 83 34 H 94 M 83 49 H 94 M 83 64 H 94 s
    creditcard R 4 4 107 75 14 s M 4 23 H 111 w 1.6 M 18 60 H 38 s
    creditcard.fill R 4 4 107 75 14 g 8 M 0 26 H 115 k 1.5 R 15 52 24 13 4 i
    crop M 24 4 V 70 Q 24 84 38 84 H 103 M 4 24 H 70 Q 84 24 84 38 V 103 s
    crop.rotate M 20 30 V 84 Q 20 98 34 98 H 92 M 4 44 H 62 Q 76 44 76 58 V 115 M 46 18 C 64 4 84 16 88 34 s M 50 2 L 40 24 L 64 24 Z g 3
    cross M 38 4 H 67 Q 71 4 71 8 V 34 H 97 Q 101 34 101 38 V 67 Q 101 71 97 71 H 71 V 97 Q 71 101 67 101 H 38 Q 34 101 34 97 V 71 H 8 Q 4 71 4 67 V 38 Q 4 34 8 34 H 34 V 8 Q 34 4 38 4 Z s
    cross.case R 4 18 105 72 13 s M 36 18 V 14 Q 36 4 46 4 H 67 Q 77 4 77 14 V 18 s M 56.5 36 V 72 M 38.5 54 H 74.5 w 1.3
    cross.vial R 8 24 51 89 12 s M 4 4 H 63 V 22 H 4 Z s M 33.5 50 V 88 M 15 69 H 52 w 1.4
    crown M 20 78 L 5 26 L 36 46 L 62.5 8 L 89 46 L 120 26 L 105 78 Z s M 20 91 H 105 s O 62.5 8 3 f
    cruzeirosign T₢ 0 0 70 f
    cube M 49 4 L 94 30 V 80 L 49 106 L 4 80 V 30 Z s M 5 31 L 49 56 L 93 31 M 49 56 V 105 s
    cube.fill M 49 3 L 92 27 L 49 51 L 6 27 Z g 5 M 3 35 L 45 58 V 106 L 3 82 Z g 5 M 95 35 L 53 58 V 106 L 95 82 Z g 5
    cup.and.saucer M 12 4 H 92 V 40 C 92 66 76 76 52 76 C 28 76 12 66 12 40 Z s M 92 16 H 104 C 128 16 128 54 90 52 M 4 92 H 104 s
    curlybraces M 30 4 C 16 4 16 12 16 24 V 34 C 16 44 12 50 4 50.5 C 12 51 16 57 16 67 V 77 C 16 89 16 97 30 97 M 61 4 C 75 4 75 12 75 24 V 34 C 75 44 79 50 87 50.5 C 79 51 75 57 75 67 V 77 C 75 89 75 97 61 97 s
    curtains.closed M 4 4 H 119 M 12 6 V 98 H 58 V 6 M 65 6 V 98 H 111 V 6 M 28 8 V 98 M 43 8 V 98 M 80 8 V 98 M 95 8 V 98 t
    curtains.open M 4 4 H 119 M 12 6 V 98 H 30 C 30 66 48 60 56 6 M 67 6 C 75 60 93 66 93 98 H 111 V 6 M 30 8 C 30 40 22 60 20 96 M 93 8 C 93 40 101 60 103 96 t
    danishkronesign Tkr. 0 0 70 f
    decrease.indent M 4 4 H 109 M 50 29.5 H 109 M 50 55 H 109 M 4 80.5 H 109 s M 30 25 L 8 42 L 30 59 Z g 4
    dehumidifier R 4 4 77 111 14 s M 20 20 H 65 M 20 34 H 65 M 20 48 H 65 t M 42.5 62 C 42.5 62 30 76 30 86 C 30 94 36 98 42.5 98 C 49 98 55 94 55 86 C 55 76 42.5 62 42.5 62 Z s
    delete.left M 38 4 H 90 Q 102 4 102 16 V 74 Q 102 86 90 86 H 38 Q 32 86 28 82 L 7 52 Q 2 45 7 38 L 28 8 Q 32 4 38 4 Z s M 51 30 L 82 60 M 82 30 L 51 60 s
    delete.right =delete.left |
    desktopcomputer R 4 4 108 74 13 s M 4 62 H 112 M 40 94 H 76 M 58 80 V 92 s
    dial.high O 58 54 34 s M 67 43.3 78.6 29.5 s O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.high.fill O 58 54 38 f M 67 43.3 77.3 31 k 1 O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.low O 58 54 34 s M 49 43.3 37.4 29.5 s O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.low.fill O 58 54 38 f M 49 43.3 38.7 31 k 1 O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.medium O 58 54 34 s M 58 40 58 22 s O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.medium.fill O 58 54 38 f M 58 40 58 24 k 1 O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    diamond M 47.7 9.8 Q 55.5 2 63.3 9.8 L 101.2 47.7 Q 109 55.5 101.2 63.3 L 63.3 101.2 Q 55.5 109 47.7 101.2 L 9.8 63.3 Q 2 55.5 9.8 47.7 Z s
    dice R 4 32 62 62 12 s O 20 48 5 f O 50 78 5 f O 35 63 5 f M 44 22 L 50 14 Q 58 4 68 11 L 92 30 Q 102 38 94 48 L 78 70 s
    dice.fill R 0 32 68 70 14 f O 18 50 6 x O 50 84 6 x O 34 67 6 x M 38 24 L 48 11 Q 58 0 70 8 L 95 28 Q 106 38 97 50 L 76 74 V 44 Q 76 24 56 24 Z f
    die.face.1 R 4 4 82 82 16 s O 45 45 7.5 f
    die.face.2 R 4 4 82 82 16 s O 27 27 7.5 f O 63 63 7.5 f
    die.face.3 R 4 4 82 82 16 s O 25 25 7.5 f O 45 45 7.5 f O 65 65 7.5 f
    die.face.4 R 4 4 82 82 16 s O 27 27 7.5 f O 63 27 7.5 f O 27 63 7.5 f O 63 63 7.5 f
    die.face.5 R 4 4 82 82 16 s O 25 25 7.5 f O 65 25 7.5 f O 45 45 7.5 f O 25 65 7.5 f O 65 65 7.5 f
    die.face.6 R 4 4 82 82 16 s O 27 24 7.5 f O 63 24 7.5 f O 27 45 7.5 f O 63 45 7.5 f O 27 66 7.5 f O 63 66 7.5 f
    dishwasher R 4 4 85 99 13 s M 5 26 H 88 s O 20 15 3.6 f O 32 15 3.6 f A 46.5 60 18 20 160 s M 46.5 78 V 90 M 34 90 H 59 s M 34 38 V 46 M 46.5 36 V 46 M 59 38 V 46 t
    display R 4 4 108 74 13 s M 40 94 H 76 M 58 80 V 92 s $ 26 16 64 50
    divide M 4 36 H 77 s O 40 8 7.5 f O 40 65 7.5 f
    dock.rectangle R 4 4 107 82 14 s R 24 62 67 13 4 t
    document M 4.5 17 Q 4.5 4.5 17 4.5 H 44 L 77.5 38 V 88 Q 77.5 100.5 65 100.5 H 17 Q 4.5 100.5 4.5 88 Z s M 44 5 V 28 Q 44 38 54 38 H 77 s $ 18 46 46 42
    document.fill M 4.5 17 Q 4.5 4.5 17 4.5 H 40 V 30 Q 40 42 52 42 H 77.5 V 88 Q 77.5 100.5 65 100.5 H 17 Q 4.5 100.5 4.5 88 Z g 8 M 53 5 L 77 29 H 57 Q 53 29 53 25 Z g 4
    document.on.clipboard R 34 9 66 80 11 f R 52 0 30 18 7 f M 8 28 H 40 L 70 58 V 124 H 0 V 28 Z x M 13 38 H 36 L 60 62 V 110 Q 60 119.5 50.5 119.5 H 14 Q 4.5 119.5 4.5 110 V 47 Q 4.5 38 14 38 Z s M 36 38 V 56 Q 36 62 42 62 H 60 t
    document.on.document M 13 38 H 36 L 60 62 V 110 Q 60 119.5 50.5 119.5 H 14 Q 4.5 119.5 4.5 110 V 47 Q 4.5 38 14 38 Z s M 36 38 V 56 Q 36 62 42 62 H 60 t M 38 28 V 14 Q 38 4.5 47.5 4.5 H 70 L 95.5 30 V 77 Q 95.5 86.5 86 86.5 H 70 s M 70 5 V 24 Q 70 30 76 30 H 95 t
    document.on.document.fill M 38 30 V 14 Q 38 4.5 47.5 4.5 H 66 V 25 Q 66 34 75 34 H 95.5 V 77 Q 95.5 86.5 86 86.5 H 70 V 62 L 42 32 Z g 8 M 76 8 L 92 24 H 79 Q 76 24 76 21 Z g 4 M 13 42 H 31 V 58 Q 31 67 40 67 H 56 V 110 Q 56 119.5 46.5 119.5 H 14 Q 4.5 119.5 4.5 110 V 51 Q 4.5 42 14 42 Z g 8 M 42 46 L 53 57 H 45 Q 42 57 42 54 Z g 4
    dog M 40 22 C 52 10 84 10 96 22 C 112 14 126 24 130 44 C 130 58 124 66 116 64 C 116 92 94 109 68 109 C 42 109 20 92 20 64 C 12 66 6 58 6 44 C 10 24 24 14 40 22 Z s M 40 22 C 30 34 28 50 20 64 M 96 22 C 106 34 108 50 116 64 s O 50 54 5.5 f O 86 54 5.5 f E 68 74 9 6.5 f M 68 80 V 90 M 56 90 C 60 96 64 96 68 90 C 72 96 76 96 80 90 t
    dollarsign M 57 30 C 54 18 44 14 31 14 C 16 14 6 22 6 33 C 6 46 18 50 31 53 C 46 56 58 62 58 76 C 58 90 46 97 31 97 C 16 97 6 90 4 78 M 31 4 V 106 s
    dongsign T₫ 0 0 70 f
    door.french.closed M 8 100 V 14 Q 8 4 18 4 H 96 Q 106 4 106 14 V 100 M 4 102 H 110 M 57 4 V 100 s O 47 54 4 f O 67 54 4 f
    door.garage.closed M 4 100 V 36 L 59.5 4 L 115 36 V 100 M 22 100 V 44 H 97 V 100 M 22 58 H 97 M 22 72 H 97 M 22 86 H 97 s
    door.garage.open M 4 100 V 36 L 59.5 4 L 115 36 V 100 M 22 100 V 44 H 97 V 100 M 22 56 H 97 s
    door.left.hand.closed M 12 104 V 14 Q 12 4 22 4 H 66 Q 76 4 76 14 V 104 M 4 106 H 84 s O 28 56 5 f
    door.left.hand.open M 12 104 V 14 Q 12 4 22 4 H 66 Q 76 4 76 14 V 104 M 4 106 H 84 s M 20 12 L 52 24 V 112 L 20 104 Z g 3 O 44 66 4 i
    door.right.hand.closed =door.left.hand.closed |
    door.right.hand.open =door.left.hand.open |
    dot.radiowaves.left.and.right O 63 44 9 f %1/2 A 63 44 28 128 232 s A 63 44 28 -52 52 s %2/2 A 63 44 56 134 226 s A 63 44 56 -46 46 s
    dot.radiowaves.right O 10 47 9 f %1/3 A 10 47 28 -52 52 s %2/3 A 10 47 47 -52 52 s %3/3 A 10 47 66 -42 42 s
    dpad M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s O 53.5 53.5 6 f
    dpad.down.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 45 96 H 62 V 73 L 53.5 65 L 45 73 Z g 3
    dpad.left.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 11 45 V 62 H 34 L 42 53.5 L 34 45 Z g 3
    dpad.right.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 96 45 V 62 H 73 L 65 53.5 L 73 45 Z g 3
    dpad.up.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 45 11 H 62 V 34 L 53.5 42 L 45 34 Z g 3
    drop M 34 5 C 34 5 4 42 4 64 C 4 84 17 96 34 96 C 51 96 64 84 64 64 C 64 42 34 5 34 5 Z s M 16 64 C 16 76 22 84 32 85 t
    dryer R 4 4 88 94 13 s M 5 26 H 91 s O 48 60 23 s O 20 15 3.6 f O 32 15 3.6 f M 42 50 C 36 58 48 62 42 72 M 54 50 C 48 58 60 62 54 72 t
    ear M 20 92 C 6 76 4 58 4 40 C 4 18 18 4 38 4 C 58 4 71 18 71 38 C 71 58 56 62 52 78 C 48 94 42 101 32 101 C 20 101 16 92 20 84 M 22 42 C 22 28 28 20 38 20 C 48 20 54 28 54 38 C 54 50 36 46 36 62 s
    eject M 12 60 Q 2 60 8 50 L 42 8 Q 47 2 52 8 L 86 50 Q 92 60 82 60 Z s M 5 86 H 89 s
    ellipsis O 9.5 9.5 9.5 f O 46 9.5 9.5 f O 82.5 9.5 9.5 f
    ellipsis.curlybraces M 30 4 C 16 4 16 12 16 24 V 34 C 16 44 12 50 4 50.5 C 12 51 16 57 16 67 V 77 C 16 89 16 97 30 97 M 93 4 C 107 4 107 12 107 24 V 34 C 107 44 111 50 119 50.5 C 111 51 107 57 107 67 V 77 C 107 89 107 97 93 97 s O 42 50.5 6 f O 61.5 50.5 6 f O 81 50.5 6 f
    entry.lever.keypad R 4 4 44 94 11 s O 26 74 8 s M 28 74 H 70 s O 18 20 3 f O 26 20 3 f O 34 20 3 f O 18 32 3 f O 26 32 3 f O 34 32 3 f O 18 44 3 f O 26 44 3 f O 34 44 3 f
    envelope R 4.5 4.5 109 76 14 s M 9 11 L 51 47 Q 59 53.5 67 47 L 109 11 s
    envelope.fill R 4.5 4.5 109 76 14 g 8 M 6 11 L 50 48 Q 59 55.5 68 48 L 112 11 k 1
    envelope.front =mail
    envelope.open M 4 46 Q 4 40 9 36 L 50 7 Q 59 1 68 7 L 109 36 Q 114 40 114 46 V 94 Q 114 108 100 108 H 18 Q 4 108 4 94 Z s M 8 50 L 50 76 Q 59 82 68 76 L 110 50 M 10 102 L 44 72 M 108 102 L 74 72 t
    equal M 4 4 H 64 M 4 36 H 64 s
    eraser M 36 84 L 8 56 Q 2 50 8 44 L 46 8 Q 52 2 58 8 L 86 38 Q 92 44 86 50 L 54 84 Z s M 26 28 L 68 70 M 36 93 H 93 s
    escape A 50 50 46 -150 120 s M 50 50 L 12 12 M 12 40 V 11 H 41 s
    eurosign T€ 0 0 70 f
    eurozonesign T₠ 0 0 70 f
    exclamationmark M 7 6 L 7 58 w 1.35 O 7 86 7.6 f
    exclamationmark.2 M 7 6 V 58 w 1.35 O 7 86 7.6 f M 37 6 V 58 w 1.35 O 37 86 7.6 f
    exclamationmark.3 M 7 6 V 58 w 1.35 O 7 86 7.6 f M 43 6 V 58 w 1.35 O 43 86 7.6 f M 79 6 V 58 w 1.35 O 79 86 7.6 f
    exclamationmark.triangle M 43.9 16.1 Q 51.5 2 59.1 16.1 L 91.4 75.9 Q 99 90 83 90 L 20 90 Q 4 90 11.6 75.9 Z s M 51.5 33 V 57 w 1.05 O 51.5 72 5.6 f
    exclamationmark.triangle.fill M 43.9 16.1 Q 51.5 2 59.1 16.1 L 91.4 75.9 Q 99 90 83 90 L 20 90 Q 4 90 11.6 75.9 Z #2 g 8 #1 M 51.5 33 V 57 k 1 O 51.5 72 6 i
    externaldrive M 4 52 L 22 12 Q 26 4 35 4 H 80 Q 89 4 93 12 L 111 52 V 66 Q 111 79 98 79 H 17 Q 4 79 4 66 Z s M 5 51 Q 8 47 15 47 H 100 Q 107 47 110 51 s O 93 63 4.5 f
    eye M 4 42 C 20 18 42 4 67 4 C 92 4 114 18 130 42 C 114 67 92 81 67 81 C 42 81 20 67 4 42 Z s O 67 42 21 s O 74 35 5 f
    eye.fill M 4 42 C 20 18 42 4 67 4 C 92 4 114 18 130 42 C 114 67 92 81 67 81 C 42 81 20 67 4 42 Z g 8 O 67 42 23 k 0.9 O 67 42 11 i
    eyedropper M 60 26 L 76 10 C 88 -2 104 14 92 26 L 76 42 Z M 52 24 L 78 50 M 56 32 L 14 74 Q 10 78 10 84 L 4 97 L 18 91 Q 24 91 28 87 L 70 45 s
    eyedropper.full @eyedropper 0 0 102 101 M 58 34 L 16 76 Q 12 82 14 88 Q 20 90 26 84 L 68 44 Z f
    eyedropper.halffull @eyedropper 0 0 102 101 M 36 60 H 58 L 26 90 H 14 Z f
    eyeglasses O 40 36 21 s O 114 36 21 s M 61 32 C 66 22 88 22 93 32 M 20 30 C 18 14 12 4 4 4 M 134 30 C 136 14 142 4 150 4 s
    eyes E 29 44.5 25 40.5 s E 85 44.5 25 40.5 s E 36 54 10 14 f E 92 54 10 14 f
    face.dashed @circle.dashed 0 0 100 100 E 35 40 5 7 f E 65 40 5 7 f M 30 60 C 40 74 60 74 70 60 s
    face.smiling O 50 50 46 s E 35 40 5 7 f E 65 40 5 7 f M 28 60 C 38 76 62 76 72 60 s
    face.smiling.inverse O 50 50 50 f E 35 40 5.5 7.5 i E 65 40 5.5 7.5 i M 28 60 C 38 76 62 76 72 60 k 1
    faceid M 4 30 V 20 Q 4 4 20 4 H 30 M 66 4 H 76 Q 92 4 92 20 V 30 M 92 66 V 76 Q 92 92 76 92 H 66 M 30 92 H 20 Q 4 92 4 76 V 66 s M 30 34 V 42 M 66 34 V 42 M 50 34 V 52 Q 50 56 44 56 M 32 64 C 40 74 56 74 64 64 s
    fan O 52.5 52.5 48 s O 52.5 52.5 7 s M 52.5 44 C 42 32 50 14 66 20 C 76 26 70 42 59 48 M 61 52.5 C 73 42 91 50 85 66 C 79 76 63 70 57 59 M 52.5 61 C 63 73 55 91 39 85 C 29 79 35 63 46 57 M 44 52.5 C 32 63 14 55 20 39 C 26 29 42 35 48 46 t
    fan.ceiling M 65 4 V 40 M 46 4 H 84 M 48 42 H 82 V 62 H 48 Z M 48 50 L 8 56 C 0 66 8 74 18 70 L 48 60 M 82 50 L 122 56 C 130 66 122 74 112 70 L 82 60 s M 52 72 C 54 90 76 90 78 72 s M 65 104 V 106 s
    fan.desk O 49.5 44 40 s O 49.5 44 6 s M 49.5 37 C 41 26 47 13 58 17 C 68 22 63 35 55 40 M 56 44 C 67 35 80 41 76 52 C 71 62 58 57 53 50 M 49.5 51 C 58 62 52 75 41 71 C 31 66 36 53 44 48 M 43 44 C 32 53 19 47 23 36 C 28 26 41 31 46 38 t M 49.5 84 V 106 M 6 108 H 93 s
    fan.floor =fan.desk
    fanblades M 52.5 42 C 36 24 46 2 66 6 C 84 12 76 34 61 46 M 63 52.5 C 81 36 103 46 99 66 C 93 84 71 76 59 61 M 52.5 63 C 69 81 59 103 39 99 C 21 93 29 71 44 59 M 42 52.5 C 24 69 2 59 6 39 C 12 21 34 29 46 44 s O 52.5 52.5 10 s
    faxmachine R 4 42 102 59 12 s M 24 42 V 4 H 86 V 42 M 24 20 H 60 s
    ferry M 51.5 4 V 16 M 30 40 V 24 Q 30 16 38 16 H 65 Q 73 16 73 24 V 40 M 10 78 L 16 44 L 51.5 34 L 87 44 L 93 78 M 51.5 36 V 84 M 4 92 C 14 84 22 84 32 92 C 42 100 60 100 70 92 C 80 84 88 84 98 92 M 4 114 C 14 106 22 106 32 114 C 42 120 60 120 70 114 C 80 106 88 106 98 114 s
    ferry.fill M 51.5 4 V 16 M 30 34 V 24 Q 30 16 38 16 H 65 Q 73 16 73 24 V 34 s M 48 36 V 90 C 40 90 34 84 27 80 C 20 78 14 80 10 82 L 15 46 Z g 4 M 55 36 V 90 C 63 90 69 84 76 80 C 83 78 89 80 93 82 L 88 46 Z g 4 M 4 100 C 14 92 22 92 32 100 C 42 108 60 108 70 100 C 80 92 88 92 98 100 M 4 116 C 14 108 22 108 32 116 C 42 122 60 122 70 116 C 80 108 88 108 98 116 s
    fibrechannel M 4 46 H 40 M 46 20 H 82 M 82 72 H 118 M 40 46 L 60 28 M 62 64 L 82 72 s O 46 46 6 f O 88 20 6 f O 76 72 6 f O 61 5 1 f O 61 88 1 f
    film R 4 4 107 82 14 s M 30 4 V 86 M 85 4 V 86 M 30 45 H 85 M 4 24.5 H 30 M 4 45 H 30 M 4 65.5 H 30 M 85 24.5 H 111 M 85 45 H 111 M 85 65.5 H 111 s
    film.fill R 4 4 107 82 14 g 8 R 11 15 14 11 3 x R 11 32 14 11 3 x R 11 49 14 11 3 x R 11 66 14 11 3 x R 90 15 14 11 3 x R 90 32 14 11 3 x R 90 49 14 11 3 x R 90 66 14 11 3 x M 32 45 H 83 y
    film.stack @film 0 22 103 86 M 12 12 H 91 M 22 2 H 81 s
    fireworks M 50 36 50 4 M 57 37.9 73 10.2 M 62.1 43 89.8 27 M 64 50 96 50 M 62.1 57 89.8 73 M 57 62.1 73 89.8 M 50 64 50 96 M 43 62.1 27 89.8 M 37.9 57 10.2 73 M 36 50 4 50 M 37.9 43 10.2 27 M 43 37.9 27 10.2 s O 50 50 5 f
    fish M 4 62 C 24 26 72 10 104 52 L 132 22 C 126 50 126 72 132 98 L 104 72 C 72 114 24 98 4 62 Z s O 30 54 5 f M 50 40 C 58 52 58 72 50 84 M 62 26 C 72 8 84 4 92 4 L 86 32 s
    flag M 5 93 V 10 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 60 s $ 16 18 56 36
    flag.2.crossed M 24 97 L 100 30 M 150 97 L 74 30 M 8 50 L 34 8 C 52 18 62 8 76 18 L 52 56 C 38 46 24 58 8 50 Z M 166 50 L 140 8 C 122 18 112 8 98 18 L 122 56 C 136 46 150 58 166 50 Z s
    flag.checkered =flag.pattern.checkered
    flag.fill M 5 93 V 10 s M 5 12 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 60 Z s M 5 12 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 60 Z f
    flag.pattern.checkered M 5 92 V 8 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 58 s M 5 8 L 24 5 V 21 H 5 Z f M 44 9 L 63 12 V 29 L 44 26 Z f M 24 21 L 44 26 V 42 L 24 37 Z f M 63 29 L 82 24 V 41 L 63 46 Z f M 5 38 L 24 37 V 53 L 5 56 Z f M 44 42 L 63 46 V 62 L 44 58 Z f
    flame M 38 5 C 42 28 70 36 76 64 C 80 86 62 102 41 102 C 19 102 4 86 5 66 C 5 52 12 44 18 36 C 20 46 24 52 31 52 C 42 48 30 24 38 5 Z s M 41 101 C 28 97 26 84 36 72 C 42 80 54 82 54 92 C 54 98 48 101 41 101 t
    flask M 32 4 H 61 M 36 4 V 36 L 7 84 C 1 92 6 98 14 98 H 79 C 87 98 92 92 86 84 L 57 36 V 4 M 22 62 H 71 s
    florinsign Tƒ 0 0 70 f
    fn Tfn 0 0 70 f
    folder M 4.5 17 Q 4.5 4.5 17 4.5 H 33 Q 39 4.5 43 8 L 47 11.5 Q 51 15 58 15 H 94 Q 106.5 15 106.5 27.5 V 73 Q 106.5 85.5 94 85.5 H 17 Q 4.5 85.5 4.5 73 Z s M 5 34 H 106 s $ 28 42 56 36
    folder.fill M 4.5 17 Q 4.5 4.5 17 4.5 H 33 Q 39 4.5 43 8 L 47 11.5 Q 51 15 58 15 H 94 Q 106.5 15 106.5 27.5 V 73 Q 106.5 85.5 94 85.5 H 17 Q 4.5 85.5 4.5 73 Z g 8 M -5 31 H 116 y
    football =american.football
    fork.knife M 4 4 V 26 C 4 36 10 41 17 41 C 24 41 30 36 30 26 V 4 M 17 4 V 109 M 50 72 V 109 M 50 72 V 4 C 62 12 64 34 63 64 Q 63 72 55 72 Z s
    forward M 5 12 Q 5 2 14 7 L 60 32 Q 67 37.5 60 43 L 14 68 Q 5 73 5 63 Z s M 68 12 Q 68 2 77 7 L 123 32 Q 130 37.5 123 43 L 77 68 Q 68 73 68 63 Z s
    forward.end M 5 11 Q 5 1 15 6 L 54 32 Q 61 37.5 54 43 L 15 69 Q 5 74 5 64 Z s M 71 5 V 70 s
    fossil.shell M 4 92 C 2 40 24 4 64 4 C 98 4 118 26 118 54 C 118 78 100 92 78 92 Z M 78 92 C 54 92 40 76 42 58 C 44 42 62 36 74 46 C 84 54 78 70 66 68 s
    francsign T₣ 0 0 70 f
    fuelpump M 8 104 V 16 Q 8 4 20 4 H 54 Q 66 4 66 16 V 104 M 4 104 H 70 s R 20 18 34 24 4 s M 66 56 H 74 Q 82 56 82 64 V 82 C 82 96 98 96 98 82 V 38 L 82 20 M 98 48 H 90 Q 84 48 84 40 V 24 s
    function M 4 68 C 18 70 20 58 24 36 C 28 14 30 2 46 4 M 12 28 H 40 s M 60 14 C 50 26 50 46 60 58 M 116 14 C 126 26 126 46 116 58 s M 76 24 L 100 50 M 100 24 L 76 50 s
    gamecontroller M 42 4 H 99 C 118 4 125 16 131 42 C 136 62 138 72 133 79 C 126 87 116 85 108 76 L 99 66 H 42 L 33 76 C 25 85 15 87 8 79 C 3 72 5 62 10 42 C 16 16 23 4 42 4 Z s M 45 23 V 47 M 33 35 H 57 s O 88 42 5.5 f O 102 28 5.5 f
    gauge O 50 50 46 s M 50 54 L 72 30 s O 50 54 8 f
    gauge.with.dots.needle.0percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 24 60 s O 50 60 7 f
    gauge.with.dots.needle.100percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 76 60 s O 50 60 7 f
    gauge.with.dots.needle.33percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 37 37.5 s O 50 60 7 f
    gauge.with.dots.needle.50percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 50 34 s O 50 60 7 f
    gauge.with.dots.needle.67percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 63 37.5 s O 50 60 7 f
    gauge.with.dots.needle.bottom.0percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 24 60 s O 50 60 7 f
    gauge.with.dots.needle.bottom.100percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 76 60 s O 50 60 7 f
    gauge.with.dots.needle.bottom.50percent O 50 50 46 s O 20 54 4 f O 25.7 36.4 4 f O 40.7 25.5 4 f O 59.3 25.5 4 f O 74.3 36.4 4 f O 80 54 4 f M 50 60 L 50 34 s O 50 60 7 f
    gauge.with.needle O 50 50 46 s M 50 54 L 72 30 s O 50 54 8 f
    gear O 56.5 56.5 41 s O 56.5 56.5 9 t M 56.5 12.5 56.5 5.5 M 67.9 14 69.7 7.2 M 78.5 18.4 82 12.3 M 87.6 25.4 92.6 20.4 M 94.6 34.5 100.7 31 M 99 45.1 105.8 43.3 M 100.5 56.5 107.5 56.5 M 99 67.9 105.8 69.7 M 94.6 78.5 100.7 82 M 87.6 87.6 92.6 92.6 M 78.5 94.6 82 100.7 M 67.9 99 69.7 105.8 M 56.5 100.5 56.5 107.5 M 45.1 99 43.3 105.8 M 34.5 94.6 31 100.7 M 25.4 87.6 20.4 92.6 M 18.4 78.5 12.3 82 M 14 67.9 7.2 69.7 M 12.5 56.5 5.5 56.5 M 14 45.1 7.2 43.3 M 18.4 34.5 12.3 31 M 25.4 25.4 20.4 20.4 M 34.5 18.4 31 12.3 M 45.1 14 43.3 7.2 s M 65.5 56.5 97.5 56.5 M 52 64.3 36 92 M 52 48.7 36 21 t
    gearshape M 37.8 16.9 Q 43.1 14.7 44 9.4 L 44 9.4 Q 44.8 4.1 50.8 4.1 L 54.2 4.1 Q 60.2 4.1 61 9.4 L 61 9.4 Q 61.9 14.7 67.2 16.9 L 67.3 16.9 Q 72.6 19.1 76.9 16 L 77 16 Q 81.3 12.9 85.5 17.1 L 87.9 19.5 Q 92.1 23.7 89 28 L 89 28.1 Q 85.9 32.4 88.1 37.7 L 88.1 37.8 Q 90.3 43.1 95.6 44 L 95.6 44 Q 100.9 44.8 100.9 50.8 L 100.9 54.2 Q 100.9 60.2 95.6 61 L 95.6 61 Q 90.3 61.9 88.1 67.2 L 88.1 67.3 Q 85.9 72.6 89 76.9 L 89 77 Q 92.1 81.3 87.9 85.5 L 85.5 87.9 Q 81.3 92.1 77 89 L 76.9 89 Q 72.6 85.9 67.3 88.1 L 67.2 88.1 Q 61.9 90.3 61 95.6 L 61 95.6 Q 60.2 100.9 54.2 100.9 L 50.8 100.9 Q 44.8 100.9 44 95.6 L 44 95.6 Q 43.1 90.3 37.8 88.1 L 37.7 88.1 Q 32.4 85.9 28.1 89 L 28 89 Q 23.7 92.1 19.5 87.9 L 17.1 85.5 Q 12.9 81.3 16 77 L 16 76.9 Q 19.1 72.6 16.9 67.3 L 16.9 67.2 Q 14.7 61.9 9.4 61 L 9.4 61 Q 4.1 60.2 4.1 54.2 L 4.1 50.8 Q 4.1 44.8 9.4 44 L 9.4 44 Q 14.7 43.1 16.9 37.8 L 16.9 37.7 Q 19.1 32.4 16 28.1 L 16 28 Q 12.9 23.7 17.1 19.5 L 19.5 17.1 Q 23.7 12.9 28 16 L 28.1 16 Q 32.4 19.1 37.7 16.9 Z s O 52.5 52.5 17 s
    gearshape.2 M 30.7 14.6 Q 34.8 12.9 35.4 8.7 L 35.4 8.7 Q 36.1 4.5 41.1 4.5 L 42.9 4.5 Q 47.9 4.5 48.6 8.7 L 48.6 8.7 Q 49.2 12.9 53.3 14.6 L 53.4 14.6 Q 57.5 16.3 60.9 13.8 L 60.9 13.8 Q 64.3 11.3 67.9 14.8 L 69.2 16.1 Q 72.7 19.7 70.2 23.1 L 70.2 23.1 Q 67.7 26.5 69.4 30.6 L 69.4 30.7 Q 71.1 34.8 75.3 35.4 L 75.3 35.4 Q 79.5 36.1 79.5 41.1 L 79.5 42.9 Q 79.5 47.9 75.3 48.6 L 75.3 48.6 Q 71.1 49.2 69.4 53.3 L 69.4 53.4 Q 67.7 57.5 70.2 60.9 L 70.2 60.9 Q 72.7 64.3 69.2 67.9 L 67.9 69.2 Q 64.3 72.7 60.9 70.2 L 60.9 70.2 Q 57.5 67.7 53.4 69.4 L 53.3 69.4 Q 49.2 71.1 48.6 75.3 L 48.6 75.3 Q 47.9 79.5 42.9 79.5 L 41.1 79.5 Q 36.1 79.5 35.4 75.3 L 35.4 75.3 Q 34.8 71.1 30.7 69.4 L 30.6 69.4 Q 26.5 67.7 23.1 70.2 L 23.1 70.2 Q 19.7 72.7 16.1 69.2 L 14.8 67.9 Q 11.3 64.3 13.8 60.9 L 13.8 60.9 Q 16.3 57.5 14.6 53.4 L 14.6 53.3 Q 12.9 49.2 8.7 48.6 L 8.7 48.6 Q 4.5 47.9 4.5 42.9 L 4.5 41.1 Q 4.5 36.1 8.7 35.4 L 8.7 35.4 Q 12.9 34.8 14.6 30.7 L 14.6 30.6 Q 16.3 26.5 13.8 23.1 L 13.8 23.1 Q 11.3 19.7 14.8 16.1 L 16.1 14.8 Q 19.7 11.3 23.1 13.8 L 23.1 13.8 Q 26.5 16.3 30.6 14.6 Z s O 42 42 13 s M 93.7 53.9 Q 96.7 52.6 97.1 49 L 97.1 49 Q 97.5 45.4 101.5 45.4 L 102.5 45.4 Q 106.5 45.4 106.9 49 L 106.9 49 Q 107.3 52.6 110.3 53.9 L 110.3 53.9 Q 113.3 55.2 116.2 52.8 L 116.2 52.8 Q 119 50.5 121.9 53.4 L 122.6 54.1 Q 125.5 57 123.2 59.8 L 123.2 59.8 Q 120.8 62.7 122.1 65.7 L 122.1 65.7 Q 123.4 68.7 127 69.1 L 127 69.1 Q 130.6 69.5 130.6 73.5 L 130.6 74.5 Q 130.6 78.5 127 78.9 L 127 78.9 Q 123.4 79.3 122.1 82.3 L 122.1 82.3 Q 120.8 85.3 123.2 88.2 L 123.2 88.2 Q 125.5 91 122.6 93.9 L 121.9 94.6 Q 119 97.5 116.2 95.2 L 116.2 95.2 Q 113.3 92.8 110.3 94.1 L 110.3 94.1 Q 107.3 95.4 106.9 99 L 106.9 99 Q 106.5 102.6 102.5 102.6 L 101.5 102.6 Q 97.5 102.6 97.1 99 L 97.1 99 Q 96.7 95.4 93.7 94.1 L 93.7 94.1 Q 90.7 92.8 87.8 95.2 L 87.8 95.2 Q 85 97.5 82.1 94.6 L 81.4 93.9 Q 78.5 91 80.8 88.2 L 80.8 88.2 Q 83.2 85.3 81.9 82.3 L 81.9 82.3 Q 80.6 79.3 77 78.9 L 77 78.9 Q 73.4 78.5 73.4 74.5 L 73.4 73.5 Q 73.4 69.5 77 69.1 L 77 69.1 Q 80.6 68.7 81.9 65.7 L 81.9 65.7 Q 83.2 62.7 80.8 59.8 L 80.8 59.8 Q 78.5 57 81.4 54.1 L 82.1 53.4 Q 85 50.5 87.8 52.8 L 87.8 52.8 Q 90.7 55.2 93.7 53.9 Z s O 102 74 9 s
    gift M 14 46 V 84 Q 14 98 28 98 H 66 Q 80 98 80 84 V 46 M 47 24 V 98 s R 4 24 86 22 6 s M 47 24 C 40 2 18 0 18 12 C 18 20 26 24 47 24 C 68 24 76 20 76 12 C 76 0 54 2 47 24 s
    gift.fill M 44 52 H 10 V 84 Q 10 102 28 102 H 44 Z f M 50 52 H 84 V 84 Q 84 102 66 102 H 50 Z f M 44 46 V 22 H 8 Q 0 22 0 30 V 38 Q 0 46 8 46 Z f M 50 46 V 22 H 86 Q 94 22 94 30 V 38 Q 94 46 86 46 Z f M 47 22 C 40 2 18 0 18 12 C 18 20 26 22 47 22 C 68 22 76 20 76 12 C 76 0 54 2 47 22 s
    globe O 50 50 46 s E 50 50 20 46 s M 50 4 V 96 M 4 50 H 96 M 12 26 C 34 36 66 36 88 26 M 12 74 C 34 64 66 64 88 74 s
    globe.americas O 50 50 46 s M 30 12 C 26 20 32 26 28 32 C 22 36 22 44 30 46 C 40 46 44 54 40 62 C 44 70 42 80 48 86 C 56 80 56 74 64 68 C 70 62 68 54 60 50 C 52 48 50 42 44 42 C 46 34 56 34 58 26 C 54 20 60 14 56 8 C 46 4 38 6 30 12 Z f
    globe.asia.australia O 50 50 46 s M 24 20 C 30 30 26 38 34 42 C 42 40 44 50 52 52 C 56 44 66 42 70 32 C 68 22 78 24 76 16 C 62 6 40 6 24 20 Z f M 54 70 C 62 64 72 66 78 72 C 72 82 64 86 56 84 C 52 80 52 74 54 70 Z f
    globe.central.south.asia O 50 50 46 s M 22 20 C 24 32 20 40 28 46 C 36 44 42 50 46 64 C 52 58 56 48 64 46 C 74 44 80 36 88 34 C 78 14 60 6 46 6 C 36 8 28 12 22 20 Z f
    globe.desk O 48 46 40 s E 48 46 17 40 t M 9 46 H 87 M 48 6 V 86 t M 24 106 H 72 M 48 92 V 104 s
    globe.europe.africa O 50 50 46 s M 40 10 C 42 18 34 22 36 30 C 30 36 26 44 30 52 C 36 58 46 52 50 58 C 50 68 54 78 60 86 C 68 82 70 72 74 64 C 82 58 84 50 92 46 C 92 34 86 22 76 14 C 66 8 52 6 40 10 Z f
    gobackward A 50 60 45 -62 210 s M 56 5 L 36 21 L 56 38 s
    goforward =gobackward |
    graduationcap M 4 42 L 62 10 Q 66.5 7 71 10 L 129 42 L 71 76 Q 66.5 79 62 76 Z s M 28 58 V 98 C 42 118 92 118 105 98 V 58 M 129 44 V 100 s
    greaterthan M 4 4 L 63 33 L 4 62 s
    greaterthanorequalto =lessthanorequalto |
    grid M 32 4 V 89 M 62 4 V 89 M 4 32 H 90 M 4 61 H 90 s
    guaranisign T₲ 0 0 70 f
    guitars M 66 52 L 96 22 L 112 8 L 120 16 L 104 32 L 76 62 C 82 76 72 84 62 84 C 56 98 36 104 20 96 C 4 84 2 66 14 54 C 24 46 32 52 38 44 C 44 36 58 40 66 52 Z s O 50 62 7 s M 26 74 L 38 86 s
    hammer M 62 42 L 14 100 C 8 108 18 118 26 111 L 82 60 s M 34 14 C 52 2 72 4 84 16 L 98 30 L 106 28 L 120 42 L 104 58 L 90 44 L 82 48 L 62 30 C 54 22 46 18 34 14 Z s
    hammer.fill M 62 42 L 14 100 C 8 108 18 118 26 111 L 82 60 Z g 8 M 34 14 C 52 2 72 4 84 16 L 98 30 L 106 28 L 120 42 L 104 58 L 90 44 L 82 48 L 62 30 C 54 22 46 18 34 14 Z h g 8
    hand.draw M 48 44 L 32 18 C 26 8 40 0 46 10 L 60 34 C 66 28 73 31 76 37 C 82 33 88 37 90 43 C 97 42 101 48 102 54 C 106 74 96 86 84 90 C 70 94 60 90 50 80 L 32 66 C 24 58 34 50 42 56 L 50 62 s M 4 30 C 16 20 22 40 12 46 C 4 52 6 62 18 58 s
    hand.point.down =hand.point.right >
    hand.point.down.fill =hand.point.right.fill >
    hand.point.left =hand.point.right |
    hand.point.left.fill =hand.point.right.fill |
    hand.point.right M 44 30 H 92 C 105 30 105 12 92 12 H 46 M 44 30 H 62 C 72 32 72 44 62 46 C 70 48 70 58 60 60 C 66 64 62 74 52 74 H 30 C 14 74 4 64 4 46 C 4 28 14 16 28 12 L 42 5 C 52 1 56 10 48 16 L 38 24 s
    hand.point.right.fill M 62 28 H 92 C 105 28 105 11 92 11 H 50 C 56 2 46 -3 38 3 L 24 11 C 10 16 1 28 1 45 C 1 64 12 76 30 76 H 50 C 62 76 64 64 58 62 C 70 60 70 47 62 46 C 72 44 72 30 62 28 Z f
    hand.point.up =hand.point.right >>> |
    hand.point.up.braille =hand.point.up
    hand.point.up.braille.fill =hand.point.up.fill
    hand.point.up.fill =hand.point.right.fill >>> |
    hand.point.up.left M 26 38 L 8 20 C -2 10 10 0 20 9 L 48 36 M 42 32 C 48 24 56 26 60 34 C 66 28 74 32 76 40 C 84 40 82 56 80 68 C 77 84 64 91 50 91 C 36 91 26 84 22 74 L 12 54 C 8 44 20 40 26 50 L 30 56 s
    hand.point.up.left.fill M 26 40 L 6 20 C -4 10 8 -2 18 7 L 42 30 C 48 24 54 26 58 32 C 64 28 70 30 74 37 C 84 40 82 56 79 66 C 76 82 64 90 48 90 C 34 90 26 84 21 74 L 11 54 C 7 44 20 40 26 50 Z f
    hand.raised M 22 60 V 24 C 22 14 34 14 34 24 V 50 M 34 46 V 14 C 34 1 47 1 47 14 V 48 M 47 46 V 18 C 47 7 60 7 60 18 V 52 M 60 48 V 30 C 60 20 73 20 73 30 V 66 C 73 88 62 102 46 102 C 32 102 24 96 17 84 L 5 62 C 1 53 11 48 17 56 L 22 64 s
    hand.raised.fill M 17 60 V 22 C 17 13 30 13 30 22 V 46 Q 32 50 34 46 V 11 C 34 1 46 1 46 11 V 46 Q 48 50 50 46 V 15 C 50 5 62 5 62 15 V 50 Q 64 54 66 50 V 28 C 66 18 78 18 78 28 V 66 C 78 90 64 104 46 104 C 32 104 22 98 14 85 L 2 62 C -3 52 8 46 14 55 Z f
    hand.tap M 32 62 V 30 C 32 19 47 19 47 30 V 52 C 54 48 62 50 64 56 C 72 52 79 56 80 62 C 86 60 91 66 90 74 C 89 96 78 106 60 106 C 44 106 35 100 28 88 L 15 69 C 10 60 22 55 28 62 L 32 66 s A 39.5 30 26 150 390 s
    hand.tap.fill M 32 58 V 30 C 32 19 47 19 47 30 V 50 C 54 47 62 49 64 55 C 72 51 79 55 80 61 C 87 60 91 66 90 74 C 89 97 78 108 60 108 C 44 108 35 102 28 90 L 14 69 C 9 60 22 54 28 62 L 32 64 Z f A 39.5 30 26 150 390 s
    hand.thumbsdown =hand.thumbsup >>
    hand.thumbsdown.fill =hand.thumbsup.fill >>
    hand.thumbsup M 30 46 C 40 40 46 30 47 16 C 48 2 64 1 65 17 C 65.5 26 63 34 61 40 H 84 C 96 40 97 54 88 57 C 95 61 93 72 86 74 C 91 79 88 88 81 89 C 84 96 78 102 68 102 C 50 102 38 100 30 92 s E 17 70 13 27 s
    hand.thumbsup.fill M 32 44 C 42 38 46 28 47 14 C 48 0 62 1 63 15 C 63.5 24 61 32 59 38 H 84 C 96 38 97 52 88 55 C 95 59 93 70 86 72 C 91 77 88 86 81 87 C 84 94 78 100 68 100 C 50 100 40 98 32 92 Z f M 14 40 C 20 40 24 42 27 46 V 90 C 24 93 20 96 14 96 C -4 92 -4 44 14 40 Z f
    hand.wave M 20 62 L 8 42 C 3 32 14 26 20 35 L 34 56 M 28 46 L 16 22 C 11 12 23 6 29 16 L 46 44 M 40 32 L 32 16 C 28 6 40 1 45 11 L 60 38 M 56 32 L 54 22 C 52 12 64 10 67 20 C 74 42 88 52 80 72 C 74 86 60 92 46 88 C 36 84 28 74 20 62 s M 82 6 C 88 10 91 16 91 24 M 4 66 C 6 78 12 86 22 90 s
    handbag M 14 40 H 94 L 104 88 Q 106 100 94 100 H 14 Q 2 100 4 88 Z M 32 52 V 26 C 32 -3 76 -3 76 26 V 52 s
    hands.clap =hand.wave
    hanger M 48 28 C 48 10 74 10 72 -2 M 61 32 L 114 74 Q 120 84 108 84 H 14 Q 2 84 8 74 L 61 32 s
    hare M 8 92 C 2 70 20 46 50 46 C 66 46 74 52 84 52 C 72 40 62 24 58 8 C 74 8 92 26 100 40 C 96 26 96 14 98 4 C 110 10 116 28 116 42 C 130 46 142 56 146 66 C 144 78 130 80 118 80 C 112 88 104 92 96 92 H 120 V 104 H 40 C 26 104 12 102 8 92 Z s M 38 104 C 36 88 46 76 62 74 s O 122 60 4 f
    headphones M 6 64 V 50 C 6 22 24 4 49.5 4 C 75 4 93 22 93 50 V 64 s R 8 60 16 36 7 s R 75 60 16 36 7 s
    heart M 48.5 86 C 48.5 86 4.5 58 4.5 30 C 4.5 15 14.5 4.5 27 4.5 C 36 4.5 44 9.5 48.5 18 C 53 9.5 61 4.5 70 4.5 C 82.5 4.5 92.5 15 92.5 30 C 92.5 58 48.5 86 48.5 86 Z s $ 22 24 53 40
    hexagon M 42.2 4.5 Q 50 0 57.8 4.5 L 90.7 23.5 Q 98.5 28 98.5 37 L 98.5 75 Q 98.5 84 90.7 88.5 L 57.8 107.5 Q 50 112 42.2 107.5 L 9.3 88.5 Q 1.5 84 1.5 75 L 1.5 37 Q 1.5 28 9.3 23.5 Z s
    hifispeaker R 4 4 67 93 13 s O 37.5 64 18 s O 37.5 26 8 s O 37.5 64 5 f
    hifispeaker.2 R 4 4 44 105 11 s O 26 74 12 s O 26 30 6 s R 64 4 44 105 11 s O 86 74 12 s O 86 30 6 s
    highlighter M 30 62 L 76 6 Q 80 2 85 6 L 95 16 Q 99 20 95 25 L 42 74 L 26 78 Z s M 4 100 H 97 w 1.6
    homepod M 4 50 C 4 16 16 4 39.5 4 C 63 4 75 16 75 50 C 75 84 63 96 39.5 96 C 16 96 4 84 4 50 Z s E 39.5 18 18 6 t
    homepod.mini M 4 46 C 4 16 20 4 48 4 C 76 4 92 16 92 46 C 92 72 76 82 48 82 C 20 82 4 72 4 46 Z s E 48 16 20 6 t
    hourglass M 5 4 H 52 M 5 87 H 52 s M 9 5 V 18 C 9 34 25 36 25 45.5 C 25 55 9 57 9 73 V 86 M 48 5 V 18 C 48 34 32 36 32 45.5 C 32 55 48 57 48 73 V 86 s
    hourglass.bottomhalf.filled @hourglass 0 0 57 91 M 15 83 C 15 68 24 64 28.5 58 C 33 64 42 68 42 83 Z f
    hourglass.tophalf.filled @hourglass 0 0 57 91 M 16 20 H 41 C 40 30 32 34 28.5 42 C 25 34 17 30 16 20 Z f
    house M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 19 42 V 86 Q 19 98.5 31 98.5 H 86 Q 98 98.5 98 86 V 42 s M 45 98 V 66 Q 45 61 50 61 H 67 Q 72 61 72 66 V 98 t M 87 9 H 97 V 32 L 87 24 Z f $ 36 42 45 42
    house.circle O 50 50 46 s @house 23 22 54 48
    house.fill M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 58.5 20 L 98 54 V 86 Q 98 98.5 86 98.5 H 31 Q 19 98.5 19 86 V 54 Z g 8 M 46 108 V 66 Q 46 62 50 62 H 67 Q 71 62 71 66 V 108 Z i M 87 9 H 97 V 32 L 87 24 Z f
    hryvniasign T₴ 0 0 70 f
    humidifier R 4 24 82 67 14 s M 4 70 H 86 s M 30 12 C 30 4 40 4 44 8 C 50 2 62 4 62 12 s
    humidity M 26 4 C 26 4 5 30 5 46 C 5 60 14 68 26 68 C 38 68 47 60 47 46 C 47 30 26 4 26 4 Z s M 62 14 H 100 M 62 32 H 88 M 62 50 H 100 M 52 76 H 88 s
    icloud M 32 81 C 15 81 4 71 4 57 C 4 46 11 37 21 35 C 22 24 32 17 42 19 C 49 9 59 4 70 4 C 89 4 103 17 104 36 C 113 39 119 47 119 57 C 119 71 108 81 92 81 Z s $ 34 34 56 38
    icloud.and.arrow.down M 30 74 C 14 73 4 65 4 53 C 4 43 11 35 21 33 C 22 22 32 15 42 17 C 49 8 59 4 70 4 C 89 4 103 16 104 33 C 113 36 119 43 119 53 C 119 65 109 74 94 74 s M 61.5 42 V 104 M 44 87 L 61.5 105 L 79 87 s
    icloud.and.arrow.down.fill @icloud.fill 0 0 123 85 M 61.5 40 V 90 z 2.6 M 61.5 40 V 104 M 44 87 L 61.5 105 L 79 87 z 2.6 M 61.5 42 V 104 M 44 87 L 61.5 105 L 79 87 s
    icloud.and.arrow.up M 30 74 C 14 73 4 65 4 53 C 4 43 11 35 21 33 C 22 22 32 15 42 17 C 49 8 59 4 70 4 C 89 4 103 16 104 33 C 113 36 119 43 119 53 C 119 65 109 74 94 74 s M 61.5 102 V 42 M 44 59 L 61.5 41 L 79 59 s
    icloud.and.arrow.up.fill @icloud.fill 0 0 123 85 M 61.5 102 V 42 M 44 59 L 61.5 41 L 79 59 z 2.6 M 61.5 101 V 42 M 44 59 L 61.5 41 L 79 59 s
    icloud.slash @icloud 0 7 123 85 M 18 2 L 106 96 z 3 M 18 2 L 106 96 s
    increase.indent M 4 4 H 109 M 50 29.5 H 109 M 50 55 H 109 M 4 80.5 H 109 s M 8 25 L 30 42 L 8 59 Z g 4
    indianrupeesign T₹ 0 0 70 f
    infinity M 64 30 C 50 12 42 4 29 4 C 14 4 4 15 4 30 C 4 45 14 55 29 55 C 42 55 50 47 64 30 C 78 12 86 4 99 4 C 114 4 124 15 124 30 C 124 45 114 55 99 55 C 86 55 78 47 64 30 Z s
    info O 20 8 8 f M 8 35 H 24 V 90 M 4 91 H 44 s
    inset.filled.bottomhalf.rectangle R 4 4 107 83 14 s R 14 48 87 29 5 f
    inset.filled.bottomhalf.rectangle.portrait R 4 4 74 97 14 s R 14 55 54 36 5 f
    inset.filled.bottomhalf.tophalf.rectangle R 4 4 107 83 14 s R 14 48 87 29 4 f R 14 14 87 29 4 f
    inset.filled.bottomleading.bottomtrailing.rectangle R 4 4 107 83 14 s R 14 48 41 29 4 f R 60 48 41 29 4 f
    inset.filled.bottomleading.rectangle R 4 4 107 83 14 s R 14 48 41 29 5 f
    inset.filled.bottomleading.rectangle.portrait R 4 4 74 97 14 s R 14 55 24.5 36 5 f
    inset.filled.bottomleft.bottomright.rectangle R 4 4 107 83 14 s R 14 48 41 29 4 f R 60 48 41 29 4 f
    inset.filled.bottomleft.rectangle R 4 4 107 83 14 s R 14 48 41 29 5 f
    inset.filled.bottomleft.rectangle.portrait R 4 4 74 97 14 s R 14 55 24.5 36 5 f
    inset.filled.bottomright.rectangle R 4 4 107 83 14 s R 60 48 41 29 5 f
    inset.filled.bottomright.rectangle.portrait R 4 4 74 97 14 s R 43.5 55 24.5 36 5 f
    inset.filled.bottomthird.rectangle R 4 4 107 83 14 s R 14 55.6 87 21.4 5 f
    inset.filled.bottomthird.rectangle.portrait R 4 4 74 97 14 s R 14 64.8 54 26.2 5 f
    inset.filled.bottomthird.square R 4 4 82 83 14 s R 14 55.6 62 21.4 5 f
    inset.filled.bottomtrailing.rectangle R 4 4 107 83 14 s R 60 48 41 29 5 f
    inset.filled.bottomtrailing.rectangle.portrait R 4 4 74 97 14 s R 43.5 55 24.5 36 5 f
    inset.filled.center.rectangle R 4 4 107 83 14 s R 33.1 27.9 48.7 35.3 5 f
    inset.filled.center.rectangle.portrait R 4 4 74 97 14 s R 25.9 30.9 30.2 43.1 5 f
    inset.filled.circle O 50 50 46 s O 50 50 34 f
    inset.filled.circle.dashed @circle.dashed 0 0 100 100 O 50 50 34 f
    inset.filled.leadinghalf.rectangle R 4 4 107 83 14 s R 14 14 41 63 5 f
    inset.filled.leadinghalf.rectangle.portrait R 4 4 74 97 14 s R 14 14 24.5 77 5 f
    inset.filled.leadinghalf.toptrailing.bottomtrailing.rectangle R 4 4 107 83 14 s R 14 14 41 63 4 f R 60 14 41 29 4 f R 60 48 41 29 4 f
    inset.filled.leadinghalf.trailinghalf.rectangle R 4 4 107 83 14 s R 14 14 41 63 4 f R 60 14 41 63 4 f
    inset.filled.leadingthird.rectangle R 4 4 107 83 14 s R 14 14 27.8 63 5 f
    inset.filled.leadingthird.rectangle.portrait R 4 4 74 97 14 s R 14 14 17.3 77 5 f
    inset.filled.leadingthird.square R 4 4 82 83 14 s R 14 14 19.8 63 5 f
    inset.filled.lefthalf.rectangle R 4 4 107 83 14 s R 14 14 41 63 5 f
    inset.filled.lefthalf.rectangle.portrait R 4 4 74 97 14 s R 14 14 24.5 77 5 f
    inset.filled.lefthalf.righthalf.rectangle R 4 4 107 83 14 s R 14 14 41 63 4 f R 60 14 41 63 4 f
    inset.filled.lefthalf.topright.bottomright.rectangle R 4 4 107 83 14 s R 14 14 41 63 4 f R 60 14 41 29 4 f R 60 48 41 29 4 f
    inset.filled.leftthird.rectangle R 4 4 107 83 14 s R 14 14 27.8 63 5 f
    inset.filled.leftthird.rectangle.portrait R 4 4 74 97 14 s R 14 14 17.3 77 5 f
    inset.filled.leftthird.square R 4 4 82 83 14 s R 14 14 19.8 63 5 f
    inset.filled.rectangle R 4 4 107 83 14 s R 14 14 87 63 5 f
    inset.filled.rectangle.portrait R 4 4 74 97 14 s R 14 14 54 77 5 f
    inset.filled.righthalf.rectangle R 4 4 107 83 14 s R 60 14 41 63 5 f
    inset.filled.righthalf.rectangle.portrait R 4 4 74 97 14 s R 43.5 14 24.5 77 5 f
    inset.filled.rightthird.rectangle R 4 4 107 83 14 s R 73.2 14 27.8 63 5 f
    inset.filled.rightthird.rectangle.portrait R 4 4 74 97 14 s R 50.7 14 17.3 77 5 f
    inset.filled.rightthird.square R 4 4 82 83 14 s R 56.2 14 19.8 63 5 f
    inset.filled.square R 4 4 82 83 14 s R 14 14 62 63 5 f
    inset.filled.tophalf.bottomhalf.rectangle R 4 4 107 83 14 s R 14 14 87 29 4 f R 14 48 87 29 4 f
    inset.filled.tophalf.rectangle R 4 4 107 83 14 s R 14 14 87 29 5 f
    inset.filled.tophalf.rectangle.portrait R 4 4 74 97 14 s R 14 14 54 36 5 f
    inset.filled.topleading.bottomleading.trailinghalf.rectangle R 4 4 107 83 14 s R 14 14 41 29 4 f R 14 48 41 29 4 f R 60 14 41 63 4 f
    inset.filled.topleading.rectangle R 4 4 107 83 14 s R 14 14 41 29 5 f
    inset.filled.topleading.rectangle.portrait R 4 4 74 97 14 s R 14 14 24.5 36 5 f
    inset.filled.topleft.bottomleft.righthalf.rectangle R 4 4 107 83 14 s R 14 14 41 29 4 f R 14 48 41 29 4 f R 60 14 41 63 4 f
    inset.filled.topleft.rectangle R 4 4 107 83 14 s R 14 14 41 29 5 f
    inset.filled.topleft.rectangle.portrait R 4 4 74 97 14 s R 14 14 24.5 36 5 f
    inset.filled.topleft.topright.bottomleft.bottomright.rectangle R 4 4 107 83 14 s R 14 14 41 29 4 f R 60 14 41 29 4 f R 14 48 41 29 4 f R 60 48 41 29 4 f
    inset.filled.topright.rectangle R 4 4 107 83 14 s R 60 14 41 29 5 f
    inset.filled.topright.rectangle.portrait R 4 4 74 97 14 s R 43.5 14 24.5 36 5 f
    inset.filled.topthird.rectangle R 4 4 107 83 14 s R 14 14 87 21.4 5 f
    inset.filled.topthird.rectangle.portrait R 4 4 74 97 14 s R 14 14 54 26.2 5 f
    inset.filled.topthird.square R 4 4 82 83 14 s R 14 14 62 21.4 5 f
    inset.filled.toptrailing.rectangle R 4 4 107 83 14 s R 60 14 41 29 5 f
    inset.filled.toptrailing.rectangle.portrait R 4 4 74 97 14 s R 43.5 14 24.5 36 5 f
    inset.filled.trailinghalf.rectangle R 4 4 107 83 14 s R 60 14 41 63 5 f
    inset.filled.trailinghalf.rectangle.portrait R 4 4 74 97 14 s R 43.5 14 24.5 77 5 f
    inset.filled.trailingthird.rectangle R 4 4 107 83 14 s R 73.2 14 27.8 63 5 f
    inset.filled.trailingthird.rectangle.portrait R 4 4 74 97 14 s R 50.7 14 17.3 77 5 f
    inset.filled.trailingthird.square R 4 4 82 83 14 s R 56.2 14 19.8 63 5 f
    internaldrive R 4 4 107 75 14 s M 4 49 H 111 s O 93 64 4.5 f M 22 64 H 50 t
    ipad R 4 4 74 102 12 s M 30 95 H 52 t $ 18 24 46 56
    ipad.gen1 R 4 4 74 102 12 s M 4 18 H 78 M 4 89 H 78 t O 41 97.5 4 f $ 20 28 42 54
    ipad.gen2 =ipad
    ipad.landscape =ipad >
    iphone R 4 4 55 95 13 s M 23 4 V 6 Q 23 10 27 10 H 36 Q 40 10 40 6 V 4 s M 24 89 H 39 t $ 14 28 35 46
    iphone.gen1 R 4 4 55 95 13 s M 4 18 H 59 M 4 80 H 59 t O 31.5 90 4 f $ 16 30 31 40
    iphone.gen2 =iphone
    iphone.gen3 R 4 4 55 95 13 s M 24 16 H 39 s M 24 89 H 39 t
    iphone.landscape =iphone >
    italic M 20 4 H 47 M 4 66 H 31 M 34 4 L 17 66 s
    ivfluid.bag M 22 4 H 50 L 68 24 V 64 Q 68 78 54 78 H 18 Q 4 78 4 64 V 24 Z M 36 78 V 124 M 5 44 H 67 s
    jacket @tshirt 0 0 129 107 M 64.5 14 V 102 t
    key O 32 32 28 s O 32 21 6 f M 25 58 V 108 L 33 117 L 46 104 L 39 95 L 46 88 L 39 80 V 58 s
    key.horizontal O 32 32 28 s O 21 32 6 f M 59 25 H 108 L 117 33 L 106 44 L 97 38 L 89 46 L 80 39 H 59 s
    keyboard R 4 4 115 69 13 s M 20 22 H 24 M 36 22 H 40 M 52 22 H 56 M 68 22 H 72 M 84 22 H 88 M 100 22 H 103 M 20 38 H 24 M 36 38 H 40 M 52 38 H 56 M 68 38 H 72 M 84 38 H 88 M 100 38 H 103 M 20 55 H 24 M 38 55 H 85 M 100 55 H 103 s
    kipsign T₭ 0 0 70 f
    kph TKPH 0 0 70 f
    l.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TL 56.5 40 34 f
    l.joystick O 50 50 46 s O 50 50 30 t TL 50 50 26 f
    l.joystick.press.down M 50.5 0 V 1 s O 50.5 61 46 s O 50.5 61 30 t TL 50.5 61 26 f M 40 5 H 61 L 50.5 20 Z h g 2
    l.joystick.tilt.down O 61 56 40 s O 61 65 27 t TL 61 65 24 f M 61 118 L 52 105 70 105 Z g 3
    l.joystick.tilt.left O 66 61 40 s O 57 61 27 t TL 57 61 24 f M 4 61 L 17 52 17 70 Z g 3
    l.joystick.tilt.right O 56 61 40 s O 65 61 27 t TL 65 61 24 f M 118 61 L 105 70 105 52 Z g 3
    l.joystick.tilt.up O 61 66 40 s O 61 57 27 t TL 61 57 24 f M 61 4 L 70 17 52 17 Z g 3
    l.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TL 57.5 43 36 f
    l1.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TL1 56.5 40 34 f
    l1.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TL1 57.5 43 36 f
    l2.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TL2 56.5 45 34 f
    l2.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TL2 57.5 47 36 f
    ladybug O 55 72 39 s M 55 33 V 111 s M 32 40 C 32 20 42 12 55 12 C 68 12 78 20 78 40 s M 38 16 L 28 4 M 72 16 L 82 4 M 16 72 H 4 M 94 72 H 107 M 22 50 L 8 42 M 88 50 L 102 42 M 22 94 L 8 104 M 88 94 L 102 104 s O 38 62 6 f O 72 62 6 f O 38 86 6 f O 72 86 6 f
    ladybug.fill M 52 32 V 113 C 30 111 14 94 14 72 C 14 50 30 34 52 32 Z g 3 M 58 32 V 113 C 80 111 96 94 96 72 C 96 50 80 34 58 32 Z g 3 M 30 32 C 32 16 42 10 55 10 C 68 10 78 16 80 32 C 72 26 64 25 55 25 C 46 25 38 26 30 32 Z g 3 M 38 16 L 28 4 M 72 16 L 82 4 M 16 72 H 4 M 94 72 H 107 M 22 50 L 8 42 M 88 50 L 102 42 M 22 94 L 8 104 M 88 94 L 102 104 s O 36 62 6 x O 74 62 6 x O 36 86 6 x O 74 86 6 x
    lamp.desk M 30 96 L 18 50 L 56 16 M 44 6 L 84 34 C 72 50 54 46 46 40 C 38 32 36 18 44 6 Z M 8 100 H 56 s
    lamp.floor M 20 4 H 50 L 64 36 H 6 Z M 35 36 V 112 M 16 114 H 54 s
    laptopcomputer M 20 60 V 16 Q 20 4 32 4 H 109 Q 121 4 121 16 V 60 M 4 64 H 137 V 67 Q 137 76 127 76 H 14 Q 4 76 4 67 Z s $ 34 14 73 42
    larisign T₾ 0 0 70 f
    lasso E 55 40 50 36 s M 24 68 C 10 74 14 92 28 90 C 44 86 36 66 22 68 M 26 90 C 24 100 16 106 6 106 s
    lasso.badge.sparkles @lasso 0 0 106 110 O 86 92 24 x @sparkles 62 66 49 52
    lb.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TLB 56.5 40 34 f
    lb.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TLB 57.5 43 36 f
    leaf M 6 84 C -2 40 20 8 98 6 C 104 50 84 84 42 80 C 30 79 22 74 18 68 s M 4 88 C 16 62 36 46 66 36 s
    leaf.circle @circle 0 0 100 100 @leaf 24 28 52 46
    left =chevron.left
    lessthan M 63 4 L 4 33 L 63 62 s
    lessthanorequalto M 56 4 L 4 30 L 56 56 M 4 77 H 56 s
    level R 4 4 111 45 10 s R 38 16 43 21 10 s M 54 16 V 37 M 65 16 V 37 t
    lifepreserver O 50 50 46 s O 50 50 20 s M 18 18 L 36 36 M 82 18 L 64 36 M 18 82 L 36 64 M 82 82 L 64 64 s
    lightbulb M 20 76 C 20 62 4 54 4 34 C 4 16 16 4 32.5 4 C 49 4 61 16 61 34 C 61 54 45 62 45 76 Z s M 22 88 H 43 M 26 100 H 39 s M 32.5 76 V 52 M 24 42 L 32.5 52 L 41 42 t
    lightbulb.fill M 18 74 C 18 60 2 54 2 33 C 2 14 15 2 32.5 2 C 50 2 63 14 63 33 C 63 54 47 60 47 74 Z f M 22 86 H 43 M 26 99 H 39 s
    lightbulb.min @lightbulb 20 18 62 109 M 51 4 V 8 M 8 20 L 12 24 M 94 20 L 90 24 M 4 54 H 9 M 98 54 H 93 s
    lightswitch.off R 4 4 64 100 13 s R 22 26 28 56 5 s R 26 56 20 22 3 f
    lightswitch.off.fill R 0 0 72 108 17 f R 22 26 28 56 5 j R 24 54 24 26 3 i
    lightswitch.on R 4 4 64 100 13 s R 22 26 28 56 5 s R 26 30 20 22 3 f
    lightswitch.on.fill R 0 0 72 108 17 f R 22 26 28 56 5 j R 24 28 24 26 3 i
    line.3.horizontal M 4 4 H 95 M 4 25.5 H 95 M 4 47 H 95 s
    line.3.horizontal.decrease M 4 4 H 95 M 20 29.5 H 79 M 36 55 H 63 s
    line.diagonal M 4 74 L 74 4 s
    line.diagonal.arrow =arrow.up.right
    line.diagonal.trianglehead.up.right M 4 74 L 58 20 s M 46 8 L 77 1 L 70 32 Z g 2
    link M 47 62 C 36 51 36 41 45 32 L 63 14 C 73 4 84 5 92 13 C 100 21 101 32 91 42 L 80 53 M 56 43 C 67 54 67 64 58 73 L 40 91 C 30 101 19 100 11 92 C 3 84 2 73 12 63 L 23 52 s
    lirasign T₤ 0 0 70 f
    list.bullet O 7 9 6.5 f O 7 36 6.5 f O 7 63 6.5 f M 29 9 H 96 M 29 36 H 96 M 29 63 H 96 s
    list.bullet.below.rectangle R 4 4 85 34 8 s O 8 56 4.5 f O 8 82 4.5 f M 26 56 H 89 M 26 82 H 89 s
    list.bullet.clipboard =list.clipboard
    list.bullet.indent O 7 9 6.5 f O 31 36 6.5 f O 31 63 6.5 f M 29 9 H 119 M 53 36 H 119 M 53 63 H 119 s
    list.bullet.rectangle R 4 4 107 82 14 s O 24 26 4 f O 24 45 4 f O 24 64 4 f M 40 26 H 92 M 40 45 H 92 M 40 64 H 92 t
    list.bullet.rectangle.portrait R 4 4 74 97 14 s O 20 28 4 f O 20 52 4 f O 20 76 4 f M 34 28 H 62 M 34 52 H 62 M 34 76 H 62 t
    list.clipboard @clipboard 0 0 82 118 O 20 50 3.6 f O 20 68 3.6 f O 20 86 3.6 f M 33 50 H 62 M 33 68 H 62 M 33 86 H 62 t
    list.dash M 4 5 H 12 M 4 35 H 12 M 4 65 H 12 M 29 5 H 95 M 29 35 H 95 M 29 65 H 95 s
    list.number T1 8 11 22 f T2 8 41.5 22 f T3 8 72 22 f M 30 11 H 95 M 30 41.5 H 95 M 30 72 H 95 s
    list.triangle M 2 2 L 14 9 L 2 16 Z f M 2 29 L 14 36 L 2 43 Z f M 2 56 L 14 63 L 2 70 Z f M 29 9 H 96 M 29 36 H 96 M 29 63 H 96 s
    livephoto O 54 54 9 f O 54 54 27 s @circle.dashed 4 4 100 100
    livephoto.slash @livephoto 0 0 108 108 M 14 14 L 94 94 z 3 M 14 14 L 94 94 s
    location M 89 5 L 5 43 Q 3 46 7 47 L 46 48 L 47 87 Q 48 91 51 89 Z s
    location.north M 42 4 L 80 92 Q 81 96 76 95 L 42 78 L 8 95 Q 3 96 4 92 Z s
    lock R 4.5 46 58 47 10 s M 13 46 V 27 C 13 12 22 4.5 33.5 4.5 C 45 4.5 54 12 54 27 V 46 s
    lock.fill R 4.5 46 58 47 10 g 8 M 13 46 V 27 C 13 12 22 4.5 33.5 4.5 C 45 4.5 54 12 54 27 V 46 s
    lock.open R 4.5 46 58 47 10 s M 54 46 V 27 C 54 12 63 4.5 75.5 4.5 C 88 4.5 97 12 97 27 V 42 s
    lock.open.fill R 4.5 46 58 47 10 g 8 M 54 46 V 27 C 54 12 63 4.5 75.5 4.5 C 88 4.5 97 12 97 27 V 42 s
    lt.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TLT 56.5 45 34 f
    lt.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TLT 57.5 47 36 f
    macbook M 20 59 V 16 Q 20 4 32 4 H 109 Q 121 4 121 16 V 59 M 4 63 H 137 V 65 Q 137 75 127 75 H 14 Q 4 75 4 65 Z s
    macbook.and.ipad M 16 62 V 16 Q 16 4 28 4 H 92 Q 102 4 103 12 M 4 66 H 78 V 69 Q 78 78 68 78 H 14 Q 4 78 4 69 Z s R 92 20 51 58 9 s M 108 72 H 127 t
    macbook.and.iphone M 16 62 V 16 Q 16 4 28 4 H 96 Q 106 4 107 14 M 4 66 H 84 V 69 Q 84 78 74 78 H 14 Q 4 78 4 69 Z s R 98 26 34 52 9 s M 110 30 H 120 t
    macmini R 4 4 119 44 11 s O 106 34 3.6 f M 20 34 H 44 t
    macstudio R 4 4 112 57 11 s M 16 42 H 46 t O 104 44 3.6 f
    macwindow R 4 4 107 82 14 s M 4 25 H 111 s O 16 15 3.6 f O 27 15 3.6 f O 38 15 3.6 f $ 28 34 60 42
    magazine M 4 14 Q 4 4 14 4 H 60 Q 70 4 70 14 V 100 Q 70 110 60 110 H 14 Q 4 110 4 100 Z s M 70 12 L 81 18 V 98 L 70 104 M 18 24 H 56 M 18 88 H 42 s
    magnifyingglass O 39 39 34.5 s M 64 65 L 91 92 s
    magnifyingglass.circle O 50 50 46 s O 45 45 17 s M 58 58 L 71 71 s
    mail R 4 4 107 82 14 s M 10 12 L 49 48 Q 57.5 55 66 48 L 105 12 M 10 80 L 40 44 M 105 80 L 75 44 s
    mail.and.text.magnifyingglass @mail 0 0 110 90 xO 1 1 1 f
    mail.fill R 4 4 107 82 14 g 8 M 6 11 L 48 50 Q 57.5 58 67 50 L 109 11 M 6 82 L 40 46 M 109 82 L 75 46 k 1
    mail.stack @mail 0 28 102 80 M 12 20 H 90 M 22 5 H 80 s
    malaysianringgitsign TRM 0 0 70 f
    manatsign T₼ 0 0 70 f
    map M 6 24 L 32 8 Q 35 6 38 8 L 64 22 Q 67 24 70 22 L 91 9 Q 98 5 98 13 V 66 Q 98 71 94 73 L 70 88 Q 67 90 64 88 L 38 74 Q 35 72 32 74 L 11 87 Q 4 91 4 83 V 29 Q 4 26 6 24 Z s M 35 7 V 73 M 67 23 V 89 s
    mappin O 18 20 16 g 2 M 18 36 V 100 s
    mappin.and.ellipse O 47 16 14 g 3 M 47 30 V 82 s M 30 64 C 12 68 4 74 4 82 C 4 94 24 104 47 104 C 70 104 90 94 90 82 C 90 74 82 68 64 64 s
    medal M 8 4 L 34 42 M 85 4 L 59 42 M 34 4 L 46.5 24 L 59 4 s O 46.5 74 33 s O 46.5 74 16 t
    medal.fill M 20 0 H 40 L 58 34 L 50 40 L 40 40 Z f M 73 0 H 53 L 46.5 12 L 60 38 L 72 38 L 92 4 Q 93 0 88 0 Z f O 46.5 74 36 f O 46.5 74 20 j
    megaphone M 10 36 L 92 5 V 88 L 10 66 Z s M 24 72 L 28 90 C 30 102 52 100 50 84 L 48 78 M 93 34 C 108 38 108 56 93 60 s
    megaphone.fill M 34 27 L 92 4 V 90 L 34 72 Z g 4 M 6 38 L 26 30 V 70 L 6 64 Z g 4 M 26 74 L 30 90 C 32 102 54 100 52 84 L 50 80 M 97 34 C 110 38 110 56 97 60 s
    memories A 60 50 45 -165 150 s M 0 34 L 24 38 L 9 57 Z g 3 M 50 28 L 84 50 L 50 72 Z g 4
    memorychip R 4 16 97 52 9 s M 20 4 V 15 M 36 4 V 15 M 52 4 V 15 M 69 4 V 15 M 85 4 V 15 M 20 69 V 80 M 36 69 V 80 M 52 69 V 80 M 69 69 V 80 M 85 69 V 80 s R 20 30 65 24 4 s
    menubar.rectangle R 4 4 107 82 14 s M 4 22 H 111 s
    message M 4 44 C 4 19 25 4 57 4 C 89 4 110 19 110 44 C 110 69 89 84 57 84 C 52 84 47 83.6 42 82.7 C 36 87 29 91 22 91 C 17 91 17 87 19 84 C 21 81 22 78 22 74 C 11 67 4 57 4 44 Z s $ 26 22 62 44
    metronome M 30 4 H 62 L 88 78 Q 90 89 78 89 H 24 Q 12 89 14 78 L 30 4 Z M 16 66 H 84 M 50 66 L 98 20 s
    mic =microphone
    microbe O 55 55 33 s M 89 55 104 55 M 79 79 89.6 89.6 M 55 89 55 104 M 31 79 20.4 89.6 M 21 55 6 55 M 31 31 20.4 20.4 M 55 21 55 6 M 79 31 89.6 20.4 s O 46 46 6 f O 66 54 5 f O 52 68 6 f
    microphone R 20 4 30 64 15 s M 4 44 V 52 C 4 72 16 84 35 84 C 54 84 66 72 66 52 V 44 M 35 84 V 101 M 18 101 H 52 s
    microphone.fill R 20 4 30 64 15 g 8 M 4 44 V 52 C 4 72 16 84 35 84 C 54 84 66 72 66 52 V 44 M 35 84 V 101 M 18 101 H 52 s
    microwave R 4 4 112 68 12 s R 18 18 62 40 6 s O 98 24 3.6 f O 98 38 3.6 f O 98 52 3.6 f
    millsign T₥ 0 0 70 f
    minus M 4 5 L 77 5 s
    minus.plus.batteryblock =batteryblock
    moon M 36 6 C 30 40 55 66 92 60 C 86 82 68 95 48 95 C 22 95 4 76 4 51 C 4 30 16 13 36 6 Z s
    moon.stars M 30 22 C 26 54 46 78 82 74 C 76 90 62 98 46 98 C 22 98 4 82 4 58 C 4 42 14 28 30 22 Z s M 62 6 C 63.6 17.2 66.8 20.4 78 22 C 66.8 23.6 63.6 26.8 62 38 C 60.4 26.8 57.2 23.6 46 22 C 57.2 20.4 60.4 17.2 62 6 Z g 2 M 86 37 C 87.1 44.7 89.3 46.9 97 48 C 89.3 49.1 87.1 51.3 86 59 C 84.9 51.3 82.7 49.1 75 48 C 82.7 46.9 84.9 44.7 86 37 Z g 2
    moon.zzz M 30 32 C 26 64 46 88 82 84 C 76 100 62 108 46 108 C 22 108 4 92 4 68 C 4 52 14 38 30 32 Z s M 52 34 H 66 L 52 52 H 66 M 74 4 H 90 L 74 24 H 90 t
    mount M 47 4 L 90 48 H 4 Z M 47 48 V 86 M 14 110 C 20 92 74 92 80 110 Z s
    mouth M 4 30 C 24 4 48 2 58 12 C 68 2 92 4 112 30 C 92 62 24 62 4 30 Z s M 4 30 C 30 26 86 26 112 30 s
    movieclapper M 8 44 H 106 V 92 Q 106 106 92 106 H 22 Q 8 106 8 92 Z M 8 42 L 4 26 L 98 4 L 102 20 Z M 30 20 L 42 34 M 58 14 L 70 28 s
    mph TMPH 0 0 70 f
    mug M 4 4 H 66 V 84 Q 66 99 52 99 H 18 Q 4 99 4 84 Z s M 66 24 H 78 Q 90 24 90 36 V 58 Q 90 70 78 70 H 66 s M 22 24 V 78 M 48 24 V 78 t
    multiply M 4 4 L 62 63 M 62 4 L 4 63 s
    music.microphone O 74 28 24 s M 52 18 L 58 44 L 84 50 t M 50 30 L 8 86 Q 2 96 10 97 Q 13 98 17 94 L 72 52 s
    music.note O 15 82 11 g 3 M 28 82 V 12 Q 28 6 33 6 C 40 8 46 14 56 20 V 38 C 46 32 38 28 28 26 s
    music.note.list M 4 8 H 50 M 4 29 H 50 M 4 50 H 38 s O 48 84 8.5 g 3 M 58 84 V 16 L 92 6 V 74 s O 82 74 8.5 g 3 M 58 30 L 92 20 s
    nairasign T₦ 0 0 70 f
    network O 50 50 46 s E 50 50 20 46 s M 50 4 V 96 M 4 50 H 96 M 12 26 C 34 36 66 36 88 26 M 12 74 C 34 64 66 64 88 74 s
    newspaper M 84 20 H 92 Q 106 20 107 34 V 86 C 107 104 82 106 82 86 V 18 Q 82 4 68 4 H 18 Q 4 4 4 18 V 86 Q 4 101 18 101 H 96 s R 18 20 50 24 4 s M 18 60 H 68 M 18 74 H 68 M 18 87 H 50 t
    newspaper.fill M 86 22 H 92 Q 107 22 107 36 V 88 C 107 104 86 104 86 88 Z g 8 M 77 86 V 18 Q 77 4 63 4 H 18 Q 4 4 4 18 V 86 Q 4 101 18 101 H 84 Q 77 96 77 86 Z g 8 R 16 20 48 22 3 i M 18 60 H 62 M 18 74 H 62 M 18 87 H 46 j
    norwegiankronesign Tkr 0 0 70 f
    nose M 49 4 C 47 30 10 48 5 70 C 2 86 16 93 28 84 M 49 4 C 51 30 88 48 93 70 C 96 86 82 93 70 84 C 62 94 36 94 28 84 s
    nosign O 50 50 46 s M 18 18 L 82 82 s
    note R 4 4 89 82 14 s M 54 86 V 62 Q 54 52 64 52 H 93 s
    note.text R 4 4 89 82 14 s M 20 26 H 77 M 20 43 H 77 M 20 60 H 54 t
    notequal M 4 20 H 64 M 4 52 H 64 M 50 4 L 18 68 s
    number M 32 4 L 20 92 M 68 4 L 56 92 M 10 30 H 84 M 4 64 H 78 s
    numbers T123 0 0 70 f
    octagon M 60.1 3.8 Q 69.1 3.8 75.5 10.2 L 89.8 24.5 Q 96.2 30.9 96.2 39.9 L 96.2 60.1 Q 96.2 69.1 89.8 75.5 L 75.5 89.8 Q 69.1 96.2 60.1 96.2 L 39.9 96.2 Q 30.9 96.2 24.5 89.8 L 10.2 75.5 Q 3.8 69.1 3.8 60.1 L 3.8 39.9 Q 3.8 30.9 10.2 24.5 L 24.5 10.2 Q 30.9 3.8 39.9 3.8 Z s
    opticaldisc O 50 50 46 s O 50 50 15 s O 50 50 4 f M 24 44 C 26 34 34 26 44 24 M 76 56 C 74 66 66 74 56 76 t
    opticaldiscdrive R 4 4 107 75 14 s M 20 40 H 95 s O 93 58 4.5 f
    opticid M 4 42 C 22 16 40 4 59.5 4 C 79 4 97 16 115 42 C 97 68 79 80 59.5 80 C 40 80 22 68 4 42 Z s O 59.5 42 20 s A 59.5 42 9 0 250 t
    option M 4 5 H 30 L 66 84 H 96 M 64 5 H 96 s
    oval E 63 47 59 43 s
    oval.portrait E 47 63 43 59 s
    oven R 4 4 94 76 12 s M 5 24 H 97 s R 20 36 62 32 6 s O 20 14 3.6 f O 32 14 3.6 f O 44 14 3.6 f
    pad.header R 4 4 89 82 14 s M 4 18 H 93 w 2
    paintbrush M 98 4 C 80 10 50 46 42 62 L 52 72 C 68 64 96 26 98 4 Z s M 36 66 C 26 64 18 72 18 82 C 18 92 12 98 4 100 C 18 110 46 110 48 88 C 48 82 46 76 44 74 Z s
    paintbrush.pointed =paintbrush
    paintpalette M 59 4 C 90 4 114 22 114 48 C 114 64 102 72 88 72 H 76 C 66 72 62 78 66 85 C 69 91 66 94 59 94 C 28 94 4 76 4 49 C 4 22 28 4 59 4 Z s O 34 36 7.5 f O 56 24 7.5 f O 80 30 7.5 f O 30 60 7.5 f
    paperclip M 74 38 L 42 72 C 35 80 26 80 21 75 C 15 69 16 61 23 54 L 60 15 C 69 5 80 5 86 12 C 93 20 92 31 83 41 L 36 90 C 26 101 14 103 8 95 C 1 87 3 74 11 65 L 48 26 s
    paperplane M 97 5 L 5 42 Q 3 45 7 47 L 38 58 L 50 94 Q 53 98 56 94 Z s M 40 58 L 95 7 s
    paragraphsign M 46 87 V 4 M 66 87 V 4 M 71 4 H 28 C 14 4 4 14 4 27 C 4 40 14 50 28 50 H 46 s
    parkingsign M 4 78 V 4 H 32 C 58 4 58 48 32 48 H 4 s
    party.popper M 30 42 L 5 112 L 76 86 C 70 64 52 46 30 42 Z M 20 72 L 48 97 M 14 92 L 28 105 s M 52 32 C 60 24 56 12 48 6 M 80 68 C 90 62 104 66 110 76 M 66 48 L 92 22 s O 74 10 5 f O 110 12 5 f O 112 44 5 f O 92 42 4 f
    party.popper.fill M 30 42 L 5 112 L 76 86 C 70 64 52 46 30 42 Z g 8 M 52 32 C 60 24 56 12 48 6 M 80 68 C 90 62 104 66 110 76 M 66 48 L 92 22 s O 74 10 5 f O 110 12 5 f O 112 44 5 f O 92 42 4 f
    pause R 4 4 11 75 4 s R 26 4 11 75 4 s
    pause.fill R 0 0 21 81 5 f R 39 0 21 81 5 f
    pawprint E 20 42 12 16 s E 42 20 13 16 s E 68 20 13 16 s E 90 42 12 16 s M 55 50 C 66 50 72 60 80 70 C 90 82 84 100 70 100 C 64 100 60 97 55 97 C 50 97 46 100 40 100 C 26 100 20 82 30 70 C 38 60 44 50 55 50 Z s
    pc R 4 4 40 89 9 s M 16 22 H 32 M 16 34 H 32 t O 24 76 4 f M 58 22 H 84 Q 91 22 91 29 V 62 Q 91 69 84 69 H 58 M 62 86 H 86 s
    pencil M 5 74 L 10 55 L 58 7 Q 62 3 66 7 L 72 13 Q 76 17 72 21 L 24 69 Z t M 49 16 L 63 30 t
    pencil.and.outline @pencil 24 0 77 80 M 62 88 C 50 100 24 100 14 88 C 2 76 2 56 12 44 t M 30 30 C 24 32 18 36 14 42 t
    pencil.and.ruler M 72 6 L 81 15 L 26 84 L 14 90 L 14 76 Z s M 4 24 L 18 6 L 81 86 L 67 104 Z h s M 28 20 L 20 30 M 41 36 L 31 48 M 54 53 L 46 63 M 67 70 L 57 82 t
    pencil.and.scribble @pencil 50 0 76 78 M 4 60 C 14 40 30 34 30 48 C 30 62 14 66 20 76 C 28 86 44 66 52 74 C 58 82 70 84 84 80 s
    pencil.line M 5 72 L 10 54 L 56 8 Q 60 4 64 8 L 69 13 Q 73 17 69 21 L 23 67 Z t M 48 16 L 61 29 t M 36 76 H 92 s
    pencil.slash @pencil 4 2 90 92 M 12 12 L 86 86 z 3 M 12 12 L 86 86 s
    pencil.tip M 31 4 C 36 4 38 10 54 54 C 62 74 50 88 31 88 C 12 88 0 74 8 54 C 24 10 26 4 31 4 Z M 6 62 H 56 s
    pencil.tip.crop.circle O 50 50 46 s M 24 88 L 42 36 Q 50 8 58 36 L 76 88 s M 44 32 H 56 L 50 12 Z f M 28 78 C 40 70 60 70 72 78 s
    pentagon M 42.7 5.3 Q 50 0 57.3 5.3 L 90.3 29.3 Q 97.6 34.5 94.8 43.1 L 82.2 81.9 Q 79.4 90.5 70.4 90.5 L 29.6 90.5 Q 20.6 90.5 17.8 81.9 L 5.2 43.1 Q 2.4 34.5 9.7 29.3 Z s
    percent O 22 23 18 s O 67 73 18 s M 70 6 L 19 90 s
    person E 42.5 24 18 20 s M 4.5 76 C 4.5 64 20 55.5 42.5 55.5 C 65 55.5 80.5 64 80.5 76 Q 80.5 86.5 70 86.5 H 15 Q 4.5 86.5 4.5 76 Z s
    person.2 E 42 30 16 18 s M 4 78 C 4 66 20 58 42 58 C 64 58 80 66 80 78 Q 80 88 70 88 H 14 Q 4 88 4 78 Z s E 98 34 14 16 s M 82 60 C 87 58 92 57 98 57 C 118 57 133 65 133 77 Q 133 88 123 88 H 92 s
    person.2.fill #1 E 42 27 20 22 f M 4 78 C 4 64 20 55 42 55 C 64 55 80 64 80 78 Q 80 88 70 88 H 14 Q 4 88 4 78 Z g 8 #2 E 99 31 18 20 f M 82 57 C 87 55 93 54 99 54 C 120 54 133 64 133 77 Q 133 88 123 88 H 93 C 97 76 93 66 82 57 Z g 8
    person.3 E 93.5 26 15 17 s M 58 78 C 58 65 72 56 93.5 56 C 115 56 129 65 129 78 Q 129 88 119 88 H 68 Q 58 88 58 78 Z s E 38 32 12 14 s M 45 88 H 13 Q 4 88 4 79 C 4 67 18 58 38 58 C 44 58 49 59 54 60 s E 149 32 12 14 s M 142 88 H 174 Q 183 88 183 79 C 183 67 169 58 149 58 C 143 58 138 59 133 60 s
    person.3.fill #1 E 93.5 23 19 21 f M 58 78 C 58 63 72 54 93.5 54 C 115 54 129 63 129 78 Q 129 88 119 88 H 68 Q 58 88 58 78 Z g 8 #2 E 38 30 16 18 f M 48 88 H 13 Q 4 88 4 79 C 4 66 18 56 38 56 C 44 56 50 57 55 58 C 46 66 44 78 48 88 Z g 8 E 149 30 16 18 f M 139 88 H 174 Q 183 88 183 79 C 183 66 169 56 149 56 C 143 56 137 57 132 58 C 141 66 143 78 139 88 Z g 8
    person.circle O 50 50 46 s @person 27 23 46 50
    person.circle.fill #2 O 50 50 50 f #1 i@person.fill 26 22 48 52
    person.crop.circle O 50 50 46 s E 50 39 14 16 s M 20 82 C 26 70 36 65 50 65 C 64 65 74 70 80 82 s
    person.crop.circle.fill #2a O 50 50 50 f #1w E 50 38 16.5 18.5 i M 20.5 79 C 26 69 36 63 50 63 C 64 63 74 69 79.5 79 C 72 88 62 92.5 50 92.5 C 38 92.5 28 88 20.5 79 Z i
    person.crop.rectangle R 4 4 107 83 14 s E 57.5 35 13 15 s M 28 84 C 32 68 42 60 57.5 60 C 73 60 83 68 87 84 s
    person.crop.rectangle.fill #2 R 0 0 115 91 18 f #1 E 57.5 35 15 17 i M 28 80 C 32 66 42 58 57.5 58 C 73 58 83 66 87 80 Q 87 82 85 82 H 30 Q 28 82 28 80 Z i
    person.crop.rectangle.stack @rectangle.stack 0 0 102 108 E 51 61 11 13 s M 26 101 C 30 88 38 82 51 82 C 64 82 72 88 76 101 s
    person.crop.square R 4 4 82 83 14 s E 45 36 13 15 s M 14 84 C 18 68 30 61 45 61 C 60 61 72 68 76 84 s
    person.crop.square.fill #2 R 0 0 90 91 18 f #1 E 45 36 15 17 i M 16 80 C 20 66 31 59 45 59 C 59 59 70 66 74 80 Q 74 82 72 82 H 18 Q 16 82 16 80 Z i
    person.fill E 42.5 23 21 23 f M 5 77 C 5 63 20 54.5 42.5 54.5 C 65 54.5 80 63 80 77 Q 80 86 70 86 H 15 Q 5 86 5 77 Z g 9
    person.text.rectangle R 4 4 107 83 14 s E 37 36 9 10 f M 20 66 C 20 56 27 51 37 51 C 47 51 54 56 54 66 Z g 2 M 68 31 H 95 M 68 46 H 95 M 68 61 H 84 t
    peruviansolessign TS/ 0 0 70 f
    pesetasign T₧ 0 0 70 f
    pesosign T₱ 0 0 70 f
    phone M 14 12 C 20 4 28 4 33 11 L 42 24 C 46 30 45 35 40 41 L 36 46 C 40 56 50 66 60 70 L 66 64 C 71 60 76 60 82 64 L 91 70 C 98 75 98 82 92 88 C 84 97 74 98 60 92 C 36 82 18 62 8 40 C 2 26 6 18 14 12 Z s
    phone.down M 8 26 C 20 10 44 4 66 4 C 88 4 112 10 124 26 C 130 34 128 42 124 46 Q 120 50 112 48 L 98 45 Q 90 43 90 36 V 28 C 76 24 56 24 42 28 V 36 Q 42 43 34 45 L 20 48 Q 12 50 8 46 C 4 42 2 34 8 26 Z s
    photo R 4.5 4.5 106 82 14 s O 35 32 9.5 f M 8 75 L 33 53 Q 38 48 43 53 L 55 64 L 77 43 Q 82 38 87 43 L 107 62 s
    photo.fill R 4.5 4.5 106 82 14 g 8 O 35 32 9.5 i M 10 76 L 33 55 Q 38 50 43 55 L 55 66 L 77 45 Q 82 40 87 45 L 105 62 V 70 Q 105 80 95 80 H 20 Q 10 80 10 76 Z i
    photo.on.rectangle @rectangle.on.rectangle 0 0 121 99 O 52 48 7.5 f M 32 84 L 54 66 Q 58 63 62 66 L 72 75 L 90 58 Q 94 54 98 58 L 114 73 t
    photo.on.rectangle.angled @rectangle.on.rectangle.angled 0 0 124 102 O 53 56 7 f M 34 88 L 56 72 Q 60 69 64 72 L 74 80 L 92 65 Q 96 61 100 65 L 117 79 t
    photo.stack @rectangle.stack 0 0 102 108 O 28 56 7.5 f M 8 92 L 32 73 Q 36 70 40 73 L 50 82 L 68 65 Q 72 62 76 65 L 94 80 t
    pi M 4 14 C 6 6 12 4 20 4 H 74 M 27 5 C 27 30 24 50 14 66 M 54 5 V 52 C 54 64 64 68 72 60 s
    pianokeys R 4 4 110 84 10 s M 31 50 V 88 M 59 50 V 88 M 87 50 V 88 s R 24 4 14 46 2 f R 52 4 14 46 2 f R 80 4 14 46 2 f
    pill M 52 14 C 64 2 78 2 87 9 C 94 18 94 32 82 44 L 44 82 C 32 94 18 94 9 87 C 2 78 2 64 14 52 Z s M 33 33 L 63 63 s
    pill.fill M 48 14 L 30 32 L 64 66 L 82 48 C 96 34 96 20 87 9 C 76 0 62 0 48 14 Z f M 25 37 L 59 71 L 48 82 C 34 96 20 96 9 87 C 0 76 0 62 14 48 Z f
    pills O 86 72 27 s M 69 54 L 103 90 s M 46 12 C 54 2 66 2 73 9 C 80 16 80 28 72 36 L 36 72 C 28 80 16 80 9 73 C 2 66 2 54 12 46 Z M 28 30 L 54 54 s
    pin M 16 5 H 60 M 24 6 L 27 42 Q 5 54 5 71 H 71 Q 71 54 49 42 L 52 6 M 38 72 V 110 s
    pin.fill M 16 5 H 60 s M 24 6 L 27 42 Q 5 54 5 71 H 71 Q 71 54 49 42 L 52 6 Z g 8 M 38 72 V 110 s
    pip M 52 84 H 18 Q 4 84 4 70 V 18 Q 4 4 18 4 H 94 Q 108 4 108 18 V 44 s R 64 56 62 46 9 f
    pip.enter @pip 0 0 126 102 M 24 22 L 50 46 M 26 48 H 52 V 22 s
    pip.exit @pip 0 0 126 102 M 50 48 L 24 23 M 23 47 V 21 H 49 s
    pip.fill R 0 0 112 88 16 f R 58 50 74 60 12 x R 64 56 62 46 9 f
    pip.swap @pip 0 0 126 102 M 22 30 H 60 M 36 18 L 22 30 L 36 42 s
    play M 5 11 Q 5 1 15 6 L 66 35 Q 74 41.5 66 48 L 15 77 Q 5 82 5 72 Z s
    play.rectangle.on.rectangle @rectangle.on.rectangle 0 0 121 99 @play.fill 61 44 27 31
    play.square.stack @square.stack 0 0 86 113 @play.fill 30 57 28 32
    play.tv @tv 0 0 122 98 @play.fill 47 24 32 36
    playpause M 5 11 Q 5 1 15 6 L 68 32 Q 75 37.5 68 43 L 15 69 Q 5 74 5 64 Z s M 94 5 V 70 M 120 5 V 70 s
    playpause.fill M 6 8 L 70 37.5 L 6 67 Z g 11 M 94 7 V 68 M 124 7 V 68 w 2
    plus M 40 4 L 40 77 M 4 40 L 77 40 s
    plus.rectangle.on.rectangle @rectangle.on.rectangle 0 0 121 99 M 72.5 43 V 76 M 56 59.5 H 89 s
    plus.square.on.square @square.on.square 0 0 103 102 M 65.5 48 V 82 M 48.5 65 H 82.5 s
    plus.viewfinder @viewfinder 0 0 96 96 M 48 28 V 68 M 28 48 H 68 s
    plusminus M 29 4 V 54 M 4 29 H 54 M 4 77 H 54 s
    polishzlotysign Tzł 0 0 70 f
    popcorn M 12 46 L 22 110 Q 24 119 32 119 H 57 Q 65 119 67 110 L 77 46 s M 34 48 L 38 118 M 55 48 L 51 118 s M 8 46 C 0 38 6 26 16 28 C 14 14 30 8 36 18 C 40 2 60 4 60 18 C 72 12 80 26 72 32 C 84 32 86 46 76 46 Z s
    popcorn.fill M 10 54 L 20 110 Q 22 121 32 121 H 33 L 27 54 Z g 3 M 36 54 L 40 121 H 49 L 53 54 Z g 3 M 79 54 L 69 110 Q 67 121 57 121 H 56 L 62 54 Z g 3 M 8 46 C 0 38 6 26 16 28 C 14 14 30 8 36 18 C 40 2 60 4 60 18 C 72 12 80 26 72 32 C 84 32 86 46 76 46 Z g 6
    power M 50 4 V 46 s A 50 54 45 -53 233 s
    powercord M 30 4 V 20 M 62 4 V 20 M 14 22 H 78 V 34 C 78 50 66 58 46 58 C 26 58 14 50 14 34 Z M 46 58 V 66 C 46 86 115 88 115 62 V 10 s
    poweroff O 50 50 45 s
    poweron M 4 4 V 90 s
    poweroutlet.type.a R 4 4 97 76 13 s M 38 28 V 56 M 67 28 V 56 s
    poweroutlet.type.b R 4 4 85 82 13 s M 32 24 V 42 M 61 24 V 42 s A 46.5 62 9 180 360 s M 37.5 62 V 70 H 55.5 V 62 s
    powerplug M 42 8 H 66 Q 84 8 84 38 Q 84 68 66 68 H 42 Q 34 68 34 60 V 16 Q 34 8 42 8 Z M 4 38 H 34 M 84 24 H 118 M 84 52 H 118 s
    powersleep M 42 6 C 18 10 4 30 5 52 C 7 78 26 95 50 95 C 74 95 92 78 95 56 C 84 64 70 66 58 60 C 40 52 34 30 42 6 Z s
    printer M 26 84 H 15 Q 4 84 4 73 V 45 Q 4 32 17 32 H 93 Q 106 32 106 45 V 73 Q 106 84 95 84 H 84 s M 26 32 V 16 Q 26 4 38 4 H 72 Q 84 4 84 16 V 32 s R 26 62 58 39 7 s O 88 48 4.5 f
    purchased O 35.5 35.5 31.5 s M 22 36 L 32 47 L 50 24 s M 10 76 H 61 M 20 89 H 51 s
    puzzlepiece M 4 30 Q 4 18 16 18 H 46 C 38 8 44 4 56 4 C 68 4 74 8 66 18 H 94 Q 106 18 106 30 V 44 C 122 36 140 40 140 54 C 140 68 122 72 106 64 V 78 Q 106 90 94 90 H 70 C 76 78 70 72 56 72 C 42 72 36 78 42 90 H 16 Q 4 90 4 78 V 64 C 18 70 28 66 28 54 C 28 42 18 38 4 44 Z s
    puzzlepiece.extension M 30 24 V 16 Q 30 4 42 4 H 54 M 30 24 C 24 20 4 18 4 34 C 4 50 24 48 30 44 V 78 Q 30 90 42 90 H 58 C 52 78 56 68 68 68 C 80 68 84 78 78 90 H 96 Q 108 90 108 78 V 60 C 114 64 116 60 116 50 C 116 40 112 38 108 42 V 16 Q 108 4 96 4 H 80 C 84 16 80 24 68 24 C 56 24 50 16 54 4 s
    puzzlepiece.extension.fill M 30 24 V 16 Q 30 4 42 4 H 54 C 50 16 56 24 68 24 C 80 24 84 16 80 4 H 96 Q 108 4 108 16 V 42 C 112 38 116 40 116 50 C 116 60 112 62 108 58 V 78 Q 108 90 96 90 H 78 C 84 78 80 68 68 68 C 56 68 52 78 58 90 H 42 Q 30 90 30 78 V 44 C 24 48 4 50 4 34 C 4 18 24 20 30 24 Z g 4
    qrcode R 4 4 30 30 5 s R 56 4 30 30 5 s R 4 56 30 30 5 s R 14.5 14.5 9 9 1 f R 66.5 14.5 9 9 1 f R 14.5 66.5 9 9 1 f R 52 52 10 10 1 f R 66 66 10 10 1 f R 80 52 10 10 1 f R 52 80 10 10 1 f R 80 80 10 10 1 f
    qrcode.viewfinder @viewfinder 0 0 96 96 R 22 22 20 20 3 t R 54 22 20 20 3 t R 22 54 20 20 3 t R 51 51 8 8 1 f R 68 51 8 8 1 f R 59 59 9 9 1 f R 51 68 8 8 1 f R 68 68 8 8 1 f R 29 29 6 6 1 f R 61 29 6 6 1 f R 29 61 6 6 1 f
    questionmark M 4 25 C 4 10 13 4 26 4 C 40 4 49 12 49 25 C 49 44 26 43 26 64 s O 26 87 7.2 f
    quote.bubble @bubble 0 0 108 101 @quote.opening 30 32 48 31
    quote.closing =quote.opening >>
    quote.opening M 42 6 C 18 12 6 26 6 46 Q 6 62 22 62 Q 38 62 38 48 Q 38 34 24 34 C 22 34 20 34.5 18 35 C 20 22 30 14 42 6 Z g 4 M 100 6 C 76 12 64 26 64 46 Q 64 62 80 62 Q 96 62 96 48 Q 96 34 82 34 C 80 34 78 34.5 76 35 C 78 22 88 14 100 6 Z g 4
    r.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TR 56.5 40 34 f
    r.joystick O 50 50 46 s O 50 50 30 t TR 50 50 26 f
    r.joystick.press.down M 50.5 0 V 1 s O 50.5 61 46 s O 50.5 61 30 t TR 50.5 61 26 f M 40 5 H 61 L 50.5 20 Z h g 2
    r.joystick.tilt.down O 61 56 40 s O 61 65 27 t TR 61 65 24 f M 61 118 L 52 105 70 105 Z g 3
    r.joystick.tilt.left O 66 61 40 s O 57 61 27 t TR 57 61 24 f M 4 61 L 17 52 17 70 Z g 3
    r.joystick.tilt.right O 56 61 40 s O 65 61 27 t TR 65 61 24 f M 118 61 L 105 70 105 52 Z g 3
    r.joystick.tilt.up O 61 66 40 s O 61 57 27 t TR 61 57 24 f M 61 4 L 70 17 52 17 Z g 3
    r.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TR 57.5 43 36 f
    r1.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TR1 56.5 40 34 f
    r1.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TR1 57.5 43 36 f
    r2.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TR2 56.5 45 34 f
    r2.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TR2 57.5 47 36 f
    radio R 4 32 107 76 13 s O 80 72 20 s M 18 50 H 44 M 18 66 H 44 M 18 82 H 44 t M 22 30 L 92 4 s
    rays M 53 25 53 4 M 72.8 33.2 87.6 18.4 M 81 53 102 53 M 72.8 72.8 87.6 87.6 M 53 81 53 102 M 33.2 72.8 18.4 87.6 M 25 53 4 53 M 33.2 33.2 18.4 18.4 s
    rb.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TRB 56.5 40 34 f
    rb.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TRB 57.5 43 36 f
    receipt M 4 10 L 12 4 L 22 11 L 31 4 L 41 11 L 51 4 L 60 11 L 70 4 L 78 10 V 96 L 70 102 L 60 95 L 51 102 L 41 95 L 31 102 L 22 95 L 12 102 L 4 96 Z s M 22 34 H 60 M 22 52 H 60 M 22 70 H 46 t
    record.circle O 50 50 46 s O 50 50 26 f
    record.circle.fill #2 O 50 50 50 f #1 O 50 50 38 j O 50 50 27 i
    recordingtape O 32 32 28 s O 113 32 28 s M 32 60 H 113 s O 32 32 8 s O 113 32 8 s
    rectangle R 4 4 107 83 14 s
    rectangle.2.swap R 4 4 56 72 10 s R 72 36 56 72 10 s M 84 12 C 100 10 112 16 114 24 s
    rectangle.3.group R 4 4 74 82 12 s R 92 4 41 33 9 s R 92 52 41 33 9 s
    rectangle.and.pencil.and.ellipsis M 74 84 H 18 Q 4 84 4 70 V 30 Q 4 16 18 16 H 92 M 130 56 V 70 Q 130 84 116 84 H 110 s O 24 50 5.5 f O 42 50 5.5 f O 60 50 5.5 f @pencil 70 0 70 72
    rectangle.bottomhalf.filled R 4 4 107 83 14 s M 4 45.5 V 73 Q 4 87 18 87 H 97 Q 111 87 111 73 V 45.5 Z f
    rectangle.bottomhalf.inset.filled R 4 4 107 83 14 s M 4 45.5 V 73 Q 4 87 18 87 H 97 Q 111 87 111 73 V 45.5 Z f
    rectangle.compress.vertical M 52.5 4 V 34 M 38 22 L 52.5 36 L 67 22 M 52.5 117 V 87 M 38 99 L 52.5 85 L 67 99 M 4 50 H 101 M 4 71 H 101 s
    rectangle.dashed M 4 26 V 18 Q 4 4 18 4 H 26 M 42 4 H 73 M 89 4 H 97 Q 111 4 111 18 V 26 M 111 38 V 52 M 111 64 V 72 Q 111 86 97 86 H 89 M 73 86 H 42 M 26 86 H 18 Q 4 86 4 72 V 64 M 4 52 V 38 s $ 30 24 55 42
    rectangle.expand.vertical M 55 34 V 5 M 40 19 L 55 4 L 70 19 M 55 82 V 111 M 40 97 L 55 112 L 70 97 s R 4 44 102 28 7 s
    rectangle.fill.on.rectangle.fill M 22 66 H 17 Q 4 66 4 53 V 17 Q 4 4 17 4 H 79 Q 92 4 92 16 H 41 Q 22 16 22 37 Z g 8 R 32 28 85 67 13 g 8
    rectangle.grid.1x2 R 4 4 97 34 8 s R 4 52 97 34 8 s
    rectangle.grid.1x3 R 4 4 97 20 6 s R 4 36 97 20 6 s R 4 68 97 20 6 s
    rectangle.grid.2x2 R 4 4 44 34 7 s R 61 4 44 34 7 s R 4 52 44 34 7 s R 61 52 44 34 7 s
    rectangle.grid.3x1 R 4 4 20 86 6 s R 38 4 20 86 6 s R 72 4 20 86 6 s
    rectangle.grid.3x2 R 4 4 23 34 6 s R 41 4 23 34 6 s R 78 4 23 34 6 s R 4 52 23 34 6 s R 41 52 23 34 6 s R 78 52 23 34 6 s
    rectangle.leadinghalf.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.leadinghalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.lefthalf.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.lefthalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.on.rectangle M 24 74 H 17 Q 4 74 4 61 V 17 Q 4 4 17 4 H 79 Q 92 4 92 17 V 20 s R 28 24 89 71 13 h s $ 45 36 55 48
    rectangle.on.rectangle.angled M 22 68 L 15 66 Q 4 62 7 50 L 17 15 Q 21 2 33 5 L 92 20 Q 103 23 102 34 s R 30 34 90 64 13 h s $ 46 46 58 42
    rectangle.portrait R 4 4 74 97 14 s
    rectangle.portrait.and.arrow.forward =rectangle.portrait.and.arrow.right
    rectangle.portrait.and.arrow.left =rectangle.portrait.and.arrow.right |
    rectangle.portrait.and.arrow.right M 60 30 V 18 Q 60 4 46 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 46 Q 60 101 60 87 V 75 M 34 52.5 H 108 M 90 34 L 109 52.5 L 90 71 s
    rectangle.portrait.bottomhalf.filled R 4 4 74 97 14 s M 4 52.5 V 87 Q 4 101 18 101 H 64 Q 78 101 78 87 V 52.5 Z f
    rectangle.portrait.bottomhalf.inset.filled R 4 4 74 97 14 s M 4 52.5 V 87 Q 4 101 18 101 H 64 Q 78 101 78 87 V 52.5 Z f
    rectangle.portrait.leadinghalf.inset.filled R 4 4 74 97 14 s M 41 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 41 Z f
    rectangle.portrait.lefthalf.filled R 4 4 74 97 14 s M 41 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 41 Z f
    rectangle.portrait.lefthalf.inset.filled R 4 4 74 97 14 s M 41 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 41 Z f
    rectangle.portrait.righthalf.filled R 4 4 74 97 14 s M 41 4 H 64 Q 78 4 78 18 V 87 Q 78 101 64 101 H 41 Z f
    rectangle.portrait.righthalf.inset.filled R 4 4 74 97 14 s M 41 4 H 64 Q 78 4 78 18 V 87 Q 78 101 64 101 H 41 Z f
    rectangle.portrait.tophalf.filled R 4 4 74 97 14 s M 4 52.5 V 18 Q 4 4 18 4 H 64 Q 78 4 78 18 V 52.5 Z f
    rectangle.portrait.tophalf.inset.filled R 4 4 74 97 14 s M 4 52.5 V 18 Q 4 4 18 4 H 64 Q 78 4 78 18 V 52.5 Z f
    rectangle.portrait.trailinghalf.inset.filled R 4 4 74 97 14 s M 41 4 H 64 Q 78 4 78 18 V 87 Q 78 101 64 101 H 41 Z f
    rectangle.righthalf.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.righthalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.split.1x2 R 4 4 107 82 14 s M 4 45 H 111 s
    rectangle.split.2x1 R 4 4 107 82 14 s M 57.5 4 V 86 s
    rectangle.split.2x2 R 4 4 107 82 14 s M 57.5 4 V 86 M 4 45 H 111 s
    rectangle.split.3x1 R 4 4 107 82 14 s M 39 4 V 86 M 76 4 V 86 s
    rectangle.split.3x3 R 4 4 107 82 14 s M 39 4 V 86 M 76 4 V 86 M 4 31 H 111 M 4 59 H 111 s
    rectangle.stack R 4 34 94 70 13 s M 12 20 H 90 M 22 5 H 80 s $ 22 46 58 46
    rectangle.tophalf.filled R 4 4 107 83 14 s M 4 45.5 V 18 Q 4 4 18 4 H 97 Q 111 4 111 18 V 45.5 Z f
    rectangle.tophalf.inset.filled R 4 4 107 83 14 s M 4 45.5 V 18 Q 4 4 18 4 H 97 Q 111 4 111 18 V 45.5 Z f
    rectangle.trailinghalf.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.trailinghalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    refrigerator R 4 4 62 108 12 s M 5 42 H 65 M 18 20 V 30 M 18 54 V 74 s
    repeat M 5 42 V 36 Q 5 20 21 20 H 74 M 99 46 V 52 Q 99 68 83 68 H 30 s M 72 4 L 96 20 L 72 36 Z g 4 M 32 52 L 8 68 L 32 84 Z g 4
    repeat.1 M 5 42 V 36 Q 5 20 21 20 H 74 M 30 70 H 66 s M 72 4 L 98 20 L 72 36 Z g 4 M 32 54 L 8 70 L 32 86 Z g 4 T1 92 64 30 f
    restart M 28 15 H 54 Q 70 15 70 31 V 62 Q 70 78 54 78 H 21 Q 5 78 5 62 V 42 s M 30 1 L 6 15 L 30 29 Z g 3
    restart.circle @circle 0 0 100 100 @restart 29 26 42 46
    return M 99 4 V 34 Q 99 50 83 50 H 6 M 36 20 L 5 50 L 36 80 s
    return.left =return
    return.right =return |
    richtext.page R 4 4 74 97 14 s R 18 20 22 22 4 t M 50 24 H 62 M 50 38 H 62 M 20 60 H 62 M 20 78 H 62 t
    right =chevron.right
    rosette O 39 40 35 s O 39 40 17 t M 18 70 L 14 104 L 39 90 L 64 104 L 60 70 s
    rt.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TRT 56.5 45 34 f
    rt.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TRT 57.5 47 36 f
    rublesign T₽ 0 0 70 f
    ruler R 4 4 111 45 8 s M 20 4 V 18 M 36 4 V 26 M 52 4 V 18 M 68 4 V 26 M 84 4 V 18 M 100 4 V 26 s
    rupeesign T₨ 0 0 70 f
    safari O 50 50 46 s M 73 27 L 57 57 L 43 43 Z f M 27 73 L 43 43 L 57 57 Z s
    safari.fill O 50 50 50 f M 75 25 L 57 57 L 43 43 Z i M 25 75 L 43 43 L 57 57 Z k 0.8
    sailboat M 54 4 V 96 M 54 8 C 82 24 98 58 100 96 H 54 M 44 30 C 38 60 24 82 8 96 H 44 Z M 4 110 H 103 L 90 131 H 20 Z s
    scanner R 4 50 107 36 11 s M 10 44 L 100 5 s M 20 70 H 60 s O 94 69 4.5 f
    scissors O 22 20 17 s O 22 76 17 s M 36 30 L 120 82 M 36 66 L 120 14 s
    scooter O 20 84 14 s O 110 84 14 s M 34 84 H 96 C 96 60 104 50 110 46 L 96 5 H 80 s
    scope O 59.5 59.5 42 s M 59.5 4 V 38 M 59.5 81 V 115 M 4 59.5 H 38 M 81 59.5 H 115 s
    screwdriver M 120 4 L 112 4 L 84 30 L 94 40 L 120 12 Z s M 88 36 L 62 62 M 50 56 L 68 74 L 30 112 C 20 122 2 104 12 94 Z s
    scribble M 4 34 C 20 4 44 -2 44 12 C 44 32 12 54 18 68 C 24 84 70 14 82 28 C 92 42 42 72 50 82 C 60 92 78 62 95 58 s
    scribble.variable M 4 34 C 20 4 44 -2 44 12 C 44 32 12 54 18 68 C 24 84 70 14 82 28 C 92 42 42 72 50 82 C 60 92 78 62 100 58 w 1.5
    scroll M 24 18 C 24 9 30 4 37 4 H 86 C 95 4 100 10 100 18 V 24 Q 100 30 94 30 H 74 V 84 C 74 94 68 100 60 100 H 18 C 9 100 4 94 4 86 V 80 Q 4 74 10 74 H 24 Z M 74 30 V 18 C 74 10 78 4 86 4 M 24 74 H 40 Q 46 74 46 80 V 86 C 46 95 52 100 60 100 s M 38 24 H 60 M 38 42 H 60 M 38 58 H 60 t
    seal M 41.8 12.4 C 47.3 1 64.7 1 70.2 12.4 C 81.3 6.4 95.4 16.6 93.1 29.1 C 105.6 30.7 111 47.3 101.8 56 C 111 64.7 105.6 81.3 93.1 82.9 C 95.4 95.4 81.3 105.6 70.2 99.6 C 64.7 111 47.3 111 41.8 99.6 C 30.7 105.6 16.6 95.4 18.9 82.9 C 6.4 81.3 1 64.7 10.2 56 C 1 47.3 6.4 30.7 18.9 29.1 C 16.6 16.6 30.7 6.4 41.8 12.4 Z s
    selection.pin.in.out M 40 4 V 32 M 28 20 L 40 33 L 52 20 M 40 123 V 95 M 28 107 L 40 94 L 52 107 s R 4 44 72 39 8 s
    server.rack R 4 4 107 24 7 s R 4 33 107 24 7 s R 4 62 107 24 7 s O 94 16 3.6 f O 94 45 3.6 f O 94 74 3.6 f M 16 16 H 40 M 16 45 H 40 M 16 74 H 40 t
    shadow O 33 42 29 s A 33 42 29 0 1 s M 10 70 H 62 w 0.9
    shekelsign T₪ 0 0 70 f
    shield M 40.5 4 C 32 12 18 16 8 17 Q 4 18 4 22 V 52 C 4 74 18 86 40.5 95 C 63 86 77 74 77 52 V 22 Q 77 18 73 17 C 63 16 49 12 40.5 4 Z s
    shield.lefthalf.filled @shield 0 0 81 99 M 40.5 4 C 32 12 18 16 8 17 Q 4 18 4 22 V 52 C 4 74 18 86 40.5 95 Z f
    shield.pattern.checkered @shield 0 0 81 99 M 40.5 4 C 32 12 18 16 8 17 Q 4 18 4 22 V 48 H 40.5 Z f M 40.5 48 H 77 V 52 C 77 74 63 86 40.5 95 Z f
    shield.righthalf.filled =shield.lefthalf.filled |
    shift M 52.5 4 L 98 48 Q 102 53 95 53 H 76 V 78 Q 76 86 68 86 H 37 Q 29 86 29 78 V 53 H 10 Q 3 53 7 48 Z s
    shippingbox M 48 5 Q 49.5 4 51 5 L 91 23 Q 95 25 95 29 V 75 Q 95 79 91 81 L 53 102 Q 49.5 104 46 102 L 8 81 Q 4 79 4 75 V 29 Q 4 25 8 23 Z s M 6 26 L 49.5 48 L 93 26 M 49.5 48 V 102 M 27 14 L 71 37 s
    shippingbox.fill M 49.5 4 L 92 23 L 74 32 L 30 11 Z g 4 M 24 14 L 68 35 L 49.5 44 L 7 23 Z g 4 M 3 31 L 46 52 V 104 L 8 83 Q 3 80 3 75 Z g 4 M 96 31 L 53 52 V 104 L 91 83 Q 96 80 96 75 Z g 4
    shoe M 4 14 V 62 H 128 C 128 44 104 44 84 32 L 62 6 C 50 20 20 22 4 14 Z M 4 48 H 128 M 70 24 L 62 32 M 80 34 L 72 42 s
    shower M 18 100 V 24 C 18 0 56 0 58 22 M 34 42 C 34 14 84 14 84 42 Z s M 42 56 V 62 M 59 56 V 62 M 76 56 V 62 M 42 76 V 82 M 59 76 V 82 M 76 76 V 82 s
    shuffle M 5 18 H 20 C 46 18 54 71 80 71 H 92 M 5 71 H 20 C 30 71 36 64 42 54 M 58 35 C 64 25 70 18 80 18 H 92 s M 90 2 L 112 18 L 90 34 Z g 2 M 90 55 L 112 71 L 90 87 Z g 2
    sidebar.leading =sidebar.left
    sidebar.left R 4 4 107 82 14 s M 42 4 V 86 s M 15 21 H 31 M 15 34 H 31 M 15 47 H 31 t
    sidebar.right =sidebar.left |
    sidebar.squares.left R 4 4 107 82 14 s M 42 4 V 86 s R 16 17 14 14 3 t R 16 40 14 14 3 t
    sidebar.squares.right =sidebar.squares.left |
    sidebar.trailing =sidebar.right
    signature M 4 102 H 143 s M 12 78 L 30 60 M 12 60 L 30 78 t M 40 78 C 60 68 92 38 86 14 C 82 2 70 4 66 18 C 60 40 58 76 70 78 C 78 80 84 60 92 54 C 98 50 94 72 102 72 C 110 72 112 56 120 56 C 126 56 124 72 134 70 t
    singaporedollarsign TS$ 0 0 70 f
    sink M 4 62 H 97 C 97 84 82 92 50.5 92 C 19 92 4 84 4 62 Z M 50 60 V 14 C 50 0 74 0 74 16 V 22 M 22 60 V 44 M 14 42 H 32 s
    siri O 50 50 46 s M 14 56 C 30 40 36 66 50 50 C 64 34 70 60 86 44 s
    slash.circle =nosign
    slash.circle.fill O 50 50 50 f M 26 74 L 74 26 k 1
    sleep O 50 50 46 s M 50 8 V 50 L 22 82 t A 50 50 30 -90 90 t
    slider.horizontal.2.square R 4 4 82 83 14 s M 20 32 H 48 M 66 32 H 71 M 20 59 H 25 M 43 59 H 71 t O 57 32 7 t O 34 59 7 t
    slider.horizontal.3 M 4 12 H 62 M 86 12 H 95 M 4 41.5 H 13 M 37 41.5 H 95 M 4 71 H 62 M 86 71 H 95 s O 74 12 9 s O 25 41.5 9 s O 74 71 9 s
    slider.horizontal.below.rectangle R 4 4 85 58 12 s M 4 86 H 50 M 70 86 H 89 s O 60 86 9 s
    slider.vertical.3 M 12 4 V 24 M 12 48 V 82 M 44.5 4 V 50 M 44.5 74 V 82 M 77 4 V 14 M 77 38 V 82 s O 12 36 9 s O 44.5 62 9 s O 77 26 9 s
    slowmo M 88 54 104 54 M 86.8 62.8 102.3 66.9 M 83.4 71 97.3 79 M 78 78 89.4 89.4 M 71 83.4 79 97.3 M 62.8 86.8 66.9 102.3 M 54 88 54 104 M 45.2 86.8 41.1 102.3 M 37 83.4 29 97.3 M 30 78 18.6 89.4 M 24.6 71 10.7 79 M 21.2 62.8 5.7 66.9 M 20 54 4 54 M 21.2 45.2 5.7 41.1 M 24.6 37 10.7 29 M 30 30 18.6 18.6 M 37 24.6 29 10.7 M 45.2 21.2 41.1 5.7 M 54 20 54 4 M 62.8 21.2 66.9 5.7 M 71 24.6 79 10.7 M 78 30 89.4 18.6 M 83.4 37 97.3 29 M 86.8 45.2 102.3 41.1 t O 54 54 22 s
    smallcircle.filled.circle O 50 50 46 s O 50 50 17 f
    smallcircle.filled.circle.fill O 50 50 50 f O 50 50 18 i
    smoke M 29 73 C 14 73 4 64 4 52 C 4 41 12 33 23 32 C 26 15 38 4 54 4 C 69 4 81 13 85 27 C 100 26 113 36 113 50 C 113 64 103 73 88 73 Z s M 40 82 H 78 s
    snowflake M 43.5 50 43.5 4 M 30.3 23 43.5 26 56.7 23 M 43.5 50 83.3 27 M 60.3 25.1 64.3 38 73.4 47.9 M 43.5 50 83.3 73 M 73.4 52.1 64.3 62 60.3 74.9 M 43.5 50 43.5 96 M 56.7 77 43.5 74 30.3 77 M 43.5 50 3.7 73 M 26.7 74.9 22.7 62 13.6 52.1 M 43.5 50 3.7 27 M 13.6 47.9 22.7 38 26.7 25.1 s
    soccerball O 50 50 46 s M 50 32 L 68 45 L 61 66 H 39 L 32 45 Z g 4 M 50 32 V 14 M 68 45 L 86 38 M 61 66 L 72 82 M 39 66 L 28 82 M 32 45 L 14 38 t
    sofa M 18 34 V 20 Q 18 4 34 4 H 117 Q 133 4 133 20 V 34 M 42 48 V 56 H 109 V 48 C 109 28 146 28 146 48 V 64 Q 146 72 138 72 H 13 Q 5 72 5 64 V 48 C 5 28 42 28 42 48 Z M 20 72 V 82 M 131 72 V 82 s
    sos TSOS 0 0 70 f
    space M 4 4 V 20 Q 4 27 11 27 H 108 Q 115 27 115 20 V 4 s
    sparkle M 48 4 C 51 32 64 45 92 48 C 64 51 51 64 48 92 C 45 64 32 51 4 48 C 32 45 45 32 48 4 Z s
    sparkle.small M 50 2 C 54.8 35.6 64.4 45.2 98 50 C 64.4 54.8 54.8 64.4 50 98 C 45.2 64.4 35.6 54.8 2 50 C 35.6 45.2 45.2 35.6 50 2 Z g 6
    sparkles M 34 26 C 37.2 48.4 43.6 54.8 66 58 C 43.6 61.2 37.2 67.6 34 90 C 30.8 67.6 24.4 61.2 2 58 C 24.4 54.8 30.8 48.4 34 26 Z s M 74 0 C 75.4 9.8 78.2 12.6 88 14 C 78.2 15.4 75.4 18.2 74 28 C 72.6 18.2 69.8 15.4 60 14 C 69.8 12.6 72.6 9.8 74 0 Z g 4 M 70 82 C 71.4 91.8 74.2 94.6 84 96 C 74.2 97.4 71.4 100.2 70 110 C 68.6 100.2 65.8 97.4 56 96 C 65.8 94.6 68.6 91.8 70 82 Z g 4
    speaker M 5 34 Q 5 28 12 28 H 24 L 46 8 Q 55 1 55 12 V 75 Q 55 86 46 79 L 24 59 H 12 Q 5 59 5 53 Z s
    speaker.wave.1 @speaker 0 0 60 86 %1/1 A 50 43 31 -38 38 s
    speaker.wave.1.fill @speaker.fill 0 0 60 86 %1/1 A 50 43 31 -38 38 s
    speaker.wave.2 @speaker 0 0 60 86 %1/2 A 50 43 31 -38 38 s %2/2 A 50 43 54 -42 42 s
    speaker.wave.2.fill @speaker.fill 0 0 60 86 %1/2 A 50 43 31 -38 38 s %2/2 A 50 43 54 -42 42 s
    speaker.wave.3 @speaker 0 3.5 60 86 %1/3 A 50 46.5 31 -38 38 s %2/3 A 50 46.5 54 -42 42 s %3/3 A 50 46.5 77 -37 37 s
    speaker.wave.3.fill @speaker.fill 0 3.5 60 86 %1/3 A 50 46.5 31 -38 38 s %2/3 A 50 46.5 54 -42 42 s %3/3 A 50 46.5 77 -37 37 s
    spigot M 4 46 H 30 L 42 56 H 56 L 66 46 H 76 C 104 46 114 62 114 78 V 90 H 92 V 84 C 92 76 86 72 76 72 H 30 L 24 78 H 4 Z M 48 54 V 24 M 26 8 H 70 C 74 24 22 24 26 8 Z s
    sprinkler.and.droplets M 24 92 H 64 M 44 90 V 62 M 30 60 H 58 V 48 H 30 Z s M 12 50 L 4 46 M 20 30 L 12 20 M 44 22 V 8 M 68 30 L 76 20 M 76 50 L 84 46 s
    square R 4 4 82 83 14 s
    square.and.arrow.down M 27 32 H 18 Q 4.5 32 4.5 45 V 87 Q 4.5 100 18 100 H 69 Q 82.5 100 82.5 87 V 45 Q 82.5 32 69 32 H 60 s M 43.5 4 V 68 M 25 50 L 43.5 69 L 62 50 s
    square.and.arrow.down.fill M 18 28 Q 4.5 28 4.5 41 V 87 Q 4.5 100 18 100 H 69 Q 82.5 100 82.5 87 V 41 Q 82.5 28 69 28 Z g 8 M 43.5 20 V 66 M 25 48 L 43.5 67 L 62 48 k 1 M 43.5 4 V 22 s
    square.and.arrow.down.on.square @square.and.arrow.down 0 0 87 104 M 28 121 H 92 Q 103 121 103 110 V 48 s
    square.and.arrow.up M 27 39 H 18 Q 4.5 39 4.5 52 V 93 Q 4.5 106.5 18 106.5 H 69 Q 82.5 106.5 82.5 93 V 52 Q 82.5 39 69 39 H 60 s M 43.5 68 V 5 M 25 23 L 43.5 4.5 L 62 23 s
    square.and.arrow.up.fill M 34 35 H 18 Q 4.5 35 4.5 48 V 93 Q 4.5 106.5 18 106.5 H 69 Q 82.5 106.5 82.5 93 V 48 Q 82.5 35 69 35 H 53 V 68 C 53 80 34 80 34 68 Z g 8 M 43.5 68 V 5 M 25 23 L 43.5 4.5 L 62 23 s
    square.and.arrow.up.on.square @square.and.arrow.up 0 0 87 110 M 28 127 H 92 Q 103 127 103 116 V 54 s
    square.and.pencil M 58 14 H 20 Q 4.5 14 4.5 30 V 78 Q 4.5 93.5 20 93.5 H 68 Q 84 93.5 84 78 V 42 s M 38 60 L 42 46 L 82 6 L 91 15 L 51 55 Z t
    square.bottomhalf.filled R 4 4 82 83 14 s M 4 45.5 V 73 Q 4 87 18 87 H 72 Q 86 87 86 73 V 45.5 Z f
    square.dashed M 4 22 V 16 Q 4 4 16 4 H 22 M 36 4 H 54 M 68 4 H 74 Q 86 4 86 16 V 22 M 86 36 V 54 M 86 68 V 74 Q 86 86 74 86 H 68 M 54 86 H 36 M 22 86 H 16 Q 4 86 4 74 V 68 M 4 54 V 36 s $ 22 22 46 46
    square.grid.2x2 R 4 4 33 33 7 s R 53 4 33 33 7 s R 4 53 33 33 7 s R 53 53 33 33 7 s
    square.grid.3x2 R 4 4 22 22 4 s R 44 4 22 22 4 s R 84 4 22 22 4 s R 4 46 22 22 4 s R 44 46 22 22 4 s R 84 46 22 22 4 s
    square.grid.3x3 R 4 4 18 18 4 s R 39 4 18 18 4 s R 74 4 18 18 4 s R 4 38 18 18 4 s R 39 38 18 18 4 s R 74 38 18 18 4 s R 4 72 18 18 4 s R 39 72 18 18 4 s R 74 72 18 18 4 s
    square.grid.3x3.bottomleft.filled @square.grid.3x3 0 0 96 94 R 4 72 18 18 4 f
    square.grid.3x3.bottommiddle.filled @square.grid.3x3 0 0 96 94 R 39 72 18 18 4 f
    square.grid.3x3.bottomright.filled @square.grid.3x3 0 0 96 94 R 74 72 18 18 4 f
    square.grid.3x3.middle.filled @square.grid.3x3 0 0 96 94 R 39 38 18 18 4 f
    square.grid.3x3.middleleft.filled @square.grid.3x3 0 0 96 94 R 4 38 18 18 4 f
    square.grid.3x3.middleright.filled @square.grid.3x3 0 0 96 94 R 74 38 18 18 4 f
    square.grid.3x3.topleft.filled @square.grid.3x3 0 0 96 94 R 4 4 18 18 4 f
    square.grid.3x3.topmiddle.filled @square.grid.3x3 0 0 96 94 R 39 4 18 18 4 f
    square.grid.3x3.topright.filled @square.grid.3x3 0 0 96 94 R 74 4 18 18 4 f
    square.lefthalf.filled R 4 4 82 83 14 s M 45 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 45 Z f
    square.on.circle O 40 40 36 s R 36 36 66 66 13 h s
    square.on.square M 28 74 H 17 Q 4 74 4 61 V 17 Q 4 4 17 4 H 61 Q 74 4 74 17 V 28 s R 32 32 67 66 13 h s $ 45 45 41 40
    square.righthalf.filled R 4 4 82 83 14 s M 45 4 H 72 Q 86 4 86 18 V 73 Q 86 87 72 87 H 45 Z f
    square.split.1x2 R 4 4 82 82 14 s M 4 45 H 86 s
    square.split.2x1 R 4 4 82 82 14 s M 45 4 V 86 s
    square.split.2x2 R 4 4 82 82 14 s M 45 4 V 86 M 4 45 H 86 s
    square.stack R 4 37 78 72 13 s M 11 21 H 75 M 19 5 H 67 s $ 20 50 46 46
    square.stack.3d.down.right R 4 4 62 68 11 s M 78 18 V 72 Q 78 84 66 84 H 18 M 91 34 V 92 Q 91 106 79 106 H 34 s
    square.stack.3d.up M 50 4 L 92 24 Q 98 28 92 32 L 54 51 Q 50 53 46 51 L 8 32 Q 2 28 8 24 Z s M 8 50 Q 2 54 8 58 L 46 77 Q 50 79 54 77 L 92 58 Q 98 54 92 50 M 8 76 Q 2 80 8 84 L 46 103 Q 50 105 54 103 L 92 84 Q 98 80 92 76 s
    square.stack.3d.up.fill M 50 4 L 92 24 Q 98 28 92 32 L 54 51 Q 50 53 46 51 L 8 32 Q 2 28 8 24 Z g 8 #2 M 12 48 L 8 50 Q 2 54 8 58 L 46 77 Q 50 79 54 77 L 92 58 Q 98 54 92 50 L 88 48 L 57 63 Q 50 66 43 63 Z g 4 #3 M 12 74 L 8 76 Q 2 80 8 84 L 46 103 Q 50 105 54 103 L 92 84 Q 98 80 92 76 L 88 74 L 57 89 Q 50 92 43 89 Z g 4
    square.tophalf.filled R 4 4 82 83 14 s M 4 45.5 V 18 Q 4 4 18 4 H 72 Q 86 4 86 18 V 45.5 Z f
    star M 54.5 6 L 68 39.5 L 104 42 L 76.5 65 L 85.5 100 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z s
    star.leadinghalf.filled =star.lefthalf.fill
    star.lefthalf.fill M 54.5 6 L 68 39.5 L 104 42 L 76.5 65 L 85.5 100 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z s M 54.5 6 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z f
    staroflife M 40 4 H 62 V 32 L 86 18 L 97 37 L 73 51 L 97 65 L 86 84 L 62 70 V 98 H 40 V 70 L 16 84 L 5 65 L 29 51 L 5 37 L 16 18 L 40 32 Z s
    steeringwheel O 50 50 46 s O 50 54 10 s M 7 42 C 32 32 68 32 93 42 M 40 58 L 12 66 M 60 58 L 88 66 M 50 64 V 94 s
    sterlingsign T£ 0 0 70 f
    stethoscope M 26 8 H 12 Q 8 8 8 12 C 8 40 20 58 42 58 C 64 58 76 40 76 12 Q 76 8 72 8 H 58 M 42 58 V 72 C 42 92 56 102 74 102 C 94 102 106 92 106 76 V 58 s O 106 44 13 s
    stop R 4 4 72 72 13 s
    stopwatch O 50 62 44 s M 38 4 H 62 M 50 5 V 16 s M 50 38 V 64 t M 88 20 L 94 26 s
    storefront M 14 4 H 98 L 108 30 C 108 46 84 46 82 32 C 80 46 58 46 56 32 C 54 46 32 46 30 32 C 28 46 4 46 4 30 Z s M 14 46 V 92 Q 14 103 25 103 H 87 Q 98 103 98 92 V 46 s R 28 60 26 24 4 s M 68 102 V 62 H 84 V 102 s
    stove R 4 4 88 88 13 s M 5 26 H 91 s R 20 40 56 38 7 s O 20 15 3.6 f O 34 15 3.6 f O 62 15 3.6 f O 76 15 3.6 f
    strikethrough M 62 18 C 58 8 50 4 40 4 C 28 4 18 10 18 20 C 18 30 28 33 42 36 M 62 48 C 64 60 54 68 40 68 C 28 68 20 64 16 54 M 4 36 H 77 s
    suit.club O 48 25 20 s O 24 58 20 s O 72 58 20 s M 48 50 C 48 78 42 90 34 95 H 62 C 54 90 48 78 48 50 s
    suit.diamond M 40 4 L 76 52 L 40 100 L 4 52 Z s
    suit.heart =heart
    suit.spade M 48 4 C 30 30 4 40 4 62 C 4 82 32 86 44 70 C 42 84 38 92 30 96 H 66 C 58 92 54 84 52 70 C 64 86 92 82 92 62 C 92 40 66 30 48 4 Z s
    suitcase R 4 22 101 70 13 s M 36 22 V 14 Q 36 4 46 4 H 63 Q 73 4 73 14 V 22 M 26 22 V 92 M 83 22 V 92 s
    sum M 50 16 V 4 H 5 L 33 45 L 5 86 H 52 V 74 s
    sun.haze @sun.max 0 0 106 70 M 10 86 H 96 M 24 102 H 82 s
    sun.max O 53 53 21 s M 53 14 53 4 M 80.6 25.4 87.6 18.4 M 92 53 102 53 M 80.6 80.6 87.6 87.6 M 53 92 53 102 M 25.4 80.6 18.4 87.6 M 14 53 4 53 M 25.4 25.4 18.4 18.4 s
    sun.max.fill O 53 53 21 g 8 M 53 14 53 4 M 80.6 25.4 87.6 18.4 M 92 53 102 53 M 80.6 80.6 87.6 87.6 M 53 92 53 102 M 25.4 80.6 18.4 87.6 M 14 53 4 53 M 25.4 25.4 18.4 18.4 s
    sun.min O 53 53 21 s O 53 11 5 O 82.7 23.3 5 O 95 53 5 O 82.7 82.7 5 O 53 95 5 O 23.3 82.7 5 O 11 53 5 O 23.3 23.3 5 f
    sunglasses M 4 8 H 150 M 14 10 C 14 40 20 52 40 52 C 60 52 64 38 68 20 H 86 C 90 38 94 52 114 52 C 134 52 140 40 140 10 s
    sunrise M 30 78 C 30 62 42 50 62.5 50 C 83 50 95 62 95 78 s M 4 78 H 16 M 109 78 H 121 M 18 34 L 26 42 M 107 34 L 99 42 M 16 98 H 109 M 62.5 36 V 6 M 46 20 L 62.5 4 L 79 20 s
    sunset M 30 78 C 30 62 42 50 62.5 50 C 83 50 95 62 95 78 s M 4 78 H 16 M 109 78 H 121 M 18 34 L 26 42 M 107 34 L 99 42 M 16 98 H 109 M 62.5 4 V 34 M 46 20 L 62.5 36 L 79 20 s
    swedishkronasign Tkr 0 0 70 f
    swift M 4 14 C 26 20 44 30 56 46 C 64 26 84 8 106 4 C 92 22 86 42 84 60 L 102 74 L 80 76 C 66 94 44 94 30 80 C 42 80 48 76 50 68 C 42 44 24 26 4 14 Z g 4
    switch.2 R 4 4 85 36 18 s R 4 52 85 36 18 s O 24 22 9 f O 69 70 9 f
    switch.programmable R 4 4 60 92 12 s R 22 20 24 42 4 t
    syringe M 74 4 L 104 34 M 90 20 L 78 32 M 56 26 L 84 54 L 42 96 Q 36 102 28 98 L 14 84 Q 10 76 16 68 L 56 28 M 48 18 L 92 62 M 20 92 L 4 107 M 44 44 L 54 54 M 32 56 L 42 66 s
    table R 4 4 107 82 14 s M 4 28 H 111 M 4 48 H 111 M 4 67 H 111 M 39 28 V 86 s
    table.furniture M 4 4 H 120 V 20 H 4 Z M 14 20 V 86 M 110 20 V 86 s
    tablecells R 4 4 107 82 14 s M 4 31 H 111 M 4 59 H 111 M 39 4 V 86 M 76 4 V 86 s
    tag M 5 15 Q 5 5 15 5 H 46 Q 52 5 56 9 L 101 54 Q 108 61 101 68 L 68 102 Q 61 109 54 102 L 9 57 Q 5 53 5 47 Z s O 29 29 7.5 f $ 40 40 40 40
    target O 50 50 46 s O 50 50 27 s O 50 50 9 f
    tengesign T₸ 0 0 70 f
    tennisball O 50 50 46 s M 20 16 C 42 36 42 64 20 84 M 80 16 C 58 36 58 64 80 84 s
    testtube.2 M 4 4 H 34 M 9 4 V 84 C 9 102 29 102 29 84 V 4 M 9 48 H 29 s M 62 10 L 90 4 M 64 10 L 76 88 C 80 104 98 100 96 84 L 84 6 M 71 52 L 90 48 s
    text.aligncenter M 14 4 H 85 M 4 29.5 H 95 M 14 55 H 85 M 4 80.5 H 95 s
    text.alignleft M 4 4 H 78 M 4 29.5 H 95 M 4 55 H 78 M 4 80.5 H 95 s
    text.alignright =text.alignleft |
    text.append M 4 4 H 95 M 4 29.5 H 95 M 4 55 H 52 M 4 80.5 H 52 M 78 54 V 88 M 61 71 H 95 s
    text.badge.checkmark M 4 4 H 88 M 4 29.5 H 88 M 4 55 H 48 M 4 80.5 H 48 s O 76 68 22 f M 66 69 L 73 77 L 86 60 y
    text.badge.minus M 4 4 H 88 M 4 29.5 H 88 M 4 55 H 48 M 4 80.5 H 48 s O 76 68 22 f M 65 68 H 87 y
    text.badge.plus M 4 4 H 88 M 4 29.5 H 88 M 4 55 H 48 M 4 80.5 H 48 s O 82 66 22 f M 82 54 V 78 M 70 66 H 94 y
    text.badge.star M 4 4 H 88 M 4 29.5 H 88 M 4 55 H 44 M 4 80.5 H 44 s @star.fill 54 46 44 42
    text.badge.xmark M 4 4 H 88 M 4 29.5 H 88 M 4 55 H 48 M 4 80.5 H 48 s O 76 68 22 f M 68 60 L 84 76 M 84 60 L 68 76 y
    text.below.photo R 4 4 92 70 12 s O 28 26 7 f M 8 62 L 30 44 Q 34 40 38 44 L 48 52 L 66 36 Q 70 32 74 36 L 92 52 t M 4 96 H 96 M 4 120 H 60 s
    text.book.closed @book.closed 0 0 82 105 M 24 24 H 58 M 24 38 H 48 t
    text.bubble @bubble 0 0 108 101 M 28 32 H 80 M 28 47 H 80 M 28 62 H 62 t
    text.bubble.badge.clock @text.bubble 0 0 108 101
    text.cursor =character.cursor.ibeam
    text.document @document 0 0 82 105 M 22 58 H 60 M 22 76 H 60 t
    text.document.fill @document.fill 0 0 82 105 M 22 60 H 60 M 22 78 H 60 j
    text.justify M 4 4 H 95 M 4 29.5 H 95 M 4 55 H 95 M 4 80.5 H 95 s
    text.justify.leading =text.justifyleft
    text.justify.left =text.justifyleft
    text.justify.right M 4 4 H 94 M 4 29.5 H 94 M 4 55 H 94 M 39 80.5 H 94 s
    text.justify.trailing =text.justifyleft |
    text.justifyleft M 4 4 H 95 M 4 29.5 H 95 M 4 55 H 95 M 4 80.5 H 60 s
    text.line.first.and.arrowtriangle.forward M 4 10 H 76 M 4 34.5 H 76 M 4 59 H 76 M 4 84 H 60 s M 100 2 L 124 14 L 100 26 Z g 6
    text.magnifyingglass M 4 8 H 56 M 4 30 H 28 M 4 52 H 24 M 4 76 H 34 s O 58 52 22 s M 74 68 L 91 86 s
    text.pad.header R 4 4 89 82 14 s M 4 18 H 93 w 2 M 20 42 H 77 M 20 56 H 77 M 20 70 H 54 t
    text.page R 4 4 74 97 14 s M 20 26 H 62 M 20 44 H 62 M 20 62 H 62 M 20 80 H 44 t $ 20 46 42 42
    text.quote M 5 5 V 80 s M 28 5 H 95 M 28 29.5 H 95 M 28 55 H 95 M 28 80.5 H 70 s
    text.viewfinder @viewfinder 0 0 96 96 M 24 32 H 72 M 24 48 H 72 M 24 64 H 54 t
    text.word.spacing M 4 4 H 94 M 4 30 H 36 M 62 30 H 94 M 4 55 H 36 M 62 55 H 94 M 4 80 H 94 s
    textformat M 4 68 L 30 4 L 56 68 M 13 46 H 47 s O 84 48 20 s M 104 28 V 68 s
    textformat.abc =textformat.characters
    textformat.alt =textformat
    textformat.characters M 4 68 L 30 4 L 56 68 M 13 46 H 47 s O 84 48 20 s M 104 28 V 68 s M 120 4 V 68 s O 140 48 20 s
    textformat.size M 4 68 L 18 32 L 32 68 M 9 56 H 27 s M 46 68 L 77 4 L 107 68 M 57 46 H 97 s
    textformat.size.larger M 4 68 L 29.5 4 L 55 68 M 13 46 H 46 s
    textformat.size.smaller M 4 47 L 22 4 L 40 47 M 10 32 H 34 s
    textformat.subscript M 4 68 L 28 4 L 52 68 M 12 46 H 44 s T2 74 66 28 f
    textformat.superscript M 4 77 L 28 14 L 52 77 M 12 56 H 44 s T2 64 14 28 f
    theatermasks M 4 12 C 26 2 58 2 80 12 C 82 42 78 66 42 84 C 6 66 2 42 4 12 Z M 26 32 H 32 M 52 32 H 58 M 28 54 C 36 62 48 62 56 54 s M 92 24 C 116 20 142 24 161 36 C 158 66 148 90 112 104 C 84 96 72 86 66 76 M 112 48 L 118 50 M 136 54 L 142 56 M 102 82 C 112 72 122 74 130 84 s
    thermometer M 20 62 V 18 C 20 9 25 4 32 4 C 39 4 44 9 44 18 V 62 C 54 67 60 75 60 84 C 60 97 48 105 32 105 C 16 105 4 97 4 84 C 4 75 10 67 20 62 Z s O 32 84 13 f M 32 30 V 80 s
    thermometer.medium M 20 62 V 18 C 20 9 25 4 32 4 C 39 4 44 9 44 18 V 62 C 54 67 60 75 60 84 C 60 97 48 105 32 105 C 16 105 4 97 4 84 C 4 75 10 67 20 62 Z s O 32 84 13 f M 32 30 V 80 s
    ticket M 4 14 Q 4 4 14 4 H 107 Q 117 4 117 14 V 28 C 104 30 104 54 117 56 V 70 Q 117 80 107 80 H 14 Q 4 80 4 70 V 56 C 17 54 17 30 4 28 Z s M 42 12 V 22 M 42 32 V 42 M 42 52 V 62 M 42 70 V 74 t $ 54 24 48 36
    timelapse @circle.dashed 0 0 110 110 O 55 55 30 s M 55 30 V 55 L 74 70 A 55 55 25 40 -90 Z f
    timer A 50 50 46 -90 180 s M 50 50 L 26 26 s O 50 50 5 f M 50 4 V 20 s
    toilet M 4 4 H 24 V 50 H 4 Z M 4 50 H 65 C 67 72 58 82 46 86 L 50 114 H 16 L 20 88 C 8 82 4 72 4 50 s
    tortoise M 22 60 C 22 28 44 8 74 8 C 104 8 124 28 126 60 Z s M 16 60 H 130 M 126 44 C 128 28 144 24 154 32 C 164 42 156 58 144 60 C 138 68 130 72 122 72 M 28 62 L 22 78 H 42 L 48 64 M 100 64 L 106 78 H 124 L 120 64 M 20 60 C 12 60 6 64 4 70 M 74 8 V 34 L 54 46 M 74 34 L 94 46 M 54 46 L 44 60 M 94 46 L 104 60 s
    touchid A 54 54 50 -160 -80 t A 54 54 50 -66 20 t A 54 54 38 -200 -20 t M 54 42 C 64 42 68 48 68 58 C 68 74 64 88 56 100 t M 42 58 C 42 48 46 42 54 42 M 42 58 C 42 70 38 80 30 90 t M 54 56 C 55 74 50 90 42 100 t M 16 68 C 16 74 14 78 10 82 t M 80 62 C 80 76 78 88 72 98 t M 94 64 C 94 72 93 80 90 88 t
    train.side.front.car M 4 5 H 74 C 102 5 130 30 130 46 Q 130 58 116 58 H 4 M 4 73 H 130 s M 4 36 H 104 M 46 6 V 36 t M 70 15 H 78 C 86 16 94 22 100 28 H 70 Z t
    train.side.middle.car M 4 5 H 118 V 58 H 4 Z M 4 73 H 118 s M 4 36 H 118 M 42 6 V 36 M 80 6 V 36 t
    train.side.rear.car M 118 5 H 4 V 58 H 118 M 4 73 H 118 s M 4 36 H 118 M 42 6 V 36 M 80 6 V 36 t
    tram R 8 18 73 84 14 s M 30 4 H 59 M 44.5 5 V 18 M 8 66 H 81 s M 18 104 L 6 120 M 71 104 L 83 120 s O 27 84 6 f O 62 84 6 f M 30 30 H 59 t
    tram.fill R 4 14 74 88 16 f M 26 4 H 56 M 41 5 V 16 s M 14 104 L 4 118 M 68 104 L 78 118 s R 13 38 56 30 6 i M 28 26 H 54 j O 23 84 7 i O 59 84 7 i
    tram.fill.tunnel M 6 128 V 56 C 6 24 28 4 56.5 4 C 85 4 107 24 107 56 V 128 s @tram.fill 25 30 63 98
    translate R 4 4 84 66 13 s M 30 54 L 46 18 L 62 54 M 35 43 H 57 t M 100 36 H 136 Q 150 36 150 50 V 94 Q 150 108 136 108 H 76 Q 62 108 62 94 V 82 s M 88 56 H 132 M 110 48 V 56 M 126 56 C 122 76 106 92 88 98 M 96 68 C 104 84 118 94 132 98 t
    trash M 4.5 22 H 90.5 s M 32 21 V 13 Q 32 4.5 41 4.5 H 54 Q 63 4.5 63 13 V 21 s M 13 23 L 18 94 Q 19 105.5 30 105.5 H 65 Q 76 105.5 77 94 L 82 23 s M 33 39 L 35 88 M 47.5 39 V 88 M 62 39 L 60 88 t
    trash.fill M 4.5 22 H 90.5 s M 32 21 V 13 Q 32 4.5 41 4.5 H 54 Q 63 4.5 63 13 V 21 s M 13 30 L 18 94 Q 19 105.5 30 105.5 H 65 Q 76 105.5 77 94 L 82 30 Z g 8 M 33 43 L 35 88 M 47.5 43 V 88 M 62 43 L 60 88 j
    tray M 4.5 45 L 17 14 Q 21 4.5 31 4.5 H 84 Q 94 4.5 98 14 L 110.5 45 V 66 Q 110.5 79.5 97 79.5 H 18 Q 4.5 79.5 4.5 66 Z s M 4.5 45 H 36 Q 41 45 42 50 C 45 61 70 61 73 50 Q 74 45 79 45 H 110.5 s
    tray.2 M 4.5 34 L 17 12 Q 21 4.5 31 4.5 H 84 Q 94 4.5 98 12 L 110.5 34 V 40 Q 110.5 50 100 50 H 15 Q 4.5 50 4.5 40 Z s M 4.5 32 H 38 C 42 44 73 44 77 32 H 110.5 s M 4.5 76 H 38 C 42 88 73 88 77 76 H 110.5 V 96 Q 110.5 107 99 107 H 16 Q 4.5 107 4.5 96 Z s
    tray.and.arrow.down M 32 54 H 28 Q 20 54 16 62 L 4.5 82 V 98 Q 4.5 111 18 111 H 97 Q 110.5 111 110.5 98 V 82 L 99 62 Q 95 54 87 54 H 83 M 4.5 80 H 36 Q 41 80 42 85 C 45 96 70 96 73 85 Q 74 80 79 80 H 110.5 s M 57.5 4 V 66 M 38 48 L 57.5 67 L 77 48 s
    tray.and.arrow.up M 32 54 H 28 Q 20 54 16 62 L 4.5 82 V 98 Q 4.5 111 18 111 H 97 Q 110.5 111 110.5 98 V 82 L 99 62 Q 95 54 87 54 H 83 M 4.5 80 H 36 Q 41 80 42 85 C 45 96 70 96 73 85 Q 74 80 79 80 H 110.5 s M 57.5 66 V 5 M 38 23 L 57.5 4.5 L 77 23 s
    tray.full @tray 0 0 115 83 M 33 18 H 82 M 28 31 H 87 t
    tree M 63 124 V 62 M 63 98 L 42 78 M 63 88 L 84 68 s M 44 100 C 16 104 2 82 10 64 C 0 46 14 28 32 30 C 38 6 74 -4 90 24 C 114 22 130 44 118 64 C 128 86 108 104 82 100 s
    triangle M 43.7 18 Q 51.5 4 59.3 18 L 91.2 75 Q 99 89 83 89 L 20 89 Q 4 89 11.8 75 Z s
    triangle.lefthalf.filled @triangle 0 0 102 92 M 51 5 L 6 84 Q 8 88 12 88 H 51 Z f
    triangle.righthalf.filled =triangle.lefthalf.filled |
    trophy M 24 4 H 71 V 34 C 71 54 62 64 47.5 64 C 33 64 24 54 24 34 Z s M 24 14 H 5 C 5 32 12 44 28 46 M 71 14 H 90 C 90 32 83 44 67 46 M 47.5 64 V 86 M 30 86 H 65 M 22 103 H 73 L 66 88 M 22 103 L 29 88 s
    trophy.fill M 24 4 H 71 V 34 C 71 54 62 64 47.5 64 C 33 64 24 54 24 34 Z g 8 M 24 14 H 5 C 5 32 12 44 28 46 M 71 14 H 90 C 90 32 83 44 67 46 M 47.5 64 V 86 s M 30 86 H 65 L 73 103 H 22 Z g 6
    truck.box M 90 78 H 52 M 22 78 H 14 Q 4.5 78 4.5 68 V 16 Q 4.5 4.5 16 4.5 H 78 Q 90 4.5 90 16 V 78 M 90 28 H 110 Q 117 28 121 34 L 134 52 Q 137.5 57 137.5 62 V 68 Q 137.5 78 128 78 H 126 M 92 54 H 136 s O 37 84 15 s O 109 84 15 s
    tsa TTSA 0 0 70 f
    tshirt M 42 5 C 48 18 81 18 87 5 C 102 8 112 12 118 20 L 125 42 L 104 52 L 100 44 V 92 Q 100 102 90 102 H 39 Q 29 102 29 92 V 44 L 25 52 L 4 42 L 11 20 C 17 12 27 8 42 5 Z s
    tugriksign T₮ 0 0 70 f
    tuningfork M 99 30 L 62 64 C 46 78 28 60 42 44 L 76 8 M 48 58 L 4 99 s
    turkishlirasign T₺ 0 0 70 f
    tv R 4 4 114 76 13 s M 38 94 H 84 s $ 30 16 62 52
    umbrella M 4 54 C 6 28 24 12 48 12 C 72 12 90 28 92 54 C 84 46 76 46 68 54 C 62 46 54 46 48 54 C 42 46 34 46 28 54 C 20 46 12 46 4 54 Z M 48 4 V 12 M 48 56 V 98 C 48 112 28 112 28 98 s
    underline M 5 4 V 38 C 5 52 14 62 28 62 C 42 62 52 52 52 38 V 4 M 4 83 H 53 s
    video R 4 4 80 73 15 s M 84 34 L 110 13 Q 118 8 118 17 V 64 Q 118 73 110 68 L 84 47 s
    video.fill R 4 4 76 73 15 g 8 M 92 32 L 112 15 Q 118 12 118 18 V 63 Q 118 69 112 66 L 92 49 Z g 6
    viewfinder M 4 30 V 20 Q 4 4 20 4 H 30 M 66 4 H 76 Q 92 4 92 20 V 30 M 92 66 V 76 Q 92 92 76 92 H 66 M 30 92 H 20 Q 4 92 4 76 V 66 s $ 20 20 56 56
    volleyball O 50 50 46 s M 50 50 C 40 30 44 14 58 4 M 50 50 C 72 46 88 52 95 64 M 50 50 C 42 70 28 78 12 76 M 24 14 C 20 36 30 54 42 64 M 78 14 C 60 20 50 34 50 50 t
    wake O 50 50 46 s M 50 24 V 50 H 70 t
    wallet.pass R 4 4 74 97 14 s M 4 54 H 24 C 26 74 56 74 58 54 H 78 M 4 22 H 78 M 4 38 H 78 s
    wand.and.outline =wand.and.rays
    wand.and.rays M 54 42 L 98 86 Q 102 92 97 97 Q 92 102 86 98 L 42 54 Q 38 48 43 43 Q 48 38 54 42 Z M 60 64 L 68 56 s M 44 4 V 22 M 4 44 H 22 M 14 14 L 28 28 M 76 14 L 64 26 M 14 76 L 26 64 t
    wand.and.rays.inverse =wand.and.rays
    wand.and.sparkles M 8 82 L 62 28 L 70 36 L 16 90 Q 12 94 8 90 Q 4 86 8 82 Z M 50 40 L 58 48 s @sparkle.small 56 0 20 20 @sparkle.small 78 40 18 18 @sparkle.small 76 8 20 20 @sparkle.small 34 6 14 14
    washer R 4 4 88 94 13 s M 5 26 H 91 s O 48 60 23 s O 20 15 3.6 f O 32 15 3.6 f M 27 62 C 40 54 54 70 69 60 t
    wave.3.backward =wave.3.left
    wave.3.forward =wave.3.right
    wave.3.left =wave.3.right |
    wave.3.right %1/3 A -14 58 50 -33 33 w 1.2 %2/3 A -18 58 74 -36 36 w 1.2 %3/3 A -24 58 100 -33 33 w 1.2
    waveform M 4 40 V 62 M 20.5 24 V 78 M 37 4 V 98 M 53 32 V 70 M 69.5 16 V 86 M 86 38 V 64 s
    waveform.path M 4 56 H 14 C 22 56 22 24 28 24 C 36 24 34 90 42 90 C 52 90 48 4 58 4 C 70 4 64 107 74 107 C 84 107 80 38 88 38 C 96 38 92 56 104 56 H 116 s
    waveform.path.ecg M 4 50 H 22 L 32 26 L 46 92 L 60 8 L 72 66 L 80 50 H 94 s
    wifi %1/3 O 54.5 71 8 f %2/3 M 29 50 C 43 37 66 37 80 50 w 1.1 %3/3 M 6 27 C 33 -3 76 -3 103 27 w 1.1
    wifi.exclamationmark O 24 66 0.1 s M 29 50 C 36 43 43 41 50 40 M 6 27 C 33 -3 76 -3 103 27 w 1.1 M 84 42 V 66 w 1.3 O 84 80 7 f
    wind M 4 30 H 58 C 68 30 74 24 74 17 C 74 9 68 4 60 4 C 52 4 47 9 46 14 M 4 46 H 80 C 90 46 97 40 97 32 C 97 24 91 19 84 19 M 4 62 H 52 C 60 62 66 67 66 74 C 66 80 61 83 55 83 C 50 83 46 80 45 76 s
    window.horizontal R 4 4 107 76 8 s M 57.5 4 V 80 s
    window.shade.closed M 4 4 H 80 V 84 H 4 Z M 4 24 H 80 M 4 44 H 80 M 4 64 H 80 M 42 84 V 100 s
    window.shade.open M 4 4 H 80 V 100 H 4 Z M 4 24 H 80 M 42 24 V 40 s
    window.vertical.closed R 4 4 92 96 8 s M 4 52 H 96 s
    wineglass M 8 4 H 56 C 62 32 54 56 32 56 C 10 56 2 32 8 4 Z s M 32 56 V 100 M 12 102 H 52 M 8 28 H 56 s
    wonsign T₩ 0 0 70 f
    wrench =wrench.adjustable
    wrench.adjustable M 104 14 L 84 34 L 74 24 L 96 6 C 76 0 54 14 58 40 L 10 88 C 0 98 16 116 28 106 L 76 58 C 100 62 114 36 104 14 Z s O 19 97 4 f
    wrench.and.screwdriver @wrench.adjustable 20 0 96 98 M 4 12 L 12 4 L 26 14 L 28 24 L 52 48 L 46 54 L 22 30 L 12 28 Z h s M 74 66 L 108 98 C 114 106 104 116 96 110 L 62 78 h s
    xmark M 4 4 L 74 75 M 74 4 L 4 75 s
    xmark.bin M 4 14 H 113 M 14 15 L 20 76 Q 21 86 30 86 H 87 Q 96 86 97 76 L 103 15 s M 44 36 L 73 65 M 73 36 L 44 65 t
    xmark.seal M 41.8 12.4 C 47.3 1 64.7 1 70.2 12.4 C 81.3 6.4 95.4 16.6 93.1 29.1 C 105.6 30.7 111 47.3 101.8 56 C 111 64.7 105.6 81.3 93.1 82.9 C 95.4 95.4 81.3 105.6 70.2 99.6 C 64.7 111 47.3 111 41.8 99.6 C 30.7 105.6 16.6 95.4 18.9 82.9 C 6.4 81.3 1 64.7 10.2 56 C 1 47.3 6.4 30.7 18.9 29.1 C 16.6 16.6 30.7 6.4 41.8 12.4 Z s M 40 40 L 72 72 M 72 40 L 40 72 s
    yensign T¥ 0 0 70 f
    zipper.page R 4 4 74 104 14 s M 36 5 V 14 M 46 14 V 23 M 36 23 V 32 M 46 32 V 41 M 36 41 V 50 s R 32 60 18 24 6 t
    zl.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TZL 56.5 45 34 f
    zl.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TZL 57.5 47 36 f
    zr.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TZR 56.5 45 34 f
    zr.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TZR 57.5 47 36 f
    zzz M 4 62 H 30 L 4 98 H 30 M 38 34 H 58 L 38 62 H 58 M 64 4 H 79 L 64 26 H 79 s
    """

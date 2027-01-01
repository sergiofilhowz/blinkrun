// Symbols of our own, for the names that apps use most. They stand for the same things as Apple's and aren't copies of them: what they have
// in common is the room that they take. SymbolParts.swift says how a line is read. A line that starts with = is another one, turned by a
// quarter for each >, or as in a mirror with |. Sorted by name, as a line is looked for in the middle first.

nonisolated let symbolDrawings: StaticString = """
    1.brakesignal O 69.5 47.5 36 s A 69.5 47.5 60 145 215 s A 69.5 47.5 60 -35 35 s T1 69.5 47.5 30 f
    123.rectangle @numbers.rectangle 0 0 115 90
    123.rectangle.ar @numbers.rectangle.ar 0 0 115 90
    123.rectangle.fill @numbers.rectangle.fill 0 0 115 90
    123.rectangle.fill.ar @numbers.rectangle.fill.ar 0 0 115 90
    123.rectangle.fill.hi @numbers.rectangle.fill.hi 0 0 115 90
    123.rectangle.hi @numbers.rectangle.hi 0 0 115 90
    2.brakesignal O 69.5 47.5 36 s A 69.5 47.5 60 145 215 s A 69.5 47.5 60 -35 35 s T2 69.5 47.5 30 f
    2h T2h 0 0 70 f
    a @character 0 0 59 72
    a.book.closed @character.book.closed 0 0 82 105
    a.book.closed.ar @character.book.closed.ar 0 0 82 105
    a.book.closed.fill @character.book.closed.fill 0 0 82 105
    a.book.closed.fill.ar @character.book.closed.fill.ar 0 0 82 105
    a.book.closed.fill.he @character.book.closed.fill.he 0 0 82 105
    a.book.closed.fill.hi @character.book.closed.fill.hi 0 0 82 105
    a.book.closed.fill.ja @character.book.closed.fill.ja 0 0 82 105
    a.book.closed.fill.ko @character.book.closed.fill.ko 0 0 82 105
    a.book.closed.fill.th @character.book.closed.fill.th 0 0 82 105
    a.book.closed.fill.zh @character.book.closed.fill.zh 0 0 82 105
    a.book.closed.he @character.book.closed.he 0 0 82 105
    a.book.closed.hi @character.book.closed.hi 0 0 82 105
    a.book.closed.ja @character.book.closed.ja 0 0 82 105
    a.book.closed.ko @character.book.closed.ko 0 0 82 105
    a.book.closed.th @character.book.closed.th 0 0 82 105
    a.book.closed.zh @character.book.closed.zh 0 0 82 105
    a.magnify @character.magnify 0 0 118 95
    abc @characters.uppercase 0 0 179 69
    abs TABS 0 0 70 f
    abs.brakesignal O 69.5 47.5 36 s A 69.5 47.5 60 145 215 s A 69.5 47.5 60 -35 35 s TABS 69.5 47.5 18 f
    ac TAC 0 0 70 f
    accessibility O 50 50 46 s O 50 24 6.5 f M 26 39 C 40 43 60 43 74 39 M 50 42 V 56 M 38 80 L 45 56 H 55 L 62 80 s
    airplane M 104 49.5 C 104 44 98 41 88 41 H 70 L 46 6 Q 44 4 40 4 H 36 L 48 41 H 26 L 14 28 H 6 L 12 49.5 L 6 71 H 14 L 26 58 H 48 L 36 95 H 40 Q 44 95 46 93 L 70 58 H 88 C 98 58 104 55 104 49.5 Z g 5
    airplane.arrival =airplane.departure
    airplane.departure M 8 34 L 18 30 L 34 42 L 54 32 L 28 8 L 42 4 L 78 22 L 104 12 C 116 8 122 22 110 28 L 32 62 C 24 64 18 58 8 34 Z g 4 M 6 88 H 118 s
    airplay.audio M 24 74 L 50 48 Q 54 46 58 50 L 82 74 Q 86 80 78 80 H 26 Q 18 80 24 74 Z f A 52 48 20 140 400 s A 52 48 34 130 410 s A 52 48 48 130 410 s
    airplay.video M 22 74 H 16 Q 4 74 4 62 V 16 Q 4 4 16 4 H 98 Q 110 4 110 16 V 62 Q 110 74 98 74 H 92 s M 32 86 L 54 58 Q 57 55 60 58 L 82 86 Q 86 93 78 93 H 36 Q 28 93 32 86 Z f
    airplayaudio @airplay.audio 0 0 100 98
    airplayaudio.badge.exclamationmark @airplay.audio.badge.exclamationmark 0 0 118 98
    airplayaudio.circle @airplay.audio.circle 0 0 100 100
    airplayaudio.circle.fill @airplay.audio.circle.fill 0 0 100 100
    airplayvideo @airplay.video 0 0 114 93
    airplayvideo.badge.exclamationmark @airplay.video.badge.exclamationmark 0 0 135 101
    airplayvideo.circle @airplay.video.circle 0 0 100 100
    airplayvideo.circle.fill @airplay.video.circle.fill 0 0 100 100
    airpodpro.left @airpods.pro.left 0 0 56 87
    airpodpro.right @airpods.pro.right 0 0 56 87
    airpodsmax @airpods.max 0 0 100 107
    airpodspro @airpods.pro 0 0 119 87
    airpodspro.chargingcase.wireless @airpods.pro.chargingcase.wireless 0 0 111 85
    airpodspro.chargingcase.wireless.fill @airpods.pro.chargingcase.wireless.fill 0 0 111 85
    airpodspro.chargingcase.wireless.radiowaves.left.and.right @airpods.pro.chargingcase.wireless.radiowaves.left.and.right 0 0 201 85
    airpodspro.chargingcase.wireless.radiowaves.left.and.right.fill @airpods.pro.chargingcase.wireless.radiowaves.left.and.right.fill 0 0 201 85
    airtag O 50 50 46 s O 50 50 30 t
    airtag.radiowaves.forward O 34 43 30 s A 44 43 42 -38 38 s A 44 43 62 -38 38 s A 44 43 82 -32 32 s
    alarm O 47 54 42 s M 47 30 V 56 L 62 66 t M 6 24 C 6 12 14 5 26 5 M 88 24 C 88 12 80 5 68 5 s M 18 84 L 8 98 M 76 84 L 86 98 s
    alarm.waves.left.and.right @alarm 40 0 95 101 %1/2 A 87 50 60 155 205 s A 87 50 60 -25 25 s %2/2 A 87 50 84 160 200 s A 87 50 84 -20 20 s
    align.horizontal.center M 47 4 V 18 M 47 48 V 66 M 47 96 V 109 s R 4 18 86 30 7 s R 18 66 58 30 7 s
    align.horizontal.left M 4 4 V 109 s R 20 18 86 30 7 s R 20 66 54 30 7 s
    align.horizontal.right =align.horizontal.left |
    align.vertical.bottom =align.horizontal.left >>>
    align.vertical.center =align.horizontal.center >
    align.vertical.top =align.horizontal.left >
    allergens O 59.5 59.5 12 s O 97.5 59.5 15 s O 78.5 92.4 15 s O 40.5 92.4 15 s O 21.5 59.5 15 s O 40.5 26.6 15 s O 78.5 26.6 15 s M 59.5 3 V 4 s
    alt M 4 84 L 34 5 H 42 L 66 84 H 96 M 64 5 H 96 s
    alternatingcurrent M 4 20 C 16 -2 34 -2 52 18.5 C 70 39 88 39 100 17 s
    american.football M 4.5 94.5 C -2 40 40 -2 94.5 4.5 C 101 59 59 101 4.5 94.5 Z s M 34 65 L 65 34 M 36 50 L 49 63 M 50 36 L 63 49 M 43 43 L 56 56 t M 5 62 L 37 94 M 62 5 L 94 37 t
    american.football.professional =american.football
    amplifier R 4 4 101 86 12 s M 4 32 H 105 s O 54 60 17 s O 20 18 4 f O 34 18 4 f O 48 18 4 f
    angle M 78 4 L 4 78 H 105 A 4 78 54 -45 0 s
    ant E 40.5 22 13 13 s E 40.5 50 11 12 s E 40.5 88 16 24 s M 32 12 L 22 4 M 50 12 L 60 4 M 30 46 L 12 38 L 8 20 M 52 46 L 70 38 L 74 20 M 30 56 H 12 L 4 66 M 52 56 H 70 L 78 66 M 28 76 L 12 86 V 106 M 54 76 L 70 86 V 106 s
    antenna.radiowaves.left.and.right O 52 40 9 f M 52 48 V 88 s %1/2 A 52 40 25 128 232 s A 52 40 25 -52 52 s %2/2 A 52 40 45 130 230 s A 52 40 45 -50 50 s
    app R 4 4 82 83 20 s
    app.connected.to.app.below.fill R 18 0 50 46 12 f R 18 60 50 46 12 f M 14 24 H 10 Q 4 24 4 30 V 76 Q 4 82 10 82 H 14 M 72 24 H 76 Q 82 24 82 30 V 76 Q 82 82 76 82 H 72 s
    app.dashed M 4 22 Q 4 4 22 4 M 36 4 H 54 M 68 4 Q 86 4 86 22 M 86 36 V 54 M 86 68 Q 86 86 68 86 M 54 86 H 36 M 22 86 Q 4 86 4 68 M 4 54 V 36 s $ 22 22 46 46
    app.gift R 4 4 82 82 20 s M 22 38 H 68 M 28 38 V 66 H 62 V 38 M 45 32 V 66 s M 45 36 C 38 20 24 20 30 32 M 45 36 C 52 20 66 20 60 32 t
    appclip M 30 4 H 18 Q 4 4 4 18 V 30 M 57 4 H 69 Q 83 4 83 18 V 30 M 83 57 V 69 Q 83 83 69 83 H 57 M 30 83 H 18 Q 4 83 4 69 V 57 s O 43.5 43.5 14 s
    append.page R 4 4 74 97 14 s M 41 46 V 82 M 23 64 H 59 s M 20 24 H 62 t
    apple.homekit @house.bare 0 0 117 103 @house.bare 30 40 57 46
    apple.intelligence E 83 54 20 20 s E 69 78.2 20 20 s E 41 78.2 20 20 s E 27 54 20 20 s E 41 29.8 20 20 s E 69 29.8 20 20 s
    apple.logo M 39 28 C 50 20 74 22 76 48 C 77 72 62 92 52 92 C 46 92 44 89 39 89 C 34 89 32 92 26 92 C 16 92 1 72 2 48 C 4 22 28 20 39 28 Z g 3 M 39 24 C 39 12 46 4 56 2 C 57 14 50 22 39 24 Z g 2
    apple.terminal R 4 4 107 82 14 s M 19 24 L 33 35 L 19 46 M 42 48 H 62 s
    applelogo @apple.logo 0 0 78 96
    applescript M 24 4 H 66 C 80 4 80 24 66 24 H 62 V 30 C 62 54 76 66 76 90 C 76 104 72 117 60 117 H 18 C 2 117 2 97 18 97 H 22 C 22 72 10 60 10 34 C 10 16 12 4 24 4 Z M 22 97 H 46 C 46 110 52 117 60 117 M 62 24 H 40 s
    appletv R 4 4 89 89 20 s O 34 48 8 f M 50 38 V 54 Q 50 59 56 58 M 44 42 H 56 M 64 42 L 71 58 L 78 42 t
    appletvremote.gen1 =appletvremote.gen4
    appletvremote.gen2 =appletvremote.gen4
    appletvremote.gen3 R 4 4 43 100 12 s R 12 12 27 26 6 t O 18 56 3 f O 33 56 3 f O 18 70 3 f O 33 70 3 f
    appletvremote.gen4 R 4 4 37 100 12 s O 22.5 30 10 s O 16 56 3 f O 29 56 3 f O 16 70 3 f O 29 70 3 f
    applewatch R 8 22 50 60 14 s M 17 22 L 20 9 Q 21 4 26 4 H 40 Q 45 4 46 9 L 49 22 M 17 82 L 20 95 Q 21 100 26 100 H 40 Q 45 100 46 95 L 49 82 s M 67 42 V 54 s $ 18 34 31 36
    applewatch.case.inset.filled @inset.filled.applewatch.case 0 0 87 93
    applewatch.radiowaves.left.and.right @applewatch 42 0 71 104 %1/2 A 78 52 50 145 215 s A 78 52 50 -35 35 s %2/2 A 78 52 74 145 215 s A 78 52 74 -35 35 s
    apps.ipad @ipad 0 0 82 110 R 18 24 11 11 2.5 f R 36 24 11 11 2.5 f R 54 24 11 11 2.5 f R 18 44 11 11 2.5 f R 36 44 11 11 2.5 f R 54 44 11 11 2.5 f R 18 64 11 11 2.5 f R 36 64 11 11 2.5 f
    apps.ipad.landscape =apps.ipad >
    apps.iphone @iphone 0 0 63 103 R 15 26 9 9 2 f R 28 26 9 9 2 f R 41 26 9 9 2 f R 15 42 9 9 2 f R 28 42 9 9 2 f R 41 42 9 9 2 f R 15 58 9 9 2 f R 28 58 9 9 2 f
    apps.iphone.landscape =apps.iphone >
    aqi.high O 18 16 7 f O 44 10 8 f O 74 14 7 f O 104 22 9 f O 10 46 7 f O 36 40 9 f O 64 42 7 f O 92 50 8 f O 118 54 6 f O 20 76 8 f O 50 72 7 f O 78 76 9 f O 108 82 7 f O 36 104 8 f O 66 108 7 f O 94 108 6 f
    aqi.low O 30 10 7 f O 80 24 6 f O 12 56 6 f O 54 52 8 f O 92 70 6 f O 34 92 6 f O 70 108 7 f
    aqi.medium O 20 20 6 f O 50 10 8 f O 84 18 6 f O 14 54 8 f O 46 48 6 f O 78 52 9 f O 28 86 7 f O 60 84 8 f O 92 86 6 f O 50 112 6 f
    arcade.stick.and.arrow.left.and.arrow.right @arcade.stick.and.arrow.left.and.arrow.right.outward 0 0 129 103
    archivebox R 4 4 90 24 6 s M 11 28 V 72 Q 11 86 25 86 H 73 Q 87 86 87 72 V 28 s M 36 46 H 62 s $ 26 38 46 40
    archivebox.fill R 0 0 98 27 7 f M 8 32 H 90 V 72 Q 90 90 72 90 H 26 Q 8 90 8 72 Z f R 31 40 36 11 5.5 i
    arkit @cube 14 18 71 74 M 4 28 L 20 18 M 95 28 L 79 18 M 4 80 L 20 90 M 95 80 L 79 90 M 49.5 4 V 10 M 49.5 98 V 104 s
    arrow.2.circlepath =arrow.trianglehead.2.clockwise.rotate.90
    arrow.2.circlepath.circle @arrow.trianglehead.2.clockwise.rotate.90.circle 0 0 100 100
    arrow.2.circlepath.circle.fill @arrow.trianglehead.2.clockwise.rotate.90.circle.fill 0 0 100 100
    arrow.2.squarepath M 28 72 V 26 Q 28 9 45 9 H 76 M 93 20 V 64 Q 93 81 76 81 H 45 s M 10 62 L 28 84 L 46 62 Z g 3 M 75 28 L 93 6 L 111 28 Z g 3
    arrow.3.trianglepath M 30 30 L 44 8 Q 51 0 58 8 L 72 32 M 88 54 L 97 72 Q 102 84 90 86 H 62 M 40 86 H 14 Q 0 84 6 72 L 20 50 s M 58 34 H 80 L 78 12 Z g 3 M 64 70 L 50 86 L 64 102 Z g 3 M 8 56 L 24 38 L 34 60 Z g 3
    arrow.backward =arrow.left
    arrow.backward.to.line =arrow.left.to.line
    arrow.branch =arrow.trianglehead.branch
    arrow.circlepath @arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    arrow.clockwise A 43.5 62 39 -62 200 s M 40 4 L 62 24 L 42 46 s $ 24 44 40 38
    arrow.clockwise.heart @arrow.trianglehead.clockwise.heart 0 0 97 90
    arrow.clockwise.heart.fill @arrow.trianglehead.clockwise.heart.fill 0 0 97 90
    arrow.clockwise.icloud @arrow.trianglehead.clockwise.icloud 0 0 123 85
    arrow.clockwise.icloud.fill @arrow.trianglehead.clockwise.icloud.fill 0 0 123 85
    arrow.counterclockwise =arrow.clockwise |
    arrow.counterclockwise.icloud @arrow.trianglehead.counterclockwise.icloud 0 0 123 85
    arrow.counterclockwise.icloud.fill @arrow.trianglehead.counterclockwise.icloud.fill 0 0 123 85
    arrow.down =arrow.up >>
    arrow.down.and.line.horizontal.and.arrow.up M 45.5 4 V 42 M 30 28 L 45.5 44 L 61 28 M 45.5 112 V 74 M 30 88 L 45.5 72 L 61 88 M 4 58 H 87 s
    arrow.down.backward =arrow.down.left
    arrow.down.backward.and.arrow.up.forward =arrow.down.left.and.arrow.up.right
    arrow.down.doc @arrow.down.document 0 0 82 105
    arrow.down.doc.fill @arrow.down.document.fill 0 0 82 105
    arrow.down.document @document 0 0 82 105 M 41 50 V 84 M 26 70 L 41 85 L 56 70 s
    arrow.down.document.fill @document.fill 0 0 82 105 M 41 52 V 86 M 26 72 L 41 87 L 56 72 k 1
    arrow.down.forward =arrow.down.right
    arrow.down.forward.and.arrow.up.backward =arrow.down.right.and.arrow.up.left
    arrow.down.left =arrow.up.right >>
    arrow.down.left.and.arrow.up.right =arrow.down.right.and.arrow.up.left |
    arrow.down.left.arrow.up.right =arrow.up.left.arrow.down.right |
    arrow.down.left.video @video 0 0 121 80 M 56 26 L 29 53 M 28 30 V 54 H 52 s
    arrow.down.right =arrow.up.right >
    arrow.down.right.and.arrow.up.left M 4 4 L 39 39 M 12 40 H 40 V 12 M 90 91 L 54 55 M 81 54 H 53 V 82 s
    arrow.down.to.line =arrow.up.to.line >>
    arrow.down.to.line.alt @arrow.down.to.line.compact 0 0 74 86
    arrow.down.to.line.compact =arrow.up.to.line.compact >>
    arrow.forward =arrow.right
    arrow.forward.to.line =arrow.right.to.line
    arrow.left =arrow.up >>>
    arrow.left.and.line.vertical.and.arrow.right M 58 46 H 6 M 28 24 L 5 46 L 28 68 M 74.5 4 V 89 M 91 46 H 143 M 121 24 L 144 46 L 121 68 s
    arrow.left.and.right M 4 30 H 92 M 30 4 L 4 30 L 30 56 M 66 4 L 92 30 L 66 56 s
    arrow.left.and.right.righttriangle.left.righttriangle.right @arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right 0 0 114 106
    arrow.left.and.right.righttriangle.left.righttriangle.right.fill @arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right.fill 0 0 114 106
    arrow.left.arrow.right M 88 29 H 5 M 30 4 L 4 29 L 30 54 M 7 86 H 90 M 65 61 L 91 86 L 65 111 s
    arrow.left.to.line =arrow.up.to.line >>>
    arrow.left.to.line.alt @arrow.left.to.line.compact 0 0 86 74
    arrow.left.to.line.compact =arrow.up.to.line.compact >>>
    arrow.merge =arrow.trianglehead.merge
    arrow.rectanglepath @arrow.trianglehead.rectanglepath 0 0 115 101
    arrow.right =arrow.up >
    arrow.right.and.line.vertical.and.arrow.left M 4 46 H 56 M 34 24 L 57 46 L 34 68 M 74.5 4 V 89 M 145 46 H 93 M 115 24 L 92 46 L 115 68 s
    arrow.right.arrow.left M 4 30 H 88 M 64 4 L 90 30 L 64 56 M 90 85 H 6 M 30 59 L 4 85 L 30 111 s
    arrow.right.arrow.left.circle @arrow.left.arrow.right.circle 0 0 100 100
    arrow.right.arrow.left.circle.fill @arrow.left.arrow.right.circle.fill 0 0 100 100
    arrow.right.arrow.left.square @arrow.left.arrow.right.square 0 0 90 90
    arrow.right.arrow.left.square.fill @arrow.left.arrow.right.square.fill 0 0 90 90
    arrow.right.doc.on.clipboard @arrow.right.page.on.clipboard 0 0 100 123
    arrow.right.to.line =arrow.up.to.line >
    arrow.right.to.line.alt @arrow.right.to.line.compact 0 0 86 74
    arrow.right.to.line.compact =arrow.up.to.line.compact >
    arrow.swap @arrow.trianglehead.swap 0 0 96 96
    arrow.triangle.2.circlepath @arrow.trianglehead.2.clockwise.rotate.90 0 0 119 100
    arrow.triangle.2.circlepath.camera @arrow.trianglehead.2.clockwise.rotate.90.camera 0 0 120 93
    arrow.triangle.2.circlepath.camera.fill @arrow.trianglehead.2.clockwise.rotate.90.camera.fill 0 0 120 93
    arrow.triangle.2.circlepath.circle @arrow.trianglehead.2.clockwise.rotate.90.circle 0 0 100 100
    arrow.triangle.2.circlepath.circle.fill @arrow.trianglehead.2.clockwise.rotate.90.circle.fill 0 0 100 100
    arrow.triangle.2.circlepath.doc.on.clipboard @arrow.trianglehead.2.clockwise.rotate.90.page.on.clipboard 0 0 100 123
    arrow.triangle.2.circlepath.icloud @arrow.trianglehead.2.clockwise.rotate.90.icloud 0 0 123 85
    arrow.triangle.2.circlepath.icloud.fill @arrow.trianglehead.2.clockwise.rotate.90.icloud.fill 0 0 123 85
    arrow.triangle.branch @arrow.trianglehead.branch 0 0 90 91
    arrow.triangle.capsulepath @arrow.trianglehead.topright.capsulepath.clockwise 0 0 71 105
    arrow.triangle.merge @arrow.trianglehead.merge 0 0 58 96
    arrow.triangle.pull @arrow.trianglehead.pull 0 0 50 96
    arrow.triangle.swap @arrow.trianglehead.swap 0 0 96 96
    arrow.triangle.turn.up.right.circle @arrow.trianglehead.turn.up.right.circle 0 0 100 100
    arrow.triangle.turn.up.right.circle.fill @arrow.trianglehead.turn.up.right.circle.fill 0 0 100 100
    arrow.triangle.turn.up.right.diamond @arrow.trianglehead.turn.up.right.diamond 0 0 111 111
    arrow.triangle.turn.up.right.diamond.fill @arrow.trianglehead.turn.up.right.diamond.fill 0 0 111 111
    arrow.trianglehead.2.clockwise =arrow.trianglehead.2.clockwise.rotate.90 >
    arrow.trianglehead.2.clockwise.rotate.90 M 20 46 C 22 22 40 5 60 5 C 76 5 90 14 97 28 M 99 54 C 97 78 79 95 59 95 C 43 95 29 86 22 72 s M 78 26 H 116 L 99 50 Z g 3 M 41 74 H 3 L 20 50 Z g 3 $ 36 27 47 46
    arrow.trianglehead.2.clockwise.rotate.90.camera M 17 22 H 34 L 41 12 Q 44 8 49 8 H 71 Q 76 8 79 12 L 86 22 H 103 Q 115.5 22 115.5 34 V 77 Q 115.5 89 103 89 H 17 Q 4.5 89 4.5 77 V 34 Q 4.5 22 17 22 Z s A 60 54 20 -170 -20 s A 60 54 20 10 160 s M 86 42 L 82 58 L 70 48 Z g 1 M 34 66 L 38 50 L 50 60 Z g 1
    arrow.trianglehead.2.counterclockwise =arrow.trianglehead.2.clockwise |
    arrow.trianglehead.2.counterclockwise.rotate.90 =arrow.trianglehead.2.clockwise.rotate.90 |
    arrow.trianglehead.branch M 46 92 V 50 C 46 36 20 40 20 22 M 46 50 C 46 36 72 40 72 22 s M 20 0 L 36 24 H 4 Z g 3 M 72 0 L 88 24 H 56 Z g 3
    arrow.trianglehead.clockwise A 50 60 45 -62 210 s M 48 1 L 74 20 L 49 38 Z g 3 $ 24 36 52 48
    arrow.trianglehead.clockwise.rotate.90 =arrow.trianglehead.clockwise >
    arrow.trianglehead.counterclockwise =arrow.trianglehead.clockwise |
    arrow.trianglehead.counterclockwise.rotate.90 =arrow.trianglehead.counterclockwise >>>
    arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right M 48 46 V 102 H 6 Z s M 66 46 V 102 H 108 Z s M 24 14 H 90 s M 24 0 L 2 14 L 24 28 Z g 3 M 90 0 L 112 14 L 90 28 Z g 3
    arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right.fill M 48 46 V 102 H 6 Z s M 66 46 V 102 H 108 Z g 8 M 24 14 H 90 s M 24 0 L 2 14 L 24 28 Z g 3 M 90 0 L 112 14 L 90 28 Z g 3
    arrow.trianglehead.merge M 4 92 C 4 66 30 62 30 40 M 56 92 C 56 66 30 62 30 40 V 26 s M 30 0 L 46 25 H 14 Z g 3
    arrow.trianglehead.pull O 11 86 7 s M 11 78 V 24 s M 11 0 L 24 22 H -2 Z g 3 O 39 86 7 s M 39 78 V 34 Q 39 20 28 20 s
    arrow.trianglehead.swap M 20 92 C 20 60 76 50 76 20 M 76 92 C 76 74 66 64 57 58 M 20 20 C 20 34 28 42 37 48 s M 20 0 L 37 24 H 3 Z g 3 M 76 0 L 93 24 H 59 Z g 3
    arrow.trianglehead.turn.up.right M 5 86 V 48 Q 5 28 23 28 H 42 s M 42 8 L 70 28 L 42 48 Z g 5
    arrow.trianglehead.turn.up.right.circle @circle 0 0 100 100 @arrow.trianglehead.turn.up.right 26 26 46 42
    arrow.trianglehead.up.and.down.righttriangle.up.righttriangle.down =arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right > |
    arrow.trianglehead.up.and.down.righttriangle.up.righttriangle.down.fill =arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right.fill > |
    arrow.turn.down.left =arrow.turn.down.right |
    arrow.turn.down.right M 5 4 V 32 Q 5 46 19 46 H 86 M 60 18 L 88 46 L 60 74 s
    arrow.turn.left.down =arrow.turn.right.down |
    arrow.turn.left.up =arrow.turn.right.up |
    arrow.turn.right.down =arrow.turn.up.right >
    arrow.turn.right.up =arrow.turn.down.right >>>
    arrow.turn.up.forward.iphone @iphone 69 0 63 103 M 6 80 V 54 Q 6 40 20 40 H 54 M 38 22 L 56 40 L 38 58 s
    arrow.turn.up.left =arrow.turn.up.right |
    arrow.turn.up.right M 5 74 V 46 Q 5 32 19 32 H 86 M 60 4 L 88 32 L 60 60 s
    arrow.up M 37 89 V 5 M 4 38 L 37 4 L 70 38 s
    arrow.up.and.down =arrow.left.and.right >
    arrow.up.and.down.and.arrow.left.and.right M 60 5 V 115 M 5 60 H 115 M 44 20 L 60 4 L 76 20 M 44 100 L 60 116 L 76 100 M 20 44 L 4 60 L 20 76 M 100 44 L 116 60 L 100 76 s
    arrow.up.and.down.and.sparkles M 20 4 V 92 M 4 20 L 20 4 L 36 20 M 4 76 L 20 92 L 36 76 s @sparkles 54 4 76 88
    arrow.up.and.down.righttriangle.up.fill.righttriangle.down.fill @arrow.trianglehead.up.and.down.righttriangle.up.righttriangle.down.fill 0 0 106 114
    arrow.up.and.down.righttriangle.up.righttriangle.down @arrow.trianglehead.up.and.down.righttriangle.up.righttriangle.down 0 0 107 114
    arrow.up.and.down.righttriangle.up.righttriangle.down.fill @arrow.trianglehead.up.and.down.righttriangle.up.righttriangle.down.fill 0 0 106 114
    arrow.up.and.down.text.horizontal M 20 4 V 86 M 4 20 L 20 4 L 36 20 M 4 70 L 20 86 L 36 70 M 56 20 H 125 M 56 45 H 125 M 56 70 H 104 s
    arrow.up.and.line.horizontal.and.arrow.down M 45.5 42 V 4 M 30 19 L 45.5 4 L 61 19 M 45.5 74 V 112 M 30 97 L 45.5 112 L 61 97 M 4 58 H 87 s
    arrow.up.and.person.rectangle.turn.left @arrow.up.and.person.rectangle.turn.right 0 0 125 105
    arrow.up.and.person.rectangle.turn.right R 4 38 92 63 12 s E 50 58 9 10 f M 32 86 C 32 76 40 72 50 72 C 60 72 68 76 68 86 Z g 2 M 20 26 V 20 Q 20 6 34 6 H 98 Q 112 6 112 20 V 46 M 100 34 L 112 47 L 124 34 s
    arrow.up.arrow.down M 29 88 V 5 M 4 30 L 29 4 L 54 30 M 86 8 V 91 M 61 66 L 86 92 L 111 66 s
    arrow.up.backward =arrow.up.left
    arrow.up.backward.and.arrow.down.forward =arrow.up.left.and.arrow.down.right
    arrow.up.bin @xmark.bin.plain 0 0 117 90 M 58.5 72 V 34 M 44 46 L 58.5 32 L 73 46 s
    arrow.up.doc @arrow.up.document 0 0 82 105
    arrow.up.doc.fill @arrow.up.document.fill 0 0 82 105
    arrow.up.doc.on.clipboard @arrow.up.page.on.clipboard 0 0 100 123
    arrow.up.document @document 0 0 82 105 M 41 86 V 52 M 26 66 L 41 51 L 56 66 s
    arrow.up.document.fill @document.fill 0 0 82 105 M 41 88 V 54 M 26 68 L 41 53 L 56 68 k 1
    arrow.up.forward =arrow.up.right
    arrow.up.forward.and.arrow.down.backward =arrow.up.right.and.arrow.down.left
    arrow.up.left =arrow.up.right |
    arrow.up.left.and.arrow.down.right M 37 38 L 5 5 M 4 32 V 4 H 32 M 56 56 L 88 89 M 61 90 H 89 V 62 s
    arrow.up.left.and.down.right.and.arrow.up.right.and.down.left M 4 28 V 4 H 28 M 67 4 H 91 V 28 M 91 67 V 91 H 67 M 28 91 H 4 V 67 M 6 6 L 89 89 M 89 6 L 6 89 s
    arrow.up.left.arrow.down.right M 50 66 L 6 6 M 4 34 V 4 H 34 M 58 42 L 103 103 M 75 105 H 105 V 75 s
    arrow.up.right M 5 68 L 67 6 M 22 5 H 68 V 51 s
    arrow.up.right.and.arrow.down.left =arrow.up.left.and.arrow.down.right |
    arrow.up.right.diamond @arrow.trianglehead.turn.up.right.diamond 0 0 111 111
    arrow.up.right.diamond.fill @arrow.trianglehead.turn.up.right.diamond.fill 0 0 111 111
    arrow.up.right.video @video 0 0 121 80 M 28 54 L 56 26 M 34 25 H 57 V 48 s
    arrow.up.to.line M 4 4 H 70 M 37 98 V 20 M 6 51 L 37 19 L 68 51 s
    arrow.up.to.line.alt @arrow.up.to.line.compact 0 0 74 86
    arrow.up.to.line.compact M 4 4 H 70 M 37 82 V 20 M 6 51 L 37 19 L 68 51 s
    arrow.up.trash @trash 0 0 95 110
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
    arrowtriangle.left.fill.and.line.vertical.and.arrowtriangle.right.fill @arrowtriangle.left.and.line.vertical.and.arrowtriangle.right.fill 0 0 145 102
    arrowtriangle.right =arrowtriangle.up >
    arrowtriangle.right.and.line.vertical.and.arrowtriangle.left M 4 20 Q 4 16 8 18 L 47 47 Q 50 50 47 53 L 8 82 Q 4 84 4 80 Z s M 72 4 V 96 s M 140 20 Q 140 16 136 18 L 97 47 Q 94 50 97 53 L 136 82 Q 140 84 140 80 Z s
    arrowtriangle.right.fill.and.line.vertical.and.arrowtriangle.left.fill @arrowtriangle.right.and.line.vertical.and.arrowtriangle.left.fill 0 0 133 102
    arrowtriangle.up M 31 9 Q 38 0 45 9 L 74 62 Q 80 75 66 75 H 10 Q -4 75 2 62 Z s
    aspectratio R 4 4 107 82 14 s M 18 34 V 18 H 36 M 79 72 H 97 V 56 s
    asterisk M 40 4 V 84 M 4 24 L 76 64 M 76 24 L 4 64 s
    at M 72 30 V 58 C 72 78 97 76 97 52 C 97 24 78 4 51 4 C 23 4 4 24 4 52 C 4 80 23 100 51 100 C 62 100 70 97 77 92 s O 51 52 21 s
    atom E 53 59 18 54 s M 99.8 86 C 95 94 70 86 44 71 C 18 56 2 40 6.2 32 C 11 24 36 32 62 47 C 88 62 104 78 99.8 86 Z s M 6.2 86 C 11 94 36 86 62 71 C 88 56 104 40 99.8 32 C 95 24 70 32 44 47 C 18 62 2 78 6.2 86 Z s O 53 59 6 f
    australian.football =american.football
    australiandollarsign TA$ 0 0 70 f
    australiandollarsign.arrow.circlepath @australiandollarsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    australsign T₳ 0 0 70 f
    australsign.arrow.circlepath @australsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    auto.brakesignal @automatic.brakesignal 0 0 139 95
    auto.headlight.high.beam @automatic.headlight.high.beam 0 0 127 81
    auto.headlight.high.beam.fill @automatic.headlight.high.beam.fill 0 0 127 81
    auto.headlight.low.beam @automatic.headlight.low.beam 0 0 127 85
    auto.headlight.low.beam.fill @automatic.headlight.low.beam.fill 0 0 127 85
    autostartstop A 50 54 44 -60 240 s M 72 4 L 82 20 L 64 26 s TA 50 54 40 f
    av.remote R 4 4 48 106 12 s O 28 28 9 s O 18 56 3 f O 28 56 3 f O 38 56 3 f O 18 70 3 f O 28 70 3 f O 38 70 3 f O 18 84 3 f O 28 84 3 f O 38 84 3 f
    axel.2 @axle.2 0 0 89 105
    axel.2.front.and.rear.engaged @axle.2.front.and.rear.engaged 0 0 89 105
    axel.2.front.engaged @axle.2.front.engaged 0 0 89 105
    axel.2.rear.engaged @axle.2.rear.engaged 0 0 89 105
    backpack M 12 40 C 12 20 24 12 44 12 C 64 12 76 20 76 40 V 92 Q 76 104 64 104 H 24 Q 12 104 12 92 Z s M 32 12 C 32 2 56 2 56 12 M 12 70 H 76 M 54 64 V 78 M 30 34 H 58 s
    backward =forward |
    backward.end =forward.end |
    backward.end.alt =forward.end.alt |
    backward.frame =forward.frame |
    backward.frame.fill =forward.frame.fill |
    bag M 14 28 H 73 Q 80 28 81 35 L 83 82 Q 84 94 72 94 H 15 Q 3 94 4 82 L 6 35 Q 7 28 14 28 Z s M 27 40 V 20 C 27 10 34 4 43.5 4 C 53 4 60 10 60 20 V 40 s $ 22 46 43 38
    bag.fill M 14 28 H 73 Q 80 28 81 35 L 83 82 Q 84 94 72 94 H 15 Q 3 94 4 82 L 6 35 Q 7 28 14 28 Z g 8 M 27 28 V 20 C 27 10 34 4 43.5 4 C 53 4 60 10 60 20 V 28 s M 27 32 V 42 M 60 32 V 42 k 1
    bahtsign T฿ 0 0 70 f
    bahtsign.arrow.circlepath @bahtsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    balloon M 31.5 94 C 14 86 4 64 4 42 C 4 18 16 4 31.5 4 C 47 4 59 18 59 42 C 59 64 49 86 31.5 94 Z M 31.5 100 C 26 112 38 116 31.5 129 s M 16 38 C 16 28 22 20 30 20 t
    balloon.2 @balloon 0 0 54 112 @balloon 42 22 52 112
    bandage M 64 8 L 104 48 Q 112 58 104 68 L 68 104 Q 58 112 48 104 L 8 64 Q 0 54 8 44 L 44 8 Q 54 0 64 8 Z M 28 26 L 86 84 M 84 28 L 26 86 s O 56 46 3.6 f O 56 66 3.6 f O 46 56 3.6 f O 66 56 3.6 f
    banknote R 4 4 121 73 12 s O 64.5 40.5 16 s O 22 40.5 4.5 f O 107 40.5 4.5 f
    barcode M 4 4 V 71 M 18 4 V 58 M 32 4 V 58 M 47.5 4 V 71 M 62 4 V 58 M 77 4 V 58 M 91 4 V 71 s
    barcode.viewfinder @viewfinder 0 0 96 96 M 24 28 V 68 M 36 28 V 68 M 60 28 V 68 M 72 28 V 68 t M 48 28 V 68 w 1.6
    barometer O 50 50 46 s A 50 50 30 150 390 t M 50 50 L 66 32 s O 50 50 6 f
    baseball O 50 50 46 s M 16 22 C 36 36 36 64 16 78 M 84 22 C 64 36 64 64 84 78 s
    baseball.diamond.bases M 69.5 4 L 132 36 L 69.5 68 L 7 36 Z s M 69.5 -2 L 82 5 L 69.5 12 L 57 5 Z h g 3
    basket M 4 36 H 112 L 102 84 Q 100 92 91 92 H 25 Q 16 92 14 84 Z s M 30 36 L 46 4 M 86 36 L 70 4 M 36 54 L 40 76 M 58 54 V 76 M 80 54 L 76 76 s
    basketball O 50 50 46 s M 50 4 V 96 M 4 50 H 96 M 17 19 C 38 36 38 64 17 81 M 83 19 C 62 36 62 64 83 81 t
    bathtub M 14 42 V 14 C 14 0 40 0 42 12 M 30 16 H 54 M 4 44 H 125 V 48 C 125 62 112 68 98 68 H 31 C 17 68 4 62 4 48 Z M 24 68 L 20 74 M 104 68 L 108 74 s
    battery.0 @battery.0percent 0 0 145 66
    battery.0percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f
    battery.100 @battery.100percent 0 0 145 66
    battery.100.bolt @battery.100percent.bolt 0 0 145 66
    battery.100.bolt.rtl @battery.100percent.bolt.rtl 0 0 145 66
    battery.100.circle @battery.100percent.circle 0 0 100 100
    battery.100.circle.fill @battery.100percent.circle.fill 0 0 100 100
    battery.100percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 100 38 7 f
    battery.100percent.bolt @battery.100percent 0 0 145 66 M 72 12 L 52 36 H 64 L 58 54 L 80 30 H 68 Z h g 2
    battery.25 @battery.25percent 0 0 145 66
    battery.25percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 27 38 7 f
    battery.50 @battery.50percent 0 0 145 66
    battery.50percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 50 38 7 f
    battery.75 @battery.75percent 0 0 145 66
    battery.75percent R 4 4 120 58 15 s M 133 24 C 143 27 143 39 133 42 Z f R 14 14 75 38 7 f
    batteryblock M 4 26 Q 4 14 16 14 H 99 Q 111 14 111 26 V 68 Q 111 80 99 80 H 16 Q 4 80 4 68 Z M 20 14 V 4 H 36 V 14 M 79 14 V 4 H 95 V 14 s M 20 46 H 42 M 73 46 H 95 M 84 35 V 57 s
    beach.umbrella M 20 64 C 10 36 30 8 56 4 C 82 2 98 20 95 44 Z M 56 50 L 76 112 M 4 112 H 95 M 44 4 C 36 20 40 40 46 54 M 62 4 C 74 16 78 32 74 46 s
    beats.fit.pro @beats.fitpro 0 0 154 79
    beats.fit.pro.chargingcase @beats.fitpro.chargingcase 0 0 133 81
    beats.fit.pro.chargingcase.fill @beats.fitpro.chargingcase.fill 0 0 133 81
    beats.fit.pro.left @beats.fitpro.left 0 0 80 86
    beats.fit.pro.right @beats.fitpro.right 0 0 80 86
    beats.powerbeatspro @beats.powerbeats.pro 0 0 133 90
    beats.powerbeatspro.chargingcase @beats.powerbeats.pro.chargingcase 0 0 97 97
    beats.powerbeatspro.chargingcase.fill @beats.powerbeats.pro.chargingcase.fill 0 0 97 97
    beats.powerbeatspro.left @beats.powerbeats.pro.left 0 0 67 94
    beats.powerbeatspro.right @beats.powerbeats.pro.right 0 0 67 94
    beats.studiobud.left @beats.studiobuds.left 0 0 84 78
    beats.studiobud.right @beats.studiobuds.right 0 0 84 78
    beats.studiobudsplus @beats.studiobuds.plus 0 0 166 75
    beats.studiobudsplus.chargingcase @beats.studiobuds.plus.chargingcase 0 0 125 88
    beats.studiobudsplus.chargingcase.fill @beats.studiobuds.plus.chargingcase.fill 0 0 125 90
    beats.studiobudsplus.left @beats.studiobuds.plus.left 0 0 84 78
    beats.studiobudsplus.right @beats.studiobuds.plus.right 0 0 84 78
    bed.double M 5 78 V 46 Q 5 36 15 36 H 125 Q 135 36 135 46 V 78 M 5 60 H 135 M 18 36 V 14 Q 18 4 28 4 H 112 Q 122 4 122 14 V 36 s M 32 35 V 28 Q 32 21 39 21 H 56 Q 63 21 63 28 V 35 M 77 35 V 28 Q 77 21 84 21 H 101 Q 108 21 108 28 V 35 s
    bell M 12 77 Q 4.5 77 4.5 70 C 4.5 64 17 58 17 40 C 17 18 29 8 46 8 C 63 8 75 18 75 40 C 75 58 87.5 64 87.5 70 Q 87.5 77 80 77 Z s M 32 86 Q 34 102 46 102 Q 58 102 60 86 Z f $ 28 24 36 38
    bell.and.waveform @bell.badge.waveform 0 0 101 107
    bell.and.waveform.fill @bell.badge.waveform.fill 0 0 101 109
    bell.and.waves.left.and.right @bell 41 0 92 101 %1/2 A 87 46 58 150 205 s A 87 46 58 -25 30 s %2/2 A 87 46 82 155 200 s A 87 46 82 -20 25 s
    bicycle O 32 66 28 s O 126 66 28 s M 32 66 L 58 24 H 108 L 76 66 Z L 50 8 M 38 6 H 62 M 76 66 H 32 M 126 66 L 100 5 H 116 s
    bin.xmark @xmark.bin 0 0 117 90
    bin.xmark.fill @xmark.bin.fill 0 0 116 90
    binoculars M 10 50 L 22 16 Q 25 4 36 4 Q 48 4 48 16 V 24 H 77 V 16 Q 77 4 89 4 Q 100 4 103 16 L 115 50 M 48 24 V 62 M 77 24 V 62 M 48 42 H 77 s O 26 66 22 s O 99 66 22 s
    bird M 4 36 L 26 28 C 30 8 60 0 74 18 C 82 28 84 40 92 52 L 110 84 H 90 L 74 76 C 60 96 30 90 24 66 C 20 54 24 48 24 40 Z s M 50 92 V 122 M 66 90 V 122 M 40 124 H 78 M 44 46 C 44 64 56 72 72 74 s O 44 24 4 f
    birthday.cake M 8 100 V 62 Q 8 50 20 50 H 92 Q 104 50 104 62 V 100 M 4 102 H 108 M 8 74 C 20 86 28 86 40 74 C 50 86 62 86 72 74 C 84 86 92 86 104 74 M 32 50 V 28 M 56 50 V 28 M 80 50 V 28 s O 32 12 5 f O 56 12 5 f O 80 12 5 f
    bitcoinsign T₿ 0 0 70 f
    bitcoinsign.arrow.circlepath @bitcoinsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    blinds.horizontal.closed M 4 4 H 100 M 10 22 H 94 M 10 40 H 94 M 10 58 H 94 M 10 76 H 94 M 10 96 H 94 s
    blinds.horizontal.open M 4 4 H 100 M 10 18 H 94 M 10 32 H 94 M 10 46 H 94 M 52 46 V 96 s
    blinds.vertical.closed M 4 4 H 100 M 14 6 V 96 M 33 6 V 96 M 52 6 V 96 M 71 6 V 96 M 90 6 V 96 s
    blinds.vertical.open M 4 4 H 100 M 10 6 V 96 M 24 6 V 96 M 80 6 V 96 M 94 6 V 96 s
    bold M 0 0 H 32 C 56 0 58 28 40 34 C 64 39 62 71 33 71 H 0 Z f M 15 13 H 30 C 41 13 41 29 30 29 H 15 Z x M 15 42 H 32 C 46 42 46 58 32 58 H 15 Z x
    bold.italic.underline TB 30 36 64 f M 78 4 H 100 M 62 68 H 84 M 90 4 L 72 68 s M 126 4 V 38 C 126 76 168 76 168 38 V 4 M 124 83 H 172 s
    bold.underline TB 30 36 64 f M 72 4 V 38 C 72 76 112 76 112 38 V 4 M 68 83 H 116 s
    bolt M 46 5 L 5 62 L 33 62 L 24 105 L 65 46 L 37 46 Z s
    bolt.badge.a @bolt.badge.automatic 0 0 91 110
    bolt.badge.a.fill @bolt.badge.automatic.fill 0 0 91 110
    bolt.batteryblock M 4 26 Q 4 14 16 14 H 99 Q 111 14 111 26 V 68 Q 111 80 99 80 H 16 Q 4 80 4 68 Z M 20 14 V 4 H 36 V 14 M 79 14 V 4 H 95 V 14 s M 62 24 L 42 50 H 55 L 50 70 L 72 44 H 59 Z g 3
    bolt.car @car 0 0 116 91 M 62 48 L 46 70 H 57 L 54 86 L 70 62 H 60 Z h g 2
    bolt.fill.batteryblock @bolt.batteryblock 0 0 115 84
    bolt.fill.batteryblock.fill @bolt.batteryblock.fill 0 0 115 84
    bolt.horizontal M 130 34 L 50 5 L 50 31 L 5 31 L 85 55 L 85 34 Z s
    bolt.ring.closed O 50 50 46 s M 56 18 L 32 54 H 48 L 44 82 L 68 46 H 52 Z g 3
    bonjour O 55 54 7 f A 55 54 22 200 340 s A 55 54 36 200 340 s A 55 54 50 200 340 s M 30 72 C 42 88 68 88 80 72 M 20 82 C 38 102 72 102 90 82 s
    book M 54.5 18 C 44 6 20 2 4.5 10 V 78 C 20 70 44 74 54.5 86 C 65 74 89 70 104.5 78 V 10 C 89 2 65 6 54.5 18 V 86 s
    book.closed M 16 101 C 8 101 4 95 4 88 V 19 C 4 10 10 4 19 4 H 70 Q 78 4 78 12 V 78 H 17 C 0 78 0 101 17 101 H 78 M 72 79 V 100 s $ 22 16 42 46
    book.closed.fill M 16 101 C 8 101 4 95 4 88 V 19 C 4 10 10 4 19 4 H 70 Q 78 4 78 12 V 78 H 17 C 0 78 0 101 17 101 Z g 8 M 78 101 H 16 M 74 78 V 101 s M 20 89.5 H 66 y
    book.fill M 50 20 C 40 8 20 4 4.5 12 V 78 C 20 70 40 74 50 84 Z g 8 M 59 20 C 69 8 89 4 104.5 12 V 78 C 89 70 69 74 59 84 Z g 8
    book.pages M 12 4 H 76 Q 84 4 84 12 V 98 Q 84 106 76 106 H 12 Q 4 106 4 98 V 12 Q 4 4 12 4 Z s M 22 26 H 66 M 22 42 H 66 M 22 58 H 66 M 22 74 H 48 t
    bookmark M 4 16 Q 4 4 16 4 H 50 Q 62 4 62 16 V 101 L 33 76 L 4 101 Z s
    books.vertical R 4 17 18 84 4 t R 33 34 20 67 4 t R 65 4 19 97 4 t M 92 22 L 108 20 L 119 98 L 103 101 Z t M 35 49 H 51 M 35 86 H 51 t
    books.vertical.fill R 0 13 25 92 6 f R 29 30 28 75 6 f R 61 0 27 105 6 f M 92 22 L 109 19 L 121 100 L 104 103 Z g 6 M 37 44 H 49 M 37 91 H 49 y
    box.truck =truck.box
    box.truck.badge.clock @truck.box.badge.clock 0 0 154 116
    box.truck.badge.clock.fill @truck.box.badge.clock.fill 0 0 154 114
    box.truck.badge.clock.fill.rtl @truck.box.badge.clock.fill.rtl 0 0 154 114
    box.truck.badge.clock.rtl @truck.box.badge.clock.rtl 0 0 154 116
    box.truck.fill @truck.box.fill 0 0 142 103
    brain M 64 16 C 56 2 36 2 32 18 C 18 18 10 32 16 44 C 2 54 4 76 20 82 C 24 98 48 102 60 90 L 64 88 C 78 104 104 100 108 82 C 124 76 126 54 112 44 C 118 32 110 18 96 18 C 92 2 72 2 64 16 Z s M 64 18 V 88 M 34 20 C 36 30 46 30 48 38 M 20 48 C 32 46 36 56 32 64 M 48 86 C 50 74 44 70 38 70 M 94 20 C 92 30 82 30 80 38 M 108 48 C 96 46 92 56 96 64 M 80 86 C 78 74 84 70 90 70 t
    brain.head.profile M 30 112 V 92 H 20 C 12 92 10 88 10 80 V 70 L 4 64 L 12 46 C 12 18 30 4 52 4 C 76 4 93 22 93 46 C 93 62 86 72 78 80 V 112 M 36 36 C 36 24 52 24 54 32 C 66 28 74 40 66 48 C 72 60 56 66 52 58 C 42 64 32 54 38 46 C 32 42 32 38 36 36 s
    brakesignal O 69.5 47.5 36 s A 69.5 47.5 60 145 215 s A 69.5 47.5 60 -35 35 s M 69.5 28 V 54 w 1.2 O 69.5 67 5 f
    brazilianrealsign TR$ 0 0 70 f
    brazilianrealsign.arrow.circlepath @brazilianrealsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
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
    bubbles.and.sparkles O 36 62 30 s O 80 82 15 s O 76 46 9 s @sparkles 52 0 48 44
    building M 4 111 V 18 Q 4 4 18 4 H 52 Q 66 4 66 18 V 111 Z s M 24 22 H 26 M 44 22 H 46 M 24 40 H 26 M 44 40 H 46 M 24 58 H 26 M 44 58 H 46 w 1.4 M 25 110 V 82 H 45 V 110 s
    building.2 M 62 110 H 14 Q 4 110 4 100 V 14 Q 4 4 14 4 H 52 Q 62 4 62 14 Z s M 64 42 H 82 Q 91 42 91 52 V 100 Q 91 110 81 110 H 64 s M 22 24 H 24 M 42 24 H 44 M 22 42 H 24 M 42 42 H 44 M 22 60 H 24 M 42 60 H 44 w 1.4 M 76 62 H 77 M 76 80 H 77 w 1.4 M 24 109 V 84 H 42 V 109 s
    building.2.fill M 58 110 H 46 V 86 H 20 V 110 H 14 Q 4 110 4 100 V 14 Q 4 4 14 4 H 48 Q 58 4 58 14 Z g 8 M 70 44 H 82 Q 91 44 91 54 V 100 Q 91 110 81 110 H 70 Z g 8 M 20 24 H 24 M 38 24 H 42 M 20 42 H 24 M 38 42 H 42 M 20 60 H 24 M 38 60 H 42 k 1.2 M 79 62 H 81 M 79 80 H 81 k 1.2
    building.columns M 4 32 L 51 6 Q 54.5 4 58 6 L 105 32 V 38 H 4 Z s M 18 40 V 82 M 42 40 V 82 M 67 40 V 82 M 91 40 V 82 M 11 86 H 98 M 4 100 H 105 s O 54.5 24 4 f
    building.columns.fill M 4 30 L 51 6 Q 54.5 4 58 6 L 105 30 V 38 H 4 Z g 8 M 20 46 V 78 M 43 46 V 78 M 66 46 V 78 M 89 46 V 78 w 1.5 M 11 86 H 98 M 4 100 H 105 s O 54.5 24 5 i
    burn O 50 50 46 s @flame 28 18 44 58
    burst M 63 -2 73.9 19.4 94 6.3 92.7 30.3 116.7 29 103.6 49.1 125 60 103.6 70.9 116.7 91 92.7 89.7 94 113.7 73.9 100.6 63 122 52.1 100.6 32 113.7 33.3 89.7 9.3 91 22.4 70.9 1 60 22.4 49.1 9.3 29 33.3 30.3 32 6.3 52.1 19.4 Z s
    bus M 4.5 24 C 4.5 8 24 4.5 54.5 4.5 C 85 4.5 104.5 8 104.5 24 V 90 Q 104.5 96 98 96 H 11 Q 4.5 96 4.5 90 Z s M 5 62 H 104 M 24 16 H 85 M 16 98 V 104 Q 16 110 22 110 H 26 Q 32 110 32 104 V 98 M 77 98 V 104 Q 77 110 83 110 H 87 Q 93 110 93 104 V 98 s O 25 79 6 f O 84 79 6 f
    bus.doubledecker @bus 0 0 109 114 M 5 36 H 104 t
    bus.fill M 2 24 C 2 6 22 2 53.5 2 C 85 2 105 6 105 24 V 96 Q 105 101 99 101 H 92 V 106 Q 92 113 85 113 H 82 Q 75 113 75 106 V 101 H 32 V 106 Q 32 113 25 113 H 22 Q 15 113 15 106 V 101 H 8 Q 2 101 2 96 Z f R 12 24 83 40 7 i M 36 13 H 71 j O 24 81 7 i O 83 81 7 i
    button.programmable O 50 50 46 s O 50 50 30 t
    cabinet R 4 4 71 104 12 s M 5 56 H 75 M 32 28 H 47 M 32 80 H 47 s
    cable.connector R 8 4 16 26 4 t M 4 30 H 28 V 80 H 4 Z M 16 82 V 107 s
    cable.connector.horizontal =cable.connector >
    cablecar M 4 12 L 98 4 M 51 8 V 30 M 20 30 H 82 Q 92 30 92 42 V 96 Q 92 114 74 114 H 28 Q 10 114 10 96 V 42 Q 10 30 20 30 Z M 10 72 H 92 M 51 32 V 72 s
    cablecar.fill M 4 12 L 98 4 M 51 8 V 30 s R 6 28 90 91 18 f R 18 42 28 28 5 i R 56 42 28 28 5 i
    calendar R 4.5 4.5 88 82 14 s M 5 27 H 92 s R 20 40 9 9 2 f R 36 40 9 9 2 f R 52 40 9 9 2 f R 68 40 9 9 2 f R 20 54 9 9 2 f R 36 54 9 9 2 f R 52 54 9 9 2 f R 68 54 9 9 2 f R 20 68 9 9 2 f R 36 68 9 9 2 f R 52 68 9 9 2 f $ 24 36 50 42
    calendar.day.timeline.leading =calendar.day.timeline.left
    calendar.day.timeline.left R 34 12 78 66 10 s M 20 4 V 86 M 6 45 H 20 M 48 30 H 96 M 48 60 H 80 s
    calendar.day.timeline.right =calendar.day.timeline.left |
    calendar.day.timeline.trailing =calendar.day.timeline.right
    camera M 17 17 H 34 L 41 8 Q 44 4.5 49 4.5 H 71 Q 76 4.5 79 8 L 86 17 H 103 Q 115.5 17 115.5 29.5 V 77 Q 115.5 89.5 103 89.5 H 17 Q 4.5 89.5 4.5 77 V 29.5 Q 4.5 17 17 17 Z s O 60 53 21 s O 98 34 5 f
    camera.aperture O 50 50 46 s M 96 50 55.2 69.3 M 73 89.8 35.9 64.1 M 27 89.8 30.7 44.8 M 4 50 44.8 30.7 M 27 10.2 64.1 35.9 M 73 10.2 69.3 55.2 s
    camera.fill.badge.ellipsis @camera.badge.ellipsis.fill 0 0 144 102
    camera.filters O 50 32 28 s O 32 62 28 s O 68 62 28 s
    camera.macro M 56 38 C 40 20 52 4 56 4 C 60 4 72 20 56 38 M 56 38 C 34 44 20 30 24 18 C 40 16 52 24 56 38 M 56 38 C 78 44 92 30 88 18 C 72 16 60 24 56 38 s M 56 38 V 100 M 56 100 C 56 72 32 64 4 66 C 8 90 30 102 56 100 C 82 102 104 90 108 66 C 80 64 56 72 56 100 s
    camera.metering.center.weighted R 4 4 107 82 14 s O 57.5 45 14 f A 57.5 45 26 120 240 s A 57.5 45 26 -60 60 s
    camera.metering.matrix R 4 4 107 82 14 s O 57.5 45 14 s M 4 45 H 40 M 75 45 H 111 M 57.5 4 V 28 M 57.5 62 V 86 s
    camera.metering.none R 4 4 107 82 14 s
    camera.metering.partial R 4 4 107 82 14 s A 57.5 45 22 120 240 s A 57.5 45 22 -60 60 s
    camera.metering.spot R 4 4 107 82 14 s O 57.5 45 9 f
    camera.rotate @arrow.trianglehead.2.clockwise.rotate.90.camera 0 0 120 93
    camera.rotate.fill @arrow.trianglehead.2.clockwise.rotate.90.camera.fill 0 0 120 93
    candybarphone R 4 4 51 89 12 s M 4 50 H 55 s R 14 14 31 24 4 t O 18 62 3 f O 30 62 3 f O 42 62 3 f O 18 74 3 f O 30 74 3 f O 42 74 3 f
    capslock M 51.5 4 L 96 46 Q 100 51 93 51 H 74 V 66 Q 74 74 66 74 H 37 Q 29 74 29 66 V 51 H 10 Q 3 51 7 46 Z s R 29 86 45 13 3 s
    capsule M 47 4 H 79 C 102.7 4 122 23.3 122 47 C 122 70.7 102.7 90 79 90 H 47 C 23.3 90 4 70.7 4 47 C 4 23.3 23.3 4 47 4 Z s
    capsule.inset.filled @inset.filled.capsule 0 0 125 94
    capsule.portrait =capsule >
    capsule.portrait.inset.filled @inset.filled.capsule.portrait 0 0 88 115
    captions.bubble @bubble 0 0 108 101 M 26 42 H 46 M 58 42 H 82 M 26 58 H 58 M 70 58 H 82 t
    car M 16 40 L 26 14 Q 29 4.5 40 4.5 H 76 Q 87 4.5 90 14 L 100 40 M 16 40 C 8 42 4.5 48 4.5 56 V 74 Q 4.5 78 8 78 H 108 Q 111.5 78 111.5 74 V 56 C 111.5 48 108 42 100 40 Z s M 12 80 V 84 Q 12 87 15 87 H 20 Q 23 87 23 84 V 80 M 93 80 V 84 Q 93 87 96 87 H 101 Q 104 87 104 84 V 80 s O 26 58 6 f O 90 58 6 f M 42 62 H 74 t
    car.fill M 14 36 L 24 12 Q 27 2 38 2 H 78 Q 89 2 92 12 L 102 36 C 110 39 114 46 114 54 V 84 Q 114 91 107 91 H 102 Q 95 91 95 84 V 80 H 21 V 84 Q 21 91 14 91 H 9 Q 2 91 2 84 V 54 C 2 46 6 39 14 36 Z f M 24 33 L 31 16 Q 33 11 38 11 H 78 Q 83 11 85 16 L 92 33 Z i O 24 57 7 i O 92 57 7 i M 42 60 H 74 j
    car.side M 4.5 48 C 4.5 38 14 33 32 31 L 58 11 Q 68 4.5 80 4.5 H 108 Q 120 4.5 128 11 L 146 31 C 164 33 170 38 170 49 V 58 Q 170 63 164 63 H 154 M 114 63 H 64 M 26 63 H 10 Q 4.5 63 4.5 58 Z M 88 5 V 30 M 36 32 H 146 s O 45 62 13 s O 133 62 13 s
    car.top.frontleft.arrowtriangle @car.top.arrowtriangle.front.left 0 0 113 126
    car.top.frontleft.arrowtriangle.fill @car.top.arrowtriangle.front.left.fill 0 0 113 126
    car.top.frontright.arrowtriangle @car.top.arrowtriangle.front.right 0 0 113 126
    car.top.frontright.arrowtriangle.fill @car.top.arrowtriangle.front.right.fill 0 0 113 126
    car.top.rearleft.arrowtriangle @car.top.arrowtriangle.rear.left 0 0 113 126
    car.top.rearleft.arrowtriangle.fill @car.top.arrowtriangle.rear.left.fill 0 0 113 126
    car.top.rearright.arrowtriangle @car.top.arrowtriangle.rear.right 0 0 113 126
    car.top.rearright.arrowtriangle.fill @car.top.arrowtriangle.rear.right.fill 0 0 113 126
    carbon.dioxide.cloud @cloud 0 0 117 92 TCO₂ 58 52 24 f
    carbon.monoxide.cloud @cloud 0 0 117 92 TCO 58 52 26 f
    carrot M 30 42 C 44 30 60 44 52 60 C 44 76 24 92 6 98 C 10 78 20 54 30 42 Z s M 52 36 C 52 18 66 8 78 4 C 76 12 78 18 72 28 C 82 22 90 24 98 24 C 92 40 78 48 62 46 s
    cart M 4.5 5 H 17 Q 22 5 23 10 L 34 62 Q 36 70 44 70 H 96 s M 25 18 H 103 Q 109.5 18 108 25 L 101 49 Q 99.5 54.5 94 55 L 33 58 s O 45 88 8 f O 89 88 8 f
    cart.fill M 4.5 5 H 17 Q 22 5 23 10 L 34 62 Q 36 70 44 70 H 96 s M 25 18 H 103 Q 109.5 18 108 25 L 101 49 Q 99.5 54.5 94 55 L 33 58 Z g 8 O 45 88 8 f O 89 88 8 f
    case R 4 18 105 72 13 s M 36 18 V 14 Q 36 4 46 4 H 67 Q 77 4 77 14 V 18 s
    cat M 20 60 C 14 40 16 18 20 6 C 32 10 42 18 46 24 C 60 20 74 20 88 24 C 92 18 102 10 114 6 C 118 18 120 40 114 60 C 116 92 92 109 67 109 C 42 109 18 92 20 60 Z s O 46 60 5.5 f O 88 60 5.5 f M 60 76 H 74 L 67 84 Z g 3 M 20 74 L 4 70 M 22 86 L 6 90 M 114 74 L 130 70 M 112 86 L 128 90 t
    cedisign T₵ 0 0 70 f
    cedisign.arrow.circlepath @cedisign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    cellularbars %1/4 R 0 60 20 25 6 f %2/4 R 34 42 20 43 6 f %3/4 R 68 22 20 63 6 f %4/4 R 102 0 22 85 6 f
    centsign T¢ 0 0 70 f
    centsign.arrow.circlepath @centsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    chair M 16 50 V 12 Q 16 4 24 4 H 56 Q 64 4 64 12 V 50 M 8 50 H 72 V 68 H 8 Z M 12 68 V 104 M 68 68 V 104 s
    chair.lounge M 10 10 L 30 60 H 110 M 30 60 L 18 92 M 100 60 L 110 92 s
    chandelier M 75.5 4 V 40 M 75.5 40 C 75.5 92 20 92 20 60 M 75.5 40 C 75.5 92 131 92 131 60 M 75.5 40 V 110 M 8 60 H 32 M 119 60 H 143 M 20 56 V 40 M 131 56 V 40 M 62 112 H 89 s
    character M 4 69 L 29.5 4 L 55 69 M 13 46 H 46 s
    character.book.closed @book.closed 0 0 82 105 @character 26 20 32 38
    character.cursor.ibeam M 4.5 84 L 29.7 18.5 L 55 84 M 13 62 H 46.5 s M 65 4 H 94 M 79.5 4 V 98 M 65 98 H 94 t
    character.textbox M 30 86 H 16 Q 4 86 4 74 V 16 Q 4 4 16 4 H 30 M 90 86 H 104 Q 116 86 116 74 V 16 Q 116 4 104 4 H 90 s M 36 66 L 60 20 L 84 66 M 45 50 H 75 s
    characters.lowercase Tabc 0 0 70 f
    characters.uppercase TABC 0 0 70 f
    chart.bar R 4 52 24 36 4 s R 50 30 24 58 4 s R 96 4 24 84 4 s
    chart.bar.doc.horizontal @chart.bar.horizontal.page 0 0 82 105
    chart.bar.doc.horizontal.fill @chart.bar.horizontal.page.fill 0 0 82 105
    chart.bar.fill R 0 50 33 41 5 f R 45 27 33 64 5 f R 90 0 33 91 5 f
    chart.bar.horizontal.page R 4 4 74 97 14 s M 20 30 H 44 M 20 52 H 60 M 20 74 H 52 w 1.5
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
    checkerboard.rectangle @rectangle.pattern.checkered 0 0 115 90
    checkerboard.shield @shield.pattern.checkered 0 0 81 99
    checklist M 4 22 L 13 32 L 30 9 M 4 80 L 13 90 L 30 67 s M 50 20 H 105 M 50 78 H 105 s
    checklist.checked O 16 18 16 f O 16 81 16 f M 9 18 L 14 23 L 23 12 y M 9 81 L 14 86 L 23 75 y M 48 18 H 105 M 48 81 H 105 s
    checklist.unchecked O 16 18 12.5 s O 16 81 12.5 s M 48 18 H 105 M 48 81 H 105 s
    checkmark M 4 50 L 29 80 L 80 4 s
    checkmark.gobackward @checkmark.arrow.trianglehead.counterclockwise 0 0 100 109
    checkmark.seal M 41.8 12.4 C 47.3 1 64.7 1 70.2 12.4 C 81.3 6.4 95.4 16.6 93.1 29.1 C 105.6 30.7 111 47.3 101.8 56 C 111 64.7 105.6 81.3 93.1 82.9 C 95.4 95.4 81.3 105.6 70.2 99.6 C 64.7 111 47.3 111 41.8 99.6 C 30.7 105.6 16.6 95.4 18.9 82.9 C 6.4 81.3 1 64.7 10.2 56 C 1 47.3 6.4 30.7 18.9 29.1 C 16.6 16.6 30.7 6.4 41.8 12.4 Z s M 37 57 L 50 73 L 76 37 s
    checkmark.shield @shield 0 0 81 99 M 25 50 L 36 63 L 57 33 s
    chevron.backward =chevron.left
    chevron.backward.2 =chevron.left.2
    chevron.backward.to.line =chevron.left.to.line
    chevron.compact.down M 4 4 L 43.5 21 L 83 4 s
    chevron.compact.left M 21 4 L 4 43.5 L 21 83 s
    chevron.compact.right M 4 4 L 21 43.5 L 4 83 s
    chevron.compact.up M 4 21 L 43.5 4 L 83 21 s
    chevron.down M 4 4 L 42.5 45 L 81 4 s
    chevron.down.2 M 4 4 L 42.5 42 L 81 4 M 4 46 L 42.5 84 L 81 46 s
    chevron.forward =chevron.right
    chevron.forward.2 =chevron.right.2
    chevron.forward.to.line =chevron.right.to.line
    chevron.left M 44 4 L 4 43 L 44 82 s
    chevron.left.2 M 44 4 L 4 43 L 44 82 M 88 4 L 48 43 L 88 82 s
    chevron.left.chevron.right M 40 4 L 4 42.5 L 40 81 M 77 4 L 113 42.5 L 77 81 s
    chevron.left.forwardslash.chevron.right M 36 15 L 4 47 L 36 79 M 101 15 L 133 47 L 101 79 M 80 4 L 57 90 s
    chevron.left.slash.chevron.right @chevron.left.forwardslash.chevron.right 0 0 137 92
    chevron.left.to.line =chevron.right.to.line |
    chevron.right M 4 4 L 44 43 L 4 82 s
    chevron.right.2 M 4 4 L 44 43 L 4 82 M 48 4 L 88 43 L 48 82 s
    chevron.right.to.line M 4 4 L 38 42.5 L 4 81 M 52 4 V 81 s
    chevron.up M 4 45 L 42.5 4 L 81 45 s
    chevron.up.2 M 4 42 L 42.5 4 L 81 42 M 4 84 L 42.5 46 L 81 84 s
    chevron.up.chevron.down M 4.5 33 L 32.5 5 L 60.5 33 M 4.5 62 L 32.5 90 L 60.5 62 s
    chevron.up.square @square 0 0 90 91 @chevron.up 24 32 42 24
    chineseyuanrenminbisign T¥ 0 0 70 f
    chineseyuanrenminbisign.arrow.circlepath @chineseyuanrenminbisign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    circle O 50 50 46 s
    circle.and.line.horizontal O 68.5 50 46 s M 4 50 H 133 s
    circle.bottomhalf.fill @circle.bottomhalf.filled 0 0 100 100
    circle.bottomhalf.filled O 50 50 46 s A 50 50 46 0 180 Z f
    circle.bottomrighthalf.checkered @circle.bottomrighthalf.pattern.checkered 0 0 100 100
    circle.bottomthird.split @sleep 0 0 100 100
    circle.dashed A 50 50 46 -99.9 -80.1 A 50 50 46 -63.9 -44.1 A 50 50 46 -27.9 -8.1 A 50 50 46 8.1 27.9 A 50 50 46 44.1 63.9 A 50 50 46 80.1 99.9 A 50 50 46 116.1 135.9 A 50 50 46 152.1 171.9 A 50 50 46 188.1 207.9 A 50 50 46 224.1 243.9 s $ 25 25 50 50
    circle.dashed.inset.fill @inset.filled.circle.dashed 0 0 100 100
    circle.dashed.inset.filled @inset.filled.circle.dashed 0 0 100 100
    circle.dotted O 49.5 5.5 5.5 O 71.5 11.4 5.5 O 87.6 27.5 5.5 O 93.5 49.5 5.5 O 87.6 71.5 5.5 O 71.5 87.6 5.5 O 49.5 93.5 5.5 O 27.5 87.6 5.5 O 11.4 71.5 5.5 O 5.5 49.5 5.5 O 11.4 27.5 5.5 O 27.5 11.4 5.5 f $ 25 25 50 50
    circle.fill.square.fill @circle.square.fill 0 0 90 90
    circle.grid.2x1 O 28.5 28.5 24.5 s O 99.5 28.5 24.5 s
    circle.grid.2x1.left.filled O 28.5 28.5 28.5 f O 99.5 28.5 24.5 s
    circle.grid.2x1.right.filled =circle.grid.2x1.left.filled |
    circle.grid.2x2 O 22 22 18 s O 71 22 18 s O 22 72 18 s O 71 72 18 s
    circle.grid.3x3 O 12 12 9 s O 50 12 9 s O 88 12 9 s O 12 48.5 9 s O 50 48.5 9 s O 88 48.5 9 s O 12 85 9 s O 50 85 9 s O 88 85 9 s
    circle.grid.cross O 57 18 14 s O 18 58 14 s O 96 58 14 s O 57 99 14 s
    circle.grid.cross.down.fill @circle.grid.cross.down.filled 0 0 113 116
    circle.grid.cross.down.filled @circle.grid.cross 0 0 114 117 O 57 99 14 f
    circle.grid.cross.left.fill @circle.grid.cross.left.filled 0 0 113 116
    circle.grid.cross.left.filled @circle.grid.cross 0 0 114 117 O 18 58 14 f
    circle.grid.cross.right.fill @circle.grid.cross.right.filled 0 0 113 116
    circle.grid.cross.right.filled @circle.grid.cross 0 0 114 117 O 96 58 14 f
    circle.grid.cross.up.fill @circle.grid.cross.up.filled 0 0 113 116
    circle.grid.cross.up.filled @circle.grid.cross 0 0 114 117 O 57 18 14 f
    circle.grid.hex @circle.hexagongrid 0 0 104 97
    circle.grid.hex.fill @circle.hexagongrid.fill 0 0 104 97
    circle.hexagongrid O 52 12 9 s O 20 30 9 s O 84 30 9 s O 52 48.5 9 s O 20 67 9 s O 84 67 9 s O 52 85 9 s O 8 48.5 0.1 f O 96 48.5 0.1 f
    circle.hexagonpath O 52 12 9 s O 16 30 9 s O 88 30 9 s O 16 67 9 s O 88 67 9 s O 52 85 9 s M 26 25 L 42 17 M 62 17 L 78 25 M 16 41 V 56 M 88 41 V 56 M 26 72 L 42 80 M 62 80 L 78 72 t
    circle.inset.filled @inset.filled.circle 0 0 100 100
    circle.lefthalf.fill @circle.lefthalf.filled 0 0 100 100
    circle.lefthalf.filled O 50 50 46 s A 50 50 46 90 270 Z f
    circle.righthalf.fill @circle.righthalf.filled 0 0 100 100
    circle.righthalf.filled O 50 50 46 s A 50 50 46 -90 90 Z f
    circle.tophalf.fill @circle.tophalf.filled 0 0 100 100
    circle.tophalf.filled O 50 50 46 s A 50 50 46 180 360 Z f
    circlebadge O 37.5 37.5 33.5 s
    circlebadge.2 O 37.5 37.5 33.5 s O 64 37.5 33.5 h s
    circles.hexagongrid @circle.hexagongrid 0 0 104 97
    circles.hexagongrid.fill @circle.hexagongrid.fill 0 0 104 97
    circles.hexagonpath @circle.hexagonpath 0 0 104 97
    circles.hexagonpath.fill @circle.hexagonpath.fill 0 0 104 97
    clear R 4 4 82 82 14 s M 29 29 L 61 61 M 61 29 L 29 61 s
    clipboard M 24 14 H 18 Q 4 14 4 28 V 100 Q 4 114 18 114 H 64 Q 78 114 78 100 V 28 Q 78 14 64 14 H 58 s M 24 24 V 16 Q 24 11 30 11 C 31 2 51 2 52 11 Q 58 11 58 16 V 24 Z s $ 20 46 42 52
    clipboard.fill M 18 14 Q 4 14 4 28 V 100 Q 4 114 18 114 H 64 Q 78 114 78 100 V 28 Q 78 14 64 14 Z g 8 M 18 18 V 26 Q 18 32 24 32 H 58 Q 64 32 64 26 V 18 k 1 M 26 24 V 16 Q 26 11 31 11 C 32 2 50 2 51 11 Q 56 11 56 16 V 24 Z g 6
    clock O 50 50 46 s M 50 21 V 52 H 28 t
    clock.arrow.2.circlepath @clock.arrow.trianglehead.2.counterclockwise.rotate.90 0 0 118 100
    clock.arrow.circlepath @clock.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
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
    cloud.moon M 29 80 C 14 80 4 71 4 60 C 4 50 12 42 22 41 C 26 24 38 15 53 15 C 67 15 78 23 82 37 C 96 36 108 45 108 58 C 108 71 98 80 84 80 Z s M 78 12 C 82 4 90 4 92 4 C 90 20 104 34 122 30 C 122 42 116 50 110 52 t
    cloud.moon.bolt @cloud.moon 0 0 128 90 M 58 68 L 42 98 H 56 L 50 122 L 72 92 H 58 Z h g 3
    cloud.moon.rain @cloud.moon 0 0 128 90 M 36 98 L 28 119 M 58 98 L 50 119 M 80 98 L 72 119 s
    cloud.rain @cloud 0 0 112.3 73.9 M 40 84 L 28 108 M 64 84 L 52 108 M 88 84 L 76 108 s
    cloud.rainbow.half @cloud.rainbow.crop 0 0 110 101
    cloud.rainbow.half.fill @cloud.rainbow.crop.fill 0 0 110 101
    cloud.sleet @cloud 0 0 112.3 73.9 M 44 84 L 32 108 M 88 84 L 76 108 s O 58 90 5 f O 54 106 5 f
    cloud.snow @cloud 0 0 112.3 73.9 O 32 88 5 f O 56 88 5 f O 80 88 5 f O 44 106 5 f O 68 106 5 f
    cloud.sun M 49 96 C 30 96 18 87 18 73 C 18 60 28 52 41 51 C 44 34 58 23 74 23 C 89 23 101 32 105 48 C 123 47 138 58 138 72 C 138 87 125 96 108 96 Z s M 84 18 C 92 11 104 11 112 16 C 124 23 127 32 125 42 s M 94 2 V 3 M 118 5 L 117 6 M 136 18 L 135 19 M 140 40 H 139 s
    cloud.sun.bolt @cloud.sun 0 0 142 100 M 78 72 L 62 106 H 76 L 70 136 L 92 100 H 78 Z h g 3
    cloud.sun.rain @cloud.sun 0 0 142 100 M 54 110 L 46 132 M 78 110 L 70 132 M 102 110 L 94 132 s
    coat =tshirt
    coloncurrencysign T₡ 0 0 70 f
    coloncurrencysign.arrow.circlepath @coloncurrencysign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    comb M 4 20 L 20 4 L 108 92 L 92 108 Z M 12 30 L 4 62 M 26 44 L 12 82 M 40 58 L 28 94 M 54 72 L 44 102 M 68 86 L 60 108 s
    command M 30 30 V 17 C 30 9 25 4 17 4 C 9 4 4 9 4 17 C 4 25 9 30 17 30 H 75 C 83 30 88 25 88 17 C 88 9 83 4 75 4 C 67 4 62 9 62 17 V 75 C 62 83 67 88 75 88 C 83 88 88 83 88 75 C 88 67 83 62 75 62 H 17 C 9 62 4 67 4 75 C 4 83 9 88 17 88 C 25 88 30 83 30 75 Z s
    compass.drawing O 50 12 8 s M 46 20 L 18 96 M 54 20 L 82 96 M 24 62 C 40 72 62 72 78 60 s
    computermouse R 4 4 60 99 30 s M 4 42 H 64 M 34 4 V 42 s
    cone M 49 4 L 94 84 C 94 96 74 102 49 102 C 24 102 4 96 4 84 Z M 4 84 C 4 72 24 68 49 68 C 74 68 94 72 94 84 s
    contextualmenu.and.cursorarrow @contextualmenu.and.pointer.arrow 0 0 97 111
    contextualmenu.and.pointer.arrow R 4 4 72 76 12 s M 20 24 H 60 M 20 42 H 60 t @pointer.arrow 52 54 42 54
    control M 4 44 L 42.5 4 L 81 44 s
    cooktop R 4 4 108 88 13 s O 36 34 13 s O 80 34 13 s O 36 66 8 s O 80 66 8 s
    cpu R 16 16 66 66 12 s R 32 32 34 34 6 s M 34 4 V 15 M 49 4 V 15 M 64 4 V 15 M 34 83 V 94 M 49 83 V 94 M 64 83 V 94 M 4 34 H 15 M 4 49 H 15 M 4 64 H 15 M 83 34 H 94 M 83 49 H 94 M 83 64 H 94 s
    creditcard R 4 4 107 75 14 s M 4 23 H 111 w 1.6 M 18 60 H 38 s
    creditcard.and.123 @creditcard.and.numbers 0 0 124 88
    creditcard.fill R 4 4 107 75 14 g 8 M 0 26 H 115 k 1.5 R 15 52 24 13 4 i
    cricket.ball O 50 50 46 s M 42 6 V 94 M 58 6 V 94 M 32 30 V 36 M 32 47 V 53 M 32 64 V 70 M 68 30 V 36 M 68 47 V 53 M 68 64 V 70 t
    crop M 24 4 V 70 Q 24 84 38 84 H 103 M 4 24 H 70 Q 84 24 84 38 V 103 s
    crop.rotate M 20 30 V 84 Q 20 98 34 98 H 92 M 4 44 H 62 Q 76 44 76 58 V 115 M 46 18 C 64 4 84 16 88 34 s M 50 2 L 40 24 L 64 24 Z g 3
    cross M 38 4 H 67 Q 71 4 71 8 V 34 H 97 Q 101 34 101 38 V 67 Q 101 71 97 71 H 71 V 97 Q 71 101 67 101 H 38 Q 34 101 34 97 V 71 H 8 Q 4 71 4 67 V 38 Q 4 34 8 34 H 34 V 8 Q 34 4 38 4 Z s
    cross.case R 4 18 105 72 13 s M 36 18 V 14 Q 36 4 46 4 H 67 Q 77 4 77 14 V 18 s M 56.5 36 V 72 M 38.5 54 H 74.5 w 1.3
    cross.vial R 8 24 51 89 12 s M 4 4 H 63 V 22 H 4 Z s M 33.5 50 V 88 M 15 69 H 52 w 1.4
    crown M 20 78 L 5 26 L 36 46 L 62.5 8 L 89 46 L 120 26 L 105 78 Z s M 20 91 H 105 s O 62.5 8 3 f
    cruzeirosign T₢ 0 0 70 f
    cruzeirosign.arrow.circlepath @cruzeirosign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    cube M 49 4 L 94 30 V 80 L 49 106 L 4 80 V 30 Z s M 5 31 L 49 56 L 93 31 M 49 56 V 105 s
    cube.box @shippingbox 0 0 99 106
    cube.box.fill @shippingbox.fill 0 0 99 106
    cube.fill M 49 3 L 92 27 L 49 51 L 6 27 Z g 5 M 3 35 L 45 58 V 106 L 3 82 Z g 5 M 95 35 L 53 58 V 106 L 95 82 Z g 5
    cube.transparent @cube 0 0 98 110
    cup.and.saucer M 12 4 H 92 V 40 C 92 66 76 76 52 76 C 28 76 12 66 12 40 Z s M 92 16 H 104 C 128 16 128 54 90 52 M 4 92 H 104 s
    curlybraces M 30 4 C 16 4 16 12 16 24 V 34 C 16 44 12 50 4 50.5 C 12 51 16 57 16 67 V 77 C 16 89 16 97 30 97 M 61 4 C 75 4 75 12 75 24 V 34 C 75 44 79 50 87 50.5 C 79 51 75 57 75 67 V 77 C 75 89 75 97 61 97 s
    cursor.rays @pointer.arrow.rays 0 0 106 103
    cursorarrow =pointer.arrow
    cursorarrow.and.square.on.square.dashed @pointer.arrow.and.square.on.square.dashed 0 0 110 115
    cursorarrow.click @pointer.arrow.click 0 0 100 100
    cursorarrow.click.2 @pointer.arrow.click.2 0 0 100 100
    cursorarrow.click.badge.clock @pointer.arrow.click.badge.clock 0 0 100 114
    cursorarrow.motionlines @pointer.arrow.motionlines 0 0 97 98
    cursorarrow.motionlines.click @pointer.arrow.motionlines.click 0 0 108 100
    cursorarrow.rays @pointer.arrow.rays 0 0 106 103
    cursorarrow.resize.north.east.south.east @pointer.arrow 0 0 56 98
    cursorarrow.slash @pointer.arrow.slash 0 0 85 98
    cursorarrow.slash.square @pointer.arrow.slash.square 0 0 90 90
    cursorarrow.slash.square.fill @pointer.arrow.slash.square.fill 0 0 90 90
    cursorarrow.square @pointer.arrow.square 0 0 90 90
    cursorarrow.square.fill @pointer.arrow.square.fill 0 0 90 90
    curtains.closed M 4 4 H 119 M 12 6 V 98 H 58 V 6 M 65 6 V 98 H 111 V 6 M 28 8 V 98 M 43 8 V 98 M 80 8 V 98 M 95 8 V 98 t
    curtains.open M 4 4 H 119 M 12 6 V 98 H 30 C 30 66 48 60 56 6 M 67 6 C 75 60 93 66 93 98 H 111 V 6 M 30 8 C 30 40 22 60 20 96 M 93 8 C 93 40 101 60 103 96 t
    cylinder E 42 18 38 14 s M 4 18 V 84 C 4 94 22 99 42 99 C 62 99 80 94 80 84 V 18 s
    cylinder.split.1x2 E 42 18 38 14 s M 4 18 V 84 C 4 94 22 99 42 99 C 62 99 80 94 80 84 V 18 M 4 51 C 4 60 22 65 42 65 C 62 65 80 60 80 51 s
    danishkronesign Tkr. 0 0 70 f
    danishkronesign.arrow.circlepath @danishkronesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    decrease.indent M 4 4 H 109 M 50 29.5 H 109 M 50 55 H 109 M 4 80.5 H 109 s M 30 25 L 8 42 L 30 59 Z g 4
    decrease.quotelevel M 4 4 V 87 M 24 4 V 87 M 48 24 V 66 s
    dehumidifier R 4 4 77 111 14 s M 20 20 H 65 M 20 34 H 65 M 20 48 H 65 t M 42.5 62 C 42.5 62 30 76 30 86 C 30 94 36 98 42.5 98 C 49 98 55 94 55 86 C 55 76 42.5 62 42.5 62 Z s
    delete.left M 38 4 H 90 Q 102 4 102 16 V 74 Q 102 86 90 86 H 38 Q 32 86 28 82 L 7 52 Q 2 45 7 38 L 28 8 Q 32 4 38 4 Z s M 51 30 L 82 60 M 82 30 L 51 60 s
    delete.right =delete.left |
    deskclock O 50 46 42 s M 50 22 V 46 L 66 56 M 20 78 L 12 96 M 80 78 L 88 96 s
    desktopcomputer R 4 4 108 74 13 s M 4 62 H 112 M 40 94 H 76 M 58 80 V 92 s
    dial @dial.low 0 0 116 100
    dial.fill @dial.low.fill 0 0 116 100
    dial.high O 58 54 34 s M 67 43.3 78.6 29.5 s O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.high.fill O 58 54 38 f M 67 43.3 77.3 31 k 1 O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.low O 58 54 34 s M 49 43.3 37.4 29.5 s O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.low.fill O 58 54 38 f M 49 43.3 38.7 31 k 1 O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.max @dial.high 0 0 116 100
    dial.max.fill @dial.high.fill 0 0 116 100
    dial.medium O 58 54 34 s M 58 40 58 22 s O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.medium.fill O 58 54 38 f M 58 40 58 24 k 1 O 14.7 79 4 f O 8.8 45.3 4 f O 25.9 15.7 4 f O 58 4 4 f O 90.1 15.7 4 f O 107.2 45.3 4 f O 101.3 79 4 f
    dial.min @dial.low 0 0 116 100
    dial.min.fill @dial.low.fill 0 0 116 100
    diamond M 47.7 9.8 Q 55.5 2 63.3 9.8 L 101.2 47.7 Q 109 55.5 101.2 63.3 L 63.3 101.2 Q 55.5 109 47.7 101.2 L 9.8 63.3 Q 2 55.5 9.8 47.7 Z s
    diamond.inset.filled @inset.filled.diamond 0 0 111 111
    dice R 4 32 62 62 12 s O 20 48 5 f O 50 78 5 f O 35 63 5 f M 44 22 L 50 14 Q 58 4 68 11 L 92 30 Q 102 38 94 48 L 78 70 s
    dice.fill R 0 32 68 70 14 f O 18 50 6 x O 50 84 6 x O 34 67 6 x M 38 24 L 48 11 Q 58 0 70 8 L 95 28 Q 106 38 97 50 L 76 74 V 44 Q 76 24 56 24 Z f
    die.face.1 R 4 4 82 82 16 s O 45 45 7.5 f
    die.face.2 R 4 4 82 82 16 s O 27 27 7.5 f O 63 63 7.5 f
    die.face.3 R 4 4 82 82 16 s O 25 25 7.5 f O 45 45 7.5 f O 65 65 7.5 f
    die.face.4 R 4 4 82 82 16 s O 27 27 7.5 f O 63 27 7.5 f O 27 63 7.5 f O 63 63 7.5 f
    die.face.5 R 4 4 82 82 16 s O 25 25 7.5 f O 65 25 7.5 f O 45 45 7.5 f O 25 65 7.5 f O 65 65 7.5 f
    die.face.6 R 4 4 82 82 16 s O 27 24 7.5 f O 63 24 7.5 f O 27 45 7.5 f O 63 45 7.5 f O 27 66 7.5 f O 63 66 7.5 f
    directcurrent M 4 4 H 93 M 4 28 H 24 M 38 28 H 58 M 73 28 H 93 s
    dishwasher R 4 4 85 99 13 s M 5 26 H 88 s O 20 15 3.6 f O 32 15 3.6 f A 46.5 60 18 20 160 s M 46.5 78 V 90 M 34 90 H 59 s M 34 38 V 46 M 46.5 36 V 46 M 59 38 V 46 t
    display R 4 4 108 74 13 s M 40 94 H 76 M 58 80 V 92 s $ 26 16 64 50
    display.2 R 42 4 111 70 12 s M 88 94 H 120 M 104 74 V 92 M 32 24 H 14 Q 4 24 4 34 V 64 Q 4 74 14 74 H 32 s
    distribute.horizontal.center M 20 4 V 26 M 20 88 V 109 M 79 4 V 16 M 79 98 V 109 s R 4 26 32 62 7 s R 63 16 32 82 7 s
    distribute.horizontal.left M 4 4 V 109 M 72 4 V 109 s R 20 30 30 52 7 s R 88 18 33 77 7 s
    distribute.horizontal.right =distribute.horizontal.left |
    distribute.vertical.bottom =distribute.horizontal.right >
    distribute.vertical.center =distribute.horizontal.center >
    distribute.vertical.top =distribute.horizontal.left >
    divide M 4 36 H 77 s O 40 8 7.5 f O 40 65 7.5 f
    doc @document 0 0 82 105
    doc.append @append.page 0 0 82 105
    doc.append.fill @append.page.fill 0 0 82 105
    doc.append.fill.rtl @append.page.fill.rtl 0 0 82 105
    doc.append.rtl @append.page.rtl 0 0 82 105
    doc.badge.arrow.up @document.badge.arrow.up 0 0 103 114
    doc.badge.arrow.up.fill @document.badge.arrow.up.fill 0 0 107 114
    doc.badge.clock @document.badge.clock 0 0 103 114
    doc.badge.clock.fill @document.badge.clock.fill 0 0 107 114
    doc.badge.ellipsis @document.badge.ellipsis 0 0 103 114
    doc.badge.gearshape @document.badge.gearshape 0 0 103 114
    doc.badge.gearshape.fill @document.badge.gearshape.fill 0 0 107 114
    doc.badge.plus @document.badge.plus 0 0 103 114
    doc.circle @document.circle 0 0 100 100
    doc.circle.fill @document.circle.fill 0 0 100 100
    doc.fill @document.fill 0 0 82 105
    doc.fill.badge.ellipsis @document.badge.ellipsis.fill 0 0 107 114
    doc.fill.badge.plus @document.badge.plus.fill 0 0 107 114
    doc.on.clipboard @document.on.clipboard 0 0 100 123
    doc.on.clipboard.fill @document.on.clipboard.fill 0 0 100 123
    doc.on.doc @document.on.document 0 0 100 123
    doc.on.doc.fill @document.on.document.fill 0 0 100 123
    doc.plaintext @text.page 0 0 82 105
    doc.plaintext.fill @text.page.fill 0 0 82 105
    doc.questionmark @questionmark.text.page 0 0 82 105
    doc.questionmark.ar @questionmark.text.page.ar 0 0 82 105
    doc.questionmark.fill @questionmark.text.page.fill 0 0 82 105
    doc.questionmark.fill.ar @questionmark.text.page.fill.ar 0 0 82 105
    doc.questionmark.fill.rtl @questionmark.text.page.fill.rtl 0 0 82 105
    doc.questionmark.rtl @questionmark.text.page.rtl 0 0 82 105
    doc.richtext @richtext.page 0 0 82 105
    doc.richtext.ar @richtext.page.ar 0 0 82 105
    doc.richtext.fill @richtext.page.fill 0 0 82 105
    doc.richtext.fill.ar @richtext.page.fill.ar 0 0 82 105
    doc.richtext.fill.he @richtext.page.fill.he 0 0 82 105
    doc.richtext.fill.hi @richtext.page.fill.hi 0 0 82 105
    doc.richtext.fill.ja @richtext.page.fill.ja 0 0 82 105
    doc.richtext.fill.ko @richtext.page.fill.ko 0 0 82 105
    doc.richtext.fill.th @richtext.page.fill.th 0 0 82 105
    doc.richtext.fill.zh @richtext.page.fill.zh 0 0 82 105
    doc.richtext.he @richtext.page.he 0 0 82 105
    doc.richtext.hi @richtext.page.hi 0 0 82 105
    doc.richtext.ja @richtext.page.ja 0 0 82 105
    doc.richtext.ko @richtext.page.ko 0 0 82 105
    doc.richtext.th @richtext.page.th 0 0 82 105
    doc.richtext.zh @richtext.page.zh 0 0 82 105
    doc.text @text.document 0 0 82 105
    doc.text.below.ecg @waveform.path.ecg.text.page 0 0 82 105
    doc.text.below.ecg.fill @waveform.path.ecg.text.page.fill 0 0 82 105
    doc.text.below.ecg.fill.rtl @waveform.path.ecg.text.page.fill.rtl 0 0 82 105
    doc.text.below.ecg.rtl @waveform.path.ecg.text.page.rtl 0 0 82 105
    doc.text.fill @text.document.fill 0 0 82 105
    doc.text.fill.viewfinder @document.viewfinder.fill 0 0 96 96
    doc.text.image @text.rectangle.page 0 0 82 105
    doc.text.image.fill @text.rectangle.page.fill 0 0 82 105
    doc.text.magnifyingglass @text.page.badge.magnifyingglass 0 0 90 113
    doc.text.viewfinder @document.viewfinder 0 0 96 96
    doc.viewfinder @document.viewfinder 0 0 96 96
    doc.viewfinder.fill @document.viewfinder.fill 0 0 96 96
    doc.zipper @zipper.page 0 0 82 112
    dock.rectangle R 4 4 107 82 14 s R 24 62 67 13 4 t
    document M 4.5 17 Q 4.5 4.5 17 4.5 H 44 L 77.5 38 V 88 Q 77.5 100.5 65 100.5 H 17 Q 4.5 100.5 4.5 88 Z s M 44 5 V 28 Q 44 38 54 38 H 77 s $ 18 46 46 42
    document.fill M 4.5 17 Q 4.5 4.5 17 4.5 H 40 V 30 Q 40 42 52 42 H 77.5 V 88 Q 77.5 100.5 65 100.5 H 17 Q 4.5 100.5 4.5 88 Z g 8 M 53 5 L 77 29 H 57 Q 53 29 53 25 Z g 4
    document.on.clipboard R 34 9 66 80 11 f R 52 0 30 18 7 f M 8 28 H 40 L 70 58 V 124 H 0 V 28 Z x M 13 38 H 36 L 60 62 V 110 Q 60 119.5 50.5 119.5 H 14 Q 4.5 119.5 4.5 110 V 47 Q 4.5 38 14 38 Z s M 36 38 V 56 Q 36 62 42 62 H 60 t
    document.on.document M 13 38 H 36 L 60 62 V 110 Q 60 119.5 50.5 119.5 H 14 Q 4.5 119.5 4.5 110 V 47 Q 4.5 38 14 38 Z s M 36 38 V 56 Q 36 62 42 62 H 60 t M 38 28 V 14 Q 38 4.5 47.5 4.5 H 70 L 95.5 30 V 77 Q 95.5 86.5 86 86.5 H 70 s M 70 5 V 24 Q 70 30 76 30 H 95 t
    document.on.document.fill M 38 30 V 14 Q 38 4.5 47.5 4.5 H 66 V 25 Q 66 34 75 34 H 95.5 V 77 Q 95.5 86.5 86 86.5 H 70 V 62 L 42 32 Z g 8 M 76 8 L 92 24 H 79 Q 76 24 76 21 Z g 4 M 13 42 H 31 V 58 Q 31 67 40 67 H 56 V 110 Q 56 119.5 46.5 119.5 H 14 Q 4.5 119.5 4.5 110 V 51 Q 4.5 42 14 42 Z g 8 M 42 46 L 53 57 H 45 Q 42 57 42 54 Z g 4
    dog M 40 22 C 52 10 84 10 96 22 C 112 14 126 24 130 44 C 130 58 124 66 116 64 C 116 92 94 109 68 109 C 42 109 20 92 20 64 C 12 66 6 58 6 44 C 10 24 24 14 40 22 Z s M 40 22 C 30 34 28 50 20 64 M 96 22 C 106 34 108 50 116 64 s O 50 54 5.5 f O 86 54 5.5 f E 68 74 9 6.5 f M 68 80 V 90 M 56 90 C 60 96 64 96 68 90 C 72 96 76 96 80 90 t
    dollarsign M 57 30 C 54 18 44 14 31 14 C 16 14 6 22 6 33 C 6 46 18 50 31 53 C 46 56 58 62 58 76 C 58 90 46 97 31 97 C 16 97 6 90 4 78 M 31 4 V 106 s
    dollarsign.arrow.circlepath @dollarsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    dongsign T₫ 0 0 70 f
    dongsign.arrow.circlepath @dongsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    door.french.closed M 8 100 V 14 Q 8 4 18 4 H 96 Q 106 4 106 14 V 100 M 4 102 H 110 M 57 4 V 100 s O 47 54 4 f O 67 54 4 f
    door.french.open M 4 100 H 115 M 12 98 V 14 Q 12 4 22 4 H 97 Q 107 4 107 14 V 98 s M 20 12 L 46 24 V 96 H 20 Z M 99 12 L 73 24 V 96 H 99 Z g 3
    door.garage.closed M 4 100 V 36 L 59.5 4 L 115 36 V 100 M 22 100 V 44 H 97 V 100 M 22 58 H 97 M 22 72 H 97 M 22 86 H 97 s
    door.garage.double.bay.closed M 4 100 V 36 L 71.5 4 L 139 36 V 100 M 18 100 V 50 H 64 V 100 M 79 100 V 50 H 125 V 100 M 18 66 H 64 M 18 82 H 64 M 79 66 H 125 M 79 82 H 125 s
    door.garage.double.bay.open M 4 100 V 36 L 71.5 4 L 139 36 V 100 M 18 100 V 50 H 64 V 100 M 79 100 V 50 H 125 V 100 s
    door.garage.open M 4 100 V 36 L 59.5 4 L 115 36 V 100 M 22 100 V 44 H 97 V 100 M 22 56 H 97 s
    door.left.hand.closed M 12 104 V 14 Q 12 4 22 4 H 66 Q 76 4 76 14 V 104 M 4 106 H 84 s O 28 56 5 f
    door.left.hand.open M 12 104 V 14 Q 12 4 22 4 H 66 Q 76 4 76 14 V 104 M 4 106 H 84 s M 20 12 L 52 24 V 112 L 20 104 Z g 3 O 44 66 4 i
    door.right.hand.closed =door.left.hand.closed |
    door.right.hand.open =door.left.hand.open |
    door.sliding.left.hand.closed M 4 100 H 115 M 12 98 V 14 Q 12 4 22 4 H 97 Q 107 4 107 14 V 98 M 60 4 V 98 s M 48 42 V 60 t
    door.sliding.left.hand.open M 4 100 H 115 M 12 98 V 14 Q 12 4 22 4 H 97 Q 107 4 107 14 V 98 M 76 4 V 98 M 60 4 V 98 s
    door.sliding.right.hand.closed =door.sliding.left.hand.closed |
    door.sliding.right.hand.open =door.sliding.left.hand.open |
    dot.circle.and.cursorarrow @dot.circle.and.pointer.arrow 0 0 103 105
    dot.radiowaves.left.and.right O 63 44 9 f %1/2 A 63 44 28 128 232 s A 63 44 28 -52 52 s %2/2 A 63 44 56 134 226 s A 63 44 56 -46 46 s
    dot.radiowaves.right O 10 47 9 f %1/3 A 10 47 28 -52 52 s %2/3 A 10 47 47 -52 52 s %3/3 A 10 47 66 -42 42 s
    dot.squareshape M 4 4 H 86 V 86 H 4 Z s O 45 45 13 f
    dot.squareshape.split.2x2 M 4 4 H 86 V 86 H 4 Z M 45 4 V 86 M 4 45 H 86 s O 45 45 13 f
    dot.viewfinder @viewfinder 0 0 96 96 O 48 48 13 f
    dots.and.line.vertical.and.cursorarrow.rectangle @dots.and.line.vertical.and.pointer.arrow.rectangle 0 0 115 119
    dpad M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s O 53.5 53.5 6 f
    dpad.down.fill @dpad.down.filled 0 0 107 107
    dpad.down.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 45 96 H 62 V 73 L 53.5 65 L 45 73 Z g 3
    dpad.left.fill @dpad.left.filled 0 0 107 107
    dpad.left.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 11 45 V 62 H 34 L 42 53.5 L 34 45 Z g 3
    dpad.right.fill @dpad.right.filled 0 0 107 107
    dpad.right.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 96 45 V 62 H 73 L 65 53.5 L 73 45 Z g 3
    dpad.up.fill @dpad.up.filled 0 0 107 107
    dpad.up.filled M 38 8 Q 38 4 42 4 H 65 Q 69 4 69 8 V 38 H 99 Q 103 38 103 42 V 65 Q 103 69 99 69 H 69 V 99 Q 69 103 65 103 H 42 Q 38 103 38 99 V 69 H 8 Q 4 69 4 65 V 42 Q 4 38 8 38 H 38 Z s M 45 11 H 62 V 34 L 53.5 42 L 45 34 Z g 3
    drop M 34 5 C 34 5 4 42 4 64 C 4 84 17 96 34 96 C 51 96 64 84 64 64 C 64 42 34 5 34 5 Z s M 16 64 C 16 76 22 84 32 85 t
    drop.degreesign @drop 0 0 68 111 O 74 20 9 s
    dryer R 4 4 88 94 13 s M 5 26 H 91 s O 48 60 23 s O 20 15 3.6 f O 32 15 3.6 f M 42 50 C 36 58 48 62 42 72 M 54 50 C 48 58 60 62 54 72 t
    dumbbell M 42 36 H 81 s R 18 8 24 56 9 s R 81 8 24 56 9 s M 6 28 V 44 M 117 28 V 44 w 1.4
    dumbbell.fill M 42 36 H 81 w 1.3 R 16 0 24 72 9 f R 83 0 24 72 9 f M 5 26 V 46 M 118 26 V 46 w 1.3
    ear M 20 92 C 6 76 4 58 4 40 C 4 18 18 4 38 4 C 58 4 71 18 71 38 C 71 58 56 62 52 78 C 48 94 42 101 32 101 C 20 101 16 92 20 84 M 22 42 C 22 28 28 20 38 20 C 48 20 54 28 54 38 C 54 50 36 46 36 62 s
    ear.and.waveform @ear.badge.waveform 0 0 86 112
    earbuds M 24 4 C 42 4 46 18 44 30 C 42 40 34 42 30 40 V 72 C 30 86 16 86 16 72 V 36 C 4 32 4 4 24 4 Z M 97 4 C 79 4 75 18 77 30 C 79 40 87 42 91 40 V 72 C 91 86 105 86 105 72 V 36 C 117 32 117 4 97 4 Z s
    earbuds.case R 4 4 108 69 26 s M 4 30 H 112 s O 58 46 4 f
    earpods M 22 4 C 36 4 38 16 36 26 C 34 34 28 36 26 34 V 92 M 16 32 V 92 M 22 4 C 4 4 4 30 16 32 M 75 4 C 61 4 59 16 61 26 C 63 34 69 36 71 34 V 92 M 81 32 V 92 M 75 4 C 93 4 93 30 81 32 s
    ecg.text.page @waveform.path.ecg.text.page 0 0 82 105
    ecg.text.page.fill @waveform.path.ecg.text.page.fill 0 0 82 105
    ecg.text.page.fill.rtl @waveform.path.ecg.text.page.fill.rtl 0 0 82 105
    ecg.text.page.rtl @waveform.path.ecg.text.page.rtl 0 0 82 105
    eject M 12 60 Q 2 60 8 50 L 42 8 Q 47 2 52 8 L 86 50 Q 92 60 82 60 Z s M 5 86 H 89 s
    ellipses.bubble @ellipsis.bubble 0 0 108 101
    ellipses.bubble.fill @ellipsis.bubble.fill 0 0 108 101
    ellipsis O 9.5 9.5 9.5 f O 46 9.5 9.5 f O 82.5 9.5 9.5 f
    ellipsis.curlybraces M 30 4 C 16 4 16 12 16 24 V 34 C 16 44 12 50 4 50.5 C 12 51 16 57 16 67 V 77 C 16 89 16 97 30 97 M 93 4 C 107 4 107 12 107 24 V 34 C 107 44 111 50 119 50.5 C 111 51 107 57 107 67 V 77 C 107 89 107 97 93 97 s O 42 50.5 6 f O 61.5 50.5 6 f O 81 50.5 6 f
    engine.combustion M 40 20 H 92 L 104 34 H 116 V 46 H 128 V 34 H 137 V 76 H 128 V 64 H 116 V 84 H 56 L 42 70 H 26 V 34 H 34 Z M 4 36 V 68 M 6 52 H 26 M 68 20 V 4 M 54 4 H 82 s
    entry.lever.keypad R 4 4 44 94 11 s O 26 74 8 s M 28 74 H 70 s O 18 20 3 f O 26 20 3 f O 34 20 3 f O 18 32 3 f O 26 32 3 f O 34 32 3 f O 18 44 3 f O 26 44 3 f O 34 44 3 f
    envelope R 4.5 4.5 109 76 14 s M 9 11 L 51 47 Q 59 53.5 67 47 L 109 11 s
    envelope.arrow.triangle.branch @envelope.and.arrow.trianglehead.branch 0 0 118 116
    envelope.arrow.triangle.branch.fill @envelope.and.arrow.trianglehead.branch.fill 0 0 118 116
    envelope.badge.shield.leadinghalf.fill @envelope.badge.shield.half.filled 0 0 135 100
    envelope.fill R 4.5 4.5 109 76 14 g 8 M 6 11 L 50 48 Q 59 55.5 68 48 L 112 11 k 1
    envelope.fill.badge.shield.trailinghalf.fill @envelope.badge.shield.half.filled.fill 0 0 139 100
    envelope.front =mail
    envelope.open M 4 46 Q 4 40 9 36 L 50 7 Q 59 1 68 7 L 109 36 Q 114 40 114 46 V 94 Q 114 108 100 108 H 18 Q 4 108 4 94 Z s M 8 50 L 50 76 Q 59 82 68 76 L 110 50 M 10 102 L 44 72 M 108 102 L 74 72 t
    equal M 4 4 H 64 M 4 36 H 64 s
    eraser M 36 84 L 8 56 Q 2 50 8 44 L 46 8 Q 52 2 58 8 L 86 38 Q 92 44 86 50 L 54 84 Z s M 26 28 L 68 70 M 36 93 H 93 s
    eraser.line.dashed @eraser 10 0 86 84 M 4 93 H 20 M 36 93 H 52 M 66 93 H 82 M 96 93 H 112 s
    escape A 50 50 46 -150 120 s M 50 50 L 12 12 M 12 40 V 11 H 41 s
    esim R 4 4 82 82 14 s Tesim 45 45 20 f
    eurosign T€ 0 0 70 f
    eurosign.arrow.circlepath @eurosign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    eurozonesign T₠ 0 0 70 f
    eurozonesign.arrow.circlepath @eurozonesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    ev.charger M 8 104 V 16 Q 8 4 20 4 H 54 Q 66 4 66 16 V 104 M 4 104 H 70 M 66 56 H 76 Q 84 56 84 64 V 80 C 84 96 100 96 100 80 V 48 M 90 24 V 34 M 110 24 V 34 M 86 34 H 114 V 40 C 114 50 86 50 86 40 Z s M 40 26 L 24 52 H 36 L 32 74 L 50 46 H 38 Z g 2
    exclamationmark M 7 6 L 7 58 w 1.35 O 7 86 7.6 f
    exclamationmark.2 M 7 6 V 58 w 1.35 O 7 86 7.6 f M 37 6 V 58 w 1.35 O 37 86 7.6 f
    exclamationmark.3 M 7 6 V 58 w 1.35 O 7 86 7.6 f M 43 6 V 58 w 1.35 O 43 86 7.6 f M 79 6 V 58 w 1.35 O 79 86 7.6 f
    exclamationmark.arrow.circlepath @exclamationmark.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    exclamationmark.arrow.triangle.2.circlepath @exclamationmark.arrow.trianglehead.2.clockwise.rotate.90 0 0 119 100
    exclamationmark.questionmark @exclamationmark 0 0 18 93 @questionmark 30 0 49 93
    exclamationmark.triangle M 43.9 16.1 Q 51.5 2 59.1 16.1 L 91.4 75.9 Q 99 90 83 90 L 20 90 Q 4 90 11.6 75.9 Z s M 51.5 33 V 57 w 1.05 O 51.5 72 5.6 f
    exclamationmark.triangle.fill M 43.9 16.1 Q 51.5 2 59.1 16.1 L 91.4 75.9 Q 99 90 83 90 L 20 90 Q 4 90 11.6 75.9 Z #2 g 8 #1 M 51.5 33 V 57 k 1 O 51.5 72 6 i
    externaldrive M 4 52 L 22 12 Q 26 4 35 4 H 80 Q 89 4 93 12 L 111 52 V 66 Q 111 79 98 79 H 17 Q 4 79 4 66 Z s M 5 51 Q 8 47 15 47 H 100 Q 107 47 110 51 s O 93 63 4.5 f
    externaldrive.connected.to.line.below @externaldrive 0 0 103 76 M 51.5 78 V 92 M 4 104 H 99 s O 51.5 102 6 f
    eye M 4 42 C 20 18 42 4 67 4 C 92 4 114 18 130 42 C 114 67 92 81 67 81 C 42 81 20 67 4 42 Z s O 67 42 21 s O 74 35 5 f
    eye.fill M 4 42 C 20 18 42 4 67 4 C 92 4 114 18 130 42 C 114 67 92 81 67 81 C 42 81 20 67 4 42 Z g 8 O 67 42 23 k 0.9 O 67 42 11 i
    eyedropper M 60 26 L 76 10 C 88 -2 104 14 92 26 L 76 42 Z M 52 24 L 78 50 M 56 32 L 14 74 Q 10 78 10 84 L 4 97 L 18 91 Q 24 91 28 87 L 70 45 s
    eyedropper.full @eyedropper 0 0 102 101 M 58 34 L 16 76 Q 12 82 14 88 Q 20 90 26 84 L 68 44 Z f
    eyedropper.halffull @eyedropper 0 0 102 101 M 36 60 H 58 L 26 90 H 14 Z f
    eyeglasses O 40 36 21 s O 114 36 21 s M 61 32 C 66 22 88 22 93 32 M 20 30 C 18 14 12 4 4 4 M 134 30 C 136 14 142 4 150 4 s
    eyes E 29 44.5 25 40.5 s E 85 44.5 25 40.5 s E 36 54 10 14 f E 92 54 10 14 f
    f.cursive M 58 10 C 52 2 42 2 38 14 L 24 70 C 20 82 12 84 4 78 M 18 36 H 50 s
    face.dashed @circle.dashed 0 0 100 100 E 35 40 5 7 f E 65 40 5 7 f M 30 60 C 40 74 60 74 70 60 s
    face.smiling O 50 50 46 s E 35 40 5 7 f E 65 40 5 7 f M 28 60 C 38 76 62 76 72 60 s
    face.smiling.fill @face.smiling.inverse 0 0 100 100
    face.smiling.inverse O 50 50 50 f E 35 40 5.5 7.5 i E 65 40 5.5 7.5 i M 28 60 C 38 76 62 76 72 60 k 1
    faceid M 4 30 V 20 Q 4 4 20 4 H 30 M 66 4 H 76 Q 92 4 92 20 V 30 M 92 66 V 76 Q 92 92 76 92 H 66 M 30 92 H 20 Q 4 92 4 76 V 66 s M 30 34 V 42 M 66 34 V 42 M 50 34 V 52 Q 50 56 44 56 M 32 64 C 40 74 56 74 64 64 s
    facemask M 34 12 C 60 2 90 2 116 12 V 46 C 116 64 92 71 75 71 C 58 71 34 64 34 46 Z M 34 20 C 4 8 -6 40 34 50 M 116 20 C 146 8 156 40 116 50 M 50 28 H 100 M 50 44 H 100 s
    facemask.fill M 34 12 C 60 2 90 2 116 12 V 46 C 116 64 92 71 75 71 C 58 71 34 64 34 46 Z g 8 M 34 20 C 4 8 -6 40 34 50 M 116 20 C 146 8 156 40 116 50 s
    fan O 52.5 52.5 48 s O 52.5 52.5 7 s M 52.5 44 C 42 32 50 14 66 20 C 76 26 70 42 59 48 M 61 52.5 C 73 42 91 50 85 66 C 79 76 63 70 57 59 M 52.5 61 C 63 73 55 91 39 85 C 29 79 35 63 46 57 M 44 52.5 C 32 63 14 55 20 39 C 26 29 42 35 48 46 t
    fan.ceiling M 65 4 V 40 M 46 4 H 84 M 48 42 H 82 V 62 H 48 Z M 48 50 L 8 56 C 0 66 8 74 18 70 L 48 60 M 82 50 L 122 56 C 130 66 122 74 112 70 L 82 60 s M 52 72 C 54 90 76 90 78 72 s M 65 104 V 106 s
    fan.desk O 49.5 44 40 s O 49.5 44 6 s M 49.5 37 C 41 26 47 13 58 17 C 68 22 63 35 55 40 M 56 44 C 67 35 80 41 76 52 C 71 62 58 57 53 50 M 49.5 51 C 58 62 52 75 41 71 C 31 66 36 53 44 48 M 43 44 C 32 53 19 47 23 36 C 28 26 41 31 46 38 t M 49.5 84 V 106 M 6 108 H 93 s
    fan.floor =fan.desk
    fanblades M 52.5 42 C 36 24 46 2 66 6 C 84 12 76 34 61 46 M 63 52.5 C 81 36 103 46 99 66 C 93 84 71 76 59 61 M 52.5 63 C 69 81 59 103 39 99 C 21 93 29 71 44 59 M 42 52.5 C 24 69 2 59 6 39 C 12 21 34 29 46 44 s O 52.5 52.5 10 s
    fanblades.fill @fan.fill 0 0 104 104
    fanblades.slash @fan.slash 0 0 105 105
    fanblades.slash.fill @fan.slash.fill 0 0 104 104
    faxmachine R 4 42 102 59 12 s M 24 42 V 4 H 86 V 42 M 24 20 H 60 s
    ferry M 51.5 4 V 16 M 30 40 V 24 Q 30 16 38 16 H 65 Q 73 16 73 24 V 40 M 10 78 L 16 44 L 51.5 34 L 87 44 L 93 78 M 51.5 36 V 84 M 4 92 C 14 84 22 84 32 92 C 42 100 60 100 70 92 C 80 84 88 84 98 92 M 4 114 C 14 106 22 106 32 114 C 42 120 60 120 70 114 C 80 106 88 106 98 114 s
    ferry.fill M 51.5 4 V 16 M 30 34 V 24 Q 30 16 38 16 H 65 Q 73 16 73 24 V 34 s M 48 36 V 90 C 40 90 34 84 27 80 C 20 78 14 80 10 82 L 15 46 Z g 4 M 55 36 V 90 C 63 90 69 84 76 80 C 83 78 89 80 93 82 L 88 46 Z g 4 M 4 100 C 14 92 22 92 32 100 C 42 108 60 108 70 100 C 80 92 88 92 98 100 M 4 116 C 14 108 22 108 32 116 C 42 122 60 122 70 116 C 80 108 88 108 98 116 s
    fiberchannel @fibrechannel 0 0 122 93
    fibrechannel M 4 46 H 40 M 46 20 H 82 M 82 72 H 118 M 40 46 L 60 28 M 62 64 L 82 72 s O 46 46 6 f O 88 20 6 f O 76 72 6 f O 61 5 1 f O 61 88 1 f
    figure.2 O 40 12 8.5 f M 40 30 L 40 62 M 40 32 L 20 40 L 16 64 M 40 32 L 58 40 L 62 64 M 40 62 L 32 104 M 40 62 L 48 104 w 1.7 O 100 12 8.5 f M 100 30 V 62 M 100 32 L 82 40 L 78 64 M 100 32 L 120 40 L 124 64 M 100 62 L 92 104 M 100 62 L 108 104 w 1.7
    figure.american.football O 72 12 8.5 f M 64 28 L 46 58 M 64 28 L 44 24 L 30 36 M 64 28 L 76 46 L 92 42 M 46 58 L 66 74 L 58 106 M 46 58 L 32 82 L 8 84 w 1.7 E 98 30 9 6 f
    figure.and.child.holdinghands O 34 10 8.5 f M 34 28 L 34 62 M 34 30 L 14 40 L 10 62 M 34 30 L 52 46 L 58 62 M 34 62 L 26 104 M 34 62 L 42 104 w 1.7 O 76 44 7.5 f M 76 58 V 80 M 76 60 L 58 62 M 76 60 L 90 78 M 76 80 L 70 104 M 76 80 L 82 104 w 1.6
    figure.archery O 44 12 8.5 f M 44 30 L 42 66 M 44 32 L 84 32 M 44 32 L 22 36 L 38 46 M 42 66 L 28 112 M 42 66 L 56 112 w 1.7 M 82 4 C 96 20 96 44 82 62 s
    figure.arms.open O 33 10 8.5 f M 33 30 L 33 62 M 6 26 L 33 32 L 60 26 M 33 62 L 20 104 M 33 62 L 46 104 w 1.7
    figure.australian.football O 46 18 8.5 f M 46 36 L 40 66 M 46 36 L 28 30 L 16 44 M 46 36 L 62 48 L 78 42 M 40 66 L 66 62 L 88 50 M 40 66 L 32 90 L 34 112 w 1.7 E 98 36 8 6 f
    figure.badminton O 56 34 8.5 f M 54 52 L 44 82 M 54 52 L 74 42 L 80 20 M 54 52 L 34 58 L 22 46 M 44 82 L 62 98 L 60 118 M 44 82 L 24 98 L 10 118 w 1.7 E 88 10 10 9 s
    figure.barre O 48 12 8.5 f M 48 30 L 50 64 M 48 32 L 74 44 L 92 50 M 48 32 L 28 22 L 24 4 M 50 64 L 54 112 M 50 64 L 24 60 L 4 44 w 1.7 M 88 52 H 114 M 102 52 V 112 s
    figure.baseball O 46 28 8.5 f M 44 46 L 40 76 M 44 46 L 60 54 L 68 36 M 44 46 L 62 46 L 68 36 M 40 76 L 56 92 L 58 114 M 40 76 L 22 92 L 12 114 w 1.7 M 68 34 L 80 4 s
    figure.basketball O 50 24 8.5 f M 48 42 L 40 72 M 48 42 L 68 34 L 82 18 M 48 42 L 30 54 L 18 46 M 40 72 L 58 84 L 54 108 M 40 72 L 26 90 L 6 94 w 1.7 O 92 10 9 f
    figure.bowling O 62 16 8.5 f M 54 32 L 36 54 M 54 32 L 66 52 L 74 74 M 54 32 L 30 24 L 12 30 M 36 54 L 56 70 L 54 104 M 36 54 L 24 80 L 6 100 w 1.7 O 84 92 9 f
    figure.boxing O 46 12 8.5 f M 44 30 L 38 64 M 44 32 L 64 40 L 84 28 M 44 32 L 56 50 L 62 30 M 38 64 L 54 84 L 56 112 M 38 64 L 20 86 L 10 112 w 1.7 O 86 26 7 f
    figure.child O 37 26 8.5 f M 37 42 L 37 70 M 37 44 L 14 30 L 8 10 M 37 44 L 60 30 L 66 10 M 37 70 L 22 100 M 37 70 L 52 100 w 1.7
    figure.climbing O 46 34 8.5 f M 42 52 L 36 86 M 42 52 L 62 40 L 72 18 M 42 52 L 26 46 L 12 30 M 36 86 L 56 96 L 54 124 M 36 86 L 20 100 L 24 128 w 1.7 M 96 4 L 72 60 L 82 90 L 66 134 s
    figure.cooldown O 44 12 8.5 f M 44 30 L 42 64 M 44 32 L 24 46 L 32 66 M 44 32 L 62 46 L 54 66 M 42 64 L 44 114 M 42 64 L 66 82 L 50 98 w 1.7
    figure.core.training O 14 20 8.5 f M 28 24 L 74 38 M 28 24 L 40 42 M 74 38 L 104 16 L 142 14 M 28 24 L 56 14 w 1.7 M 4 48 H 143 s
    figure.cricket O 36 34 8.5 f M 34 52 L 30 82 M 34 52 L 52 62 L 58 48 M 34 52 L 50 54 L 58 48 M 30 82 L 46 98 L 44 118 M 30 82 L 16 98 L 10 118 w 1.7 M 56 46 L 62 4 w 1.6
    figure.cross.training O 40 12 8.5 f M 38 30 L 36 62 M 38 30 L 58 36 L 66 20 M 38 30 L 18 40 L 10 56 M 36 62 L 58 68 L 56 92 M 36 62 L 32 86 L 14 108 w 1.7
    figure.curling O 70 14 8.5 f M 60 28 L 40 44 M 60 30 L 74 46 L 96 52 M 40 44 L 56 58 L 50 80 M 40 44 L 22 62 L 4 76 w 1.7 M 88 70 H 118 V 82 H 88 Z g 3
    figure.dance O 34 14 8.5 f M 32 32 L 34 66 M 32 32 L 14 24 L 10 4 M 32 32 L 50 28 L 56 8 M 34 66 L 52 82 L 40 104 M 34 66 L 28 92 L 14 114 w 1.7
    figure.disc.sports O 54 20 8.5 f M 50 36 L 40 66 M 50 36 L 72 38 L 92 24 M 50 36 L 30 42 L 18 32 M 40 66 L 58 80 L 58 104 M 40 66 L 22 84 L 6 100 w 1.7 E 104 12 11 5 f
    figure.dress.line.vertical.figure @figure.stand.dress.line.vertical.figure 0 0 130 117
    figure.elliptical O 36 12 8.5 f M 36 30 L 34 62 M 36 32 L 52 44 L 60 34 M 36 32 L 22 44 L 12 40 M 34 62 L 50 76 L 44 100 M 34 62 L 24 84 L 20 104 w 1.7 M 58 24 L 56 112 M 4 112 H 62 s
    figure.equestrian.sports O 56 10 7.5 f M 54 26 L 50 48 M 54 28 L 70 38 M 50 48 L 62 60 L 56 76 w 1.7 M 8 60 C 24 48 44 52 62 52 L 80 30 L 86 24 L 98 34 L 94 44 L 84 44 L 78 64 V 88 M 62 68 H 28 L 24 88 M 10 62 L 4 78 s
    figure.fall O 74 14 8.5 f M 62 30 L 40 54 M 62 30 L 78 44 L 88 34 M 62 30 L 44 26 L 36 10 M 40 54 L 18 46 L 6 58 M 40 54 L 36 74 L 14 86 w 1.7
    figure.fencing O 34 14 8.5 f M 34 32 L 30 64 M 34 34 L 54 36 L 66 28 M 34 34 L 14 30 L 10 12 M 30 64 L 50 78 L 54 112 M 30 64 L 18 90 L 6 112 w 1.7 M 64 30 L 78 20 s
    figure.field.hockey =figure.hockey
    figure.fishing O 30 20 8.5 f M 30 38 L 30 66 M 30 40 L 46 52 L 58 44 M 30 66 L 48 70 L 46 94 w 1.7 M 56 46 C 70 20 90 4 110 8 C 116 20 114 40 112 56 s M 10 70 H 30 V 94 s
    figure.flexibility O 40 14 8.5 f M 40 32 L 44 66 M 40 32 L 62 26 L 84 16 M 40 32 L 22 44 L 10 60 M 44 66 L 20 82 L 6 94 M 44 66 L 68 82 L 98 90 w 1.7
    figure.golf O 36 30 8.5 f M 36 48 L 32 80 M 36 50 L 52 54 L 54 36 M 36 50 L 48 40 L 54 36 M 32 80 L 24 126 M 32 80 L 46 98 L 46 126 w 1.7 M 54 36 L 24 6 s
    figure.gymnastics O 28 58 8.5 f M 38 44 L 62 38 M 38 46 L 36 66 L 38 84 M 38 46 L 50 66 L 52 84 M 62 38 L 40 18 L 22 6 M 62 38 L 84 26 L 100 8 w 1.7
    figure.hand.cycling O 30 12 8.5 f M 32 30 L 40 58 M 34 34 L 56 40 L 70 34 M 40 58 L 64 66 L 82 88 w 1.7 A 32 74 26 -60 250 s
    figure.handball O 60 24 8.5 f M 56 42 L 40 62 M 56 42 L 78 36 L 94 20 M 56 42 L 38 34 L 24 40 M 40 62 L 60 74 L 66 98 M 40 62 L 22 74 L 4 70 w 1.7 O 110 12 8.5 f
    figure.highintensity.intervaltraining O 38 14 8.5 f M 38 32 L 34 66 M 38 32 L 20 24 L 14 6 M 38 32 L 56 26 L 62 8 M 34 66 L 54 78 L 50 104 M 34 66 L 26 92 L 12 114 w 1.7
    figure.hiking O 36 12 8.5 f M 34 30 L 32 62 M 34 32 L 48 48 L 60 50 M 32 62 L 46 80 L 48 106 M 32 62 L 22 84 L 8 106 w 1.7 M 62 42 V 108 s M 20 28 L 14 54 w 2.4
    figure.hockey O 60 10 8.5 f M 54 26 L 38 50 M 54 28 L 60 48 L 78 54 M 54 28 L 38 40 L 50 54 M 38 50 L 54 66 L 44 88 M 38 50 L 22 66 L 4 64 w 1.7 M 48 48 L 104 84 H 120 s
    figure.hunting O 40 16 8.5 f M 40 34 L 36 66 M 40 36 L 58 46 L 72 34 M 40 36 L 52 30 L 60 36 M 36 66 L 50 84 L 52 106 M 36 66 L 20 86 L 8 106 w 1.7 M 44 34 L 114 28 s
    figure.ice.hockey =figure.hockey
    figure.ice.skating O 84 16 8.5 f M 74 30 L 48 42 M 74 30 L 94 38 L 114 30 M 74 30 L 60 16 L 42 8 M 48 42 L 68 62 L 64 94 M 48 42 L 26 54 L 6 52 w 1.7 M 50 106 H 82 s
    figure.indoor.cycle O 40 12 8.5 f M 36 28 L 24 52 M 36 30 L 50 44 L 60 42 M 24 52 L 46 60 L 38 84 w 1.7 M 24 62 V 90 M 8 108 H 70 M 24 90 L 14 106 M 60 40 L 56 106 s O 40 88 12 s
    figure.indoor.rowing O 44 12 8.5 f M 40 28 L 34 54 M 40 32 L 58 40 L 74 38 M 34 54 L 58 46 L 74 66 w 1.7 M 4 72 H 86 M 76 36 V 82 M 12 82 H 20 s
    figure.indoor.soccer O 54 12 8.5 f M 50 30 L 42 60 M 50 30 L 32 32 L 20 48 M 50 30 L 66 42 L 82 36 M 42 60 L 62 72 L 76 88 M 42 60 L 32 84 L 10 92 w 1.7 O 88 100 8.5 f
    figure.jumprope O 33 24 8.5 f M 33 42 L 33 72 M 33 44 L 14 54 L 8 70 M 33 44 L 52 54 L 58 70 M 33 72 L 24 112 M 33 72 L 42 112 w 1.7 M 8 70 C -2 20 14 4 33 4 C 52 4 68 20 58 70 C 62 110 50 129 33 129 C 16 129 4 110 8 70 s
    figure.kickboxing O 34 14 8.5 f M 36 32 L 40 64 M 36 34 L 54 42 L 62 28 M 36 34 L 20 44 L 28 58 M 40 64 L 64 56 L 88 44 M 40 64 L 32 88 L 36 112 w 1.7
    figure.lacrosse O 50 36 8.5 f M 48 54 L 38 86 M 48 54 L 66 50 L 74 34 M 48 54 L 60 62 L 70 42 M 38 86 L 56 100 L 54 122 M 38 86 L 22 102 L 8 120 w 1.7 M 72 40 L 82 20 s E 86 12 7 9 s
    figure.martial.arts O 30 16 8.5 f M 32 34 L 38 66 M 32 36 L 52 44 L 62 32 M 32 36 L 14 46 L 22 60 M 38 66 L 62 56 L 82 36 M 38 66 L 32 90 L 36 112 w 1.7
    figure.mind.and.body O 52 10 8.5 f M 52 28 L 52 62 M 52 30 L 32 48 L 12 62 M 52 30 L 72 48 L 92 62 M 52 64 L 20 74 L 56 84 M 52 64 L 84 74 L 48 84 w 1.7
    figure.mixed.cardio O 46 12 8.5 f M 44 30 L 40 62 M 44 32 L 62 40 L 76 28 M 44 32 L 26 42 L 14 34 M 40 62 L 60 72 L 56 96 M 40 62 L 28 86 L 8 106 w 1.7
    figure.open.water.swim O 74 26 8.5 f M 60 36 L 30 46 M 60 36 L 48 14 L 72 6 w 1.7 M 4 58 C 16 50 24 50 36 58 C 48 66 68 66 80 58 C 92 50 100 50 112 58 M 4 76 C 16 68 24 68 36 76 C 48 84 68 84 80 76 C 92 68 100 68 112 76 s
    figure.outdoor.cycle O 74 10 8.5 f M 66 24 L 44 36 M 66 26 L 78 42 L 94 42 M 44 36 L 62 52 L 56 76 w 1.7 O 24 68 20 s O 100 68 20 s
    figure.outdoor.rowing O 46 12 8.5 f M 42 28 L 34 54 M 42 32 L 58 44 L 70 40 M 34 54 L 56 56 L 70 68 w 1.7 M 84 20 L 30 88 M 4 72 H 87 M 4 92 C 20 84 30 84 44 92 C 58 100 70 100 87 92 s
    figure.outdoor.soccer =figure.indoor.soccer
    figure.pickleball O 44 28 8.5 f M 42 46 L 36 76 M 42 46 L 62 46 L 74 34 M 42 46 L 26 56 L 14 48 M 36 76 L 52 90 L 52 110 M 36 76 L 20 92 L 10 110 w 1.7 R 72 10 16 22 6 f
    figure.pilates O 24 30 8.5 f M 36 38 L 66 58 M 36 38 L 60 34 L 78 38 M 66 58 L 94 36 L 120 12 w 1.7 M 4 78 H 129 s
    figure.play O 60 14 8.5 f M 56 32 L 46 62 M 56 32 L 36 26 L 24 8 M 56 32 L 74 44 L 92 40 M 46 62 L 66 78 L 62 108 M 46 62 L 28 80 L 8 74 w 1.7 O 104 24 9 f
    figure.pool.swim O 74 18 8.5 f M 60 26 L 30 34 M 60 26 L 46 8 L 70 4 w 1.7 M 4 48 C 16 40 24 40 36 48 C 48 56 68 56 80 48 C 92 40 100 40 112 48 s
    figure.racquetball O 54 14 8.5 f M 48 30 L 36 56 M 48 30 L 68 38 L 84 30 M 48 30 L 30 34 L 18 24 M 36 56 L 56 66 L 60 90 M 36 56 L 20 72 L 4 86 w 1.7 E 98 20 12 9 s
    figure.roll O 34 10 8.5 f M 32 28 L 34 58 L 58 58 L 68 84 M 33 40 L 54 40 w 1.7 A 34 76 28 -100 200 s
    figure.roll.runningpace O 60 10 8.5 f M 56 28 L 44 56 L 72 62 L 84 84 M 54 36 L 74 42 L 88 34 w 1.7 A 44 72 26 -100 190 s M 4 30 H 30 M 4 48 H 18 s
    figure.rolling O 40 16 8.5 f M 48 32 L 66 52 M 48 32 L 28 42 L 32 60 M 66 52 L 90 40 L 106 22 M 66 52 L 56 30 L 76 14 w 1.7 M 4 72 H 108 s
    figure.rower =figure.indoor.rowing
    figure.rugby O 72 14 8.5 f M 62 28 L 42 52 M 62 28 L 80 42 L 96 38 M 62 28 L 42 24 L 28 34 M 42 52 L 62 68 L 56 104 M 42 52 L 24 72 L 4 78 w 1.7 E 108 30 12 7 f
    figure.run O 54 10 8.5 f M 50 28 L 38 62 M 50 28 L 26 28 L 14 46 M 50 28 L 58 46 L 76 44 M 38 62 L 58 72 L 54 102 M 38 62 L 28 82 L 6 80 w 1.7
    figure.sailing O 34 40 8.5 f M 34 56 L 24 80 M 34 58 L 56 58 M 24 80 L 48 82 w 1.7 M 62 4 V 88 M 62 8 C 86 22 100 52 104 76 H 62 M 4 92 H 113 L 102 109 H 18 Z s
    figure.seated.side @figure.seated.side.left 0 0 94 98
    figure.seated.side.air.distribution.lower @figure.seated.side.left.air.distribution.lower 0 0 94 98
    figure.seated.side.air.distribution.middle @figure.seated.side.left.air.distribution.middle 0 0 94 98
    figure.seated.side.air.distribution.middle.and.lower @figure.seated.side.left.air.distribution.middle.and.lower 0 0 113 98
    figure.seated.side.air.distribution.middle.and.lower.angled @figure.seated.side.left.air.distribution.middle.and.lower.angled 0 0 109 98
    figure.seated.side.air.distribution.upper @figure.seated.side.left.air.distribution.upper 0 0 94 98
    figure.seated.side.air.distribution.upper.angled.and.lower.angled @figure.seated.side.left.air.distribution.upper.angled.and.lower.angled 0 0 109 103
    figure.seated.side.air.distribution.upper.angled.and.middle @figure.seated.side.left.air.distribution.upper.angled.and.middle 0 0 109 103
    figure.seated.side.air.distribution.upper.angled.and.middle.and.lower.angled @figure.seated.side.left.air.distribution.upper.angled.and.middle.and.lower.angled 0 0 109 103
    figure.seated.side.air.lower @figure.seated.side.left.air.distribution.lower 0 0 94 98
    figure.seated.side.air.upper @figure.seated.side.left.air.distribution.middle 0 0 94 98
    figure.seated.side.air.upper.and.lower @figure.seated.side.left.air.distribution.middle.and.lower 0 0 113 98
    figure.seated.side.air.windshield @figure.seated.side.left.air.distribution.upper 0 0 94 98
    figure.seated.side.airbag.off @figure.seated.side.left.airbag.off 0 0 94 99
    figure.seated.side.airbag.off.2 @figure.seated.side.left.airbag.off.2 0 0 128 99
    figure.seated.side.airbag.on @figure.seated.side.left.airbag.on 0 0 94 99
    figure.seated.side.airbag.on.2 @figure.seated.side.left.airbag.on.2 0 0 128 99
    figure.seated.side.automatic @figure.seated.side.left.automatic 0 0 94 98
    figure.seated.side.windshield.front.and.heat.waves @figure.seated.side.left.windshield.front.and.heat.waves 0 0 107 98
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.lower @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.lower 0 0 144 99
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.middle @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.middle 0 0 144 98
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.middle.and.lower @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.middle.and.lower 0 0 144 98
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.upper @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.upper 0 0 144 99
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.upper.and.lower @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.upper.and.lower 0 0 144 118
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.upper.and.middle @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.upper.and.middle 0 0 144 118
    figure.seated.side.windshield.front.and.heat.waves.air.distribution.upper.and.middle.and.lower @figure.seated.side.left.windshield.front.and.heat.waves.air.distribution.upper.and.middle.and.lower 0 0 144 118
    figure.skateboarding O 54 14 8.5 f M 48 30 L 36 54 M 48 30 L 66 38 L 84 28 M 48 30 L 30 28 L 14 38 M 36 54 L 58 68 L 60 94 M 36 54 L 24 76 L 30 96 w 1.7 M 6 100 C 14 106 70 106 88 98 s O 26 114 6 f O 66 114 6 f
    figure.skating @figure.skateboarding 0 0 93 122
    figure.skiing.crosscountry O 68 12 8.5 f M 62 28 L 48 54 M 62 30 L 80 42 L 92 36 M 62 30 L 42 36 L 30 52 M 48 54 L 68 68 L 68 92 M 48 54 L 34 76 L 14 84 w 1.7 M 92 34 L 108 90 M 4 100 H 122 s
    figure.skiing.downhill O 60 18 8.5 f M 50 34 L 30 52 M 50 36 L 64 50 L 80 44 M 50 36 L 32 34 L 18 44 M 30 52 L 54 66 L 48 90 w 1.7 M 4 82 L 92 117 L 100 112 M 80 42 L 96 74 s
    figure.snowboarding O 56 12 8.5 f M 50 28 L 38 48 M 50 30 L 70 36 L 88 28 M 50 30 L 30 26 L 14 34 M 38 48 L 62 58 L 70 80 M 38 48 L 24 60 L 28 72 w 1.7 M 6 66 L 94 93 s
    figure.soccer =figure.indoor.soccer
    figure.socialdance O 40 12 8.5 f M 40 30 L 38 64 M 40 32 L 66 24 L 98 20 M 38 64 L 28 104 M 38 64 L 48 104 w 1.7 O 82 16 8.5 f M 80 34 L 82 64 M 80 36 L 54 46 M 82 64 L 74 104 M 82 64 L 94 104 w 1.7
    figure.softball O 44 28 8.5 f M 42 46 L 36 76 M 42 46 L 60 50 L 70 34 M 42 46 L 28 56 L 16 48 M 36 76 L 54 90 L 54 110 M 36 76 L 20 92 L 8 110 w 1.7 O 78 22 8 f
    figure.squash O 50 34 8.5 f M 46 50 L 36 80 M 46 50 L 68 46 L 78 28 M 46 50 L 28 58 L 16 48 M 36 80 L 56 94 L 56 118 M 36 80 L 20 98 L 6 116 w 1.7 E 88 14 9 11 s
    figure.stair.stepper O 36 12 8.5 f M 34 30 L 30 62 M 34 32 L 50 46 L 62 40 M 30 62 L 48 70 L 42 92 M 30 62 L 22 86 L 14 102 w 1.7 M 74 20 L 60 116 M 4 116 H 77 s
    figure.stairs O 36 12 8.5 f M 34 30 L 30 60 M 34 32 L 50 44 L 62 40 M 30 60 L 50 66 L 48 88 M 30 60 L 22 84 L 8 98 w 1.7 M 4 123 H 24 V 108 H 46 V 94 H 68 V 78 H 88 s
    figure.stand O 23 10 8.5 f M 23 28 L 23 62 M 23 28 L 7 36 L 6 62 M 23 28 L 39 36 L 40 62 M 23 62 L 15 104 M 23 62 L 31 104 w 1.7
    figure.stand.dress O 30 10 8.5 f M 30 28 L 18 36 L 8 62 M 30 28 L 42 36 L 52 62 M 25 80 L 25 104 M 35 80 L 35 104 w 1.7 M 30 30 L 16 78 H 44 Z g 10
    figure.step.training O 40 12 8.5 f M 38 30 L 34 62 M 38 32 L 54 46 L 66 38 M 38 32 L 20 42 L 12 56 M 34 62 L 54 70 L 50 94 M 34 62 L 24 86 L 10 106 w 1.7 M 34 102 H 82 V 116 H 34 Z s
    figure.strengthtraining.functional O 40 22 8.5 f M 40 40 L 40 70 M 40 40 L 20 34 L 14 16 M 40 40 L 60 34 L 66 16 M 40 70 L 28 104 M 40 70 L 52 104 w 1.7 M 4 12 H 76 s M 6 2 V 22 M 74 2 V 22 w 1.6
    figure.strengthtraining.traditional O 58 26 8.5 f M 58 44 L 58 72 M 58 44 L 34 38 L 30 14 M 58 44 L 82 38 L 86 14 M 58 72 L 42 112 M 58 72 L 74 112 w 1.7 M 8 12 H 110 s M 14 2 V 22 M 104 2 V 22 w 2
    figure.surfing O 56 12 8.5 f M 50 28 L 40 54 M 50 30 L 72 34 L 94 24 M 50 30 L 30 30 L 12 42 M 40 54 L 62 66 L 68 88 M 40 54 L 26 72 L 32 90 w 1.7 M 6 92 C 30 100 80 98 112 84 s M 4 112 C 20 104 30 104 44 112 C 58 120 70 120 84 112 s
    figure.table.tennis O 50 14 8.5 f M 44 30 L 32 58 M 44 32 L 64 40 L 78 32 M 44 32 L 28 42 L 16 36 M 32 58 L 50 72 L 48 102 M 32 58 L 18 80 L 6 102 w 1.7 O 90 26 9 f O 104 52 4.5 f
    figure.taichi O 46 14 8.5 f M 44 32 L 40 62 M 44 34 L 62 42 L 78 34 M 44 34 L 26 42 L 16 58 M 40 62 L 60 80 L 70 112 M 40 62 L 22 80 L 20 112 w 1.7
    figure.tennis O 46 30 8.5 f M 42 46 L 34 76 M 42 46 L 62 44 L 74 32 M 42 46 L 26 56 L 14 46 M 34 76 L 52 90 L 52 112 M 34 76 L 18 94 L 6 112 w 1.7 E 82 18 10 12 s
    figure.track.and.field O 54 14 8.5 f M 50 32 L 40 62 M 50 32 L 32 28 L 16 40 M 50 32 L 64 46 L 84 40 M 40 62 L 64 66 L 66 90 M 40 62 L 28 84 L 8 90 w 1.7 M 4 117 H 93 M 74 117 V 100 s
    figure.volleyball O 38 36 8.5 f M 36 54 L 32 84 M 36 54 L 52 40 L 58 22 M 36 54 L 22 42 L 18 26 M 32 84 L 48 100 L 46 120 M 32 84 L 18 100 L 8 118 w 1.7 O 70 10 8.5 f
    figure.walk O 38 10 8.5 f M 38 28 L 36 62 M 38 28 L 16 40 L 10 58 M 38 28 L 52 46 L 64 52 M 36 62 L 50 82 L 56 104 M 36 62 L 26 86 L 10 104 w 1.7
    figure.walk.motion O 88 10 8.5 f M 88 28 L 86 62 M 88 28 L 66 40 L 60 58 M 88 28 L 102 46 L 114 52 M 86 62 L 100 82 L 106 104 M 86 62 L 76 86 L 60 104 w 1.7 M 4 26 H 46 M 16 52 H 42 M 4 78 H 46 s
    figure.water.fitness O 58 12 8.5 f M 58 30 L 58 52 M 58 32 L 36 26 L 20 10 M 58 32 L 80 26 L 96 10 w 1.7 M 4 60 C 16 52 24 52 36 60 C 48 68 68 68 80 60 C 92 52 100 52 112 60 M 4 78 C 16 70 24 70 36 78 C 48 86 68 86 80 78 C 92 70 100 70 112 78 s
    figure.waterpolo O 54 28 8.5 f M 54 46 L 54 60 M 54 46 L 78 38 L 90 22 M 54 46 L 34 54 w 1.7 O 104 12 8.5 f M 4 68 C 16 60 24 60 36 68 C 48 76 68 76 80 68 C 92 60 100 60 112 68 M 4 86 C 16 78 24 78 36 86 C 48 94 68 94 80 86 C 92 78 100 78 112 86 s
    figure.wave O 25 10 8.5 f M 25 30 L 25 62 M 25 30 L 10 24 L 6 6 M 25 30 L 42 38 L 44 60 M 25 62 L 17 104 M 25 62 L 33 104 w 1.7
    figure.wrestling O 30 24 8.5 f M 40 34 L 62 50 M 40 36 L 30 54 L 10 58 M 62 50 L 50 66 L 56 84 M 62 50 L 86 60 L 100 82 w 1.7 O 74 12 8.5 f M 66 28 L 50 16 L 32 6 M 68 28 L 84 40 L 96 54 w 1.7
    figure.yoga O 50 24 8.5 f M 50 42 L 50 68 M 50 44 L 66 24 L 51 5 M 50 44 L 34 24 L 49 5 M 50 68 L 16 84 L 50 100 M 50 68 L 84 84 L 50 100 w 1.7 M 4 106 H 97 s
    filemenu.and.cursorarrow @filemenu.and.pointer.arrow 0 0 122 103
    filemenu.and.cursorarrow.rtl @filemenu.and.pointer.arrow.rtl 0 0 125 103
    filemenu.and.selection M 4 4 H 111 M 20 20 H 95 V 76 Q 95 86 85 86 H 30 Q 20 86 20 76 Z M 34 36 H 80 M 34 68 H 66 s R 28 46 59 12 3 f
    film R 4 4 107 82 14 s M 30 4 V 86 M 85 4 V 86 M 30 45 H 85 M 4 24.5 H 30 M 4 45 H 30 M 4 65.5 H 30 M 85 24.5 H 111 M 85 45 H 111 M 85 65.5 H 111 s
    film.fill R 4 4 107 82 14 g 8 R 11 15 14 11 3 x R 11 32 14 11 3 x R 11 49 14 11 3 x R 11 66 14 11 3 x R 90 15 14 11 3 x R 90 32 14 11 3 x R 90 49 14 11 3 x R 90 66 14 11 3 x M 32 45 H 83 y
    film.stack @film 0 22 103 86 M 12 12 H 91 M 22 2 H 81 s
    fireplace M 4 4 H 108 V 18 H 4 Z M 12 18 V 94 M 100 18 V 94 M 4 94 H 108 M 30 94 V 54 C 30 38 82 38 82 54 V 94 s @flame 46 58 20 30
    firewall @shield 0 0 81 99 M 6 34 H 75 M 5 54 H 76 M 14 74 H 67 M 30 14 V 34 M 52 14 V 34 M 40.5 34 V 54 M 26 54 V 74 M 55 54 V 74 t
    fireworks M 50 36 50 4 M 57 37.9 73 10.2 M 62.1 43 89.8 27 M 64 50 96 50 M 62.1 57 89.8 73 M 57 62.1 73 89.8 M 50 64 50 96 M 43 62.1 27 89.8 M 37.9 57 10.2 73 M 36 50 4 50 M 37.9 43 10.2 27 M 43 37.9 27 10.2 s O 50 50 5 f
    fish M 4 62 C 24 26 72 10 104 52 L 132 22 C 126 50 126 72 132 98 L 104 72 C 72 114 24 98 4 62 Z s O 30 54 5 f M 50 40 C 58 52 58 72 50 84 M 62 26 C 72 8 84 4 92 4 L 86 32 s
    flag M 5 93 V 10 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 60 s $ 16 18 56 36
    flag.2.crossed M 24 97 L 100 30 M 150 97 L 74 30 M 8 50 L 34 8 C 52 18 62 8 76 18 L 52 56 C 38 46 24 58 8 50 Z M 166 50 L 140 8 C 122 18 112 8 98 18 L 122 56 C 136 46 150 58 166 50 Z s
    flag.checkered =flag.pattern.checkered
    flag.checkered.2.crossed @flag.pattern.checkered.2.crossed 0 0 174 101
    flag.checkered.circle @flag.pattern.checkered.circle 0 0 100 100
    flag.checkered.circle.fill @flag.pattern.checkered.circle.fill 0 0 100 100
    flag.fill M 5 93 V 10 s M 5 12 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 60 Z s M 5 12 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 60 Z f
    flag.pattern.checkered M 5 92 V 8 C 20 2 32 4 44 9 C 56 14 68 14 82 8 V 58 C 68 64 56 63 44 58 C 32 53 20 52 5 58 s M 5 8 L 24 5 V 21 H 5 Z f M 44 9 L 63 12 V 29 L 44 26 Z f M 24 21 L 44 26 V 42 L 24 37 Z f M 63 29 L 82 24 V 41 L 63 46 Z f M 5 38 L 24 37 V 53 L 5 56 Z f M 44 42 L 63 46 V 62 L 44 58 Z f
    flame M 38 5 C 42 28 70 36 76 64 C 80 86 62 102 41 102 C 19 102 4 86 5 66 C 5 52 12 44 18 36 C 20 46 24 52 31 52 C 42 48 30 24 38 5 Z s M 41 101 C 28 97 26 84 36 72 C 42 80 54 82 54 92 C 54 98 48 101 41 101 t
    flask M 32 4 H 61 M 36 4 V 36 L 7 84 C 1 92 6 98 14 98 H 79 C 87 98 92 92 86 84 L 57 36 V 4 M 22 62 H 71 s
    fleuron M 46 50 C 20 50 4 36 6 12 C 30 4 46 20 46 50 C 46 20 62 4 87 12 C 89 36 72 50 46 50 C 46 78 30 96 8 92 M 46 50 C 50 78 62 100 84 102 s
    flip.horizontal @arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right 0 0 114 106
    flip.horizontal.fill @arrow.trianglehead.left.and.right.righttriangle.left.righttriangle.right.fill 0 0 114 106
    florinsign Tƒ 0 0 70 f
    florinsign.arrow.circlepath @florinsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    flowchart R 30 4 45 28 6 s R 4 76 36 30 6 s R 64 76 37 30 6 s M 52.5 32 V 54 M 22 74 V 54 H 82 V 74 s
    fn Tfn 0 0 70 f
    folder M 4.5 17 Q 4.5 4.5 17 4.5 H 33 Q 39 4.5 43 8 L 47 11.5 Q 51 15 58 15 H 94 Q 106.5 15 106.5 27.5 V 73 Q 106.5 85.5 94 85.5 H 17 Q 4.5 85.5 4.5 73 Z s M 5 34 H 106 s $ 28 42 56 36
    folder.badge.gear @folder.badge.gearshape 0 0 132 91
    folder.fill M 4.5 17 Q 4.5 4.5 17 4.5 H 33 Q 39 4.5 43 8 L 47 11.5 Q 51 15 58 15 H 94 Q 106.5 15 106.5 27.5 V 73 Q 106.5 85.5 94 85.5 H 17 Q 4.5 85.5 4.5 73 Z g 8 M -5 31 H 116 y
    folder.fill.badge.gear @folder.fill.badge.gearshape 0 0 132 91
    football =american.football
    football.circle @american.football.circle 0 0 100 100
    football.circle.fill @american.football.circle.fill 0 0 100 100
    football.fill @american.football.fill 0 0 99 99
    fork.knife M 4 4 V 26 C 4 36 10 41 17 41 C 24 41 30 36 30 26 V 4 M 17 4 V 109 M 50 72 V 109 M 50 72 V 4 C 62 12 64 34 63 64 Q 63 72 55 72 Z s
    forward M 5 12 Q 5 2 14 7 L 60 32 Q 67 37.5 60 43 L 14 68 Q 5 73 5 63 Z s M 68 12 Q 68 2 77 7 L 123 32 Q 130 37.5 123 43 L 77 68 Q 68 73 68 63 Z s
    forward.end M 5 11 Q 5 1 15 6 L 54 32 Q 61 37.5 54 43 L 15 69 Q 5 74 5 64 Z s M 71 5 V 70 s
    forward.end.alt M 5 11 Q 5 1 15 6 L 58 32 Q 65 37.5 58 43 L 15 69 Q 5 74 5 64 Z s M 72 12 Q 72 1 82 6 L 118 32 Q 125 37.5 118 43 L 82 69 Q 72 74 72 64 Z s M 137 5 V 70 s
    forward.frame M 70 9 V 66 s M 6 10 Q 6 4 12 6 L 54 34 Q 58 37.5 54 41 L 12 69 Q 6 72 6 66 Z s M 86 10 V 65 s
    forward.frame.fill M 8 8 L 60 37.5 L 8 67 Z g 11 M 82 6 V 69 M 98 6 V 69 w 1.5
    fossil.shell M 4 92 C 2 40 24 4 64 4 C 98 4 118 26 118 54 C 118 78 100 92 78 92 Z M 78 92 C 54 92 40 76 42 58 C 44 42 62 36 74 46 C 84 54 78 70 66 68 s
    francsign T₣ 0 0 70 f
    francsign.arrow.circlepath @francsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    frying.pan E 50 44 46 38 s M 94 40 L 148 30 s E 46 42 18 14 t
    fuelpump M 8 104 V 16 Q 8 4 20 4 H 54 Q 66 4 66 16 V 104 M 4 104 H 70 s R 20 18 34 24 4 s M 66 56 H 74 Q 82 56 82 64 V 82 C 82 96 98 96 98 82 V 38 L 82 20 M 98 48 H 90 Q 84 48 84 40 V 24 s
    function M 4 68 C 18 70 20 58 24 36 C 28 14 30 2 46 4 M 12 28 H 40 s M 60 14 C 50 26 50 46 60 58 M 116 14 C 126 26 126 46 116 58 s M 76 24 L 100 50 M 100 24 L 76 50 s
    gamecontroller M 42 4 H 99 C 118 4 125 16 131 42 C 136 62 138 72 133 79 C 126 87 116 85 108 76 L 99 66 H 42 L 33 76 C 25 85 15 87 8 79 C 3 72 5 62 10 42 C 16 16 23 4 42 4 Z s M 45 23 V 47 M 33 35 H 57 s O 88 42 5.5 f O 102 28 5.5 f
    gauge O 50 50 46 s M 50 54 L 72 30 s O 50 54 8 f
    gauge.badge.minus @gauge.with.dots.needle.bottom.50percent.badge.minus 0 0 118 100
    gauge.badge.plus @gauge.with.dots.needle.bottom.50percent.badge.plus 0 0 118 100
    gauge.high @gauge.with.dots.needle.bottom.100percent 0 0 100 100
    gauge.low @gauge.with.dots.needle.bottom.0percent 0 0 100 100
    gauge.medium @gauge.with.dots.needle.bottom.50percent 0 0 100 100
    gauge.medium.badge.minus @gauge.with.dots.needle.bottom.50percent.badge.minus 0 0 118 100
    gauge.medium.badge.plus @gauge.with.dots.needle.bottom.50percent.badge.plus 0 0 118 100
    gauge.open.with.lines.needle.33percent.and.arrowtriangle.from.0percent.to.50percent @gauge.open.with.lines.needle.33percent.and.arrow.trianglehead.from.0percent.to.50percent 0 0 120 134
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
    gearshape.arrow.triangle.2.circlepath @gearshape.arrow.trianglehead.2.clockwise.rotate.90 0 0 119 100
    gift M 14 46 V 84 Q 14 98 28 98 H 66 Q 80 98 80 84 V 46 M 47 24 V 98 s R 4 24 86 22 6 s M 47 24 C 40 2 18 0 18 12 C 18 20 26 24 47 24 C 68 24 76 20 76 12 C 76 0 54 2 47 24 s
    gift.fill M 44 52 H 10 V 84 Q 10 102 28 102 H 44 Z f M 50 52 H 84 V 84 Q 84 102 66 102 H 50 Z f M 44 46 V 22 H 8 Q 0 22 0 30 V 38 Q 0 46 8 46 Z f M 50 46 V 22 H 86 Q 94 22 94 30 V 38 Q 94 46 86 46 Z f M 47 22 C 40 2 18 0 18 12 C 18 20 26 22 47 22 C 68 22 76 20 76 12 C 76 0 54 2 47 22 s
    giftcard R 4 4 107 75 14 s M 4 48 H 111 M 46 4 V 79 M 46 48 C 20 56 24 24 46 48 C 68 24 72 56 46 48 M 46 48 L 30 68 M 46 48 L 62 68 s
    giftcard.fill R 0 0 115 83 18 f M 0 48 H 115 M 46 0 V 83 M 46 48 C 20 56 24 24 46 48 C 68 24 72 56 46 48 M 46 48 L 30 68 M 46 48 L 62 68 k 0.9
    globe O 50 50 46 s E 50 50 20 46 s M 50 4 V 96 M 4 50 H 96 M 12 26 C 34 36 66 36 88 26 M 12 74 C 34 64 66 64 88 74 s
    globe.americas O 50 50 46 s M 30 12 C 26 20 32 26 28 32 C 22 36 22 44 30 46 C 40 46 44 54 40 62 C 44 70 42 80 48 86 C 56 80 56 74 64 68 C 70 62 68 54 60 50 C 52 48 50 42 44 42 C 46 34 56 34 58 26 C 54 20 60 14 56 8 C 46 4 38 6 30 12 Z f
    globe.asia.australia O 50 50 46 s M 24 20 C 30 30 26 38 34 42 C 42 40 44 50 52 52 C 56 44 66 42 70 32 C 68 22 78 24 76 16 C 62 6 40 6 24 20 Z f M 54 70 C 62 64 72 66 78 72 C 72 82 64 86 56 84 C 52 80 52 74 54 70 Z f
    globe.central.south.asia O 50 50 46 s M 22 20 C 24 32 20 40 28 46 C 36 44 42 50 46 64 C 52 58 56 48 64 46 C 74 44 80 36 88 34 C 78 14 60 6 46 6 C 36 8 28 12 22 20 Z f
    globe.desk O 48 46 40 s E 48 46 17 40 t M 9 46 H 87 M 48 6 V 86 t M 24 106 H 72 M 48 92 V 104 s
    globe.europe.africa O 50 50 46 s M 40 10 C 42 18 34 22 36 30 C 30 36 26 44 30 52 C 36 58 46 52 50 58 C 50 68 54 78 60 86 C 68 82 70 72 74 64 C 82 58 84 50 92 46 C 92 34 86 22 76 14 C 66 8 52 6 40 10 Z f
    gobackward =arrow.trianglehead.counterclockwise
    gobackward.10 @10.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.10.ar @10.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.10.hi @10.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.15 @15.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.15.ar @15.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.15.hi @15.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.30 @30.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.30.ar @30.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.30.hi @30.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.45 @45.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.45.ar @45.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.45.hi @45.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.5 @5.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.5.ar @5.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.5.hi @5.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.60 @60.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.60.ar @60.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.60.hi @60.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.75 @75.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.75.ar @75.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.75.hi @75.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.90 @90.arrow.trianglehead.counterclockwise 0 0 100 109
    gobackward.90.ar @90.arrow.trianglehead.counterclockwise.ar 0 0 100 109
    gobackward.90.hi @90.arrow.trianglehead.counterclockwise.hi 0 0 100 109
    gobackward.minus @minus.arrow.trianglehead.counterclockwise 0 0 100 109
    goforward =arrow.trianglehead.clockwise
    goforward.10 @10.arrow.trianglehead.clockwise 0 0 100 109
    goforward.10.ar @10.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.10.hi @10.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.15 @15.arrow.trianglehead.clockwise 0 0 100 109
    goforward.15.ar @15.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.15.hi @15.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.30 @30.arrow.trianglehead.clockwise 0 0 100 109
    goforward.30.ar @30.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.30.hi @30.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.45 @45.arrow.trianglehead.clockwise 0 0 100 109
    goforward.45.ar @45.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.45.hi @45.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.5 @5.arrow.trianglehead.clockwise 0 0 100 109
    goforward.5.ar @5.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.5.hi @5.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.60 @60.arrow.trianglehead.clockwise 0 0 100 109
    goforward.60.ar @60.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.60.hi @60.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.75 @75.arrow.trianglehead.clockwise 0 0 100 109
    goforward.75.ar @75.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.75.hi @75.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.90 @90.arrow.trianglehead.clockwise 0 0 100 109
    goforward.90.ar @90.arrow.trianglehead.clockwise.ar 0 0 100 109
    goforward.90.hi @90.arrow.trianglehead.clockwise.hi 0 0 100 109
    goforward.plus @plus.arrow.trianglehead.clockwise 0 0 100 109
    graduationcap M 4 42 L 62 10 Q 66.5 7 71 10 L 129 42 L 71 76 Q 66.5 79 62 76 Z s M 28 58 V 98 C 42 118 92 118 105 98 V 58 M 129 44 V 100 s
    greaterthan M 4 4 L 63 33 L 4 62 s
    greaterthanorequalto =lessthanorequalto |
    greetingcard M 12 4 H 69 Q 77 4 77 12 V 98 Q 77 106 69 106 H 12 Q 4 106 4 98 V 12 Q 4 4 12 4 Z M 18 4 V 106 s @heart 32 38 32 30
    grid M 32 4 V 89 M 62 4 V 89 M 4 32 H 90 M 4 61 H 90 s
    guaranisign T₲ 0 0 70 f
    guaranisign.arrow.circlepath @guaranisign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    guitars M 66 52 L 96 22 L 112 8 L 120 16 L 104 32 L 76 62 C 82 76 72 84 62 84 C 56 98 36 104 20 96 C 4 84 2 66 14 54 C 24 46 32 52 38 44 C 44 36 58 40 66 52 Z s O 50 62 7 s M 26 74 L 38 86 s
    gym.bag @duffle.bag 0 0 136 97
    gym.bag.fill @duffle.bag.fill 0 0 136 98
    h.square.fill.on.square.fill @h.square.on.square.fill 0 0 103 102
    hammer M 62 42 L 14 100 C 8 108 18 118 26 111 L 82 60 s M 34 14 C 52 2 72 4 84 16 L 98 30 L 106 28 L 120 42 L 104 58 L 90 44 L 82 48 L 62 30 C 54 22 46 18 34 14 Z s
    hammer.fill M 62 42 L 14 100 C 8 108 18 118 26 111 L 82 60 Z g 8 M 34 14 C 52 2 72 4 84 16 L 98 30 L 106 28 L 120 42 L 104 58 L 90 44 L 82 48 L 62 30 C 54 22 46 18 34 14 Z h g 8
    hand.app @hand.raised.app 0 0 90 90
    hand.app.fill @hand.raised.app.fill 0 0 90 90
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
    hands.sparkles @hands.and.sparkles 0 0 112 130
    hands.sparkles.fill @hands.and.sparkles.fill 0 0 115 130
    hanger M 48 28 C 48 10 74 10 72 -2 M 61 32 L 114 74 Q 120 84 108 84 H 14 Q 2 84 8 74 L 61 32 s
    hare M 8 92 C 2 70 20 46 50 46 C 66 46 74 52 84 52 C 72 40 62 24 58 8 C 74 8 92 26 100 40 C 96 26 96 14 98 4 C 110 10 116 28 116 42 C 130 46 142 56 146 66 C 144 78 130 80 118 80 C 112 88 104 92 96 92 H 120 V 104 H 40 C 26 104 12 102 8 92 Z s M 38 104 C 36 88 46 76 62 74 s O 122 60 4 f
    head.profile.arrow.forward.and.visionpro @head.profile.arrow.forward.and.vision.pro 0 0 95 130
    headphones M 6 64 V 50 C 6 22 24 4 49.5 4 C 75 4 93 22 93 50 V 64 s R 8 60 16 36 7 s R 75 60 16 36 7 s
    headset M 12 60 V 48 C 12 20 30 4 53 4 C 76 4 94 20 94 48 V 60 M 94 84 C 94 102 80 108 62 108 s R 4 56 18 32 8 s R 84 56 18 32 8 s O 56 108 5 f
    hearingaid.ear @hearingdevice.ear 0 0 75 104
    hearingdevice.ear @ear 0 0 75 104
    heart M 48.5 86 C 48.5 86 4.5 58 4.5 30 C 4.5 15 14.5 4.5 27 4.5 C 36 4.5 44 9.5 48.5 18 C 53 9.5 61 4.5 70 4.5 C 82.5 4.5 92.5 15 92.5 30 C 92.5 58 48.5 86 48.5 86 Z s $ 22 24 53 40
    heart.text.square R 4 4 82 82 14 s @heart.fill 18 20 30 27 M 58 26 H 72 M 58 40 H 72 M 20 58 H 70 M 20 70 H 52 t
    heart.text.square.fill R 0 0 90 90 18 f i@heart.fill 18 20 30 27 M 58 26 H 72 M 58 40 H 72 M 20 58 H 70 M 20 70 H 52 j
    hexagon M 42.2 4.5 Q 50 0 57.8 4.5 L 90.7 23.5 Q 98.5 28 98.5 37 L 98.5 75 Q 98.5 84 90.7 88.5 L 57.8 107.5 Q 50 112 42.2 107.5 L 9.3 88.5 Q 1.5 84 1.5 75 L 1.5 37 Q 1.5 28 9.3 23.5 Z s
    hifireceiver R 4 4 138 57 9 s O 112 32 14 s M 20 20 H 80 V 36 H 20 Z M 20 50 H 80 t
    hifispeaker R 4 4 67 93 13 s O 37.5 64 18 s O 37.5 26 8 s O 37.5 64 5 f
    hifispeaker.2 R 4 4 44 105 11 s O 26 74 12 s O 26 30 6 s R 64 4 44 105 11 s O 86 74 12 s O 86 30 6 s
    hifispeaker.and.homepodmini @hifispeaker.and.homepod.mini 0 0 128 111
    hifispeaker.and.homepodmini.fill @hifispeaker.and.homepod.mini.fill 0 0 127 111
    highlighter M 30 62 L 76 6 Q 80 2 85 6 L 95 16 Q 99 20 95 25 L 42 74 L 26 78 Z s M 4 100 H 97 w 1.6
    hockey.puck E 50 22 46 18 s M 4 22 V 54 C 4 66 24 73 50 73 C 76 73 96 66 96 54 V 22 s
    homekit @apple.homekit 0 0 117 103
    homepod M 4 50 C 4 16 16 4 39.5 4 C 63 4 75 16 75 50 C 75 84 63 96 39.5 96 C 16 96 4 84 4 50 Z s E 39.5 18 18 6 t
    homepod.2 @homepod 0 0 74 100 @homepod.mini 46 52 71 62
    homepod.and.homepodmini @homepod.and.homepod.mini 0 0 128 115
    homepod.and.homepodmini.fill @homepod.and.homepod.mini.fill 0 0 127 115
    homepod.mini M 4 46 C 4 16 20 4 48 4 C 76 4 92 16 92 46 C 92 72 76 82 48 82 C 20 82 4 72 4 46 Z s E 48 16 20 6 t
    homepod.mini.2 @homepod.mini 0 0 74 76 @homepod.mini 54 40 74 66
    homepodmini @homepod.mini 0 0 96 88
    homepodmini.2 @homepod.mini.2 0 0 128 106
    homepodmini.2.fill @homepod.mini.2.fill 0 0 128 106
    homepodmini.and.appletv @homepod.mini.and.appletv 0 0 126 114
    homepodmini.and.appletv.fill @homepod.mini.and.appletv.fill 0 0 126 114
    homepodmini.and.appletv.fill.rtl @homepod.mini.and.appletv.fill.rtl 0 0 126 114
    homepodmini.and.appletv.rtl @homepod.mini.and.appletv.rtl 0 0 126 114
    homepodmini.fill @homepod.mini.fill 0 0 96 88
    hourglass M 5 4 H 52 M 5 87 H 52 s M 9 5 V 18 C 9 34 25 36 25 45.5 C 25 55 9 57 9 73 V 86 M 48 5 V 18 C 48 34 32 36 32 45.5 C 32 55 48 57 48 73 V 86 s
    hourglass.and.lock @hourglass.badge.lock 0 0 74 106
    hourglass.bottomhalf.fill @hourglass.bottomhalf.filled 0 0 57 90
    hourglass.bottomhalf.filled @hourglass 0 0 57 91 M 15 83 C 15 68 24 64 28.5 58 C 33 64 42 68 42 83 Z f
    hourglass.tophalf.fill @hourglass.tophalf.filled 0 0 57 90
    hourglass.tophalf.filled @hourglass 0 0 57 91 M 16 20 H 41 C 40 30 32 34 28.5 42 C 25 34 17 30 16 20 Z f
    house M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 19 42 V 86 Q 19 98.5 31 98.5 H 86 Q 98 98.5 98 86 V 42 s M 45 98 V 66 Q 45 61 50 61 H 67 Q 72 61 72 66 V 98 t M 87 9 H 97 V 32 L 87 24 Z f $ 36 42 45 42
    house.bare M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 19 42 V 86 Q 19 98.5 31 98.5 H 86 Q 98 98.5 98 86 V 42 s M 87 9 H 97 V 32 L 87 24 Z f
    house.circle O 50 50 46 s @house 23 22 54 48
    house.fill M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 58.5 20 L 98 54 V 86 Q 98 98.5 86 98.5 H 31 Q 19 98.5 19 86 V 54 Z g 8 M 46 108 V 66 Q 46 62 50 62 H 67 Q 71 62 71 66 V 108 Z i M 87 9 H 97 V 32 L 87 24 Z f
    house.lodge M 4 46 L 100 4 L 196 46 M 24 40 V 81 H 176 V 40 s M 84 80 V 52 H 116 V 80 s
    hryvniasign T₴ 0 0 70 f
    hryvniasign.arrow.circlepath @hryvniasign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    humidifier R 4 24 82 67 14 s M 4 70 H 86 s M 30 12 C 30 4 40 4 44 8 C 50 2 62 4 62 12 s
    humidity M 26 4 C 26 4 5 30 5 46 C 5 60 14 68 26 68 C 38 68 47 60 47 46 C 47 30 26 4 26 4 Z s M 62 14 H 100 M 62 32 H 88 M 62 50 H 100 M 52 76 H 88 s
    hurricane O 31 51 14 s M 8 51 C 8 20 30 4 58 4 C 48 10 44 16 44 24 M 54 51 C 54 82 32 98 4 98 C 14 92 18 86 18 78 s
    hydrogen TH₂ 0 0 70 f
    icloud M 32 81 C 15 81 4 71 4 57 C 4 46 11 37 21 35 C 22 24 32 17 42 19 C 49 9 59 4 70 4 C 89 4 103 17 104 36 C 113 39 119 47 119 57 C 119 71 108 81 92 81 Z s $ 34 34 56 38
    icloud.and.arrow.down M 30 74 C 14 73 4 65 4 53 C 4 43 11 35 21 33 C 22 22 32 15 42 17 C 49 8 59 4 70 4 C 89 4 103 16 104 33 C 113 36 119 43 119 53 C 119 65 109 74 94 74 s M 61.5 42 V 104 M 44 87 L 61.5 105 L 79 87 s
    icloud.and.arrow.down.fill @icloud.fill 0 0 123 85 M 61.5 40 V 90 z 2.6 M 61.5 40 V 104 M 44 87 L 61.5 105 L 79 87 z 2.6 M 61.5 42 V 104 M 44 87 L 61.5 105 L 79 87 s
    icloud.and.arrow.up M 30 74 C 14 73 4 65 4 53 C 4 43 11 35 21 33 C 22 22 32 15 42 17 C 49 8 59 4 70 4 C 89 4 103 16 104 33 C 113 36 119 43 119 53 C 119 65 109 74 94 74 s M 61.5 102 V 42 M 44 59 L 61.5 41 L 79 59 s
    icloud.and.arrow.up.fill @icloud.fill 0 0 123 85 M 61.5 102 V 42 M 44 59 L 61.5 41 L 79 59 z 2.6 M 61.5 101 V 42 M 44 59 L 61.5 41 L 79 59 s
    icloud.slash @icloud 0 7 123 85 M 18 2 L 106 96 z 3 M 18 2 L 106 96 s
    increase.indent M 4 4 H 109 M 50 29.5 H 109 M 50 55 H 109 M 4 80.5 H 109 s M 8 25 L 30 42 L 8 59 Z g 4
    increase.quotelevel M 4 4 V 87 M 24 4 V 87 M 48 24 V 66 s
    indianrupeesign T₹ 0 0 70 f
    indianrupeesign.arrow.circlepath @indianrupeesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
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
    inset.filled.rectangle.and.cursorarrow @inset.filled.rectangle.and.pointer.arrow 0 0 122 103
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
    ipad.and.iphone @ipad.landscape.and.iphone 0 0 124 90
    ipad.and.iphone.slash @ipad.landscape.and.iphone.slash 0 0 124 111
    ipad.gen1 R 4 4 74 102 12 s M 4 18 H 78 M 4 89 H 78 t O 41 97.5 4 f $ 20 28 42 54
    ipad.gen1.landscape =ipad.gen1 >
    ipad.gen2 =ipad
    ipad.gen2.landscape =ipad >
    ipad.homebutton @ipad.gen1 0 0 82 110
    ipad.homebutton.badge.play @ipad.gen1.badge.play 0 0 103 116
    ipad.homebutton.landscape @ipad.gen1.landscape 0 0 115 90
    ipad.homebutton.landscape.badge.play @ipad.gen1.landscape.badge.play 0 0 132 101
    ipad.landscape =ipad >
    iphone R 4 4 55 95 13 s M 23 4 V 6 Q 23 10 27 10 H 36 Q 40 10 40 6 V 4 s M 24 89 H 39 t $ 14 28 35 46
    iphone.and.arrow.forward @iphone.and.arrow.forward.inward 0 0 82 103
    iphone.and.arrow.left.and.arrow.right @iphone.and.arrow.left.and.arrow.right.inward 0 0 166 103
    iphone.gen1 R 4 4 55 95 13 s M 4 18 H 59 M 4 80 H 59 t O 31.5 90 4 f $ 16 30 31 40
    iphone.gen1.landscape =iphone.gen1 >
    iphone.gen1.radiowaves.left.and.right @iphone.gen1 46 0 63 103 %1/2 A 78 51.5 50 145 215 s A 78 51.5 50 -35 35 s %2/2 A 78 51.5 74 145 215 s A 78 51.5 74 -35 35 s
    iphone.gen2 =iphone
    iphone.gen2.landscape =iphone >
    iphone.gen2.radiowaves.left.and.right =iphone.radiowaves.left.and.right
    iphone.gen3 R 4 4 55 95 13 s M 24 16 H 39 s M 24 89 H 39 t
    iphone.gen3.landscape =iphone.gen3 >
    iphone.gen3.radiowaves.left.and.right @iphone.gen3 46 0 63 103 %1/2 A 78 51.5 50 145 215 s A 78 51.5 50 -35 35 s %2/2 A 78 51.5 74 145 215 s A 78 51.5 74 -35 35 s
    iphone.homebutton =iphone.gen1
    iphone.homebutton.badge.play @iphone.gen1.badge.play 0 0 84 110
    iphone.homebutton.circle @iphone.gen1.circle 0 0 100 100
    iphone.homebutton.circle.fill @iphone.gen1.circle.fill 0 0 100 100
    iphone.homebutton.landscape @iphone.gen1.landscape 0 0 103 63
    iphone.homebutton.radiowaves.left.and.right @iphone.gen1.radiowaves.left.and.right 0 0 156 103
    iphone.homebutton.radiowaves.left.and.right.circle @iphone.gen1.radiowaves.left.and.right.circle 0 0 100 100
    iphone.homebutton.radiowaves.left.and.right.circle.fill @iphone.gen1.radiowaves.left.and.right.circle.fill 0 0 100 100
    iphone.homebutton.slash @iphone.gen1.slash 0 0 88 103
    iphone.homebutton.slash.circle @iphone.gen1.slash.circle 0 0 100 100
    iphone.homebutton.slash.circle.fill @iphone.gen1.slash.circle.fill 0 0 100 100
    iphone.landscape =iphone >
    iphone.radiowaves.left.and.right @iphone 46 0 63 103 %1/2 A 78 51.5 50 145 215 s A 78 51.5 50 -35 35 s %2/2 A 78 51.5 74 145 215 s A 78 51.5 74 -35 35 s
    ipod.touch =iphone.gen1
    ipodshuffle.gen1 @ipod.shuffle.gen1 0 0 52 103
    ipodshuffle.gen2 @ipod.shuffle.gen2 0 0 83 65
    ipodshuffle.gen3 @ipod.shuffle.gen3 0 0 52 103
    ipodshuffle.gen4 @ipod.shuffle.gen4 0 0 68 64
    ipodtouch @ipod.touch 0 0 63 103
    ipodtouch.landscape @ipod.touch.landscape 0 0 103 63
    ipodtouch.slash @ipod.touch.slash 0 0 88 103
    italic M 20 4 H 47 M 4 66 H 31 M 34 4 L 17 66 s
    ivfluid.bag M 22 4 H 50 L 68 24 V 64 Q 68 78 54 78 H 18 Q 4 78 4 64 V 24 Z M 36 78 V 124 M 5 44 H 67 s
    j.square.fill.on.square.fill @j.square.on.square.fill 0 0 103 102
    jacket @tshirt 0 0 129 107 M 64.5 14 V 102 t
    key O 32 32 28 s O 32 21 6 f M 25 58 V 108 L 33 117 L 46 104 L 39 95 L 46 88 L 39 80 V 58 s
    key.horizontal O 32 32 28 s O 21 32 6 f M 59 25 H 108 L 117 33 L 106 44 L 97 38 L 89 46 L 80 39 H 59 s
    key.radiowaves.forward @key 0 0 64 123 A 50 50 24 -45 45 s A 50 50 42 -45 45 s A 50 50 58 -40 40 s
    keyboard R 4 4 115 69 13 s M 20 22 H 24 M 36 22 H 40 M 52 22 H 56 M 68 22 H 72 M 84 22 H 88 M 100 22 H 103 M 20 38 H 24 M 36 38 H 40 M 52 38 H 56 M 68 38 H 72 M 84 38 H 88 M 100 38 H 103 M 20 55 H 24 M 38 55 H 85 M 100 55 H 103 s
    keyboard.chevron.compact.down @keyboard 0 0 123 77 M 42 90 L 61.5 99 L 81 90 s
    keyboard.chevron.compact.left @keyboard 34 0 123 77 M 16 20 L 6 38.5 L 16 57 s
    keyboard.onehanded.left =keyboard.onehanded.right |
    keyboard.onehanded.right @keyboard 0 0 123 77
    kipsign T₭ 0 0 70 f
    kipsign.arrow.circlepath @kipsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    kph TKPH 0 0 70 f
    l.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TL 56.5 40 34 f
    l.joystick O 50 50 46 s O 50 50 30 t TL 50 50 26 f
    l.joystick.down @l.joystick.press.down 0 0 101 111
    l.joystick.down.fill @l.joystick.press.down.fill 0 0 100 111
    l.joystick.press.down M 50.5 0 V 1 s O 50.5 61 46 s O 50.5 61 30 t TL 50.5 61 26 f M 40 5 H 61 L 50.5 20 Z h g 2
    l.joystick.tilt.down O 61 56 40 s O 61 65 27 t TL 61 65 24 f M 61 118 L 52 105 70 105 Z g 3
    l.joystick.tilt.left O 66 61 40 s O 57 61 27 t TL 57 61 24 f M 4 61 L 17 52 17 70 Z g 3
    l.joystick.tilt.right O 56 61 40 s O 65 61 27 t TL 65 61 24 f M 118 61 L 105 70 105 52 Z g 3
    l.joystick.tilt.up O 61 66 40 s O 61 57 27 t TL 61 57 24 f M 61 4 L 70 17 52 17 Z g 3
    l.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TL 57.5 43 36 f
    l.rectangle.roundedbottom.fill @l.button.roundedbottom.horizontal.fill 0 0 113 85
    l1.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TL1 56.5 40 34 f
    l1.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TL1 57.5 43 36 f
    l1.rectangle.roundedbottom.fill @l1.button.roundedbottom.horizontal.fill 0 0 113 85
    l2.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TL2 56.5 45 34 f
    l2.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TL2 57.5 47 36 f
    l2.rectangle.roundedtop.fill @l2.button.roundedtop.horizontal.fill 0 0 113 85
    ladybug O 55 72 39 s M 55 33 V 111 s M 32 40 C 32 20 42 12 55 12 C 68 12 78 20 78 40 s M 38 16 L 28 4 M 72 16 L 82 4 M 16 72 H 4 M 94 72 H 107 M 22 50 L 8 42 M 88 50 L 102 42 M 22 94 L 8 104 M 88 94 L 102 104 s O 38 62 6 f O 72 62 6 f O 38 86 6 f O 72 86 6 f
    ladybug.fill M 52 32 V 113 C 30 111 14 94 14 72 C 14 50 30 34 52 32 Z g 3 M 58 32 V 113 C 80 111 96 94 96 72 C 96 50 80 34 58 32 Z g 3 M 30 32 C 32 16 42 10 55 10 C 68 10 78 16 80 32 C 72 26 64 25 55 25 C 46 25 38 26 30 32 Z g 3 M 38 16 L 28 4 M 72 16 L 82 4 M 16 72 H 4 M 94 72 H 107 M 22 50 L 8 42 M 88 50 L 102 42 M 22 94 L 8 104 M 88 94 L 102 104 s O 36 62 6 x O 74 62 6 x O 36 86 6 x O 74 86 6 x
    lamp.ceiling M 47 4 V 34 M 20 34 H 74 L 90 82 H 4 Z M 34 84 C 34 100 60 100 60 84 s
    lamp.desk M 30 96 L 18 50 L 56 16 M 44 6 L 84 34 C 72 50 54 46 46 40 C 38 32 36 18 44 6 Z M 8 100 H 56 s
    lamp.floor M 20 4 H 50 L 64 36 H 6 Z M 35 36 V 112 M 16 114 H 54 s
    lamp.table M 18 4 H 57 L 71 46 H 4 Z M 37.5 46 V 66 C 18 74 18 98 26 112 H 49 C 57 98 57 74 37.5 66 s
    lane M 4 4 V 70 M 86 4 V 70 M 45 4 V 16 M 45 31 V 43 M 45 58 V 70 s $ 20 12 50 50
    lanyardcard M 38 4 V 14 M 20 20 H 56 Q 72 20 72 34 V 88 Q 72 101 58 101 H 18 Q 4 101 4 88 V 34 Q 4 20 20 20 Z M 26 20 C 26 2 50 2 50 20 s E 38 46 9 10 f M 20 78 C 20 66 28 62 38 62 C 48 62 56 66 56 78 Z g 2
    lanyardcard.fill R 0 16 76 89 18 f M 26 20 C 26 0 50 0 50 20 s M 30 24 H 46 j E 38 46 10 11 i M 20 80 C 20 66 28 62 38 62 C 48 62 56 66 56 80 Z i
    laptopcomputer M 20 60 V 16 Q 20 4 32 4 H 109 Q 121 4 121 16 V 60 M 4 64 H 137 V 67 Q 137 76 127 76 H 14 Q 4 76 4 67 Z s $ 34 14 73 42
    laptopcomputer.and.ipad @macbook.and.ipad 0 0 147 82
    laptopcomputer.and.iphone @macbook.and.iphone 0 0 136 82
    largecircle.fill.circle @inset.filled.circle 0 0 100 100
    larisign T₾ 0 0 70 f
    larisign.arrow.circlepath @larisign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    lasso E 55 40 50 36 s M 24 68 C 10 74 14 92 28 90 C 44 86 36 66 22 68 M 26 90 C 24 100 16 106 6 106 s
    lasso.and.sparkles @lasso.badge.sparkles 0 0 111 118
    lasso.badge.sparkles @lasso 0 0 106 110 O 86 92 24 x @sparkles 62 66 49 52
    lasso.sparkles @lasso.badge.sparkles 0 0 111 118
    latch.2.case R 4 18 105 72 13 s M 36 18 V 14 Q 36 4 46 4 H 67 Q 77 4 77 14 V 18 M 4 46 H 109 M 28 40 V 56 M 85 40 V 56 s
    lb.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TLB 56.5 40 34 f
    lb.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TLB 57.5 43 36 f
    lb.rectangle.roundedbottom.fill @lb.button.roundedbottom.horizontal.fill 0 0 113 85
    leaf M 6 84 C -2 40 20 8 98 6 C 104 50 84 84 42 80 C 30 79 22 74 18 68 s M 4 88 C 16 62 36 46 66 36 s
    leaf.arrow.circlepath @leaf.arrow.trianglehead.clockwise 0 0 100 109
    leaf.arrow.triangle.circlepath @leaf.arrow.trianglehead.clockwise 0 0 100 109
    leaf.circle @circle 0 0 100 100 @leaf 24 28 52 46
    left =chevron.left
    lessthan M 63 4 L 4 33 L 63 62 s
    lessthanorequalto M 56 4 L 4 30 L 56 56 M 4 77 H 56 s
    level R 4 4 111 45 10 s R 38 16 43 21 10 s M 54 16 V 37 M 65 16 V 37 t
    lifepreserver O 50 50 46 s O 50 50 20 s M 18 18 L 36 36 M 82 18 L 64 36 M 18 82 L 36 64 M 82 82 L 64 64 s
    light.beacon.max M 30 82 V 46 C 30 16 86 16 86 46 V 82 M 16 92 H 100 M 58 82 V 54 M 58 4 V 8 M 20 18 L 24 22 M 96 18 L 92 22 M 4 50 H 10 M 106 50 H 112 s
    light.beacon.min M 23 74 V 38 C 23 8 79 8 79 38 V 74 M 9 86 H 93 M 51 74 V 46 M 4 42 H 6 M 96 42 H 98 s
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
    line.horizontal.2.decrease.circle @line.2.horizontal.decrease.circle 0 0 100 100
    line.horizontal.2.decrease.circle.fill @line.2.horizontal.decrease.circle.fill 0 0 100 100
    line.horizontal.3 @line.3.horizontal 0 0 99 50
    line.horizontal.3.circle @line.3.horizontal.circle 0 0 100 100
    line.horizontal.3.circle.fill @line.3.horizontal.circle.fill 0 0 100 100
    line.horizontal.3.decrease @line.3.horizontal.decrease 0 0 99 58
    line.horizontal.3.decrease.circle @line.3.horizontal.decrease.circle 0 0 100 100
    line.horizontal.3.decrease.circle.fill @line.3.horizontal.decrease.circle.fill 0 0 100 100
    link M 47 62 C 36 51 36 41 45 32 L 63 14 C 73 4 84 5 92 13 C 100 21 101 32 91 42 L 80 53 M 56 43 C 67 54 67 64 58 73 L 40 91 C 30 101 19 100 11 92 C 3 84 2 73 12 63 L 23 52 s
    lirasign T₤ 0 0 70 f
    lirasign.arrow.circlepath @lirasign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    list.and.film M 4 8 H 52 M 4 30 H 42 M 4 52 H 42 M 4 74 H 42 s @film 50 24 68 58
    list.bullet O 7 9 6.5 f O 7 36 6.5 f O 7 63 6.5 f M 29 9 H 96 M 29 36 H 96 M 29 63 H 96 s
    list.bullet.below.rectangle R 4 4 85 34 8 s O 8 56 4.5 f O 8 82 4.5 f M 26 56 H 89 M 26 82 H 89 s
    list.bullet.clipboard =list.clipboard
    list.bullet.indent O 7 9 6.5 f O 31 36 6.5 f O 31 63 6.5 f M 29 9 H 119 M 53 36 H 119 M 53 63 H 119 s
    list.bullet.rectangle R 4 4 107 82 14 s O 24 26 4 f O 24 45 4 f O 24 64 4 f M 40 26 H 92 M 40 45 H 92 M 40 64 H 92 t
    list.bullet.rectangle.portrait R 4 4 74 97 14 s O 20 28 4 f O 20 52 4 f O 20 76 4 f M 34 28 H 62 M 34 52 H 62 M 34 76 H 62 t
    list.clipboard @clipboard 0 0 82 118 O 20 50 3.6 f O 20 68 3.6 f O 20 86 3.6 f M 33 50 H 62 M 33 68 H 62 M 33 86 H 62 t
    list.dash M 4 5 H 12 M 4 35 H 12 M 4 65 H 12 M 29 5 H 95 M 29 35 H 95 M 29 65 H 95 s
    list.dash.header.rectangle R 4 4 107 82 14 s M 4 26 H 111 s M 20 42 H 26 M 40 42 H 94 M 20 56 H 26 M 40 56 H 94 M 20 70 H 26 M 40 70 H 94 t
    list.number T1 8 11 22 f T2 8 41.5 22 f T3 8 72 22 f M 30 11 H 95 M 30 41.5 H 95 M 30 72 H 95 s
    list.triangle M 2 2 L 14 9 L 2 16 Z f M 2 29 L 14 36 L 2 43 Z f M 2 56 L 14 63 L 2 70 Z f M 29 9 H 96 M 29 36 H 96 M 29 63 H 96 s
    livephoto O 54 54 9 f O 54 54 27 s @circle.dashed 4 4 100 100
    livephoto.badge.a @livephoto.badge.automatic 0 0 122 108
    livephoto.slash @livephoto 0 0 108 108 M 14 14 L 94 94 z 3 M 14 14 L 94 94 s
    lizard M 60 4 C 76 4 84 16 80 30 L 78 44 C 92 60 92 84 76 96 C 64 104 46 102 42 92 C 40 84 48 78 56 84 C 68 84 70 66 60 58 C 48 50 44 40 44 28 C 42 14 48 4 60 4 Z M 46 36 L 22 30 L 12 42 M 78 40 L 104 34 L 116 20 M 84 74 L 110 80 L 120 98 M 62 62 L 36 62 L 22 76 s
    location M 89 5 L 5 43 Q 3 46 7 47 L 46 48 L 47 87 Q 48 91 51 89 Z s
    location.north M 42 4 L 80 92 Q 81 96 76 95 L 42 78 L 8 95 Q 3 96 4 92 Z s
    lock R 4.5 46 58 47 10 s M 13 46 V 27 C 13 12 22 4.5 33.5 4.5 C 45 4.5 54 12 54 27 V 46 s
    lock.doc @lock.document 0 0 82 105
    lock.doc.fill @lock.document.fill 0 0 82 105
    lock.fill R 4.5 46 58 47 10 g 8 M 13 46 V 27 C 13 12 22 4.5 33.5 4.5 C 45 4.5 54 12 54 27 V 46 s
    lock.open R 4.5 46 58 47 10 s M 54 46 V 27 C 54 12 63 4.5 75.5 4.5 C 88 4.5 97 12 97 27 V 42 s
    lock.open.fill R 4.5 46 58 47 10 g 8 M 54 46 V 27 C 54 12 63 4.5 75.5 4.5 C 88 4.5 97 12 97 27 V 42 s
    lock.open.rotation A 55 50 45 -165 -5 s A 55 50 45 15 175 s R 38 46 33 27 6 f M 45 46 V 32 C 45 20 62 20 62 30 s M 109 30 L 100 54 L 84 36 Z g 3 M 1 70 L 10 46 L 26 64 Z g 3
    lock.rotation A 55 50 45 -165 -5 s A 55 50 45 15 175 s R 38 46 33 27 6 f M 45 46 V 38 C 45 24 64 24 64 38 V 46 s M 109 30 L 100 54 L 84 36 Z g 3 M 1 70 L 10 46 L 26 64 Z g 3
    lock.rotation.open @lock.open.rotation 0 0 109 100
    logo.playstation @playstation.logo 0 0 129 100
    logo.xbox @xbox.logo 0 0 101 101
    lt.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TLT 56.5 45 34 f
    lt.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TLT 57.5 47 36 f
    lt.rectangle.roundedtop.fill @lt.button.roundedtop.horizontal.fill 0 0 113 85
    lungs M 64.5 4 V 44 M 64.5 44 L 50 52 M 64.5 44 L 79 52 M 50 18 C 30 10 4 46 4 74 C 4 92 18 90 30 84 C 44 78 50 78 50 62 Z M 79 18 C 99 10 125 46 125 74 C 125 92 111 90 99 84 C 85 78 79 78 79 62 Z s
    macbook M 20 59 V 16 Q 20 4 32 4 H 109 Q 121 4 121 16 V 59 M 4 63 H 137 V 65 Q 137 75 127 75 H 14 Q 4 75 4 65 Z s
    macbook.and.ipad M 16 62 V 16 Q 16 4 28 4 H 92 Q 102 4 103 12 M 4 66 H 78 V 69 Q 78 78 68 78 H 14 Q 4 78 4 69 Z s R 92 20 51 58 9 s M 108 72 H 127 t
    macbook.and.iphone M 16 62 V 16 Q 16 4 28 4 H 96 Q 106 4 107 14 M 4 66 H 84 V 69 Q 84 78 74 78 H 14 Q 4 78 4 69 Z s R 98 26 34 52 9 s M 110 30 H 120 t
    macbook.and.visionpro @macbook.and.vision.pro 0 0 151 81
    macmini R 4 4 119 44 11 s O 106 34 3.6 f M 20 34 H 44 t
    macmini.gen2 R 4 4 124 33 8 s O 114 27 3 f
    macmini.gen3 R 4 4 119 44 10 s O 109 34 3 f M 20 34 H 32 t
    macstudio R 4 4 112 57 11 s M 16 42 H 46 t O 104 44 3.6 f
    macwindow R 4 4 107 82 14 s M 4 25 H 111 s O 16 15 3.6 f O 27 15 3.6 f O 38 15 3.6 f $ 28 34 60 42
    macwindow.and.cursorarrow @macwindow.and.pointer.arrow 0 0 122 103
    macwindow.and.cursorarrow.rtl @macwindow.and.pointer.arrow.rtl 0 0 122 103
    magazine M 4 14 Q 4 4 14 4 H 60 Q 70 4 70 14 V 100 Q 70 110 60 110 H 14 Q 4 110 4 100 Z s M 70 12 L 81 18 V 98 L 70 104 M 18 24 H 56 M 18 88 H 42 s
    magicmouse R 4 4 52 102 26 s M 30 20 V 44 t
    magnifyingglass O 39 39 34.5 s M 64 65 L 91 92 s
    magnifyingglass.circle O 50 50 46 s O 45 45 17 s M 58 58 L 71 71 s
    magsafe.batterypack R 4 4 61 92 12 s O 34.5 44 18 s O 34.5 84 2.5 f
    mail R 4 4 107 82 14 s M 10 12 L 49 48 Q 57.5 55 66 48 L 105 12 M 10 80 L 40 44 M 105 80 L 75 44 s
    mail.and.text.magnifyingglass @mail 0 0 110 90 xO 1 1 1 f
    mail.fill R 4 4 107 82 14 g 8 M 6 11 L 48 50 Q 57.5 58 67 50 L 109 11 M 6 82 L 40 46 M 109 82 L 75 46 k 1
    mail.stack @mail 0 28 102 80 M 12 20 H 90 M 22 5 H 80 s
    malaysianringgitsign TRM 0 0 70 f
    manatsign T₼ 0 0 70 f
    manatsign.arrow.circlepath @manatsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    map M 6 24 L 32 8 Q 35 6 38 8 L 64 22 Q 67 24 70 22 L 91 9 Q 98 5 98 13 V 66 Q 98 71 94 73 L 70 88 Q 67 90 64 88 L 38 74 Q 35 72 32 74 L 11 87 Q 4 91 4 83 V 29 Q 4 26 6 24 Z s M 35 7 V 73 M 67 23 V 89 s
    mappin O 18 20 16 g 2 M 18 36 V 100 s
    mappin.and.ellipse O 47 16 14 g 3 M 47 30 V 82 s M 30 64 C 12 68 4 74 4 82 C 4 94 24 104 47 104 C 70 104 90 94 90 82 C 90 74 82 68 64 64 s
    mappin.and.ellipse.circle @circle 0 0 100 100 @mappin.and.ellipse 30 22 40 50
    medal M 8 4 L 34 42 M 85 4 L 59 42 M 34 4 L 46.5 24 L 59 4 s O 46.5 74 33 s O 46.5 74 16 t
    medal.fill M 20 0 H 40 L 58 34 L 50 40 L 40 40 Z f M 73 0 H 53 L 46.5 12 L 60 38 L 72 38 L 92 4 Q 93 0 88 0 Z f O 46.5 74 36 f O 46.5 74 20 j
    medal.star M 18 4 L 28 42 M 52 4 L 42 42 s O 35 74 33 s @star.fill 20 58 30 29
    medical.thermometer M 72 12 C 84 0 106 20 94 34 L 46 82 L 22 84 L 24 60 Z M 24 84 L 4 103 M 50 46 L 60 56 M 62 34 L 72 44 s
    megaphone M 10 36 L 92 5 V 88 L 10 66 Z s M 24 72 L 28 90 C 30 102 52 100 50 84 L 48 78 M 93 34 C 108 38 108 56 93 60 s
    megaphone.fill M 34 27 L 92 4 V 90 L 34 72 Z g 4 M 6 38 L 26 30 V 70 L 6 64 Z g 4 M 26 74 L 30 90 C 32 102 54 100 52 84 L 50 80 M 97 34 C 110 38 110 56 97 60 s
    memories A 60 50 45 -165 150 s M 0 34 L 24 38 L 9 57 Z g 3 M 50 28 L 84 50 L 50 72 Z g 4
    memorychip R 4 16 97 52 9 s M 20 4 V 15 M 36 4 V 15 M 52 4 V 15 M 69 4 V 15 M 85 4 V 15 M 20 69 V 80 M 36 69 V 80 M 52 69 V 80 M 69 69 V 80 M 85 69 V 80 s R 20 30 65 24 4 s
    menubar.rectangle R 4 4 107 82 14 s M 4 22 H 111 s
    menucard M 12 4 H 69 Q 77 4 77 12 V 98 Q 77 106 69 106 H 12 Q 4 106 4 98 V 12 Q 4 4 12 4 Z s M 22 28 H 58 M 22 46 H 58 M 22 64 H 58 M 22 82 H 42 t
    message M 4 44 C 4 19 25 4 57 4 C 89 4 110 19 110 44 C 110 69 89 84 57 84 C 52 84 47 83.6 42 82.7 C 36 87 29 91 22 91 C 17 91 17 87 19 84 C 21 81 22 78 22 74 C 11 67 4 57 4 44 Z s $ 26 22 62 44
    message.and.waveform @message.badge.waveform 0 0 129 106
    message.and.waveform.fill @message.badge.waveform.fill 0 0 129 106
    metronome M 30 4 H 62 L 88 78 Q 90 89 78 89 H 24 Q 12 89 14 78 L 30 4 Z M 16 66 H 84 M 50 66 L 98 20 s
    mic =microphone
    mic.and.signal.meter @microphone.and.signal.meter 0 0 103 104
    mic.and.signal.meter.fill @microphone.and.signal.meter.fill 0 0 103 104
    mic.badge.plus @microphone.badge.plus 0 0 96 104
    mic.badge.xmark @microphone.badge.xmark 0 0 96 104
    mic.circle @microphone.circle 0 0 100 100
    mic.circle.fill @microphone.circle.fill 0 0 100 100
    mic.fill @microphone.fill 0 0 70 104
    mic.fill.badge.plus @microphone.badge.plus.fill 0 0 96 104
    mic.fill.badge.xmark @microphone.badge.xmark.fill 0 0 96 104
    mic.slash @microphone.slash 0 0 83 104
    mic.slash.circle @microphone.slash.circle 0 0 100 100
    mic.slash.circle.fill @microphone.slash.circle.fill 0 0 100 100
    mic.slash.fill @microphone.slash.fill 0 0 83 104
    mic.square @microphone.square 0 0 90 90
    mic.square.fill @microphone.square.fill 0 0 90 90
    microbe O 55 55 33 s M 89 55 104 55 M 79 79 89.6 89.6 M 55 89 55 104 M 31 79 20.4 89.6 M 21 55 6 55 M 31 31 20.4 20.4 M 55 21 55 6 M 79 31 89.6 20.4 s O 46 46 6 f O 66 54 5 f O 52 68 6 f
    microphone R 20 4 30 64 15 s M 4 44 V 52 C 4 72 16 84 35 84 C 54 84 66 72 66 52 V 44 M 35 84 V 101 M 18 101 H 52 s
    microphone.and.signal.meter @microphone 0 0 66 104 M 82 20 H 99 M 82 42 H 99 M 82 64 H 92 M 82 86 H 92 s
    microphone.fill R 20 4 30 64 15 g 8 M 4 44 V 52 C 4 72 16 84 35 84 C 54 84 66 72 66 52 V 44 M 35 84 V 101 M 18 101 H 52 s
    microwave R 4 4 112 68 12 s R 18 18 62 40 6 s O 98 24 3.6 f O 98 38 3.6 f O 98 52 3.6 f
    millsign T₥ 0 0 70 f
    millsign.arrow.circlepath @millsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    minus M 4 5 L 77 5 s
    minus.forwardslash.plus M 4 24 H 44 M 78 8 L 14 84 M 68 50 V 88 M 48 69 H 88 s
    minus.magnifyingglass @magnifyingglass 0 0 95 96 M 24 39 H 54 s
    minus.plus.batteryblock =batteryblock
    minus.slash.plus @minus.forwardslash.plus 0 0 92 92
    moon M 36 6 C 30 40 55 66 92 60 C 86 82 68 95 48 95 C 22 95 4 76 4 51 C 4 30 16 13 36 6 Z s
    moon.dust @moon 8 0 90 88 O 20 92 4.5 f O 44 92 4.5 f O 68 92 4.5 f O 32 104 4.5 f O 56 104 4.5 f O 80 104 4.5 f
    moon.haze @moon 10 0 92 92 M 4 90 H 109 M 20 103 H 93 s
    moon.stars M 30 22 C 26 54 46 78 82 74 C 76 90 62 98 46 98 C 22 98 4 82 4 58 C 4 42 14 28 30 22 Z s M 62 6 C 63.6 17.2 66.8 20.4 78 22 C 66.8 23.6 63.6 26.8 62 38 C 60.4 26.8 57.2 23.6 46 22 C 57.2 20.4 60.4 17.2 62 6 Z g 2 M 86 37 C 87.1 44.7 89.3 46.9 97 48 C 89.3 49.1 87.1 51.3 86 59 C 84.9 51.3 82.7 49.1 75 48 C 82.7 46.9 84.9 44.7 86 37 Z g 2
    moon.zzz M 30 32 C 26 64 46 88 82 84 C 76 100 62 108 46 108 C 22 108 4 92 4 68 C 4 52 14 38 30 32 Z s M 52 34 H 66 L 52 52 H 66 M 74 4 H 90 L 74 24 H 90 t
    moonrise @sunrise 0 0 125 102
    moonset @sunset 0 0 125 102
    mosaic R 4 4 36 50 6 s R 50 4 36 26 6 s R 4 64 36 22 6 s R 50 40 36 46 6 s
    mount M 47 4 L 90 48 H 4 Z M 47 48 V 86 M 14 110 C 20 92 74 92 80 110 Z s
    mountain.2 M 4 74 L 50 14 Q 56 6 62 14 L 88 50 L 106 28 Q 112 20 118 28 L 166 74 Q 170 82 162 82 H 12 Q 0 82 4 74 Z s M 36 34 L 46 44 L 56 34 L 66 44 L 76 34 t
    mouth M 4 30 C 24 4 48 2 58 12 C 68 2 92 4 112 30 C 92 62 24 62 4 30 Z s M 4 30 C 30 26 86 26 112 30 s
    move.3d M 46 56 V 8 M 46 56 L 8 84 M 46 56 L 90 78 M 34 18 L 46 5 L 58 18 M 8 68 L 5 86 L 24 86 M 74 82 L 92 80 L 86 62 s
    movieclapper M 8 44 H 106 V 92 Q 106 106 92 106 H 22 Q 8 106 8 92 Z M 8 42 L 4 26 L 98 4 L 102 20 Z M 30 20 L 42 34 M 58 14 L 70 28 s
    mph TMPH 0 0 70 f
    mug M 4 4 H 66 V 84 Q 66 99 52 99 H 18 Q 4 99 4 84 Z s M 66 24 H 78 Q 90 24 90 36 V 58 Q 90 70 78 70 H 66 s M 22 24 V 78 M 48 24 V 78 t
    multiply M 4 4 L 62 63 M 62 4 L 4 63 s
    music.house @music.note.house 0 0 117 103
    music.house.fill @music.note.house.fill 0 0 117 103
    music.mic @music.microphone 0 0 97 99
    music.mic.circle @music.microphone.circle 0 0 100 100
    music.mic.circle.fill @music.microphone.circle.fill 0 0 100 100
    music.microphone O 74 28 24 s M 52 18 L 58 44 L 84 50 t M 50 30 L 8 86 Q 2 96 10 97 Q 13 98 17 94 L 72 52 s
    music.note O 15 82 11 g 3 M 28 82 V 12 Q 28 6 33 6 C 40 8 46 14 56 20 V 38 C 46 32 38 28 28 26 s
    music.note.house @house.bare 0 0 117 103 @music.note 42 32 32 54
    music.note.house.fill M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 58.5 20 L 98 54 V 86 Q 98 98.5 86 98.5 H 31 Q 19 98.5 19 86 V 54 Z g 8 i@music.note 42 36 32 52
    music.note.list M 4 8 H 50 M 4 29 H 50 M 4 50 H 38 s O 48 84 8.5 g 3 M 58 84 V 16 L 92 6 V 74 s O 82 74 8.5 g 3 M 58 30 L 92 20 s
    music.pages R 4 20 66 86 12 s M 22 10 H 72 Q 84 10 84 22 V 90 s @music.note 24 38 28 48
    mustache M 69 16 C 60 0 36 2 30 22 C 26 34 14 34 4 30 C 12 48 54 56 69 30 C 84 56 126 48 134 30 C 124 34 112 34 108 22 C 102 2 78 0 69 16 Z s
    nairasign T₦ 0 0 70 f
    nairasign.arrow.circlepath @nairasign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    network O 50 50 46 s E 50 50 20 46 s M 50 4 V 96 M 4 50 H 96 M 12 26 C 34 36 66 36 88 26 M 12 74 C 34 64 66 64 88 74 s
    newspaper M 84 20 H 92 Q 106 20 107 34 V 86 C 107 104 82 106 82 86 V 18 Q 82 4 68 4 H 18 Q 4 4 4 18 V 86 Q 4 101 18 101 H 96 s R 18 20 50 24 4 s M 18 60 H 68 M 18 74 H 68 M 18 87 H 50 t
    newspaper.fill M 86 22 H 92 Q 107 22 107 36 V 88 C 107 104 86 104 86 88 Z g 8 M 77 86 V 18 Q 77 4 63 4 H 18 Q 4 4 4 18 V 86 Q 4 101 18 101 H 84 Q 77 96 77 86 Z g 8 R 16 20 48 22 3 i M 18 60 H 62 M 18 74 H 62 M 18 87 H 46 j
    norwegiankronesign Tkr 0 0 70 f
    norwegiankronesign.arrow.circlepath @norwegiankronesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    nose M 49 4 C 47 30 10 48 5 70 C 2 86 16 93 28 84 M 49 4 C 51 30 88 48 93 70 C 96 86 82 93 70 84 C 62 94 36 94 28 84 s
    nosign O 50 50 46 s M 18 18 L 82 82 s
    note R 4 4 89 82 14 s M 54 86 V 62 Q 54 52 64 52 H 93 s
    note.text R 4 4 89 82 14 s M 20 26 H 77 M 20 43 H 77 M 20 60 H 54 t
    note.text.badge.plus @text.pad.header.badge.plus 0 0 118 99
    notequal M 4 20 H 64 M 4 52 H 64 M 50 4 L 18 68 s
    number M 32 4 L 20 92 M 68 4 L 56 92 M 10 30 H 84 M 4 64 H 78 s
    numbers T123 0 0 70 f
    oar.2.crossed M 6 82 L 72 22 M 92 82 L 26 22 s M 66 26 L 80 4 C 94 2 98 14 90 24 L 72 32 Z M 32 26 L 18 4 C 4 2 0 14 8 24 L 26 32 Z s
    octagon M 60.1 3.8 Q 69.1 3.8 75.5 10.2 L 89.8 24.5 Q 96.2 30.9 96.2 39.9 L 96.2 60.1 Q 96.2 69.1 89.8 75.5 L 75.5 89.8 Q 69.1 96.2 60.1 96.2 L 39.9 96.2 Q 30.9 96.2 24.5 89.8 L 10.2 75.5 Q 3.8 69.1 3.8 60.1 L 3.8 39.9 Q 3.8 30.9 10.2 24.5 L 24.5 10.2 Q 30.9 3.8 39.9 3.8 Z s
    opticaldisc O 50 50 46 s O 50 50 15 s O 50 50 4 f M 24 44 C 26 34 34 26 44 24 M 76 56 C 74 66 66 74 56 76 t
    opticaldiscdrive R 4 4 107 75 14 s M 20 40 H 95 s O 93 58 4.5 f
    opticid M 4 42 C 22 16 40 4 59.5 4 C 79 4 97 16 115 42 C 97 68 79 80 59.5 80 C 40 80 22 68 4 42 Z s O 59.5 42 20 s A 59.5 42 9 0 250 t
    option M 4 5 H 30 L 66 84 H 96 M 64 5 H 96 s
    oval E 63 47 59 43 s
    oval.inset.filled @inset.filled.oval 0 0 126 95
    oval.portrait E 47 63 43 59 s
    oval.portrait.inset.filled @inset.filled.oval.portrait 0 0 90 117
    oven R 4 4 94 76 12 s M 5 24 H 97 s R 20 36 62 32 6 s O 20 14 3.6 f O 32 14 3.6 f O 44 14 3.6 f
    pad.header R 4 4 89 82 14 s M 4 18 H 93 w 2
    paintbrush M 98 4 C 80 10 50 46 42 62 L 52 72 C 68 64 96 26 98 4 Z s M 36 66 C 26 64 18 72 18 82 C 18 92 12 98 4 100 C 18 110 46 110 48 88 C 48 82 46 76 44 74 Z s
    paintbrush.pointed =paintbrush
    paintpalette M 59 4 C 90 4 114 22 114 48 C 114 64 102 72 88 72 H 76 C 66 72 62 78 66 85 C 69 91 66 94 59 94 C 28 94 4 76 4 49 C 4 22 28 4 59 4 Z s O 34 36 7.5 f O 56 24 7.5 f O 80 30 7.5 f O 30 60 7.5 f
    pano M 4 14 Q 4 4 14 6 C 46 14 78 14 110 6 Q 120 4 120 14 V 70 Q 120 80 110 78 C 78 70 46 70 14 78 Q 4 80 4 70 Z s
    paperclip M 74 38 L 42 72 C 35 80 26 80 21 75 C 15 69 16 61 23 54 L 60 15 C 69 5 80 5 86 12 C 93 20 92 31 83 41 L 36 90 C 26 101 14 103 8 95 C 1 87 3 74 11 65 L 48 26 s
    paperplane M 97 5 L 5 42 Q 3 45 7 47 L 38 58 L 50 94 Q 53 98 56 94 Z s M 40 58 L 95 7 s
    paragraph @paragraphsign 0 0 75 91
    paragraphsign M 46 87 V 4 M 66 87 V 4 M 71 4 H 28 C 14 4 4 14 4 27 C 4 40 14 50 28 50 H 46 s
    parkingsign M 4 78 V 4 H 32 C 58 4 58 48 32 48 H 4 s
    party.popper M 30 42 L 5 112 L 76 86 C 70 64 52 46 30 42 Z M 20 72 L 48 97 M 14 92 L 28 105 s M 52 32 C 60 24 56 12 48 6 M 80 68 C 90 62 104 66 110 76 M 66 48 L 92 22 s O 74 10 5 f O 110 12 5 f O 112 44 5 f O 92 42 4 f
    party.popper.fill M 30 42 L 5 112 L 76 86 C 70 64 52 46 30 42 Z g 8 M 52 32 C 60 24 56 12 48 6 M 80 68 C 90 62 104 66 110 76 M 66 48 L 92 22 s O 74 10 5 f O 110 12 5 f O 112 44 5 f O 92 42 4 f
    pause R 4 4 11 75 4 s R 26 4 11 75 4 s
    pause.fill R 0 0 21 81 5 f R 39 0 21 81 5 f
    pawprint E 20 42 12 16 s E 42 20 13 16 s E 68 20 13 16 s E 90 42 12 16 s M 55 50 C 66 50 72 60 80 70 C 90 82 84 100 70 100 C 64 100 60 97 55 97 C 50 97 46 100 40 100 C 26 100 20 82 30 70 C 38 60 44 50 55 50 Z s
    pc R 4 4 40 89 9 s M 16 22 H 32 M 16 34 H 32 t O 24 76 4 f M 58 22 H 84 Q 91 22 91 29 V 62 Q 91 69 84 69 H 58 M 62 86 H 86 s
    pencil M 5 74 L 10 55 L 58 7 Q 62 3 66 7 L 72 13 Q 76 17 72 21 L 24 69 Z t M 49 16 L 63 30 t
    pencil.and.ellipsis.rectangle @rectangle.and.pencil.and.ellipsis 0 0 143 92
    pencil.and.list.clipboard @list.clipboard 0 0 82 118 @pencil 46 12 50 52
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
    person.2.crop.square.stack @square.stack 0 0 86 113 E 34 62 8 9 f M 20 88 C 20 78 26 74 34 74 C 42 74 48 78 48 88 Z g 2 E 58 64 6.5 7.5 f M 54 88 H 68 C 68 78 64 75 58 75 t
    person.2.fill #1 E 42 27 20 22 f M 4 78 C 4 64 20 55 42 55 C 64 55 80 64 80 78 Q 80 88 70 88 H 14 Q 4 88 4 78 Z g 8 #2 E 99 31 18 20 f M 82 57 C 87 55 93 54 99 54 C 120 54 133 64 133 77 Q 133 88 123 88 H 93 C 97 76 93 66 82 57 Z g 8
    person.2.gobackward @person.2.arrow.trianglehead.counterclockwise 0 0 100 109
    person.2.square.stack @person.2.crop.square.stack 0 0 86 113
    person.2.square.stack.fill @person.2.crop.square.stack.fill 0 0 86 113
    person.2.wave.2 @person.2 34 10 96 74 A 34 34 30 140 220 s A 129 34 30 -40 40 s
    person.3 E 93.5 26 15 17 s M 58 78 C 58 65 72 56 93.5 56 C 115 56 129 65 129 78 Q 129 88 119 88 H 68 Q 58 88 58 78 Z s E 38 32 12 14 s M 45 88 H 13 Q 4 88 4 79 C 4 67 18 58 38 58 C 44 58 49 59 54 60 s E 149 32 12 14 s M 142 88 H 174 Q 183 88 183 79 C 183 67 169 58 149 58 C 143 58 138 59 133 60 s
    person.3.fill #1 E 93.5 23 19 21 f M 58 78 C 58 63 72 54 93.5 54 C 115 54 129 63 129 78 Q 129 88 119 88 H 68 Q 58 88 58 78 Z g 8 #2 E 38 30 16 18 f M 48 88 H 13 Q 4 88 4 79 C 4 66 18 56 38 56 C 44 56 50 57 55 58 C 46 66 44 78 48 88 Z g 8 E 149 30 16 18 f M 139 88 H 174 Q 183 88 183 79 C 183 66 169 56 149 56 C 143 56 137 57 132 58 C 141 66 143 78 139 88 Z g 8
    person.3.sequence @person.3 0 0 195 90
    person.and.arrow.left.and.arrow.right @person.and.arrow.left.and.arrow.right.outward 0 0 128 90
    person.badge.minus.fill @person.fill.badge.minus 0 0 107 105
    person.badge.plus.fill @person.fill.badge.plus 0 0 107 105
    person.bust M 30 50 C 22 42 20 32 20 24 C 20 12 30 4 43 4 C 56 4 66 12 66 24 C 66 32 64 42 56 50 V 60 C 70 64 82 72 82 92 C 82 98 78 101 72 101 H 14 C 8 101 4 98 4 92 C 4 72 16 64 30 60 Z s
    person.circle O 50 50 46 s @person 27 23 46 50
    person.circle.fill #2 O 50 50 50 f #1 i@person.fill 26 22 48 52
    person.crop.circle O 50 50 46 s E 50 39 14 16 s M 20 82 C 26 70 36 65 50 65 C 64 65 74 70 80 82 s
    person.crop.circle.badge.exclam @person.crop.circle.badge.exclamationmark 0 0 118 100
    person.crop.circle.fill #2a O 50 50 50 f #1w E 50 38 16.5 18.5 i M 20.5 79 C 26 69 36 63 50 63 C 64 63 74 69 79.5 79 C 72 88 62 92.5 50 92.5 C 38 92.5 28 88 20.5 79 Z i
    person.crop.circle.fill.badge.exclam @person.crop.circle.badge.exclamationmark.fill 0 0 118 100
    person.crop.circle.fill.badge.exclamationmark @person.crop.circle.badge.exclamationmark.fill 0 0 118 100
    person.crop.circle.fill.badge.questionmark @person.crop.circle.badge.questionmark.fill 0 0 118 100
    person.crop.circle.fill.badge.questionmark.ar @person.crop.circle.badge.questionmark.fill.ar 0 0 118 100
    person.crop.rectangle R 4 4 107 83 14 s E 57.5 35 13 15 s M 28 84 C 32 68 42 60 57.5 60 C 73 60 83 68 87 84 s
    person.crop.rectangle.fill #2 R 0 0 115 91 18 f #1 E 57.5 35 15 17 i M 28 80 C 32 66 42 58 57.5 58 C 73 58 83 66 87 80 Q 87 82 85 82 H 30 Q 28 82 28 80 Z i
    person.crop.rectangle.stack @rectangle.stack 0 0 102 108 E 51 61 11 13 s M 26 101 C 30 88 38 82 51 82 C 64 82 72 88 76 101 s
    person.crop.square R 4 4 82 83 14 s E 45 36 13 15 s M 14 84 C 18 68 30 61 45 61 C 60 61 72 68 76 84 s
    person.crop.square.fill #2 R 0 0 90 91 18 f #1 E 45 36 15 17 i M 16 80 C 20 66 31 59 45 59 C 59 59 70 66 74 80 Q 74 82 72 82 H 18 Q 16 82 16 80 Z i
    person.crop.square.fill.and.at.rectangle @person.crop.square.filled.and.at.rectangle 0 0 115 90
    person.fill E 42.5 23 21 23 f M 5 77 C 5 63 20 54.5 42.5 54.5 C 65 54.5 80 63 80 77 Q 80 86 70 86 H 15 Q 5 86 5 77 Z g 9
    person.fill.and.arrow.left.and.arrow.right @person.fill.and.arrow.left.and.arrow.right.outward 0 0 128 88
    person.fill.and.arrow.left.and.arrow.right.outward @person.fill 22 0 84 88 M 22 30 H 4 M 14 20 L 4 30 L 14 40 M 106 30 H 124 M 114 20 L 124 30 L 114 40 s
    person.fill.checkmark @person.fill 0 0 82 88 M 76 34 L 88 46 L 114 12 s
    person.fill.questionmark @person.fill 0 4 82 88 @questionmark 70 0 36 54
    person.fill.xmark @person.fill 0 0 82 88 M 82 14 L 114 46 M 114 14 L 82 46 s
    person.line.dotted.person @person 0 0 64 80 @person 109 0 64 80 O 74 40 3.5 f O 86.5 40 3.5 f O 99 40 3.5 f
    person.text.rectangle R 4 4 107 83 14 s E 37 36 9 10 f M 20 66 C 20 56 27 51 37 51 C 47 51 54 56 54 66 Z g 2 M 68 31 H 95 M 68 46 H 95 M 68 61 H 84 t
    person.wave.2 @person 0 12 74 91 A 76 30 14 -50 50 s A 76 30 34 -50 50 s
    personalhotspot M 48 52 H 30 C 2 52 2 12 30 12 H 50 C 60 12 68 18 70 26 M 72 28 H 90 C 118 28 118 68 90 68 H 70 C 60 68 52 62 50 54 M 36 32 H 62 M 58 48 H 84 s
    peruviansolessign TS/ 0 0 70 f
    pesetasign T₧ 0 0 70 f
    pesetasign.arrow.circlepath @pesetasign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    pesosign T₱ 0 0 70 f
    pesosign.arrow.circlepath @pesosign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    pet.carrier R 4 24 105 66 14 s M 40 24 V 4 H 73 V 24 s M 54 40 V 74 M 70 40 V 74 M 86 40 V 74 t
    phone M 14 12 C 20 4 28 4 33 11 L 42 24 C 46 30 45 35 40 41 L 36 46 C 40 56 50 66 60 70 L 66 64 C 71 60 76 60 82 64 L 91 70 C 98 75 98 82 92 88 C 84 97 74 98 60 92 C 36 82 18 62 8 40 C 2 26 6 18 14 12 Z s
    phone.and.waveform @phone.badge.waveform 0 0 103 97
    phone.and.waveform.fill @phone.badge.waveform.fill 0 0 103 95
    phone.arrow.down.left @phone 0 8 84 87 M 90 6 L 58 38 M 57 14 V 39 H 82 s
    phone.arrow.down.left.fill @phone.fill 0 6 82 85 M 88 5 L 56 37 M 55 13 V 38 H 80 s
    phone.arrow.right @phone 0 22 82 90 M 44 18 H 86 M 72 4 L 88 18 L 72 32 s
    phone.arrow.right.fill @phone.fill 0 22 80 90 M 42 18 H 82 M 68 4 L 84 18 L 68 32 s
    phone.arrow.up.right @phone 0 8 84 87 M 56 40 L 90 6 M 66 5 H 91 V 30 s
    phone.arrow.up.right.fill @phone.fill 0 6 82 85 M 54 38 L 88 5 M 64 4 H 89 V 29 s
    phone.bubble.left @phone.bubble 0 0 108 101
    phone.bubble.left.fill @phone.bubble.fill 0 0 108 101
    phone.connection @phone 0 12 88 91 A 54 48 24 -80 0 s A 54 48 44 -80 0 s
    phone.down M 8 26 C 20 10 44 4 66 4 C 88 4 112 10 124 26 C 130 34 128 42 124 46 Q 120 50 112 48 L 98 45 Q 90 43 90 36 V 28 C 76 24 56 24 42 28 V 36 Q 42 43 34 45 L 20 48 Q 12 50 8 46 C 4 42 2 34 8 26 Z s
    phone.fill.arrow.down.left @phone.arrow.down.left.fill 0 0 93 91
    phone.fill.arrow.right @phone.arrow.right.fill 0 0 89 112
    phone.fill.arrow.up.right @phone.arrow.up.right.fill 0 0 93 91
    phone.fill.connection @phone.fill 0 0 90 90
    phone.pause @phone 0 10 88 90 M 68 4 V 34 M 86 4 V 34 w 1.5
    photo R 4.5 4.5 106 82 14 s O 35 32 9.5 f M 8 75 L 33 53 Q 38 48 43 53 L 55 64 L 77 43 Q 82 38 87 43 L 107 62 s
    photo.artframe R 4 4 107 82 4 s R 20 20 75 50 3 t M 22 66 L 42 46 L 54 58 L 72 38 L 92 58 t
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
    placeholdertext.fill TA 31 45 88 f
    platter.filled.bottom.iphone @iphone 0 0 63 103 R 14 68 35 16 5 f
    platter.filled.top.iphone @iphone 0 0 63 103 R 14 22 35 16 5 f
    play M 5 11 Q 5 1 15 6 L 66 35 Q 74 41.5 66 48 L 15 77 Q 5 82 5 72 Z s
    play.rectangle.on.rectangle @rectangle.on.rectangle 0 0 121 99 @play.fill 61 44 27 31
    play.square.stack @square.stack 0 0 86 113 @play.fill 30 57 28 32
    play.tv @tv 0 0 122 98 @play.fill 47 24 32 36
    playpause M 5 11 Q 5 1 15 6 L 68 32 Q 75 37.5 68 43 L 15 69 Q 5 74 5 64 Z s M 94 5 V 70 M 120 5 V 70 s
    playpause.fill M 6 8 L 70 37.5 L 6 67 Z g 11 M 94 7 V 68 M 124 7 V 68 w 2
    playstation.logo M 50 6 V 88 L 66 94 V 30 C 66 20 82 24 82 38 V 56 C 98 62 104 50 104 38 C 104 20 88 14 50 6 Z M 40 54 L 12 64 C -2 70 6 82 24 80 L 40 74 M 76 72 L 104 62 C 126 58 132 72 112 80 L 76 92 s
    plus M 40 4 L 40 77 M 4 40 L 77 40 s
    plus.forwardslash.minus M 24 4 V 44 M 4 24 H 44 M 78 8 L 14 84 M 48 70 H 88 s
    plus.magnifyingglass @magnifyingglass 0 0 95 96 M 39 24 V 54 M 24 39 H 54 s
    plus.message @message 0 0 114 95 M 57 26 V 62 M 39 44 H 75 s
    plus.rectangle.fill.on.folder.fill @plus.rectangle.on.folder.fill 0 0 132 95
    plus.rectangle.on.rectangle @rectangle.on.rectangle 0 0 121 99 M 72.5 43 V 76 M 56 59.5 H 89 s
    plus.slash.minus @plus.forwardslash.minus 0 0 92 92
    plus.square.on.square @square.on.square 0 0 103 102 M 65.5 48 V 82 M 48.5 65 H 82.5 s
    plus.viewfinder @viewfinder 0 0 96 96 M 48 28 V 68 M 28 48 H 68 s
    plusminus M 29 4 V 54 M 4 29 H 54 M 4 77 H 54 s
    point.3.connected.trianglepath.dotted O 52 14 10 s O 14 72 10 s O 90 72 10 s M 44 26 L 22 60 M 60 26 L 82 60 M 28 72 H 76 t
    point.3.filled.connected.trianglepath.dotted O 52 14 14 f O 14 72 14 f O 90 72 14 f M 44 26 L 22 60 M 60 26 L 82 60 M 28 72 H 76 t
    point.bottomleft.forward.to.arrowtriangle.uturn.scurvepath @point.bottomleft.forward.to.arrow.triangle.uturn.scurvepath 0 0 87 116
    point.bottomleft.forward.to.arrowtriangle.uturn.scurvepath.fill @point.bottomleft.forward.to.arrow.triangle.uturn.scurvepath.fill 0 0 87 116
    point.bottomleft.forward.to.point.topright.scurvepath O 16 92 12 s O 70 16 12 s M 28 92 C 74 92 10 16 58 16 s
    point.fill.topleft.down.curvedto.point.fill.bottomright.up @point.topleft.down.to.point.bottomright.curvepath.fill 0 0 86 106
    point.filled.topleft.down.curvedto.point.bottomright.up @point.topleft.filled.down.to.point.bottomright.curvepath 0 0 86 106
    point.topleft.down.curvedto.point.bottomright.up @point.topleft.down.to.point.bottomright.curvepath 0 0 86 106
    point.topleft.down.curvedto.point.bottomright.up.fill @point.topleft.down.to.point.bottomright.curvepath.fill 0 0 86 106
    point.topleft.down.curvedto.point.filled.bottomright.up @point.topleft.down.to.point.bottomright.filled.curvepath 0 0 86 106
    point.topleft.down.to.point.bottomright.curvepath O 16 16 12 s O 70 90 12 s M 16 28 C 16 70 30 90 58 90 s
    pointer.arrow M 4 6 V 78 Q 4 84 9 80 L 21 68 L 32 92 L 42 88 L 32 64 H 48 Q 54 64 50 58 L 9 6 Q 4 0 4 6 Z s
    pointer.arrow.click M 40 38 L 58 88 L 66 70 L 84 88 L 92 80 L 74 62 L 90 56 Z s A 40 38 34 110 340 s A 40 38 17 110 330 t
    pointer.arrow.ipad O 31.5 41.5 27 s
    pointer.arrow.rays M 42 36 L 62 90 L 70 72 L 90 92 L 98 84 L 78 64 L 96 56 Z s M 42 4 V 20 M 4 42 H 20 M 14 14 L 26 26 M 70 14 L 58 26 M 14 70 L 26 58 t
    polishzlotysign Tzł 0 0 70 f
    polishzlotysign.arrow.circlepath @polishzlotysign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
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
    printer.dotmatrix @printer 0 0 110 105
    printer.dotmatrix.fill.and.paper.fill @printer.dotmatrix.filled.and.paper 0 0 110 105
    printer.dotmatrix.filled.and.paper @printer.fill 0 0 110 105
    printer.fill R 0 28 110 60 16 f M 26 32 V 16 Q 26 4 38 4 H 72 Q 84 4 84 16 V 32 s R 22 58 66 46 9 x R 26 62 58 39 7 s O 90 46 5 i
    printer.fill.and.paper.fill @printer.filled.and.paper 0 0 110 105
    printer.filled.and.paper @printer.fill 0 0 110 105
    purchased O 35.5 35.5 31.5 s M 22 36 L 32 47 L 50 24 s M 10 76 H 61 M 20 89 H 51 s
    puzzlepiece M 4 30 Q 4 18 16 18 H 46 C 38 8 44 4 56 4 C 68 4 74 8 66 18 H 94 Q 106 18 106 30 V 44 C 122 36 140 40 140 54 C 140 68 122 72 106 64 V 78 Q 106 90 94 90 H 70 C 76 78 70 72 56 72 C 42 72 36 78 42 90 H 16 Q 4 90 4 78 V 64 C 18 70 28 66 28 54 C 28 42 18 38 4 44 Z s
    puzzlepiece.extension M 30 24 V 16 Q 30 4 42 4 H 54 M 30 24 C 24 20 4 18 4 34 C 4 50 24 48 30 44 V 78 Q 30 90 42 90 H 58 C 52 78 56 68 68 68 C 80 68 84 78 78 90 H 96 Q 108 90 108 78 V 60 C 114 64 116 60 116 50 C 116 40 112 38 108 42 V 16 Q 108 4 96 4 H 80 C 84 16 80 24 68 24 C 56 24 50 16 54 4 s
    puzzlepiece.extension.fill M 30 24 V 16 Q 30 4 42 4 H 54 C 50 16 56 24 68 24 C 80 24 84 16 80 4 H 96 Q 108 4 108 16 V 42 C 112 38 116 40 116 50 C 116 60 112 62 108 58 V 78 Q 108 90 96 90 H 78 C 84 78 80 68 68 68 C 56 68 52 78 58 90 H 42 Q 30 90 30 78 V 44 C 24 48 4 50 4 34 C 4 18 24 20 30 24 Z g 4
    pyramid M 50 4 L 96 74 L 58 104 Q 54 107 50 104 L 4 74 Z M 50 4 L 54 104 s
    qrcode R 4 4 30 30 5 s R 56 4 30 30 5 s R 4 56 30 30 5 s R 14.5 14.5 9 9 1 f R 66.5 14.5 9 9 1 f R 14.5 66.5 9 9 1 f R 52 52 10 10 1 f R 66 66 10 10 1 f R 80 52 10 10 1 f R 52 80 10 10 1 f R 80 80 10 10 1 f
    qrcode.viewfinder @viewfinder 0 0 96 96 R 22 22 20 20 3 t R 54 22 20 20 3 t R 22 54 20 20 3 t R 51 51 8 8 1 f R 68 51 8 8 1 f R 59 59 9 9 1 f R 51 68 8 8 1 f R 68 68 8 8 1 f R 29 29 6 6 1 f R 61 29 6 6 1 f R 29 61 6 6 1 f
    questionmark M 4 25 C 4 10 13 4 26 4 C 40 4 49 12 49 25 C 49 44 26 43 26 64 s O 26 87 7.2 f
    questionmark.video @video 0 0 121 80 @questionmark 34 20 24 40
    questionmark.video.fill.rtl @questionmark.video.fill.ar 0 0 120 79
    questionmark.video.rtl @questionmark.video.ar 0 0 121 80
    quote.bubble @bubble 0 0 108 101 @quote.opening 30 32 48 31
    quote.closing =quote.opening >>
    quote.opening M 42 6 C 18 12 6 26 6 46 Q 6 62 22 62 Q 38 62 38 48 Q 38 34 24 34 C 22 34 20 34.5 18 35 C 20 22 30 14 42 6 Z g 4 M 100 6 C 76 12 64 26 64 46 Q 64 62 80 62 Q 96 62 96 48 Q 96 34 82 34 C 80 34 78 34.5 76 35 C 78 22 88 14 100 6 Z g 4
    r.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TR 56.5 40 34 f
    r.joystick O 50 50 46 s O 50 50 30 t TR 50 50 26 f
    r.joystick.down @r.joystick.press.down 0 0 101 111
    r.joystick.down.fill @r.joystick.press.down.fill 0 0 100 111
    r.joystick.press.down M 50.5 0 V 1 s O 50.5 61 46 s O 50.5 61 30 t TR 50.5 61 26 f M 40 5 H 61 L 50.5 20 Z h g 2
    r.joystick.tilt.down O 61 56 40 s O 61 65 27 t TR 61 65 24 f M 61 118 L 52 105 70 105 Z g 3
    r.joystick.tilt.left O 66 61 40 s O 57 61 27 t TR 57 61 24 f M 4 61 L 17 52 17 70 Z g 3
    r.joystick.tilt.right O 56 61 40 s O 65 61 27 t TR 65 61 24 f M 118 61 L 105 70 105 52 Z g 3
    r.joystick.tilt.up O 61 66 40 s O 61 57 27 t TR 61 57 24 f M 61 4 L 70 17 52 17 Z g 3
    r.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TR 57.5 43 36 f
    r.rectangle.roundedbottom.fill @r.button.roundedbottom.horizontal.fill 0 0 113 85
    r.square.fill.on.square.fill @r.square.on.square.fill 0 0 103 102
    r1.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TR1 56.5 40 34 f
    r1.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TR1 57.5 43 36 f
    r1.rectangle.roundedbottom.fill @r1.button.roundedbottom.horizontal.fill 0 0 113 85
    r2.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TR2 56.5 45 34 f
    r2.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TR2 57.5 47 36 f
    r2.rectangle.roundedtop.fill @r2.button.roundedtop.horizontal.fill 0 0 113 85
    radio R 4 32 107 76 13 s O 80 72 20 s M 18 50 H 44 M 18 66 H 44 M 18 82 H 44 t M 22 30 L 92 4 s
    radiowaves.left @wave.3.left 0 0 70 116
    radiowaves.right @wave.3.right 0 0 70 116
    rainbow A 71.5 71 67 180 360 s A 71.5 71 51 180 360 s A 71.5 71 35 180 360 s
    rays M 53 25 53 4 M 72.8 33.2 87.6 18.4 M 81 53 102 53 M 72.8 72.8 87.6 87.6 M 53 81 53 102 M 33.2 72.8 18.4 87.6 M 25 53 4 53 M 33.2 33.2 18.4 18.4 s
    rb.button.roundedbottom.horizontal M 12 4 H 101 Q 109 4 109 12 V 40 C 109 68 90 81 56.5 81 C 23 81 4 68 4 40 V 12 Q 4 4 12 4 Z s TRB 56.5 40 34 f
    rb.rectangle.roundedbottom M 10 4 H 105 Q 111 4 111 10 V 64 Q 111 86 89 86 H 26 Q 4 86 4 64 V 10 Q 4 4 10 4 Z s TRB 57.5 43 36 f
    rb.rectangle.roundedbottom.fill @rb.button.roundedbottom.horizontal.fill 0 0 113 85
    receipt M 4 10 L 12 4 L 22 11 L 31 4 L 41 11 L 51 4 L 60 11 L 70 4 L 78 10 V 96 L 70 102 L 60 95 L 51 102 L 41 95 L 31 102 L 22 95 L 12 102 L 4 96 Z s M 22 34 H 60 M 22 52 H 60 M 22 70 H 46 t
    record.circle O 50 50 46 s O 50 50 26 f
    record.circle.fill #2 O 50 50 50 f #1 O 50 50 38 j O 50 50 27 i
    recordingtape O 32 32 28 s O 113 32 28 s M 32 60 H 113 s O 32 32 8 s O 113 32 8 s
    rectangle R 4 4 107 83 14 s
    rectangle.2.swap R 4 4 56 72 10 s R 72 36 56 72 10 s M 84 12 C 100 10 112 16 114 24 s
    rectangle.3.group R 4 4 74 82 12 s R 92 4 41 33 9 s R 92 52 41 33 9 s
    rectangle.3.group.bubble.left @rectangle.3.group.bubble 0 0 108 101
    rectangle.3.group.bubble.left.fill @rectangle.3.group.bubble.fill 0 0 108 101
    rectangle.3.offgrid @rectangle.3.group 0 0 137 89
    rectangle.3.offgrid.bubble.left @rectangle.3.group.bubble 0 0 108 101
    rectangle.3.offgrid.bubble.left.fill @rectangle.3.group.bubble.fill 0 0 108 101
    rectangle.3.offgrid.fill @rectangle.3.group.fill 0 0 135 89
    rectangle.and.hand.point.up.left.filled R 4 4 104 78 13 s @hand.point.up.left.fill 46 30 74 79
    rectangle.and.paperclip R 24 4 88 78 13 s @paperclip 0 18 52 78
    rectangle.and.pencil.and.ellipsis M 74 84 H 18 Q 4 84 4 70 V 30 Q 4 16 18 16 H 92 M 130 56 V 70 Q 130 84 116 84 H 110 s O 24 50 5.5 f O 42 50 5.5 f O 60 50 5.5 f @pencil 70 0 70 72
    rectangle.and.text.magnifyingglass M 96 20 V 17 Q 96 4 83 4 H 17 Q 4 4 4 17 V 73 Q 4 86 17 86 H 54 M 22 26 H 70 M 22 45 H 54 M 22 64 H 48 s O 84 58 20 s M 99 73 L 120 94 s
    rectangle.arrowtriangle.2.inward R 4 42 84 39 9 s M 46 30 L 28 4 H 64 Z g 4 M 46 93 L 28 119 H 64 Z g 4
    rectangle.arrowtriangle.2.outward R 4 42 84 39 9 s M 46 4 L 28 30 H 64 Z g 4 M 46 120 L 28 94 H 64 Z g 4
    rectangle.bottomhalf.filled R 4 4 107 83 14 s M 4 45.5 V 73 Q 4 87 18 87 H 97 Q 111 87 111 73 V 45.5 Z f
    rectangle.bottomhalf.inset.filled R 4 4 107 83 14 s M 4 45.5 V 73 Q 4 87 18 87 H 97 Q 111 87 111 73 V 45.5 Z f
    rectangle.bottomthird.inset.fill @inset.filled.bottomthird.rectangle 0 0 115 90
    rectangle.bottomthird.inset.filled @inset.filled.bottomthird.rectangle 0 0 115 90
    rectangle.center.inset.fill @inset.filled.center.rectangle 0 0 115 90
    rectangle.center.inset.filled @inset.filled.center.rectangle 0 0 115 90
    rectangle.center.inset.filled.badge.plus @inset.filled.center.rectangle.badge.plus 0 0 136 99
    rectangle.checkered @rectangle.pattern.checkered 0 0 115 90
    rectangle.compress.vertical M 52.5 4 V 34 M 38 22 L 52.5 36 L 67 22 M 52.5 117 V 87 M 38 99 L 52.5 85 L 67 99 M 4 50 H 101 M 4 71 H 101 s
    rectangle.connected.to.line.below R 4 4 81 62 12 s M 44.5 66 V 90 M 4 102 H 85 s O 44.5 101 6 f
    rectangle.dashed M 4 26 V 18 Q 4 4 18 4 H 26 M 42 4 H 73 M 89 4 H 97 Q 111 4 111 18 V 26 M 111 38 V 52 M 111 64 V 72 Q 111 86 97 86 H 89 M 73 86 H 42 M 26 86 H 18 Q 4 86 4 72 V 64 M 4 52 V 38 s $ 30 24 55 42
    rectangle.dock @dock.rectangle 0 0 115 90
    rectangle.expand.vertical M 55 34 V 5 M 40 19 L 55 4 L 70 19 M 55 82 V 111 M 40 97 L 55 112 L 70 97 s R 4 44 102 28 7 s
    rectangle.fill.on.rectangle.angled.fill M 20 64 L 15 63 Q 4 60 7 48 L 17 15 Q 21 2 33 5 L 92 20 Q 101 22 102 30 H 48 Q 24 30 20 54 Z g 8 R 34 38 86 61 13 g 8
    rectangle.fill.on.rectangle.fill M 22 66 H 17 Q 4 66 4 53 V 17 Q 4 4 17 4 H 79 Q 92 4 92 16 H 41 Q 22 16 22 37 Z g 8 R 32 28 85 67 13 g 8
    rectangle.fill.on.rectangle.fill.circle @rectangle.on.rectangle.circle 0 0 100 100
    rectangle.fill.on.rectangle.fill.circle.fill @rectangle.on.rectangle.circle.fill 0 0 100 100
    rectangle.fill.on.rectangle.fill.slash.fill @rectangle.on.rectangle.slash.fill 0 0 121 115
    rectangle.grid.1x2 R 4 4 97 34 8 s R 4 52 97 34 8 s
    rectangle.grid.1x3 R 4 4 97 20 6 s R 4 36 97 20 6 s R 4 68 97 20 6 s
    rectangle.grid.2x2 R 4 4 44 34 7 s R 61 4 44 34 7 s R 4 52 44 34 7 s R 61 52 44 34 7 s
    rectangle.grid.3x1 R 4 4 20 86 6 s R 38 4 20 86 6 s R 72 4 20 86 6 s
    rectangle.grid.3x2 R 4 4 23 34 6 s R 41 4 23 34 6 s R 78 4 23 34 6 s R 4 52 23 34 6 s R 41 52 23 34 6 s R 78 52 23 34 6 s
    rectangle.inset.bottomleading.filled @inset.filled.bottomleading.rectangle 0 0 115 90
    rectangle.inset.bottomleft.fill @inset.filled.bottomleft.rectangle 0 0 115 90
    rectangle.inset.bottomleft.filled @inset.filled.bottomleft.rectangle 0 0 115 90
    rectangle.inset.bottomright.fill @inset.filled.bottomright.rectangle 0 0 115 90
    rectangle.inset.bottomright.filled @inset.filled.bottomright.rectangle 0 0 115 90
    rectangle.inset.bottomtrailing.filled @inset.filled.bottomtrailing.rectangle 0 0 115 90
    rectangle.inset.fill @inset.filled.rectangle 0 0 115 90
    rectangle.inset.filled @inset.filled.rectangle 0 0 115 90
    rectangle.inset.filled.and.cursorarrow @inset.filled.rectangle.and.pointer.arrow 0 0 122 103
    rectangle.inset.filled.and.person.filled @inset.filled.rectangle.and.person.filled 0 0 137 90
    rectangle.inset.filled.badge.record @inset.filled.rectangle.badge.record 0 0 136 99
    rectangle.inset.filled.on.rectangle @inset.filled.rectangle.on.rectangle 0 0 121 99
    rectangle.inset.topleading.filled @inset.filled.topleading.rectangle 0 0 115 90
    rectangle.inset.topleft.fill @inset.filled.topleft.rectangle 0 0 115 90
    rectangle.inset.topleft.filled @inset.filled.topleft.rectangle 0 0 115 90
    rectangle.inset.topright.fill @inset.filled.topright.rectangle 0 0 115 90
    rectangle.inset.topright.filled @inset.filled.topright.rectangle 0 0 115 90
    rectangle.inset.toptrailing.filled @inset.filled.toptrailing.rectangle 0 0 115 90
    rectangle.landscape.rotate R 4 46 92 74 13 s M 54 30 V 24 C 54 10 80 4 96 18 C 108 28 112 44 112 60 s M 46 26 H 70 L 58 42 Z g 2
    rectangle.leadinghalf.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.leadinghalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.leadinghalf.inset.filled.arrow.leading @inset.filled.leadinghalf.arrow.leading.rectangle 0 0 115 90
    rectangle.leadingthird.inset.filled @inset.filled.leadingthird.rectangle 0 0 115 90
    rectangle.lefthalf.fill @rectangle.lefthalf.filled 0 0 115 90
    rectangle.lefthalf.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.lefthalf.inset.fill @inset.filled.lefthalf.rectangle 0 0 115 90
    rectangle.lefthalf.inset.fill.arrow.left @inset.filled.lefthalf.arrow.left.rectangle 0 0 115 90
    rectangle.lefthalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 57.5 Z f
    rectangle.lefthalf.inset.filled.arrow.left @inset.filled.lefthalf.arrow.left.rectangle 0 0 115 90
    rectangle.leftthird.inset.fill @inset.filled.leftthird.rectangle 0 0 115 90
    rectangle.leftthird.inset.filled @inset.filled.leftthird.rectangle 0 0 115 90
    rectangle.on.rectangle M 24 74 H 17 Q 4 74 4 61 V 17 Q 4 4 17 4 H 79 Q 92 4 92 17 V 20 s R 28 24 89 71 13 h s $ 45 36 55 48
    rectangle.on.rectangle.angled M 22 68 L 15 66 Q 4 62 7 50 L 17 15 Q 21 2 33 5 L 92 20 Q 103 23 102 34 s R 30 34 90 64 13 h s $ 46 46 58 42
    rectangle.pattern.checkered R 4 4 107 82 14 s M 4 32 V 18 Q 4 4 18 4 H 30 V 32 Z M 57.5 4 H 84 V 32 H 57.5 Z M 30 32 H 57.5 V 58 H 30 Z M 84 32 H 111 V 58 H 84 Z M 4 58 H 30 V 86 H 18 Q 4 86 4 72 Z M 57.5 58 H 84 V 86 H 57.5 Z f
    rectangle.portrait R 4 4 74 97 14 s
    rectangle.portrait.and.arrow.forward =rectangle.portrait.and.arrow.right
    rectangle.portrait.and.arrow.left =rectangle.portrait.and.arrow.right |
    rectangle.portrait.and.arrow.right M 60 30 V 18 Q 60 4 46 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 46 Q 60 101 60 87 V 75 M 34 52.5 H 108 M 90 34 L 109 52.5 L 90 71 s
    rectangle.portrait.bottomhalf.filled R 4 4 74 97 14 s M 4 52.5 V 87 Q 4 101 18 101 H 64 Q 78 101 78 87 V 52.5 Z f
    rectangle.portrait.bottomhalf.inset.filled R 4 4 74 97 14 s M 4 52.5 V 87 Q 4 101 18 101 H 64 Q 78 101 78 87 V 52.5 Z f
    rectangle.portrait.bottomleading.inset.filled @inset.filled.bottomleading.rectangle.portrait 0 0 82 105
    rectangle.portrait.bottomleft.inset.filled @inset.filled.bottomleft.rectangle.portrait 0 0 82 105
    rectangle.portrait.bottomright.inset.filled @inset.filled.bottomright.rectangle.portrait 0 0 82 105
    rectangle.portrait.bottomthird.inset.filled @inset.filled.bottomthird.rectangle.portrait 0 0 82 105
    rectangle.portrait.bottomtrailing.inset.filled @inset.filled.bottomtrailing.rectangle.portrait 0 0 82 105
    rectangle.portrait.center.inset.filled @inset.filled.center.rectangle.portrait 0 0 82 105
    rectangle.portrait.inset.filled @inset.filled.rectangle.portrait 0 0 82 105
    rectangle.portrait.leadinghalf.inset.filled R 4 4 74 97 14 s M 41 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 41 Z f
    rectangle.portrait.leadingthird.inset.filled @inset.filled.leadingthird.rectangle.portrait 0 0 82 105
    rectangle.portrait.lefthalf.filled R 4 4 74 97 14 s M 41 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 41 Z f
    rectangle.portrait.lefthalf.inset.filled R 4 4 74 97 14 s M 41 4 H 18 Q 4 4 4 18 V 87 Q 4 101 18 101 H 41 Z f
    rectangle.portrait.leftthird.inset.filled @inset.filled.leftthird.rectangle.portrait 0 0 82 105
    rectangle.portrait.on.rectangle.portrait M 22 88 H 17 Q 4 88 4 75 V 17 Q 4 4 17 4 H 56 Q 69 4 69 17 V 26 s R 32 30 63 87 13 h s
    rectangle.portrait.on.rectangle.portrait.angled M 24 86 H 20 Q 8 86 6 74 L 4 22 Q 4 8 17 7 L 54 4 Q 66 4 68 16 V 24 s R 34 30 65 88 13 h s
    rectangle.portrait.on.rectangle.portrait.angled.fill M 24 84 H 20 Q 8 84 6 72 L 4 22 Q 4 8 17 7 L 54 4 Q 64 4 66 14 H 44 Q 24 18 24 40 Z g 8 R 38 34 61 84 13 g 8
    rectangle.portrait.righthalf.filled R 4 4 74 97 14 s M 41 4 H 64 Q 78 4 78 18 V 87 Q 78 101 64 101 H 41 Z f
    rectangle.portrait.righthalf.inset.filled R 4 4 74 97 14 s M 41 4 H 64 Q 78 4 78 18 V 87 Q 78 101 64 101 H 41 Z f
    rectangle.portrait.rightthird.inset.filled @inset.filled.rightthird.rectangle.portrait 0 0 82 105
    rectangle.portrait.rotate R 4 42 70 96 13 s M 30 26 C 40 4 92 0 94 60 s M 18 12 L 24 34 L 44 22 Z g 2
    rectangle.portrait.split.2x1 R 4 4 74 97 14 s M 41 4 V 101 s
    rectangle.portrait.split.2x1.fill R 0 0 82 105 18 f M 41 0 V 105 k 1
    rectangle.portrait.tophalf.filled R 4 4 74 97 14 s M 4 52.5 V 18 Q 4 4 18 4 H 64 Q 78 4 78 18 V 52.5 Z f
    rectangle.portrait.tophalf.inset.filled R 4 4 74 97 14 s M 4 52.5 V 18 Q 4 4 18 4 H 64 Q 78 4 78 18 V 52.5 Z f
    rectangle.portrait.topleading.inset.filled @inset.filled.topleading.rectangle.portrait 0 0 82 105
    rectangle.portrait.topleft.inset.filled @inset.filled.topleft.rectangle.portrait 0 0 82 105
    rectangle.portrait.topright.inset.filled @inset.filled.topright.rectangle.portrait 0 0 82 105
    rectangle.portrait.topthird.inset.filled @inset.filled.topthird.rectangle.portrait 0 0 82 105
    rectangle.portrait.toptrailing.inset.filled @inset.filled.toptrailing.rectangle.portrait 0 0 82 105
    rectangle.portrait.trailinghalf.inset.filled R 4 4 74 97 14 s M 41 4 H 64 Q 78 4 78 18 V 87 Q 78 101 64 101 H 41 Z f
    rectangle.portrait.trailingthird.inset.filled @inset.filled.trailingthird.rectangle.portrait 0 0 82 105
    rectangle.righthalf.fill @rectangle.righthalf.filled 0 0 115 90
    rectangle.righthalf.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.righthalf.inset.fill @inset.filled.righthalf.rectangle 0 0 115 90
    rectangle.righthalf.inset.fill.arrow.right @inset.filled.righthalf.arrow.right.rectangle 0 0 115 90
    rectangle.righthalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.righthalf.inset.filled.arrow.right @inset.filled.righthalf.arrow.right.rectangle 0 0 115 90
    rectangle.rightthird.inset.fill @inset.filled.rightthird.rectangle 0 0 115 90
    rectangle.rightthird.inset.filled @inset.filled.rightthird.rectangle 0 0 115 90
    rectangle.roundedbottom @button.roundedbottom.horizontal 0 0 113 85
    rectangle.roundedbottom.fill @button.roundedbottom.horizontal.fill 0 0 113 85
    rectangle.roundedtop @button.roundedtop.horizontal 0 0 113 85
    rectangle.roundedtop.fill @button.roundedtop.horizontal.fill 0 0 113 85
    rectangle.split.1x2 R 4 4 107 82 14 s M 4 45 H 111 s
    rectangle.split.2x1 R 4 4 107 82 14 s M 57.5 4 V 86 s
    rectangle.split.2x2 R 4 4 107 82 14 s M 57.5 4 V 86 M 4 45 H 111 s
    rectangle.split.3x1 R 4 4 107 82 14 s M 39 4 V 86 M 76 4 V 86 s
    rectangle.split.3x3 R 4 4 107 82 14 s M 39 4 V 86 M 76 4 V 86 M 4 31 H 111 M 4 59 H 111 s
    rectangle.stack R 4 34 94 70 13 s M 12 20 H 90 M 22 5 H 80 s $ 22 46 58 46
    rectangle.stack.fill.badge.person.crop @rectangle.stack.badge.person.crop.fill 0 0 127 115
    rectangle.stack.person.crop @person.crop.rectangle.stack 0 0 102 108
    rectangle.stack.person.crop.fill @person.crop.rectangle.stack.fill 0 0 102 108
    rectangle.tophalf.filled R 4 4 107 83 14 s M 4 45.5 V 18 Q 4 4 18 4 H 97 Q 111 4 111 18 V 45.5 Z f
    rectangle.tophalf.inset.filled R 4 4 107 83 14 s M 4 45.5 V 18 Q 4 4 18 4 H 97 Q 111 4 111 18 V 45.5 Z f
    rectangle.topthird.inset @inset.filled.topthird.rectangle 0 0 115 90
    rectangle.topthird.inset.fill @inset.filled.topthird.rectangle 0 0 115 90
    rectangle.topthird.inset.filled @inset.filled.topthird.rectangle 0 0 115 90
    rectangle.trailinghalf.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.trailinghalf.inset.filled R 4 4 107 83 14 s M 57.5 4 H 97 Q 111 4 111 18 V 73 Q 111 87 97 87 H 57.5 Z f
    rectangle.trailinghalf.inset.filled.arrow.trailing @inset.filled.trailinghalf.arrow.trailing.rectangle 0 0 115 90
    rectangle.trailingthird.inset.filled @inset.filled.trailingthird.rectangle 0 0 115 90
    refrigerator R 4 4 62 108 12 s M 5 42 H 65 M 18 20 V 30 M 18 54 V 74 s
    repeat M 5 42 V 36 Q 5 20 21 20 H 74 M 99 46 V 52 Q 99 68 83 68 H 30 s M 72 4 L 96 20 L 72 36 Z g 4 M 32 52 L 8 68 L 32 84 Z g 4
    repeat.1 M 5 42 V 36 Q 5 20 21 20 H 74 M 30 70 H 66 s M 72 4 L 98 20 L 72 36 Z g 4 M 32 54 L 8 70 L 32 86 Z g 4 T1 92 64 30 f
    repeat.badge.xmark.circle.fill @repeat.badge.xmark 0 0 125 96
    restart M 28 15 H 54 Q 70 15 70 31 V 62 Q 70 78 54 78 H 21 Q 5 78 5 62 V 42 s M 30 1 L 6 15 L 30 29 Z g 3
    restart.circle @circle 0 0 100 100 @restart 29 26 42 46
    return M 99 4 V 34 Q 99 50 83 50 H 6 M 36 20 L 5 50 L 36 80 s
    return.left =return
    return.right =return |
    rhombus M 38 4 L 72 50 L 38 96 L 4 50 Z s
    richtext.page R 4 4 74 97 14 s R 18 20 22 22 4 t M 50 24 H 62 M 50 38 H 62 M 20 60 H 62 M 20 78 H 62 t
    right =chevron.right
    rosette O 39 40 35 s O 39 40 17 t M 18 70 L 14 104 L 39 90 L 64 104 L 60 70 s
    rotate.3d E 50 50 46 18 s E 50 50 18 46 s
    rotate.left R 4 44 62 59 10 s M 20 26 C 30 14 44 10 58 14 C 78 20 92 36 92 60 s M 26 6 L 16 30 L 42 30 Z g 3
    rotate.right =rotate.left |
    rt.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TRT 56.5 45 34 f
    rt.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TRT 57.5 47 36 f
    rt.rectangle.roundedtop.fill @rt.button.roundedtop.horizontal.fill 0 0 113 85
    rublesign T₽ 0 0 70 f
    rublesign.arrow.circlepath @rublesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    rugbyball M 5 94 C -4 40 40 -4 94 5 C 103 59 59 103 5 94 Z M 5 64 L 35 94 M 64 5 L 94 35 M 32 67 L 67 32 s
    ruler R 4 4 111 45 8 s M 20 4 V 18 M 36 4 V 26 M 52 4 V 18 M 68 4 V 26 M 84 4 V 18 M 100 4 V 26 s
    rupeesign T₨ 0 0 70 f
    rupeesign.arrow.circlepath @rupeesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    safari O 50 50 46 s M 73 27 L 57 57 L 43 43 Z f M 27 73 L 43 43 L 57 57 Z s
    safari.fill O 50 50 50 f M 75 25 L 57 57 L 43 43 Z i M 25 75 L 43 43 L 57 57 Z k 0.8
    sailboat M 54 4 V 96 M 54 8 C 82 24 98 58 100 96 H 54 M 44 30 C 38 60 24 82 8 96 H 44 Z M 4 110 H 103 L 90 131 H 20 Z s
    scale.3d =move.3d
    scalemass M 24 30 H 73 L 93 88 Q 96 99 85 99 H 12 Q 1 99 4 88 Z s O 48.5 17 13 s
    scalemass.fill M 24 32 H 73 L 93 88 Q 96 99 85 99 H 12 Q 1 99 4 88 Z g 8 O 48.5 17 13 s
    scanner R 4 50 107 36 11 s M 10 44 L 100 5 s M 20 70 H 60 s O 94 69 4.5 f
    scissors O 22 20 17 s O 22 76 17 s M 36 30 L 120 82 M 36 66 L 120 14 s
    scooter O 20 84 14 s O 110 84 14 s M 34 84 H 96 C 96 60 104 50 110 46 L 96 5 H 80 s
    scope O 59.5 59.5 42 s M 59.5 4 V 38 M 59.5 81 V 115 M 4 59.5 H 38 M 81 59.5 H 115 s
    screwdriver M 120 4 L 112 4 L 84 30 L 94 40 L 120 12 Z s M 88 36 L 62 62 M 50 56 L 68 74 L 30 112 C 20 122 2 104 12 94 Z s
    scribble M 4 34 C 20 4 44 -2 44 12 C 44 32 12 54 18 68 C 24 84 70 14 82 28 C 92 42 42 72 50 82 C 60 92 78 62 95 58 s
    scribble.variable M 4 34 C 20 4 44 -2 44 12 C 44 32 12 54 18 68 C 24 84 70 14 82 28 C 92 42 42 72 50 82 C 60 92 78 62 100 58 w 1.5
    scroll M 24 18 C 24 9 30 4 37 4 H 86 C 95 4 100 10 100 18 V 24 Q 100 30 94 30 H 74 V 84 C 74 94 68 100 60 100 H 18 C 9 100 4 94 4 86 V 80 Q 4 74 10 74 H 24 Z M 74 30 V 18 C 74 10 78 4 86 4 M 24 74 H 40 Q 46 74 46 80 V 86 C 46 95 52 100 60 100 s M 38 24 H 60 M 38 42 H 60 M 38 58 H 60 t
    sdcard M 4 18 Q 4 4 18 4 H 50 L 78 32 V 87 Q 78 101 64 101 H 18 Q 4 101 4 87 Z s M 22 18 V 34 M 36 18 V 34 M 50 22 V 34 s
    seal M 41.8 12.4 C 47.3 1 64.7 1 70.2 12.4 C 81.3 6.4 95.4 16.6 93.1 29.1 C 105.6 30.7 111 47.3 101.8 56 C 111 64.7 105.6 81.3 93.1 82.9 C 95.4 95.4 81.3 105.6 70.2 99.6 C 64.7 111 47.3 111 41.8 99.6 C 30.7 105.6 16.6 95.4 18.9 82.9 C 6.4 81.3 1 64.7 10.2 56 C 1 47.3 6.4 30.7 18.9 29.1 C 16.6 16.6 30.7 6.4 41.8 12.4 Z s
    selection.pin.in.out M 40 4 V 32 M 28 20 L 40 33 L 52 20 M 40 123 V 95 M 28 107 L 40 94 L 52 107 s R 4 44 72 39 8 s
    sensor O 59.5 42 9 f A 59.5 42 26 140 220 s A 59.5 42 26 -40 40 s M 24 4 H 18 Q 4 4 4 18 V 66 Q 4 80 18 80 H 24 M 95 4 H 101 Q 115 4 115 18 V 66 Q 115 80 101 80 H 95 s
    sensor.tag.radiowaves.forward M 28 4 C 46 4 54 18 54 36 V 62 C 54 76 44 82 29 82 C 14 82 4 76 4 62 V 36 C 4 18 12 4 28 4 Z s O 29 54 9 s A 50 43 32 -40 40 s A 50 43 54 -42 42 s A 50 43 75 -38 38 s
    server.rack R 4 4 107 24 7 s R 4 33 107 24 7 s R 4 62 107 24 7 s O 94 16 3.6 f O 94 45 3.6 f O 94 74 3.6 f M 16 16 H 40 M 16 45 H 40 M 16 74 H 40 t
    shadow O 33 42 29 s A 33 42 29 0 1 s M 10 70 H 62 w 0.9
    shared.with.you =sharedwithyou
    shared.with.you.circle @sharedwithyou.circle 0 0 100 100
    shared.with.you.circle.fill @sharedwithyou.circle.fill 0 0 100 100
    shared.with.you.slash @sharedwithyou.slash 0 0 120 104
    sharedwithyou O 40 26 16 s M 4 84 C 4 66 20 56 40 56 C 46 56 52 57 56 58 s M 88 86 C 62 70 62 48 76 48 C 84 48 88 56 88 56 C 88 56 92 48 100 48 C 114 48 114 70 88 86 Z s
    shazam.logo O 50 50 46 s M 56 26 C 44 20 32 32 42 44 L 58 58 M 44 74 C 56 80 68 68 58 56 L 42 42 s
    shekelsign T₪ 0 0 70 f
    shekelsign.arrow.circlepath @shekelsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    sheqelsign.circle @shekelsign.circle 0 0 100 100
    sheqelsign.circle.fill @shekelsign.circle.fill 0 0 100 100
    sheqelsign.square @shekelsign.square 0 0 90 90
    sheqelsign.square.fill @shekelsign.square.fill 0 0 90 90
    shield M 40.5 4 C 32 12 18 16 8 17 Q 4 18 4 22 V 52 C 4 74 18 86 40.5 95 C 63 86 77 74 77 52 V 22 Q 77 18 73 17 C 63 16 49 12 40.5 4 Z s
    shield.checkerboard @shield.pattern.checkered 0 0 81 99
    shield.checkered @shield.pattern.checkered 0 0 81 99
    shield.lefthalf.fill @shield.lefthalf.filled 0 0 81 99
    shield.lefthalf.fill.slash @shield.lefthalf.filled.slash 0 0 99 100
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
    signpost.and.arrowtriangle.up M 44 52 V 99 M 8 20 H 70 L 84 36 L 70 52 H 8 Q 4 52 4 48 V 24 Q 4 20 8 20 Z s M 44 2 V 18 s
    signpost.left =signpost.right |
    signpost.right M 42 4 V 99 M 8 14 H 76 L 95 32 L 76 50 H 8 Q 4 50 4 46 V 18 Q 4 14 8 14 Z s
    signpost.right.and.left M 44 4 V 106 M 20 14 H 78 L 91 26 L 78 38 H 20 Q 16 38 16 34 V 18 Q 16 14 20 14 Z M 75 52 H 17 L 4 64 L 17 76 H 75 Q 79 76 79 72 V 56 Q 79 52 75 52 Z s
    simcard M 4 18 Q 4 4 18 4 H 50 L 78 32 V 87 Q 78 101 64 101 H 18 Q 4 101 4 87 Z s R 20 46 42 38 6 t M 41 46 V 84 M 20 65 H 62 t
    singaporedollarsign TS$ 0 0 70 f
    sink M 4 62 H 97 C 97 84 82 92 50.5 92 C 19 92 4 84 4 62 Z M 50 60 V 14 C 50 0 74 0 74 16 V 22 M 22 60 V 44 M 14 42 H 32 s
    siri O 50 50 46 s M 14 56 C 30 40 36 66 50 50 C 64 34 70 60 86 44 s
    slash.circle =nosign
    slash.circle.fill O 50 50 50 f M 26 74 L 74 26 k 1
    sleep O 50 50 46 s M 50 8 V 50 L 22 82 t A 50 50 30 -90 90 t
    slider.horizontal.2.gobackward @slider.horizontal.2.arrow.trianglehead.counterclockwise 0 0 100 109
    slider.horizontal.2.rectangle.and.arrow.triangle.2.circlepath @slider.horizontal.2.rectangle.and.arrow.trianglehead.2.clockwise.rotate.90 0 0 141 102
    slider.horizontal.2.square R 4 4 82 83 14 s M 20 32 H 48 M 66 32 H 71 M 20 59 H 25 M 43 59 H 71 t O 57 32 7 t O 34 59 7 t
    slider.horizontal.3 M 4 12 H 62 M 86 12 H 95 M 4 41.5 H 13 M 37 41.5 H 95 M 4 71 H 62 M 86 71 H 95 s O 74 12 9 s O 25 41.5 9 s O 74 71 9 s
    slider.horizontal.below.rectangle R 4 4 85 58 12 s M 4 86 H 50 M 70 86 H 89 s O 60 86 9 s
    slider.horizontal.below.square.fill.and.square @slider.horizontal.below.square.filled.and.square 0 0 119 98
    slider.vertical.3 M 12 4 V 24 M 12 48 V 82 M 44.5 4 V 50 M 44.5 74 V 82 M 77 4 V 14 M 77 38 V 82 s O 12 36 9 s O 44.5 62 9 s O 77 26 9 s
    slowmo M 88 54 104 54 M 86.8 62.8 102.3 66.9 M 83.4 71 97.3 79 M 78 78 89.4 89.4 M 71 83.4 79 97.3 M 62.8 86.8 66.9 102.3 M 54 88 54 104 M 45.2 86.8 41.1 102.3 M 37 83.4 29 97.3 M 30 78 18.6 89.4 M 24.6 71 10.7 79 M 21.2 62.8 5.7 66.9 M 20 54 4 54 M 21.2 45.2 5.7 41.1 M 24.6 37 10.7 29 M 30 30 18.6 18.6 M 37 24.6 29 10.7 M 45.2 21.2 41.1 5.7 M 54 20 54 4 M 62.8 21.2 66.9 5.7 M 71 24.6 79 10.7 M 78 30 89.4 18.6 M 83.4 37 97.3 29 M 86.8 45.2 102.3 41.1 t O 54 54 22 s
    smallcircle.circle O 50 50 46 s O 50 50 17 s
    smallcircle.fill.circle @smallcircle.filled.circle 0 0 100 100
    smallcircle.fill.circle.fill @smallcircle.filled.circle.fill 0 0 100 100
    smallcircle.filled.circle O 50 50 46 s O 50 50 17 f
    smallcircle.filled.circle.fill O 50 50 50 f O 50 50 18 i
    smiley @face.smiling 0 0 100 100
    smiley.fill @face.smiling.inverse 0 0 100 100
    smoke M 29 73 C 14 73 4 64 4 52 C 4 41 12 33 23 32 C 26 15 38 4 54 4 C 69 4 81 13 85 27 C 100 26 113 36 113 50 C 113 64 103 73 88 73 Z s M 40 82 H 78 s
    snow @snowflake 0 0 87 99
    snowflake M 43.5 50 43.5 4 M 30.3 23 43.5 26 56.7 23 M 43.5 50 83.3 27 M 60.3 25.1 64.3 38 73.4 47.9 M 43.5 50 83.3 73 M 73.4 52.1 64.3 62 60.3 74.9 M 43.5 50 43.5 96 M 56.7 77 43.5 74 30.3 77 M 43.5 50 3.7 73 M 26.7 74.9 22.7 62 13.6 52.1 M 43.5 50 3.7 27 M 13.6 47.9 22.7 38 26.7 25.1 s
    soccerball O 50 50 46 s M 50 32 L 68 45 L 61 66 H 39 L 32 45 Z g 4 M 50 32 V 14 M 68 45 L 86 38 M 61 66 L 72 82 M 39 66 L 28 82 M 32 45 L 14 38 t
    sofa M 18 34 V 20 Q 18 4 34 4 H 117 Q 133 4 133 20 V 34 M 42 48 V 56 H 109 V 48 C 109 28 146 28 146 48 V 64 Q 146 72 138 72 H 13 Q 5 72 5 64 V 48 C 5 28 42 28 42 48 Z M 20 72 V 82 M 131 72 V 82 s
    sos TSOS 0 0 70 f
    space M 4 4 V 20 Q 4 27 11 27 H 108 Q 115 27 115 20 V 4 s
    sparkle M 48 4 C 51 32 64 45 92 48 C 64 51 51 64 48 92 C 45 64 32 51 4 48 C 32 45 45 32 48 4 Z s
    sparkle.fill M 48 2 C 51 32 64 45 94 48 C 64 51 51 64 48 94 C 45 64 32 51 2 48 C 32 45 45 32 48 2 Z g 4
    sparkle.magnifyingglass M 30 10 C 14 14 4 26 4 41 C 4 60 18 75 38 75 C 58 75 73 60 73 42 M 64 66 L 91 92 s @sparkle.fill 34 0 48 48
    sparkle.small M 50 2 C 54.8 35.6 64.4 45.2 98 50 C 64.4 54.8 54.8 64.4 50 98 C 45.2 64.4 35.6 54.8 2 50 C 35.6 45.2 45.2 35.6 50 2 Z g 6
    sparkles M 34 26 C 37.2 48.4 43.6 54.8 66 58 C 43.6 61.2 37.2 67.6 34 90 C 30.8 67.6 24.4 61.2 2 58 C 24.4 54.8 30.8 48.4 34 26 Z s M 74 0 C 75.4 9.8 78.2 12.6 88 14 C 78.2 15.4 75.4 18.2 74 28 C 72.6 18.2 69.8 15.4 60 14 C 69.8 12.6 72.6 9.8 74 0 Z g 4 M 70 82 C 71.4 91.8 74.2 94.6 84 96 C 74.2 97.4 71.4 100.2 70 110 C 68.6 100.2 65.8 97.4 56 96 C 65.8 94.6 68.6 91.8 70 82 Z g 4
    sparkles.2 @sparkle 0 0 62 64 @sparkle 50 50 54 56
    sparkles.square.fill.on.square @sparkles.square.filled.on.square 0 0 103 102
    sparkles.square.filled.on.square @square.fill.on.square.back 0 0 103 102 x@sparkles 48 46 38 42
    spatial.capture @cube 20 24 58 64 M 4 30 V 18 Q 4 4 18 4 H 26 M 72 4 H 80 Q 94 4 94 18 V 30 M 94 80 V 92 Q 94 106 80 106 H 72 M 26 106 H 18 Q 4 106 4 92 V 80 s
    speaker M 5 34 Q 5 28 12 28 H 24 L 46 8 Q 55 1 55 12 V 75 Q 55 86 46 79 L 24 59 H 12 Q 5 59 5 53 Z s
    speaker.1 @speaker.wave.1 0 0 87 86
    speaker.1.fill @speaker.wave.1.fill 0 0 87 86
    speaker.2 @speaker.wave.2 0 0 109 86
    speaker.2.fill @speaker.wave.2.fill 0 0 109 86
    speaker.3 @speaker.wave.3 0 0 131 94
    speaker.3.fill @speaker.wave.3.fill 0 0 131 94
    speaker.wave.1 @speaker 0 0 60 86 %1/1 A 50 43 31 -38 38 s
    speaker.wave.1.fill @speaker.fill 0 0 60 86 %1/1 A 50 43 31 -38 38 s
    speaker.wave.2 @speaker 0 0 60 86 %1/2 A 50 43 31 -38 38 s %2/2 A 50 43 54 -42 42 s
    speaker.wave.2.bubble.left @speaker.wave.2.bubble 0 0 108 101
    speaker.wave.2.bubble.left.fill @speaker.wave.2.bubble.fill 0 0 108 101
    speaker.wave.2.bubble.left.fill.rtl @speaker.wave.2.bubble.fill.rtl 0 0 108 101
    speaker.wave.2.bubble.left.rtl @speaker.wave.2.bubble.rtl 0 0 108 101
    speaker.wave.2.fill @speaker.fill 0 0 60 86 %1/2 A 50 43 31 -38 38 s %2/2 A 50 43 54 -42 42 s
    speaker.wave.3 @speaker 0 3.5 60 86 %1/3 A 50 46.5 31 -38 38 s %2/3 A 50 46.5 54 -42 42 s %3/3 A 50 46.5 77 -37 37 s
    speaker.wave.3.fill @speaker.fill 0 3.5 60 86 %1/3 A 50 46.5 31 -38 38 s %2/3 A 50 46.5 54 -42 42 s %3/3 A 50 46.5 77 -37 37 s
    speedometer @gauge.with.dots.needle.67percent 0 0 100 100
    spigot M 4 46 H 30 L 42 56 H 56 L 66 46 H 76 C 104 46 114 62 114 78 V 90 H 92 V 84 C 92 76 86 72 76 72 H 30 L 24 78 H 4 Z M 48 54 V 24 M 26 8 H 70 C 74 24 22 24 26 8 Z s
    sportscourt R 4 4 124 82 12 s M 66 4 V 86 s O 66 45 15 s M 4 26 H 26 V 64 H 4 M 128 26 H 106 V 64 H 128 s
    sprinkler.and.droplets M 24 92 H 64 M 44 90 V 62 M 30 60 H 58 V 48 H 30 Z s M 12 50 L 4 46 M 20 30 L 12 20 M 44 22 V 8 M 68 30 L 76 20 M 76 50 L 84 46 s
    square R 4 4 82 83 14 s
    square.2.layers.3d M 50 4 L 92 28 Q 98 32 92 36 L 54 58 Q 50 60 46 58 L 8 36 Q 2 32 8 28 Z s M 8 64 Q 2 68 8 72 L 46 96 Q 50 98 54 96 L 92 72 Q 98 68 92 64 s
    square.2.layers.3d.bottom.filled @square.2.layers.3d 0 0 100 102 M 8 64 Q 2 68 8 72 L 46 96 Q 50 98 54 96 L 92 72 Q 98 68 92 64 L 56 84 Q 50 86 44 84 Z f
    square.2.layers.3d.top.filled @square.2.layers.3d 0 0 100 102 M 50 4 L 92 28 Q 98 32 92 36 L 54 58 Q 50 60 46 58 L 8 36 Q 2 32 8 28 Z f
    square.2.stack.3d @square.2.layers.3d 0 0 100 102
    square.2.stack.3d.bottom.fill @square.2.layers.3d.bottom.filled 0 0 100 102
    square.2.stack.3d.bottom.filled @square.2.layers.3d.bottom.filled 0 0 100 102
    square.2.stack.3d.top.fill @square.2.layers.3d.top.filled 0 0 100 102
    square.2.stack.3d.top.filled @square.2.layers.3d.top.filled 0 0 100 102
    square.3.layers.3d M 50 4 L 92 24 Q 98 28 92 32 L 54 51 Q 50 53 46 51 L 8 32 Q 2 28 8 24 Z s M 8 50 Q 2 54 8 58 L 46 77 Q 50 79 54 77 L 92 58 Q 98 54 92 50 M 8 76 Q 2 80 8 84 L 46 103 Q 50 105 54 103 L 92 84 Q 98 80 92 76 s
    square.3.layers.3d.bottom.filled @square.3.layers.3d 0 0 100 108 M 8 76 Q 2 80 8 84 L 46 103 Q 50 105 54 103 L 92 84 Q 98 80 92 76 L 56 92 Q 50 94 44 92 Z f
    square.3.layers.3d.middle.filled @square.3.layers.3d 0 0 100 108 M 8 50 Q 2 54 8 58 L 46 77 Q 50 79 54 77 L 92 58 Q 98 54 92 50 L 56 66 Q 50 68 44 66 Z f
    square.3.layers.3d.slash @square.3.layers.3d 1 0 100 108 M 8 10 L 96 98 z 3 M 8 10 L 96 98 s
    square.3.layers.3d.top.filled @square.3.layers.3d 0 0 100 108 M 50 4 L 92 24 Q 98 28 92 32 L 54 51 Q 50 53 46 51 L 8 32 Q 2 28 8 24 Z f
    square.3.stack.3d @square.3.layers.3d 0 0 100 108
    square.3.stack.3d.bottom.fill @square.3.layers.3d.bottom.filled 0 0 100 108
    square.3.stack.3d.bottom.filled @square.3.layers.3d.bottom.filled 0 0 100 108
    square.3.stack.3d.middle.fill @square.3.layers.3d.middle.filled 0 0 100 108
    square.3.stack.3d.middle.filled @square.3.layers.3d.middle.filled 0 0 100 108
    square.3.stack.3d.slash @square.3.layers.3d.slash 0 0 102 108
    square.3.stack.3d.top.fill @square.3.layers.3d.top.filled 0 0 100 108
    square.3.stack.3d.top.filled @square.3.layers.3d.top.filled 0 0 100 108
    square.and.arrow.down M 27 32 H 18 Q 4.5 32 4.5 45 V 87 Q 4.5 100 18 100 H 69 Q 82.5 100 82.5 87 V 45 Q 82.5 32 69 32 H 60 s M 43.5 4 V 68 M 25 50 L 43.5 69 L 62 50 s
    square.and.arrow.down.fill M 18 28 Q 4.5 28 4.5 41 V 87 Q 4.5 100 18 100 H 69 Q 82.5 100 82.5 87 V 41 Q 82.5 28 69 28 Z g 8 M 43.5 20 V 66 M 25 48 L 43.5 67 L 62 48 k 1 M 43.5 4 V 22 s
    square.and.arrow.down.on.square @square.and.arrow.down 0 0 87 104 M 28 121 H 92 Q 103 121 103 110 V 48 s
    square.and.arrow.up M 27 39 H 18 Q 4.5 39 4.5 52 V 93 Q 4.5 106.5 18 106.5 H 69 Q 82.5 106.5 82.5 93 V 52 Q 82.5 39 69 39 H 60 s M 43.5 68 V 5 M 25 23 L 43.5 4.5 L 62 23 s
    square.and.arrow.up.fill M 34 35 H 18 Q 4.5 35 4.5 48 V 93 Q 4.5 106.5 18 106.5 H 69 Q 82.5 106.5 82.5 93 V 48 Q 82.5 35 69 35 H 53 V 68 C 53 80 34 80 34 68 Z g 8 M 43.5 68 V 5 M 25 23 L 43.5 4.5 L 62 23 s
    square.and.arrow.up.on.square @square.and.arrow.up 0 0 87 110 M 28 127 H 92 Q 103 127 103 116 V 54 s
    square.and.line.vertical.and.square R 4 20 52 62 10 s R 95 20 52 62 10 s M 75.5 4 V 98 s
    square.and.line.vertical.and.square.fill @square.and.line.vertical.and.square.filled 0 0 151 102
    square.and.line.vertical.and.square.filled =square.filled.and.line.vertical.and.square |
    square.and.pencil M 58 14 H 20 Q 4.5 14 4.5 30 V 78 Q 4.5 93.5 20 93.5 H 68 Q 84 93.5 84 78 V 42 s M 38 60 L 42 46 L 82 6 L 91 15 L 51 55 Z t
    square.bottomhalf.fill @square.bottomhalf.filled 0 0 90 90
    square.bottomhalf.filled R 4 4 82 83 14 s M 4 45.5 V 73 Q 4 87 18 87 H 72 Q 86 87 86 73 V 45.5 Z f
    square.bottomthird.inset.filled @inset.filled.bottomthird.square 0 0 90 90
    square.dashed M 4 22 V 16 Q 4 4 16 4 H 22 M 36 4 H 54 M 68 4 H 74 Q 86 4 86 16 V 22 M 86 36 V 54 M 86 68 V 74 Q 86 86 74 86 H 68 M 54 86 H 36 M 22 86 H 16 Q 4 86 4 74 V 68 M 4 54 V 36 s $ 22 22 46 46
    square.dashed.inset.fill @inset.filled.square.dashed 0 0 90 90
    square.dashed.inset.filled @inset.filled.square.dashed 0 0 90 90
    square.fill.and.line.vertical.and.square @square.filled.and.line.vertical.and.square 0 0 151 102
    square.fill.and.line.vertical.and.square.fill R 4 20 52 62 10 g 8 R 95 20 52 62 10 g 8 M 75.5 4 V 98 s
    square.fill.and.line.vertical.square.fill @square.fill.and.line.vertical.and.square.fill 0 0 151 102
    square.fill.on.circle.fill O 42 42 42 f R 38 36 73 72 16 h g 1
    square.fill.on.square @square.fill.on.square.back 0 0 103 102 $ 44 44 46 44
    square.fill.on.square.back M 28 74 H 17 Q 4 74 4 61 V 17 Q 4 4 17 4 H 61 Q 74 4 74 17 V 26 s R 34 34 65 64 13 g 8
    square.fill.on.square.fill M 24 70 H 17 Q 4 70 4 57 V 17 Q 4 4 17 4 H 61 Q 74 4 74 16 H 46 Q 24 18 24 40 Z g 8 R 38 38 61 60 13 g 8 $ 46 46 46 44
    square.fill.text.grid.1x2 R 0 0 34 36 7 f R 0 48 34 36 7 f M 50 8 H 94 M 50 26 H 82 M 50 56 H 94 M 50 74 H 82 s
    square.filled.and.line.vertical.and.square R 4 20 52 62 10 g 8 R 95 20 52 62 10 s M 75.5 4 V 98 s
    square.filled.on.square @square.fill.on.square.back 0 0 103 102
    square.grid.2x2 R 4 4 33 33 7 s R 53 4 33 33 7 s R 4 53 33 33 7 s R 53 53 33 33 7 s
    square.grid.3x1.below.line.grid.1x2 M 4 4 H 101 M 4 24 H 101 s R 4 44 22 54 6 s R 41 44 22 54 6 s R 78 44 22 54 6 s
    square.grid.3x1.fill.below.line.grid.1x2 @square.grid.3x1.below.line.grid.1x2.fill 0 0 105 102
    square.grid.3x2 R 4 4 22 22 4 s R 44 4 22 22 4 s R 84 4 22 22 4 s R 4 46 22 22 4 s R 44 46 22 22 4 s R 84 46 22 22 4 s
    square.grid.3x3 R 4 4 18 18 4 s R 39 4 18 18 4 s R 74 4 18 18 4 s R 4 38 18 18 4 s R 39 38 18 18 4 s R 74 38 18 18 4 s R 4 72 18 18 4 s R 39 72 18 18 4 s R 74 72 18 18 4 s
    square.grid.3x3.bottomleft.fill @square.grid.3x3.bottomleft.filled 0 0 96 94
    square.grid.3x3.bottomleft.filled @square.grid.3x3 0 0 96 94 R 4 72 18 18 4 f
    square.grid.3x3.bottommiddle.fill @square.grid.3x3.bottommiddle.filled 0 0 96 94
    square.grid.3x3.bottommiddle.filled @square.grid.3x3 0 0 96 94 R 39 72 18 18 4 f
    square.grid.3x3.bottomright.fill @square.grid.3x3.bottomright.filled 0 0 96 94
    square.grid.3x3.bottomright.filled @square.grid.3x3 0 0 96 94 R 74 72 18 18 4 f
    square.grid.3x3.fill.square @square.grid.3x3.square 0 0 90 90
    square.grid.3x3.middle.fill @square.grid.3x3.middle.filled 0 0 96 94
    square.grid.3x3.middle.filled @square.grid.3x3 0 0 96 94 R 39 38 18 18 4 f
    square.grid.3x3.middleleft.fill @square.grid.3x3.middleleft.filled 0 0 96 94
    square.grid.3x3.middleleft.filled @square.grid.3x3 0 0 96 94 R 4 38 18 18 4 f
    square.grid.3x3.middleright.fill @square.grid.3x3.middleright.filled 0 0 96 94
    square.grid.3x3.middleright.filled @square.grid.3x3 0 0 96 94 R 74 38 18 18 4 f
    square.grid.3x3.topleft.fill @square.grid.3x3.topleft.filled 0 0 96 94
    square.grid.3x3.topleft.filled @square.grid.3x3 0 0 96 94 R 4 4 18 18 4 f
    square.grid.3x3.topmiddle.fill @square.grid.3x3.topmiddle.filled 0 0 96 94
    square.grid.3x3.topmiddle.filled @square.grid.3x3 0 0 96 94 R 39 4 18 18 4 f
    square.grid.3x3.topright.fill @square.grid.3x3.topright.filled 0 0 96 94
    square.grid.3x3.topright.filled @square.grid.3x3 0 0 96 94 R 74 4 18 18 4 f
    square.grid.4x3.fill R 0 0 22 20 4 R 0 28 22 20 4 R 0 56 22 20 4 R 27 0 22 20 4 R 27 28 22 20 4 R 27 56 22 20 4 R 54 0 22 20 4 R 54 28 22 20 4 R 54 56 22 20 4 R 81 0 22 20 4 R 81 28 22 20 4 R 81 56 22 20 4 f
    square.inset.filled @inset.filled.square 0 0 90 90
    square.leadingthird.inset.filled @inset.filled.leadingthird.square 0 0 90 90
    square.lefthalf.fill @square.lefthalf.filled 0 0 90 90
    square.lefthalf.filled R 4 4 82 83 14 s M 45 4 H 18 Q 4 4 4 18 V 73 Q 4 87 18 87 H 45 Z f
    square.leftthird.inset.filled @inset.filled.leftthird.square 0 0 90 90
    square.on.circle O 40 40 36 s R 36 36 66 66 13 h s
    square.on.square M 28 74 H 17 Q 4 74 4 61 V 17 Q 4 4 17 4 H 61 Q 74 4 74 17 V 28 s R 32 32 67 66 13 h s $ 45 45 41 40
    square.on.square.dashed M 28 74 H 17 Q 4 74 4 61 V 17 Q 4 4 17 4 H 61 Q 74 4 74 17 V 28 M 32 52 V 45 Q 32 32 45 32 H 52 M 62 32 H 69 M 80 32 H 86 Q 99 32 99 45 V 52 M 99 62 V 69 M 99 80 V 85 Q 99 98 86 98 H 80 M 69 98 H 62 M 52 98 H 45 Q 32 98 32 85 V 80 M 32 69 V 62 s
    square.on.square.intersection.dashed @square.on.square.dashed 0 0 103 102
    square.righthalf.fill @square.righthalf.filled 0 0 90 90
    square.righthalf.filled R 4 4 82 83 14 s M 45 4 H 72 Q 86 4 86 18 V 73 Q 86 87 72 87 H 45 Z f
    square.rightthird.inset.filled @inset.filled.rightthird.square 0 0 90 90
    square.split.1x2 R 4 4 82 82 14 s M 4 45 H 86 s
    square.split.2x1 R 4 4 82 82 14 s M 45 4 V 86 s
    square.split.2x2 R 4 4 82 82 14 s M 45 4 V 86 M 4 45 H 86 s
    square.split.bottomrightquarter R 4 4 82 82 14 s M 86 45 H 45 V 86 s
    square.split.diagonal R 4 4 82 82 14 s M 8 82 L 82 8 s
    square.split.diagonal.2x2 R 4 4 82 82 14 s M 8 82 L 82 8 M 8 8 L 82 82 s
    square.stack R 4 37 78 72 13 s M 11 21 H 75 M 19 5 H 67 s $ 20 50 46 46
    square.stack.3d.down.dottedline @square.stack.3d.forward.dottedline 0 0 108 100
    square.stack.3d.down.right R 4 4 62 68 11 s M 78 18 V 72 Q 78 84 66 84 H 18 M 91 34 V 92 Q 91 106 79 106 H 34 s
    square.stack.3d.forward.dottedline @square.stack.3d.up 0 0 100 100
    square.stack.3d.up M 50 4 L 92 24 Q 98 28 92 32 L 54 51 Q 50 53 46 51 L 8 32 Q 2 28 8 24 Z s M 8 50 Q 2 54 8 58 L 46 77 Q 50 79 54 77 L 92 58 Q 98 54 92 50 M 8 76 Q 2 80 8 84 L 46 103 Q 50 105 54 103 L 92 84 Q 98 80 92 76 s
    square.stack.3d.up.badge.a @square.stack.3d.up.badge.automatic 0 0 124 113
    square.stack.3d.up.badge.a.fill @square.stack.3d.up.badge.automatic.fill 0 0 123 113
    square.stack.3d.up.fill M 50 4 L 92 24 Q 98 28 92 32 L 54 51 Q 50 53 46 51 L 8 32 Q 2 28 8 24 Z g 8 #2 M 12 48 L 8 50 Q 2 54 8 58 L 46 77 Q 50 79 54 77 L 92 58 Q 98 54 92 50 L 88 48 L 57 63 Q 50 66 43 63 Z g 4 #3 M 12 74 L 8 76 Q 2 80 8 84 L 46 103 Q 50 105 54 103 L 92 84 Q 98 80 92 76 L 88 74 L 57 89 Q 50 92 43 89 Z g 4
    square.tophalf.fill @square.tophalf.filled 0 0 90 90
    square.tophalf.filled R 4 4 82 83 14 s M 4 45.5 V 18 Q 4 4 18 4 H 72 Q 86 4 86 18 V 45.5 Z f
    square.topthird.inset.filled @inset.filled.topthird.square 0 0 90 90
    square.trailingthird.inset.filled @inset.filled.trailingthird.square 0 0 90 90
    squares.leading.rectangle R 4 4 107 82 14 s R 16 16 22 22 4 s R 16 52 22 22 4 s M 54 4 V 86 s
    squareshape M 4 4 H 86 V 86 H 4 Z s
    squareshape.controlhandles.on.squareshape.controlhandles @square.on.square 0 0 103 102
    squareshape.dashed.squareshape @squareshape.dotted.squareshape 0 0 90 90
    squareshape.dotted.split.2x2 @squareshape.split.2x2.dotted.inside.and.outside 0 0 90 90
    squareshape.split.2x2 M 4 4 H 86 V 86 H 4 Z M 45 4 V 86 M 4 45 H 86 s
    squareshape.split.2x2.dotted @squareshape.split.2x2.dotted.inside 0 0 90 90
    squareshape.squareshape.dashed @squareshape.squareshape.dotted 0 0 90 90
    squareshape.squareshape.dotted M 22 22 H 68 V 68 H 22 Z s M 4 4 H 12 M 24 4 H 32 M 41 4 H 49 M 58 4 H 66 M 78 4 H 86 V 12 M 86 24 V 32 M 86 41 V 49 M 86 58 V 66 M 86 78 V 86 H 78 M 66 86 H 58 M 49 86 H 41 M 32 86 H 24 M 12 86 H 4 V 78 M 4 66 V 58 M 4 49 V 41 M 4 32 V 24 M 4 12 V 4 s
    star M 54.5 6 L 68 39.5 L 104 42 L 76.5 65 L 85.5 100 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z s
    star.leadinghalf.fill @star.leadinghalf.filled 0 0 108 104
    star.leadinghalf.filled =star.lefthalf.fill
    star.lefthalf.fill M 54.5 6 L 68 39.5 L 104 42 L 76.5 65 L 85.5 100 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z s M 54.5 6 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z f
    staroflife M 40 4 H 62 V 32 L 86 18 L 97 37 L 73 51 L 97 65 L 86 84 L 62 70 V 98 H 40 V 70 L 16 84 L 5 65 L 29 51 L 5 37 L 16 18 L 40 32 Z s
    steeringwheel O 50 50 46 s O 50 54 10 s M 7 42 C 32 32 68 32 93 42 M 40 58 L 12 66 M 60 58 L 88 66 M 50 64 V 94 s
    steeringwheel.and.lock @steeringwheel.badge.lock 0 0 110 100
    sterlingsign T£ 0 0 70 f
    sterlingsign.arrow.circlepath @sterlingsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    stethoscope M 26 8 H 12 Q 8 8 8 12 C 8 40 20 58 42 58 C 64 58 76 40 76 12 Q 76 8 72 8 H 58 M 42 58 V 72 C 42 92 56 102 74 102 C 94 102 106 92 106 76 V 58 s O 106 44 13 s
    stop R 4 4 72 72 13 s
    stopwatch O 50 62 44 s M 38 4 H 62 M 50 5 V 16 s M 50 38 V 64 t M 88 20 L 94 26 s
    storefront M 14 4 H 98 L 108 30 C 108 46 84 46 82 32 C 80 46 58 46 56 32 C 54 46 32 46 30 32 C 28 46 4 46 4 30 Z s M 14 46 V 92 Q 14 103 25 103 H 87 Q 98 103 98 92 V 46 s R 28 60 26 24 4 s M 68 102 V 62 H 84 V 102 s
    stove R 4 4 88 88 13 s M 5 26 H 91 s R 20 40 56 38 7 s O 20 15 3.6 f O 34 15 3.6 f O 62 15 3.6 f O 76 15 3.6 f
    strikethrough M 62 18 C 58 8 50 4 40 4 C 28 4 18 10 18 20 C 18 30 28 33 42 36 M 62 48 C 64 60 54 68 40 68 C 28 68 20 64 16 54 M 4 36 H 77 s
    stroller M 52 50 V 4 C 76 4 97 24 97 50 H 20 L 10 24 H 4 M 22 52 C 24 72 36 82 56 82 C 78 82 94 70 97 52 s O 34 94 8 s O 80 94 8 s
    suit.club O 48 25 20 s O 24 58 20 s O 72 58 20 s M 48 50 C 48 78 42 90 34 95 H 62 C 54 90 48 78 48 50 s
    suit.diamond M 40 4 L 76 52 L 40 100 L 4 52 Z s
    suit.heart =heart
    suit.spade M 48 4 C 30 30 4 40 4 62 C 4 82 32 86 44 70 C 42 84 38 92 30 96 H 66 C 58 92 54 84 52 70 C 64 86 92 82 92 62 C 92 40 66 30 48 4 Z s
    suitcase R 4 22 101 70 13 s M 36 22 V 14 Q 36 4 46 4 H 63 Q 73 4 73 14 V 22 M 26 22 V 92 M 83 22 V 92 s
    suitcase.cart M 4 4 H 14 L 30 92 H 110 s O 42 106 8 s O 98 106 8 s R 42 28 62 50 9 s M 60 28 V 16 H 86 V 28 s
    suitcase.rolling R 4 34 69 78 12 s M 24 34 V 4 H 53 V 34 M 26 52 V 94 M 51 52 V 94 s O 18 122 7 f O 59 122 7 f
    sum M 50 16 V 4 H 5 L 33 45 L 5 86 H 52 V 74 s
    sun.and.horizon =sun.horizon
    sun.and.horizon.circle @sun.horizon.circle 0 0 100 100
    sun.and.horizon.circle.fill @sun.horizon.circle.fill 0 0 100 100
    sun.and.horizon.fill @sun.horizon.fill 0 0 125 80
    sun.dust @sun.max 0 0 113 86 O 24 96 4.5 f O 48 96 4.5 f O 72 96 4.5 f O 96 96 4.5 f O 36 112 4.5 f O 60 112 4.5 f O 84 112 4.5 f
    sun.haze @sun.max 0 0 106 70 M 10 86 H 96 M 24 102 H 82 s
    sun.horizon M 30 52 C 30 34 42 22 62.5 22 C 83 22 95 34 95 52 s M 4 52 H 16 M 109 52 H 121 M 62.5 4 V 8 M 22 14 L 28 20 M 103 14 L 97 20 M 4 76 H 121 s M 26 64 H 99 t
    sun.max O 53 53 21 s M 53 14 53 4 M 80.6 25.4 87.6 18.4 M 92 53 102 53 M 80.6 80.6 87.6 87.6 M 53 92 53 102 M 25.4 80.6 18.4 87.6 M 14 53 4 53 M 25.4 25.4 18.4 18.4 s
    sun.max.fill O 53 53 21 g 8 M 53 14 53 4 M 80.6 25.4 87.6 18.4 M 92 53 102 53 M 80.6 80.6 87.6 87.6 M 53 92 53 102 M 25.4 80.6 18.4 87.6 M 14 53 4 53 M 25.4 25.4 18.4 18.4 s
    sun.min O 53 53 21 s O 53 11 5 O 82.7 23.3 5 O 95 53 5 O 82.7 82.7 5 O 53 95 5 O 23.3 82.7 5 O 11 53 5 O 23.3 23.3 5 f
    sun.rain @sun.max 0 0 113 86 M 32 92 L 26 112 M 60 92 L 54 112 M 88 92 L 82 112 s
    sun.snow @sun.max 0 0 113 86 @snowflake 38 84 36 37
    sunglasses M 4 8 H 150 M 14 10 C 14 40 20 52 40 52 C 60 52 64 38 68 20 H 86 C 90 38 94 52 114 52 C 134 52 140 40 140 10 s
    sunrise M 30 78 C 30 62 42 50 62.5 50 C 83 50 95 62 95 78 s M 4 78 H 16 M 109 78 H 121 M 18 34 L 26 42 M 107 34 L 99 42 M 16 98 H 109 M 62.5 36 V 6 M 46 20 L 62.5 4 L 79 20 s
    sunset M 30 78 C 30 62 42 50 62.5 50 C 83 50 95 62 95 78 s M 4 78 H 16 M 109 78 H 121 M 18 34 L 26 42 M 107 34 L 99 42 M 16 98 H 109 M 62.5 4 V 34 M 46 20 L 62.5 36 L 79 20 s
    swatchpalette M 4 16 Q 4 4 16 4 H 36 Q 48 4 48 16 V 86 C 48 116 4 116 4 86 Z M 48 32 L 62 18 Q 70 10 78 18 L 92 32 Q 100 40 92 48 L 42 102 M 88 52 H 94 Q 106 52 106 64 V 96 Q 106 109 94 109 H 30 s O 26 88 5 f
    swedishkronasign Tkr 0 0 70 f
    swedishkronasign.arrow.circlepath @swedishkronasign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    swift M 4 14 C 26 20 44 30 56 46 C 64 26 84 8 106 4 C 92 22 86 42 84 60 L 102 74 L 80 76 C 66 94 44 94 30 80 C 42 80 48 76 50 68 C 42 44 24 26 4 14 Z g 4
    switch.2 R 4 4 85 36 18 s R 4 52 85 36 18 s O 24 22 9 f O 69 70 9 f
    switch.programmable R 4 4 60 92 12 s R 22 20 24 42 4 t
    syringe M 74 4 L 104 34 M 90 20 L 78 32 M 56 26 L 84 54 L 42 96 Q 36 102 28 98 L 14 84 Q 10 76 16 68 L 56 28 M 48 18 L 92 62 M 20 92 L 4 107 M 44 44 L 54 54 M 32 56 L 42 66 s
    t.bubble @character.bubble 0 0 108 101
    t.bubble.ar @character.bubble.ar 0 0 108 101
    t.bubble.fill @character.bubble.fill 0 0 108 101
    t.bubble.fill.ar @character.bubble.fill.ar 0 0 108 101
    t.bubble.fill.he @character.bubble.fill.he 0 0 108 101
    t.bubble.he @character.bubble.he 0 0 108 101
    table R 4 4 107 82 14 s M 4 28 H 111 M 4 48 H 111 M 4 67 H 111 M 39 28 V 86 s
    table.badge.more @tablecells.badge.ellipsis 0 0 136 95
    table.badge.more.fill @tablecells.fill.badge.ellipsis 0 0 140 95
    table.fill @tablecells.fill 0 0 115 90
    table.furniture M 4 4 H 120 V 20 H 4 Z M 14 20 V 86 M 110 20 V 86 s
    tablecells R 4 4 107 82 14 s M 4 31 H 111 M 4 59 H 111 M 39 4 V 86 M 76 4 V 86 s
    tablecells.badge.ellipsis.fill @tablecells.fill.badge.ellipsis 0 0 140 95
    tag M 5 15 Q 5 5 15 5 H 46 Q 52 5 56 9 L 101 54 Q 108 61 101 68 L 68 102 Q 61 109 54 102 L 9 57 Q 5 53 5 47 Z s O 29 29 7.5 f $ 40 40 40 40
    takeoutbag.and.cup.and.straw M 4 30 H 66 V 102 Q 66 110 58 110 H 12 Q 4 110 4 102 Z M 20 30 V 22 C 20 2 50 2 50 22 V 30 M 78 50 H 119 L 113 110 H 82 L 78 50 M 74 50 H 119 M 98 50 L 104 22 H 114 s
    target O 50 50 46 s O 50 50 27 s O 50 50 9 f
    teddybear O 52 40 27 s O 24 18 13 s O 80 18 13 s E 52 48 10 8 s O 42 34 3 f O 62 34 3 f M 32 62 C 16 74 18 100 34 110 C 46 120 58 120 70 110 C 86 100 88 74 72 62 s
    teletype M 10 40 C 10 12 30 4 55 4 C 80 4 100 12 100 40 L 84 42 L 78 24 H 32 L 26 42 Z s O 30 58 5 f O 55 58 5 f O 80 58 5 f O 30 78 5 f O 55 78 5 f O 80 78 5 f
    teletype.answer =teletype
    tengesign T₸ 0 0 70 f
    tengesign.arrow.circlepath @tengesign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    tennis.racket E 68 37 28 36 s M 46 62 L 30 74 L 6 98 Q 2 104 8 104 L 14 98 L 36 78 L 42 66 M 54 14 L 90 52 M 46 36 L 78 68 M 84 14 L 48 52 M 94 30 L 62 66 t
    tennisball O 50 50 46 s M 20 16 C 42 36 42 64 20 84 M 80 16 C 58 36 58 64 80 84 s
    tent M 73 10 L 138 90 Q 142 96 134 96 H 12 Q 4 96 8 90 L 73 10 M 66 4 L 73 12 L 80 4 M 73 44 L 46 96 M 73 44 L 100 96 s
    tent.2 M 54 14 L 104 90 H 4 Z M 54 46 L 36 90 M 54 46 L 72 90 M 66 20 L 84 6 L 136 90 H 108 s
    terminal @apple.terminal 0 0 115 90
    terminal.fill @apple.terminal.fill 0 0 115 90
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
    text.cursor.ar @character.cursor.ibeam.ar 0 0 133 102
    text.cursor.he @character.cursor.ibeam.he 0 0 103 102
    text.cursor.hi @character.cursor.ibeam.hi 0 0 116 102
    text.cursor.ja @character.cursor.ibeam.ja 0 0 116 102
    text.cursor.ko @character.cursor.ibeam.ko 0 0 116 102
    text.cursor.th @character.cursor.ibeam.th 0 0 105 102
    text.cursor.zh @character.cursor.ibeam.zh 0 0 111 102
    text.document @document 0 0 82 105 M 22 58 H 60 M 22 76 H 60 t
    text.document.fill @document.fill 0 0 82 105 M 22 60 H 60 M 22 78 H 60 j
    text.justify M 4 4 H 95 M 4 29.5 H 95 M 4 55 H 95 M 4 80.5 H 95 s
    text.justify.leading =text.justifyleft
    text.justify.left =text.justifyleft
    text.justify.right M 4 4 H 94 M 4 29.5 H 94 M 4 55 H 94 M 39 80.5 H 94 s
    text.justify.trailing =text.justifyleft |
    text.justifyleft M 4 4 H 95 M 4 29.5 H 95 M 4 55 H 95 M 4 80.5 H 60 s
    text.justifyright @text.justify.right 0 0 98 84
    text.line.first.and.arrowtriangle.forward M 4 10 H 76 M 4 34.5 H 76 M 4 59 H 76 M 4 84 H 60 s M 100 2 L 124 14 L 100 26 Z g 6
    text.magnifyingglass M 4 8 H 56 M 4 30 H 28 M 4 52 H 24 M 4 76 H 34 s O 58 52 22 s M 74 68 L 91 86 s
    text.pad.header R 4 4 89 82 14 s M 4 18 H 93 w 2 M 20 42 H 77 M 20 56 H 77 M 20 70 H 54 t
    text.page R 4 4 74 97 14 s M 20 26 H 62 M 20 44 H 62 M 20 62 H 62 M 20 80 H 44 t $ 20 46 42 42
    text.quote M 5 5 V 80 s M 28 5 H 95 M 28 29.5 H 95 M 28 55 H 95 M 28 80.5 H 70 s
    text.rectangle.page R 4 4 74 97 14 s R 20 22 42 24 5 t M 20 62 H 62 M 20 78 H 46 t
    text.viewfinder @viewfinder 0 0 96 96 M 24 32 H 72 M 24 48 H 72 M 24 64 H 54 t
    text.word.spacing M 4 4 H 94 M 4 30 H 36 M 62 30 H 94 M 4 55 H 36 M 62 55 H 94 M 4 80 H 94 s
    textbox @character.textbox 0 0 120 90
    textbox.ar @character.textbox.ar 0 0 120 90
    textbox.he @character.textbox.he 0 0 120 90
    textbox.hi @character.textbox.hi 0 0 120 90
    textbox.ja @character.textbox.ja 0 0 120 90
    textbox.ko @character.textbox.ko 0 0 120 90
    textbox.th @character.textbox.th 0 0 120 90
    textbox.zh @character.textbox.zh 0 0 120 90
    textformat M 4 68 L 30 4 L 56 68 M 13 46 H 47 s O 84 48 20 s M 104 28 V 68 s
    textformat.12 @textformat.numbers 0 0 92 72
    textformat.12.ar @textformat.numbers.ar 0 0 73 71
    textformat.12.hi @textformat.numbers.hi 0 0 92 74
    textformat.12.km @textformat.numbers.km 0 0 109 74
    textformat.12.my @textformat.numbers.my 0 0 81 67
    textformat.123 @numbers 0 0 149 72
    textformat.123.ar @numbers.ar 0 0 138 71
    textformat.123.hi @numbers.hi 0 0 135 76
    textformat.abc =textformat.characters
    textformat.abc.dottedunderline @textformat.characters.dottedunderline 0 0 164 102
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
    thermometer.snowflake @thermometer 36 0 55 112 @snowflake 0 20 42 46
    thermometer.sun @thermometer 30 0 69 126 A 30 50 20 120 300 s M 4 50 H 8 M 12 24 L 16 28 M 12 76 L 16 72 s
    ticket M 4 14 Q 4 4 14 4 H 107 Q 117 4 117 14 V 28 C 104 30 104 54 117 56 V 70 Q 117 80 107 80 H 14 Q 4 80 4 70 V 56 C 17 54 17 30 4 28 Z s M 42 12 V 22 M 42 32 V 42 M 42 52 V 62 M 42 70 V 74 t $ 54 24 48 36
    timelapse @circle.dashed 0 0 110 110 O 55 55 30 s M 55 30 V 55 L 74 70 A 55 55 25 40 -90 Z f
    timeline.selection R 4 24 48 42 10 s R 116 24 48 42 10 s M 84 8 V 82 M 72 6 H 96 M 72 84 H 96 s
    timer A 50 50 46 -90 180 s M 50 50 L 26 26 s O 50 50 5 f M 50 4 V 20 s
    toilet M 4 4 H 24 V 50 H 4 Z M 4 50 H 65 C 67 72 58 82 46 86 L 50 114 H 16 L 20 88 C 8 82 4 72 4 50 s
    tornado M 6 8 H 88 M 14 26 H 84 M 26 44 H 76 M 38 62 H 72 M 46 80 H 68 M 54 98 H 62 s
    tortoise M 22 60 C 22 28 44 8 74 8 C 104 8 124 28 126 60 Z s M 16 60 H 130 M 126 44 C 128 28 144 24 154 32 C 164 42 156 58 144 60 C 138 68 130 72 122 72 M 28 62 L 22 78 H 42 L 48 64 M 100 64 L 106 78 H 124 L 120 64 M 20 60 C 12 60 6 64 4 70 M 74 8 V 34 L 54 46 M 74 34 L 94 46 M 54 46 L 44 60 M 94 46 L 104 60 s
    touchid A 54 54 50 -160 -80 t A 54 54 50 -66 20 t A 54 54 38 -200 -20 t M 54 42 C 64 42 68 48 68 58 C 68 74 64 88 56 100 t M 42 58 C 42 48 46 42 54 42 M 42 58 C 42 70 38 80 30 90 t M 54 56 C 55 74 50 90 42 100 t M 16 68 C 16 74 14 78 10 82 t M 80 62 C 80 76 78 88 72 98 t M 94 64 C 94 72 93 80 90 88 t
    train.side.front.car M 4 5 H 74 C 102 5 130 30 130 46 Q 130 58 116 58 H 4 M 4 73 H 130 s M 4 36 H 104 M 46 6 V 36 t M 70 15 H 78 C 86 16 94 22 100 28 H 70 Z t
    train.side.middle.car M 4 5 H 118 V 58 H 4 Z M 4 73 H 118 s M 4 36 H 118 M 42 6 V 36 M 80 6 V 36 t
    train.side.rear.car M 118 5 H 4 V 58 H 118 M 4 73 H 118 s M 4 36 H 118 M 42 6 V 36 M 80 6 V 36 t
    tram R 8 18 73 84 14 s M 30 4 H 59 M 44.5 5 V 18 M 8 66 H 81 s M 18 104 L 6 120 M 71 104 L 83 120 s O 27 84 6 f O 62 84 6 f M 30 30 H 59 t
    tram.fill R 4 14 74 88 16 f M 26 4 H 56 M 41 5 V 16 s M 14 104 L 4 118 M 68 104 L 78 118 s R 13 38 56 30 6 i M 28 26 H 54 j O 23 84 7 i O 59 84 7 i
    tram.fill.tunnel M 6 128 V 56 C 6 24 28 4 56.5 4 C 85 4 107 24 107 56 V 128 s @tram.fill 25 30 63 98
    tram.tunnel.fill @tram.fill.tunnel 0 0 113 131
    translate R 4 4 84 66 13 s M 30 54 L 46 18 L 62 54 M 35 43 H 57 t M 100 36 H 136 Q 150 36 150 50 V 94 Q 150 108 136 108 H 76 Q 62 108 62 94 V 82 s M 88 56 H 132 M 110 48 V 56 M 126 56 C 122 76 106 92 88 98 M 96 68 C 104 84 118 94 132 98 t
    trapezoid.and.line.horizontal M 32 4 H 86 L 110 60 H 8 Z M 4 82 H 114 s
    trapezoid.and.line.horizontal.fill M 32 4 H 86 L 110 60 H 8 Z g 8 M 4 82 H 114 s
    trapezoid.and.line.vertical =trapezoid.and.line.horizontal >
    trash M 4.5 22 H 90.5 s M 32 21 V 13 Q 32 4.5 41 4.5 H 54 Q 63 4.5 63 13 V 21 s M 13 23 L 18 94 Q 19 105.5 30 105.5 H 65 Q 76 105.5 77 94 L 82 23 s M 33 39 L 35 88 M 47.5 39 V 88 M 62 39 L 60 88 t
    trash.fill M 4.5 22 H 90.5 s M 32 21 V 13 Q 32 4.5 41 4.5 H 54 Q 63 4.5 63 13 V 21 s M 13 30 L 18 94 Q 19 105.5 30 105.5 H 65 Q 76 105.5 77 94 L 82 30 Z g 8 M 33 43 L 35 88 M 47.5 43 V 88 M 62 43 L 60 88 j
    tray M 4.5 45 L 17 14 Q 21 4.5 31 4.5 H 84 Q 94 4.5 98 14 L 110.5 45 V 66 Q 110.5 79.5 97 79.5 H 18 Q 4.5 79.5 4.5 66 Z s M 4.5 45 H 36 Q 41 45 42 50 C 45 61 70 61 73 50 Q 74 45 79 45 H 110.5 s
    tray.2 M 4.5 34 L 17 12 Q 21 4.5 31 4.5 H 84 Q 94 4.5 98 12 L 110.5 34 V 40 Q 110.5 50 100 50 H 15 Q 4.5 50 4.5 40 Z s M 4.5 32 H 38 C 42 44 73 44 77 32 H 110.5 s M 4.5 76 H 38 C 42 88 73 88 77 76 H 110.5 V 96 Q 110.5 107 99 107 H 16 Q 4.5 107 4.5 96 Z s
    tray.and.arrow.down M 32 54 H 28 Q 20 54 16 62 L 4.5 82 V 98 Q 4.5 111 18 111 H 97 Q 110.5 111 110.5 98 V 82 L 99 62 Q 95 54 87 54 H 83 M 4.5 80 H 36 Q 41 80 42 85 C 45 96 70 96 73 85 Q 74 80 79 80 H 110.5 s M 57.5 4 V 66 M 38 48 L 57.5 67 L 77 48 s
    tray.and.arrow.up M 32 54 H 28 Q 20 54 16 62 L 4.5 82 V 98 Q 4.5 111 18 111 H 97 Q 110.5 111 110.5 98 V 82 L 99 62 Q 95 54 87 54 H 83 M 4.5 80 H 36 Q 41 80 42 85 C 45 96 70 96 73 85 Q 74 80 79 80 H 110.5 s M 57.5 66 V 5 M 38 23 L 57.5 4.5 L 77 23 s
    tray.full @tray 0 0 115 83 M 33 18 H 82 M 28 31 H 87 t
    tree M 63 124 V 62 M 63 98 L 42 78 M 63 88 L 84 68 s M 44 100 C 16 104 2 82 10 64 C 0 46 14 28 32 30 C 38 6 74 -4 90 24 C 114 22 130 44 118 64 C 128 86 108 104 82 100 s
    triangle M 43.7 18 Q 51.5 4 59.3 18 L 91.2 75 Q 99 89 83 89 L 20 89 Q 4 89 11.8 75 Z s
    triangle.inset.filled @inset.filled.triangle 0 0 102 93
    triangle.lefthalf.fill @triangle.lefthalf.filled 0 0 102 92
    triangle.lefthalf.filled @triangle 0 0 102 92 M 51 5 L 6 84 Q 8 88 12 88 H 51 Z f
    triangle.righthalf.fill @triangle.righthalf.filled 0 0 102 92
    triangle.righthalf.filled =triangle.lefthalf.filled |
    trophy M 24 4 H 71 V 34 C 71 54 62 64 47.5 64 C 33 64 24 54 24 34 Z s M 24 14 H 5 C 5 32 12 44 28 46 M 71 14 H 90 C 90 32 83 44 67 46 M 47.5 64 V 86 M 30 86 H 65 M 22 103 H 73 L 66 88 M 22 103 L 29 88 s
    trophy.fill M 24 4 H 71 V 34 C 71 54 62 64 47.5 64 C 33 64 24 54 24 34 Z g 8 M 24 14 H 5 C 5 32 12 44 28 46 M 71 14 H 90 C 90 32 83 44 67 46 M 47.5 64 V 86 s M 30 86 H 65 L 73 103 H 22 Z g 6
    tropicalstorm O 31 51 14 f M 8 51 C 8 20 30 4 58 4 C 48 10 44 16 44 24 M 54 51 C 54 82 32 98 4 98 C 14 92 18 86 18 78 s
    truck.box M 90 78 H 52 M 22 78 H 14 Q 4.5 78 4.5 68 V 16 Q 4.5 4.5 16 4.5 H 78 Q 90 4.5 90 16 V 78 M 90 28 H 110 Q 117 28 121 34 L 134 52 Q 137.5 57 137.5 62 V 68 Q 137.5 78 128 78 H 126 M 92 54 H 136 s O 37 84 15 s O 109 84 15 s
    tsa TTSA 0 0 70 f
    tshirt M 42 5 C 48 18 81 18 87 5 C 102 8 112 12 118 20 L 125 42 L 104 52 L 100 44 V 92 Q 100 102 90 102 H 39 Q 29 102 29 92 V 44 L 25 52 L 4 42 L 11 20 C 17 12 27 8 42 5 Z s
    tugriksign T₮ 0 0 70 f
    tugriksign.arrow.circlepath @tugriksign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    tuningfork M 99 30 L 62 64 C 46 78 28 60 42 44 L 76 8 M 48 58 L 4 99 s
    turkishlirasign T₺ 0 0 70 f
    turkishlirasign.arrow.circlepath @turkishlirasign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    tv R 4 4 114 76 13 s M 38 94 H 84 s $ 30 16 62 52
    tv.and.mediabox R 4 4 131 74 12 s R 30 84 79 16 5 s O 94 92 2.5 f
    tv.inset.filled @inset.filled.tv 0 0 122 98
    tv.music.note @music.note.tv 0 0 122 98
    tv.music.note.fill @music.note.tv.fill 0 0 122 98
    umbrella M 4 54 C 6 28 24 12 48 12 C 72 12 90 28 92 54 C 84 46 76 46 68 54 C 62 46 54 46 48 54 C 42 46 34 46 28 54 C 20 46 12 46 4 54 Z M 48 4 V 12 M 48 56 V 98 C 48 112 28 112 28 98 s
    umbrella.percent @umbrella 0 0 97 107
    underline M 5 4 V 38 C 5 52 14 62 28 62 C 42 62 52 52 52 38 V 4 M 4 83 H 53 s
    video R 4 4 80 73 15 s M 84 34 L 110 13 Q 118 8 118 17 V 64 Q 118 73 110 68 L 84 47 s
    video.and.waveform @video.badge.waveform 0 0 142 96
    video.and.waveform.fill @video.badge.waveform.fill 0 0 145 95
    video.badge.plus.fill @video.fill.badge.plus 0 0 145 94
    video.bubble.left @video.bubble 0 0 108 101
    video.bubble.left.fill @video.bubble.fill 0 0 108 101
    video.doorbell R 4 4 56 104 24 s O 32 32 12 s O 32 84 9 s
    video.fill R 4 4 76 73 15 g 8 M 92 32 L 112 15 Q 118 12 118 18 V 63 Q 118 69 112 66 L 92 49 Z g 6
    videoprojector R 4 12 138 46 10 s O 108 35 15 s M 20 28 H 50 M 20 42 H 50 M 22 60 V 64 M 124 60 V 64 s
    viewfinder M 4 30 V 20 Q 4 4 20 4 H 30 M 66 4 H 76 Q 92 4 92 20 V 30 M 92 66 V 76 Q 92 92 76 92 H 66 M 30 92 H 20 Q 4 92 4 76 V 66 s $ 20 20 56 56
    vision.pro =visionpro
    visionpro M 69 8 C 110 8 134 12 134 38 C 134 62 124 73 108 73 C 92 73 84 56 69 56 C 54 56 46 73 30 73 C 14 73 4 62 4 38 C 4 12 28 8 69 8 Z s
    visionpro.and.arrow.forward @vision.pro.and.arrow.forward 0 0 155 77
    visionpro.and.arrow.forward.fill @vision.pro.and.arrow.forward.fill 0 0 155 77
    visionpro.badge.exclamationmark @vision.pro.badge.exclamationmark 0 0 149 87
    visionpro.badge.exclamationmark.fill @vision.pro.badge.exclamationmark.fill 0 0 149 87
    visionpro.badge.play @vision.pro.badge.play 0 0 149 87
    visionpro.badge.play.fill @vision.pro.badge.play.fill 0 0 149 87
    visionpro.circle @vision.pro.circle 0 0 100 100
    visionpro.circle.fill @vision.pro.circle.fill 0 0 100 100
    visionpro.fill @vision.pro.fill 0 0 138 77
    visionpro.slash @vision.pro.slash 0 0 138 105
    visionpro.slash.circle @vision.pro.slash.circle 0 0 100 100
    visionpro.slash.circle.fill @vision.pro.slash.circle.fill 0 0 100 100
    visionpro.slash.fill @vision.pro.slash.fill 0 0 138 105
    volleyball O 50 50 46 s M 50 50 C 40 30 44 14 58 4 M 50 50 C 72 46 88 52 95 64 M 50 50 C 42 70 28 78 12 76 M 24 14 C 20 36 30 54 42 64 M 78 14 C 60 20 50 34 50 50 t
    wake O 50 50 46 s M 50 24 V 50 H 70 t
    wallet.bifold M 4 30 Q 4 18 16 18 H 100 Q 112 18 112 30 V 83 Q 112 95 100 95 H 16 Q 4 95 4 83 Z M 12 20 L 80 4 Q 90 2 90 12 V 18 M 112 46 H 88 C 74 46 74 68 88 68 H 112 s
    wallet.pass R 4 4 74 97 14 s M 4 54 H 24 C 26 74 56 74 58 54 H 78 M 4 22 H 78 M 4 38 H 78 s
    wand.and.outline =wand.and.rays
    wand.and.rays M 54 42 L 98 86 Q 102 92 97 97 Q 92 102 86 98 L 42 54 Q 38 48 43 43 Q 48 38 54 42 Z M 60 64 L 68 56 s M 44 4 V 22 M 4 44 H 22 M 14 14 L 28 28 M 76 14 L 64 26 M 14 76 L 26 64 t
    wand.and.rays.inverse =wand.and.rays
    wand.and.sparkles M 8 82 L 62 28 L 70 36 L 16 90 Q 12 94 8 90 Q 4 86 8 82 Z M 50 40 L 58 48 s @sparkle.small 56 0 20 20 @sparkle.small 78 40 18 18 @sparkle.small 76 8 20 20 @sparkle.small 34 6 14 14
    wand.and.stars @wand.and.sparkles 0 0 96 96
    wand.and.stars.inverse @wand.and.sparkles.inverse 0 0 96 96
    washer R 4 4 88 94 13 s M 5 26 H 91 s O 48 60 23 s O 20 15 3.6 f O 32 15 3.6 f M 27 62 C 40 54 54 70 69 60 t
    water.waves M 4 12 C 16 4 24 4 36 12 C 46 18 58 18 68 12 C 80 4 88 4 99 12 M 4 38 C 16 30 24 30 36 38 C 46 44 58 44 68 38 C 80 30 88 30 99 38 M 4 64 C 16 56 24 56 36 64 C 46 70 58 70 68 64 C 80 56 88 56 99 64 s
    water.waves.and.arrow.down @water.waves.and.arrow.trianglehead.down 0 0 103 83
    water.waves.and.arrow.down.trianglebadge.exclamationmark @water.waves.and.arrow.trianglehead.down.trianglebadge.exclamationmark 0 0 130 91
    water.waves.and.arrow.up @water.waves.and.arrow.trianglehead.up 0 0 103 83
    wave.3.backward =wave.3.left
    wave.3.forward =wave.3.right
    wave.3.left =wave.3.right |
    wave.3.right %1/3 A -14 58 50 -33 33 w 1.2 %2/3 A -18 58 74 -36 36 w 1.2 %3/3 A -24 58 100 -33 33 w 1.2
    waveform M 4 40 V 62 M 20.5 24 V 78 M 37 4 V 98 M 53 32 V 70 M 69.5 16 V 86 M 86 38 V 64 s
    waveform.and.magnifyingglass @waveform.badge.magnifyingglass 0 0 115 102
    waveform.and.mic @waveform.badge.microphone 0 0 108 107
    waveform.badge.mic @waveform.badge.microphone 0 0 108 107
    waveform.path M 4 56 H 14 C 22 56 22 24 28 24 C 36 24 34 90 42 90 C 52 90 48 4 58 4 C 70 4 64 107 74 107 C 84 107 80 38 88 38 C 96 38 92 56 104 56 H 116 s
    waveform.path.ecg M 4 50 H 22 L 32 26 L 46 92 L 60 8 L 72 66 L 80 50 H 94 s
    web.camera O 39 39 35 s O 39 39 14 s M 39 74 V 92 M 14 94 H 64 s
    widget.small R 4 4 85 85 16 s R 22 22 24 24 6 s M 56 26 H 70 M 56 40 H 70 M 24 64 H 70 t
    wifi %1/3 O 54.5 71 8 f %2/3 M 29 50 C 43 37 66 37 80 50 w 1.1 %3/3 M 6 27 C 33 -3 76 -3 103 27 w 1.1
    wifi.exclamationmark O 24 66 0.1 s M 29 50 C 36 43 43 41 50 40 M 6 27 C 33 -3 76 -3 103 27 w 1.1 M 84 42 V 66 w 1.3 O 84 80 7 f
    wifi.router R 4 58 131 31 10 s M 28 58 V 30 M 111 58 V 30 s O 30 74 4 f O 48 74 4 f A 69.5 42 14 -130 -50 s A 69.5 42 34 -130 -50 s
    wind M 4 30 H 58 C 68 30 74 24 74 17 C 74 9 68 4 60 4 C 52 4 47 9 46 14 M 4 46 H 80 C 90 46 97 40 97 32 C 97 24 91 19 84 19 M 4 62 H 52 C 60 62 66 67 66 74 C 66 80 61 83 55 83 C 50 83 46 80 45 76 s
    wind.snow M 4 24 H 50 C 62 24 64 4 50 4 C 44 4 40 8 40 12 M 4 44 H 76 C 92 44 94 20 78 20 C 70 20 66 24 66 30 s O 14 64 5 f O 38 64 5 f O 62 64 5 f O 26 84 5 f O 50 84 5 f O 74 84 5 f
    window.horizontal R 4 4 107 76 8 s M 57.5 4 V 80 s
    window.shade.closed M 4 4 H 80 V 84 H 4 Z M 4 24 H 80 M 4 44 H 80 M 4 64 H 80 M 42 84 V 100 s
    window.shade.open M 4 4 H 80 V 100 H 4 Z M 4 24 H 80 M 42 24 V 40 s
    window.vertical.closed R 4 4 92 96 8 s M 4 52 H 96 s
    windshield.front.and.fluid @windshield.front.and.spray 0 0 142 98
    windshield.rear.and.fluid @windshield.rear.and.spray 0 0 120 94
    wineglass M 8 4 H 56 C 62 32 54 56 32 56 C 10 56 2 32 8 4 Z s M 32 56 V 100 M 12 102 H 52 M 8 28 H 56 s
    wonsign T₩ 0 0 70 f
    wonsign.arrow.circlepath @wonsign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    wrench =wrench.adjustable
    wrench.adjustable M 104 14 L 84 34 L 74 24 L 96 6 C 76 0 54 14 58 40 L 10 88 C 0 98 16 116 28 106 L 76 58 C 100 62 114 36 104 14 Z s O 19 97 4 f
    wrench.and.screwdriver @wrench.adjustable 20 0 96 98 M 4 12 L 12 4 L 26 14 L 28 24 L 52 48 L 46 54 L 22 30 L 12 28 Z h s M 74 66 L 108 98 C 114 106 104 116 96 110 L 62 78 h s
    wrench.fill @wrench.adjustable.fill 0 0 114 116
    x.squareroot M 4 52 L 16 46 L 34 84 L 52 4 H 102 M 62 34 L 92 74 M 92 34 L 62 74 s
    xbox.logo O 50.5 50.5 46 s M 50 30 C 40 38 24 54 18 82 M 50 30 C 60 38 76 54 82 82 M 24 14 C 34 16 44 22 50 30 C 56 22 66 16 76 14 s
    xmark M 4 4 L 74 75 M 74 4 L 4 75 s
    xmark.bin M 4 14 H 113 M 14 15 L 20 76 Q 21 86 30 86 H 87 Q 96 86 97 76 L 103 15 s M 44 36 L 73 65 M 73 36 L 44 65 t
    xmark.bin.plain M 4 14 H 113 M 14 15 L 20 76 Q 21 86 30 86 H 87 Q 96 86 97 76 L 103 15 s
    xmark.seal M 41.8 12.4 C 47.3 1 64.7 1 70.2 12.4 C 81.3 6.4 95.4 16.6 93.1 29.1 C 105.6 30.7 111 47.3 101.8 56 C 111 64.7 105.6 81.3 93.1 82.9 C 95.4 95.4 81.3 105.6 70.2 99.6 C 64.7 111 47.3 111 41.8 99.6 C 30.7 105.6 16.6 95.4 18.9 82.9 C 6.4 81.3 1 64.7 10.2 56 C 1 47.3 6.4 30.7 18.9 29.1 C 16.6 16.6 30.7 6.4 41.8 12.4 Z s M 40 40 L 72 72 M 72 40 L 40 72 s
    yensign T¥ 0 0 70 f
    yensign.arrow.circlepath @yensign.arrow.trianglehead.counterclockwise.rotate.90 0 0 109 100
    zipper.page R 4 4 74 104 14 s M 36 5 V 14 M 46 14 V 23 M 36 23 V 32 M 46 32 V 41 M 36 41 V 50 s R 32 60 18 24 6 t
    zl.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TZL 56.5 45 34 f
    zl.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TZL 57.5 47 36 f
    zl.rectangle.roundedtop.fill @zl.button.roundedtop.horizontal.fill 0 0 113 85
    zr.button.roundedtop.horizontal M 12 81 H 101 Q 109 81 109 73 V 45 C 109 17 90 4 56.5 4 C 23 4 4 17 4 45 V 73 Q 4 81 12 81 Z s TZR 56.5 45 34 f
    zr.rectangle.roundedtop M 10 86 H 105 Q 111 86 111 80 V 26 Q 111 4 89 4 H 26 Q 4 4 4 26 V 80 Q 4 86 10 86 Z s TZR 57.5 47 36 f
    zr.rectangle.roundedtop.fill @zr.button.roundedtop.horizontal.fill 0 0 113 85
    zzz M 4 62 H 30 L 4 98 H 30 M 38 34 H 58 L 38 62 H 58 M 64 4 H 79 L 64 26 H 79 s
    """

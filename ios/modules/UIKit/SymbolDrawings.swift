import CoreGraphics

// Symbols of our own, for the names that apps use most. They stand for the same things as Apple's and aren't copies of them.
//
// A drawing is in hundredths of the letter's size, from the top left of the room that Apple's ink takes, as SymbolSizes.swift has it:
//   M x y, L x y, Q x y x y, C x y x y x y, Z    a path, as in SVG
//   O x y r, E x y rx ry, R x y w h r            a circle, an oval, a rounded rectangle
//   A x y r from to                              a part of a circle, in degrees, clockwise
//   s                                            stroked, by the weight of the letters; `t` three quarters as thick
//   f, g w                                       filled, or filled and grown by half of w, with round corners
//   x, y                                         taken out of what is there: filled, stroked

nonisolated let symbolDrawings: [String: String] = [
    "envelope": "R 4.5 4.5 109 76 14 s M 9 11 L 51 47 Q 59 53.5 67 47 L 109 11 s",
    "envelope.fill": "R 0 0 118 85 16 f M 3 9 L 50 48 Q 59 55.5 68 48 L 115 9 y",
    "checkmark": "M 4.5 49 L 29 79 L 79.5 5 s",
    "doc.on.doc": "M 13 38 L 36 38 L 60 62 L 60 110 Q 60 119.5 50.5 119.5 L 14 119.5 Q 4.5 119.5 4.5 110 L 4.5 47 Q 4.5 38 14 38 Z s M 36 38 L 36 56 Q 36 62 42 62 L 60 62 t M 38 28 L 38 14 Q 38 4.5 47.5 4.5 L 70 4.5 L 95.5 30 L 95.5 77 Q 95.5 86.5 86 86.5 L 70 86.5 s M 70 5 L 70 24 Q 70 30 76 30 L 95 30 t",
    "doc.on.clipboard": "R 34 9 66 80 11 f R 52 0 30 18 7 f M 8 28 L 40 28 L 70 58 L 70 124 L 0 124 L 0 28 Z x M 13 38 L 36 38 L 60 62 L 60 110 Q 60 119.5 50.5 119.5 L 14 119.5 Q 4.5 119.5 4.5 110 L 4.5 47 Q 4.5 38 14 38 Z s M 36 38 L 36 56 Q 36 62 42 62 L 60 62 t",
    "scissors": "O 22 20 17 s O 22 76 17 s M 36 30 L 120 82 M 36 66 L 120 14 s",
    "info.circle": "O 50 50 45.5 s O 49 27 6.5 f M 41 44 L 51 44 L 51 73 M 40 73 L 62 73 t",
    "character.cursor.ibeam": "M 4.5 84 L 29.7 18.5 L 55 84 M 13 62 L 46.5 62 s M 65 3 L 95 3 M 80 3 L 80 99 M 65 99 L 95 99 t",
    "rectangle.and.pencil.and.ellipsis": "R 4.5 26.5 114.5 62.5 16 s M 82 76 L 134 14 y M 92 70 L 140 13 y O 28 57.5 6 f O 47 57.5 6 f O 66 57.5 6 f M 84 74 L 89 60 L 126 18 L 134 25 L 97 67 Z g 2 M 134 9 L 141 15 s",
    "translate": "R 3.7 3.7 80.5 61.5 17 t M 26 66 L 26 84 L 48 66 t M 30.5 51 L 44 18 L 57.5 51 M 35 40 L 53 40 t R 61.5 20.5 96 77.5 20 x R 65.5 24.5 88 69.5 17 f M 106 92 L 126 109 L 129 109 L 129 92 Z g 4 M 107.5 37 L 110 43 y M 93 51.5 L 128 51.5 y M 102 57 Q 108 70 127 77 M 119 57 Q 113 70 94 77 y",
    "bold": "M 0 0 L 32 0 C 56 0 58 28 40 34 C 64 39 62 71 33 71 L 0 71 Z f M 15 13 L 30 13 C 41 13 41 29 30 29 L 15 29 Z x M 15 42 L 32 42 C 46 42 46 58 32 58 L 15 58 Z x",
    "pin": "M 16 5 L 60 5 M 24 6 L 27 42 Q 5 54 5 71 L 71 71 Q 71 54 49 42 L 52 6 M 38 72 L 38 110 s",
    "pin.fill": "M 16 5 L 60 5 s M 24 6 L 27 42 Q 5 54 5 71 L 71 71 Q 71 54 49 42 L 52 6 Z g 9 M 38 72 L 38 110 s",
    "square.and.pencil": "M 58 14 L 20 14 Q 4.5 14 4.5 30 L 4.5 78 Q 4.5 93.5 20 93.5 L 68 93.5 Q 84 93.5 84 78 L 84 42 s M 38 60 L 42 46 L 82 6 L 91 15 L 51 55 Z t",
    "book": "M 54.5 18 C 44 6 20 2 4.5 10 L 4.5 78 C 20 70 44 74 54.5 86 C 65 74 89 70 104.5 78 L 104.5 10 C 89 2 65 6 54.5 18 L 54.5 86 s",
    "xmark": "M 4.5 4.5 L 73.5 74.5 M 73.5 4.5 L 4.5 74.5 s",
    "plus": "M 40.5 4.5 L 40.5 76.5 M 4.5 40.5 L 76.5 40.5 s",
    "minus": "M 4.5 5 L 76.5 5 s",
    "star": "M 54.5 6 L 68 39.5 L 104 42 L 76.5 65 L 85.5 100 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39.5 Z s",
    "star.fill": "M 54.5 5 L 68 39 L 104 42 L 76.5 65 L 85.5 100 L 54.5 81 L 23.5 100 L 32.5 65 L 5 42 L 41 39 Z g 9",
    "heart": "M 48.5 85 C 48.5 85 4.5 58 4.5 30 C 4.5 15 14.5 4.5 27 4.5 C 36 4.5 44 9.5 48.5 18 C 53 9.5 61 4.5 70 4.5 C 82.5 4.5 92.5 15 92.5 30 C 92.5 58 48.5 85 48.5 85 Z s",
    "heart.fill": "M 48.5 85 C 48.5 85 4.5 58 4.5 30 C 4.5 15 14.5 4.5 27 4.5 C 36 4.5 44 9.5 48.5 18 C 53 9.5 61 4.5 70 4.5 C 82.5 4.5 92.5 15 92.5 30 C 92.5 58 48.5 85 48.5 85 Z g 9",
    "trash": "M 4.5 22 L 90.5 22 s M 32 21 L 32 13 Q 32 4.5 41 4.5 L 54 4.5 Q 63 4.5 63 13 L 63 21 s M 13 23 L 18 94 Q 19 105.5 30 105.5 L 65 105.5 Q 76 105.5 77 94 L 82 23 s M 33 39 L 35 88 M 47.5 39 L 47.5 88 M 62 39 L 60 88 t",
    "trash.fill": "M 4.5 22 L 90.5 22 s M 32 21 L 32 13 Q 32 4.5 41 4.5 L 54 4.5 Q 63 4.5 63 13 L 63 21 s M 13 31 L 18 94 Q 19 105.5 30 105.5 L 65 105.5 Q 76 105.5 77 94 L 82 31 Z g 8 M 33 43 L 35 88 M 47.5 43 L 47.5 88 M 62 43 L 60 88 y",
    "pencil": "M 5 74 L 10 55 L 58 7 Q 62 3 66 7 L 72 13 Q 76 17 72 21 L 24 69 Z t M 49 16 L 63 30 t",
    "gear": "O 56.5 56.5 42 s O 56.5 56.5 3.5 t M 100.5 56.5 L 107.5 56.5 M 99 67.9 L 105.8 69.7 M 94.6 78.5 L 100.7 82 M 87.6 87.6 L 92.6 92.6 M 78.5 94.6 L 82 100.7 M 67.9 99 L 69.7 105.8 M 56.5 100.5 L 56.5 107.5 M 45.1 99 L 43.3 105.8 M 34.5 94.6 L 31 100.7 M 25.4 87.6 L 20.4 92.6 M 18.4 78.5 L 12.3 82 M 14 67.9 L 7.2 69.7 M 12.5 56.5 L 5.5 56.5 M 14 45.1 L 7.2 43.3 M 18.4 34.5 L 12.3 31 M 25.4 25.4 L 20.4 20.4 M 34.5 18.4 L 31 12.3 M 45.1 14 L 43.3 7.2 M 56.5 12.5 L 56.5 5.5 M 67.9 14 L 69.7 7.2 M 78.5 18.4 L 82 12.3 M 87.6 25.4 L 92.6 20.4 M 94.6 34.5 L 100.7 31 M 99 45.1 L 105.8 43.3 M 61.5 56.5 L 97.5 56.5 M 54 60.8 L 36 92 M 54 52.2 L 36 21 t",
    "magnifyingglass": "O 39 39 34.5 s M 65 66 L 91 92 s",
    "house": "M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 19 42 L 19 86 Q 19 98.5 31 98.5 L 86 98.5 Q 98 98.5 98 86 L 98 42 s M 45 98 L 45 66 Q 45 61 50 61 L 67 61 Q 72 61 72 66 L 72 98 t M 86 9 L 97 9 L 97 32 L 86 24 Z f",
    "house.fill": "M 4.5 50 L 53 8 Q 58.5 3.5 64 8 L 112.5 50 s M 58.5 20 L 98 54 L 98 86 Q 98 98.5 86 98.5 L 31 98.5 Q 19 98.5 19 86 L 19 54 Z g 8 M 46 104 L 46 66 Q 46 62 50 62 L 67 62 Q 71 62 71 66 L 71 104 Z x M 86 9 L 97 9 L 97 32 L 86 24 Z f",
    "person": "E 42.5 24 18 19.5 s M 4.5 76 C 4.5 64 20 55.5 42.5 55.5 C 65 55.5 80.5 64 80.5 76 Q 80.5 86.5 70 86.5 L 15 86.5 Q 4.5 86.5 4.5 76 Z s",
    "person.fill": "E 42.5 23 21 23 f M 5 77 C 5 63 20 54.5 42.5 54.5 C 65 54.5 80 63 80 77 Q 80 86 70 86 L 15 86 Q 5 86 5 77 Z g 9",
    "bell": "M 12 77 Q 4.5 77 4.5 70 C 4.5 64 17 58 17 40 C 17 18 29 8 46 8 C 63 8 75 18 75 40 C 75 58 87.5 64 87.5 70 Q 87.5 77 80 77 Z s M 32 86 Q 34 102 46 102 Q 58 102 60 86 Z f",
    "bell.fill": "M 12 77 Q 4.5 77 4.5 70 C 4.5 64 17 58 17 40 C 17 18 29 8 46 8 C 63 8 75 18 75 40 C 75 58 87.5 64 87.5 70 Q 87.5 77 80 77 Z g 9 M 32 87 Q 34 102 46 102 Q 58 102 60 87 Z f",
    "chevron.right": "M 4.5 4.5 L 43 43 L 4.5 81.5 s", "chevron.left": "M 43.5 4.5 L 5 43 L 43.5 81.5 s", "chevron.up": "M 4.5 44.5 L 42.5 5 L 80.5 44.5 s", "chevron.down": "M 4.5 4.5 L 42.5 44 L 80.5 4.5 s",
    "chevron.forward": "M 4.5 4.5 L 43 43 L 4.5 81.5 s", "chevron.backward": "M 43.5 4.5 L 5 43 L 43.5 81.5 s",
    "chevron.up.chevron.down": "M 4.5 33 L 32.5 5 L 60.5 33 M 4.5 62 L 32.5 90 L 60.5 62 s",
    "arrow.right": "M 4.5 37.5 L 86 37.5 M 53.5 4.5 L 86.5 37.5 L 53.5 70.5 s", "arrow.left": "M 86.5 37.5 L 5 37.5 M 37.5 4.5 L 4.5 37.5 L 37.5 70.5 s",
    "arrow.up": "M 37 88.5 L 37 5 M 4.5 37 L 37 4.5 L 69.5 37 s", "arrow.down": "M 37 4.5 L 37 88 M 4.5 56 L 37 88.5 L 69.5 56 s",
    "arrow.clockwise": "A 43.5 62.5 39 -20 270 s M 41 5 L 60 23.5 L 41 42 s",
    "arrow.counterclockwise": "A 43.5 62.5 39 -90 200 s M 46 5 L 27 23.5 L 46 42 s",
    "ellipsis": "O 9.5 9.5 9 f O 46 9.5 9 f O 82.5 9.5 9 f",
    "square.and.arrow.up": "M 27 39 L 18 39 Q 4.5 39 4.5 52 L 4.5 93 Q 4.5 106.5 18 106.5 L 69 106.5 Q 82.5 106.5 82.5 93 L 82.5 52 Q 82.5 39 69 39 L 60 39 s M 43.5 68 L 43.5 5 M 25 23 L 43.5 4.5 L 62 23 s",
    "list.bullet": "O 7 9 6.5 f O 7 36 6.5 f O 7 63 6.5 f M 29 9 L 98 9 M 29 36 L 98 36 M 29 63 L 98 63 t",
    "books.vertical.fill": "R 0 13 25 92 6 f R 29 30 28 75 6 f R 61 0 27 105 6 f M 92 22 L 109 19 L 121 100 L 104 103 Z g 6 M 37 44 L 49 44 M 37 91 L 49 91 y",
    "books.vertical": "R 4 17 18 84 4 t R 33 34 20 67 4 t R 65 4 19 97 4 t M 92 22 L 108 20 L 119 98 L 103 101 Z t M 35 49 L 51 49 M 35 86 L 51 86 t",
    "tray": "M 4.5 45 L 17 14 Q 21 4.5 31 4.5 L 84 4.5 Q 94 4.5 98 14 L 110.5 45 L 110.5 66 Q 110.5 79.5 97 79.5 L 18 79.5 Q 4.5 79.5 4.5 66 Z M 4.5 41 L 39 41 Q 43 41 43 45 C 43 62 72 62 72 45 Q 72 41 76 41 L 110.5 41 s",
    "folder": "M 4.5 17 Q 4.5 4.5 17 4.5 L 33 4.5 Q 39 4.5 43 8 L 47 11.5 Q 51 15 58 15 L 94 15 Q 106.5 15 106.5 27.5 L 106.5 73 Q 106.5 85.5 94 85.5 L 17 85.5 Q 4.5 85.5 4.5 73 Z s M 5 34 L 106 34 s",
    "folder.fill": "M 4.5 17 Q 4.5 4.5 17 4.5 L 33 4.5 Q 39 4.5 43 8 L 47 11.5 Q 51 15 58 15 L 94 15 Q 106.5 15 106.5 27.5 L 106.5 73 Q 106.5 85.5 94 85.5 L 17 85.5 Q 4.5 85.5 4.5 73 Z g 9 M -5 29 L 116 29 y",
    "doc": "M 4.5 17 Q 4.5 4.5 17 4.5 L 44 4.5 L 77.5 38 L 77.5 88 Q 77.5 100.5 65 100.5 L 17 100.5 Q 4.5 100.5 4.5 88 Z s M 44 5 L 44 28 Q 44 38 54 38 L 77 38 s",
    "doc.fill": "M 4.5 17 Q 4.5 4.5 17 4.5 L 40 4.5 L 40 30 Q 40 42 52 42 L 77.5 42 L 77.5 88 Q 77.5 100.5 65 100.5 L 17 100.5 Q 4.5 100.5 4.5 88 Z g 9 M 52 4 L 78 30 L 56 30 Q 52 30 52 26 Z g 4",
    "doc.text": "M 4.5 17 Q 4.5 4.5 17 4.5 L 44 4.5 L 77.5 38 L 77.5 88 Q 77.5 100.5 65 100.5 L 17 100.5 Q 4.5 100.5 4.5 88 Z s M 44 5 L 44 28 Q 44 38 54 38 L 77 38 s M 23 56 L 59 56 M 23 75 L 59 75 t",
    "cart": "M 4.5 5 L 17 5 Q 22 5 23 10 L 34 62 Q 36 70 44 70 L 96 70 s M 25 18 L 103 18 Q 109.5 18 108 25 L 101 49 Q 99.5 54.5 94 55 L 33 58 s O 45 88 8 f O 89 88 8 f",
    "calendar": "R 4.5 4.5 88 82 14 s M 5 27 L 92 27 s R 21 40 9 9 2 f R 36 40 9 9 2 f R 52 40 9 9 2 f R 67 40 9 9 2 f R 21 54 9 9 2 f R 36 54 9 9 2 f R 52 54 9 9 2 f R 67 54 9 9 2 f R 21 68 9 9 2 f R 36 68 9 9 2 f R 52 68 9 9 2 f",
    "clock": "O 50 50 45.5 s M 50 21 L 50 53 L 27 53 t",
    "circle": "O 50 50 45.5 s", "circle.fill": "O 50 50 50 f", "square": "R 4.5 4.5 81 82 14 s", "square.fill": "R 0 0 90 91 18 f",
    "exclamationmark.triangle": "M 43 11 Q 51.5 -2 60 11 L 96 74 Q 102 89.5 87 89.5 L 16 89.5 Q 1 89.5 7 74 Z s M 51.5 33 L 51.5 56 s O 51.5 71.5 5.5 f",
    "exclamationmark.triangle.fill": "M 43 11 Q 51.5 -2 60 11 L 96 74 Q 102 89.5 87 89.5 L 16 89.5 Q 1 89.5 7 74 Z g 9 M 51.5 33 L 51.5 56 y O 51.5 71.5 6 x",
    "info": "O 17 5 7 f M 6 26 L 18 26 L 18 60 M 4 60 L 32 60 t", "questionmark": "M 4 19 C 4 9 10 4 19 4 C 29 4 34 10 34 18 C 34 29 19 29 19 42 t O 19 56 5.5 f", "exclamationmark": "M 6 4 L 6 34 s O 6 51 6 f",
    "photo": "R 4.5 4.5 106 82 14 s O 35 32 9.5 f M 8 75 L 33 53 Q 38 48 43 53 L 55 64 L 77 43 Q 82 38 87 43 L 107 62 s",
    "camera": "M 17 17 L 34 17 L 41 8 Q 44 4.5 49 4.5 L 71 4.5 Q 76 4.5 79 8 L 86 17 L 103 17 Q 115.5 17 115.5 29.5 L 115.5 77 Q 115.5 89.5 103 89.5 L 17 89.5 Q 4.5 89.5 4.5 77 L 4.5 29.5 Q 4.5 17 17 17 Z s O 60 53 20 s O 98 34 5 f",
    "play.fill": "M 6 6 L 67 41.5 L 6 77 Z g 12", "pause.fill": "R 0 0 21 82 5 f R 39 0 21 82 5 f", "stop.fill": "R 0 0 80 80 13 f",
    "bolt.fill": "M 44 4 L 4 62 L 32 62 L 25 106 L 66 46 L 37 46 Z g 7",
    "flag.fill": "M 4.5 92.5 L 4.5 11 s M 4.5 12 C 20 2 32 4.5 44 9 C 56 14 68 14 82.5 8 L 82.5 58 C 68 64 56 63 44 58 C 32 53 20 52 4.5 61 Z g 9",
    "flag": "M 4.5 92.5 L 4.5 11 s M 4.5 12 C 20 2 32 4.5 44 9 C 56 14 68 14 82.5 8 L 82.5 58 C 68 64 56 63 44 58 C 32 53 20 52 4.5 61 s",
    "lock.fill": "R 0 42 67 55 11 f M 13 46 L 13 27 C 13 12 22 4.5 33.5 4.5 C 45 4.5 54 12 54 27 L 54 46 s",
    "lock": "R 4.5 46.5 58 46 9 s M 13 46 L 13 27 C 13 12 22 4.5 33.5 4.5 C 45 4.5 54 12 54 27 L 54 46 s",
]
/// Those that are drawn in a ring or on a disc, and how large there: their width and height.
private nonisolated let smallOnes: [String: (CGFloat, CGFloat)] = ["checkmark": (44, 44), "xmark": (36, 36), "plus": (46, 46), "minus": (46, 5), "info": (32, 60), "questionmark": (38, 62), "exclamationmark": (12, 57), "ellipsis": (52, 11), "chevron.right": (24, 43), "chevron.left": (24, 43), "chevron.down": (43, 24), "chevron.up": (43, 24), "arrow.right": (48, 40), "arrow.left": (48, 40), "arrow.up": (40, 48), "arrow.down": (40, 48)]

extension Symbol {
    /// The names that have a drawing.
    @_spi(Modules) public static var drawings: [String] { (Array(symbolDrawings.keys) + smallOnes.keys.flatMap { [$0 + ".circle", $0 + ".circle.fill"] }).sorted() }
    @_spi(Modules) public var isDrawn: Bool { symbolDrawings[name] != nil || ring != nil }
    /// What is in a ring or on a disc.
    private var ring: (inner: String, filled: Bool)? {
        for (end, filled) in [(".circle.fill", true), (".circle", false)] where name.hasSuffix(end) { let inner = String(name.dropLast(end.count)); if smallOnes[inner] != nil { return (inner, filled) } }
        return nil
    }
    /// How thick lines are, in hundredths of the letter's size, by weight: a larger scale has larger pictures, and lines that are thicker by less.
    private func thick(_ look: Look) -> CGFloat {
        let all: [CGFloat]
        if ring != nil || name == "circle" {
            all = switch look.scale { case .small: [2.2, 3.4, 5.7, 7.5, 8.7, 9.6, 10.8, 12.6, 14.2]; case .medium: [2.3, 3.7, 6.3, 8.3, 9.9, 11.2, 12.8, 15.2, 17.4]; case .large: [2.4, 3.9, 6.9, 9.1, 11.1, 12.7, 14.8, 17.8, 20.2] }
        } else if name == "plus" || name == "minus" || name == "xmark" || name == "checkmark" || name.hasPrefix("arrow.") || name.hasPrefix("chevron.") {
            // A sign that stands alone.
            all = switch look.scale { case .small: [2.2, 3.5, 6, 7.9, 9.6, 10.8, 12.5, 14.9, 17.1]; case .medium: [2.4, 3.8, 6.6, 8.8, 11, 12.6, 14.8, 18, 20.9]; case .large: [2.4, 4, 7.2, 9.6, 12.2, 14.2, 16.9, 20.7, 23.9] }
        } else {
            all = switch look.scale { case .small: [2.2, 3.3, 5.4, 7, 8.3, 9.3, 10.6, 12.5, 14.2]; case .medium: [2.4, 3.6, 6, 7.8, 9.6, 10.9, 12.6, 15.1, 17.3]; case .large: [2.5, 3.9, 6.6, 8.6, 10.7, 12.3, 14.4, 17.5, 20] }
        }
        let weights: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
        guard let i = weights.firstIndex(where: { look.weight <= $0 }) else { return all[8] }
        return i == 0 ? all[0] : all[i - 1] + (all[i] - all[i - 1]) * (look.weight - weights[i - 1]) / (weights[i] - weights[i - 1])
    }

    /// Writes the drawing over the ink that Apple's has. False when there is none.
    func writeDrawing(into list: DisplayList, ink box: CGRect, per hundred: CGFloat, look: Look, _ ink: Ink, opacity: CGFloat, blend: CGBlendMode) -> Bool {
        let line = thick(look) * hundred / look.zoom
        // Lines cross, and an ink that lets something through would show it.
        if case .color(let c) = ink, c.alpha < 1 {
            list.layer(opacity: opacity * c.alpha, blend: blend)
            defer { list.restore() }
            return writeDrawing(into: list, ink: box, per: hundred, look: look, .color(c.copy(alpha: 1)!), opacity: 1, blend: .normal)
        }
        if let own = symbolDrawings[name] {
            let whole = own.contains("x") || own.contains("y")
            if whole { list.layer(opacity: opacity, blend: blend) }
            write(own, CGAffineTransform(a: hundred, b: 0, c: 0, d: hundred, tx: 0, ty: 0), in: box, line, ink, whole ? 1 : opacity, whole ? .normal : blend, into: list)
            if whole { list.restore() }
            return true
        }
        guard let ring, let (w, h) = smallOnes[ring.inner], let small = symbolDrawings[ring.inner] else { return false }
        let k = box.width / 100, room = CGRect(x: box.midX - w * k / 2, y: box.midY - h * k / 2, width: w * k, height: h * k)
        if ring.filled {
            list.layer(opacity: opacity, blend: blend)
            list.fill(.ellipse(box), ink)
            list.layer(blend: .destinationOut)
            write(small, nil, in: room, line, .color(.black), 1, .normal, into: list)
            list.restore()
            list.restore()
        } else {
            list.stroke(.ellipse(box.insetBy(dx: line / 2, dy: line / 2)), ink, ListLine(line), blend: blend, opacity: opacity)
            write(small, nil, in: room, line, ink, opacity, blend, into: list)
        }
        return true
    }
    /// `each`: how large a hundredth is; none when the drawing is to fill the room.
    private func write(_ own: String, _ each: CGAffineTransform?, in room: CGRect, _ line: CGFloat, _ ink: Ink, _ opacity: CGFloat, _ blend: CGBlendMode, into list: DisplayList) {
        let words = own.split(separator: " ")
        var i = 0, all: [(way: Character, path: CGMutablePath, by: CGFloat)] = [], p = CGMutablePath()
        func n() -> CGFloat { defer { i += 1 }; return CGFloat(Double(words[i]) ?? 0) }
        func at() -> CGPoint { let x = n(); return CGPoint(x: x, y: n()) }
        while i < words.count {
            let c = words[i].first!
            i += 1
            switch c {
            case "M": p.move(to: at())
            case "L": p.addLine(to: at())
            case "Q": let a = at(); p.addQuadCurve(to: at(), control: a)
            case "C": let a = at(), b = at(); p.addCurve(to: at(), control1: a, control2: b)
            case "Z": p.closeSubpath()
            case "O": let c = at(), r = n(); p.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            case "E": let c = at(), r = at(); p.addEllipse(in: CGRect(x: c.x - r.x, y: c.y - r.y, width: 2 * r.x, height: 2 * r.y))
            case "R": let o = at(), s = at(), r = n(); p.addSmoothRect(CGRect(x: o.x, y: o.y, width: s.x, height: s.y), radii: [r, r, r, r])
            case "A": let c = at(), r = n(), a = n() * .pi / 180, b = n() * .pi / 180; p.addArc(center: c, radius: r, startAngle: a, endAngle: b, clockwise: false)
            case "g": all.append((c, p, n())); p = CGMutablePath()
            default: all.append((c, p, 0)); p = CGMutablePath()
            }
        }
        // As large as it is meant to be, in the middle of its room; or as large as the room, which counts the lines too.
        var t: CGAffineTransform
        let whole = all.reduce(CGRect.null) { $0.union($1.path.boundingBoxOfPath) }
        if let each { t = CGAffineTransform(a: each.a, b: 0, c: 0, d: each.d, tx: room.minX, ty: room.minY); let grown = CGAffineTransform(a: room.width / max(1, whole.width + 9) / each.a, b: 0, c: 0, d: room.height / max(1, whole.height + 9) / each.d, tx: 0, ty: 0); if (0.8...1.3).contains(grown.a), (0.8...1.3).contains(grown.d) { t = CGAffineTransform(a: each.a * grown.a, b: 0, c: 0, d: each.d * grown.d, tx: room.midX - whole.midX * each.a * grown.a, ty: room.midY - whole.midY * each.d * grown.d) } }
        else { let k = min((room.width) / max(1, whole.width), (room.height) / max(1, whole.height)); t = CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: room.midX - whole.midX * k, ty: room.midY - whole.midY * k) }
        for one in all {
            let path = CGMutablePath()
            path.addPath(one.path, transform: t)
            let shape = Outline.path(path), round = ListLine(line, cap: .round, join: .round)
            switch one.way {
            case "s": list.stroke(shape, ink, round, blend: blend, opacity: opacity)
            case "t": list.stroke(shape, ink, ListLine(line * 0.8, cap: .round, join: .round), blend: blend, opacity: opacity)
            case "f": list.fill(shape, ink, blend: blend, opacity: opacity)
            case "g": list.fill(shape, ink, blend: blend, opacity: opacity); list.stroke(shape, ink, ListLine(one.by * abs(t.a), join: .round), blend: blend, opacity: opacity)
            case "x": list.fill(shape, .color(.black), blend: .destinationOut)
            case "y": list.stroke(shape, .color(.black), ListLine(line * 0.8, cap: .round, join: .round), blend: .destinationOut)
            default: break
            }
        }
    }
}

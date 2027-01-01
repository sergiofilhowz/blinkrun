// Compares going back with going on, wherever one begins.
func check(_ name: String, _ s: String) {
    var on: [String.Index] = [], i = s.startIndex
    while i < s.endIndex { on.append(i); i = s.index(after: i) }
    var back: [String.Index] = []
    while i > s.startIndex { i = s.index(before: i); back.append(i) }
    print(name, on.count, s.count, on == back.reversed(), Array(s.reversed()) == Array(Array(s).reversed()))
    print(s.utf8.indices.allSatisfy { at in s._index(roundingDown: at) == (on.last { $0 <= at } ?? s.startIndex) })
}
check("flags", String(repeating: "🇨🇦🇺🇸", count: 40))
check("odd", String(repeating: "🇨🇦🇺🇸", count: 40) + "🇧")
check("with marks", String(repeating: "🇨🇦🇺", count: 30) + "\u{301}" + "🇨🇦🇺\u{302}")
check("families", String(repeating: "👨‍👩‍👧‍👦", count: 30) + "x" + String(repeating: "👩🏽‍🚀", count: 30))
check("accents", String(repeating: "a\u{301}\u{302}", count: 100))
check("one long", "e" + String(repeating: "\u{301}", count: 300) + "x")
check("devanagari", String(repeating: "नमस्ते क्षत्रिय ", count: 20))
check("without spaces", String(repeating: "क्षत्रियनमस्ते", count: 20))
check("thai", String(repeating: "สวัสดีครับ", count: 20))
check("lines", String(repeating: "é\r\n", count: 60))
check("conjoining", String(repeating: "\u{1112}\u{1161}\u{11ab}\u{1100}\u{1173}\u{11af}", count: 30))

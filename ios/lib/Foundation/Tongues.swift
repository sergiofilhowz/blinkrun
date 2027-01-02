// What a language changes in small and capital letters: the two i's of Turkish and Azeri, the dots of Lithuanian, the accents that Greek
// leaves out above, the `ij` of Dutch and a ligature of Armenian.

extension Locale {
    /// Whether an i has a dot in both cases, and a letter without one is another
    var hasTwoIs: Bool { let l = language.languageCode?.identifier; return l == "tr" || l == "az" }
}

enum Tongue {
    /// Who makes the first letters of words large: Swift alone, Core Foundation, or ICU in a language's way
    enum Title { case swift, core, icu }
    private static func has(_ s: String, _ c: ClosedRange<UInt32>) -> Bool { s.unicodeScalars.contains { c.contains($0.value) } }

    static func lower(_ s: String, _ l: Locale) -> String {
        if l.hasTwoIs {
            // `İ` is an i, and so is an I with a dot over it; an I without one is another letter.
            return s.replacingOccurrences(of: "I\u{307}", with: "i", options: .literal).replacingOccurrences(of: "İ", with: "i", options: .literal).replacingOccurrences(of: "I", with: "ı", options: .literal).lowercased()
        }
        guard l.language.languageCode?.identifier == "lt", !s.utf8.allSatisfy({ $0 < 128 }) else { return s.lowercased() }
        // The dot of an i stays under an accent, which has to be said.
        var out = String.UnicodeScalarView()
        let all = Array(s.unicodeScalars)
        for (i, c) in all.enumerated() {
            switch c {
            case "Ì": out += "i\u{307}\u{300}".unicodeScalars
            case "Í": out += "i\u{307}\u{301}".unicodeScalars
            case "Ĩ": out += "i\u{307}\u{303}".unicodeScalars
            case "I", "J", "Į":
                out += String(c).lowercased().unicodeScalars
                if all[(i + 1)...].prefix(while: { $0.properties.canonicalCombiningClass != .notReordered }).contains(where: { $0.properties.canonicalCombiningClass == .above }) { out.append("\u{307}") }
            default: out.append(c)
            }
        }
        return String(out).lowercased()
    }

    static func upper(_ s: String, _ l: Locale) -> String {
        let own = ["tr", "az", "lt", "nl", "hy", nil].contains(l.language.languageCode?.identifier)
        if s.utf8.allSatisfy({ $0 < 128 }) { return l.hasTwoIs ? s.replacingOccurrences(of: "i", with: "İ", options: .literal).uppercased() : s.uppercased() }
        var s = s
        switch l.language.languageCode?.identifier {
        case "tr", "az": s = s.replacingOccurrences(of: "i", with: "İ", options: .literal)
        case "lt": s = undotted(s)
        case "hy": s = s.replacingOccurrences(of: "և", with: "ԵՎ", options: .literal)
        default: break
        }
        return !own && (has(s, 0x370...0x3FF) || has(s, 0x1F00...0x1FFF)) ? greek(s) : s.uppercased()
    }
    /// Without the dot that is said after an i
    static func undotted(_ s: String) -> String {
        guard has(s, 0x307...0x307) else { return s }
        var out = String.UnicodeScalarView(), soft = false
        for c in s.unicodeScalars {
            if soft, c.value == 0x307 { continue }
            if c.properties.canonicalCombiningClass == .notReordered || c.properties.canonicalCombiningClass == .above { soft = ["i", "j", "į", "ḭ", "ị"].contains(c) }
            out.append(c)
        }
        return String(out)
    }

    /// Capitals of Greek, in any language that changes nothing else itself, have no accents and no breathings. Two dots stay, and where an accent held two vowels apart they come:
    /// `μάιος` is `ΜΑΪΟΣ`. The word `ή`, "or", keeps its accent.
    private static func greek(_ s: String) -> String {
        var out = String.UnicodeScalarView(), held = false, wasLetter = false
        let all = Array(s.unicodeScalars)
        var i = 0
        func isLetter(_ i: Int) -> Bool { all.indices.contains(i) && all[i].properties.isCased }
        while i < all.count {
            let c = all[i]
            guard (0x370...0x3FF).contains(c.value) || (0x1F00...0x1FFF).contains(c.value), c.properties.isAlphabetic else {
                out += c.properties.uppercaseMapping.unicodeScalars
                if c.properties.canonicalCombiningClass == .notReordered { (held, wasLetter) = (false, c.properties.isCased) }
                i += 1
                continue
            }
            var marks = Array(String(c).decomposedStringWithCanonicalMapping.unicodeScalars)
            let base = marks.removeFirst()
            i += 1
            while i < all.count, all[i].properties.canonicalCombiningClass != .notReordered { marks.append(all[i]); i += 1 }
            let big = base.properties.uppercaseMapping.unicodeScalars.first!, isVowel = "ΑΕΗΙΟΥΩ".unicodeScalars.contains(big)
            var accent = false, dots = false, under = false, others: [Unicode.Scalar] = []
            for m in marks {
                switch m.value {
                case 0x300, 0x301, 0x342, 0x302, 0x303, 0x311: accent = true
                case 0x308: dots = true
                case 0x344: (accent, dots) = (true, true)
                case 0x345: under = true
                case 0x304, 0x306, 0x313, 0x314, 0x343: break
                default: others.append(m)
                }
            }
            if held, big == "Ι" || big == "Υ" { dots = true }
            if big == "Η", accent, !under, !wasLetter, !isLetter(i) { out.append(marks.first { $0.value == 0x301 } != nil && marks.count == 1 ? "Ή" : big) }
            else if dots, big == "Ι" || big == "Υ" { out.append(big == "Ι" ? "Ϊ" : "Ϋ") }
            else { out.append(big); if dots { out.append("\u{308}") } }
            out += others
            if under { out.append("Ι") }
            (held, wasLetter) = (isVowel && accent && !dots, true)
        }
        return String(out)
    }

    /// Capitals as Core Foundation makes them for the five languages that it knows: of Greek only the accent goes, and a breathing stays.
    static func core(_ s: String, _ l: Locale?) -> String {
        guard let l, ["tr", "az", "lt", "nl", "el"].contains(l.language.languageCode?.identifier) else { return s.uppercased() }
        let plain = upper(s, Locale(identifier: l.hasTwoIs ? "tr" : l.language.languageCode?.identifier == "lt" ? "lt" : "nl"))
        guard has(plain, 0x370...0x3FF) || has(plain, 0x1F00...0x1FFF) else { return plain }
        var out = String.UnicodeScalarView(), isGreek = false
        for c in plain.unicodeScalars {
            if c.value == 0x301, isGreek { continue }
            if c.properties.canonicalCombiningClass == .notReordered { isGreek = (0x370...0x3FF).contains(c.value) || (0x1F00...0x1FFF).contains(c.value) }
            let parts = isGreek && c.value != 0x308 ? String(c).decomposedStringWithCanonicalMapping.unicodeScalars.filter { $0.value != 0x301 } : [c]
            out += String(String.UnicodeScalarView(parts)).precomposedStringWithCanonicalMapping.unicodeScalars
        }
        return String(out)
    }
    static func coreTitle(_ s: String, _ l: Locale?) -> String {
        let known = l.flatMap { ["tr", "az", "lt", "nl"].contains($0.language.languageCode?.identifier) ? $0 : nil }, s = known?.language.languageCode?.identifier == "lt" ? undotted(s) : s
        return s.finalSigmas(s.titled(.core, known))
    }

    /// The letter that begins a word; nothing where the language has nothing of its own for it
    static func first(_ c: Character, _ l: Locale, _ own: Bool) -> String? { l.hasTwoIs && c.unicodeScalars.first == "i" ? "İ" + String(String.UnicodeScalarView(c.unicodeScalars.dropFirst())) : own && l.hasTwoIs && c.unicodeScalars.elementsEqual(["I", "\u{307}"]) ? "I" : c == "և" && l.language.languageCode?.identifier == "hy" ? "Եվ" : nil }
    /// One that goes on with a word; Dutch has a capital IJ.
    static func next(_ c: Character, after: Character, _ l: Locale) -> String? {
        if l.hasTwoIs { return c == "I" ? "ı" : c == "İ" || c == "I\u{307}" ? "i" : nil }
        return (c == "j" || c == "J") && (after == "i" || after == "I") && l.language.languageCode?.identifier == "nl" ? "J" : nil
    }
}

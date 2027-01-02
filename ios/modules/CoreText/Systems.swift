import Foundation

// The fonts that the system writes with. Their descriptors say no name, for nobody else's words should be written with one of them by
// its name: they say what the font is for, and how it differs from that.

extension CTFontDescriptor {
    /// What the font is for: letters of a weight, or a style of text.
    public static let usage: NSString = "NSCTFontUIUsageAttribute"
    /// Among the traits: letters that are round, have serifs or are all as wide as each other.
    public static let design: NSString = "NSCTFontUIFontDesignTrait"
    /// A weight of letters: what a name says of it, what a style says, what stands for it in a usage.
    static let weights: [(weight: CGFloat, name: String, style: String, usage: String)] = [
        (-0.800000011920929, "Ultralight", "UltraLight", "CTFontUltraLightUsage"), (-0.6000000238418579, "Thin", "Thin", "CTFontThinUsage"), (-0.4000000059604645, "Light", "Light", "CTFontLightUsage"),
        (0, "Regular", "Regular", "CTFontRegularUsage"), (0.23000000417232513, "Medium", "Medium", "CTFontMediumUsage"), (0.30000001192092896, "Semibold", "Semibold", "CTFontDemiUsage"),
        (0.4000000059604645, "Bold", "Bold", "CTFontBoldUsage"), (0.5600000023841858, "Heavy", "Heavy", "CTFontHeavyUsage"), (0.6200000047683716, "Black", "Black", "CTFontBlackUsage"),
    ]
    static func near(_ w: CGFloat) -> Int { weights.indices.min { abs(weights[$0].weight - w) < abs(weights[$1].weight - w) }! }
    /// The one that the system writes with at a weight.
    public static func system(_ w: CGFloat, mono: Bool = false) -> CTFontDescriptor {
        let one = weights[near(w)], usage = mono ? "CTFontSystemUIMonospaced" + one.name : one.usage
        return CTFontDescriptor(abs(one.weight - w) < 0.001 ? [Self.usage: usage] : [Self.usage: usage, kCTFontTraitsAttribute: [kCTFontWeightTrait: w] as [NSString: Any]])
    }
    var traits: [NSString: Any] { attributes[kCTFontTraitsAttribute] as? [NSString: Any] ?? [:] }
    var use: String? { attributes[Self.usage] as? String }
    /// The style of text that it is for
    var style: String? { guard let use, use.hasPrefix("UICTFontTextStyle") else { return nil }; return String(use.dropFirst(17)) }
    /// Which of them it is. Nil when it is a font that has a name.
    var foundOwn: (design: CTFont.System, weight: CGFloat)? {
        func of(_ names: [(String, CTFont.System)], _ n: String) -> (CTFont.System, CGFloat)? {
            guard let it = names.first(where: { n.hasPrefix($0.0) }) else { return nil }
            let rest = n.dropFirst(it.0.count)
            guard !rest.isEmpty else { return (it.1, 0) }
            return Self.weights.first { rest == "-" + $0.name }.map { (it.1, $0.weight) }
        }
        let designs: [(String, CTFont.System)] = [("Rounded", .rounded), ("Monospaced", .mono), ("Serif", .serif), ("", .usual)], all = designs.map { (".AppleSystemUIFont" + $0.0, $0.1) }
        if let name { return of(all, name) }
        if let family { return all.first { $0.0 == family }.map { ($0.1, 0) } }
        guard let use else { return nil }
        let w = Self.weights.first { $0.usage == use }?.weight ?? (use == "CTFontEmphasizedUsage" || use == "UICTFontTextStyleHeadline" ? Self.weights[5].weight : use.hasPrefix("UICTFontTextStyleExtraLargeTitle") ? Self.weights[6].weight : 0)
        if let m = of([("CTFontSystemUIMonospaced", .mono)], use.replacingOccurrences(of: "Monospaced", with: "Monospaced-")) { return m }
        return ((traits[Self.design] as? String).flatMap { d in designs.first { !$0.0.isEmpty && d.hasSuffix($0.0) }?.1 } ?? .usual, w)
    }
    /// One of the system's that was asked for by its name or its family, as it says it itself
    var nameless: CTFontDescriptor {
        guard let own else { return self }
        var a = CTFontDescriptor.system(own.weight, mono: own.design == .mono).attributes, t = traits
        for (k, v) in attributes where k != kCTFontNameAttribute && k != kCTFontFamilyNameAttribute && k != kCTFontTraitsAttribute { a[k] = v }
        if own.design == .rounded || own.design == .serif { t[Self.design] = "NSCTFontUIFontDesign" + (own.design == .serif ? "Serif" : "Rounded") }
        if !t.isEmpty { a[kCTFontTraitsAttribute] = t }
        return CTFontDescriptor(a)
    }
    /// The large titles: their bold letters are bolder than those of other words.
    private var isLarge: Bool { ["UICTFontTextStyleTitle0", "UICTFontTextStyleTitle1", "UICTFontTextStyleTitle2"].contains(use) }
    /// How heavy its letters are: as it says itself, or as its use has it. Those that are lighter than usual or a little heavier have no
    /// bold ones, and who asks for letters that lean and not for bold ones gets usual ones.
    var ownWeight: CGFloat {
        let told = number(traits[kCTFontWeightTrait]).map { CGFloat($0) }, w = told ?? own?.weight ?? 0
        guard let s = number(traits[kCTFontSymbolicTrait]) else { return w }
        return Int(s) & 2 != 0 ? w == 0 ? isLarge ? 0.4 : 0.3 : w : told == nil && style == nil && w >= 0.3 ? 0 : w
    }
    /// How wide they are, 0 for the usual ones. Only the plain letters have others.
    var ownWidth: CGFloat { own?.design == .usual ? max(-0.3, min(0.3, number(traits[kCTFontWidthTrait]).map { CGFloat($0) } ?? 0)) : 0 }
    var ownSigns: UInt32 {
        let w = ownWidth, d = own?.design
        return (ownWeight >= 0.3 ? 2 : 0) | UInt32(number(traits[kCTFontSymbolicTrait]) ?? 0) & 1 | (w < 0 ? 64 : w > 0 ? 32 : 0) | (d == .mono ? 1 << 10 | 1 << 14 : d == .rounded ? 1 << 14 : 0)
    }
    /// The same with other traits. Few styles of text have narrow letters, and they are others then.
    func own(signs s: UInt32) -> CTFontDescriptor {
        if s & 1 << 10 != 0, own?.design != .mono {
            var a = CTFontDescriptor.system(use == "UICTFontTextStyleHeadline" ? 0.23 : ownWeight, mono: true).attributes
            if let z = size { a[kCTFontSizeAttribute] = z }
            return CTFontDescriptor(a)
        }
        // The plain one, bold or leaning, is the one that an app gets by asking for that, so that words which come back to it are as those beside them.
        if s & ~3 == 0, traits.keys.allSatisfy({ $0 == kCTFontSymbolicTrait }), attributes.keys.allSatisfy({ [Self.usage, kCTFontSizeAttribute, kCTFontTraitsAttribute].contains($0) }), ["CTFontRegularUsage", "CTFontEmphasizedUsage", "CTFontObliqueUsage"].contains(use ?? "") {
            let d = CTFontDescriptor(attributes.filter { $0.key != kCTFontTraitsAttribute }).adding([Self.usage: s & 2 != 0 ? "CTFontEmphasizedUsage" : s & 1 != 0 ? "CTFontObliqueUsage" : "CTFontRegularUsage"])
            return s & 1 == 0 ? d : d.adding([kCTFontTraitsAttribute: [kCTFontSymbolicTrait: s] as [NSString: Any]])
        }
        // So is one of a style of text: bold and then no more, it is the one that it was.
        if traits.keys.allSatisfy({ $0 == kCTFontSymbolicTrait }) {
            let plain = CTFontDescriptor(attributes.filter { $0.key != kCTFontTraitsAttribute })
            if plain.ownSigns == s { return plain }
        }
        var t = traits
        t[kCTFontSymbolicTrait] = s
        if s & 64 != 0, let (w, size) = ["UICTFontTextStyleTitle1": (0.4, 40), "UICTFontTextStyleTitle2": (0.4, 28), "UICTFontTextStyleTitle3": (0.3, 16), "UICTFontTextStyleHeadline": (0.3, 17), "UICTFontTextStyleBody": (0, 17)][use ?? ""] as (CGFloat, CGFloat)? {
            (t[kCTFontWeightTrait], t[kCTFontWidthTrait]) = (w, -0.1)
            return adding([kCTFontTraitsAttribute: t, kCTFontSizeAttribute: size])
        }
        return adding([kCTFontTraitsAttribute: t])
    }
}
extension CTFont {
    var ownNames: (postScript: String, family: String, full: String, style: String) {
        let w = descriptor.ownWeight, wide = descriptor.ownWidth, leans = descriptor.ownSigns & 1 != 0, all = CTFontDescriptor.weights
        switch system {
        case .usual:
            let one = all[CTFontDescriptor.near(w)], k = wide == 0 ? "" : wide < -0.25 ? "Compressed" : wide < -0.15 ? "Condensed" : wide < 0 ? "SemiCondensed" : wide < 0.15 ? "SemiExpanded" : wide < 0.25 ? "Expanded" : "ExtraExpanded", i = leans ? " Italic" : ""
            return (".SFUI-" + k + one.name + (leans ? "Italic" : ""), ".AppleSystemUIFont", "System Font " + (leans ? "Regular Italic " : "") + (k.isEmpty ? "" : k + " ") + one.name + i, one.style + i)
        case .serif:
            let one = all[CTFontDescriptor.near(max(0, weight))], i = leans ? " Italic" : ""
            return (".NewYork-" + one.name + (leans ? "Italic" : ""), ".AppleSystemUIFontSerif", ".New York " + one.name + i, one.style + i)
        case .rounded, .mono:
            let one = all[CTFontDescriptor.near(system == .mono ? max(-0.4, min(0.56, w)) : w)], family = ".AppleSystemUIFont" + (system == .mono ? "Monospaced" : "Rounded")
            return (family + "-" + one.name, family, family + "-" + one.name, one.style)
        }
    }
    /// How large the letters of a style of text are in the usual size, and how far from each other its lines are.
    private static let styles: [String: (size: CGFloat, line: CGFloat)] = ["Title0": (34, 41), "Title1": (28, 34), "Title2": (22, 28), "Title3": (20, 25), "Headline": (17, 22), "Body": (17, 22), "Callout": (16, 21), "Subhead": (15, 20), "Footnote": (13, 18), "Caption1": (12, 16), "Caption2": (11, 13), "ExtraLargeTitle": (36, 42), "ExtraLargeTitle2": (28, 34)]
    /// The room between two lines of a style of text, as a part of its size.
    @_spi(Modules) public static func room(ofStyle s: String) -> CGFloat { styles[String(s.dropFirst(17))].map { $0.line / $0.size - 2444 / 2048 + (hair[String(s.dropFirst(17))] ?? 0) / $0.size } ?? 0 }
    /// The style of a font whose descriptor says none (empty: it has lines like one, and the same in each language), and how much farther from each other its lines are than usual, as a part of its size.
    @_spi(Modules) public static let styleKey: NSString = "NSCTFontLineStyle", spreadKey: NSString = "NSCTFontLineSpread"
    /// What the letters of a language need between the lines of a style besides the usual: points for the sizes of the styles.
    private static let needs: [(of: Set<String>, most: [(CGFloat, CGFloat)], over: CGFloat)] = [
        (["ar", "fa", "ps", "ckb", "ug", "sd", "or", "ta", "ml", "vi"], [(22, 2), (28, 4), (34, 2)], 0.75586),
        (["hi", "mr", "ne", "sa", "bn", "as", "pa", "gu", "th", "lo"], [(15, 3), (16, 4), (20, 4), (22, 6), (28, 8), (34, 8)], 0.75586),
        (["te", "kn", "bo", "dz", "my", "km"], [(13, 5), (15, 5.5), (16, 7), (17, 7), (20, 7.5), (22, 10), (28, 13), (34, 14)], 0.75586),
        (["ur", "ks"], [(13, 5), (15, 5.5), (16, 7), (17, 7), (20, 7.5), (22, 10), (28, 13), (34, 14)], 0.746),
        (["si", "hy"], [(0, 0), (100, 13.45)], 0.7512),
    ]
    /// The language of the phone, whatever the app is translated to, and the same if its letters need such room.
    private static let language = Locale.preferredLanguages.first.flatMap { Locale(identifier: $0).language.languageCode?.identifier } ?? "en"
    @_spi(Modules) public nonisolated(unsafe) static var spoken = needs.contains { $0.of.contains(language) } ? language : nil
    /// Sums that are a hair more than they should be in some languages, which a pixel more comes of where they are rounded up.
    private static let hair: [String: CGFloat] = {
        func all(_ styles: [String], _ v: CGFloat) -> [String: CGFloat] { Dictionary(uniqueKeysWithValues: styles.map { ($0, v) }) }
        return ["ja", "zh", "ko"].contains(language) ? all(["Body"], 0.0005) : language == "ar" ? all(["Title2"], 0.0005) : needs[1].of.contains(language) ? all(["Title0", "Title2", "Body", "Subhead", "Caption2"], 0.0001) : [:]
    }()
    /// What the phone's language has a text style's lines higher by.
    @_spi(Modules) public func roomOfApp() -> (up: CGFloat, down: CGFloat) { Self.spoken.map { room(for: $0) } ?? (0, 0) }
    /// The same for another language than the phone's.
    @_spi(Modules) public func room(instead language: String) -> (up: CGFloat, down: CGFloat) { let (a, b) = (room(for: language), roomOfApp()); return (a.up - b.up, a.down - b.down) }
    /// How much higher and lower than usual a text style's letters stand in a line in some language.
    @_spi(Modules) public func room(for language: String) -> (up: CGFloat, down: CGFloat) {
        guard isOfStyle, descriptor.attributes[Self.styleKey] as? String != "", let k = Self.needs.firstIndex(where: { $0.of.contains(language) }) else { return (0, 0) }
        let n = Self.needs[k], (up, down) = bare, style = descriptor.style ?? descriptor.attributes[Self.styleKey] as? String, by = spread, usual = up + down + leadingOfFile - by
        var high = up + down
        if let style, style.hasPrefix("ExtraLarge") { high = size * 2730 / 2048 } else {
            let s = style.flatMap { Self.styles[$0] } ?? (size, usual)
            // All of a line is said, so nearer lines are higher, but not for the last of these languages. Loose ones of the first have a height of their own, all but a title's.
            high += Self.between(s.size, n.most) * usual / s.line - (k < 4 ? by : 0)
            if k == 0, by > 0, style != "Title1" { high = size * (weight < 0.3 ? 1.602 : 1.61) }
        }
        guard high > up + down else { return (0, 0) }
        // Bold letters stand a little lower.
        let over = k == 0 && by > 0 ? 0.6963 : k < 3 ? Self.between(weight, [(0, n.over), (0.3, n.over - 0.00131), (0.4, n.over - 0.00261)]) : n.over
        return (high * over - up, high * (1 - over) - down)
    }
    var spread: CGFloat { number(descriptor.attributes[Self.spreadKey]).map { CGFloat($0) * size } ?? { let s = Int(number(descriptor.traits[kCTFontSymbolicTrait]) ?? 0); return s & 1 << 15 != 0 ? -2 : s & 1 << 16 != 0 ? 2 : 0 }() }
    var ownLeading: CGFloat {
        guard system == .usual, let style = descriptor.style, Self.styles[style] != nil else { return 0 }
        let s = Int(number(descriptor.traits[kCTFontSymbolicTrait]) ?? 0), usual = style == "Title1" && s & 64 != 0 ? -7.734375 : style == "Title2" && s & 64 != 0 ? -4.4140625 : style == "Title3" && s & 64 != 0 ? -2.59375 : Self.room(ofStyle: descriptor.use!) * size
        return usual + nearer
    }
    /// Two points nearer to each other, or farther, which some small ones can't be.
    @_spi(Modules) public var nearer: CGFloat {
        let s = Int(number(descriptor.traits[kCTFontSymbolicTrait]) ?? 0)
        return s & 1 << 15 != 0 ? -2 : s & 1 << 16 != 0 && descriptor.style != "Subhead" && descriptor.style != "Footnote" ? 2 : 0
    }
    /// Between which two widths this one is: compressed, condensed, expanded and, as none, the usual one; and how much of the second.
    private var steps: (a: Int?, b: Int?, part: CGFloat) {
        let w = width
        return w > 0 ? (nil, 2, w / 0.2) : w >= -0.2 ? (nil, 1, w / -0.2) : (1, 0, (w + 0.2) / -0.1)
    }
    /// How wide a letter is that is so wide in the usual letters, as a part of the size.
    func wider(_ c: UInt32, _ usual: CGFloat) -> CGFloat {
        guard width != 0 else { return usual }
        // Letters with a mark are as wide as those without it. Of others nothing is known: they go along with the rest.
        let bare = c >= 0xC0 && c < 0x500 ? Unicode.Scalar(c).flatMap { String(Character($0)).decomposedStringWithCanonicalMapping.unicodeScalars.first?.value } ?? c : c, s = steps
        func of(_ i: Int?) -> CGFloat { i.map { i in Self.width(c, Widths.all[i], Widths.ranges, widePlace) ?? Self.width(bare, Widths.all[i], Widths.ranges, widePlace) ?? usual * [0.68, 0.8, 1.27][i] } ?? usual }
        // Compressed ones go on to draw together where others don't any more.
        let tight = 1 - 0.0355 * min(1, max(0, (size - 28) / 32)), a = s.a.map { of($0) } ?? usual, b = s.b == 0 ? of(0) * tight : of(s.b)
        return a + (b - a) * s.part
    }
    func widerKern(_ a: UInt32, _ b: UInt32) -> CGFloat {
        guard a < 0x80, b < 0x80 else { return 0 }
        func of(_ i: Int?) -> CGFloat { i.map { CGFloat(Widths.pairs[$0][UInt16(a) << 8 | UInt16(b)] ?? 0) / 1024 } ?? Pairs.system(a, b) { $0 == 0 ? 1 : 0 } / 2048 }
        let s = steps
        return of(s.a) + (of(s.b) - of(s.a)) * s.part
    }
}

// Words that go with the number beside them: `^[\(3) cup](inflect: true)` is "3 cups". It is done in English; where Apple's would bend a word
// of Spanish, Portuguese, French, Italian or German it says `unready`, and those of other languages stay as they are written. Apple's has the grammar of whole languages behind it; what is here bends the same word as that does, which
// isn't always the one that a reader would take: "2 cup and saucers", "2 day ago".

/// What a word is in its language.
public struct Morphology: Hashable, Codable, Sendable {
    public enum GrammaticalGender: Int, Hashable, Codable, Sendable { case feminine = 1, masculine, neuter }
    public enum PartOfSpeech: Int, Hashable, Codable, Sendable { case determiner = 1, pronoun, letter, adverb, particle, adjective, adposition, verb, noun, conjunction, numeral, interjection, preposition, abbreviation }
    public enum GrammaticalNumber: Int, Hashable, Codable, Sendable { case singular = 1, zero, plural, pluralTwo, pluralFew, pluralMany }
    public enum GrammaticalCase: Int, Hashable, Codable, Sendable { case nominative = 1, accusative, dative, genitive, prepositional, ablative, adessive, allative, elative, illative, essive, inessive, locative, translative }
    public enum PronounType: Int, Hashable, Codable, Sendable { case personal = 1, reflexive, possessive }
    public enum GrammaticalPerson: Int, Hashable, Codable, Sendable { case first = 1, second, third }
    public enum Definiteness: Int, Hashable, Codable, Sendable { case indefinite = 1, definite }
    public enum Determination: Int, Hashable, Codable, Sendable { case independent = 1, dependent }
    public var grammaticalGender: GrammaticalGender?, partOfSpeech: PartOfSpeech?, number: GrammaticalNumber?
    public var grammaticalCase: GrammaticalCase?, determination: Determination?, grammaticalPerson: GrammaticalPerson?, pronounType: PronounType?, definiteness: Definiteness?
    public init() {}
    public var isUnspecified: Bool { self == Morphology() }
    /// How the owner of the phone wants to be spoken of: nothing is said.
    public static var user: Morphology { Morphology() }
    /// As it is written in a text: `{ partOfSpeech: "noun", number: "plural" }`.
    fileprivate init(marked d: [String: Any]) {
        self.init()
        func one<T>(_ names: [String], _ all: [(String, T)]) -> T? { names.lazy.compactMap { d[$0] as? String }.first.flatMap { s in all.first { $0.0 == s }?.1 } }
        number = one(["number", "grammaticalNumber"], [("singular", .singular), ("zero", .zero), ("plural", .plural), ("pluralTwo", .pluralTwo), ("pluralFew", .pluralFew), ("pluralMany", .pluralMany)])
        grammaticalGender = one(["gender", "grammaticalGender"], [("feminine", .feminine), ("masculine", .masculine), ("neuter", .neuter)])
        partOfSpeech = one(["partOfSpeech"], [("determiner", .determiner), ("pronoun", .pronoun), ("letter", .letter), ("adverb", .adverb), ("particle", .particle), ("adjective", .adjective), ("adposition", .adposition), ("verb", .verb), ("noun", .noun), ("conjunction", .conjunction), ("numeral", .numeral), ("interjection", .interjection), ("preposition", .preposition), ("abbreviation", .abbreviation)])
    }
}
public enum InflectionRule: Hashable, Codable, Sendable {
    case automatic, explicit(Morphology)
    public init(morphology m: Morphology) { self = .explicit(m) }
    /// Apple's can in all of these.
    public static func canInflect(language l: String) -> Bool { ["en", "es", "fr", "de", "it", "pt"].contains(String(l.prefix { $0 != "-" && $0 != "_" })) }
    public static var canInflectPreferredLocalization: Bool { canInflect(language: Bundle.main.preferredLocalizations.first ?? "en") }
}
extension AttributeScopes.FoundationAttributes {
    public enum InflectionRuleAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = InflectionRule; public static let name = "NSInflect", markdownName = "inflect" }
    public enum MorphologyAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Morphology; public static let name = "NSMorphology", markdownName = "morphology" }
    /// What was put between words, which those go with.
    public struct LocalizedStringArgumentAttributes: AttributeScope {
        public enum LocalizedNumericArgumentAttribute: CodableAttributedStringKey {
            public enum Value: Hashable, Codable, Sendable { case int(Int64), uint(UInt64), double(Double), decimal(Decimal) }
            public static let name = "Foundation.LocalizedNumericArgumentAttribute"
        }
        public enum LocalizedDateArgumentAttribute: CodableAttributedStringKey { public typealias Value = Date; public static let name = "Foundation.LocalizedDateArgumentAttribute" }
        public enum LocalizedDateIntervalArgumentAttribute: CodableAttributedStringKey { public typealias Value = Range<Date>; public static let name = "Foundation.LocalizedDateIntervalArgumentAttribute" }
        public enum LocalizedURLArgumentAttribute: CodableAttributedStringKey { public typealias Value = URL; public static let name = "Foundation.LocalizedURLArgumentAttribute" }
        public let localizedNumericArgument: LocalizedNumericArgumentAttribute, localizedDateArgument: LocalizedDateArgumentAttribute, localizedDateIntervalArgument: LocalizedDateIntervalArgumentAttribute, localizedURLArgument: LocalizedURLArgumentAttribute
    }
    typealias LocalizedNumericArgumentAttribute = LocalizedStringArgumentAttributes.LocalizedNumericArgumentAttribute
    public enum InflectionAlternativeAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey, ObjectiveCConvertibleAttributedStringKey { public typealias Value = AttributedString; public static let name = "NSInflectionAlternative", markdownName = "inflectionAlternative" }
    public enum AgreementArgumentAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Int; public static let name = "NSInflectionAgreementArgument", markdownName = "agreeWithArgument" }
    public enum AgreementConceptAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Int; public static let name = "NSInflectionAgreementConcept", markdownName = "agreeWithConcept" }
    public enum ReferentConceptAttribute: CodableAttributedStringKey, MarkdownDecodableAttributedStringKey { public typealias Value = Int; public static let name = "NSInflectionReferentConcept", markdownName = "referentConcept" }
}
extension NSAttributedString.Key {
    public static let inflectionRule = Self("NSInflect"), inflectionAlternative = Self("NSInflectionAlternative")
}

extension AttributedString {
    /// With the words that were told to be bent: in English the one that goes with the first number that was put between them.
    public func inflected() -> AttributedString { inflected(Bundle.main.preferredLocalizations.first ?? "en") }

    /// `concepts`: who or what is spoken of, the first one being 1 in the text.
    @_spi(Modules) public func inflected(_ language: String, _ concepts: [InflectionConcept] = []) -> AttributedString {
        typealias All = AttributeScopes.FoundationAttributes
        guard parts.contains(where: { $0.look[All.InflectionRuleAttribute.self] != nil }) else { return self }
        var out = self, i = parts.count
        out.given = []
        // From the end, so that what is before keeps its place.
        while i > 0 {
            i -= 1
            guard let rule = parts[i].look[All.InflectionRuleAttribute.self] else { continue }
            let z = end(i), last = i
            while i > 0, parts[i - 1].look[All.InflectionRuleAttribute.self] == rule { i -= 1 }
            var look = parts[i].look
            let tongue = look[All.LanguageIdentifierAttribute.self] ?? language, knows = Grammar.knows(tongue)
            // Who or what is spoken of changes no word of English on a simulator, whatever the documentation says of "they".
            if let n = look[All.ReferentConceptAttribute.self] ?? look[All.AgreementConceptAttribute.self], !knows, n > 0, n <= concepts.count, InflectionRule.canInflect(language: tongue) { unready("words that go with a concept (referentConcept, agreeWithConcept) in \(tongue)") as Void }
            // Nothing in English goes with somebody either: then the words come that were given for it.
            if knows, let n = look[All.AgreementConceptAttribute.self], n > 0, n <= concepts.count, let other = look[All.InflectionAlternativeAttribute.self] {
                var other = other
                other.mergeAttributes(look)
                out.replace(parts[i].start..<z, other)
                continue
            }
            // What goes with a word that was put between them is no part of what a number bends.
            if (i...last).contains(where: { parts[$0].look[All.AgreementArgumentAttribute.self] != nil }) { continue }
            // Without any number nothing changes.
            var isMany: Bool?
            if case .explicit(let m) = rule { isMany = m.number.map { $0 != .singular } } else if let n = (i...last).lazy.compactMap({ parts[$0].look[All.LocalizedNumericArgumentAttribute.self] }).first {
                isMany = switch n { case .int(let n): abs(n) != 1; case .uint(let n): n != 1; case .double(let d): abs(d) != 1; case .decimal(let d): d.magnitude != 1 }
            }
            if case .explicit(let m) = rule, InflectionRule.canInflect(language: tongue), m.definiteness != nil || m.grammaticalCase == .genitive || knows && m.grammaticalPerson != nil || !knows && (m.number != nil || m.grammaticalGender != nil || m.grammaticalCase != nil) { unready("words bent by more than their number in \(tongue)") as Void }
            guard let isMany else { continue }
            if !knows, isMany, InflectionRule.canInflect(language: tongue) { unready("the plural of words in \(tongue) (inflect: true)") as Void }
            let s = words(parts[i].start, z)
            guard knows else { continue }
            let from = parts[i].start
            guard let new = Grammar.bent(s, many: isMany, isGiven: { r in given.contains { $0.overlaps(from + r.lowerBound..<from + r.upperBound) } }) else { continue }
            // All of it looks as its beginning then, and a bold word in it isn't bold any more.
            look[All.InflectionRuleAttribute.self] = nil
            out.replace(parts[i].start..<z, AttributedString(new, attributes: look))
        }
        out.look(0..<out.text.utf8.count) { l in for k in Grammar.names { l.all[k] = nil } }
        return out
    }

    /// What goes to the place of a letter that no text has: a value, which one it is, and its words.
    @_spi(Modules) public struct Filling { public let words: String, held: Between, index: Int; public init(_ w: String, _ h: Between, _ i: Int) { (words, held, index) = (w, h, i) } }
    /// The first of those letters; the next ones are for the values after it.
    @_spi(Modules) public static let firstPlace: UInt32 = 0xF0000
    static func number(_ h: Between) -> AttributeScopes.FoundationAttributes.LocalizedNumericArgumentAttribute.Value? { switch h { case .words, .text, .told: nil; case .whole(let n): .int(n); case .natural(let n): .uint(n); case .real(let d): .double(d); case .styled(_, let h): number(h) } }
    /// With the values in the places of their letters, each number being known as one.
    @_spi(Modules) public func filled(_ all: [Filling], numbered: Bool = false) -> AttributedString {
        typealias All = AttributeScopes.FoundationAttributes
        func filling(_ u: UnicodeScalar) -> Filling? { u.value >= Self.firstPlace && Int(u.value - Self.firstPlace) < all.count ? all[Int(u.value - Self.firstPlace)] : nil }
        guard text.unicodeScalars.contains(where: { filling($0) != nil }) || parts.contains(where: { $0.look[All.LinkAttribute.self] != nil }) else { return self }
        var out = AttributedString()
        for i in parts.indices {
            var look = parts[i].look, s = ""
            if let u = look[All.LinkAttribute.self]?.absoluteString, u.contains("%F3%B") {
                var new = u
                for (n, one) in all.enumerated() { new = new.replacingOccurrences(of: "%F3%B\(n >> 12)%\(String(0x80 + n >> 6 & 63, radix: 16, uppercase: true))%\(String(0x80 + n & 63, radix: 16, uppercase: true))", with: one.words.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "") }
                look[All.LinkAttribute.self] = URL(string: new)
            }
            // Words that go with a number are as all others beside one.
            if let n = look[All.AgreementArgumentAttribute.self], look[All.InflectionRuleAttribute.self] != nil, n > 0, n <= all.count, Self.number(all[n - 1].held) != nil { look[All.AgreementArgumentAttribute.self] = nil }
            for u in words(parts[i].start, end(i)).unicodeScalars {
                guard let one = filling(u) else { s.unicodeScalars.append(u); continue }
                out += AttributedString(s, attributes: look)
                s = ""
                var its = look
                its[All.LocalizedNumericArgumentAttribute.self] = Self.number(one.held)
                if case .told(_, let v) = one.held { switch v { case .date(let d): its[All.LocalizedStringArgumentAttributes.LocalizedDateArgumentAttribute.self] = d; case .span(let r): its[All.LocalizedStringArgumentAttributes.LocalizedDateIntervalArgumentAttribute.self] = r; case .link(let u): its[All.LinkAttribute.self] = u } }
                if case .text(_, alone: true) = one.held {} else if numbered { its[All.ReplacementIndexAttribute.self] = one.index + 1 }
                if case .text(let t, _) = one.held {
                    // What is said of the words around it goes before its own.
                    var t = t
                    t.mergeAttributes(its)
                    out += t
                    continue
                }
                if case .words = one.held { out.given.append(out.text.utf8.count..<out.text.utf8.count + one.words.utf8.count) }
                out += AttributedString(one.words, attributes: its)
            }
            out += AttributedString(s, attributes: look)
        }
        return out
    }
}
extension NSAttributedString {
    public func inflected() -> NSAttributedString { NSAttributedString(AttributedString(self).inflected()) }
}

enum Grammar {
    /// What is said of words for their bending, which goes with it
    static let names = [All.InflectionRuleAttribute.name, All.ReferentConceptAttribute.name, All.AgreementConceptAttribute.name, All.AgreementArgumentAttribute.name, All.InflectionAlternativeAttribute.name]
    private typealias All = AttributeScopes.FoundationAttributes
    static func knows(_ language: String) -> Bool { language == "en" || language.hasPrefix("en-") || language.hasPrefix("en_") }

    /// What is between the brackets of `^[words](inflect: true, morphology: { number: "plural" })`.
    static func marks(_ s: String) -> [String: Any] {
        let c = Array(s)
        var i = 0
        func space() { while i < c.count, c[i].isWhitespace || c[i] == "," { i += 1 } }
        func word() -> String {
            if i < c.count, c[i] == "\"" || c[i] == "'" {
                let end = c[i]
                var out = ""
                i += 1
                while i < c.count, c[i] != end { if c[i] == "\\", i + 1 < c.count { i += 1 }; out.append(c[i]); i += 1 }
                i += 1
                return out
            }
            let from = i
            while i < c.count, !c[i].isWhitespace, !",:{}[]".contains(c[i]) { i += 1 }
            return String(c[from..<i])
        }
        func value() -> Any {
            if i < c.count, c[i] == "{" { i += 1; let d = all(); i += 1; return d }
            let quoted = i < c.count && (c[i] == "\"" || c[i] == "'"), w = word()
            return quoted ? w : w == "true" ? true : w == "false" ? false : Int(w) ?? w
        }
        func all() -> [String: Any] {
            var out: [String: Any] = [:]
            while true {
                space()
                guard i < c.count, c[i] != "}" else { return out }
                let from = i, k = word()
                while i < c.count, c[i].isWhitespace { i += 1 }
                guard i < c.count, c[i] == ":" else { if i == from { i += 1 }; continue }
                i += 1
                while i < c.count, c[i].isWhitespace { i += 1 }
                out[k] = value()
            }
        }
        return all()
    }
    /// The same as the looks that a text keeps. Names that nobody knows are nothing.
    static func looks(_ s: String, _ c: inout AttributeContainer) {
        typealias All = AttributeScopes.FoundationAttributes
        let d = marks(s)
        if let m = d["morphology"] as? [String: Any] { c[All.MorphologyAttribute.self] = Morphology(marked: m) }
        // (`inflect: { number: "plural" }` changes nothing at Apple's either.)
        if d["inflect"] as? Bool == true { c[All.InflectionRuleAttribute.self] = .automatic }
        if let t = d["inflectionAlternative"] as? String { c[All.InflectionAlternativeAttribute.self] = (try? AttributedString(markdown: t, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(t) }
        if let n = d["agreeWithArgument"] as? Int { c[All.AgreementArgumentAttribute.self] = n }
        if let n = d["agreeWithConcept"] as? Int { c[All.AgreementConceptAttribute.self] = n }
        if let n = d["referentConcept"] as? Int { c[All.ReferentConceptAttribute.self] = n }
    }
    /// The same for many or for one, or nil if no word of it changes. It is the last word that does, or the last one before "of", "in" and
    /// the like: "new messages in this folder", but "cup and saucers". A word that was put into the text stays as it is beside one.
    static func bent(_ s: String, many: Bool, isGiven: (Range<Int>) -> Bool) -> String? {
        let c = Array(s)
        /// The words, and nil for each number
        var all: [Range<Int>?] = [], i = 0
        func word(_ r: Range<Int>) -> String { String(c[r]) }
        while i < c.count {
            let from = i
            if c[i].isNumber {
                while i < c.count, c[i].isNumber || ".,\u{A0}\u{202F}".contains(c[i]) && i + 1 < c.count && c[i + 1].isNumber { i += 1 }
                all.append(nil)
            } else if c[i].isLetter {
                while i < c.count, c[i].isLetter || "'’-".contains(c[i]) && i + 1 < c.count && c[i + 1].isLetter { i += 1 }
                all.append(from..<i)
            } else { i += 1 }
        }
        func says(_ k: Int, _ set: Set<String>) -> Bool { all[k].map { set.contains(word($0).lowercased()) } ?? false }
        if let cut = all.indices.first(where: { $0 > 0 && all[$0 - 1] != nil && says($0, relations) }) { all.removeSubrange(cut...) }
        guard let last = all.last, let r = last else { return nil }
        func with(_ new: String) -> String? { new == word(r) ? nil : String(c[..<r.lowerBound]) + new + String(c[r.upperBound...]) }
        let low = word(r).lowercased(), number = all.firstIndex { $0 == nil } ?? 0
        // Words that are bent as verbs, whether that suits or not: "2 item remained", "1 error founds", "2 guest who pay"
        if low == "remaining" { return with(English.cased("remained", like: word(r))) }
        if low == "found", !many { return with(word(r) + "s") }
        if all.indices.dropLast().contains(where: { $0 > 0 && says($0, ["that", "which", "who"]) }) { return many && low.hasSuffix("s") && !low.hasSuffix("ss") ? with(String(word(r).dropLast())) : nil }
        guard !follows(word(r)) else { return nil }
        if !many { return isGiven(String(c[..<r.lowerBound]).utf8.count..<String(c[..<r.upperBound]).utf8.count) ? nil : with(English.one(word(r))) }
        let new = English.many(word(r))
        // "3 person is happy": what is said of them
        if (number..<all.count).contains(where: { says($0, verbs) }), !["this", "that"].contains(word(r).lowercased()) { return nil }
        return with(new)
    }
    private static let verbs: Set<String> = ["is", "are", "was", "were", "has", "have", "does", "do", "will", "can", "could", "may", "must", "should", "would"]
    private static let relations: Set<String> = ["of", "in", "on", "at", "to", "for", "from", "by", "with", "without", "per", "about", "under", "over", "than", "like", "until", "since", "before", "after", "between", "into", "near", "as"]
    /// What comes after the noun: "3 days ago", "2 items selected".
    private static func follows(_ w: String) -> Bool {
        let w = w.lowercased()
        return after.contains(w) || w.count > 4 && w.hasSuffix("ed") && !w.hasSuffix("eed") && !nouns.contains(w)
    }
    private static let after: Set<String> = ["ago", "away", "later", "earlier", "old", "each", "available", "total", "online", "offline", "pending", "missing", "waiting", "running", "long", "high", "wide", "deep", "tall", "here", "there", "now", "today", "yesterday", "tomorrow", "behind", "ahead", "overdue", "due", "new", "active", "done", "complete", "only", "sent", "found", "free", "ready", "unread"]
    private static let nouns: Set<String> = ["biped", "moped", "hotbed", "seabed", "flowerbed", "watershed", "bobsled", "hundred"]
}

/// Many of a noun in English.
enum English {
    /// By the end of the word, so that "grandchild" goes with "child".
    private static let odd: [(String, String)] = [
        ("person", "people"), ("child", "children"), ("woman", "women"), ("man", "men"), ("mouse", "mice"), ("louse", "lice"), ("goose", "geese"), ("foot", "feet"), ("tooth", "teeth"), ("ox", "oxen"),
        ("leaf", "leaves"), ("loaf", "loaves"), ("half", "halves"), ("calf", "calves"), ("elf", "elves"), ("shelf", "shelves"), ("self", "selves"), ("thief", "thieves"), ("wolf", "wolves"), ("knife", "knives"), ("wife", "wives"), ("life", "lives"), ("scarf", "scarves"),
        ("quiz", "quizzes"), ("criterion", "criteria"), ("phenomenon", "phenomena"), ("datum", "data"), ("bacterium", "bacteria"), ("gâteau", "gâteaux"), ("this", "these"), ("that", "those"),
        ("hoof", "hooves"), ("dwarf", "dwarves"), ("die", "dice"), ("stimulus", "stimuli"), ("alumnus", "alumni"), ("axis", "axes"), ("passerby", "passersby"),
    ]
    /// Those of `odd` that are so only as a word of their own, as others end alike.
    private static let alone: Set<String> = ["ox", "elf", "life", "man", "half", "louse", "this", "that", "die"]
    private static let usualMen: Set<String> = ["human", "german", "roman", "shaman", "talisman", "ottoman", "caiman", "norman"]
    private static let still: Set<String> = ["sheep", "fish", "deer", "series", "species", "aircraft", "spacecraft", "hovercraft", "moose", "salmon", "trout", "shrimp", "bison", "swine", "offspring", "jellyfish", "shellfish", "goldfish", "starfish", "swordfish", "news", "yen", "min", "sec", "hr", "kg", "lb", "software", "furniture", "luggage", "homework", "metadata", "headquarters", "crossroads", "means", "pants", "jeans", "shorts", "scissors", "glasses", "trousers", "access", "cash", "buffalo", "subtask", "cal", "kcal", "mph", "bpm"]
    /// An `o` that takes `es`.
    private static let os: Set<String> = ["hero", "superhero", "potato", "tomato", "echo", "torpedo", "veto", "mosquito", "tornado", "volcano", "embargo", "domino", "cargo", "negro"]
    /// A `ch` that is a `k`.
    private static let hard: Set<String> = ["stomach", "monarch", "patriarch", "matriarch", "epoch", "tech", "eunuch", "loch"]
    /// Ends in `s` and is one.
    private static let ones: Set<String> = ["bus", "minibus", "omnibus", "gas", "lens", "atlas", "canvas", "alias", "bias", "iris", "pancreas", "christmas", "texas", "pyjamas", "trellis", "tennis", "chassis", "cosmos", "chaos", "thermos", "rhinoceros", "albatross", "pus", "plus", "minus", "yes", "ibis", "pelvis", "clitoris", "penis", "mantis", "metropolis", "portcullis", "debris", "cutlass"]

    static func cased(_ w: String, like s: String) -> String {
        if s.count > 1, s == s.uppercased() { return w.uppercased() }
        return s.first?.isUppercase == true ? w.prefix(1).uppercased() + w.dropFirst() : w
    }
    private static let notMen: Set<String> = ["specimen", "regimen", "abdomen", "omen", "semen", "acumen", "ramen", "hymen", "amen", "stamen", "yemen"]
    private static func isVowel(_ c: Character?) -> Bool { c.map { "aeiou".contains($0) } ?? false }

    /// Whether it says many already.
    private static func isMany(_ l: String) -> Bool {
        if odd.contains(where: { l == $0.1 || l.hasSuffix($0.1) && !alone.contains($0.0) }) || l.hasSuffix("men") && !notMen.contains(l) { return true }
        if ["menus", "gurus", "skis", "taxis", "emus", "bikinis", "kiwis", "emojis"].contains(l) { return true }
        return l.count > 2 && l.hasSuffix("s") && !l.hasSuffix("ss") && !l.hasSuffix("us") && !l.hasSuffix("is") && !ones.contains(l)
    }
    /// A name that is letters, "TV" or "JPEG", and one written like "iPhone" stay; "CUP" is a word. Which are words Apple's knows from a
    /// dictionary, and here it is these.
    private static func isName(_ w: String) -> Bool { w == w.uppercased() ? w.count < 2 || !loud.contains(w.lowercased()) : w.dropFirst().contains { $0.isUppercase } }
    private static let loud = Set("""
        album answer app article badge book box calorie card category chapter child city class client clip color comment country course cup customer date day device dish document dollar door entry error event exercise
        file folder follower friend game goal group guest habit hour house id idea image ingredient invoice item job key lap leaf lesson level life like line link list location match member message meter mile minute month
        movie name night note notification number order owner page participant party patient person photo picture piece place player playlist plate point post price product project question rating recipe reminder rep reply
        request result review room round row score season second seat section serving session set share song star step stop story subscription tab tag task team test ticket time track trip unit update user video view visit
        visitor vote week win word workout year
        """.split(whereSeparator: \.isWhitespace).map(String.init))
    static func many(_ word: String) -> String {
        // "sister-in-law" has its noun first, and stays.
        if word.lowercased() == "to-do" { return word + "s" }
        if ["-in-", "-of-", "-at-", "-to-", "-by-"].contains(where: { word.contains($0) }) { return word }
        let cut = word.lastIndex(of: "-").map { word.index(after: $0) } ?? word.startIndex, w = String(word[cut...]), l = w.lowercased()
        if still.contains(l) || isMany(l) || isName(w) || w.count < 3 && w == l && l != "ox" { return word }
        return word[..<cut] + cased(new(l), like: w)
    }
    /// The one of many; any other word stays.
    static func one(_ word: String) -> String {
        let cut = word.lastIndex(of: "-").map { word.index(after: $0) } ?? word.startIndex, w = String(word[cut...]), l = w.lowercased()
        if still.contains(l) || !isMany(l) || w != w.uppercased() && isName(w) { return word }
        return word[..<cut] + cased(old(l), like: w)
    }
    private static func old(_ l: String) -> String {
        for one in odd where l == one.1 || l.hasSuffix(one.1) && !alone.contains(one.0) && one.1.count > 3 { return l.dropLast(one.1.count) + one.0 }
        if l.hasSuffix("men") { return l.dropLast(3) + "man" }
        let less = String(l.dropLast())
        if l.hasSuffix("ies") { return l.count < 5 || ["movie", "cookie", "calorie", "zombie", "selfie", "rookie", "brownie", "hoodie", "genie", "smoothie", "kiddie", "pixie", "prairie", "lingerie"].contains(less) ? less : l.dropLast(3) + "y" }
        guard l.hasSuffix("es") else { return less }
        let stem = String(less.dropLast())
        // "theses", "analyses"; "buses"; "classes", "boxes", "dishes", "watches", "heroes"
        if ["lyses", "theses", "crises", "oases", "phases", "gnoses", "thases"].contains(where: { l.hasSuffix($0) }), l != "phases" { return stem + "is" }
        if ones.contains(stem) || ["ss", "x", "sh", "zz"].contains(where: { stem.hasSuffix($0) }) && !["axe", "cache"].contains(less) || os.contains(stem) { return stem }
        if stem.hasSuffix("ch") { return ["cache", "ache", "headache", "toothache", "niche", "avalanche", "moustache", "mustache", "creche", "quiche"].contains(less) ? less : stem }
        return less
    }
    private static func new(_ l: String) -> String {
        if !usualMen.contains(l) {
            for one in odd where l == one.0 || l.hasSuffix(one.0) && !alone.contains(one.0) { return l.dropLast(one.0.count) + one.1 }
            // "policeman", "fisherman": any other word that ends so.
            if l.hasSuffix("man") { return l.dropLast(3) + "men" }
        }
        if l.hasSuffix("y"), !isVowel(l.dropLast().last) || l.hasSuffix("quy") { return l.dropLast() + "ies" }
        if l.hasSuffix("sis") { return l.dropLast(2) + "es" }
        if l.hasSuffix("z"), !l.hasSuffix("zz"), isVowel(l.dropLast().last), l.count < 5 { return l + "zes" }
        if l.hasSuffix("s") || l.hasSuffix("x") || l.hasSuffix("z") || l.hasSuffix("sh") || l.hasSuffix("ch") && !hard.contains(l) || os.contains(l) { return l + "es" }
        return l + "s"
    }
}

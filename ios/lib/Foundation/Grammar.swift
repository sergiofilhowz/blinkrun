// Words that go with the number beside them: `^[3 cup](inflect: true)` is "3 cups". It is done in English; words of another language
// stay as they are written. Apple's has the grammar of whole languages behind it: what is here is the noun that a number counts.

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
    public static func canInflect(language l: String) -> Bool { Grammar.knows(l) }
    public static var canInflectPreferredLocalization: Bool { Grammar.knows(Bundle.main.preferredLocalizations.first ?? "en") }
}
extension AttributeScopes.FoundationAttributes {
    public enum InflectionRuleAttribute: CodableAttributedStringKey { public typealias Value = InflectionRule; public static let name = "NSInflect", markdownName = "inflect" }
    public enum MorphologyAttribute: CodableAttributedStringKey { public typealias Value = Morphology; public static let name = "NSMorphology", markdownName = "morphology" }
    public enum InflectionAlternativeAttribute: CodableAttributedStringKey { public typealias Value = AttributedString; public static let name = "NSInflectionAlternative", markdownName = "inflectionAlternative" }
    public enum AgreementArgumentAttribute: CodableAttributedStringKey { public typealias Value = Int; public static let name = "NSInflectionAgreementArgument", markdownName = "agreeWithArgument" }
    public enum AgreementConceptAttribute: CodableAttributedStringKey { public typealias Value = Int; public static let name = "NSInflectionAgreementConcept", markdownName = "agreeWithConcept" }
    public enum ReferentConceptAttribute: CodableAttributedStringKey { public typealias Value = Int; public static let name = "NSInflectionReferentConcept", markdownName = "referentConcept" }
}
extension NSAttributedString.Key {
    public static let inflectionRule = Self("NSInflect"), inflectionAlternative = Self("NSInflectionAlternative")
}

extension AttributedString {
    /// With the words that were told to be bent: in English those that a number counts.
    public func inflected() -> AttributedString { inflected(Bundle.main.preferredLocalizations.first ?? "en", []) }

    /// `counts`: the values of the text, for a word that goes with one of them (`agreeWithArgument: 1`).
    func inflected(_ language: String, _ counts: [Double?]) -> AttributedString {
        typealias All = AttributeScopes.FoundationAttributes
        guard parts.contains(where: { $0.look[All.InflectionRuleAttribute.self] != nil }) else { return self }
        var out = self, i = parts.count
        // From the end, so that what is before keeps its place.
        while i > 0 {
            i -= 1
            guard let rule = parts[i].look[All.InflectionRuleAttribute.self] else { continue }
            let z = end(i)
            func same(_ a: AttributeContainer) -> Bool { a[All.InflectionRuleAttribute.self] == rule && a[All.AgreementArgumentAttribute.self] == parts[i].look[All.AgreementArgumentAttribute.self] }
            while i > 0, same(parts[i - 1].look) { i -= 1 }
            let look = parts[i].look, from = parts[i].start, s = words(from, z)
            if look[All.AgreementConceptAttribute.self] != nil || look[All.ReferentConceptAttribute.self] != nil { unready("words that go with a concept (agreeWithConcept) in an AttributedString") as Void }
            var number: Morphology.GrammaticalNumber?
            if case .explicit(let m) = rule { number = m.number } else if let n = look[All.AgreementArgumentAttribute.self], n > 0, n <= counts.count, let c = counts[n - 1] { number = abs(c) == 1 ? .singular : .plural }
            for (r, word) in Grammar.bent(s, in: look[All.LanguageIdentifierAttribute.self] ?? language, number).reversed() {
                let a = from + s.prefix(r.lowerBound).utf8.count, e = a + s.dropFirst(r.lowerBound).prefix(r.count).utf8.count
                out.replace(a..<e, AttributedString(word, attributes: parts[part(a)].look))
            }
        }
        out.look(0..<out.text.utf8.count) { $0[All.InflectionRuleAttribute.self] = nil }
        return out
    }
}
extension NSAttributedString {
    public func inflected() -> NSAttributedString { NSAttributedString(AttributedString(self).inflected()) }
}

@_spi(Modules) public enum Grammar {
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
        if let b = d["inflect"] as? Bool { if b { c[All.InflectionRuleAttribute.self] = .automatic } } else if let m = d["inflect"] as? [String: Any] { c[All.InflectionRuleAttribute.self] = .explicit(Morphology(marked: m)) }
        if let t = d["inflectionAlternative"] as? String { c[All.InflectionAlternativeAttribute.self] = (try? AttributedString(markdown: t, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(t) }
        if let n = d["agreeWithArgument"] as? Int { c[All.AgreementArgumentAttribute.self] = n }
        if let n = d["agreeWithConcept"] as? Int { c[All.AgreementConceptAttribute.self] = n }
        if let n = d["referentConcept"] as? Int { c[All.ReferentConceptAttribute.self] = n }
    }
    /// What changes in words that are marked with this: which letters, and what is there instead.
    public static func bent(_ s: String, marked with: String, in language: String, _ counts: [Double?]) -> [(Range<Int>, String)] {
        var c = AttributeContainer()
        looks(with, &c)
        typealias All = AttributeScopes.FoundationAttributes
        guard let rule = c[All.InflectionRuleAttribute.self] else { return [] }
        if c[All.AgreementConceptAttribute.self] != nil || c[All.ReferentConceptAttribute.self] != nil { unready("words that go with a concept (agreeWithConcept) in a text") as Void }
        var number: Morphology.GrammaticalNumber?
        if case .explicit(let m) = rule { number = m.number } else if let n = c[All.AgreementArgumentAttribute.self], n > 0, n <= counts.count, let v = counts[n - 1] { number = abs(v) == 1 ? .singular : .plural }
        return bent(s, in: language, number)
    }
    /// `number`: that of the words before any number in them.
    static func bent(_ s: String, in language: String, _ number: Morphology.GrammaticalNumber?) -> [(Range<Int>, String)] {
        guard knows(language) else { return [] }
        let c = Array(s)
        var out: [(Range<Int>, String)] = [], single = number.map { $0 == .singular }, i = 0
        /// The words since the number, of which the last is the one that it counts; and whether that is behind already: in "cups of tea" or "days ago".
        var phrase: [Range<Int>] = [], past = false
        func word(_ r: Range<Int>) -> String { String(c[r]) }
        func put(_ r: Range<Int>, _ w: String) { if w != word(r) { out.append((r, w)) } }
        func close() {
            if let single, !past, !phrase.isEmpty {
                while phrase.count > 1, follows(word(phrase.last!)) { phrase.removeLast() }
                let r = phrase.last!, w = word(r)
                if !follows(w) { put(r, single ? English.one(w) : English.many(w)) }
            }
            phrase = []
        }
        while i < c.count {
            if c[i].isNumber {
                close()
                let from = i
                while i < c.count, c[i].isNumber || (c[i] == "." || c[i] == "," || c[i] == "\u{A0}" || c[i] == "\u{202F}") && i + 1 < c.count && c[i + 1].isNumber { i += 1 }
                (single, past) = (i - from == 1 && c[from].wholeNumberValue == 1, false)
            } else if c[i].isLetter {
                let from = i
                while i < c.count, c[i].isLetter || (c[i] == "'" || c[i] == "’" || c[i] == "-") && i + 1 < c.count && c[i + 1].isLetter { i += 1 }
                let w = word(from..<i).lowercased()
                if joins.contains(w) { close() } else if relations.contains(w) { close(); past = true } else if let single, let verb = verbs.first(where: { $0.0 == w || $0.1 == w }) { close(); past = true; put(from..<i, English.cased(single ? verb.0 : verb.1, like: word(from..<i))) } else { phrase.append(from..<i) }
            } else {
                if !c[i].isWhitespace, c[i] != "\"", c[i] != "“", c[i] != "”" { close(); if !"/&+".contains(c[i]) { past = true } }
                i += 1
            }
        }
        close()
        return out
    }
    private static let joins: Set<String> = ["and", "or"], verbs = [("is", "are"), ("was", "were"), ("has", "have"), ("does", "do")]
    private static let relations: Set<String> = ["of", "in", "on", "at", "to", "for", "from", "by", "with", "without", "per", "about", "under", "over", "than", "that", "which", "who", "until", "since", "before", "after", "between", "into", "near", "as", "will", "can", "could", "may", "must", "should", "would"]
    /// What comes after the noun: "3 days ago", "2 items selected".
    private static func follows(_ w: String) -> Bool {
        let w = w.lowercased()
        return after.contains(w) || w.count > 4 && w.hasSuffix("ed") && !w.hasSuffix("eed") && !nouns.contains(w)
    }
    private static let after: Set<String> = ["ago", "left", "remaining", "away", "later", "earlier", "old", "each", "available", "total", "online", "offline", "pending", "missing", "waiting", "running", "long", "high", "wide", "deep", "tall", "here", "there", "now", "today", "yesterday", "tomorrow", "behind", "ahead", "overdue", "due", "new", "active", "done", "complete", "only", "sent", "found", "free", "ready", "unread"]
    private static let nouns: Set<String> = ["biped", "moped", "hotbed", "seabed", "flowerbed", "watershed", "bobsled", "hundred"]
}

/// One and many of a noun in English.
enum English {
    /// By the end of the word, so that "grandchild" goes with "child".
    private static let odd: [(String, String)] = [
        ("person", "people"), ("child", "children"), ("woman", "women"), ("man", "men"), ("mouse", "mice"), ("louse", "lice"), ("goose", "geese"), ("foot", "feet"), ("tooth", "teeth"), ("ox", "oxen"),
        ("leaf", "leaves"), ("loaf", "loaves"), ("half", "halves"), ("calf", "calves"), ("elf", "elves"), ("shelf", "shelves"), ("self", "selves"), ("thief", "thieves"), ("wolf", "wolves"), ("knife", "knives"), ("wife", "wives"), ("life", "lives"), ("scarf", "scarves"),
        ("quiz", "quizzes"), ("criterion", "criteria"), ("phenomenon", "phenomena"), ("datum", "data"), ("bacterium", "bacteria"), ("matrix", "matrices"), ("vertex", "vertices"), ("appendix", "appendices"),
        ("cactus", "cacti"), ("fungus", "fungi"), ("nucleus", "nuclei"), ("radius", "radii"), ("stimulus", "stimuli"), ("alumnus", "alumni"), ("axis", "axes"), ("passerby", "passersby"),
    ]
    /// Those of `odd` that are so only as a word of their own, as others end alike.
    private static let alone: Set<String> = ["ox", "elf", "life", "man", "half", "louse", "radius"]
    private static let usualMen: Set<String> = ["human", "german", "roman", "shaman", "talisman", "ottoman", "caiman", "norman"]
    private static let still: Set<String> = ["sheep", "fish", "deer", "series", "species", "aircraft", "spacecraft", "hovercraft", "moose", "salmon", "trout", "shrimp", "bison", "swine", "offspring", "jellyfish", "shellfish", "goldfish", "starfish", "swordfish", "news", "information", "equipment", "software", "hardware", "furniture", "luggage", "homework", "metadata", "feedback", "headquarters", "crossroads", "means", "pants", "jeans", "shorts", "scissors", "glasses", "trousers"]
    /// An `o` that takes `es`.
    private static let os: Set<String> = ["hero", "superhero", "potato", "tomato", "echo", "torpedo", "veto", "mosquito", "tornado", "volcano", "embargo", "buffalo", "domino", "cargo"]
    /// A `ch` that is a `k`.
    private static let hard: Set<String> = ["stomach", "monarch", "patriarch", "matriarch", "epoch", "tech", "eunuch", "loch"]
    /// Whose one ends in `ie`, `che`, `xe`, `oe` or `use`, where others lose more than the `s`.
    private static let whole: Set<String> = ["movie", "cookie", "brownie", "smoothie", "rookie", "genie", "hoodie", "selfie", "zombie", "calorie", "pie", "tie", "lie", "die", "birdie", "pixie", "cutie", "goalie", "hippie", "junkie", "newbie", "eerie", "prairie", "collie", "necktie", "magpie", "veggie", "foodie", "indie", "talkie", "walkie", "bookie", "groupie", "sortie", "lingerie", "menagerie", "camaraderie", "aerie", "zombie", "untie", "vie", "oldie", "goodie", "newsie", "onesie", "beanie", "doggie", "kiddie", "laddie", "lassie", "townie", "yuppie", "eyrie", "auntie", "sweetie", "softie", "freebie", "ache", "headache", "toothache", "stomachache", "backache", "earache", "heartache", "cache", "niche", "moustache", "mustache", "avalanche", "quiche", "creche", "pastiche", "brioche", "axe", "pickaxe", "deluxe", "shoe", "horseshoe", "toe", "tiptoe", "foe", "hoe", "canoe", "oboe", "doe", "floe", "roe", "woe", "aloe"]
    /// Ends in `s` and is one.
    private static let ones: Set<String> = ["bus", "minibus", "omnibus", "gas", "lens", "atlas", "canvas", "alias", "bias", "iris", "pancreas", "christmas", "texas", "pyjamas", "trellis", "tennis", "chassis", "cosmos", "chaos", "thermos", "rhinoceros", "albatross", "pus", "plus", "minus", "yes", "ibis", "pelvis", "clitoris", "penis", "mantis", "metropolis", "portcullis", "debris", "cutlass"]

    static func cased(_ w: String, like s: String) -> String {
        if s.count > 1, s == s.uppercased() { return w.uppercased() }
        return s.first?.isUppercase == true ? w.prefix(1).uppercased() + w.dropFirst() : w
    }
    /// The last part of a word that has more of them; "sister-in-law" has its noun first.
    private static func noun(_ w: String) -> (String, String, String) {
        guard let last = w.lastIndex(of: "-") else { return ("", w, "") }
        for s in ["-in-", "-of-", "-at-", "-to-", "-by-"] { if let r = w.range(of: s), r.lowerBound > w.startIndex { return ("", String(w[..<r.lowerBound]), String(w[r.lowerBound...])) } }
        return (String(w[...last]), String(w[w.index(after: last)...]), "")
    }
    private static func given(_ l: String, _ from: (_: (String, String)) -> String, _ to: (_: (String, String)) -> String) -> String? {
        guard !usualMen.contains(l), !(l.hasSuffix("s") && usualMen.contains(String(l.dropLast()))) else { return nil }
        for one in odd where l == from(one) || l.hasSuffix(from(one)) && !alone.contains(one.0) { return l.dropLast(from(one).count) + to(one) }
        // "policeman", "fisherman": any other word that ends so.
        if from(("man", "men")) == "man" ? l.hasSuffix("man") : l.hasSuffix("men") && !["specimen", "regimen", "abdomen", "omen", "semen", "acumen", "ramen", "hymen", "amen", "stamen", "yemen"].contains(l) { return l.dropLast(3) + to(("man", "men")) }
        return nil
    }
    private static func isVowel(_ c: Character?) -> Bool { c.map { "aeiou".contains($0) } ?? false }

    /// Whether it says many already.
    private static func isMany(_ l: String) -> Bool {
        if odd.contains(where: { l == $0.1 || l.hasSuffix($0.1) && !alone.contains($0.0) }) || l.hasSuffix("men") && given(l, { $0.1 }, { $0.0 }) != nil { return true }
        return l.count > 2 && l.hasSuffix("s") && !l.hasSuffix("ss") && !l.hasSuffix("us") && !l.hasSuffix("is") && !ones.contains(l) || l == "menus" || l == "gurus" || l == "skis" || l == "taxis" || l == "emus" || l == "bikinis" || l == "kiwis" || l == "emojis"
    }
    static func many(_ word: String) -> String {
        let (head, w, tail) = noun(word), l = w.lowercased()
        // "TV", "km": "3 TVs", but a measure stays.
        if still.contains(l) || isMany(l) || word.count < 3 && w == l { return word }
        if w.count > 1, w == w.uppercased(), w.count < 5 { return head + w + "s" + tail }
        return head + cased(given(l, { $0.0 }, { $0.1 }) ?? usual(l), like: w) + tail
    }
    private static func usual(_ l: String) -> String {
        if l.hasSuffix("y"), !isVowel(l.dropLast().last) { return l.dropLast() + "ies" }
        if l.hasSuffix("sis") { return l.dropLast(2) + "es" }
        if l.hasSuffix("z"), !l.hasSuffix("zz"), isVowel(l.dropLast().last), l.count < 5 { return l + "zes" }
        if l.hasSuffix("s") || l.hasSuffix("x") || l.hasSuffix("z") || l.hasSuffix("sh") || l.hasSuffix("ch") && !hard.contains(l) || os.contains(l) { return l + "es" }
        return l + "s"
    }
    static func one(_ word: String) -> String {
        let (head, w, tail) = noun(word), l = w.lowercased()
        if still.contains(l) || !isMany(l) { return word }
        if w.count > 2, w.hasSuffix("s"), w.dropLast() == w.dropLast().uppercased() { return head + w.dropLast() + tail }
        return head + cased(given(l, { $0.1 }, { $0.0 }) ?? single(l), like: w) + tail
    }
    private static func single(_ l: String) -> String {
        let less = String(l.dropLast())
        if whole.contains(less) || !l.hasSuffix("es") { return less }
        let stem = String(l.dropLast(2))
        if l.hasSuffix("ies") { return l.count > 4 ? l.dropLast(3) + "y" : less }
        if os.contains(stem) || stem.hasSuffix("ss") || stem.hasSuffix("sh") || stem.hasSuffix("ch") || stem.hasSuffix("x") || ones.contains(stem) || stem.hasSuffix("us") && !["house", "cause", "pause", "clause", "spouse", "blouse", "use", "excuse", "ruse", "fuse", "muse", "recluse", "warehouse", "lighthouse", "greenhouse", "applause", "grouse", "rouse"].contains(less) { return stem }
        if stem.hasSuffix("zz") { return ["quizz", "whizz"].contains(stem) ? String(stem.dropLast()) : stem }
        if stem.hasSuffix("tz") { return stem }
        // "analyses", "crises".
        if ["analys", "paralys", "cris", "thes", "hypothes", "diagnos", "bas", "oas", "parenthes", "synthes", "emphas", "neuros", "prognos", "ellips", "catalys", "metamorphos", "genes"].contains(stem), less != "base" { return stem + "is" }
        return less
    }
}

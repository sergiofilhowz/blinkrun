import Native

/// What is said in every language, and what is so whatever is spoken: the lines of `packages/text/data/locales.bin`, whose maker `tools/locale_table.py` says what
/// each key is. A part of a language is unpacked when something of it is first asked for, and what is in it is found by halves.
final class LocaleText: @unchecked Sendable {
    enum Part: Int { case core, relative, units, languages, regions, money, zones, calendars, intervals, words, people, times, coins, system }
    private let bytes: [UInt8]
    /// Where the lines of each place that says something of its own begin and end.
    private var places: [String: Range<Int>] = [:]

    nonisolated(unsafe) private static var read: [String: LocaleText] = [:]
    static func of(_ language: String, _ part: Part) -> LocaleText {
        let key = language + "/" + String(part.rawValue)
        if let one = read[key] { return one }
        let one = LocaleText(_languageBytes(language, part.rawValue))
        read[key] = one
        return one
    }
    private init(_ b: [UInt8]) {
        bytes = b
        var i = 0, name: String?, from = 0
        // A line that begins with `<` has the name of a place.
        while i < b.count {
            var end = i
            while b[end] != 10 { end += 1 }
            if b[i] == 60 {
                if let name { places[name] = from..<i }
                name = String(decoding: b[(i + 1)..<end], as: UTF8.self)
                from = end + 1
            }
            i = end + 1
        }
        if let name { places[name] = from..<b.count }
    }

    /// Of things in the order of their names, each with `stop` behind its name and `mark` behind itself, where the rest of the one with this name lies.
    private func seek(_ name: String, _ all: Range<Int>, _ mark: UInt8, _ stop: UInt8) -> Range<Int>? {
        bytes.withUnsafeBufferPointer { b in
            var name = name
            return name.withUTF8 { k in
                var low = all.lowerBound, high = all.upperBound
                while low < high {
                    var at = (low + high) / 2
                    while at > low, b[at - 1] != mark { at -= 1 }
                    var i = 0
                    while i < k.count, at + i < high, b[at + i] == k[i], b[at + i] != stop { i += 1 }
                    let here = at + i < high ? b[at + i] : mark, there = i < k.count ? k[i] : stop
                    if i == k.count, here == stop {
                        var end = at + i + 1
                        while end < all.upperBound, b[end] != mark { end += 1 }
                        return at + i + 1..<end
                    }
                    // A name that ends is before those that go on.
                    if i < k.count, here == stop || here < there { low = at; while low < high, b[low] != mark { low += 1 }; low += 1 } else { high = at }
                }
                return nil
            }
        }
    }
    private func text(_ r: Range<Int>) -> String { bytes[r].contains(30) ? String(decoding: bytes[r].map { $0 == 30 ? 124 : $0 }, as: UTF8.self) : String(decoding: bytes[r], as: UTF8.self) }
    /// What is said there of it; a text that is empty says that a place has nothing, whatever its parent has.
    func line(_ key: String, _ place: String) -> [String]? {
        guard let all = places[place], let r = seek(key, all, 10, 61) else { return nil }
        return bytes[r].split(separator: 124, omittingEmptySubsequences: false).map { text($0.startIndex..<$0.endIndex) }
    }
    func keys(_ start: String, _ place: String) -> [String] {
        guard let all = places[place] else { return [] }
        return bytes[all].split(separator: 10).filter { $0.starts(with: start.utf8) }.map { text($0.startIndex..<$0.firstIndex(of: 61)!) }
    }
    /// Of a line of names and what they stand for, one.
    func name(_ key: String, _ of: String, _ place: String) -> (found: Bool, String?) {
        guard let all = places[place], let r = seek(key, all, 10, 61) else { return (false, nil) }
        return (true, seek(of, r, 124, 126).map(text))
    }

    private static let times: Set<String> = ["year", "quarter", "month", "week", "day", "hour", "minute", "second", "millisecond", "microsecond", "nanosecond"]
    private static let coins = Set("AED AUD BRL CAD CHF CNY CZK DKK EUR GBP HKD HUF IDR ILS INR JPY KRW MXN NOK NZD PLN RUB SAR SEK SGD THB TRY TWD USD ZAR".split(separator: " ").map { "c" + $0 })
    /// Where something is kept, by the first letters of its key.
    static func part(_ key: String) -> Part {
        let k = key.utf8
        switch k.first! {
        case 99: return key == "cp" || k.count == 4 && coins.contains(key) ? .coins : k.count == 4 ? .money : .core
        case 114: return .relative
        case 117: return key == "ud" || times.contains(String(key.dropFirst(2))) ? .times : .units
        case 78: return key.hasPrefix("Nr") ? .regions : .languages
        case 122: return .zones
        case 121: return .calendars
        case 105: return .intervals
        case 119: return .words
        case 112: return .people
        default: return .core
        }
    }

    // MARK: What is so whatever is spoken

    static let world = of("*", .core)
    static func world(_ key: String) -> [String] { world.line(key, "*") ?? [] }
    static func world(_ key: String, _ name: String) -> String? { world.name(key, name, "*").1 }
    /// The names of all places that say something of their own.
    static let names = Set(world("names"))
    /// A place, and whom it takes from what it doesn't say, up to what all have.
    static func chain(_ name: String) -> [String] {
        var out = [name]
        while let last = out.last, last != "root" { out.append(world("parents", last) ?? last.lastIndex(of: "_").map { String(last[..<$0]) } ?? "root") }
        return out
    }
}

/// When a language uses which form of a word for a number, as CLDR writes it: `v = 0 and i % 10 = 2..4 and i % 100 != 12..14`.
struct PluralRules: Sendable {
    private struct Relation { var operand: UInt8, modulo: Int, isNot: Bool, ranges: [ClosedRange<Int>] }
    private var cases: [(String, [[Relation]])] = []

    /// `key`: `p` for how many, `o` for which in a row.
    init(_ key: String, _ language: String, _ region: String?) {
        let lines = region.map { LocaleText.world("\(key):\(language)_\($0)") }.flatMap { $0.isEmpty ? nil : $0 } ?? LocaleText.world("\(key):\(language)")
        for l in lines {
            let at = l.firstIndex(of: "~")!, rule = l[l.index(after: at)...]
            if rule.isEmpty { continue }
            cases.append((String(l[..<at]), rule.components(separatedBy: " or ").map { $0.components(separatedBy: " and ").map { one in
                let w = one.split(separator: " ").map(String.init), long = w[1] == "%"
                return Relation(operand: w[0].utf8.first!, modulo: long ? Int(w[2])! : 0, isNot: w[long ? 3 : 1] == "!=", ranges: w[long ? 4 : 2].split(separator: ",").map { let r = $0.components(separatedBy: ".."); return Int(r[0])!...Int(r.last!)! })
            } }))
        }
    }
    /// For a number with `v` digits after the point; `c` is the power of ten that stands behind it in short forms.
    func of(_ value: Double, digits v: Int = 0, power c: Int = 0) -> String {
        if cases.isEmpty || !value.isFinite { return "other" }
        // Of a huge number the last eighteen digits are looked at.
        let n = abs(value), whole = n.rounded(.towardZero), i = Int(whole.truncatingRemainder(dividingBy: 1e18))
        var ten = 1.0
        for _ in 0..<min(v, 15) { ten *= 10 }
        let f = v == 0 ? 0 : Int(((n - whole) * ten).rounded())
        var t = f
        while t != 0, t % 10 == 0 { t /= 10 }
        func holds(_ r: Relation) -> Bool {
            var x: Int
            switch r.operand {
            case 110: if t != 0 { return r.isNot }; x = i
            case 105: x = i
            case 118: x = v
            case 102: x = f
            case 116: x = t
            case 119: x = t == 0 ? 0 : String(t).utf8.count + (String(f).utf8.count < v ? v - String(f).utf8.count : 0)
            default: x = c
            }
            if r.modulo != 0 { x %= r.modulo }
            return r.ranges.contains { $0.contains(x) } != r.isNot
        }
        return cases.first { $0.1.contains { $0.allSatisfy(holds) } }?.0 ?? "other"
    }
}

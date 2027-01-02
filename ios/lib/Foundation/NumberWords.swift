/// Numbers in words, and with what stands behind them in a row, by the rules that Unicode writes for each language:
///
///     %spellout-cardinal:
///     -x: minus >>;
///     x.x: << point >>;
///     20: twenty[->>];
///     100: <<hundred[ >>];
///
/// The last rule that isn't above a number is its own. In it `<<` is how often the rule's number goes into it, `>>` what is left, `=…=` the number by other rules
/// or a pattern, and what is in brackets is left out when nothing is left.
final class NumberWords {
    private enum By { case own, set(String), pattern(String) }
    private enum Part { case text(String), times(By, zeros: Bool), rest(By, before: Bool), same(By), counted(ranks: Bool, [(String, String)]) }
    private struct Rule { var base = 0, divisor = 1, parts: [Part] = [], hasRest = false }
    private final class RuleSet {
        var rules: [Rule] = [], minus: Rule?, mixed: Rule?, mixedComma: Rule?, fraction: Rule?, infinite: Rule?, nan: Rule?
        /// Its rules are for what is less than one, by how many parts that is of.
        var isFractional = false
    }
    private var said: [String: [String]] = [:]
    private var made: [String: RuleSet] = [:]
    private let first: String
    private let l: LocaleData

    /// `ws`: in words; `wo`: in a row; `wn`: with letters of old.
    init?(_ key: String, _ l: LocaleData) {
        self.l = l
        // Who has no rules goes by the English ones, with its own figures and its own kinds of one and many.
        guard let all = l.list(key).first ?? LocaleData.of("en").list(key).first else { return nil }
        var name = "", names: [String] = []
        for r in all.split(whereSeparator: { $0 == "\u{1F}" || $0 == ";" }) {
            if r.hasPrefix("%") { name = String(r.dropLast()); names.append(name); said[name] = [] } else { said[name]?.append(String(r)) }
        }
        first = names.first { ["%spellout-numbering", "%digits-ordinal"].contains($0) } ?? names.last { !$0.hasPrefix("%%") } ?? ""
    }
    func say(_ v: Double, _ set: String? = nil) -> String { var out = ""; say(v, self.set(set ?? first), &out, 0); return out }
    func say(_ v: Int, _ set: String? = nil) -> String { var out = ""; say(v, self.set(set ?? first), &out, 0); return out }

    // MARK: Reading the rules

    private func set(_ name: String, fractional: Bool = false) -> RuleSet {
        if let one = made[name] { return one }
        let s = RuleSet()
        made[name] = s
        s.isFractional = fractional
        var next = 0
        for r in said[name] ?? [] {
            var body = Substring(r), radix = 10, less = 0, head = Substring()
            if let at = r.firstIndex(of: ":") { head = r[..<at]; body = r[r.index(after: at)...].drop { $0 == " " } }
            if body.first == "'" { body = body.dropFirst() }
            // What is in brackets, and what is there instead when it isn't.
            var without: String?
            if let a = body.firstIndex(of: "["), let b = body[a...].firstIndex(of: "]") {
                let inner = body[body.index(after: a)..<b], halves = inner.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false), rest = body[body.index(after: b)...]
                without = String(body[..<a]) + (halves.count > 1 ? String(halves[1]) : "") + rest
                body = Substring(body[..<a] + halves[0] + rest)
            }
            guard head.isEmpty || head.first!.isNumber && head.first!.isASCII && head != "0.x" else {
                var one = Rule()
                one.parts = parts(body)
                switch head {
                case "-x": s.minus = one
                case "x.x", "x,x":
                    if head == "x.x" { s.mixed = one } else { s.mixedComma = one }
                    if let without { one.parts = parts(Substring(without)); s.fraction = one }
                case "0.x": s.fraction = one
                case "Inf": s.infinite = one
                case "NaN": s.nan = one
                default: break
                }
                continue
            }
            var one = Rule()
            one.base = next
            if !head.isEmpty {
                let halves = head.prefix { $0 != ">" }.split(separator: "/")
                one.base = Int(halves[0].filter { $0 >= "0" && $0 <= "9" }) ?? 0
                if halves.count > 1 { radix = Int(halves[1].filter { $0 >= "0" && $0 <= "9" }) ?? 10 }
                less = head.filter { $0 == ">" }.count
            }
            var power = 0, d = 1
            while one.base >= d, one.base / d >= radix { d *= radix; power += 1 }
            d = 1
            for _ in 0..<max(0, power - less) { d *= radix }
            one.divisor = d
            if let without, one.base > 0, one.base % d == 0 {
                var bare = one
                bare.parts = parts(Substring(without))
                bare.hasRest = bare.parts.contains { if case .rest = $0 { return true }; return false }
                s.rules.append(bare)
                if !fractional { one.base += 1 }
            }
            one.parts = parts(body)
            one.hasRest = one.parts.contains { if case .rest = $0 { return true }; return false }
            s.rules.append(one)
            next = one.base + 1
        }
        return s
    }
    private func parts(_ s: Substring) -> [Part] {
        var out: [Part] = [], text = "", i = s.startIndex
        // By code points: what joins two letters may stand right behind a sign, and would be one with it.
        let u = s.unicodeScalars
        func flush() { if !text.isEmpty { out.append(.text(text)); text = "" } }
        while i < s.endIndex {
            let c = u[i]
            if c == "$", case let rest = s[i...], rest.hasPrefix("$("), let end = rest.range(of: ")$") {
                flush()
                let inner = rest[rest.index(i, offsetBy: 2)..<end.lowerBound], comma = inner.firstIndex(of: ",")!
                var cases: [(String, String)] = [], at = inner.index(after: comma)
                while let a = inner[at...].firstIndex(of: "{"), let b = inner[a...].firstIndex(of: "}") { cases.append((inner[at..<a].trimmingCharacters(in: .whitespaces), String(inner[inner.index(after: a)..<b]))); at = inner.index(after: b) }
                out.append(.counted(ranks: inner.hasPrefix("ordinal"), cases))
                i = end.upperBound
                continue
            }
            let after = u[i...].dropFirst()
            if c == "<" || c == ">" || c == "=", let n = after.first, n == c && c != "=" || n == "%" || n == "#" || n == "0", let end = after.firstIndex(of: c) {
                flush()
                let by = String(after[..<end]), how: By = by.isEmpty ? .own : by.hasPrefix("%") ? .set(by) : .pattern(by)
                i = u.index(after: end)
                let again = i < s.endIndex && u[i] == c && (c == "<" && !by.isEmpty || c == ">" && by.isEmpty)
                if again { i = u.index(after: i) }
                out.append(c == "<" ? .times(how, zeros: again) : c == ">" ? .rest(how, before: again) : .same(how))
                continue
            }
            text.unicodeScalars.append(c)
            i = u.index(after: i)
        }
        flush()
        return out
    }

    // MARK: Saying a number

    private func say(_ v: Double, _ s: RuleSet, _ out: inout String, _ depth: Int) {
        guard depth < 64 else { return }
        if s.isFractional { return part(v, s, &out, depth) }
        if v.isNaN { if let r = s.nan { put(r, v, s, &out, depth) } else { out += l.symbols[7] }; return }
        if v < 0, let r = s.minus { return put(r, v, s, &out, depth, minus: true) }
        if v.isInfinite { if let r = s.infinite { put(r, v, s, &out, depth) } else { out += l.symbols[6] }; return }
        if v == v.rounded(.down) { if abs(v) < 9.2e18 { say(Int(v), s, &out, depth) } else if let r = s.rules.last { put(r, v, s, &out, depth) }; return }
        let mixed = l.symbols[0] == "," ? s.mixedComma ?? s.mixed : s.mixed ?? s.mixedComma
        if let r = (v < 1 ? s.fraction : nil) ?? mixed { return put(r, v, s, &out, depth) }
        if let i = find(Int(min(abs(v) + 0.5, 9.2e18)), s) { put(s.rules[i], v, s, &out, depth) }
    }
    /// What doesn't have an end among whole numbers.
    private func put(_ r: Rule, _ v: Double, _ s: RuleSet, _ out: inout String, _ depth: Int, minus: Bool = false) {
        for p in r.parts {
            switch p {
            case .text(let t): out += t
            case .times(let by, _): put(r.divisor > 1 ? (v / Double(r.divisor)).rounded(.down) : v.rounded(.down), by, s, &out, depth)
            case .same(let by): put(v, by, s, &out, depth)
            case .rest(let by, let before):
                if minus { put(-v, by, s, &out, depth); continue }
                switch by {
                case .set(let name): say(v - v.rounded(.down), set(name, fractional: true), &out, depth + 1)
                default:
                    // A digit after the other
                    let d = NumberDigits(v)
                    for i in 0..<max(0, d.digits.count - d.point) {
                        if i > 0, !before { out += " " }
                        let at = d.point + i
                        say(at < 0 ? 0 : Int(d.digits[at]), s, &out, depth + 1)
                    }
                }
            case .counted(let ranks, let cases): count((v < 1 ? v * Double(r.divisor) : v).rounded(.towardZero), ranks, cases, &out)
            }
        }
    }
    private func put(_ v: Double, _ by: By, _ s: RuleSet, _ out: inout String, _ depth: Int) {
        switch by {
        case .own: say(v, s, &out, depth + 1)
        case .set(let name): say(v, set(name), &out, depth + 1)
        case .pattern(let p): out += figures(NumberDigits(v), p)
        }
    }
    /// Less than one, as so many of the parts that it comes out best in.
    private func part(_ v: Double, _ s: RuleSet, _ out: inout String, _ depth: Int) {
        guard var all = s.rules.first.map({ max($0.base, 1) }) else { return }
        func common(_ a: Int, _ b: Int) -> Int { b == 0 ? a : common(b, a % b) }
        for r in s.rules where r.base > 0 { all = all / common(all, r.base) * r.base }
        let n = Int((v * Double(all)).rounded())
        var best = Int.max, at = 0
        for (i, r) in s.rules.enumerated() {
            var off = n.multipliedReportingOverflow(by: r.base).partialValue % all
            if all - off < off { off = all - off }
            if off < best { best = off; at = i; if off == 0 { break } }
        }
        if at + 1 < s.rules.count, s.rules[at + 1].base == s.rules[at].base { let n = Double(s.rules[at].base) * v; if n < 0.5 || n >= 2 { at += 1 } }
        let r = s.rules[at], k = Int((v * Double(r.base)).rounded())
        for p in r.parts {
            switch p {
            case .text(let t): out += t
            case .times(let by, let zeros):
                let to: RuleSet
                switch by { case .set(let name): to = set(name); case .own: to = s; case .pattern(let p): out += figures(NumberDigits(Double(k)), p); continue }
                if zeros { var n = k * 10; while n > 0, n < r.base { say(0, to, &out, depth + 1); out += " "; n *= 10 } }
                say(k, to, &out, depth + 1)
            case .same(let by), .rest(let by, _): put(v, by, s, &out, depth)
            case .counted(let ranks, let cases): count(Double(k), ranks, cases, &out)
            }
        }
    }

    private func find(_ n: Int, _ s: RuleSet) -> Int? {
        var low = 0, high = s.rules.count
        while low < high { let m = (low + high) / 2; if s.rules[m].base <= n { low = m + 1 } else { high = m } }
        guard low > 0 else { return s.rules.isEmpty ? nil : 0 }
        let r = s.rules[low - 1]
        // `two hundred`, though the last rule not above it is that with something left.
        return low > 1 && r.hasRest && n % r.divisor == 0 && r.base % r.divisor != 0 ? low - 2 : low - 1
    }
    private func say(_ n: Int, _ s: RuleSet, _ out: inout String, _ depth: Int) {
        guard depth < 64 else { return }
        if s.isFractional { return part(Double(n), s, &out, depth) }
        if n < 0, let r = s.minus { return put(r, Double(n), s, &out, depth, minus: true) }
        // Without a word for it the rule is that of the number without its sign, which goes on to the rules that it names.
        if let i = find(n == .min ? .max : abs(n), s) { put(i, n, s, &out, depth) }
    }
    private func put(_ i: Int, _ n: Int, _ s: RuleSet, _ out: inout String, _ depth: Int) {
        let r = s.rules[i]
        for p in r.parts {
            switch p {
            case .text(let t): out += t
            case .times(.pattern(let p), _): out += figures(NumberDigits(Double(n) / Double(r.divisor)), p)
            case .times(let by, _): put(n / r.divisor, by, s, &out, depth)
            // By the rule before this one, whatever is left.
            case .rest(_, before: true): if i > 0 { put(i - 1, n % r.divisor, s, &out, depth + 1) }
            case .rest(let by, _): put(n % r.divisor, by, s, &out, depth)
            case .same(let by): put(n, by, s, &out, depth)
            case .counted(let ranks, let cases): count(Double(n / r.divisor), ranks, cases, &out)
            }
        }
    }
    private func put(_ n: Int, _ by: By, _ s: RuleSet, _ out: inout String, _ depth: Int) {
        switch by {
        case .own: say(n, s, &out, depth + 1)
        case .set(let name): say(n, set(name), &out, depth + 1)
        case .pattern(let p): out += figures(NumberDigits(Decimal(n)), p)
        }
    }
    private func count(_ v: Double, _ ranks: Bool, _ cases: [(String, String)], _ out: inout String) {
        let d = NumberDigits(v), which = (ranks ? l.ranks : l.counts).of(v, digits: max(0, d.digits.count - d.point))
        out += (cases.first { $0.0 == which } ?? cases.first { $0.0 == "other" })?.1 ?? ""
    }
    private func figures(_ n: NumberDigits, _ pattern: String) -> String {
        var d = n, layout = NumberLayout(), out: [UInt8] = []
        let halves = pattern.split(separator: "."), after = halves.count > 1 ? halves[1] : "", groups = halves[0].split(separator: ",", omittingEmptySubsequences: false)
        d.round(fraction: after.utf8.count, .halfEven)
        layout.least = halves[0].filter { $0 == "0" }.count
        layout.fraction = after.filter { $0 == "0" }.count
        layout.point = l.symbols[0]
        if groups.count > 1 { (layout.first, layout.second, layout.group) = (groups.last!.count, groups.count > 2 ? groups[groups.count - 2].count : groups.last!.count, l.symbols[1]); layout.leastGrouped = Int(l.symbols[8]) ?? 1 }
        layout.digits = l.digits
        layout.put(d, &out)
        return (d.minus ? l.symbols[4] : "") + String(decoding: out, as: UTF8.self)
    }
}

extension LocaleData {
    func inWords(_ v: Double) -> String { words("ws")!.say(v) }
    func inWords(_ v: Int) -> String { words("ws")!.say(v) }
    func inRow(_ v: Double) -> String { words("wo")!.say(v) }
}

// What makes one text of another: `applyingTransform`, with the rules that ICU keeps for the scripts of the world and the names that a program puts together itself,
// `Any-Latin; Latin-ASCII; Lower`. The rules are Unicode's (CLDR), as `tools/transform_table.py` of packages/text packs them; here they are read and followed.

import Native
import Regex

/// A text with a place in it. What is before the place and what comes after it are two lists that grow towards each other, so a change where the place is costs no more than what changes.
struct TransformTape {
    var before: [UInt32] = [], after: [UInt32]
    init(_ s: [UInt32]) { after = s.reversed() }
    var count: Int { before.count + after.count }
    var text: [UInt32] { before + after.reversed() }
    subscript(_ i: Int) -> UInt32 { i < before.count ? before[i] : after[after.count - 1 - (i - before.count)] }
    mutating func go(to i: Int) {
        while before.count > i { after.append(before.removeLast()) }
        while before.count < i, let c = after.popLast() { before.append(c) }
    }
    mutating func pass() { before.append(after.removeLast()) }
    /// So many letters from the place on are others now, and the place is before them.
    mutating func put(_ s: [UInt32], for n: Int) {
        after.removeLast(n)
        after.append(contentsOf: s.reversed())
    }
}

final class Transform: @unchecked Sendable {
    /// What a name or a rule is that can't be: Apple's gives nil. `lacks`: what it is that we don't have.
    enum Fault: Error { case wrong, lacks(String) }

    /// One thing of a pattern, or of what it becomes
    indirect enum Item {
        case char(UInt32), set(RegexSet, [[UInt32]]), group(Int, [Item]), times([Item], Int, Int)
        case back(Int), call(Transform, [Item])
    }
    struct Rule {
        var before: [Item] = [], key: [Item] = [], after: [Item] = [], atStart = false, atEnd = false
        var out: [Item] = [], cursor: Int?, offset = 0
    }
    enum Step {
        case rules([Rule]), many([Transform]), script(String), none, remove, lower, upper, title, normal(Int32), words
        case hex([Hex]), plain([Hex]), name, named
    }
    /// How a letter is written by its number: what stands before it and after, the base, how many digits at least and at most, and whether those beyond U+FFFF are two.
    struct Hex { var from: String, to = "", base = 16, least = 4, most = 6, halves = false }

    let step: Step, filter: RegexSet?
    private var mayStart: [UInt32: [Int]] = [:]
    private var others: [Int: Transform?] = [:]

    init(_ step: Step, _ filter: RegexSet? = nil) { (self.step, self.filter) = (step, filter) }

    // MARK: Following them

    func apply(_ s: [UInt32]) -> [UInt32] { var t = TransformTape(s); run(&t, 0); return t.text }

    /// From the place up to what has `tail` letters after it; the place is there then. The filter's letters go in stretches, each by itself.
    func run(_ t: inout TransformTape, _ tail: Int) {
        guard let filter else { return follow(&t, tail) }
        while t.after.count > tail {
            while t.after.count > tail, !filter.has(t.after.last!) { t.pass() }
            var end = t.after.count
            while end > tail, filter.has(t.after[end - 1]) { end -= 1 }
            if end < t.after.count { follow(&t, end); t.go(to: t.count - end) }
        }
    }

    private func follow(_ t: inout TransformTape, _ tail: Int) {
        /// All of the stretch at once
        func whole(_ f: ([UInt32]) -> [UInt32]) { let n = t.after.count - tail, s = f(Array(t.after[tail...].reversed())); t.put(s, for: n); t.go(to: t.count - tail) }
        switch step {
        case .none: t.go(to: t.count - tail)
        case .remove: t.after.removeSubrange(tail...)
        case .normal(let form): whole { Transform.scalars(_native_normalize(Transform.string($0), form)) }
        case .many(let all):
            let from = t.before.count
            for x in all { t.go(to: from); x.run(&t, tail) }
        case .rules(let rules):
            var most = max(t.after.count - tail, 1) * 16
            while t.after.count > tail, most > 0 { one(rules, &t, tail); most -= 1 }
            t.go(to: t.count - tail)
        case .lower, .upper, .title: cases(&t, tail)
        case .script(let to): scripts(to, &t, tail)
        case .words:
            let text = Transform.string(t.text), from = t.before.count, to = t.count - tail
            var cuts: [Int] = [], units = 0, i = 0
            let ends = Set(_native_breaks(text, 0).map { abs($0) })
            for c in t.text { if i > from, i < to, ends.contains(units), Transform.isLetter(t[i - 1]), Transform.isLetter(c) { cuts.append(i - from) }; units += c > 0xffff ? 2 : 1; i += 1 }
            whole { s in var out: [UInt32] = [], k = 0; for (i, c) in s.enumerated() { if k < cuts.count, cuts[k] == i { out.append(32); k += 1 }; out.append(c) }; return out }
        case .hex(let all): whole { $0.flatMap { Transform.spelled($0, all) } }
        case .plain(let all): whole { Transform.read($0, all) }
        case .name: whole { $0.flatMap { c -> [UInt32] in let p = Unicode.Scalar(c)?.properties; return Transform.scalars("\\N{\(p?.name ?? p?.nameAlias ?? "")}") } }
        case .named: whole(Transform.readNames)
        }
    }

    /// The first rule that is right here, or one letter further
    private func one(_ rules: [Rule], _ t: inout TransformTape, _ tail: Int) {
        let c = t.after.last!
        if mayStart[c] == nil { mayStart[c] = rules.indices.filter { Transform.may(rules[$0].key[...], c) } }
        for i in mayStart[c]! where tried(rules[i], &t, tail) { return }
        t.pass()
    }
    private static func may(_ p: ArraySlice<Item>, _ c: UInt32) -> Bool {
        switch p.first {
        case nil: return true
        case .char(let x): return x == c
        case .set(let s, let texts): return s.has(c) || texts.contains { $0[0] == c }
        case .group(_, let p), .call(_, let p): return may(p[...], c) || p.isEmpty && may(p.dropFirst(), c)
        case .times(let x, let least, _): return least == 0 || may(x[...], c)
        case .back: return false
        }
    }

    private struct Match { var groups: [(Int, Int)?] = [] }

    private func tried(_ r: Rule, _ t: inout TransformTape, _ tail: Int) -> Bool {
        let start = t.before.count, limit = t.count - tail
        var m = Match()
        guard let first = Transform.back(r.before, t, start, &m), !r.atStart || first == 0, let end = Transform.match(r.key, t, start, limit, &m), let past = Transform.match(r.after, t, end, t.count, &m), !r.atEnd || past == t.count else { return false }
        var out: [UInt32] = [], cursor = -1
        for (i, x) in r.out.enumerated() { if i == r.cursor { cursor = out.count }; Transform.write(x, t, m, &out) }
        if cursor < 0 { cursor = out.count }
        t.put(out, for: end - start)
        let more = out.count - (end - start)
        // The place never goes back behind the first letter that the rule looked at.
        var next = start + cursor
        if r.offset != 0 { next = min(max((r.offset < 0 ? start : start + out.count) + r.offset, 0), t.count) }
        t.go(to: max(first, min(past + more, limit + more, next)))
        return true
    }
    private static func write(_ x: Item, _ t: TransformTape, _ m: Match, _ out: inout [UInt32]) {
        switch x {
        case .char(let c): out.append(c)
        case .back(let k): if k <= m.groups.count, let (a, b) = m.groups[k - 1] { for i in a..<b { out.append(t[i]) } }
        case .call(let f, let args): var inner: [UInt32] = []; for a in args { write(a, t, m, &inner) }; out += f.apply(inner)
        default: break
        }
    }
    private static func keep(_ k: Int, _ a: Int, _ b: Int, _ m: inout Match) { while m.groups.count < k { m.groups.append(nil) }; m.groups[k - 1] = (a, b) }

    /// Where a pattern ends that starts at `i`. No rule tries a repetition again with less. Where a stretch ends, a set that has U+FFFF is right without a letter.
    private static func match(_ p: [Item], _ t: TransformTape, _ from: Int, _ limit: Int, _ m: inout Match) -> Int? {
        var i = from
        for x in p {
            switch x {
            case .char(let c): if i >= limit || t[i] != c { return nil }; i += 1
            case .set(let s, let texts):
                if i >= limit { if s.has(0xffff) { continue }; return nil }
                var best = 0
                for w in texts where w.count > best && i + w.count <= limit && w.indices.allSatisfy({ t[i + $0] == w[$0] }) { best = w.count }
                if best == 0 { if s.has(t[i]) { best = 1 } else { return nil } }
                i += best
            case .group(let k, let inner): guard let end = match(inner, t, i, limit, &m) else { return nil }; keep(k, i, end, &m); i = end
            case .times(let inner, let least, let most):
                var n = 0
                while n < most, let end = match(inner, t, i, limit, &m) { n += 1; if end == i { break }; i = end }
                if n < least { return nil }
            default: return nil
            }
        }
        return i
    }
    /// The same from the end: where a pattern starts that ends at `i`
    private static func back(_ p: [Item], _ t: TransformTape, _ from: Int, _ m: inout Match) -> Int? {
        var i = from
        for x in p.reversed() {
            switch x {
            case .char(let c): if i <= 0 || t[i - 1] != c { return nil }; i -= 1
            case .set(let s, let texts):
                if i <= 0 { if s.has(0xffff) { continue }; return nil }
                var best = 0
                for w in texts where w.count > best && i >= w.count && w.indices.allSatisfy({ t[i - w.count + $0] == w[$0] }) { best = w.count }
                if best == 0 { if s.has(t[i - 1]) { best = 1 } else { return nil } }
                i -= best
            case .group(let k, let inner): guard let start = back(inner, t, i, &m) else { return nil }; keep(k, start, i, &m); i = start
            case .times(let inner, let least, let most):
                var n = 0
                while n < most, let start = back(inner, t, i, &m) { n += 1; if start == i { break }; i = start }
                if n < least { return nil }
            default: return nil
            }
        }
        return i
    }

    // MARK: What has no rules

    private static func kind(_ c: UInt32) -> Int { guard let p = Unicode.Scalar(c)?.properties else { return 0 }; return p.isCaseIgnorable ? -1 : p.isCased ? 1 : 0 }
    static func isLetter(_ c: UInt32) -> Bool { Unicode.Scalar(c).map { RegexSet.letters.has($0.value) } ?? false }
    private func cases(_ t: inout TransformTape, _ tail: Int) {
        var title = false
        if case .title = step { title = true; for c in t.before.reversed() { let k = Transform.kind(c); if k > 0 { title = false }; if k >= 0 { break } } }
        while t.after.count > tail {
            let c = t.after.last!, p = Unicode.Scalar(c)?.properties
            var s = ""
            switch step {
            case .upper: s = p?.uppercaseMapping ?? ""
            case .title:
                let k = Transform.kind(c)
                if k < 0 { t.pass(); continue }
                s = title ? p?.titlecaseMapping ?? "" : Transform.low(c, t)
                title = k == 0
            default: s = Transform.low(c, t)
            }
            let n = Transform.scalars(s)
            t.put(n, for: 1); t.go(to: t.before.count + n.count)
        }
    }
    /// A sigma that ends a word has a form of its own.
    private static func low(_ c: UInt32, _ t: TransformTape) -> String {
        if c == 0x3a3 {
            func cased(_ s: some Sequence<UInt32>) -> Bool { for c in s { let k = kind(c); if k >= 0 { return k > 0 } }; return false }
            return cased(t.before.reversed()) && !cased(t.after.dropLast().reversed()) ? "\u{3c2}" : "\u{3c3}"
        }
        return Unicode.Scalar(c)?.properties.lowercaseMapping ?? ""
    }

    /// Each stretch of one script, with what belongs to none around it, by the rules from that script.
    private func scripts(_ to: String, _ t: inout TransformTape, _ tail: Int) {
        let from = t.before.count, mine = TransformNames.script(String(to.prefix { $0 != "/" }))
        var end = 0 // of the stretch before, in all of the text
        while end < t.count {
            var start = end, script: Int?
            while start > 0, UnicodeKinds.all.script(of: t[start - 1]) < 2 { start -= 1 }
            while end < t.count { let s = UnicodeKinds.all.script(of: t[end]); if s > 1 { if script == nil { script = s } else if s != script { break } }; end += 1 }
            if end <= from { continue }
            let limit = t.count - tail
            if let script, script != mine, let x = other(script, to) {
                let stop = min(end, limit), was = t.count
                t.go(to: max(from, start)); x.run(&t, t.count - stop)
                end += t.count - was
            }
            if end >= t.count - tail { break }
        }
        t.go(to: t.count - tail)
    }
    private func other(_ script: Int, _ to: String) -> Transform? {
        if let had = others[script] { return had }
        let name = UnicodeKinds.all.name(ofScript: script)
        let one = (try? TransformNames.all.find("\(name)-\(to)", false)) ?? (try? TransformNames.all.find("\(name)-Latin;Latin-\(to)", false))
        others[script] = .some(one)
        return one
    }

    static func scalars(_ s: String) -> [UInt32] { s.unicodeScalars.map { $0.value } }
    static func string(_ s: [UInt32]) -> String { var u = String.UnicodeScalarView(); for c in s { if let c = Unicode.Scalar(c) { u.append(c) } }; return String(u) }

    // MARK: Letters by their numbers and names

    static func spelled(_ c: UInt32, _ all: [Hex]) -> [UInt32] {
        func one(_ h: Hex, _ c: UInt32) -> String { let d = String(c, radix: h.base, uppercase: true); return h.from + String(repeating: "0", count: max(h.least - d.utf8.count, 0)) + d + h.to }
        if c > 0xffff { let h = all.last!; return scalars(h.halves ? one(h, 0xd7c0 + c >> 10) + one(h, 0xdc00 + c & 0x3ff) : one(h, c)) }
        return scalars(one(all[0], c))
    }
    static func read(_ s: [UInt32], _ all: [Hex]) -> [UInt32] {
        var out: [UInt32] = [], i = 0
        letters: while i < s.count {
            for h in all {
                let from = scalars(h.from), to = scalars(h.to)
                guard s[i...].starts(with: from) else { continue }
                var k = i + from.count, v: UInt32 = 0, n = 0
                while n < h.most, k < s.count, let d = Unicode.Scalar(s[k]).flatMap({ Character($0).hexDigitValue }), d < h.base, s[k] < 128 { v = v &* UInt32(h.base) &+ UInt32(d); n += 1; k += 1 }
                if n < h.least || !s[k...].starts(with: to) || v > 0x10ffff { continue }
                if v & 0xfffffc00 == 0xdc00, let high = out.last, high & 0xfffffc00 == 0xd800 { out[out.count - 1] = 0x10000 + (high & 0x3ff) << 10 + v & 0x3ff } else { out.append(v) }
                i = k + to.count
                continue letters
            }
            out.append(s[i]); i += 1
        }
        return out
    }
    static func readNames(_ s: [UInt32]) -> [UInt32] {
        var out: [UInt32] = [], i = 0
        while i < s.count {
            if s[i...].starts(with: [92, 78, 123]), let end = s[i...].firstIndex(of: 125), let c = _scalarNamed(string(Array(s[(i + 3)..<end])).split(separator: " ").joined(separator: " ").uppercased()) { out.append(c.value); i = end + 1 } else { out.append(s[i]); i += 1 }
        }
        return out
    }
}

// MARK: Reading them

/// Rules as CLDR writes them, or the name of a transform, from one letter to the next
struct TransformReader {
    let b: [UInt32], backwards: Bool
    var i = 0, groups = 0
    private var words: [String: [Transform.Item]] = [:]

    init(_ b: [UInt32], backwards: Bool) { (self.b, self.backwards) = (b, backwards) }

    var here: UInt32 { i < b.count ? b[i] : 0 }
    static func white(_ c: UInt32) -> Bool { c == 32 || c >= 9 && c <= 13 || c == 0x85 || c == 0x200e || c == 0x200f || c == 0x2028 || c == 0x2029 }
    mutating func space() { while i < b.count, TransformReader.white(b[i]) { i += 1 } }
    mutating func eat(_ c: Character) -> Bool { space(); if i < b.count, b[i] == c.unicodeScalars.first!.value { i += 1; return true }; return false }
    mutating func word() -> String {
        space()
        let from = i
        while i < b.count, let c = Unicode.Scalar(b[i]), i == from ? c.properties.isIDStart : c.properties.isIDContinue { i += 1 }
        return Transform.string(Array(b[from..<i]))
    }
    /// What is after a backslash
    mutating func escaped() throws -> UInt32 {
        guard i < b.count else { throw Transform.Fault.wrong }
        let c = b[i]
        i += 1
        func digits(_ n: Int, _ least: Int? = nil) throws -> UInt32 {
            var v: UInt32 = 0, k = 0
            while k < n, i < b.count, b[i] < 128, let d = hexDigit(UInt8(b[i])) { v = v << 4 | UInt32(d); i += 1; k += 1 }
            if k < least ?? n { throw Transform.Fault.wrong }
            return v
        }
        switch c {
        case 117: return try digits(4)
        case 85: return try digits(8)
        case 120: if here == 123 { i += 1; let v = try digits(8, 1); if here != 125 { throw Transform.Fault.wrong }; i += 1; return v }; return try digits(2, 1)
        case 97: return 7
        case 98: return 8
        case 101: return 27
        case 102: return 12
        case 110: return 10
        case 114: return 13
        case 116: return 9
        case 118: return 11
        default: return c
        }
    }

    // MARK: Sets

    /// Whether a set starts here: `[…]`, `\p{…}`
    var atSet: Bool { here == 91 || here == 92 && i + 1 < b.count && [112, 80, 78].contains(b[i + 1]) }

    private mutating func property() throws -> RegexSet.Rule {
        let colon = here == 91, no = b[i + 1] == 80
        i += 2
        if !colon { if here != 123 { throw Transform.Fault.wrong }; i += 1 }
        let from = i
        while i < b.count, colon ? !(b[i] == 58 && i + 1 < b.count && b[i + 1] == 93) : b[i] != 125 { i += 1 }
        guard i < b.count else { throw Transform.Fault.wrong }
        var n = Transform.string(Array(b[from..<i])).trimmingCharacters(in: .whitespaces)
        i += colon ? 2 : 1
        let not = n.hasPrefix("^")
        if not { n.removeFirst() }
        guard let r = RegexSet.named(n) else { throw Transform.Fault.wrong }
        return not != no ? .not(r) : r
    }
    /// The characters of a set that is only a list of them
    static func characters(_ said: String) -> CharacterSet? {
        var t = TransformReader(Transform.scalars(said), backwards: false), out = CharacterSet()
        guard case .runs(let at)? = try? t.set().rule else { return nil }
        for i in stride(from: 0, to: at.count, by: 2) { if let a = Unicode.Scalar(at[i]), let b = Unicode.Scalar(at[i + 1] - 1) { out.insert(charactersIn: a...b) } }
        return out
    }
    mutating func set() throws -> (rule: RegexSet.Rule, texts: [[UInt32]]) {
        if here == 92 || i + 1 < b.count && b[i + 1] == 58 { return (try property(), []) }
        i += 1
        var all: [RegexSet.Rule] = [], runs: [UInt32] = [], texts: [[UInt32]] = [], last: UInt32?, no = false, sign: UInt32 = 0
        func flush() { if let c = last { runs += [c, c]; last = nil } }
        func sum() -> RegexSet.Rule { let r: [RegexSet.Rule] = runs.isEmpty ? all : all + [.runs(RegexSet.joined(runs))]; return r.count == 1 ? r[0] : .any(r) }
        func join(_ r: RegexSet.Rule, _ more: [[UInt32]]) {
            flush()
            if sign == 0 { all.append(r); texts += more } else { let now = sum(); all = [sign == 38 ? .both(now, r) : .without(now, r)]; runs = []; texts = texts.filter { more.contains($0) == (sign == 38) } }
            sign = 0
        }
        func add(_ c: UInt32) throws {
            if sign == 45, let a = last { if c < a { throw Transform.Fault.wrong }; runs += [a, c]; last = nil; sign = 0; return }
            if sign != 0 { throw Transform.Fault.wrong }
            flush(); last = c
        }
        if here == 94 { no = true; i += 1 }
        while true {
            space()
            guard i < b.count else { throw Transform.Fault.wrong }
            let c = b[i]
            if c == 93 { if sign == 45 { flush(); last = 45 } else if sign != 0 { throw Transform.Fault.wrong }; i += 1; break }
            if atSet, !(c == 92 && b[i + 1] == 78) { if sign == 45, last != nil { flush() }; let (r, t) = try set(); join(r, t); continue }
            i += 1
            switch c {
            case 92: try add(try escaped())
            case 45, 38:
                // A dash at the start is one; after a letter it is a range, after a set it takes away.
                if sign != 0 { throw Transform.Fault.wrong }
                if c == 45, last == nil, all.isEmpty, runs.isEmpty { last = 45 } else { sign = c }
            case 123:
                var w: [UInt32] = []
                while here != 125 { guard i < b.count else { throw Transform.Fault.wrong }; let c = b[i]; i += 1; if c == 92 { w.append(try escaped()) } else if !TransformReader.white(c) { w.append(c) } }
                i += 1
                if w.count == 1 { try add(w[0]) } else if !w.isEmpty { flush(); texts.append(w) }
            case 36:
                let n = word()
                if n.isEmpty { space(); if here == 93 { flush(); runs += [0xffff, 0xffff]; continue }; throw Transform.Fault.wrong }
                guard let what = words[n] else { throw Transform.Fault.wrong }
                for x in what { switch x { case .char(let c): try add(c); case .set(let s, let t): join(s.rule, t); default: throw Transform.Fault.wrong } }
            default: try add(c)
            }
        }
        flush()
        return (no ? .not(sum()) : sum(), no ? [] : texts)
    }

    // MARK: Names

    struct Name { var source = "", target = "", variant = "", any = false, filter: RegexSet? }
    /// `[filter] Source-Target/Variant`, or nil when there is none here
    mutating func name(filters: Bool = true) throws -> Name? {
        let start = i
        var out = Name(), first = "", mark: UInt32 = 0, count = 0
        while true {
            space()
            if i >= b.count { break }
            if filters, out.filter == nil, atSet { do { out.filter = RegexSet(try set().rule) } catch Transform.Fault.wrong { i = start; return nil }; continue }
            if mark == 0, here == 45 && out.target.isEmpty || here == 47 && out.variant.isEmpty { mark = here; i += 1; continue }
            if mark == 0, count > 0 { break }
            let w = word()
            if w.isEmpty { break }
            if mark == 0 { first = w } else if mark == 45 { out.target = w } else { out.variant = w }
            count += 1; mark = 0
        }
        if !first.isEmpty { if out.target.isEmpty { out.target = first } else { out.source = first } }
        if out.source.isEmpty && out.target.isEmpty { i = start; return nil }
        if out.source.isEmpty { out.source = "Any" } else { out.any = true }
        if out.target.isEmpty { out.target = "Any" }
        return out
    }
    /// `A`, `A ()`, `A (B)` or `(B)`, as what goes this way; nil when there is none here
    mutating func single() throws -> Transform? {
        let start = i
        var a: Name?, b: Name?, both = false
        for pass in 0..<2 {
            if pass == 1 { a = try name(); if a == nil { i = start; return nil } }
            if eat("(") { both = true; if !eat(")") { b = try name(); if b == nil || !eat(")") { i = start; return nil } }; break }
        }
        if both { guard let n = backwards ? b : a else { return Transform(.none) }; return try TransformNames.all.make(n, false) }
        return try TransformNames.all.make(a!, backwards)
    }
    /// `[filter]` alone or in parentheses, as what the whole goes by; nil when there is none here
    mutating func wholeFilter() throws -> (RegexSet, backwards: Bool)? {
        let start = i, back = eat("(")
        space()
        guard atSet else { i = start; return nil }
        do { let s = RegexSet(try set().rule); if back, !eat(")") { i = start; return nil }; return (s, back) } catch Transform.Fault.wrong { i = start; return nil }
    }
    /// A name that a program gave: several with `;` between them, and a filter for all before them
    mutating func compound() throws -> Transform {
        var filter: RegexSet?, all: [Transform] = [], more = true
        if let (s, back) = try wholeFilter() { if eat(";") { if !backwards, !back { filter = s } } else { i = 0 } }
        while let one = try single() {
            if backwards { all.insert(one, at: 0) } else { all.append(one) }
            if !eat(";") { more = false; break }
        }
        if all.isEmpty { throw Transform.Fault.wrong }
        if more, let (s, back) = try wholeFilter() { _ = eat(";"); if backwards, back { filter = s } }
        space()
        if i < b.count { throw Transform.Fault.wrong }
        return all.count == 1 && filter == nil ? all[0] : Transform(.many(all), filter)
    }

    // MARK: Rules

    /// All rules of a file, in the one direction
    mutating func rules() throws -> Transform {
        var all: [Transform] = [], now: [Transform.Rule] = [], filter: RegexSet?
        func close() { if !now.isEmpty { all.append(Transform(.rules(now))); now = [] } }
        while true {
            space()
            if i >= b.count { break }
            if here == 35 { while i < b.count, b[i] != 10 { i += 1 }; continue }
            if here == 58, i + 1 < b.count, b[i + 1] == 58 {
                i += 2
                let from = i
                close()
                if let one = try single(), eat(";") { all.append(one); continue }
                i = from
                guard let (s, back) = try wholeFilter(), eat(";") else { throw Transform.Fault.wrong }
                if back == backwards { filter = s }
                continue
            }
            if let r = try rule() { now.append(r) }
        }
        close()
        if backwards { all.reverse() }
        return all.count == 1 && filter == nil ? all[0] : Transform(.many(all), filter)
    }

    private struct Half { var items: [Transform.Item] = [], before: Int?, after: Int?, cursor: Int?, offset = 0, atStart = false, atEnd = false }

    private mutating func rule() throws -> Transform.Rule? {
        let start = i
        if here == 36 { i += 1; let n = word(); if !n.isEmpty, eat("=") { words[n] = try half().items; if !eat(";"), i < b.count { throw Transform.Fault.wrong }; return nil }; i = start }
        groups = 0
        let left = try half(), sign = here
        i += 1
        var both = false
        if sign == 60, here == 62 { i += 1; both = true }
        if sign == 0x2194 { both = true }
        guard both || [62, 60, 0x2192, 0x2190].contains(sign) else { throw Transform.Fault.wrong }
        groups = 0
        let right = try half()
        if !eat(";"), i < b.count { throw Transform.Fault.wrong }
        if !both, (sign == 60 || sign == 0x2190) != backwards { return nil }
        let p = backwards ? right : left, o = backwards ? left : right
        var r = Transform.Rule()
        let a = p.before ?? 0, z = p.after ?? p.items.count
        r.before = Array(p.items[..<a]); r.key = Array(p.items[a..<z]); r.after = Array(p.items[z...])
        (r.atStart, r.atEnd) = (p.atStart, p.atEnd)
        r.out = Array(o.items[(o.before ?? 0)..<(o.after ?? o.items.count)])
        if let c = o.cursor { r.cursor = c - (o.before ?? 0) }
        r.offset = o.offset
        return r
    }

    /// One side of a rule, up to what stands between the two or ends it; in parentheses, up to the closing one.
    private mutating func half(inside: Bool = false) throws -> Half {
        var out = Half(), last = 0 // where the thing starts that a `*` is about
        while true {
            space()
            guard i < b.count else { if inside { throw Transform.Fault.wrong }; break }
            let c = b[i]
            if c == 59 || c == 62 || c == 60 || c == 61 || c == 0x2190 || c == 0x2192 || c == 0x2194 { if inside { throw Transform.Fault.wrong }; break }
            if c == 41 { guard inside else { throw Transform.Fault.wrong }; break }
            if c == 35 { while i < b.count, b[i] != 10 { i += 1 }; continue }
            let from = out.items.count
            if atSet, !(c == 92 && b[i + 1] == 78) { let (r, t) = try set(); out.items.append(.set(RegexSet(r), t)); last = from; continue }
            i += 1
            switch c {
            case 92: out.items.append(.char(try escaped()))
            case 39:
                // Two are one; else all up to the next is as it stands.
                if here == 39 { i += 1; out.items.append(.char(39)); break }
                while true {
                    guard i < b.count else { throw Transform.Fault.wrong }
                    let c = b[i]
                    i += 1
                    if c == 39 { if here == 39 { i += 1 } else { break } }
                    out.items.append(.char(c))
                }
            case 40:
                groups += 1
                let n = groups, inner = try half(inside: true)
                i += 1
                out.items.append(.group(n, inner.items))
            case 38, 0x2206:
                guard let n = try name(), eat("(") else { throw Transform.Fault.wrong }
                let inner = try half(inside: true)
                i += 1
                out.items.append(.call(try TransformNames.all.make(n, false), inner.items))
            case 36:
                if here >= 49, here <= 57 { var n = 0; while here >= 48, here <= 57 { n = n * 10 + Int(here - 48); i += 1 }; out.items.append(.back(n)); break }
                let at = i, n = word()
                if n.isEmpty { i = at; out.atEnd = true; continue }
                guard let what = words[n] else { throw Transform.Fault.wrong }
                out.items += what
            case 46: out.items.append(.set(RegexSet(.not(.any([.category(1 << 24 | 1 << 23), .runs([10, 11, 13, 14, 0xffff, 0x10000])]))), []))
            case 42, 43, 63:
                guard last < out.items.count else { throw Transform.Fault.wrong }
                let x = Array(out.items[last...])
                out.items.removeSubrange(last...)
                out.items.append(.times(x, c == 43 ? 1 : 0, c == 63 ? 1 : .max))
                last = out.items.count
                continue
            case 123: if out.before != nil { throw Transform.Fault.wrong }; out.before = from; continue
            case 125: if out.after != nil { throw Transform.Fault.wrong }; out.after = from; continue
            case 124: if out.cursor != nil { throw Transform.Fault.wrong }; out.cursor = from; if out.offset > 0 { out.cursor = from }; continue
            case 64: if out.cursor == 0, from == 0 { out.offset -= 1 } else if out.cursor == nil { out.offset += 1 } else { throw Transform.Fault.wrong }; continue
            case 94: if from > 0 || out.atStart { throw Transform.Fault.wrong }; out.atStart = true; continue
            default: out.items.append(.char(c))
            }
            last = from
        }
        return out
    }
}

// MARK: Which there are

final class TransformNames: @unchecked Sendable {
    static let all = TransformNames()

    private var made: [String: Transform] = [:], failed: [String: Transform.Fault] = [:]
    /// Each name in small letters: a file and which way, or another name.
    private var known: [String: (file: Int, backwards: Bool)] = [:], alias: [String: String] = [:]
    private var scripts: Set<String> = []

    private init() {
        for l in _nativePart(1, 0).split(separator: "\n") {
            let p = l.split(separator: " ")
            if p.count == 2 { alias[String(p[0])] = String(p[1]) } else { known[String(p[0])] = (Int(p[1])!, p[2] == "<") }
            if let to = p[0].split(separator: "-", maxSplits: 1).last { scripts.insert(String(to)) }
        }
    }

    static func script(_ n: String) -> Int? { UnicodeKinds.all.script(named: n) }

    /// What a name stands for, or nil when it stands for nothing
    func ask(_ name: String, reverse: Bool) -> Transform? {
        do { return try find(name, reverse) } catch Transform.Fault.lacks(let what) { unready("applyingTransform(\"\(name)\"): \(what)") } catch { return nil }
    }
    func find(_ name: String, _ backwards: Bool) throws -> Transform {
        let key = (backwards ? "<" : ">") + name
        if let had = made[key] { return had }
        if let fault = failed[key] { throw fault }
        do { var r = TransformReader(Transform.scalars(name), backwards: backwards); let one = try r.compound(); made[key] = one; return one } catch let fault as Transform.Fault { failed[key] = fault; throw fault }
    }

    private static let inverse = ["lower": "Upper", "upper": "Lower", "title": "Lower", "nfc": "NFD", "nfd": "NFC", "nfkc": "NFKD", "nfkd": "NFKC", "fcc": "FCD", "fcd": "FCC", "null": "Null", "remove": "Null"]

    func make(_ n: TransformReader.Name, _ backwards: Bool) throws -> Transform {
        var n = n
        if backwards {
            if n.source.lowercased() == "any", let other = TransformNames.inverse[n.target.lowercased()] { n.target = other } else { (n.source, n.target) = (n.target, n.source) }
        }
        let one = try basic("\(n.source)-\(n.target)".lowercased() + (n.variant.isEmpty ? "" : "/" + n.variant.lowercased()), n)
        return n.filter == nil ? one : Transform(.many([one]), n.filter)
    }

    private func basic(_ key: String, _ n: TransformReader.Name) throws -> Transform {
        if let had = made[key] { return had }
        func keep(_ s: Transform.Step) -> Transform { let t = Transform(s); made[key] = t; return t }
        if let other = alias[key] { return try basic(other, n) }
        if let (file, back) = known[key] {
            var r = TransformReader(Transform.scalars(TransformNames.file(file)), backwards: back)
            let one = try r.rules()
            made[key] = one
            return one
        }
        switch key {
        case "any-null", "any-any": return keep(.none)
        case "any-remove": return keep(.remove)
        case "any-lower": return keep(.lower)
        case "any-upper": return keep(.upper)
        case "any-title": return keep(.title)
        case "any-nfc": return keep(.normal(1))
        case "any-nfd": return keep(.normal(0))
        case "any-nfkc": return keep(.normal(3))
        case "any-nfkd": return keep(.normal(2))
        case "any-name": return keep(.name)
        case "name-any": return keep(.named)
        case "any-breakinternal": return keep(.words)
        default: break
        }
        typealias H = Transform.Hex
        let java = H(from: "\\u", most: 4, halves: true), long = H(from: "\\U", least: 8, most: 8), plain = H(from: "U+"), xml = H(from: "&#x", to: ";", least: 1), ten = H(from: "&#", to: ";", base: 10, least: 1, most: 7), perl = H(from: "\\x{", to: "}", least: 1)
        switch key {
        case "any-hex", "any-hex/java": return keep(.hex([java]))
        case "any-hex/unicode": return keep(.hex([plain]))
        case "any-hex/c": return keep(.hex([java, long]))
        case "any-hex/xml": return keep(.hex([xml]))
        case "any-hex/xml10": return keep(.hex([ten]))
        case "any-hex/perl": return keep(.hex([perl]))
        case "any-hex/plain": return keep(.hex([H(from: "")]))
        case "hex-any": return keep(.plain([plain, java, long, xml, ten, perl]))
        case "hex-any/unicode": return keep(.plain([plain]))
        case "hex-any/java": return keep(.plain([java]))
        case "hex-any/c": return keep(.plain([java, long]))
        case "hex-any/xml": return keep(.plain([xml]))
        case "hex-any/xml10": return keep(.plain([ten]))
        case "hex-any/perl": return keep(.plain([perl]))
        default: break
        }
        if n.source.lowercased() == "any", TransformNames.script(n.target) != nil, scripts.contains(String(key.dropFirst(4))) { return keep(.script(n.target + (n.variant.isEmpty ? "" : "/" + n.variant))) }
        throw Transform.Fault.wrong
    }

    /// The files of one part, when it is asked for the first time
    nonisolated(unsafe) private static var parts: [Int: [String]] = [:]
    private static func file(_ n: Int) -> String {
        let part = n / 1000 + 1
        if parts[part] == nil { parts[part] = _nativePart(1, part).utf8.split(separator: 1, omittingEmptySubsequences: false).map { String(Substring($0)) } }
        return parts[part]![n % 1000]
    }
}

// A regular expression made into steps, and what walks over a text by them, going back to the last choice when a way ends.

struct RegexStep {
    enum Kind: UInt8 { case char, folded, set, any, anyLine, text, jump, split, splitLazy, save, at, same, sameFolded, line, cluster, run, runLazy, runAll, zero, loop, loopLazy, enter, look, lookNot, behind, behindNot, atomic, end, never, own, made }
    var kind: Kind, a = 0, b = 0, c = 0, d = 0
}

public final class RegexProgram: @unchecked Sendable {
    private(set) var steps: [RegexStep] = [], sets: [RegexSet] = [], bytes: [UInt8] = [], slots = 0
    public let groups: Int, names: [(String, Int)], options: RegexOptions
    /// Which bytes a match may begin with, when it can't be empty; the last bit is for all above 127.
    private(set) var firstLow: UInt64 = .max, firstHigh: UInt64 = .max, firstWide = true, fromStart = false

    /// Components of somebody's own, what is made of captures, and who is asked for a capture by a `Reference`.
    private(set) var owns: [RegexOwn] = [], makes: [(Any) throws -> Any?] = [], known: [ObjectIdentifier: Int] = [:]
    /// Which slot says what a group has, for those that have something else than their text; the whole is group 0.
    private(set) var held: [Int] = []
    fileprivate private(set) var ownSlots = 0
    private var references: [Int] = []

    public convenience init(_ pattern: String, _ o: RegexOptions = []) throws { try self.init(.pattern(pattern), o) }
    public init(_ tree: RegexTree, _ o: RegexOptions) throws {
        var p = RegexLayer()
        let (n, whole) = try p.node(tree, o)
        // What is said of the whole of it holds for how it is gone through too.
        var top = tree, now = o
        while case let .with(inner, on, off) = top { now = now.union(on).subtracting(off); top = inner }
        (groups, names, options) = (p.groups, p.names, now)
        slots = 2 * (groups + 1)
        maybe = [Bool](repeating: false, count: groups)
        RegexProgram.mark(n, false, &maybe)
        (owns, makes, known) = (p.owns, p.makes, p.known)
        references = p.references.map { [known] in known[$0] ?? 0 }
        ownSlots = slots
        if !owns.isEmpty || !makes.isEmpty {
            // Each component keeps what it gave, and each capture what was made of it.
            held = [whole.map { ownSlots + $0 } ?? -1] + p.held.enumerated().map { k, from in from >= 0 ? ownSlots + from : from == -2 ? ownSlots + owns.count + k : -1 }
            slots += owns.count + groups
        }
        emit(n)
        steps.append(RegexStep(kind: .end))
        var first = First()
        if first.add(n, self) {
            // An accented letter may be written as a plain one with its accent, and a line may end in two.
            if o.contains(.characters), first.wide { first.low |= 1 << 13; first.high |= 0x07fffffe07fffffe }
             (firstLow, firstHigh, firstWide) = (first.low, first.high, first.wide) }
        if case let .sequence(all) = n, case .at(.start)? = all.first { fromStart = true } else if case .at(.start) = n { fromStart = true }
    }

    /// For each group, whether it may take no part where the whole matches
    private(set) var maybe: [Bool] = []
    private static func mark(_ n: RegexNode, _ maybe: Bool, _ all: inout [Bool]) {
        switch n {
        case let .sequence(inner): for n in inner { mark(n, maybe, &all) }
        case let .choice(inner): for n in inner { mark(n, maybe || inner.count > 1, &all) }
        case let .group(n, k): all[k - 1] = maybe; mark(n, maybe, &all)
        case let .atomic(n), let .look(n, _, _): mark(n, maybe, &all)
        case let .times(n, low, _, _): mark(n, maybe || low == 0, &all)
        default: break
        }
    }
    private func add(_ k: RegexStep.Kind, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0) -> Int { steps.append(RegexStep(kind: k, a: a, b: b, c: c)); return steps.count - 1 }
    private func emit(_ n: RegexNode) {
        switch n {
        case .empty: break
        case .never: _ = add(.never)
        case let .char(c, folded): _ = add(folded ? .folded : .char, Int(c))
        case let .set(s): sets.append(s); _ = add(.set, sets.count - 1)
        case let .any(lines): _ = add(lines ? .any : .anyLine)
        case let .sequence(all):
            var i = 0
            while i < all.count {
                // Letters in a row are looked at as one.
                var j = i
                let from = bytes.count
                while j < all.count, case let .char(c, false) = all[j], let s = Unicode.Scalar(c) { bytes += UTF8.encode(s)!; j += 1 }
                if j - i > 1 { _ = add(.text, from, bytes.count - from); i = j; continue }
                bytes.removeLast(bytes.count - from)
                emit(all[i]); i += 1
            }
        case let .choice(all):
            var ends: [Int] = []
            for (i, n) in all.enumerated() {
                guard i < all.count - 1 else { emit(n); break }
                let s = add(.split)
                emit(n)
                ends.append(add(.jump))
                steps[s].a = steps.count
            }
            for e in ends { steps[e].a = steps.count }
        case let .group(n, k): _ = add(.save, 2 * k); emit(n); _ = add(.save, 2 * k + 1)
        case let .atomic(n): let s = add(.atomic); emit(n); _ = add(.end); steps[s].a = steps.count
        case let .look(n, ahead, not):
            let (low, high) = RegexProgram.width(n), s = add(ahead ? not ? .lookNot : .look : not ? .behindNot : .behind, 0, low, high)
            emit(n); _ = add(.end); steps[s].a = steps.count
        case let .same(k, folded): _ = add(folded ? .sameFolded : .same, k < 0 ? references[-1 - k] : k)
        case let .at(p): _ = add(.at, p.rawValue)
        case .line: _ = add(.line)
        case .cluster: _ = add(.cluster)
        case let .times(n, low, high, greed): times(n, low, high, greed)
        case let .own(k): _ = add(.own, k, ownSlots + k)
        case let .made(t, k, from): _ = add(.made, t, k, from); steps[steps.count - 1].d = ownSlots + owns.count + k - 1
        }
    }
    private func times(_ n: RegexNode, _ low: Int, _ high: Int, _ greed: RegexNode.Greed) {
        if high == 0 { return }
        switch n {
        case .char, .set, .any:
            _ = add(greed == .greedy ? .run : greed == .lazy ? .runLazy : .runAll, low, high)
            emit(n)
            return
        default: break
        }
        if greed == .possessive { return emit(.atomic(.times(n, low, high, .greedy))) }
        if low == 1, high == 1 { return emit(n) }
        let lazy = greed == .lazy
        if low == 0, high == 1 { let s = add(lazy ? .splitLazy : .split); emit(n); steps[s].a = steps.count; return }
        if high < 0, low <= 1, RegexProgram.width(n).0 > 0 {
            if low == 1 { emit(n) }
            let s = add(lazy ? .splitLazy : .split)
            emit(n)
            _ = add(.jump, s)
            steps[s].a = steps.count
            return
        }
        let slot = slots
        slots += 2
        _ = add(.zero, slot)
        let head = add(lazy ? .loopLazy : .loop, slot, low, high)
        _ = add(.enter, slot)
        emit(n)
        _ = add(.jump, head)
        // Where it goes on is after the jump: kept in the step that enters.
        steps[head + 1].b = steps.count
    }
    /// The fewest and the most characters that it can take; the most is -1 when there is no end.
    static func width(_ n: RegexNode) -> (Int, Int) {
        switch n {
        case .empty, .at, .look, .never, .made: return (0, 0)
        case .char, .set, .any: return (1, 1)
        case let .sequence(all): var r = (0, 0); for n in all { let w = width(n); r.0 += w.0; r.1 = r.1 < 0 || w.1 < 0 ? -1 : r.1 + w.1 }; return r
        case let .choice(all): var r = (Int.max, 0); for n in all { let w = width(n); r.0 = min(r.0, w.0); r.1 = r.1 < 0 || w.1 < 0 ? -1 : max(r.1, w.1) }; return r
        case let .group(n, _), let .atomic(n): return width(n)
        case let .times(n, low, high, _): let w = width(n); return (w.0 * low, w.1 == 0 ? 0 : high < 0 || w.1 < 0 ? -1 : w.1 * high)
        case .same, .own: return (0, -1)
        case .line: return (1, 2)
        case .cluster: return (1, -1)
        }
    }
    private struct First {
        var low: UInt64 = 0, high: UInt64 = 0, wide = false
        mutating func add(_ c: UInt32) { if c < 64 { low |= 1 << UInt64(c) } else if c < 128 { high |= 1 << UInt64(c - 64) } else { wide = true } }
        /// Whether it is certain that one of these begins it.
        mutating func add(_ n: RegexNode, _ p: RegexProgram) -> Bool {
            switch n {
            case let .char(c, folded): add(c); if folded { add(RegexSet.upper(c)); wide = true }; return true
            case let .set(s): low |= s.low; high |= s.high; wide = true; return true
            case .any, .line, .cluster: low = .max; high = .max; wide = true; return true
            case let .sequence(all): for n in all { if add(n, p) { return true } }; return false
            case let .choice(all): var yes = true; for n in all where !add(n, p) { yes = false }; return yes
            case let .group(n, _), let .atomic(n): return add(n, p)
            case let .times(n, least, _, _): return add(n, p) && least > 0
            case .never: return true
            case .empty, .at, .look, .made: return false
            case .same, .own: low = .max; high = .max; wide = true; return false
            }
        }
    }
}

/// One text being looked through. Places are in bytes of UTF-8.
public struct RegexMatcher {
    private struct Frame { var step: Int, at: Int, low: Int }
    private let p: RegexProgram, b: UnsafeBufferPointer<UInt8>, characters: Bool, unix: Bool
    /// What is looked through, and what is looked at around it: `edges` says that its ends are the ends of the text.
    public let from: Int, to: Int
    private let edges: Bool, seen: Bool
    private(set) var slots: [Int]
    private var frames: [Frame] = []
    private var searchedFrom = 0
    /// The text itself, for the components of somebody's own; what those gave and what was made of captures; and what one of them threw.
    private let whole: String?
    private(set) var given: [Any] = []
    public private(set) var failure: (any Error)?
    static let most = 2_000_000

    public init(_ p: RegexProgram, _ b: UnsafeBufferPointer<UInt8>, _ from: Int, _ to: Int, edges: Bool = true, seen: Bool = false, whole: String? = nil) {
        self.whole = whole
        (self.p, self.b, self.from, self.to, self.edges, self.seen) = (p, b, from, to, edges, seen)
        characters = p.options.contains(.characters)
        unix = p.options.contains(.unixLines)
        slots = [Int](repeating: -1, count: p.slots)
    }
    /// Where group `i` is, or nil when it took no part.
    public func group(_ i: Int) -> Range<Int>? { let a = slots[2 * i], z = slots[2 * i + 1]; return a < 0 || z < a ? nil : a..<z }
    /// What group `i` has where that isn't its text
    func value(_ i: Int) -> Any? { p.held.isEmpty || p.held[i] < 0 || slots[p.held[i]] < 0 ? nil : given[slots[p.held[i]]] }

    /// The first match from a place on.
    public mutating func find(_ start: Int, anchored: Bool = false, whole: Bool = false) -> Bool {
        var at = start
        searchedFrom = start
        while at <= to {
            if !anchored {
                while at < to {
                    let c = b[at]
                    if c < 64 ? p.firstLow >> UInt64(c) & 1 == 1 : c < 128 ? p.firstHigh >> UInt64(c - 64) & 1 == 1 : c >= 0xc0 && p.firstWide { break }
                    at = characters ? nextCharacter(at) : at + 1
                }
                if at == to, !(p.firstLow == .max && p.firstHigh == .max && p.firstWide) { return false }
            }
            if attempt(at, whole) { return true }
            if failure != nil { return false }
            if anchored || p.fromStart && at >= from { return false }
            if at >= to { return false }
            at = characters ? nextCharacter(at) : next(at)
        }
        return false
    }
    private mutating func attempt(_ at: Int, _ whole: Bool) -> Bool {
        for i in 0..<slots.count { slots[i] = -1 }
        frames.removeAll(keepingCapacity: true)
        if !given.isEmpty { given.removeAll(keepingCapacity: true) }
        var end = at, start = 0
        while true {
            guard let e = run(start, &end, 0) else { return false }
            if !whole || e == to { (slots[0], slots[1]) = (at, e); return true }
            guard back(&end, 0) else { return false }
            start = -1
        }
    }

    // MARK: Characters

    @inline(__always) private func next(_ i: Int) -> Int { let c = b[i]; return i + (c < 0x80 ? 1 : c < 0xe0 ? 2 : c < 0xf0 ? 3 : 4) }
    @inline(__always) private func before(_ i: Int) -> Int { var k = i - 1; while k > 0, b[k] & 0xc0 == 0x80 { k -= 1 }; return k }
    @inline(__always) private func scalar(_ i: Int) -> UInt32 {
        let c = UInt32(b[i])
        if c < 0x80 { return c }
        if c < 0xe0 { return (c & 31) << 6 | UInt32(b[i + 1] & 63) }
        if c < 0xf0 { return (c & 15) << 12 | UInt32(b[i + 1] & 63) << 6 | UInt32(b[i + 2] & 63) }
        return (c & 7) << 18 | UInt32(b[i + 1] & 63) << 12 | UInt32(b[i + 2] & 63) << 6 | UInt32(b[i + 3] & 63)
    }
    private func nextCharacter(_ i: Int) -> Int {
        if i + 1 >= to { return to }
        if b[i] < 0x80, b[i + 1] < 0x80 { return b[i] == 13 && b[i + 1] == 10 ? i + 2 : i + 1 }
        // What goes with the one before it is seldom longer than this.
        var end = min(to, i + 64)
        while end < to, b[end] & 0xc0 == 0x80 { end -= 1 }
        let s = String(decoding: UnsafeBufferPointer(rebasing: b[i..<end]), as: UTF8.self)
        return i + s[s.startIndex..<s.index(after: s.startIndex)].utf8.count
    }
    private func isNewline(_ c: UInt32) -> Bool { unix ? c == 10 : c >= 10 && c <= 13 || c == 0x85 || c == 0x2028 || c == 0x2029 }

    /// Where one character ends that the step takes, or -1.
    @inline(__always) private func take(_ s: RegexStep, _ at: Int) -> Int {
        guard at < to else { return -1 }
        let c = scalar(at)
        if characters {
            let end = nextCharacter(at)
            if end != next(at) {
                // The two that end a line are neither of them, and have the kinds that any end of a line has.
                if c == 13 { return s.kind == .any || s.kind == .set && p.sets[s.a].contains(0x85) ? end : -1 }
                // Several scalars as one: a set or a letter doesn't take it, unless they are one letter with its accent.
                switch s.kind {
                case .any: return end
                case .anyLine: return isNewline(c) ? -1 : end
                case .set: return (composed(at, end).map { p.sets[s.a].contains($0) } ?? RegexSet.has(c, p.sets[s.a].rule, many: true)) ? end : -1
                case .char: return composed(at, end) == UInt32(s.a) ? end : -1
                default: return composed(at, end).map(RegexSet.fold) == UInt32(s.a) ? end : -1
                }
            }
        }
        let yes: Bool
        switch s.kind {
        case .char: yes = c == UInt32(truncatingIfNeeded: s.a)
        case .folded: yes = c == UInt32(truncatingIfNeeded: s.a) || RegexSet.fold(c) == UInt32(truncatingIfNeeded: s.a)
        case .set: yes = p.sets[s.a].contains(c)
        case .any: yes = true
        default: yes = !isNewline(c)
        }
        return yes ? next(at) : -1
    }
    private func composed(_ a: Int, _ z: Int) -> UInt32? { RegexSet.composed(String(decoding: UnsafeBufferPointer(rebasing: b[a..<z]), as: UTF8.self)) }
    private func isWord(_ i: Int) -> Bool { RegexSet.has(scalar(i), .word) }

    private func isKept(_ i: Int) -> Bool { let c = scalar(i); return Unicode.Scalar(c)?.properties.isGraphemeExtend ?? false || RegexSet.category(c) == 26 }

    private func holds(_ place: RegexNode.Place, _ at: Int) -> Bool {
        let start = edges ? from : 0, end = edges ? to : b.count
        switch place {
        case .start: return at == start
        case .end: return at == end
        case .last, .last10:
            if at == end { return true }
            guard at < end else { return false }
            let c = scalar(at)
            guard place == .last10 ? c == 10 : isNewline(c) else { return false }
            let n = next(at)
            return n == end && !(c == 10 && at > start && b[at - 1] == 13 && place == .last) || c == 13 && n + 1 == end && b[n] == 10
        case .lineStart:
            if at == start { return true }
            if at >= end, at > end || !p.options.contains(.swift) { return false }
            let k = before(at)
            if at == end { return isNewline(scalar(k)) }
            return isNewline(scalar(k)) && !(b[k] == 13 && b[at] == 10)
        case .lineEnd: return at == end || isNewline(scalar(at)) && (unix || !(b[at] == 10 && at > start && b[at - 1] == 13))
        case .from: return at == searchedFrom
        case .word, .notWord:
            // What only goes with the character before it, a mark or a sign that isn't seen, divides nothing.
            let low = seen ? 0 : from, high = seen ? b.count : to
            if at < high, b[at] >= 0xC2, isKept(at) { return place == .notWord }
            var k = at, was = false
            while k > low { k = before(k); if b[k] < 0xC2 || !isKept(k) { was = isWord(k); break } }
            return (was != (at < high && isWord(at))) == (place == .word)
        case .edge, .notEdge: return (at == from || at == to || nextCharacter(beforeCharacter(at)) == at) == (place == .edge)
        case .wideWord, .notWideWord: return wide(at) == (place == .wideWord)
        }
    }
    /// Whether words, as Unicode divides a text into them, meet here: letters and digits stay together over an apostrophe or a point.
    private func wide(_ at: Int) -> Bool {
        if at == from || at == to { return true }
        if b[at] >= 0xC2, isKept(at), b[before(at)] != 10, b[before(at)] != 13 { return false }
        if scalar(before(at)) == 0x200d, Unicode.Scalar(scalar(at))?.properties.isEmoji ?? false { return false }
        let a = scalar(before(at)), c = scalar(at), aw = RegexSet.has(a, .word), cw = RegexSet.has(c, .word)
        if aw && cw {
            guard p.options.contains(.swift), a >= 0x3040 || c >= 0x3040 else { return false }
            // Nothing here knows the words of Chinese and Japanese: each letter of theirs is one, but for those of katakana.
            func alone(_ x: UInt32) -> Bool { x >= 0x3400 && x <= 0x9fff || x >= 0x3040 && x <= 0x309f || x >= 0xf900 && x <= 0xfaff || x >= 0x20000 && x <= 0x3ffff }
            func katakana(_ x: UInt32) -> Bool { x >= 0x30a0 && x <= 0x30ff || x >= 0x31f0 && x <= 0x31ff || x >= 0xff66 && x <= 0xff9f }
            return alone(a) || alone(c) || katakana(a) != katakana(c)
        }
        func joins(_ x: UInt32, digits: Bool) -> Bool { x == 46 || x == 39 || x == 0x2019 || (digits ? x == 44 || x == 59 : x == 58 || x == 0xb7) }
        func isDigit(_ i: Int) -> Bool { RegexSet.category(scalar(i)) == 8 }
        if aw, next(at) < to, isWord(next(at)), joins(c, digits: isDigit(before(at))), isDigit(before(at)) == isDigit(next(at)) { return false }
        let k = before(at)
        if cw, k > from, isWord(before(k)), joins(a, digits: isDigit(at)), isDigit(before(k)) == isDigit(at) { return false }
        if !aw, !cw { return !(a == 32 && c == 32) && !(a == 13 && c == 10) }
        return true
    }

    // MARK: Walking

    @inline(__always) private mutating func set(_ slot: Int, _ v: Int) { if slots[slot] != v { frames.append(Frame(step: -1 - slot, at: slots[slot], low: 0)); slots[slot] = v } }

    /// Takes up the last choice that is left. What was kept since is put back. The step to go on from is left in `resume`.
    private var resume = 0
    private mutating func back(_ at: inout Int, _ base: Int) -> Bool {
        while frames.count > base {
            let i = frames.count - 1, f = frames[i]
            if f.step < 0 { slots[-1 - f.step] = f.at; frames.removeLast(); continue }
            if f.low < 0 {
                frames.removeLast()
                if f.low < -1 {
                    // A lazy run, that takes one more.
                    let n = take(p.steps[f.step + 1], f.at)
                    guard n >= 0 else { continue }
                    let left = f.low == -2 ? -2 : f.low + 1
                    if left != -3 { frames.append(Frame(step: f.step, at: n, low: left)) }
                    at = n; resume = f.step + 2
                    return true
                }
                at = f.at; resume = f.step
                return true
            }
            // A run of characters, that gives one back.
            var k = characters ? beforeCharacter(f.at) : before(f.at)
            let after = p.steps[f.step]
            if after.kind == .char, after.a < 128 { let c = UInt8(after.a); while k > f.low, b[k] != c { k = characters ? beforeCharacter(k) : before(k) } }
            else if after.kind == .text { let c = p.bytes[after.a]; if c < 128 { while k > f.low, b[k] != c { k = characters ? beforeCharacter(k) : before(k) } } }
            if k > f.low { frames[i].at = k } else { frames.removeLast() }
            at = k; resume = f.step
            return true
        }
        return false
    }
    private func beforeCharacter(_ i: Int) -> Int {
        if i >= 2, b[i - 1] < 0x80, i >= to || b[i] < 0x80 { return b[i - 1] == 10 && b[i - 2] == 13 ? i - 2 : i - 1 }
        var from = max(self.from, i - 64)
        while b[from] & 0xc0 == 0x80 { from += 1 }
        let s = String(decoding: UnsafeBufferPointer(rebasing: b[from..<i]), as: UTF8.self)
        return i - String(s.last!).utf8.count
    }

    /// Goes from a step to the `end` of what it is in, and says where in the text that is.
    private mutating func run(_ start: Int, _ place: inout Int, _ base: Int) -> Int? {
        var i = start, at = place
        if start < 0 { i = resume }
        while true {
            let s = p.steps[i]
            var ok = true
            switch s.kind {
            case .char, .folded, .set, .any, .anyLine: let n = take(s, at); if n < 0 { ok = false } else { at = n; i += 1 }
            case .text:
                if at + s.b > to { ok = false; break }
                var k = 0
                while k < s.b, b[at + k] == p.bytes[s.a + k] { k += 1 }
                if k == s.b, !characters || at + k >= to || b[at + k] < 0x80 && !(b[at + k] == 10 && b[at + k - 1] == 13) || isEdge(at, at + k) { at += k; i += 1 } else { ok = false }
            case .jump: i = s.a
            case .split: frames.append(Frame(step: s.a, at: at, low: -1)); i += 1
            case .splitLazy: frames.append(Frame(step: i + 1, at: at, low: -1)); i = s.a
            case .save: set(s.a, at); i += 1
            case .at: if holds(RegexNode.Place(rawValue: s.a)!, at) { i += 1 } else { ok = false }
            case .same, .sameFolded:
                guard let g = group(s.a) else { ok = false; break }
                if s.kind == .same {
                    var k = 0
                    while k < g.count, at + k < to, b[at + k] == b[g.lowerBound + k] { k += 1 }
                    if k == g.count { at += k; i += 1 } else { ok = false }
                } else {
                    var x = g.lowerBound, y = at
                    while x < g.upperBound, y < to, RegexSet.fold(scalar(x)) == RegexSet.fold(scalar(y)) { x = next(x); y = next(y) }
                    if x == g.upperBound { at = y; i += 1 } else { ok = false }
                }
            case .line:
                if at < to, b[at] == 13, at + 1 < to, b[at + 1] == 10 { at += 2; i += 1 } else if at < to, case let c = scalar(at), c >= 10 && c <= 13 || c == 0x85 || c == 0x2028 || c == 0x2029 { at = next(at); i += 1 } else { ok = false }
            case .cluster: if at < to { at = nextCharacter(at); i += 1 } else { ok = false }
            case .run, .runAll:
                let one = p.steps[i + 1]
                var n = 0, low = at
                if one.kind == .set, !characters {
                    let set = p.sets[one.a]
                    while n != s.b, at < to {
                        let c = b[at]
                        if c < 128 { guard c < 64 ? set.low >> UInt64(c) & 1 == 1 : set.high >> UInt64(c - 64) & 1 == 1 else { break }; at += 1 } else { guard set.contains(scalar(at)) else { break }; at = next(at) }
                        n += 1
                        if n == s.a { low = at }
                    }
                } else {
                    while n != s.b { let e = take(one, at); if e < 0 { break }; at = e; n += 1; if n == s.a { low = at } }
                }
                i += 2
                if n < s.a { ok = false } else if s.kind == .run, at > low { frames.append(Frame(step: i, at: at, low: low)) }
            case .runLazy:
                let one = p.steps[i + 1]
                var n = 0
                while n < s.a { let e = take(one, at); if e < 0 { ok = false; break }; at = e; n += 1 }
                if ok {
                    // How many more there may be is kept below -2; -2 itself is no end.
                    let more = s.b < 0 ? -2 : -3 - (s.b - s.a)
                    if more != -3 { frames.append(Frame(step: i, at: at, low: more)) }
                    i += 2
                }
            case .zero: set(s.a, 0); set(s.a + 1, -1); i += 1
            case .loop, .loopLazy:
                let n = slots[s.a], exit = p.steps[i + 1].b
                if n < s.b { i += 1 } else if n == s.c || slots[s.a + 1] == at { i = exit }
                else if s.kind == .loop { frames.append(Frame(step: exit, at: at, low: -1)); i += 1 } else { frames.append(Frame(step: i + 1, at: at, low: -1)); i = exit }
            case .enter: set(s.a, slots[s.a] + 1); set(s.a + 1, at); i += 1
            case .atomic, .look, .lookNot:
                let mark = frames.count
                var there = at
                let e = run(i + 1, &there, mark)
                if s.kind == .lookNot { undo(mark); if e == nil { i = s.a } else { ok = false } }
                else if let e { keep(mark); if s.kind == .atomic { at = e }; i = s.a } else { ok = false }
            case .behind, .behindNot:
                var k = at, n = 0, found = false
                // It sees what is before where the search began, whatever the edges are.
                let mark = frames.count, low = 0
                while !found, s.c < 0 || n <= s.c {
                    if n >= s.b {
                        var there = k
                        var e = run(i + 1, &there, mark)
                        while let x = e, x != at { e = back(&there, mark) ? run(-1, &there, mark) : nil }
                        if e != nil { found = true; break }
                    }
                    if k <= low { break }
                    k = before(k); n += 1
                }
                if s.kind == .behind, found { keep(mark); i = s.a } else { undo(mark); if s.kind == .behindNot, !found { i = s.a } else { ok = false } }
            case .end: place = at; return at
            case .never: ok = false
            case .own:
                do {
                    let t = self.whole!, u = t.utf8, place = u.index(u.startIndex, offsetBy: at), bounds = u.index(place, offsetBy: from - at)..<u.index(place, offsetBy: to - at)
                    guard let (end, one) = try p.owns[s.a](t, place, bounds) else { ok = false; break }
                    given.append(one); set(s.b, given.count - 1)
                    at += u.distance(from: place, to: end); i += 1
                } catch { failure = error }
            case .made:
                do {
                    let g = group(s.b)!
                    let one: Any = s.c >= 0 ? given[slots[p.ownSlots + s.c]] : { let u = self.whole!.utf8; let a = u.index(u.startIndex, offsetBy: g.lowerBound); return self.whole![a..<u.index(a, offsetBy: g.count)] }()
                    guard let made = try p.makes[s.a](one) else { ok = false; break }
                    given.append(made); set(s.d, given.count - 1); i += 1
                } catch { failure = error }
            }
            if failure != nil { undo(base); return nil }
            if ok { if frames.count < RegexMatcher.most { continue }; undo(base); return nil }
            guard back(&at, base) else { return nil }
            i = resume
        }
    }
    private func isEdge(_ a: Int, _ z: Int) -> Bool { var k = a; while k < z { k = nextCharacter(k) }; return k == z }
    private mutating func undo(_ mark: Int) { while frames.count > mark { let f = frames.removeLast(); if f.step < 0 { slots[-1 - f.step] = f.at } } }
    /// Lets go of the choices since, but not of what has to be put back.
    private mutating func keep(_ mark: Int) {
        var k = mark
        for i in mark..<frames.count where frames[i].step < 0 { frames[k] = frames[i]; k += 1 }
        frames.removeLast(frames.count - k)
    }
}

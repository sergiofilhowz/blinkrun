// Swift's own `Regex`, which needs only the standard library.
// The compiler makes a literal with `Regex(literal:make:)`; what is made from a text while running finds by itself how its output is put together.

public protocol RegexComponent<RegexOutput> {
    associatedtype RegexOutput
    var regex: Regex<RegexOutput> { get }
}

public struct RegexWordBoundaryKind: Hashable, Sendable {
    let simple: Bool
    /// Between a letter and what isn't one, as `\b` is elsewhere.
    public static var simple: Self { Self(simple: true) }
    /// Where Unicode says that words end, which is what a literal has when it isn't told.
    public static var `default`: Self { Self(simple: false) }
}
public struct RegexSemanticLevel: Hashable, Sendable {
    let scalars: Bool
    public static var graphemeCluster: Self { Self(scalars: false) }
    public static var unicodeScalar: Self { Self(scalars: true) }
}

public struct Regex<Output>: RegexComponent, @unchecked Sendable {
    private let pattern: String, make: ([Range<String.Index>?], Substring, RegexProgram) -> Output
    private var options: RegexOptions
    private var program: RegexProgram

    public var regex: Regex<Output> { self }

    /// For the compiler: `make` puts the texts of the groups together, the whole match first. The literal was checked when it was compiled.
    public init(literal pattern: String, make: @escaping ([Substring?]) -> Output) {
        self.pattern = pattern
        self.make = { all, text, _ in make(all.map { $0.map { text.base[$0] } }) }
        options = [.characters, .swift, .wideWords]
        program = try! RegexProgram(pattern, options)
    }
    private init(checked pattern: String, _ make: @escaping (RegexProgram) -> (([Range<String.Index>?], Substring, RegexProgram) -> Output)?) throws {
        self.pattern = pattern
        options = [.characters, .swift, .wideWords]
        program = try RegexProgram(pattern, options)
        guard let made = make(program) else { throw RegexFault(text: "Cannot convert the captures of the pattern to \(Output.self)", at: 0) }
        self.make = made
    }
    public init(_ pattern: String, as: Output.Type = Output.self) throws {
        try self.init(checked: pattern) { p in
            guard let shape = Shape<Output>(pattern, p.options) else { return nil }
            return { all, text, _ in shape.make(all.map { $0.map { text.base[$0] } }) }
        }
    }
    public init(verbatim s: String) where Output == Substring {
        self.init(literal: s.map { $0.isLetter || $0.isNumber || $0.isWhitespace ? String($0) : "\\" + String($0) }.joined()) { $0[0]! }
    }
    public func contains(captureNamed name: String) -> Bool { program.names.contains { $0.0 == name } }

    // MARK: Options

    private func with(_ o: RegexOptions, _ on: Bool) -> Self {
        var r = self
        if on { r.options.insert(o) } else { r.options.remove(o) }
        r.program = try! RegexProgram(pattern, r.options)
        return r
    }
    public func ignoresCase(_ on: Bool = true) -> Self { with(.ignoreCase, on) }
    public func anchorsMatchLineEndings(_ on: Bool = true) -> Self { with(.lines, on) }
    public func dotMatchesNewlines(_ on: Bool = true) -> Self { with(.dotAll, on) }
    public func wordBoundaryKind(_ k: RegexWordBoundaryKind) -> Self { with(.wideWords, !k.simple) }
    public func matchingSemantics(_ l: RegexSemanticLevel) -> Self { with(.characters, !l.scalars) }

    // MARK: Matches

    @dynamicMemberLookup public struct Match {
        public let output: Output, range: Range<String.Index>
        /// The one that the compiler reads `.1` and the names of groups by.
        public subscript<T>(dynamicMember path: KeyPath<Output, T>) -> T { output[keyPath: path] }
        public var `0`: Substring { text[range] }
        fileprivate let text: String
    }
    private func match(_ m: RegexMatcher, _ text: Substring) -> Match {
        let s = text.base.utf8
        func place(_ i: Int) -> String.Index { s.index(s.startIndex, offsetBy: i) }
        let all = (0...program.groups).map { m.group($0).map { place($0.lowerBound)..<place($0.upperBound) } }
        return Match(output: make(all, text, program), range: all[0]!, text: text.base)
    }
    /// Goes over the matches from the start on, until it is told to stop.
    func each(_ text: Substring, anchored: Bool = false, whole: Bool = false, _ f: (Match) -> Bool) {
        var base = text.base
        let s = base.utf8, from = s.distance(from: s.startIndex, to: text.startIndex), to = from + text.utf8.count
        // The matches are made once the bytes are let go.
        var from2 = from
        while true {
            let one: RegexMatcher? = base.withUTF8 { b in var m = RegexMatcher(program, b, from, to); return m.find(from2, anchored: anchored, whole: whole) ? m : nil }
            guard let one, let r = one.group(0) else { return }
            if !f(match(one, text)) || anchored { return }
            if r.isEmpty {
                // The next one starts a whole character on.
                guard r.upperBound < to else { return }
                let at = base.utf8.index(base.startIndex, offsetBy: r.upperBound)
                from2 = base.utf8.distance(from: base.startIndex, to: options.contains(.characters) ? base.index(after: at) : base.unicodeScalars.index(after: at))
            } else { from2 = r.upperBound }
        }
    }
    private func first(_ s: Substring, anchored: Bool = false, whole: Bool = false) -> Match? { var one: Match?; each(s, anchored: anchored, whole: whole) { one = $0; return false }; return one }
    public func firstMatch(in s: String) throws -> Match? { first(s[...]) }
    public func firstMatch(in s: Substring) throws -> Match? { first(s) }
    public func wholeMatch(in s: String) throws -> Match? { first(s[...], anchored: true, whole: true) }
    public func wholeMatch(in s: Substring) throws -> Match? { first(s, anchored: true, whole: true) }
    public func prefixMatch(in s: String) throws -> Match? { first(s[...], anchored: true) }
    public func prefixMatch(in s: Substring) throws -> Match? { first(s, anchored: true) }
}
extension RegexFault: CustomStringConvertible { var description: String { text } }

/// How a tuple is made from the texts of the groups. Those that may take no part are optional in it, and it has to have been written so.
private struct Shape<Output> {
    let optional: [Bool]
    init?(_ pattern: String, _ o: RegexOptions) {
        var p = RegexParser(pattern, o)
        guard let n = try? p.parse(), p.groups < 7 else { return nil }
        var all = [Bool](repeating: false, count: p.groups)
        Shape.mark(n, false, &all)
        optional = all
        if Shape.put([Substring](repeating: "", count: all.count + 1), all) == nil { return nil }
    }
    private static func mark(_ n: RegexNode, _ maybe: Bool, _ all: inout [Bool]) {
        switch n {
        case let .sequence(inner): for n in inner { mark(n, maybe, &all) }
        case let .choice(inner): for n in inner { mark(n, maybe || inner.count > 1, &all) }
        case let .group(n, k): all[k - 1] = maybe; mark(n, maybe, &all)
        case let .atomic(n): mark(n, maybe, &all)
        case let .look(n, _, _): mark(n, maybe, &all)
        case let .times(n, low, _, _): mark(n, maybe || low == 0, &all)
        default: break
        }
    }
    func make(_ all: [Substring?]) -> Output { Shape.put(all, optional)! }

    /// A tuple goes to one of other types as well, so they are compared; one with names is only asked whether it can be had.
    private static func same<T>(_ t: T) -> Output? { T.self == Output.self || "\(Output.self)".contains(":" as Character) ? t as? Output : nil }
    private static func put(_ x: [Substring?], _ o: [Bool]) -> Output? {
        let a = x[0]!
        if x.count == 1 { return same(a) }
        return o[0] ? two(x, o, a, x[1]) : x[1].flatMap { two(x, o, a, $0) }
    }
    private static func two<B>(_ x: [Substring?], _ o: [Bool], _ a: Substring, _ b: B) -> Output? {
        if x.count == 2 { return same((a, b)) }
        return o[1] ? three(x, o, a, b, x[2]) : x[2].flatMap { three(x, o, a, b, $0) }
    }
    private static func three<B, C>(_ x: [Substring?], _ o: [Bool], _ a: Substring, _ b: B, _ c: C) -> Output? {
        if x.count == 3 { return same((a, b, c)) }
        return o[2] ? four(x, o, a, b, c, x[3]) : x[3].flatMap { four(x, o, a, b, c, $0) }
    }
    private static func four<B, C, D>(_ x: [Substring?], _ o: [Bool], _ a: Substring, _ b: B, _ c: C, _ d: D) -> Output? {
        if x.count == 4 { return same((a, b, c, d)) }
        return o[3] ? five(x, o, a, b, c, d, x[4]) : x[4].flatMap { five(x, o, a, b, c, d, $0) }
    }
    private static func five<B, C, D, E>(_ x: [Substring?], _ o: [Bool], _ a: Substring, _ b: B, _ c: C, _ d: D, _ e: E) -> Output? {
        if x.count == 5 { return same((a, b, c, d, e)) }
        return o[4] ? six(x, o, a, b, c, d, e, x[5]) : x[5].flatMap { six(x, o, a, b, c, d, e, $0) }
    }
    private static func six<B, C, D, E, F>(_ x: [Substring?], _ o: [Bool], _ a: Substring, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F) -> Output? {
        if x.count == 6 { return same((a, b, c, d, e, f)) }
        return o[5] ? same((a, b, c, d, e, f, x[6])) : x[6].flatMap { same((a, b, c, d, e, f, $0)) }
    }
}

// MARK: Outputs that are only known while running

public struct AnyRegexOutput: RandomAccessCollection, @unchecked Sendable {
    public struct Element {
        public let name: String?, range: Range<String.Index>?
        fileprivate let text: String
        public var substring: Substring? { range.map { text[$0] } }
        public var value: Any? { substring }
    }
    private let all: [Element]
    fileprivate init(_ ranges: [Range<String.Index>?], _ text: String, _ names: [(String, Int)]) { all = ranges.enumerated().map { i, r in Element(name: names.first { $0.1 == i }?.0, range: r, text: text) } }
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { all[i] }
    public subscript(name: String) -> Element? { all.first { $0.name == name } }
}
extension Regex where Output == AnyRegexOutput {
    public init(_ pattern: String) throws { try self.init(checked: pattern) { _ in { AnyRegexOutput($0, $1.base, $2.names) } } }
}
extension Regex.Match where Output == AnyRegexOutput {
    public subscript(name: String) -> AnyRegexOutput.Element? { output[name] }
    public subscript(i: Int) -> AnyRegexOutput.Element { output[i] }
    public var count: Int { output.count }
}

// MARK: What texts have

extension BidirectionalCollection where SubSequence == Substring {
    public func firstMatch<R: RegexComponent>(of r: R) -> Regex<R.RegexOutput>.Match? { try? r.regex.firstMatch(in: self[...]) }
    public func wholeMatch<R: RegexComponent>(of r: R) -> Regex<R.RegexOutput>.Match? { try? r.regex.wholeMatch(in: self[...]) }
    public func prefixMatch<R: RegexComponent>(of r: R) -> Regex<R.RegexOutput>.Match? { try? r.regex.prefixMatch(in: self[...]) }
    public func matches<R: RegexComponent>(of r: R) -> [Regex<R.RegexOutput>.Match] { var all: [Regex<R.RegexOutput>.Match] = []; r.regex.each(self[...]) { all.append($0); return true }; return all }
    public func contains<R: RegexComponent>(_ r: R) -> Bool { firstMatch(of: r) != nil }
    public func starts<R: RegexComponent>(with r: R) -> Bool { prefixMatch(of: r) != nil }
    public func firstRange<R: RegexComponent>(of r: R) -> Range<String.Index>? { firstMatch(of: r)?.range }
    public func ranges<R: RegexComponent>(of r: R) -> [Range<String.Index>] { matches(of: r).map { $0.range } }
    public func trimmingPrefix<R: RegexComponent>(_ r: R) -> Substring { let s = self[...]; return prefixMatch(of: r).map { s[$0.range.upperBound...] } ?? s }
    public func split<R: RegexComponent>(separator r: R, maxSplits: Int = .max, omittingEmptySubsequences omit: Bool = true) -> [Substring] {
        let s = self[...]
        var out: [Substring] = [], from = s.startIndex, n = 0
        if maxSplits > 0 {
            r.regex.each(s) { m in
                if !(omit && from == m.range.lowerBound) { out.append(s[from..<m.range.lowerBound]); n += 1 }
                from = m.range.upperBound
                return n < maxSplits
            }
        }
        if !(omit && from == s.endIndex) { out.append(s[from...]) }
        return out
    }
}
extension RangeReplaceableCollection where Self: BidirectionalCollection, SubSequence == Substring {
    /// The matches in a part of the text, each one changed for what `f` gives.
    private func changed<R: RegexComponent>(_ r: R, _ part: Substring, _ most: Int, _ f: (Regex<R.RegexOutput>.Match) throws -> String) rethrows -> Self {
        var found: [Regex<R.RegexOutput>.Match] = []
        if most > 0 { r.regex.each(part) { found.append($0); return found.count < most } }
        if found.isEmpty { return self }
        let s = self[...]
        var out = "", from = s.startIndex
        for m in found { out += s[from..<m.range.lowerBound]; out += try f(m); from = m.range.upperBound }
        out += s[from...]
        return Self(out)
    }
    public func replacing<R: RegexComponent, C: Collection>(_ r: R, with new: C, subrange: Range<Index>, maxReplacements: Int = .max) -> Self where C.Element == Element { let new = String(new); return changed(r, self[subrange], maxReplacements) { _ in new } }
    public func replacing<R: RegexComponent, C: Collection>(_ r: R, with new: C, maxReplacements: Int = .max) -> Self where C.Element == Element { let new = String(new); return changed(r, self[...], maxReplacements) { _ in new } }
    public func replacing<R: RegexComponent, C: Collection>(_ r: R, subrange: Range<Index>, maxReplacements: Int = .max, with f: (Regex<R.RegexOutput>.Match) throws -> C) rethrows -> Self where C.Element == Element { try changed(r, self[subrange], maxReplacements) { String(try f($0)) } }
    public func replacing<R: RegexComponent, C: Collection>(_ r: R, maxReplacements: Int = .max, with f: (Regex<R.RegexOutput>.Match) throws -> C) rethrows -> Self where C.Element == Element { try changed(r, self[...], maxReplacements) { String(try f($0)) } }
    public mutating func replace<R: RegexComponent, C: Collection>(_ r: R, with new: C, maxReplacements: Int = .max) where C.Element == Element { self = replacing(r, with: new, maxReplacements: maxReplacements) }
    public mutating func replace<R: RegexComponent, C: Collection>(_ r: R, maxReplacements: Int = .max, with f: (Regex<R.RegexOutput>.Match) throws -> C) rethrows where C.Element == Element { self = try replacing(r, maxReplacements: maxReplacements, with: f) }
    public mutating func trimPrefix<R: RegexComponent>(_ r: R) { if let m = prefixMatch(of: r) { self = Self(self[...][m.range.upperBound...]) } }
}

/// What the compiler makes of `/…/`, which says by its groups what `Output` is.
public func _regexLiteral<Output>(_ pattern: String) -> Regex<Output> { try! Regex(pattern) }

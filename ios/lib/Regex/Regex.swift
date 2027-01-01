// Swift's own `Regex`, which needs only the standard library.
// A tree says what it is made of (Tree.swift), and how an output is put together is seen by its type while running.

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

/// What a component of one's own does: says how far it goes from a place on, and what it gives.
public protocol CustomConsumingRegexComponent: RegexComponent {
    func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: RegexOutput)?
}
extension CustomConsumingRegexComponent {
    public var regex: Regex<RegexOutput> { Regex(_tree: .own { [self] s, i, b in try consuming(s, startingAt: i, in: b).map { ($0.upperBound, $0.output) } }) }
}

/// Made ready at the first look, and kept: a literal in a loop is one and the same.
private final class Held: @unchecked Sendable {
    let tree: RegexTree, shape: RegexShape
    lazy var program = try! RegexProgram(tree, base)
    /// What its captures are, the whole first
    lazy var types: [Any.Type] = shape.kind == .erased ? [Substring.self] + program.maybe.map { $0 ? Substring?.self : Substring.self } : shape.parts.map { $0.type }
    init(_ tree: RegexTree, _ shape: RegexShape) { (self.tree, self.shape) = (tree, shape) }
    init(_ other: Held, _ shape: RegexShape) { (tree, self.shape) = (other.tree, shape); program = other.program }
    nonisolated(unsafe) static var literals: [String: Held] = [:]
}
private let base: RegexOptions = [.characters, .swift, .wideWords]

public struct Regex<Output>: RegexComponent, @unchecked Sendable {
    private let held: Held
    public var regex: Regex<Output> { self }

    private init(_ held: Held) { self.held = held }
    /// For those that put one together
    public init(_tree: RegexTree) { held = Held(_tree, RegexShape(Output.self)) }
    public var _tree: RegexTree { held.tree }
    public init<R: RegexComponent>(_ component: R) where R.RegexOutput == Output { self = component.regex }
    /// A literal was checked when it was compiled.
    fileprivate init(literal pattern: String) {
        if let one = Held.literals[pattern] { held = one; return }
        held = Held(.pattern(pattern), RegexShape(Output.self))
        Held.literals[pattern] = held
    }
    public init(_ pattern: String, as: Output.Type = Output.self) throws {
        held = Held(.pattern(pattern), RegexShape(Output.self))
        held.program = try RegexProgram(.pattern(pattern), base)
        guard held.shape.fits([Substring.self] + held.program.maybe.map { $0 ? Substring?.self : Substring.self }) else {
            let parts = held.program.maybe.enumerated().map { n, maybe in (held.program.names.first { $0.1 == n + 1 }.map { "\($0.0): " } ?? "") + (maybe ? "Optional<Substring>" : "Substring") }
            let wanted = parts.isEmpty ? "Substring" : "(Substring, \(parts.joined(separator: ", ")))"
            throw RegexFault(text: "Cast to incorrect type 'Regex<\(Output.self)>', expected 'Regex<\(wanted)>'", at: 0)
        }
    }
    public init(verbatim s: String) where Output == Substring { self.init(_tree: .text(s)) }
    public init?(_ erased: Regex<AnyRegexOutput>, as: Output.Type = Output.self) {
        let shape = RegexShape(Output.self)
        guard shape.fits(erased.held.types) else { return nil }
        held = Held(erased.held, shape)
    }
    public func contains(captureNamed name: String) -> Bool { held.program.names.contains { $0.0 == name } }

    // MARK: Options

    private func with(_ o: RegexOptions, _ on: Bool) -> Self { Self(_tree: .with(held.tree, on ? o : [], on ? [] : o)) }
    public func ignoresCase(_ on: Bool = true) -> Self { with(.ignoreCase, on) }
    public func anchorsMatchLineEndings(_ on: Bool = true) -> Self { with(.lines, on) }
    public func dotMatchesNewlines(_ on: Bool = true) -> Self { with(.dotAll, on) }
    public func wordBoundaryKind(_ k: RegexWordBoundaryKind) -> Self { with(.wideWords, !k.simple) }
    public func matchingSemantics(_ l: RegexSemanticLevel) -> Self { with(.characters, !l.scalars) }
    public func asciiOnlyDigits(_ on: Bool = true) -> Self { with(.asciiDigit, on) }
    public func asciiOnlyWhitespace(_ on: Bool = true) -> Self { with(.asciiSpace, on) }
    public func asciiOnlyWordCharacters(_ on: Bool = true) -> Self { with(.asciiWord, on) }
    public func asciiOnlyCharacterClasses(_ on: Bool = true) -> Self { with([.asciiDigit, .asciiSpace, .asciiWord], on) }
    public func defaultRepetitionBehavior(_ b: RegexRepetitionBehavior) -> Self {
        let on: RegexOptions = b.greed == .lazy ? .reluctant : b.greed == .possessive ? .possessive : []
        return Self(_tree: .with(held.tree, on, RegexOptions([.reluctant, .possessive]).subtracting(on)))
    }

    // MARK: Matches

    @dynamicMemberLookup public struct Match {
        public let output: Output, range: Range<String.Index>
        fileprivate let found: RegexFound
        /// The one that the compiler reads `.1` and the names of groups by.
        public subscript<T>(dynamicMember path: KeyPath<Output, T>) -> T { output[keyPath: path] }
        /// `.0` of an output that isn't a tuple
        @_disfavoredOverload public subscript(dynamicMember path: KeyPath<(Output, _doNotUse: ()), Output>) -> Output { output }
        /// What the capture has that somebody asks for by a `Reference`
        public func _value(of reference: AnyObject) -> Any? { found.known[ObjectIdentifier(reference)].flatMap { found.value($0) } }
        public init?(_ match: Regex<AnyRegexOutput>.Match, as: Output.Type = Output.self) {
            let shape = RegexShape(Output.self)
            guard shape.fits(match.found.types) else { return nil }
            (output, range, found) = (shape.make(match.found), match.range, match.found)
        }
        fileprivate init(_ found: RegexFound, _ shape: RegexShape) { (output, range, self.found) = (shape.make(found), found.ranges[0]!, found) }
    }
    private func match(_ m: RegexMatcher, _ text: Substring) -> Match {
        let s = text.base.utf8, p = held.program
        func place(_ i: Int) -> String.Index { s.index(s.startIndex, offsetBy: i) }
        let all = (0...p.groups).map { m.group($0).map { place($0.lowerBound)..<place($0.upperBound) } }
        return Match(RegexFound(text: text.base, ranges: all, values: p.held.isEmpty ? [] : (0...p.groups).map { all[$0] == nil ? nil : m.value($0) }, names: p.names, known: p.known, held: held), held.shape)
    }
    /// Goes over the matches from the start on, until it is told to stop.
    func each(_ text: Substring, anchored: Bool = false, whole: Bool = false, _ f: (Match) -> Bool) throws {
        var base = text.base
        let program = held.program, entire = program.owns.isEmpty && program.makes.isEmpty ? nil : text.base
        let s = base.utf8, from = s.distance(from: s.startIndex, to: text.startIndex), to = from + text.utf8.count
        // The matches are made once the bytes are let go.
        var from2 = from
        while true {
            let (one, failure): (RegexMatcher?, (any Error)?) = base.withUTF8 { b in var m = RegexMatcher(program, b, from, to, whole: entire); return m.find(from2, anchored: anchored, whole: whole) ? (m, nil) : (nil, m.failure) }
            if let failure { throw failure }
            guard let one, let r = one.group(0) else { return }
            if !f(match(one, text)) || anchored { return }
            if r.isEmpty {
                // The next one starts a whole character on.
                guard r.upperBound < to else { return }
                let at = base.utf8.index(base.startIndex, offsetBy: r.upperBound)
                from2 = base.utf8.distance(from: base.startIndex, to: program.options.contains(.characters) ? base.index(after: at) : base.unicodeScalars.index(after: at))
            } else { from2 = r.upperBound }
        }
    }
    private func first(_ s: Substring, anchored: Bool = false, whole: Bool = false) throws -> Match? { var one: Match?; try each(s, anchored: anchored, whole: whole) { one = $0; return false }; return one }
    public func firstMatch(in s: String) throws -> Match? { try first(s[...]) }
    public func firstMatch(in s: Substring) throws -> Match? { try first(s) }
    public func wholeMatch(in s: String) throws -> Match? { try first(s[...], anchored: true, whole: true) }
    public func wholeMatch(in s: Substring) throws -> Match? { try first(s, anchored: true, whole: true) }
    public func prefixMatch(in s: String) throws -> Match? { try first(s[...], anchored: true) }
    public func prefixMatch(in s: Substring) throws -> Match? { try first(s, anchored: true) }
}
extension RegexFault: CustomStringConvertible { var description: String { text } }

// MARK: Outputs

/// What one match found, whatever it is given as
struct RegexFound {
    let text: String, ranges: [Range<String.Index>?]
    /// What groups have that isn't their text; nothing at all where all have that
    let values: [Any?]
    let names: [(String, Int)], known: [ObjectIdentifier: Int]
    fileprivate let held: Held
    var types: [Any.Type] { held.types }
    func value(_ i: Int) -> Any? { ranges[i].map { r in (values.isEmpty ? nil : values[i]) ?? text[r] } }
}

@_native("rt.type_count") private func _count(_ type: Any.Type) -> Int
@_native("rt.type_part") private func _part(_ type: Any.Type, _ i: Int) -> Any.Type
@_native("rt.type_place") private func _place(_ type: Any.Type, _ i: Int) -> Int
@_native("rt.type_what") private func _what(_ type: Any.Type, _ which: Int) -> Int

/// How an output is put together: one value, or a tuple with the whole first and a part for each group.
struct RegexShape {
    enum Kind { case erased, one, tuple }
    let kind: Kind, parts: [(type: Any.Type, at: Int)]
    init(_ type: Any.Type) {
        kind = type == AnyRegexOutput.self ? .erased : _what(type, 0) == 4 ? .tuple : .one
        parts = kind == .tuple ? (0..<_count(type)).map { (_part(type, $0), _place(type, $0)) } : [(type, 0)]
    }
    /// Whether these are its parts
    func fits(_ types: [Any.Type]) -> Bool { kind == .erased || types.count == parts.count && zip(types, parts).allSatisfy { $0 == $1.type } }
    func make<Output>(_ f: RegexFound) -> Output {
        switch kind {
        case .erased: return AnyRegexOutput(f) as! Output
        case .one: return f.value(0)! as! Output
        case .tuple:
            let p = UnsafeMutablePointer<Output>.allocate(capacity: 1)
            defer { p.deallocate() }
            for (i, part) in parts.enumerated() {
                let at = UnsafeMutableRawPointer(p) + part.at
                if part.type == Substring.self { at.initializeMemory(as: Substring.self, to: f.values.isEmpty ? f.text[f.ranges[i]!] : f.value(i) as! Substring) } else { put(part.type, at, f.value(i)) }
            }
            return p.move()
        }
    }
    private func put<T>(_ type: T.Type, _ at: UnsafeMutableRawPointer, _ v: Any?) { at.initializeMemory(as: T.self, to: (T.self as? any Maybe.Type).map { $0.holding(v) as! T } ?? v! as! T) }
}
/// An optional, however many there are in it, around what a group has
private protocol Maybe { static var inner: Any.Type { get }; static func holding(_ v: Any?) -> Any }
extension Optional: Maybe { static var inner: Any.Type { Wrapped.self }; static func holding(_ v: Any?) -> Any { guard let v else { return Self.none as Any }; return Self.some((Wrapped.self as? any Maybe.Type).map { $0.holding(v) as! Wrapped } ?? v as! Wrapped) as Any } }

/// An output whose type is only known while running
public struct AnyRegexOutput: RandomAccessCollection, @unchecked Sendable {
    public struct Element {
        public let name: String?, range: Range<String.Index>?, type: Any.Type, value: Any?
        fileprivate let text: String, own: Any?
        public var substring: Substring? { range.map { text[$0] } }
    }
    /// What a mirror shows of each, as Apple's keep it
    struct ElementRepresentation { let optionalDepth: Int, content: (range: Range<String.Index>, value: Any?)?, name: String?, referenceID: Int?, visibleInTypedOutput: Bool }
    private let all: [Element], found: RegexFound
    fileprivate init(_ f: RegexFound) { found = f; all = zip(f.ranges, f.types).enumerated().map { i, r in Element(name: f.names.first { $0.1 == i }?.0, range: r.0, type: r.1, value: f.value(i) ?? (r.1 as? any Maybe.Type)?.holding(nil), text: f.text, own: f.values.isEmpty ? nil : f.values[i]) } }
    public init<Output>(_ match: Regex<Output>.Match) { self.init(match.found) }
    public func extractValues<Output>(as: Output.Type = Output.self) -> Output? { let shape = RegexShape(Output.self); return shape.fits(found.types) ? shape.make(found) : nil }
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { all[i] }
    public subscript(name: String) -> Element? { all.first { $0.name == name } }
}
extension AnyRegexOutput: CustomReflectable { public var customMirror: Mirror { Mirror(self, children: ["input": found.text, "_elements": all.map(\.shown)], displayStyle: .struct) } }
extension AnyRegexOutput.Element: CustomReflectable {
    fileprivate var shown: AnyRegexOutput.ElementRepresentation {
        var depth = 0, t = type
        while let o = t as? any Maybe.Type { (depth, t) = (depth + 1, o.inner) }
        return .init(optionalDepth: depth, content: range.map { ($0, own) }, name: name, referenceID: nil, visibleInTypedOutput: true)
    }
    public var customMirror: Mirror { Mirror(self, children: ["representation": shown, "input": text], displayStyle: .struct) }
}
extension Regex where Output == AnyRegexOutput {
    public init(_ pattern: String) throws { held = Held(.pattern(pattern), RegexShape(Output.self)); held.program = try RegexProgram(.pattern(pattern), base) }
    public init<Inner>(_ regex: Regex<Inner>) { let held = Held(regex.held, RegexShape(Output.self)); held.types = regex.held.types; self.held = held }
}
extension Regex.Match where Output == AnyRegexOutput {
    public init<Inner>(_ match: Regex<Inner>.Match) { self.init(match.found, RegexShape(Output.self)) }
    /// `.0`: all that was matched
    public subscript(dynamicMember path: KeyPath<(Substring, _doNotUse: ()), Substring>) -> Substring { output[0].substring! }
    public subscript(name: String) -> AnyRegexOutput.Element? { output[name] }
    public subscript(i: Int) -> AnyRegexOutput.Element { output[i] }
    public var count: Int { output.count }
}

// MARK: What texts have

extension BidirectionalCollection where SubSequence == Substring {
    public func firstMatch<R: RegexComponent>(of r: R) -> Regex<R.RegexOutput>.Match? { try? r.regex.firstMatch(in: self[...]) }
    public func wholeMatch<R: RegexComponent>(of r: R) -> Regex<R.RegexOutput>.Match? { try? r.regex.wholeMatch(in: self[...]) }
    public func prefixMatch<R: RegexComponent>(of r: R) -> Regex<R.RegexOutput>.Match? { try? r.regex.prefixMatch(in: self[...]) }
    public func matches<R: RegexComponent>(of r: R) -> [Regex<R.RegexOutput>.Match] { var all: [Regex<R.RegexOutput>.Match] = []; try? r.regex.each(self[...]) { all.append($0); return true }; return all }
    public func contains<R: RegexComponent>(_ r: R) -> Bool { firstMatch(of: r) != nil }
    public func starts<R: RegexComponent>(with r: R) -> Bool { prefixMatch(of: r) != nil }
    public func firstRange<R: RegexComponent>(of r: R) -> Range<String.Index>? { firstMatch(of: r)?.range }
    public func ranges<R: RegexComponent>(of r: R) -> [Range<String.Index>] { matches(of: r).map { $0.range } }
    public func trimmingPrefix<R: RegexComponent>(_ r: R) -> Substring { let s = self[...]; return prefixMatch(of: r).map { s[$0.range.upperBound...] } ?? s }
    public func split<R: RegexComponent>(separator r: R, maxSplits: Int = .max, omittingEmptySubsequences omit: Bool = true) -> [Substring] {
        let s = self[...]
        var out: [Substring] = [], from = s.startIndex, n = 0
        if maxSplits > 0 {
            try? r.regex.each(s) { m in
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
        if most > 0 { try? r.regex.each(part) { found.append($0); return found.count < most } }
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
public func _regexLiteral<Output>(_ pattern: String) -> Regex<Output> { Regex(literal: pattern) }

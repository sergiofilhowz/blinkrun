// What a regular expression is put together of, before it is known by which options each part goes. `RegexBuilder` makes these; a literal is one pattern.

/// What a component of somebody's own takes from a place on: how far it goes and what it gives, or nil.
public typealias RegexOwn = (String, String.Index, Range<String.Index>) throws -> (String.Index, Any)?

public indirect enum RegexTree {
    case pattern(String)
    case sequence([RegexTree]), choice([RegexTree])
    /// At least and at most, -1 for no end; how eagerly, when that is said
    case times(RegexTree, Int, Int, RegexRepetitionBehavior?)
    /// What is made of it, and which `Reference` it is known by
    case capture(RegexTree, ((Any) throws -> Any?)?, AnyObject?)
    case look(RegexTree, ahead: Bool, not: Bool), alone(RegexTree)
    /// Options that hold inside of it, where nothing nearer says otherwise: those that are on, and those that are off
    case with(RegexTree, RegexOptions, RegexOptions)
    case same(AnyObject), own(RegexOwn)

    /// Letters that mean nothing but themselves
    public static func text(_ s: String) -> RegexTree { .pattern(quoted(s)) }
    public static func quoted(_ s: String) -> String { s.map { $0.isLetter || $0.isNumber || $0 == " " || $0 == "_" ? String($0) : $0.unicodeScalars.map { $0.value < 128 ? $0.value < 32 || $0.value == 127 ? "\\u{\(String($0.value, radix: 16))}" : "\\" + String($0) : String($0) }.joined() }.joined() }
}

/// How much a count takes at first, and whether it gives any of it back.
public struct RegexRepetitionBehavior: Hashable, Sendable {
    let greed: RegexNode.Greed
    public static var eager: Self { Self(greed: .greedy) }
    public static var reluctant: Self { Self(greed: .lazy) }
    public static var possessive: Self { Self(greed: .possessive) }
}

/// Goes through a tree once, and numbers its groups on the way.
struct RegexLayer {
    var groups = 0, names: [(String, Int)] = []
    var owns: [RegexOwn] = [], makes: [(Any) throws -> Any?] = []
    /// For each group: which component gave what it has, -1 for its text, -2 for what is made of it
    var held: [Int] = []
    var known: [ObjectIdentifier: Int] = [:], references: [ObjectIdentifier] = []

    /// The node, and the component whose value is that of the whole, if it is one
    mutating func node(_ t: RegexTree, _ o: RegexOptions) throws -> (RegexNode, Int?) {
        switch t {
        case let .pattern(s):
            var p = RegexParser(s, o, before: groups)
            let n = try p.parse()
            held += [Int](repeating: -1, count: p.groups - groups)
            (groups, names) = (p.groups, names + p.names)
            return (n, nil)
        case let .sequence(all):
            var out: [RegexNode] = []
            for t in all { let n = try node(t, o).0; if case let .sequence(inner) = n { out += inner } else { out.append(n) } }
            return (.sequence(out), nil)
        case let .choice(all): return (.choice(try all.map { try node($0, o).0 }), nil)
        case let .times(t, low, high, how): return (.times(try node(t, o).0, low, high, how?.greed ?? (o.contains(.reluctant) ? .lazy : o.contains(.possessive) ? .possessive : .greedy)), nil)
        case let .capture(t, make, reference):
            groups += 1
            let k = groups
            held.append(-1)
            if let reference { known[ObjectIdentifier(reference)] = k }
            let (n, from) = try node(t, o)
            if let from { held[k - 1] = from }
            guard let make else { return (.group(n, k), nil) }
            held[k - 1] = -2
            makes.append(make)
            return (.sequence([.group(n, k), .made(makes.count - 1, k: k, from: from ?? -1)]), nil)
        case let .look(t, ahead, not): return (.look(try node(t, o).0, ahead: ahead, not: not), nil)
        case let .alone(t): return (.atomic(try node(t, o).0), nil)
        case let .with(t, on, off): return try node(t, o.union(on).subtracting(off))
        case let .same(reference): references.append(ObjectIdentifier(reference)); return (.same(-references.count, folded: o.contains(.ignoreCase)), nil)
        case let .own(f): owns.append(f); return (.own(owns.count - 1), owns.count - 1)
        }
    }
}

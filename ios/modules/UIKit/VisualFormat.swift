import CoreGraphics
import Foundation

// Constraints that are written as they look: `H:|-[name(>=80)]-12-[value(==name@750)]-|`.

extension NSLayoutConstraint {
    public class func constraints(withVisualFormat f: String, options: FormatOptions = [], metrics: [String: Any]?, views: [String: Any]) -> [NSLayoutConstraint] {
        var d = DrawnTies(f, options, metrics ?? [:], views)
        return d.read()
    }
}
extension NSLayoutConstraint.FormatOptions {
    public static let alignmentMask = Self(rawValue: 0xffff), directionMask = Self(rawValue: 3 << 16), spacingEdgeToEdge = Self([]), spacingBaselineToBaseline = Self(rawValue: 1 << 19), spacingMask = Self(rawValue: 1 << 19)
    /// What it lines up, and whether that is beside what is written from left to right, which is where it can be.
    fileprivate var lines: [(what: NSLayoutAttribute, across: Bool)] {
        let all: [(Self, NSLayoutAttribute, Bool)] = [(.alignAllLeft, .left, false), (.alignAllRight, .right, false), (.alignAllTop, .top, true), (.alignAllBottom, .bottom, true), (.alignAllLeading, .leading, false), (.alignAllTrailing, .trailing, false),
                                                       (.alignAllCenterX, .centerX, false), (.alignAllCenterY, .centerY, true), (.alignAllLastBaseline, .lastBaseline, true), (.alignAllFirstBaseline, .firstBaseline, true)]
        return all.filter { contains($0.0) }.map { ($0.1, $0.2) }
    }
}

@MainActor private struct DrawnTies {
    typealias Relation = NSLayoutConstraint.Relation
    /// `>=80@750`, or `==name*2+8`
    struct Wish { var relation = Relation.equal, other: AnyObject?, times: CGFloat = 1, points: CGFloat = 0, priority = UILayoutPriority.required }
    /// What is between two: nothing, what the system leaves, or what is said.
    enum Gap { case none, usual, said([Wish]) }
    let text: [Character], options: NSLayoutConstraint.FormatOptions, metrics: [String: Any], views: [String: Any]
    var at = 0, lies = true, out: [NSLayoutConstraint] = []
    init(_ f: String, _ o: NSLayoutConstraint.FormatOptions, _ m: [String: Any], _ v: [String: Any]) { (text, options, metrics, views) = (Array(f), o, m, v) }

    func fails(_ why: String) -> Never { fatalError("Unable to parse constraint format: \n\(why) \n\(String(text)) \n\(String(repeating: " ", count: at))^") }
    var next: Character? { at < text.count ? text[at] : nil }
    mutating func takes(_ c: Character) -> Bool { if next == c { at += 1; return true }; return false }
    mutating func takes(_ s: String) -> Bool { let s = Array(s); if text[at...].starts(with: s) { at += s.count; return true }; return false }
    mutating func name() -> String? {
        let from = at
        while let c = next, c.isLetter || c == "_" || at > from && c.isNumber { at += 1 }
        return from == at ? nil : String(text[from..<at])
    }
    mutating func number() -> CGFloat? {
        let from = at
        if next == "-" || next == "+" { at += 1 }
        while let c = next, c.isNumber || c == "." { at += 1 }
        guard let v = Double(String(text[from..<at])) else { at = from; return nil }
        return CGFloat(v)
    }
    func metric(_ n: String) -> CGFloat? {
        switch metrics[n] { case let v as CGFloat: v; case let v as Double: CGFloat(v); case let v as Int: CGFloat(v); case let v as Float: CGFloat(v); case let v as NSNumber: CGFloat(v.doubleValue); default: nil }
    }
    mutating func value(_ what: String) -> CGFloat {
        if let v = number() { return v }
        let from = at
        guard let n = name() else { fails("Expected a \(what)") }
        guard let v = metric(n) else { at = from; fails("\(n) is not a key in the metrics dictionary.") }
        return v
    }
    mutating func wish(size: Bool) -> Wish {
        var w = Wish()
        if takes("==") {} else if takes(">=") { w.relation = .greaterThanOrEqual } else if takes("<=") { w.relation = .lessThanOrEqual }
        if let v = number() { w.points = v } else {
            let from = at
            guard let n = name() else { fails("Expected a number, a metric or a view") }
            if let v = metric(n) { w.points = v } else if size, let v = views[n] {
                w.other = v as AnyObject
                if takes("*") { w.times = value("multiplier") } else if takes("/") { w.times = 1 / value("divisor") }
                if takes("+") { w.points = value("constant") } else if next == "-" { at += 1; w.points = -value("constant") }
            } else { at = from; fails("\(n) is not a key in the \(size ? "metrics or views" : "metrics") dictionary.") }
        }
        if takes("@") { w.priority = UILayoutPriority(rawValue: Float(value("priority"))) }
        return w
    }
    mutating func wishes(size: Bool) -> [Wish] {
        var all = [wish(size: size)]
        while takes(",") { all.append(wish(size: size)) }
        if !takes(")") { fails("Expected a ')' here") }
        return all
    }
    mutating func gap() -> Gap {
        guard takes("-") else { return .none }
        if next == "[" || next == "|" { return .usual }
        let all = takes("(") ? wishes(size: false) : { var w = Wish(); w.points = value("constant"); if takes("@") { w.priority = UILayoutPriority(rawValue: Float(value("priority"))) }; return [w] }()
        if !takes("-") { fails("Expected a '-' here") }
        return .said(all)
    }
    mutating func view() -> AnyObject {
        let from = at
        guard let n = name() else { fails("Expected a view name") }
        guard let v = views[n] else { at = from; fails("\(n) is not a key in the views dictionary.") }
        return v as AnyObject
    }
    mutating func put(_ a: AnyObject, _ of: NSLayoutAttribute, _ b: AnyObject?, _ to: NSLayoutAttribute, _ w: Wish) {
        let c = NSLayoutConstraint(a, of, w.relation, b, b == nil ? .notAnAttribute : to, w.times, w.points)
        c.priority = w.priority
        out.append(c)
    }
    /// The edges where something begins and ends, and those of the margins. What goes from right to left has the larger number first.
    var edges: (from: NSLayoutAttribute, to: NSLayoutAttribute, fromIn: NSLayoutAttribute, toIn: NSLayoutAttribute, turned: Bool) {
        if !lies { return (.top, .bottom, .topMargin, .bottomMargin, false) }
        switch options.intersection(.directionMask) {
        case .directionLeftToRight: return (.left, .right, .leftMargin, .rightMargin, false)
        case .directionRightToLeft: return (.right, .left, .rightMargin, .leftMargin, true)
        default: return (.leading, .trailing, .leadingMargin, .trailingMargin, false)
        }
    }
    /// `b` begins so far behind the end of `a`; the whole view is one of them where something stands at its edge.
    mutating func ties(_ a: AnyObject, _ b: AnyObject, _ g: Gap, whole: (first: Bool, last: Bool) = (false, false)) {
        let e = edges
        var all = [Wish()], inside = false
        switch g { case .none: break; case .usual: if whole.first || whole.last { inside = true } else { all[0].points = 8 }; case .said(let w): all = w }
        if options.contains(.spacingBaselineToBaseline), !lies, !whole.first, !whole.last { unready("spaces from line to line in the visual format") }
        let end = whole.first ? inside ? e.fromIn : e.from : e.to, start = whole.last ? inside ? e.toIn : e.to : e.from
        for w in all { if e.turned { put(a, end, b, start, w) } else { put(b, start, a, end, w) } }
    }
    func whole(around v: AnyObject) -> UIView {
        guard let w = (v as? UIView)?.superview ?? (v as? UILayoutGuide)?.owningView else { fails("Unable to interpret '|' character, because the related view doesn't have a superview") }
        return w
    }
    mutating func read() -> [NSLayoutConstraint] {
        if takes("V:") { lies = false } else { _ = takes("H:") }
        let lines = options.lines
        if lines.contains(where: { $0.across != lies }) { fails("Options mask required views to be aligned on a \(lies ? "horizontal" : "vertical") edge, which is not allowed for layout that is also \(lies ? "horizontal" : "vertical").") }
        var first: Gap?, last: AnyObject?
        if takes("|") { first = gap() }
        var between = Gap.none
        while takes("[") {
            let v = view(), had = last
            if let a = last { ties(a, v, between) } else if let g = first { ties(whole(around: v), v, g, whole: (true, false)) }
            if takes("(") { for w in wishes(size: true) { put(v, lies ? .width : .height, w.other, lies ? .width : .height, w) } }
            if !takes("]") { fails("Expected a ']' here") }
            if let had { for l in lines { put(had, l.what, v, l.what, Wish()) } }
            last = v
            between = gap()
            if takes("|") { ties(v, whole(around: v), between, whole: (false, true)); between = .none; break }
        }
        guard last != nil else { fails("Expected a view") }
        if case .none = between, at == text.count { return out }
        fails(at < text.count ? "Did not expect this" : "Expected a view")
    }
}

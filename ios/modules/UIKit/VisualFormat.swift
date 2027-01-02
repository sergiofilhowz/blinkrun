import CoreGraphics

// Constraints that are written as one sees them: `H:|-[name(>=80)]-8-[field]-|`. Each view goes on from the one before it.

@MainActor struct VisualFormat {
    /// A rule as it is written: `>=80@750`, of a number or of another view that is as long. Sums with either are refused on a phone.
    private struct Rule { var how = NSLayoutConstraint.Relation.equal, view: AnyObject?, more: CGFloat = 0, weight = UILayoutPriority.required }
    private enum Gap { case none, usual, rules([Rule]) }

    private let text: [Character], options: NSLayoutConstraint.FormatOptions, metrics: [String: Any], views: [String: Any]
    private var at = 0, upright = false, made: [NSLayoutConstraint] = []

    static func read(_ f: String, _ o: NSLayoutConstraint.FormatOptions, _ m: [String: Any]?, _ v: [String: Any]) -> [NSLayoutConstraint] {
        var one = VisualFormat(text: Array(f), options: o, metrics: m ?? [:], views: v)
        return one.all()
    }
    private init(text: [Character], options: NSLayoutConstraint.FormatOptions, metrics: [String: Any], views: [String: Any]) { (self.text, self.options, self.metrics, self.views) = (text, options, metrics, views) }

    // MARK: Letters

    private func fails(_ why: String) -> Never { _raise(.invalidArgumentException, "Unable to parse constraint format: \n\(why) \n\(String(text)) \n\(String(repeating: " ", count: at))^") }
    private var next: Character? { at < text.count ? text[at] : nil }
    private mutating func take(_ s: String) -> Bool {
        let all = Array(s)
        guard at + all.count <= text.count, Array(text[at..<at + all.count]) == all else { return false }
        at += all.count
        return true
    }
    private mutating func want(_ s: String, _ why: String) { if !take(s) { fails(why) } }
    private func isLetter(_ c: Character) -> Bool { c.isLetter || c.isNumber || c == "_" }
    private mutating func word() -> String { let from = at; while let c = next, isLetter(c) { at += 1 }; return String(text[from..<at]) }
    private mutating func number() -> CGFloat? {
        let from = at
        _ = take("-") || take("+")
        while let c = next, c.isNumber || c == "." { at += 1 }
        guard let n = Double(String(text[from..<at])) else { at = from; return nil }
        return CGFloat(n)
    }
    /// A number, or the name of one
    private mutating func amount(bare: Bool = false) -> CGFloat {
        if !(bare && next == "-"), let n = number() { return n }
        let from = at
        if next == "-" { fails("Cannot tell if this - is a minus sign or an accidental extra bar in the connection. Use parentheses around negative numbers.") }
        let name = word()
        guard !name.isEmpty else { at = from; fails("Expected a number or a key from the metrics dictionary, but encountered something else") }
        guard let n = metric(name) else { fails("Encountered metric with name \"\(name)\", but value was not specified in metrics or views dictionaries") }
        return n
    }
    private func metric(_ s: String) -> CGFloat? {
        switch metrics[s] {
        case nil: nil
        case let n as CGFloat: n
        case let n as Double: CGFloat(n)
        case let n as Int: CGFloat(n)
        case let n as Float: CGFloat(n)
        case let n as NSNumber: CGFloat(n.doubleValue)
        default: nil
        }
    }

    // MARK: Parts

    private mutating func rule(gap: Bool, bare: Bool = false) -> Rule {
        var r = Rule()
        if take(">=") { r.how = .greaterThanOrEqual } else if take("<=") { r.how = .lessThanOrEqual } else { _ = take("==") }
        let from = at, name = word()
        if !gap, !name.isEmpty, Double(name) == nil, metrics[name] == nil, let v = views[name] { r.view = v as AnyObject } else { at = from; r.more = amount(bare: bare) }
        if take("@") { r.weight = UILayoutPriority(Float(amount())) }
        return r
    }
    private static let long = "A predicate on a view's thickness must end with ')' and the view must end with ']'"
    private mutating func rules(gap: Bool) -> [Rule] {
        var all = [rule(gap: gap)]
        while take(",") { all.append(rule(gap: gap)) }
        want(")", gap ? "Expected a ')' at the end of a constraint modifier, or a ',' before another constraint modifier" : Self.long)
        return all
    }
    private mutating func space() -> Gap {
        guard take("-") else { return .none }
        if next == "[" || next == "|" { return .usual }
        guard next != nil else { fails("Expected more input") }
        // Without brackets it is one rule and no more, whose number isn't below nothing: a phone takes more than the grammar in Apple's documentation has.
        let all = take("(") ? rules(gap: true) : [rule(gap: true, bare: true)]
        want("-", "Expected a '-' here. That is how you give a value for the gap between two views.")
        return .rules(all)
    }
    private mutating func named() -> (AnyObject, [Rule]) {
        want("[", "Expected a view")
        let name = word()
        guard !name.isEmpty else { fails("Expected a view name here") }
        guard let v = views[name] else { fails("\(name) is not a key in the views dictionary.") }
        let it = v as AnyObject
        let long = take("(") ? rules(gap: false) : []
        want("]", long.isEmpty ? "Expected a ']' here. That is how you give the end of a view." : Self.long)
        return (it, long)
    }

    // MARK: What it comes to

    private typealias Side = NSLayoutConstraint.Attribute
    private var sides: (from: Side, to: Side) {
        if upright { return onLines ? (.firstBaseline, .lastBaseline) : (.top, .bottom) }
        if options.contains(.directionLeftToRight) { return (.left, .right) }
        return options.contains(.directionRightToLeft) ? (.right, .left) : (.leading, .trailing)
    }
    /// Each stands on a line, and is so far from the line before it.
    private var onLines: Bool { upright && options.contains(.spacingBaselineToBaseline) }
    private mutating func tie(_ a: AnyObject, _ x: Side, _ b: AnyObject?, _ y: Side, _ r: Rule) {
        let c = NSLayoutConstraint(item: a, attribute: x, relatedBy: r.how, toItem: b, attribute: y, multiplier: 1, constant: r.more)
        c.priority = r.weight
        made.append(c)
    }
    private mutating func long(_ v: AnyObject, _ r: Rule) {
        let side: Side = upright ? .height : .width
        tie(v, side, r.view, r.view == nil ? .notAnAttribute : side, r)
    }
    /// From one to the next. What leaves as much as usual to the view around both begins at its margins.
    private mutating func go(from a: AnyObject, _ outer: Bool, to b: AnyObject, _ last: Bool, _ g: Gap) {
        // From right to left the next one is before the one that was.
        let back = !upright && options.contains(.directionRightToLeft), (from, to) = sides
        let x = last ? onLines ? .bottom : to : from, y = outer ? onLines ? .top : from : to
        var all = [Rule()], a = a, b = b
        switch g {
        case .none: break
        case .usual where onLines: tie(b, x, a, y, Rule()); made.last!.lines = 1; return
        case .usual: if outer { a = (a as! UIView).layoutMarginsGuide } else if last { b = (b as! UIView).layoutMarginsGuide } else { all[0].more = 8 }
        case .rules(let some): all = some
        }
        for r in all {
            if back { tie(a, y, b, x, r); continue }
            tie(b, x, a, y, r)
        }
    }
    private func around(_ v: AnyObject) -> UIView {
        guard let up = (v as? UIView)?.superview ?? (v as? UILayoutGuide)?.owningView else { fails("Unable to interpret '|' character, because the related view doesn't have a superview") }
        return up
    }
    private mutating func all() -> [NSLayoutConstraint] {
        if text.isEmpty { _raise(.invalidArgumentException, "Unable to parse constraint format: It's an empty string.") }
        if take("V:") { upright = true } else { _ = take("H:") }
        var before: Gap?, chain: [AnyObject] = []
        if take("|") { before = space() }
        while true {
            let (v, lengths) = named()
            if let g = before { if let last = chain.last { go(from: last, false, to: v, false, g) } else { go(from: around(v), true, to: v, false, g) } }
            for r in lengths { long(v, r) }
            chain.append(v)
            if at == text.count { break }
            before = space()
            if take("|") { go(from: v, false, to: around(v), true, before!); break }
        }
        if at < text.count { fails("Expected the end of the format string") }
        aligns(chain)
        return made
    }
    /// Each is in line with the one before it, in all that is said.
    private mutating func aligns(_ all: [AnyObject]) {
        let edges = [Side.left, .right, .top, .bottom, .leading, .trailing, .centerX, .centerY, .lastBaseline, .firstBaseline].filter { options.rawValue >> UInt($0.rawValue) & 1 == 1 }
        for a in edges {
            let across = switch a { case .top, .bottom, .centerY, .lastBaseline, .firstBaseline: true; default: false }
            guard across != upright else { fails("Options mask required views to be aligned on a \(upright ? "vertical" : "horizontal") edge, which is not allowed for layout that is also \(upright ? "vertical" : "horizontal").") }
        }
        for (one, next) in zip(all, all.dropFirst()) { for a in edges { tie(one, a, next, a, Rule()) } }
    }
}

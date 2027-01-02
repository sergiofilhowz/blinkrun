// `SortDescriptor`: how values are to be sorted, said so that a store understands it too

/// Nothing comes first.
struct Maybe<Base: SortComparator>: SortComparator {
    var base: Base
    var order: SortOrder { get { base.order } set { base.order = newValue } }
    func compare(_ a: Base.Compared?, _ b: Base.Compared?) -> ComparisonResult {
        let nils: ComparisonResult
        switch (a, b) {
        case (nil, nil): return .orderedSame
        case (let x?, let y?): return base.compare(x, y)
        case (nil, _): nils = .orderedAscending
        case (_, nil): nils = .orderedDescending
        }
        return order == .forward ? nils : nils.reversed
    }
}
struct FalseFirst: SortComparator {
    var order: SortOrder
    func compare(_ a: Bool, _ b: Bool) -> ComparisonResult { a == b ? .orderedSame : a == (order == .forward) ? .orderedDescending : .orderedAscending }
}

public struct SortDescriptor<Compared>: SortComparator, Codable, @unchecked Sendable {
    private var own: KeyPathComparator<Compared>
    public private(set) var stringComparator: String.StandardComparator?
    public var keyPath: PartialKeyPath<Compared>? { own.keyPath }
    public var order: SortOrder { get { own.order } set { own.order = newValue; stringComparator?.order = newValue } }
    /// The names on the way to what is compared
    public var _key: String { own.keyPath._path }

    private init(_ c: KeyPathComparator<Compared>, _ s: String.StandardComparator? = nil) { (own, stringComparator) = (c, s) }
    public init<V: Comparable>(_ path: KeyPath<Compared, V>, order: SortOrder = .forward) { self.init(KeyPathComparator(path, order: order)) }
    public init<V: Comparable>(_ path: KeyPath<Compared, V?>, order: SortOrder = .forward) { self.init(KeyPathComparator(path, comparator: Maybe(base: ComparableComparator<V>(order: order)))) }
    /// Texts are in the order that somebody reads them in, if nobody says another.
    public init(_ path: KeyPath<Compared, String>, comparator: String.StandardComparator = .localizedStandard) { self.init(KeyPathComparator(path, comparator: comparator), comparator) }
    public init(_ path: KeyPath<Compared, String?>, comparator: String.StandardComparator = .localizedStandard) { self.init(KeyPathComparator(path, comparator: Maybe(base: comparator)), comparator) }
    public init(_ path: KeyPath<Compared, String>, comparator: String.StandardComparator = .localizedStandard, order: SortOrder) { var c = comparator; c.order = order; self.init(path, comparator: c) }
    public init(_ path: KeyPath<Compared, String?>, comparator: String.StandardComparator = .localizedStandard, order: SortOrder) { var c = comparator; c.order = order; self.init(path, comparator: c) }

    public init(_ path: KeyPath<Compared, Bool>, order: SortOrder = .forward) where Compared: NSObject { self.init(KeyPathComparator(path, comparator: FalseFirst(order: order))) }
    public init(_ path: KeyPath<Compared, Bool?>, order: SortOrder = .forward) where Compared: NSObject { self.init(KeyPathComparator(path, comparator: Maybe(base: FalseFirst(order: order)))) }
    /// Nothing when it compares in a way of its own.
    public init?(_ d: NSSortDescriptor, comparing type: Compared.Type) where Compared: NSObject {
        guard !d._isOwn || d.selector != nil, let path = d.keyPath as? PartialKeyPath<Compared> else { return nil }
        let text: String.StandardComparator? = switch d.selector?.name { case "localizedStandardCompare:": .localizedStandard; case "localizedCompare:": .localized; default: nil }
        self.init(KeyPathComparator(any: path, order: d.ascending ? .forward : .reverse) { d.ascending ? d.compare($0, to: $1) : d.compare($1, to: $0) }, text)
    }

    public func compare(_ a: Compared, _ b: Compared) -> ComparisonResult { own.compare(a, b) }
    public static func == (a: Self, b: Self) -> Bool { a.own == b.own }
    public func hash(into h: inout Hasher) { h.combine(own) }

    public init(from decoder: any Decoder) throws { throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "blinkrun can't read a SortDescriptor<\(Compared.self)> yet")) }
    public func encode(to encoder: any Encoder) throws { throw EncodingError.invalidValue(self, .init(codingPath: encoder.codingPath, debugDescription: "blinkrun can't write a SortDescriptor<\(Compared.self)> yet")) }
}

/// Shown with the parts that Apple's has
extension SortDescriptor: CustomReflectable {
    enum AllowedComparison { case comparable((Any, Any) -> ComparisonResult, PartialKeyPath<Compared>), comparableString(String.StandardComparator, PartialKeyPath<Compared>) }
    public var customMirror: Mirror {
        let how: AllowedComparison = stringComparator.map { .comparableString($0, own.keyPath) } ?? .comparable({ [own] in own.compare($0 as! Compared, $1 as! Compared) }, own.keyPath)
        return Mirror(self, children: ["order": order, "keyString": String?.none as Any, "comparison": how], displayStyle: .struct)
    }
}
extension NSSortDescriptor {
    public convenience init<Compared: NSObject>(_ d: SortDescriptor<Compared>) { self.init(_named: d) }
    /// Any type's, for a store that knows its properties by their names
    public convenience init<Compared>(_named d: SortDescriptor<Compared>) {
        let name: String? = d.stringComparator.map { !$0.isLocalized ? "compare:" : $0.options.isEmpty ? "localizedCompare:" : "localizedStandardCompare:" }
        if let name { self.init(key: d._key, ascending: d.order == .forward, selector: Selector(name)) } else { self.init(key: d._key, ascending: d.order == .forward) }
    }
}

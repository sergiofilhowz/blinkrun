@_spi(Modules) import UIKit

// What is carried to another place among its own, in a `reorderContainer`. While it is under way each `ForEach` shows its things in the
// order that they would have if it were let go now, and what is carried keeps its place open there. The app hears of it once, at the end.
// For what comes from elsewhere room is made too, and who takes it is told where.

public struct ReorderableSingleCollectionIdentifier: Hashable, Sendable { init() {} }
/// What was put where: in front of another, or behind all
public struct ReorderDifference<ItemID: Hashable, CollectionID: Hashable> {
    public struct Destination {
        public enum Position { case before(ItemID), end }
        public let position: Position, collectionID: CollectionID
        public init(position: Position, collectionID: CollectionID) { (self.position, self.collectionID) = (position, collectionID) }
        public init(position: Position) where CollectionID == ReorderableSingleCollectionIdentifier { self.init(position: position, collectionID: .init()) }
        init?(_ p: Reorder.Place) { guard let c = p.collection.base as? CollectionID else { return nil }; self.init(position: (p.before?.base as? ItemID).map { .before($0) } ?? .end, collectionID: c) }
    }
    public let sources: [ItemID], destination: Destination
}
extension ReorderDifference: Equatable {}
extension ReorderDifference: Hashable {}
extension ReorderDifference.Destination: Equatable {}
extension ReorderDifference.Destination: Hashable {}
extension ReorderDifference.Destination.Position: Equatable {}
extension ReorderDifference.Destination.Position: Hashable {}
extension ReorderDifference: Sendable where ItemID: Sendable, CollectionID: Sendable {}
extension ReorderDifference.Destination: Sendable where ItemID: Sendable, CollectionID: Sendable {}
extension ReorderDifference.Destination.Position: Sendable where ItemID: Sendable {}

extension DynamicViewContent {
    public nonisolated func reorderable<ID: Hashable & Sendable>(collectionID: ID) -> some DynamicViewContent { kept("onDrag", Offer(gives: { nil }, preview: nil, collection: collectionID)) }
    public nonisolated func reorderable() -> some DynamicViewContent { reorderable(collectionID: ReorderableSingleCollectionIdentifier()) }
}
extension View {
    public nonisolated func reorderContainer<Item: Identifiable>(for t: Item.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<Item.ID, ReorderableSingleCollectionIdentifier>) -> Void) -> some View where Item.ID: Sendable { reorderContainer(for: t, itemID: \.id, in: ReorderableSingleCollectionIdentifier.self, isEnabled: isEnabled, move: move) }
    public nonisolated func reorderContainer<Item: Identifiable, CollectionID: Hashable & Sendable>(for t: Item.Type, in c: CollectionID.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<Item.ID, CollectionID>) -> Void) -> some View where Item.ID: Sendable { reorderContainer(for: t, itemID: \.id, in: c, isEnabled: isEnabled, move: move) }
    public nonisolated func reorderContainer<Item, ItemID: Hashable & Sendable>(for t: Item.Type, itemID: KeyPath<Item, ItemID>, isEnabled: Bool = true, move: @escaping (ReorderDifference<ItemID, ReorderableSingleCollectionIdentifier>) -> Void) -> some View { reorderContainer(for: t, itemID: itemID, in: ReorderableSingleCollectionIdentifier.self, isEnabled: isEnabled, move: move) }
    public nonisolated func reorderContainer<Item, ItemID: Hashable & Sendable, CollectionID: Hashable & Sendable>(for: Item.Type, itemID: KeyPath<Item, ItemID>, in: CollectionID.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<ItemID, CollectionID>) -> Void) -> some View {
        kept("reorders", Reorders(isOn: isEnabled, of: ItemID.self, among: CollectionID.self) { ids, to in ReorderDifference<ItemID, CollectionID>.Destination(to).map { move(.init(sources: ids.compactMap { $0.base as? ItemID }, destination: $0)) } })
    }
}
extension DropSession {
    /// Where among them a finger had last come that brought something else. It may have come to none of them.
    public nonisolated func reorderDestination<Item: Identifiable, CollectionID: Hashable>(for t: Item.Type, in c: CollectionID.Type = ReorderableSingleCollectionIdentifier.self) -> ReorderDifference<Item.ID, CollectionID>.Destination? { reorderDestination(for: t, itemID: \.id, in: c) }
    public nonisolated func reorderDestination<Item, ItemID: Hashable, CollectionID: Hashable>(for: Item.Type, itemID: KeyPath<Item, ItemID>, in: CollectionID.Type = ReorderableSingleCollectionIdentifier.self) -> ReorderDifference<ItemID, CollectionID>.Destination? { place.flatMap { .init($0) } }
}

/// What a container says: who may be carried in it, and who hears where to.
struct Reorders { let isOn: Bool, of: Any.Type, among: Any.Type, moved: ([AnyHashable], Reorder.Place) -> Void }

/// A `ForEach` that shows its things as they would be.
@MainActor protocol Ordered: Named {
    var things: [(id: AnyHashable, it: Any)] { get }
    var carried: Carried? { get set }
    var empty: Box? { get }
    func fits(_ one: Any) -> Bool
}
/// Who of it is away, and who is in front of which, or behind all. What comes from elsewhere isn't one of them: it has an empty place there,
/// as large as it is.
struct Carried { let away: Set<AnyHashable>, here: [Any]?, before: AnyHashable?, gap: CGSize? }

/// Something that is on its way.
@MainActor final class Reorder {
    struct Place: Equatable { let collection: AnyHashable, before: AnyHashable? }
    typealias Row = (of: AnyHashable, each: any Ordered)
    private(set) static weak var now: Reorder?
    let ids: [AnyHashable]
    private weak var home: Node?
    private let things: [Any], from: Place?, gap: CGSize?
    private(set) var to: Place?
    /// Whom the finger came upon last: it makes room once, however large it is, until the finger has been elsewhere.
    private var over: Place?

    /// All of them in a container. Those of another one within are its own.
    static func rows(_ home: Node, _ r: Reorders) -> [Row] {
        var all: [Row] = []
        func each(_ n: Node) -> (any Ordered)? { n as? any Ordered ?? n.kids.lazy.compactMap { each($0) }.first { _ in true } }
        func look(_ n: Node) {
            let t = (n as? any Told)
            if n !== home, t?.toldName == "reorders", let inner = t?.toldValues[0] as? Reorders, inner.of == r.of, inner.among == r.among { return }
            if t?.toldName == "onDrag", let c = (t?.toldValues[0] as? Offer)?.collection, type(of: c.base) == r.among, let e = each(n) { all.append((c, e)) }
            n.kids.forEach(look)
        }
        look(home)
        return all
    }
    /// The container around a view that is taken up
    static func home(_ around: [Reached], _ c: AnyHashable) -> (at: Int, says: Reorders)? {
        for (i, one) in around.enumerated() { if one.box.name == "reorders", let r = one.box.values[0] as? Reorders, r.among == type(of: c.base) { return (i, r) } }
        return nil
    }
    init(_ ids: [AnyHashable], _ home: Node, _ r: Reorders) {
        let rows = Self.rows(home, r), all = rows.map(\.each.things)
        (self.ids, self.home, gap) = (ids, home, nil)
        things = ids.compactMap { id in all.lazy.compactMap { $0.first { $0.id == id }?.it }.first { _ in true } }
        from = zip(rows, all).lazy.compactMap { r, t in t.firstIndex { $0.id == ids[0] }.map { i in Place(collection: r.of, before: t[(i + 1)...].first { !ids.contains($0.id) }?.id) } }.first { _ in true }
    }
    /// Something from elsewhere, and how large it is
    private init(_ gap: CGSize, _ home: Node) { (ids, things, from, self.home, self.gap) = ([], [], nil, home, gap) }
    private var says: Reorders? { (home as? any Told)?.toldValues[0] as? Reorders }
    func begins() { Self.now = self; home?.host?.redrawn(); for r in rows { r.each.boxes.forEach { $0.canvas?.view.setNeedsDisplay() } } }
    private var rows: [Row] { home.flatMap { h in says.map { Self.rows(h, $0) } } ?? [] }
    /// The container, if the finger is anywhere in it, also where nothing would hear it
    func place(_ p: CGPoint) -> ReorderPlace? { home.flatMap { h in says?.isOn == true && h.boxes.contains { b in b.canvas?.view.convert(b.frame, to: nil).contains(p) == true } ? ReorderPlace(h, self) : nil } }

    /// Where a view of it is in the window. Of a list it is all of the row.
    private static func room(_ b: Box) -> CGRect? { let b = sequence(first: b, next: \.over).lazy.compactMap { $0 as? RowBox }.first { _ in true } ?? b; return b.canvas?.view.convert(b.frame, to: nil) }
    /// Who of them is there, or nearest to it: nobody where there is an empty place.
    static func found(_ p: CGPoint, _ rows: [Row]) -> (of: Row, at: Int)? {
        var best: (of: Row, at: Int)?, near = CGFloat.infinity
        func look(_ b: Box, _ one: (of: Row, at: Int)?) {
            guard let r = room(b) else { return }
            let far = hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY))
            if far < near { (best, near) = (one, far) }
        }
        for r in rows {
            if let b = r.each.empty { look(b, nil) }
            for (i, n) in zip(r.each.awake, r.each.all) { n.boxes.forEach { look($0, (r, i)) } }
        }
        return best
    }
    func goes(to p: CGPoint) {
        guard let (r, i) = Self.found(p, rows) else { over = nil; return }
        let all = r.each.ids, at = Place(collection: r.of, before: all[i])
        guard !ids.contains(all[i]) else { over = nil; return }
        guard over != at, things.allSatisfy(r.each.fits) else { return }
        over = at
        // From before it to behind it, and the other way round
        let behind = gap == nil ? all.firstIndex { ids.contains($0) }.map { $0 < i } : to.flatMap { $0.collection != r.of ? nil : $0.before.map { b in all.firstIndex(of: b).map { $0 <= i } ?? false } ?? false }
        put(behind == true ? Place(collection: r.of, before: all[(i + 1)...].first { !ids.contains($0) }) : at)
    }
    /// Nobody would have it where the finger is now.
    func leaves() { over = nil; put(nil) }
    private func put(_ p: Place?) {
        guard p != to else { return }
        to = p
        withAnimation { for r in rows { r.each.carried = p.map { Carried(away: Set(ids), here: $0.collection == r.of ? things : nil, before: $0.before, gap: $0.collection == r.of ? gap : nil) } } }
    }
    /// It is let go: whoever keeps them hears where it is now, and has them in that order from then on. That is where it comes to rest.
    func drops() -> CGRect? {
        let rest = rows.lazy.compactMap { r in r.each.ids.firstIndex(of: self.ids[0]).flatMap { r.each.node(at: $0) }?.boxes.first.flatMap(Self.room) }.first { _ in true }
        let to = to
        withAnimation { put(nil); if let to, to != from { says?.moved(ids, to) } }
        return rest
    }
    func ends() { if to != nil { put(nil) }; if Self.now === self { Self.now = nil }; home?.host?.redrawn(); for r in rows { r.each.boxes.forEach { $0.canvas?.view.setNeedsDisplay() } } }

    /// Something else that is under way, and where it came upon them last
    private static var other: (by: ObjectIdentifier, it: Reorder)?
    static func place(of d: Dragging) -> Place? { other.flatMap { $0.by == ObjectIdentifier(d) ? $0.it.to : nil } }
    static func goes(_ d: Dragging) { if let o = other, o.by == ObjectIdentifier(d) { o.it.leaves(); other = nil } }
    static func comes(_ d: Dragging, _ n: Node?) {
        func look(_ n: Node) -> (Node, Reorders)? { (n as? any Told).flatMap { $0.toldName == "reorders" ? ($0.toldValues[0] as? Reorders).map { (n, $0) } : nil } ?? n.kids.lazy.compactMap(look).first { _ in true } }
        guard let (home, r) = n.flatMap(look), r.isOn else { return }
        if other?.by != ObjectIdentifier(d) { other = (ObjectIdentifier(d), Reorder(d.room.size, home)) }
        other!.it.goes(to: d.finger)
    }

    /// The node of the one that a view is of, and its name while it is among them
    private static func one(of m: Marked) -> (node: Node, id: AnyHashable?)? {
        var n = sequence(first: m as Box, next: { ($0 as? Around)?.own }).reversed().first?.node
        while let one = n, one !== m.node { if let e = one.up as? any Ordered, e.up === m.node { return (one, e.all.firstIndex { $0 === one }.map { e.id(at: e.awake[$0]) }) }; n = one.up }
        return nil
    }
    static func name(of m: Marked) -> AnyHashable? { one(of: m)?.id }
    /// What is carried keeps its place, and isn't seen there, nor where it leaves.
    static func hides(_ m: Marked) -> Bool {
        guard let now, (m.values[0] as? Offer)?.collection != nil, let (node, id) = one(of: m) else { return false }
        if let id, now.ids.contains(id), now.rows.contains(where: { $0.each.up === m.node }) { now.hidden.insert(ObjectIdentifier(node)) }
        return now.hidden.contains(ObjectIdentifier(node))
    }
    private var hidden: Set<ObjectIdentifier> = []
}

/// A container, for what is of it.
final class ReorderPlace: DropPlace {
    private let node: Node, r: Reorder
    init(_ n: Node, _ r: Reorder) { (node, self.r) = (n, r) }
    var placeID: ObjectIdentifier { ObjectIdentifier(node) }
    func takes(_ d: Dragging) -> Bool { true }
    func entered(_ d: Dragging) {}
    func goes(_ d: Dragging) -> UIDropOperation { r.goes(to: d.finger); return .move }
    func left(_ d: Dragging) { r.leaves() }
    func gets(_ d: Dragging) { d.seat = r.drops() }
}

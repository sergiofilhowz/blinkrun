@_spi(Modules) import QuartzCore
@_spi(Modules) import UIKit

// What is let go between the rows of a list: where they make room for it, and which of them it comes before. Measured on Apple's
// simulator (iOS 27.2).

/// What `onInsert` and `dropDestination` of a `ForEach` are answered with.
struct Inserts { let types: [UTType], gets: @MainActor (Int, [NSItemProvider]) -> Void }

extension Inserts {
    /// What comes is read first.
    init<T: Transferable>(_ t: T.Type, _ f: @escaping ([T], Int) -> Void) { self.init(types: T.importedTypes) { i, all in Loading(all) { f($0, i) }.start() } }
}
extension DynamicViewContent {
    public nonisolated func onInsert(of types: [UTType], perform f: @escaping (Int, [NSItemProvider]) -> Void) -> some DynamicViewContent { kept("onInsert", Inserts(types: types, gets: f)) }
    public nonisolated func onInsert(of types: [String], perform f: @escaping (Int, [NSItemProvider]) -> Void) -> some DynamicViewContent { onInsert(of: types.compactMap { UTType($0) }, perform: f) }
    public nonisolated func dropDestination<T: Transferable>(for t: T.Type = T.self, action: @escaping ([T], Int) -> Void) -> some DynamicViewContent { kept("onInsert", Inserts(t, action)) }
}
/// The rows of a table that are said of its data, and something more of them
public struct ModifiedDynamicTableRowContent<Of: DynamicTableRowContent>: OwnRows, DynamicTableRowContent {
    public typealias TableRowValue = Of.TableRowValue
    public typealias TableRowBody = Never
    let of: Of, inserts: Inserts
    public var data: Of.Data { of.data }
    func rows(_ c: @escaping CellOf) -> AnyView { AnyView(SwiftUI.rows(of, c).kept("onInsert", inserts)) }
}
extension DynamicTableRowContent {
    public nonisolated func onInsert(of types: [UTType], perform f: @escaping (Int, [NSItemProvider]) -> Void) -> some DynamicTableRowContent<TableRowValue> { ModifiedDynamicTableRowContent(of: self, inserts: Inserts(types: types, gets: f)) }
    public nonisolated func dropDestination<T: Transferable>(for t: T.Type = T.self, action: @escaping (Int, [T]) -> Void) -> some DynamicTableRowContent<TableRowValue> { ModifiedDynamicTableRowContent(of: self, inserts: Inserts(t) { action($1, $0) }) }
}

/// The room between two rows. Nothing that is let go over a list comes to who is around the list, also where no row takes it.
@MainActor final class RowGap: DropPlace {
    private unowned let list: ListNode
    /// The row that it would come before, for where the finger is, and that from which on all stand further down.
    private var at: ObjectIdentifier?, from: ObjectIdentifier?
    private var room = Chase(0, 20.944)
    /// The rows that there were as it was let go: others are in their place at once.
    private var were: Set<ObjectIdentifier>?
    private static let high: CGFloat = 52
    init(_ l: ListNode) { list = l }
    private func row(_ k: ObjectIdentifier?) -> RowBox? { k.flatMap { k in list.rows.first { $0.key == k } } }
    var isOn: Bool { from != nil }

    // MARK: The finger

    func takes(_ d: Dragging) -> Bool { true }
    func entered(_ d: Dragging) {}
    func goes(_ d: Dragging) -> UIDropOperation {
        // What is taken up in a list doesn't come between its rows.
        guard let v = list.scroll, list.given == nil, list.env.isEnabled else { return .cancel }
        let y = d.location(in: v).y, gap = room.to
        // Who has made room for it is under the finger there too, and who was last stays so where no row is.
        if let r = list.rows.first(where: { r in let top = r.frame.minY + off(r, gap); return y >= (r.key == from ? r.frame.minY : top) && y < top + r.frame.height }) {
            at = r.place != nil && r.deeds.inserts.map { i in d.items.contains { one in i.types.contains { one.itemProvider.hasItemConforming(to: $0) } } } == true ? r.key : nil
        }
        // A session is told of the first time a while after the finger begins to go. They make room once, wherever it goes then.
        if from == nil || gap == 0, let at, d.lasts >= 0.31 { (from, were) = (at, nil); room.go(Self.high); paints() }
        return at == nil ? .cancel : .copy
    }
    func left(_ d: Dragging) { closes() }
    func refuses(_ d: Dragging) { closes() }
    func gets(_ d: Dragging) {
        if let r = row(at), let i = r.place?.at, let f = r.deeds.inserts { f.gets(i, d.items.map(\.itemProvider).filter { p in f.types.contains { p.hasItemConforming(to: $0) } }) }
        closes()
    }
    private func closes() {
        at = nil
        guard isOn else { return }
        were = Set(list.rows.map(\.key))
        room.go(0)
        paints()
    }

    // MARK: Pictures

    private func paints() { list.host?.redrawn(); list.scroll?.setNeedsDisplay() }
    private func off(_ b: Box, _ room: CGFloat) -> CGFloat {
        guard let r = row(from), b.frame.maxY > r.frame.minY + 1e-6 else { return 0 }
        return were.map { all in inwards(b).contains { ($0 as? RowBox).map { !all.contains($0.key) } == true } } == true ? 0 : room
    }
    /// All of a list, each where it is now.
    func write(_ all: [Box], _ pen: Pen, _ f: (Box) -> Void) {
        let now = room.now()
        for b in all {
            let y = off(b, now)
            if y == 0 { f(b); continue }
            pen.list.save()
            pen.list.transform(CGAffineTransform(translationX: 0, y: y))
            f(b)
            pen.list.restore()
        }
        if room.rests, room.to == 0 { (from, were) = (nil, nil) }
    }
}

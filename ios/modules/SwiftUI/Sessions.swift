@_spi(Modules) import UIKit

// What both ends of a drag are told on its way, and what they say of it: which operations there may be, and which of a container's
// things go along.

public struct DragConfiguration: CustomDebugStringConvertible {
    public struct OperationsWithinApp: Sendable { var move: Bool; public init(allowMove: Bool = false) { move = allowMove } }
    public struct OperationsOutsideApp: Sendable { var copy: Bool; public init(allowCopy: Bool = true) { copy = allowCopy } }
    public var operationsWithinApp: OperationsWithinApp, operationsOutsideApp: OperationsOutsideApp
    public init(operationsWithinApp: OperationsWithinApp = .init(), operationsOutsideApp: OperationsOutsideApp = .init()) { (self.operationsWithinApp, self.operationsOutsideApp) = (operationsWithinApp, operationsOutsideApp) }
    public init(allowMove: Bool) { self.init(operationsWithinApp: .init(allowMove: allowMove)) }
    public var debugDescription: String { "DragConfiguration(operationsWithinApp: \(operationsWithinApp), operationsOutsideApp: \(operationsOutsideApp))" }
}
public struct DropConfiguration { public let operation: DropOperation; public init(operation: DropOperation) { self.operation = operation } }

public struct DragSession: Identifiable {
    public struct ID: Hashable, Sendable, CustomDebugStringConvertible { let own: ObjectIdentifier; public var debugDescription: String { "\(own)" } }
    public enum Phase: Hashable, Sendable, CustomStringConvertible {
        case initial, active, ending(DropOperation), ended(DropOperation), dataTransferCompleted
        public var description: String { switch self { case .initial: "initial"; case .active: "active"; case .ending(let o): "ending with operation \(o)"; case .ended(let o): "ended with operation \(o)"; case .dataTransferCompleted: "completed data transfer" } }
    }
    public let id: ID, phase: Phase
    /// In the view that is carried: with several, each of them is told of by itself.
    public var location: CGPoint
    /// A phone says no other, also of several.
    public var draggedItemIndex: Int { -1 }
    let ids: [AnyHashable]
    /// Those of them that are of this type
    public func draggedItemIDs<ItemID: Hashable>(for: ItemID.Type) -> [ItemID] { ids.compactMap { $0.base as? ItemID } }
}
public struct DropSession: Identifiable, CustomDebugStringConvertible {
    public struct ID: Hashable, Sendable, CustomStringConvertible { let own: ObjectIdentifier; public var description: String { "\(own)" } }
    public enum Phase: Hashable, Sendable, CustomStringConvertible {
        case entering, active, exiting, ended(DropOperation), dataTransferCompleted
        public var description: String { switch self { case .entering: "entering"; case .active: "active"; case .exiting: "exiting"; case .ended(let o): "ended with operation \(o)"; case .dataTransferCompleted: "data transfer completed" } }
    }
    public struct LocalSession { let ids: [AnyHashable]; public func draggedItemIDs<ItemID: Hashable>(for: ItemID.Type) -> [ItemID] { ids.compactMap { $0.base as? ItemID } } }
    public let id: ID, phase: Phase
    /// `size`: of the view that hears of it.
    public var location: CGPoint, size: CGSize, itemsCount: Int, suggestedOperations: DropOperation.Set, localSession: LocalSession?
    var place: Reorder.Place?
    public var debugDescription: String { "DropSession(phase: \(phase), location: \(location), itemsCount: \(itemsCount), suggestedOperations: \(suggestedOperations))" }
}
extension DropOperation {
    public struct Set: OptionSet, Hashable, Sendable, CustomStringConvertible {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let copy = Self(rawValue: 1), move = Self(rawValue: 2), forbidden = Self(rawValue: 4), /* nothing of it */ cancel = Self(rawValue: 0)
        public var description: String { let all = [("copy", Self.copy), ("move", .move), ("forbidden", .forbidden)].filter { contains($0.1) }.map(\.0); return "DropOperation.Set(\(all.isEmpty ? "cancel" : all.joined(separator: ", ")))" }
    }
    init(_ o: UIDropOperation) { self = switch o { case .copy: .copy; case .move: .move; case .forbidden: .forbidden; default: .cancel } }
    var kit: UIDropOperation { switch self { case .copy: .copy; case .move: .move; case .forbidden: .forbidden; case .cancel: .cancel } }
}

// MARK: What goes along

/// What a view gives to who takes it up.
struct Gift { var items: [NSItemProvider], ids: [AnyHashable] = [] }
/// What a view of SwiftUI's has taken up, beside what UIKit knows of it.
final class Luggage {
    let ids: [AnyHashable], may: DropOperation.Set
    private var reorder: Reorder?
    init(_ ids: [AnyHashable], _ may: DropOperation.Set) { (self.ids, self.may) = (ids, may) }
    /// It is carried among its own.
    @MainActor func reorders(_ d: Dragging, _ r: Reorder) {
        let then = d.tell
        reorder = r
        d.tell = { what in
            if case .begins = what { r.begins() }
            then(what)
            if case .ended = what { r.ends() }
        }
    }
}
/// Around views that may be taken up together: it says what some of them are. And which of them are chosen.
struct Crate { let of: Any.Type, space: Namespace.ID?, gives: @MainActor ([AnyHashable]) -> Gift }
struct Crated { let of: Any.Type, space: Namespace.ID?, ids: @MainActor () -> [AnyHashable] }

func carried<T: Transferable>(_ v: T) -> NSItemProvider { let p = NSItemProvider(); p.register(v); return p }

extension View {
    nonisolated func gives(in space: Namespace.ID? = nil, preview: (any View)? = nil, _ f: @escaping @MainActor () -> Gift?) -> Kept<Self> { kept("onDrag", Offer(gives: f, preview: preview, space: space)) }

    // The identity of what is carried goes with it: to whom it is let go over in this app, and to a container around it.
    public nonisolated func draggable<Item: Transferable & Identifiable>(_ t: Item.Type = Item.self, containerNamespace: Namespace.ID? = nil, _ item: @escaping () -> Item?) -> some View where Item.ID: Sendable { draggable(t, id: \.id, containerNamespace: containerNamespace, item) }
    public nonisolated func draggable<Item: Transferable & Identifiable>(_ t: Item.Type = Item.self, item: @autoclosure @escaping () -> Item?, containerNamespace: Namespace.ID? = nil) -> some View where Item.ID: Sendable { draggable(t, id: \.id, containerNamespace: containerNamespace, item) }
    public nonisolated func draggable<Item: Transferable, ItemID: Hashable & Sendable>(_ t: Item.Type = Item.self, id: KeyPath<Item, ItemID>, item: @autoclosure @escaping () -> Item?, containerNamespace: Namespace.ID? = nil) -> some View { draggable(t, id: id, containerNamespace: containerNamespace, item) }
    public nonisolated func draggable<Item: Transferable, ItemID: Hashable & Sendable>(_ t: Item.Type = Item.self, id: KeyPath<Item, ItemID>, containerNamespace: Namespace.ID? = nil, _ payload: @escaping () -> Item?) -> some View { gives(in: containerNamespace) { payload().map { Gift(items: [carried($0)], ids: [$0[keyPath: id]]) } } }
    /// The container has what goes by this name.
    public nonisolated func draggable<ItemID: Hashable & Sendable>(containerItemID: ItemID, containerNamespace: Namespace.ID? = nil) -> some View { kept("onDrag", Offer(gives: { Gift(items: [], ids: [containerItemID]) }, preview: nil, space: containerNamespace, name: containerItemID)) }

    public nonisolated func dragContainer<Item: Transferable & Identifiable, Data: Collection<Item>>(for t: Item.Type = Item.self, in space: Namespace.ID? = nil, _ payload: @escaping ([Item.ID]) -> Data) -> some View where Item.ID: Sendable { dragContainer(for: t, itemID: \.id, in: space, payload) }
    public nonisolated func dragContainer<ItemID: Hashable & Sendable, Item: Transferable, Data: Collection<Item>>(for: Item.Type = Item.self, itemID: KeyPath<Item, ItemID>, in space: Namespace.ID? = nil, _ payload: @escaping ([ItemID]) -> Data) -> some View {
        kept("dragContainer", Crate(of: ItemID.self, space: space) { let all = payload($0.compactMap { $0.base as? ItemID }); return Gift(items: all.map(carried), ids: all.map { $0[keyPath: itemID] }) })
    }
    /// Asked of each that is taken up.
    public nonisolated func dragContainer<Item: Transferable & Identifiable, Data: Collection<Item>>(for t: Item.Type = Item.self, in space: Namespace.ID? = nil, _ payload: @escaping (Item.ID) -> Data) -> some View where Item.ID: Sendable { dragContainer(for: t, itemID: \.id, in: space, payload) }
    public nonisolated func dragContainer<ItemID: Hashable & Sendable, Item: Transferable, Data: Collection<Item>>(for t: Item.Type = Item.self, itemID: KeyPath<Item, ItemID>, in space: Namespace.ID? = nil, _ payload: @escaping (ItemID) -> Data) -> some View { dragContainer(for: t, itemID: itemID, in: space) { (all: [ItemID]) in all.flatMap { Array(payload($0)) } } }
    public nonisolated func dragContainerSelection<ItemID: Hashable & Sendable>(_ all: @autoclosure @escaping () -> [ItemID], containerNamespace: Namespace.ID? = nil) -> some View { kept("dragContainerSelection", Crated(of: ItemID.self, space: containerNamespace) { all() }) }

    public nonisolated func dragConfiguration(_ c: DragConfiguration) -> some View { kept("dragConfiguration", c) }
    public nonisolated func dropConfiguration(_ f: @escaping (DropSession) -> DropConfiguration) -> some View { kept("dropConfiguration", f) }
    public nonisolated func onDragSessionUpdated(_ f: @escaping (DragSession) -> Void) -> some View { kept("onDragSessionUpdated", f) }
    public nonisolated func onDropSessionUpdated(_ f: @escaping (DropSession) -> Void) -> some View { kept("onDropSessionUpdated", f) }
    public nonisolated func dropDestination<T: Transferable>(for: T.Type = T.self, isEnabled: Bool = true, action: @escaping ([T], DropSession) -> Void) -> some View {
        kept("onDrop", T.importedTypes, Simple(near: { _ in }) { info in let s = info.session(.entering); Loading(info.providers.filter { $0.carries(T.self) }) { all in action(all, s) }.start(); return true }, isEnabled)
    }
}

extension Reached {
    /// The modifier as it is now: the one that was there at first may have been told of a state that is no more.
    var now: Marked { box.node?.boxes.lazy.compactMap { $0 as? Marked }.first { $0.name == box.name } ?? box }
    /// The finger's place in it
    func place(_ d: Dragging) -> CGPoint { let b = now, p = b.canvas.map { b.brought(d.location(in: $0.view)) } ?? .zero; return CGPoint(x: p.x - b.frame.minX, y: p.y - b.frame.minY) }
}
extension Offer {
    /// What is taken up with this view, by the containers among those around it, from the inside out.
    @MainActor func all(_ around: [Reached]) -> Gift? {
        guard let own = collection == nil ? gives() : Reorder.name(of: around[0].box).map({ Gift(items: [NSItemProvider()], ids: [$0]) }) else { return nil }
        guard let id = own.ids.first else { return own.items.isEmpty ? nil : own }
        let of = type(of: id.base)
        let k = around.firstIndex { $0.box.name == "dragContainer" && ($0.box.values[0] as? Crate).map { $0.of == of && $0.space == space } == true }
        if k == nil, collection == nil { return own.items.isEmpty ? nil : own }
        let said = around[(k ?? 0)...].lazy.compactMap { $0.box.name == "dragContainerSelection" ? $0.box.values[0] as? Crated : nil }.first { $0.of == of && $0.space == space }?.ids()
        // What a list has chosen goes to another place with it.
        let chosen = said ?? (collection == nil ? [] : around[0].row?.chosenWithIt ?? []), some = chosen.contains(id) ? chosen : [id]
        guard let k else { return Gift(items: some.map { _ in NSItemProvider() }, ids: some) }
        let all = (around[k].box.values[0] as! Crate).gives(some)
        return all.items.isEmpty ? nil : all
    }
    /// What the views around it say of how it may end, and who of them is told of its way.
    @MainActor static func watched(_ d: Dragging, _ ids: [AnyHashable], _ around: [Reached]) {
        let how = around.first { $0.box.name == "dragConfiguration" }?.box.values[0] as? DragConfiguration
        let (ids, views) = carried(ids, around)
        d.localContext = Luggage(ids, how?.operationsWithinApp.move == false ? .copy : [.copy, .move])
        let who = around.filter { $0.box.name == "onDragSessionUpdated" }, then = d.tell
        if who.isEmpty { return }
        d.tell = { [unowned d] what in
            then(what)
            func say(_ p: DragSession.Phase) { for one in who { for at in views { (one.now.values[0] as? (DragSession) -> Void)?(DragSession(id: .init(own: ObjectIdentifier(d)), phase: p, location: at.place(d), ids: ids)) } } }
            switch what {
            // It is on its way before it says that it begins, and nothing is said of `ending`: both so on a phone.
            case .begins: say(.active); say(.initial)
            case .moved: say(.active)
            case .ended(let o): say(.ended(DropOperation(o))); if o == .copy || o == .move { say(.dataTransferCompleted) }
            case .ends, .given: break
            }
        }
    }
    /// Who goes along, and the views that they are of: several in the order that they stand in.
    @MainActor private static func carried(_ ids: [AnyHashable], _ around: [Reached]) -> ([AnyHashable], [Reached]) {
        var left = ids, found: [(id: AnyHashable, at: Reached)] = []
        func look(_ n: Node) {
            if let t = n as? any Told, t.toldName == "onDrag", let id = (t.toldValues[0] as? Offer)?.name, let k = left.firstIndex(of: id), let b = n.boxes.lazy.compactMap({ $0 as? Marked }).first(where: { $0.name == "onDrag" }) { left.remove(at: k); found.append((id, Reached(box: b, at: .zero))) }
            if !left.isEmpty { n.kids.forEach(look) }
        }
        if ids.count > 1, let home = around.first(where: { $0.box.name == "dragContainer" })?.box.node { look(home) }
        return (found.map(\.id) + left, found.isEmpty ? [around[0]] : found.map(\.at))
    }
}
extension Dragging {
    func session(_ p: DropSession.Phase, at: CGPoint, _ size: CGSize) -> DropSession {
        let own = localContext as? Luggage
        return DropSession(id: .init(own: ObjectIdentifier(self)), phase: p, location: at, size: size, itemsCount: items.count, suggestedOperations: own?.may ?? (allowsMoveOperation ? [.copy, .move] : .copy), localSession: .init(ids: own?.ids ?? []), place: Reorder.place(of: self))
    }
}

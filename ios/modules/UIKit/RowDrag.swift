import CoreGraphics
@_spi(Modules) import QuartzCore

// Rows of a table and items of a collection that a finger takes along, within their list or to another one, and what a list does with
// what is let go over it. The finger and its picture are `Dragging`'s; here is what the two lists and their delegates have of it.

// MARK: What both lists are asked and told

@MainActor @preconcurrency public protocol UITableViewDragDelegate: NSObjectProtocol {
    func tableView(_ tableView: UITableView, itemsForBeginning session: any UIDragSession, at indexPath: IndexPath) -> [UIDragItem]
    func tableView(_ tableView: UITableView, itemsForAddingTo session: any UIDragSession, at indexPath: IndexPath, point: CGPoint) -> [UIDragItem]
    func tableView(_ tableView: UITableView, dragPreviewParametersForRowAt indexPath: IndexPath) -> UIDragPreviewParameters?
    func tableView(_ tableView: UITableView, dragSessionWillBegin session: any UIDragSession)
    func tableView(_ tableView: UITableView, dragSessionDidEnd session: any UIDragSession)
    func tableView(_ tableView: UITableView, dragSessionAllowsMoveOperation session: any UIDragSession) -> Bool
    func tableView(_ tableView: UITableView, dragSessionIsRestrictedToDraggingApplication session: any UIDragSession) -> Bool
}
extension UITableViewDragDelegate {
    public func tableView(_ tableView: UITableView, itemsForAddingTo session: any UIDragSession, at indexPath: IndexPath, point: CGPoint) -> [UIDragItem] { [] }
    public func tableView(_ tableView: UITableView, dragPreviewParametersForRowAt indexPath: IndexPath) -> UIDragPreviewParameters? { nil }
    public func tableView(_ tableView: UITableView, dragSessionWillBegin session: any UIDragSession) {}
    public func tableView(_ tableView: UITableView, dragSessionDidEnd session: any UIDragSession) {}
    public func tableView(_ tableView: UITableView, dragSessionAllowsMoveOperation session: any UIDragSession) -> Bool { true }
    public func tableView(_ tableView: UITableView, dragSessionIsRestrictedToDraggingApplication session: any UIDragSession) -> Bool { false }
}
@MainActor @preconcurrency public protocol UITableViewDropDelegate: NSObjectProtocol {
    func tableView(_ tableView: UITableView, performDropWith coordinator: any UITableViewDropCoordinator)
    func tableView(_ tableView: UITableView, canHandle session: any UIDropSession) -> Bool
    func tableView(_ tableView: UITableView, dropSessionDidEnter session: any UIDropSession)
    func tableView(_ tableView: UITableView, dropSessionDidUpdate session: any UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal
    func tableView(_ tableView: UITableView, dropSessionDidExit session: any UIDropSession)
    func tableView(_ tableView: UITableView, dropSessionDidEnd session: any UIDropSession)
    func tableView(_ tableView: UITableView, dropPreviewParametersForRowAt indexPath: IndexPath) -> UIDragPreviewParameters?
}
extension UITableViewDropDelegate {
    public func tableView(_ tableView: UITableView, canHandle session: any UIDropSession) -> Bool { true }
    public func tableView(_ tableView: UITableView, dropSessionDidEnter session: any UIDropSession) {}
    public func tableView(_ tableView: UITableView, dropSessionDidUpdate session: any UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal { UITableViewDropProposal(operation: .copy, intent: .insertAtDestinationIndexPath) }
    public func tableView(_ tableView: UITableView, dropSessionDidExit session: any UIDropSession) {}
    public func tableView(_ tableView: UITableView, dropSessionDidEnd session: any UIDropSession) {}
    public func tableView(_ tableView: UITableView, dropPreviewParametersForRowAt indexPath: IndexPath) -> UIDragPreviewParameters? { nil }
}
@MainActor @preconcurrency open class UITableViewDropProposal: UIDropProposal {
    @_foreign public nonisolated enum Intent: Int, Sendable { case unspecified, insertAtDestinationIndexPath, insertIntoDestinationIndexPath, automatic }
    public let intent: Intent
    public init(operation: UIDropOperation, intent: Intent) { self.intent = intent; super.init(operation: operation) }
    public override convenience init(operation: UIDropOperation) { self.init(operation: operation, intent: .unspecified) }
    override func another() -> UIDropProposal { UITableViewDropProposal(operation: operation, intent: intent) }
}
@MainActor @preconcurrency public protocol UITableViewDropItem: NSObjectProtocol { var dragItem: UIDragItem { get }; var sourceIndexPath: IndexPath? { get }; var previewSize: CGSize { get } }
@MainActor @preconcurrency public protocol UITableViewDropCoordinator: NSObjectProtocol {
    var items: [any UITableViewDropItem] { get }
    var destinationIndexPath: IndexPath? { get }
    var proposal: UITableViewDropProposal { get }
    var session: any UIDropSession { get }
    @discardableResult func drop(_ dragItem: UIDragItem, to placeholder: UITableViewDropPlaceholder) -> any UITableViewDropPlaceholderContext
    @discardableResult func drop(_ dragItem: UIDragItem, toRowAt indexPath: IndexPath) -> any UIDragAnimating
    @discardableResult func drop(_ dragItem: UIDragItem, intoRowAt indexPath: IndexPath, rect: CGRect) -> any UIDragAnimating
    @discardableResult func drop(_ dragItem: UIDragItem, to target: UIDragPreviewTarget) -> any UIDragAnimating
}
/// A row that stands where something will be once it has come.
@MainActor @preconcurrency open class UITableViewPlaceholder: NSObject {
    public let insertionIndexPath: IndexPath, reuseIdentifier: String, rowHeight: CGFloat
    open var cellUpdateHandler: ((UITableViewCell) -> Void)?
    public init(insertionIndexPath: IndexPath, reuseIdentifier: String, rowHeight: CGFloat) { (self.insertionIndexPath, self.reuseIdentifier, self.rowHeight) = (insertionIndexPath, reuseIdentifier, rowHeight) }
}
@MainActor @preconcurrency open class UITableViewDropPlaceholder: UITableViewPlaceholder { open var previewParametersProvider: ((UITableViewCell) -> UIDragPreviewParameters?)? }
@MainActor @preconcurrency public protocol UITableViewDropPlaceholderContext: UIDragAnimating {
    var dragItem: UIDragItem { get }
    @discardableResult func commitInsertion(dataSourceUpdates: (IndexPath) -> Void) -> Bool
    @discardableResult func deletePlaceholder() -> Bool
}

@MainActor @preconcurrency public protocol UICollectionViewDragDelegate: NSObjectProtocol {
    func collectionView(_ collectionView: UICollectionView, itemsForBeginning session: any UIDragSession, at indexPath: IndexPath) -> [UIDragItem]
    func collectionView(_ collectionView: UICollectionView, itemsForAddingTo session: any UIDragSession, at indexPath: IndexPath, point: CGPoint) -> [UIDragItem]
    func collectionView(_ collectionView: UICollectionView, dragPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters?
    func collectionView(_ collectionView: UICollectionView, dragSessionWillBegin session: any UIDragSession)
    func collectionView(_ collectionView: UICollectionView, dragSessionDidEnd session: any UIDragSession)
    func collectionView(_ collectionView: UICollectionView, dragSessionAllowsMoveOperation session: any UIDragSession) -> Bool
    func collectionView(_ collectionView: UICollectionView, dragSessionIsRestrictedToDraggingApplication session: any UIDragSession) -> Bool
}
extension UICollectionViewDragDelegate {
    public func collectionView(_ collectionView: UICollectionView, itemsForAddingTo session: any UIDragSession, at indexPath: IndexPath, point: CGPoint) -> [UIDragItem] { [] }
    public func collectionView(_ collectionView: UICollectionView, dragPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters? { nil }
    public func collectionView(_ collectionView: UICollectionView, dragSessionWillBegin session: any UIDragSession) {}
    public func collectionView(_ collectionView: UICollectionView, dragSessionDidEnd session: any UIDragSession) {}
    public func collectionView(_ collectionView: UICollectionView, dragSessionAllowsMoveOperation session: any UIDragSession) -> Bool { true }
    public func collectionView(_ collectionView: UICollectionView, dragSessionIsRestrictedToDraggingApplication session: any UIDragSession) -> Bool { false }
}
@MainActor @preconcurrency public protocol UICollectionViewDropDelegate: NSObjectProtocol {
    func collectionView(_ collectionView: UICollectionView, performDropWith coordinator: any UICollectionViewDropCoordinator)
    func collectionView(_ collectionView: UICollectionView, canHandle session: any UIDropSession) -> Bool
    func collectionView(_ collectionView: UICollectionView, dropSessionDidEnter session: any UIDropSession)
    func collectionView(_ collectionView: UICollectionView, dropSessionDidUpdate session: any UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UICollectionViewDropProposal
    func collectionView(_ collectionView: UICollectionView, dropSessionDidExit session: any UIDropSession)
    func collectionView(_ collectionView: UICollectionView, dropSessionDidEnd session: any UIDropSession)
    func collectionView(_ collectionView: UICollectionView, dropPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters?
}
extension UICollectionViewDropDelegate {
    public func collectionView(_ collectionView: UICollectionView, canHandle session: any UIDropSession) -> Bool { true }
    public func collectionView(_ collectionView: UICollectionView, dropSessionDidEnter session: any UIDropSession) {}
    public func collectionView(_ collectionView: UICollectionView, dropSessionDidUpdate session: any UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UICollectionViewDropProposal { UICollectionViewDropProposal(operation: .copy, intent: .insertAtDestinationIndexPath) }
    public func collectionView(_ collectionView: UICollectionView, dropSessionDidExit session: any UIDropSession) {}
    public func collectionView(_ collectionView: UICollectionView, dropSessionDidEnd session: any UIDropSession) {}
    public func collectionView(_ collectionView: UICollectionView, dropPreviewParametersForItemAt indexPath: IndexPath) -> UIDragPreviewParameters? { nil }
}
@MainActor @preconcurrency open class UICollectionViewDropProposal: UIDropProposal {
    @_foreign public nonisolated enum Intent: Int, Sendable { case unspecified, insertAtDestinationIndexPath, insertIntoDestinationIndexPath }
    public let intent: Intent
    public init(operation: UIDropOperation, intent: Intent) { self.intent = intent; super.init(operation: operation) }
    public override convenience init(operation: UIDropOperation) { self.init(operation: operation, intent: .unspecified) }
    override func another() -> UIDropProposal { UICollectionViewDropProposal(operation: operation, intent: intent) }
}
@MainActor @preconcurrency public protocol UICollectionViewDropItem: NSObjectProtocol { var dragItem: UIDragItem { get }; var sourceIndexPath: IndexPath? { get }; var previewSize: CGSize { get } }
@MainActor @preconcurrency public protocol UICollectionViewDropCoordinator: NSObjectProtocol {
    var items: [any UICollectionViewDropItem] { get }
    var destinationIndexPath: IndexPath? { get }
    var proposal: UICollectionViewDropProposal { get }
    var session: any UIDropSession { get }
    @discardableResult func drop(_ dragItem: UIDragItem, to placeholder: UICollectionViewDropPlaceholder) -> any UICollectionViewDropPlaceholderContext
    @discardableResult func drop(_ dragItem: UIDragItem, toItemAt indexPath: IndexPath) -> any UIDragAnimating
    @discardableResult func drop(_ dragItem: UIDragItem, intoItemAt indexPath: IndexPath, rect: CGRect) -> any UIDragAnimating
    @discardableResult func drop(_ dragItem: UIDragItem, to target: UIDragPreviewTarget) -> any UIDragAnimating
}
@MainActor @preconcurrency open class UICollectionViewPlaceholder: NSObject {
    public let insertionIndexPath: IndexPath, reuseIdentifier: String
    open var cellUpdateHandler: ((UICollectionViewCell) -> Void)?
    public init(insertionIndexPath: IndexPath, reuseIdentifier: String) { (self.insertionIndexPath, self.reuseIdentifier) = (insertionIndexPath, reuseIdentifier) }
}
@MainActor @preconcurrency open class UICollectionViewDropPlaceholder: UICollectionViewPlaceholder { open var previewParametersProvider: ((UICollectionViewCell) -> UIDragPreviewParameters?)? }
@MainActor @preconcurrency public protocol UICollectionViewDropPlaceholderContext: UIDragAnimating {
    var dragItem: UIDragItem { get }
    @discardableResult func commitInsertion(dataSourceUpdates: (IndexPath) -> Void) -> Bool
    @discardableResult func deletePlaceholder() -> Bool
    func setNeedsCellUpdate()
}

/// What is to happen while the picture of what was let go comes to rest, and after that.
@MainActor @preconcurrency public protocol UIDragAnimating: NSObjectProtocol {
    func addAnimations(_ animations: @escaping () -> Void)
    func addCompletion(_ completion: @escaping (UIViewAnimatingPosition) -> Void)
}
class DropMoves: NSObject, UIDragAnimating {
    static let long = 0.5
    private var after: [(UIViewAnimatingPosition) -> Void] = [], along: [() -> Void] = []
    /// How long until all is over, which is later than the picture is at rest, if that isn't for somebody else to say.
    init(_ whole: Double? = 0.5) {
        super.init()
        DispatchQueue.main.async { MainActor.assumeIsolated { let all = self.along; if !all.isEmpty { UIView.animate(withDuration: Self.long) { all.forEach { $0() } } } } }
        if let whole { Frame.after(whole) { [self] in ends() } }
    }
    func ends() { let all = after; after = []; all.forEach { $0(.end) } }
    func addAnimations(_ a: @escaping () -> Void) { along.append(a) }
    func addCompletion(_ c: @escaping (UIViewAnimatingPosition) -> Void) { after.append(c) }
}

// MARK: The list

@MainActor protocol Laden: Menued {
    /// The item at a point, if somebody makes something of it that can be taken along
    func cargo(_ s: Dragging, at i: IndexPath) -> [UIDragItem]
    func cargoLook(_ i: IndexPath, dropped: Bool) -> UIPreviewParameters?
    func cargoTold(_ s: Dragging, begins: Bool)
    /// It puts what it moves itself in its new place, and asks where that is, also if somebody gets what is let go: a table does.
    var sorts: Bool { get }
    /// Which cell something would go into, and whether anything is over it at all
    func aims(_ i: IndexPath?, _ on: Bool)
    /// How a cell is told that it is on its way
    func cargoState(_ i: IndexPath, _ on: Int)
    /// Whether the source itself lets it go to another place.
    func cargoMoves(_ i: IndexPath) -> Bool
    var isDock: Bool { get }
    func dockMay(_ s: Dragging) -> Bool
    func dockTold(_ s: Dragging, _ e: Dock.Event)
    /// What would become of it there: an intent of 1 is a place between others, 2 one in the cell, 3 either of them.
    func dockSays(_ s: Dragging, _ i: IndexPath?) -> (proposal: UIDropProposal, intent: Int)
    func dockGets(_ d: Dragging, _ to: IndexPath?, _ from: IndexPath?, _ p: UIDropProposal)
    /// Where something from elsewhere would go; the place may be after the last one.
    func place(for p: CGPoint) -> IndexPath?
    /// The others make room for it there, or not any more.
    func opens(_ i: IndexPath?)
    /// All are where they were before one of them was taken along.
    func closes()
    func frame(at i: IndexPath) -> CGRect?
    var rowMenus: RowMenus { get }
    func stands(_ h: Standing)
    func standsNoMore(_ h: Standing, _ then: ((IndexPath) -> Void)?) -> Bool
}

/// What a list has of things that are taken along: what begins in it, and what is over it.
@MainActor final class Dock: NSObject, DropPlace {
    enum Event { case enters, exits, ends }
    /// A drag may outlive a list that it has been over.
    private weak var held: (any Laden)?
    private var list: any Laden { held! }
    private var hold: DragHold?
    /// The one of its own that is on its way, and where it would go.
    private(set) var from: IndexPath?, to: IndexPath?
    private(set) weak var drag: Dragging?
    private(set) var isOver = false
    /// From when it is let go until all is over, for who took it and who gets it
    fileprivate static let whole = 0.87
    /// One of its own is to be there twice: the others make room as for something from elsewhere.
    private var twice = false
    private var says: (proposal: UIDropProposal, intent: Int)?, beats: Timer?, beaten = 0.0
    init(_ l: any Laden) { held = l; super.init() }
    /// Whether anything can be taken from it.
    var isOpen = false {
        didSet {
            guard oldValue != isOpen else { return }
            if !isOpen { hold.map(list.removeGestureRecognizer); hold = nil; return }
            let h = DragHold { [weak self] in self?.take(at: $0) }
            hold = h
            list.addGestureRecognizer(h)
        }
    }

    private func take(at p: CGPoint) -> Dragging? {
        guard let i = list.rowPath(at: p), let cell = list.rowFace(i) else { return nil }
        let d = Dragging(from: list)
        d.whole = Self.whole
        d.at(list.convert(p, to: nil))
        d.items = list.cargo(d, at: i)
        // What nobody takes along may still have a menu, and what has both shows it if the finger stays.
        guard let first = d.items.first else { list.rowMenus.opens(i); return nil }
        list.rowsLetGo()
        if list.rowMenus.has(i) { d.menu = { [weak list] in list?.rowMenus.opens(i) } }
        let look = list.cargoLook(i, dropped: false)
        d.picture = DragPicture(cell, look)
        d.room = CGRect(origin: cell.convert((look?.visiblePath?.bounds ?? cell.bounds).origin, to: nil), size: d.picture.size)
        if let own = first.previewProvider { d.preview = { own().map { DragPicture($0.view, $0.parameters) } } }
        (drag, from, to) = (d, i, i)
        list.cargoState(i, 1)
        d.tell = { [weak self] what in
            guard let self else { return }
            switch what {
            case .begins: list.cargoTold(d, begins: true); list.cargoState(i, 2); shade(.half)
            case .moved: break
            case .ends(let o): if o == .cancel { _ = list.cargoLook(i, dropped: false) }
            // Somebody has it: it is over here at once. Nobody has: once it is back.
            case .given: list.cargoTold(d, begins: false)
            case .ended(let o):
                if o == .cancel { list.cargoTold(d, begins: false) }
                clear()
            }
        }
        d.undone = { [weak self] in self?.clear() }
        return d
    }
    /// All are again as if nothing was taken.
    private func clear() {
        shade(.whole)
        if let from { list.cargoState(from, 0) }
        (from, to, twice) = (nil, nil, false)
    }
    /// What is left of the one that is on its way where it was: half of it, and nothing as long as it only goes to another place of its list.
    private enum Left { case whole, half, none }
    private weak var shaded: UIView?
    private var was: CGFloat = 1
    private func shade(_ l: Left) {
        let c = l == .whole ? nil : from.flatMap(list.rowFace)
        if c !== shaded { shaded?.alpha = was; shaded?.layer.away = false; shaded = c; was = c?.alpha ?? 1 }
        guard let c else { return }
        c.layer.away = l == .none
        if c.alpha != was / 2 { c.alpha = was / 2 }
    }

    // MARK: What is over it
    func takes(_ d: Dragging) -> Bool {
        if list.isDock { return list.dockMay(d) }
        // Items change their places only by who gets them, rows also by themselves.
        return list.sorts && d === drag && from.map(list.cargoMoves) == true
    }
    func entered(_ d: Dragging) { isOver = true; d.whole = Self.whole; if list.isDock { list.dockTold(d, .enters) } }
    private var isOwn: Bool { from != nil && Dragging.now === drag }
    func goes(_ d: Dragging) -> UIDropOperation {
        guard held != nil else { return .cancel }
        let p = d.location(in: list), own = isOwn
        defer { hurry(d) }
        // Within its own list it goes from place to place; something else finds one between two others.
        let goal = own && !twice ? list.rowFinds(from!, over: p, now: to!) : list.place(for: p)
        guard list.isDock else { shift(list.rowAsks(from!, goal!, now: to!)); shade(.none); return .move }
        // An item that has made its way is what is under the finger there.
        let s = list.dockSays(d, own && !twice && !list.sorts && goal == to && to != from ? from : goal)
        says = s
        list.aims(s.intent == 2 && s.proposal.operation != .cancel && s.proposal.operation != .forbidden ? list.rowPath(at: p) : nil, true)
        let o = s.proposal.operation, opens = (s.intent == 1 || s.intent == 3) && (o == .move || o == .copy)
        if own, !list.sorts, opens, o == .copy, goal != from || twice { doubles(goal); shade(.half); return o }
        if own, twice { list.opens(nil); (twice, to) = (false, from) }
        let asked = own ? list.rowAsks(from!, goal ?? from!, now: to!) : goal
        // Into a cell nothing has to make room.
        shift(opens ? asked : nil)
        if own { shade(opens && (list.sorts || to != from) ? .none : .half) }
        return o
    }
    private func shift(_ goal: IndexPath?) {
        if isOwn, !twice, let from {
            let goal = goal ?? from
            guard goal != to else { return }
            to = goal
            list.rowsPart(from, to: goal)
        } else if goal != to { to = goal; list.opens(goal) }
    }
    private func doubles(_ goal: IndexPath?) {
        if !twice { if to != from { list.rowsPart(from!, to: from!) }; (twice, to) = (true, nil) }
        shift(goal)
    }
    func left(_ d: Dragging) {
        guard held != nil else { return }
        (isOver, says) = (false, nil)
        list.aims(nil, false)
        quiet()
        shift(nil)
        if from != nil { list.closes(); twice = false; to = from; shade(.half) }
        if list.isDock { list.dockTold(d, .exits) }
    }
    func gets(_ d: Dragging) {
        isOver = false
        list.aims(nil, false)
        quiet()
        let own = isOwn, goal = to, s = says
        says = nil
        // The source is told of a row that only went to another place.
        if own, let from, let goal, list.sorts, !list.isDock || s?.intent != 2 && s?.proposal.operation == .move, list.cargoMoves(from) {
            shade(.whole)
            list.rowDrops(from, to: goal)
            land(d, goal)
            self.to = nil
            return
        }
        guard list.isDock, let s else { return shift(nil) }
        let into = s.intent == 2, at = into ? list.rowPath(at: d.location(in: list)) : goal
        let was = own ? from : nil
        clear()
        list.dockGets(d, at, was, s.proposal)
    }
    /// The picture comes to rest on a cell, which is seen from then on.
    private func land(_ d: Dragging, _ i: IndexPath) {
        _ = list.cargoLook(i, dropped: true)
        guard let r = list.frame(at: i) else { return }
        d.figure?.rests(on: list.convert(r, to: nil))
        list.rowFace(i)?.layer.away = true
        Frame.after(DropMoves.long * 0.8) { [weak list] in list?.rowFace(i)?.layer.away = false }
        from = nil
    }
    func over(_ d: Dragging) { if let list = held, list.isDock { list.dockTold(d, .ends) } }

    /// Near an end of what is seen the rows go by, the faster the nearer.
    private func rush(_ d: Dragging) -> CGFloat {
        let i = list.adjustedContentInset, y = d.location(in: list).y - list.contentOffset.y, top = i.top + 68 - y, bottom = y - (list.bounds.height - i.bottom - 68)
        func speed(_ d: CGFloat) -> CGFloat { let k = min(1, 12 * d / list.bounds.height); return 1200 * k * k }
        return bottom > 0 ? speed(bottom) : top > 0 ? -speed(top) : 0
    }
    private func hurry(_ d: Dragging) {
        let now = Frame.time, by = rush(d) * CGFloat(max(0, min(0.1, now - beaten))), e = list.ends.y
        beaten = now
        let y = max(e.lowerBound, min(e.upperBound, list.contentOffset.y + by))
        if by != 0, y != list.contentOffset.y { list.contentOffset.y = y }
    }
    private func quiet() { beaten = 0 }
}

/// A cell that stands for something that hasn't come yet.
@MainActor final class Standing { var at: IndexPath; let id: String, high: CGFloat, dress: (UIView) -> Void; init(_ i: IndexPath, _ id: String, _ high: CGFloat, _ dress: @escaping (UIView) -> Void) { (at, self.id, self.high, self.dress) = (i, id, high, dress) } }

/// What was let go over a list, and where it comes to rest.
class Landing: NSObject {
    fileprivate final class Item: NSObject, UITableViewDropItem, UICollectionViewDropItem {
        let dragItem: UIDragItem, sourceIndexPath: IndexPath?, previewSize: CGSize
        init(_ i: UIDragItem, _ from: IndexPath?, _ s: CGSize) { (dragItem, sourceIndexPath, previewSize) = (i, from, s) }
    }
    fileprivate final class Place: DropMoves, UITableViewDropPlaceholderContext, UICollectionViewDropPlaceholderContext {
        let dragItem: UIDragItem, stand: Standing
        private weak var list: (any Laden)?
        init(_ i: UIDragItem, _ s: Standing, _ l: any Laden) { (dragItem, stand, list) = (i, s, l); super.init(Dock.whole) }
        func commitInsertion(dataSourceUpdates f: (IndexPath) -> Void) -> Bool { withoutActuallyEscaping(f) { f in list?.standsNoMore(stand, f) ?? false } }
        func deletePlaceholder() -> Bool { list?.standsNoMore(stand, nil) ?? false }
        func setNeedsCellUpdate() { if let c = list?.rowFace(stand.at) { stand.dress(c) } }
    }
    fileprivate let drag: Dragging, all: [Item], how: UIDropProposal
    private unowned let list: any Laden
    let destinationIndexPath: IndexPath?
    init(_ d: Dragging, _ to: IndexPath?, _ from: IndexPath?, _ p: UIDropProposal, _ l: any Laden) {
        (drag, destinationIndexPath, how, list) = (d, to, p, l)
        // What comes from elsewhere is said to be no larger than this: of a row 402 wide Apple's says 160 × 20.7.
        let s = d.picture.size, k = from == nil ? min(1, 160 / max(1, s.width, s.height)) : 1
        all = d.items.map { Item($0, $0 === d.items.first ? from : nil, CGSize(width: s.width * k, height: s.height * k)) }
    }
    var session: any UIDropSession { drag }
    fileprivate func rest(_ r: CGRect?) -> DropMoves { if let r { drag.figure?.rests(on: list.convert(r, to: nil)) }; return DropMoves(Dock.whole) }
    /// It is seen once its picture has come to rest on it.
    fileprivate func rest(at i: IndexPath) -> DropMoves {
        list.layoutIfNeeded()
        if let c = list.rowFace(i) { c.layer.away = true; Frame.after(DropMoves.long * 0.8) { [weak c] in c?.layer.away = false } }
        let part = list.cargoLook(i, dropped: true)?.visiblePath?.bounds
        return rest(list.frame(at: i).map { r in part?.offsetBy(dx: r.minX, dy: r.minY) ?? r })
    }
    fileprivate func rest(in p: IndexPath, _ r: CGRect) -> DropMoves { rest(list.frame(at: p).map { r.offsetBy(dx: $0.minX, dy: $0.minY) }) }
    func drop(_ i: UIDragItem, to t: UIDragPreviewTarget) -> any UIDragAnimating {
        let s = drag.picture.size, m = t.transform, w = s.width * hypot(m.a, m.b), h = s.height * hypot(m.c, m.d)
        drag.figure?.rests(on: t.container.convert(CGRect(x: t.center.x - w / 2, y: t.center.y - h / 2, width: w, height: h), to: nil))
        return DropMoves(Dock.whole)
    }
    fileprivate func stand(_ i: UIDragItem, _ s: Standing) -> Place {
        list.stands(s)
        list.layoutIfNeeded()
        _ = rest(list.frame(at: s.at))
        return Place(i, s, list)
    }
}
final class RowLanding: Landing, UITableViewDropCoordinator {
    var items: [any UITableViewDropItem] { all }
    /// One that leaves it open whether it goes into a row is told what became of it: between two.
    var proposal: UITableViewDropProposal { let p = how as? UITableViewDropProposal; return p == nil || p!.intent == .automatic ? UITableViewDropProposal(operation: how.operation, intent: p == nil ? .unspecified : .insertAtDestinationIndexPath) : p! }
    func drop(_ i: UIDragItem, toRowAt p: IndexPath) -> any UIDragAnimating { rest(at: p) }
    func drop(_ i: UIDragItem, intoRowAt p: IndexPath, rect: CGRect) -> any UIDragAnimating { rest(in: p, rect) }
    func drop(_ i: UIDragItem, to p: UITableViewDropPlaceholder) -> any UITableViewDropPlaceholderContext { stand(i, Standing(p.insertionIndexPath, p.reuseIdentifier, p.rowHeight) { c in (c as? UITableViewCell).map { p.cellUpdateHandler?($0) } }) }
}
final class GridLanding: Landing, UICollectionViewDropCoordinator {
    var items: [any UICollectionViewDropItem] { all }
    var proposal: UICollectionViewDropProposal { how as? UICollectionViewDropProposal ?? UICollectionViewDropProposal(operation: how.operation) }
    func drop(_ i: UIDragItem, toItemAt p: IndexPath) -> any UIDragAnimating { rest(at: p) }
    func drop(_ i: UIDragItem, intoItemAt p: IndexPath, rect: CGRect) -> any UIDragAnimating { rest(in: p, rect) }
    func drop(_ i: UIDragItem, to p: UICollectionViewDropPlaceholder) -> any UICollectionViewDropPlaceholderContext { stand(i, Standing(p.insertionIndexPath, p.reuseIdentifier, 0) { c in (c as? UICollectionViewCell).map { p.cellUpdateHandler?($0) } }) }
}

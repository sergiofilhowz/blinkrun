import CoreGraphics
@_spi(Modules) import QuartzCore

// What a finger takes up by a long press, carries over other views, and lets go over one that will have it. One thing at a time: a
// view says what can be taken from it by a UIDragInteraction and what it takes by a UIDropInteraction, and SwiftUI's boxes say the same
// by `DropPlace`.

@_foreign public nonisolated enum UIDropOperation: UInt, Sendable { case cancel, forbidden, copy, move }
@MainActor @preconcurrency public final class UIDragItem: NSObject { public let itemProvider: NSItemProvider; public var localObject: Any?, previewProvider: (() -> UIDragPreview?)?; public init(itemProvider: NSItemProvider) { self.itemProvider = itemProvider } }
@MainActor @preconcurrency public final class UIDragPreview: NSObject { public let view: UIView, parameters: UIPreviewParameters; public init(view: UIView, parameters: UIPreviewParameters) { (self.view, self.parameters) = (view, parameters) }; public convenience init(view: UIView) { self.init(view: view, parameters: UIPreviewParameters()) } }
@MainActor @preconcurrency public final class UIPreviewParameters: NSObject { public var visiblePath: UIBezierPath?, backgroundColor: UIColor?, shadowPath: UIBezierPath?; public override init() { super.init() } }
@MainActor @preconcurrency public class UITargetedPreview: NSObject { public let view: UIView, parameters: UIPreviewParameters; public init(view: UIView, parameters: UIPreviewParameters = UIPreviewParameters()) { (self.view, self.parameters) = (view, parameters) } }
@MainActor @preconcurrency public final class UITargetedDragPreview: UITargetedPreview {}

@MainActor @preconcurrency public protocol UIDragDropSession: NSObjectProtocol {
    var items: [UIDragItem] { get }
    func location(in view: UIView) -> CGPoint
    var allowsMoveOperation: Bool { get }
    var isRestrictedToDraggingApplication: Bool { get }
    func hasItemsConforming(toTypeIdentifiers: [String]) -> Bool
    func canLoadObjects<T>(ofClass: T.Type) -> Bool
}
@MainActor @preconcurrency public protocol UIDragSession: UIDragDropSession { var localContext: Any? { get set } }
@MainActor @preconcurrency public protocol UIDropSession: UIDragDropSession {
    var localDragSession: (any UIDragSession)? { get }
    @discardableResult func loadObjects<T>(ofClass: T.Type, completion: @escaping ([T]) -> Void) -> Progress
}
@MainActor @preconcurrency public class UIDropProposal: NSObject { public let operation: UIDropOperation; public var isPrecise = false, prefersFullSizePreview = false; public init(operation: UIDropOperation) { self.operation = operation } }

@MainActor @preconcurrency public protocol UIDragInteractionDelegate: NSObjectProtocol {
    func dragInteraction(_ i: UIDragInteraction, itemsForBeginning: any UIDragSession) -> [UIDragItem]
    func dragInteraction(_ i: UIDragInteraction, previewForLifting: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview?
    func dragInteraction(_ i: UIDragInteraction, sessionWillBegin: any UIDragSession)
    func dragInteraction(_ i: UIDragInteraction, sessionDidMove: any UIDragSession)
    func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, willEndWith: UIDropOperation)
    func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, didEndWith: UIDropOperation)
}
extension UIDragInteractionDelegate {
    public func dragInteraction(_ i: UIDragInteraction, previewForLifting: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview? { nil }
    public func dragInteraction(_ i: UIDragInteraction, sessionWillBegin: any UIDragSession) {}
    public func dragInteraction(_ i: UIDragInteraction, sessionDidMove: any UIDragSession) {}
    public func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, willEndWith: UIDropOperation) {}
    public func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, didEndWith: UIDropOperation) {}
}
@MainActor @preconcurrency public final class UIDragInteraction: Interaction {
    public weak var delegate: (any UIDragInteractionDelegate)?
    public var isEnabled = true, allowsSimultaneousRecognitionDuringLift = false
    public init(delegate: any UIDragInteractionDelegate) { self.delegate = delegate; super.init() }
    private lazy var hold: DragHold = DragHold { [weak self] in self?.taken(at: $0) }
    public override func willMove(to v: UIView?) { super.willMove(to: v); view?.removeGestureRecognizer(hold) }
    public override func didMove(to v: UIView?) { super.didMove(to: v); v?.addGestureRecognizer(hold) }
    private func taken(at p: CGPoint) -> Dragging? {
        guard isEnabled, let view, let delegate else { return nil }
        let d = Dragging(from: view)
        d.items = delegate.dragInteraction(self, itemsForBeginning: d)
        guard let first = d.items.first else { return nil }
        let seen = delegate.dragInteraction(self, previewForLifting: first, session: d), shown = seen?.view ?? view
        if let p = seen?.parameters, p.visiblePath != nil || p.backgroundColor != nil || p.shadowPath != nil { unready("the parameters of a drag's preview") as Void }
        d.room = shown.convert(shown.bounds, to: nil)
        d.picture = { [weak shown] list, scale in shown?.layer.writeOwn(into: list, scale: scale) }
        d.tell = { [weak self] what in
            guard let self, let delegate = self.delegate else { return }
            switch what {
            case .begins: delegate.dragInteraction(self, sessionWillBegin: d)
            case .moved: delegate.dragInteraction(self, sessionDidMove: d)
            case .ends(let o): delegate.dragInteraction(self, session: d, willEndWith: o)
            case .ended(let o): delegate.dragInteraction(self, session: d, didEndWith: o)
            }
        }
        return d
    }
}

@MainActor @preconcurrency public protocol UIDropInteractionDelegate: NSObjectProtocol {
    func dropInteraction(_ i: UIDropInteraction, canHandle: any UIDropSession) -> Bool
    func dropInteraction(_ i: UIDropInteraction, sessionDidEnter: any UIDropSession)
    func dropInteraction(_ i: UIDropInteraction, sessionDidUpdate: any UIDropSession) -> UIDropProposal
    func dropInteraction(_ i: UIDropInteraction, sessionDidExit: any UIDropSession)
    func dropInteraction(_ i: UIDropInteraction, performDrop: any UIDropSession)
    func dropInteraction(_ i: UIDropInteraction, concludeDrop: any UIDropSession)
    func dropInteraction(_ i: UIDropInteraction, sessionDidEnd: any UIDropSession)
}
extension UIDropInteractionDelegate {
    public func dropInteraction(_ i: UIDropInteraction, canHandle: any UIDropSession) -> Bool { true }
    public func dropInteraction(_ i: UIDropInteraction, sessionDidEnter: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, sessionDidUpdate: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .cancel) }
    public func dropInteraction(_ i: UIDropInteraction, sessionDidExit: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, performDrop: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, concludeDrop: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, sessionDidEnd: any UIDropSession) {}
}
@MainActor @preconcurrency public final class UIDropInteraction: Interaction, DropPlace {
    public weak var delegate: (any UIDropInteractionDelegate)?
    public var allowsSimultaneousDropSessions = false
    public init(delegate: any UIDropInteractionDelegate) { self.delegate = delegate; super.init() }
    @_spi(Modules) public func takes(_ d: Dragging) -> Bool { delegate?.dropInteraction(self, canHandle: d) == true }
    @_spi(Modules) public func entered(_ d: Dragging) { delegate?.dropInteraction(self, sessionDidEnter: d) }
    @_spi(Modules) public func goes(_ d: Dragging) -> UIDropOperation { delegate?.dropInteraction(self, sessionDidUpdate: d).operation ?? .cancel }
    @_spi(Modules) public func left(_ d: Dragging) { delegate?.dropInteraction(self, sessionDidExit: d) }
    @_spi(Modules) public func gets(_ d: Dragging) { delegate?.dropInteraction(self, performDrop: d) }
    @_spi(Modules) public func concludes(_ d: Dragging) { delegate?.dropInteraction(self, concludeDrop: d) }
    @_spi(Modules) public func over(_ d: Dragging) { delegate?.dropInteraction(self, sessionDidEnd: d) }
}

// MARK: The way there

/// Where something may be let go.
@_spi(Modules) @MainActor public protocol DropPlace: AnyObject {
    /// Who it is, whichever object says so this time.
    var placeID: ObjectIdentifier { get }
    /// Whether it would have it. Asked once for each time that something is taken up.
    func takes(_ d: Dragging) -> Bool
    func entered(_ d: Dragging)
    func goes(_ d: Dragging) -> UIDropOperation
    func left(_ d: Dragging)
    func gets(_ d: Dragging)
    /// The picture has arrived.
    func concludes(_ d: Dragging)
    /// All that had it over them are told when it is over.
    func over(_ d: Dragging)
}
@_spi(Modules) extension DropPlace {
    public var placeID: ObjectIdentifier { ObjectIdentifier(self) }
    public func concludes(_ d: Dragging) {}
    public func over(_ d: Dragging) {}
}
/// A view with several, the innermost first.
@_spi(Modules) @MainActor public protocol DropPlaces { func dropPlaces(at p: CGPoint) -> [any DropPlace] }

/// The finger that takes something up. `take` says what there is at a point of the view, and is asked once the press has lasted.
@_spi(Modules) public final class DragHold: UILongPressGestureRecognizer, UIGestureRecognizerDelegate {
    private let take: (CGPoint) -> Dragging?
    private var drag: Dragging?
    public init(_ take: @escaping (CGPoint) -> Dragging?) { self.take = take; super.init(target: nil, action: nil); delegate = self; ear = { [weak self] in self?.goes() } }
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard Dragging.now == nil else { return false }
        drag = take(location(in: view))
        return drag != nil
    }
    private func goes() {
        let p = location(in: nil)
        switch state {
        case .began: drag?.lift(at: p)
        case .changed: drag?.go(to: p)
        case .ended: drag?.go(to: p); drag?.drop(); drag = nil
        default: drag?.cancel(); drag = nil
        }
    }
}

/// What is under way, from the press to where its picture comes to rest. It is the session that both ends are told of.
@_spi(Modules) public final class Dragging: NSObject, UIDragSession, UIDropSession {
    public private(set) static var now: Dragging?
    public enum Step { case begins, moved, ends(UIDropOperation), ended(UIDropOperation) }
    public var items: [UIDragItem] = [], localContext: Any?
    /// Where its picture is taken up, in the window, and what that is.
    public var room = CGRect.zero, picture: (DisplayList, CGFloat) -> Void = { _, _ in }, tell: (Step) -> Void = { _ in }
    private weak var from: UIView?, window: UIWindow?
    private var start = CGPoint.zero, at = CGPoint.zero, begun = false, done = false
    private var asked: [ObjectIdentifier: Bool] = [:], visited: [any DropPlace] = [], place: (any DropPlace)?
    private(set) var operation = UIDropOperation.cancel
    public init(from v: UIView) { (from, window) = (v, v.window); super.init() }

    public func lift(at p: CGPoint) { (Self.now, start, at) = (self, p, p) }
    /// How far the finger goes before anything is carried.
    private static let least: CGFloat = 10
    public func go(to p: CGPoint) {
        at = p
        if !begun { guard hypot(p.x - start.x, p.y - start.y) > Self.least else { return }; begun = true; tell(.begins) }
        tell(.moved)
        look()
    }
    /// The innermost that would have it, of those that are under the finger.
    private func look() {
        let next = places().first { one in
            if let known = asked[one.placeID] { return known }
            let yes = one.takes(self)
            asked[one.placeID] = yes
            return yes
        }
        if next?.placeID != place?.placeID {
            place?.left(self)
            place = next
            if let next { visited.append(next); next.entered(self) }
        }
        operation = place?.goes(self) ?? .cancel
    }
    private func places() -> [any DropPlace] {
        var all: [any DropPlace] = [], v = window?.hitTest(at, with: nil)
        while let one = v {
            if let many = one as? any DropPlaces { all += many.dropPlaces(at: one.convert(at, from: nil)) }
            all += one.interactions.compactMap { $0 as? UIDropInteraction }
            v = one.superview
        }
        return all
    }
    public func drop() {
        guard !done else { return }
        guard begun, let place, operation == .copy || operation == .move else { return cancel() }
        done = true
        tell(.ends(operation))
        place.gets(self)
        place.concludes(self)
        end()
    }
    public func cancel() {
        guard !done else { return }
        done = true
        place?.left(self)
        (place, operation) = (nil, .cancel)
        if begun { tell(.ends(.cancel)) }
        end()
    }
    private func end() {
        if begun { tell(.ended(operation)) }
        for one in visited { one.over(self) }
        visited = []
        if Self.now === self { Self.now = nil }
    }

    // MARK: What both ends ask

    public var allowsMoveOperation: Bool { true }
    public var isRestrictedToDraggingApplication: Bool { false }
    public var localDragSession: (any UIDragSession)? { self }
    public func location(in v: UIView) -> CGPoint { v.convert(at, from: nil) }
    public func hasItemsConforming(toTypeIdentifiers ids: [String]) -> Bool { items.contains { i in ids.contains { i.itemProvider.hasItemConformingToTypeIdentifier($0) } } }
    public func canLoadObjects<T>(ofClass: T.Type) -> Bool { items.contains { $0.itemProvider.canLoadObject(ofClass: T.self) } }
    @discardableResult public func loadObjects<T>(ofClass: T.Type, completion: @escaping ([T]) -> Void) -> Progress {
        let from = items.map(\.itemProvider).filter { $0.canLoadObject(ofClass: T.self) }
        // In their order, whichever is there first.
        final class Found: @unchecked Sendable { var all: [T?], left: Int, done: ([T]) -> Void = { _ in }; init(_ n: Int) { (all, left) = (Array(repeating: nil, count: n), n) } }
        let found = Found(from.count), whole = Progress(totalUnitCount: Int64(from.count))
        found.done = completion
        if from.isEmpty { completion([]) }
        for (i, one) in from.enumerated() {
            one.loadObject(ofClass: T.self) { o, _ in
                nonisolated(unsafe) let o = o
                DispatchQueue.main.async { found.all[i] = o; found.left -= 1; if found.left == 0 { found.done(found.all.compactMap { $0 }) } }
            }
        }
        return whole
    }
}

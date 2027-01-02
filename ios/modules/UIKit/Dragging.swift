import CoreGraphics
@_spi(Modules) import QuartzCore

// What a finger takes up by a long press, carries over other views, and lets go over one that will have it. One thing at a time: a
// view says what can be taken from it by a UIDragInteraction and what it takes by a UIDropInteraction, and SwiftUI's boxes say the same
// by `DropPlace`.

@_foreign public nonisolated enum UIDropOperation: UInt, Sendable { case cancel, forbidden, copy, move }
@MainActor @preconcurrency public final class UIDragItem: NSObject { public let itemProvider: NSItemProvider; public var localObject: Any?, previewProvider: (() -> UIDragPreview?)?; public init(itemProvider: NSItemProvider) { self.itemProvider = itemProvider }
    /// Another picture for one that is on its way to its place: here it is there before the app can say so.
    public func setNeedsDropPreviewUpdate() {}
}
@MainActor @preconcurrency public final class UIDragPreview: NSObject { public let view: UIView, parameters: UIDragPreviewParameters; public init(view: UIView, parameters: UIDragPreviewParameters) { (self.view, self.parameters) = (view, parameters) }; public convenience init(view: UIView) { self.init(view: view, parameters: UIDragPreviewParameters()) }
    /// A plate with a page's title and its address
    public convenience init(for url: URL, title: String? = nil) { self.init(view: UIDragPreview.plate(url, title)) }
    static func plate(_ url: URL, _ title: String?) -> UIView { unready("the picture of a link that is dragged") }
}
@MainActor @preconcurrency open class UIPreviewParameters: NSObject, NSCopying {
    open func copy(with zone: NSZone? = nil) -> Any { let p = type(of: self).init(); (p.visiblePath, p.backgroundColor, p.shadowPath) = (visiblePath, backgroundColor, shadowPath); return p }
    open var visiblePath: UIBezierPath?, backgroundColor: UIColor! = .systemBackground, shadowPath: UIBezierPath?
    public required override init() { super.init() }
    /// Around lines of words there is a little room.
    public init(textLineRects all: [NSValue]) { super.init(); let p = UIBezierPath(); for r in all { p.append(UIBezierPath(roundedRect: r.cgRectValue.insetBy(dx: -6, dy: -4), cornerRadius: 6)) }; visiblePath = p }
}
@MainActor @preconcurrency open class UIDragPreviewParameters: UIPreviewParameters {}
/// Where a picture goes to: a place in a view, and how it is turned or how large it is there.
@MainActor @preconcurrency open class UIPreviewTarget: NSObject {
    public let container: UIView, center: CGPoint, transform: CGAffineTransform
    public init(container: UIView, center: CGPoint, transform: CGAffineTransform) { (self.container, self.center, self.transform) = (container, center, transform) }
    public convenience init(container: UIView, center: CGPoint) { self.init(container: container, center: center, transform: .identity) }
}
@MainActor @preconcurrency open class UIDragPreviewTarget: UIPreviewTarget {}
@MainActor @preconcurrency open class UITargetedPreview: NSObject {
    public let view: UIView, parameters: UIPreviewParameters, target: UIPreviewTarget
    /// A view that is in a window is its own target.
    public init(view: UIView, parameters: UIPreviewParameters, target: UIPreviewTarget) { (self.view, self.parameters, self.target) = (view, parameters, target) }
    public convenience init(view: UIView, parameters: UIPreviewParameters) { self.init(view: view, parameters: parameters, target: UIPreviewTarget(container: view.superview ?? view, center: view.center)) }
    public convenience init(view: UIView) { self.init(view: view, parameters: UIPreviewParameters()) }
    /// What a view is lifted as where an app says nothing: as it is, without a ground.
    static func plain(_ v: UIView) -> UITargetedPreview { let p = UIPreviewParameters(); p.backgroundColor = .clear; return UITargetedPreview(view: v, parameters: p) }
    open var size: CGSize { parameters.visiblePath?.bounds.size ?? view.bounds.size }
    open func retargetedPreview(with t: UIPreviewTarget) -> Self {
        (self is UITargetedDragPreview ? UITargetedDragPreview(view: view, parameters: parameters, target: t) : UITargetedPreview(view: view, parameters: parameters, target: t)) as! Self
    }
}
@MainActor @preconcurrency open class UITargetedDragPreview: UITargetedPreview {
    public convenience init(for url: URL, title: String? = nil, target: UIDragPreviewTarget) { self.init(view: UIDragPreview.plate(url, title), parameters: UIDragPreviewParameters(), target: target) }
}
@_foreign public nonisolated enum UIDropSessionProgressIndicatorStyle: UInt, Sendable { case none, `default` }

@MainActor @preconcurrency public protocol UIDragDropSession: NSObjectProtocol {
    var items: [UIDragItem] { get }
    func location(in view: UIView) -> CGPoint
    var allowsMoveOperation: Bool { get }
    var isRestrictedToDraggingApplication: Bool { get }
    func hasItemsConforming(toTypeIdentifiers: [String]) -> Bool
    func canLoadObjects(ofClass: any NSItemProviderReading.Type) -> Bool
}
@MainActor @preconcurrency public protocol UIDragSession: UIDragDropSession { var localContext: Any? { get set } }
@MainActor @preconcurrency public protocol UIDropSession: UIDragDropSession, ProgressReporting {
    var localDragSession: (any UIDragSession)? { get }
    /// A window with a bar that fills, where what is dropped takes long to come. What one app gives itself is there at once.
    var progressIndicatorStyle: UIDropSessionProgressIndicatorStyle { get set }
    @discardableResult func loadObjects(ofClass: any NSItemProviderReading.Type, completion: @escaping ([any NSItemProviderReading]) -> Void) -> Progress
}
extension UIDragDropSession { public func canLoadObjects<T>(ofClass: T.Type) -> Bool where T: _ObjectiveCBridgeable, T._ObjectiveCType: NSItemProviderReading { canLoadObjects(ofClass: T._ObjectiveCType.self) } }
extension UIDropSession {
    @discardableResult public func loadObjects<T>(ofClass: T.Type, completion: @escaping ([T]) -> Void) -> Progress where T: _ObjectiveCBridgeable, T._ObjectiveCType: NSItemProviderReading {
        loadObjects(ofClass: T._ObjectiveCType.self) { completion($0.compactMap { ($0 as? T._ObjectiveCType).map { T._unconditionallyBridgeFromObjectiveC($0) } }) }
    }
}
@MainActor @preconcurrency public class UIDropProposal: NSObject { public let operation: UIDropOperation; public var isPrecise = false, prefersFullSizePreview = false; public init(operation: UIDropOperation) { self.operation = operation } }

@MainActor @preconcurrency public protocol UIDragInteractionDelegate: NSObjectProtocol {
    func dragInteraction(_ i: UIDragInteraction, itemsForBeginning: any UIDragSession) -> [UIDragItem]
    func dragInteraction(_ i: UIDragInteraction, previewForLifting: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview?
    func dragInteraction(_ i: UIDragInteraction, sessionWillBegin: any UIDragSession)
    func dragInteraction(_ i: UIDragInteraction, sessionDidMove: any UIDragSession)
    func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, willEndWith: UIDropOperation)
    func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, didEndWith: UIDropOperation)
    func dragInteraction(_ i: UIDragInteraction, willAnimateLiftWith: any UIDragAnimating, session: any UIDragSession)
    func dragInteraction(_ i: UIDragInteraction, sessionAllowsMoveOperation: any UIDragSession) -> Bool
    func dragInteraction(_ i: UIDragInteraction, sessionIsRestrictedToDraggingApplication: any UIDragSession) -> Bool
    func dragInteraction(_ i: UIDragInteraction, prefersFullSizePreviewsFor: any UIDragSession) -> Bool
    func dragInteraction(_ i: UIDragInteraction, sessionDidTransferItems: any UIDragSession)
    func dragInteraction(_ i: UIDragInteraction, previewForCancelling: UIDragItem, withDefault: UITargetedDragPreview) -> UITargetedDragPreview?
    func dragInteraction(_ i: UIDragInteraction, item: UIDragItem, willAnimateCancelWith: any UIDragAnimating)
    /// More items are added with another finger, and there is only one here.
    func dragInteraction(_ i: UIDragInteraction, itemsForAddingTo: any UIDragSession, withTouchAt: CGPoint) -> [UIDragItem]
    func dragInteraction(_ i: UIDragInteraction, sessionForAddingItems: [any UIDragSession], withTouchAt: CGPoint) -> (any UIDragSession)?
    func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, willAdd: [UIDragItem], for: UIDragInteraction)
}
extension UIDragInteractionDelegate {
    public func dragInteraction(_ i: UIDragInteraction, previewForLifting: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview? { nil }
    public func dragInteraction(_ i: UIDragInteraction, sessionWillBegin: any UIDragSession) {}
    public func dragInteraction(_ i: UIDragInteraction, sessionDidMove: any UIDragSession) {}
    public func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, willEndWith: UIDropOperation) {}
    public func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, didEndWith: UIDropOperation) {}
    public func dragInteraction(_ i: UIDragInteraction, willAnimateLiftWith: any UIDragAnimating, session: any UIDragSession) {}
    public func dragInteraction(_ i: UIDragInteraction, sessionAllowsMoveOperation: any UIDragSession) -> Bool { true }
    public func dragInteraction(_ i: UIDragInteraction, sessionIsRestrictedToDraggingApplication: any UIDragSession) -> Bool { false }
    public func dragInteraction(_ i: UIDragInteraction, prefersFullSizePreviewsFor: any UIDragSession) -> Bool { false }
    public func dragInteraction(_ i: UIDragInteraction, sessionDidTransferItems: any UIDragSession) {}
    public func dragInteraction(_ i: UIDragInteraction, previewForCancelling: UIDragItem, withDefault d: UITargetedDragPreview) -> UITargetedDragPreview? { d }
    public func dragInteraction(_ i: UIDragInteraction, item: UIDragItem, willAnimateCancelWith: any UIDragAnimating) {}
    public func dragInteraction(_ i: UIDragInteraction, itemsForAddingTo: any UIDragSession, withTouchAt: CGPoint) -> [UIDragItem] { [] }
    public func dragInteraction(_ i: UIDragInteraction, sessionForAddingItems: [any UIDragSession], withTouchAt: CGPoint) -> (any UIDragSession)? { nil }
    public func dragInteraction(_ i: UIDragInteraction, session: any UIDragSession, willAdd: [UIDragItem], for: UIDragInteraction) {}
}
@MainActor @preconcurrency public final class UIDragInteraction: Interaction {
    public weak var delegate: (any UIDragInteractionDelegate)?
    @_foreign("UIDragLiftBehavior") public nonisolated enum LiftBehavior: UInt, Sendable { case `default`, extended }
    /// Later than usual, for views that hear other long presses
    public var liftBehavior = LiftBehavior.default { didSet { if liftBehavior == .extended { unready("a drag that is lifted later than usual: LiftBehavior.extended") as Void } } }
    /// Of a pointer
    public var allowsPointerDragBeforeLiftDelay = true
    public class var isEnabledByDefault: Bool { true }
    public var isEnabled = true
    public var allowsSimultaneousRecognitionDuringLift = false { didSet { if allowsSimultaneousRecognitionDuringLift { unready("other gestures while a drag is lifted") as Void } } }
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
        let part = seen?.parameters.visiblePath?.bounds ?? shown.bounds
        if let t = seen?.target, shown.window == nil || t.container !== shown.superview || t.center != shown.center || !t.transform.isIdentity {
            // It is lifted from where the app says, and as it says, wherever the view itself may be.
            d.picture = DragPicture(shown, seen?.parameters, by: t.transform)
            let moved = part.offsetBy(dx: -shown.bounds.midX, dy: -shown.bounds.midY).applying(t.transform)
            d.room = CGRect(origin: t.container.convert(CGPoint(x: t.center.x + moved.minX, y: t.center.y + moved.minY), to: nil), size: d.picture.size)
        } else {
            d.picture = DragPicture(shown, seen?.parameters)
            d.room = CGRect(origin: shown.convert(part.origin, to: nil), size: d.picture.size)
        }
        if let own = first.previewProvider { d.preview = { own().map { DragPicture($0.view, $0.parameters) } } }
        d.lifts = { [weak self] in if let self { delegate.dragInteraction(self, willAnimateLiftWith: $0, session: d) } }
        d.tell = { [weak self] what in
            guard let self, let delegate = self.delegate else { return }
            switch what {
            case .begins:
                d.isRestrictedToDraggingApplication = delegate.dragInteraction(self, sessionIsRestrictedToDraggingApplication: d)
                d.allowsMoveOperation = delegate.dragInteraction(self, sessionAllowsMoveOperation: d)
                // A picture is as large on its way as where it was, whatever is said.
                _ = delegate.dragInteraction(self, prefersFullSizePreviewsFor: d)
                delegate.dragInteraction(self, sessionWillBegin: d)
            case .moved: delegate.dragInteraction(self, sessionDidMove: d)
            case .ends(let o):
                delegate.dragInteraction(self, session: d, willEndWith: o)
                guard o == .cancel || o == .forbidden else { break }
                for (i, one) in d.items.enumerated() {
                    let back = delegate.dragInteraction(self, previewForCancelling: one, withDefault: seen ?? UITargetedDragPreview(view: shown))
                    if i == 0 { d.returns = back.flatMap { $0 === seen || $0.view === shown && $0.target.center == shown.center ? nil : $0.place } }
                    delegate.dragInteraction(self, item: one, willAnimateCancelWith: DropMoves())
                }
            case .given: break
            case .ended(let o):
                delegate.dragInteraction(self, session: d, didEndWith: o)
                if o == .copy || o == .move { delegate.dragInteraction(self, sessionDidTransferItems: d) }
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
    func dropInteraction(_ i: UIDropInteraction, previewForDropping: UIDragItem, withDefault: UITargetedDragPreview) -> UITargetedDragPreview?
    func dropInteraction(_ i: UIDropInteraction, item: UIDragItem, willAnimateDropWith: any UIDragAnimating)
}
extension UIDropInteractionDelegate {
    public func dropInteraction(_ i: UIDropInteraction, canHandle: any UIDropSession) -> Bool { true }
    public func dropInteraction(_ i: UIDropInteraction, sessionDidEnter: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, sessionDidUpdate: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .cancel) }
    public func dropInteraction(_ i: UIDropInteraction, sessionDidExit: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, performDrop: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, concludeDrop: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, sessionDidEnd: any UIDropSession) {}
    public func dropInteraction(_ i: UIDropInteraction, previewForDropping: UIDragItem, withDefault d: UITargetedDragPreview) -> UITargetedDragPreview? { d }
    public func dropInteraction(_ i: UIDropInteraction, item: UIDragItem, willAnimateDropWith: any UIDragAnimating) {}
}
@MainActor @preconcurrency public final class UIDropInteraction: Interaction, DropPlace {
    public weak var delegate: (any UIDropInteractionDelegate)?
    public var allowsSimultaneousDropSessions = false
    public init(delegate: any UIDropInteractionDelegate) { self.delegate = delegate; super.init() }
    @_spi(Modules) public func takes(_ d: Dragging) -> Bool { delegate?.dropInteraction(self, canHandle: d) == true }
    @_spi(Modules) public func entered(_ d: Dragging) { delegate?.dropInteraction(self, sessionDidEnter: d) }
    @_spi(Modules) public func goes(_ d: Dragging) -> UIDropOperation { delegate?.dropInteraction(self, sessionDidUpdate: d).operation ?? .cancel }
    @_spi(Modules) public func left(_ d: Dragging) { delegate?.dropInteraction(self, sessionDidExit: d) }
    @_spi(Modules) public func gets(_ d: Dragging) {
        delegate?.dropInteraction(self, performDrop: d)
        guard let delegate, let view else { return }
        for (i, one) in d.items.enumerated() {
            // Where it would come to rest by itself: where it was let go.
            let it = d.shownView ?? view, usual = UITargetedDragPreview(view: it, parameters: UIPreviewParameters(), target: { let over = view.superview ?? view; return UIDragPreviewTarget(container: over, center: d.location(in: over)) }()), to = delegate.dropInteraction(self, previewForDropping: one, withDefault: usual)
            if i == 0, let to, to !== usual { d.figure?.rests(on: to.place) }
            delegate.dropInteraction(self, item: one, willAnimateDropWith: DropMoves())
        }
    }
    @_spi(Modules) public func concludes(_ d: Dragging) { delegate?.dropInteraction(self, concludeDrop: d) }
    @_spi(Modules) public func over(_ d: Dragging) { delegate?.dropInteraction(self, sessionDidEnd: d) }
}

extension UITargetedPreview {
    /// Where it is, in the window
    var place: CGRect { let s = size, k = target.transform, at = target.container.convert(target.center, to: nil), w = s.width * hypot(k.a, k.b), h = s.height * hypot(k.c, k.d); return CGRect(x: at.x - w / 2, y: at.y - h / 2, width: w, height: h) }
}
extension DragPicture {
    /// A view, or what its parameters leave of it, turned or scaled by `by`.
    @MainActor init(_ v: UIView, _ how: UIPreviewParameters?, by: CGAffineTransform = .identity) {
        v.layoutIfNeeded()
        let path = how?.visiblePath?.cgPath, r = path?.boundingBoxOfPath ?? v.bounds, all = r.applying(by), ground = how?.backgroundColor.map { Looks.ink($0, v.traitCollection) }
        let here = [by.concatenating(CGAffineTransform(translationX: -all.minX, y: -all.minY))]
        self.init(size: all.size, shape: (how?.shadowPath?.cgPath ?? path)?.copy(using: here)) { list, scale, _ in
            list.save()
            list.transform(here[0])
            if let path { list.clip(.path(path)) }
            if let ground { list.fill(.rect(r), .color(ground)) }
            v.layer.writeOwn(into: list, scale: scale)
            list.restore()
        }
    }
}

// MARK: The way there

/// Where something may be let go.
@_spi(Modules) @MainActor public protocol DropPlace: AnyObject {
    /// Who it is, whichever object says so this time.
    var placeID: ObjectIdentifier { get }
    /// Whether it would have it. Who says yes isn't asked again until something else is taken up.
    func takes(_ d: Dragging) -> Bool
    /// Whether who said no is asked again, with every picture, and has a sign for it there.
    var asksAgain: Bool { get }
    func entered(_ d: Dragging)
    func goes(_ d: Dragging) -> UIDropOperation
    func left(_ d: Dragging)
    func gets(_ d: Dragging)
    /// It was let go here, and isn't taken.
    func refuses(_ d: Dragging)
    /// The picture has arrived.
    func concludes(_ d: Dragging)
    /// All that had it over them are told when it is over.
    func over(_ d: Dragging)
}
@_spi(Modules) extension DropPlace {
    public var placeID: ObjectIdentifier { ObjectIdentifier(self) }
    public var asksAgain: Bool { false }
    public func refuses(_ d: Dragging) {}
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
    public var progressIndicatorStyle = UIDropSessionProgressIndicatorStyle.default
    /// That of all that was asked for of what it brings
    public let progress = Progress()
    public private(set) static var now: Dragging?
    /// `given` once somebody has taken it, `ended` when its picture is at rest.
    public enum Step { case begins, moved, ends(UIDropOperation), given(UIDropOperation), ended(UIDropOperation) }
    public var items: [UIDragItem] = [], localContext: Any?
    /// Where its picture is taken up, in the window, what that is, and what becomes of it once it is carried.
    public var room = CGRect.zero, picture = DragPicture(size: .zero) { _, _, _ in }, preview: (() -> DragPicture?)?, tell: (Step) -> Void = { _ in }
    /// What opens instead if the finger stays where it is.
    public var menu: (() -> Void)?
    /// It was let go before it went anywhere.
    var undone: (() -> Void)?
    /// It is taken up. Where it goes back to if nobody has it and the app says so, in the window; the view that it is a picture of.
    var lifts: ((DropMoves) -> Void)?, returns: CGRect?
    /// Which is over when it is carried, or let go again.
    private let lifting = DropMoves(nil)
    var shownView: UIView? { from }
    public internal(set) var allowsMoveOperation = true, isRestrictedToDraggingApplication = false
    func at(_ p: CGPoint) { at = p }
    /// The text whose words they are, and which of them; not any more once they are at another place of it.
    var words: (own: any Choosable, range: NSRange)?
    private weak var from: UIView?, window: UIWindow?
    private var start = CGPoint.zero, at = CGPoint.zero, begun = false, done = false
    private(set) var figure: DragFigure?
    /// What is under the finger is asked with every picture, also while the finger rests.
    private var beats: Timer?, looked = 0.0
    private var asked: [ObjectIdentifier: Bool] = [:], visited: [any DropPlace] = [], place: (any DropPlace)?
    public private(set) var operation = UIDropOperation.cancel
    /// Where the finger is in the window, and where the picture comes to rest, if who got it says so
    public var finger: CGPoint { at }
    public var seat: CGRect?
    public init(from v: UIView) { (from, window) = (v, v.window); super.init() }

    public func lift(at p: CGPoint) {
        (Self.now, start, at) = (self, p, p)
        figure = DragFigure(picture, room, p, (window ?? from)?.traitCollection ?? .current)
        lifts?(lifting)
        guard menu != nil else { return }
        Frame.after(0.57) { [weak self] in
            guard let self, !self.begun, !self.done else { return }
            self.done = true
            self.figure?.ends()
            self.end()
            self.undone?()
            self.menu?()
        }
    }
    /// How long it has been on its way
    private var since = 0.0
    public var lasts: Double { begun ? Frame.time - since : 0 }
    /// From when it is let go until it is over for both ends
    var whole = 0.5
    /// How far the finger goes before anything is carried.
    private static let least: CGFloat = 10
    public func go(to p: CGPoint) {
        guard !done else { return }
        let moves = p != at
        at = p
        if !begun {
            guard hypot(p.x - start.x, p.y - start.y) > Self.least else { return }
            (begun, since) = (true, Frame.time)
            tell(.begins)
            lifting.ends()
            figure?.begins(preview?())
            let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in MainActor.assumeIsolated { if let self, CACurrentMediaTime() - self.looked > 1 / 90 { self.look() } } }
            RunLoop.main.add(t, forMode: .common)
            beats = t
        }
        figure?.goes(CGPoint(x: p.x - start.x, y: p.y - start.y))
        if moves { tell(.moved) }
        look()
    }
    /// The innermost that would have it, of those that are under the finger.
    private func look() {
        looked = CACurrentMediaTime()
        var refused = false
        let next = places().first { one in
            let yes = asked[one.placeID].flatMap { $0 || !one.asksAgain ? $0 : nil } ?? one.takes(self)
            asked[one.placeID] = yes
            if !yes, one.asksAgain { refused = true }
            return yes
        }
        if next?.placeID != place?.placeID {
            place?.left(self)
            place = next
            if let next { if !visited.contains(where: { $0.placeID == next.placeID }) { visited.append(next) }; next.entered(self) }
        }
        operation = place?.goes(self) ?? .cancel
        figure?.says(next == nil && refused ? .forbidden : operation)
        springs.goes(at, in: window)
    }
    private let springs = SpringFinger()
    private func places() -> [any DropPlace] {
        var all: [any DropPlace] = [], v = window?.hitTest(at, with: nil)
        while let one = v {
            if let many = one as? any DropPlaces { all += many.dropPlaces(at: one.convert(at, from: nil)) }
            all += one.interactions.compactMap { $0 as? UIDropInteraction }
            if let words = one as? any Choosable, let place = TextDrop(words, self) { all.append(place) }
            v = one.superview
        }
        return all
    }
    public func drop() {
        guard !done else { return }
        guard begun, let place, operation == .copy || operation == .move else { return stop(told: false) }
        done = true
        tell(.ends(operation))
        figure?.sinks()
        place.gets(self)
        if let seat { figure?.rests(on: seat) }
        tell(.given(operation))
        lands { place.concludes(self) }
        end()
    }
    public func cancel() { stop(told: true) }
    /// Who it was let go over and wouldn't have it isn't told that it left.
    private func stop(told: Bool) {
        guard !done else { return }
        done = true
        if told { place?.left(self) } else { place?.refuses(self) }
        (place, operation) = (nil, .cancel)
        if begun { tell(.ends(.cancel)) } else { lifting.ends() }
        // A text and a list have done with what they don't get before the picture is back.
        for one in visited where one is TextDrop || one is Dock { one.over(self) }
        visited.removeAll { $0 is TextDrop || $0 is Dock }
        if let returns { figure?.sinks(); figure?.rests(on: returns) } else { figure?.returns() }
        lands {}
        end()
    }
    /// It is over for both ends when the picture has come to rest.
    private func lands(_ then: @escaping () -> Void) {
        let (begun, all) = (begun, visited)
        Frame.after(whole) {
            then()
            if begun { self.tell(.ended(self.operation)) } else { self.undone?() }
            for one in all { one.over(self) }
        }
    }
    private func end() {
        beats?.invalidate()
        springs.ends()
        (beats, visited) = (nil, [])
        if Self.now === self { Self.now = nil }
    }

    // MARK: What both ends ask

    public var localDragSession: (any UIDragSession)? { self }
    public func location(in v: UIView) -> CGPoint { v.convert(at, from: nil) }
    public func hasItemsConforming(toTypeIdentifiers ids: [String]) -> Bool { items.contains { i in ids.contains { i.itemProvider.hasItemConformingToTypeIdentifier($0) } } }
    public func canLoadObjects(ofClass c: any NSItemProviderReading.Type) -> Bool { items.contains { $0.itemProvider.canLoadObject(ofClass: c) } }
    @discardableResult public func loadObjects(ofClass c: any NSItemProviderReading.Type, completion: @escaping ([any NSItemProviderReading]) -> Void) -> Progress {
        let from = items.map(\.itemProvider).filter { $0.canLoadObject(ofClass: c) }
        // In their order, whichever is there first.
        final class Found: @unchecked Sendable { var all: [(any NSItemProviderReading)?], left: Int; let done: ([any NSItemProviderReading]) -> Void; init(_ n: Int, _ f: @escaping ([any NSItemProviderReading]) -> Void) { (all, left, done) = (Array(repeating: nil, count: n), n, f) } }
        let found = Found(from.count, completion), whole = Progress(totalUnitCount: Int64(from.count))
        if from.isEmpty { completion([]) }
        for (i, one) in from.enumerated() {
            one.loadObject(ofClass: c) { o, _ in
                nonisolated(unsafe) let o = o
                DispatchQueue.main.async { found.all[i] = o; found.left -= 1; whole.completedUnitCount += 1; if found.left == 0 { found.done(found.all.compactMap { $0 }) } }
            }
        }
        return whole
    }
}

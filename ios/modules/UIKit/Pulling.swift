import CoreGraphics
@_spi(Modules) import QuartzCore

// A screen that a finger draws away to the side, for the one that it lies over: for the stacks of UIKit and of SwiftUI.

/// How far the upper screen is, by the finger, and from where that lets it go by a spring.
@_spi(Modules) @MainActor public final class PagePull {
    /// 0: it covers the other; 1: it is away.
    public private(set) var share: CGFloat = 0
    /// Whether it goes away, once that is settled.
    public private(set) var goes: Bool?
    private var swing: Swing?
    private let over: (Bool) -> Void, moves: () -> Void
    public private(set) var isOver = false
    /// Hears that the finger has let go, and how fast.
    var hears: ((CGFloat) -> Void)?
    /// `moves`: it is somewhere else, and has to be drawn again. `over`: it is away, or back.
    public init(moves: @escaping () -> Void, over: @escaping (_ away: Bool) -> Void) { (self.moves, self.over) = (moves, over) }
    public var part: CGFloat { guard let swing, let goes else { return share }; return share + ((goes ? 1 : 0) - share) * swing.part }
    /// The spring by which buttons come and go
    static let buttons = 25.0
    func part(after d: Double) -> CGFloat { goes == true ? swing?.part(after: d, Self.buttons) ?? 1 : 0 }
    public var isMoving: Bool { !isOver && swing?.isMoving != false }
    public func follows(_ s: CGFloat) { guard goes == nil, !isOver else { return }; share = max(0, min(1, s)); moves() }
    /// `speed`: how many times the width of the screen the finger goes to the side in a second.
    public func lets(_ away: Bool, speed: CGFloat) {
        guard goes == nil, !isOver else { return }
        let way = (away ? 1 : 0) - share
        (goes, swing) = (away, abs(way) < 0.001 ? nil : .page(push: speed / way))
        moves()
        hears?(speed)
        if let swing { swing.after { [weak self] in self?.ends() } } else { ends() }
    }
    /// The phone is turned with the finger on it: the screen is where it was at once.
    func comesBack() {
        guard goes == nil, !isOver else { return }
        goes = false
        hears?(0)
        ends()
    }
    /// The app goes somewhere else, and nobody has to hear of this one any more.
    public func stops() { isOver = true }
    private func ends() { guard !isOver, let goes else { return }; isOver = true; over(goes) }
}

/// The fingers that draw it: from the edge, where nothing else gets them, or from anywhere if nothing under them wants them.
@_spi(Modules) @MainActor public final class PageFinger: NSObject, UIGestureRecognizerDelegate {
    private let may: (CGPoint) -> Bool, begins: () -> PagePull?
    private var pull: PagePull?
    public let edge = UIScreenEdgePanGestureRecognizer(), inside = PagePan()
    public init(on v: UIView, may: @escaping (CGPoint) -> Bool, begins: @escaping () -> PagePull?) {
        (self.may, self.begins) = (may, begins)
        super.init()
        edge.edges = v.toPagesBefore < 0 ? .right : .left
        for g in [edge, inside] {
            g.maximumNumberOfTouches = 1
            g.delegate = self
            g.ear = { [weak self, weak g] in if let g { self?.goes(g) } }
            v.addGestureRecognizer(g)
        }
        inside.require(toFail: edge)
    }
    public func leaves() { for g in [edge, inside] { g.view?.removeGestureRecognizer(g) } }
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let g = g as? UIPanGestureRecognizer else { return false }
        let d = g.whole, at = g.location(in: g.view)
        return may(CGPoint(x: at.x - d.x, y: at.y - d.y))
    }
    /// For so long it would go on as fast as it is: where it would be then says what becomes of it.
    private static let ahead: CGFloat = 0.25
    private static weak var now: PagePull?
    static func stop() { now?.comesBack() }
    private func goes(_ g: UIPanGestureRecognizer) {
        guard let v = g.view else { return }
        let way = v.toPagesBefore / max(1, v.bounds.width)
        if g.state == .began { pull = begins(); Self.now = pull }
        pull?.follows(g.translation(in: v).x * way)
        guard g.state == .ended || g.state == .cancelled, let pull else { return }
        self.pull = nil
        let speed = g.velocity(in: v).x * way
        pull.lets(g.state == .ended && pull.share + speed * Self.ahead > 0.5, speed: speed)
    }
}
/// One that goes to the side of where the pages before lie.
@_spi(Modules) public final class PagePan: UIPanGestureRecognizer {
    override public var holdsBack: Bool { false }
    /// What scrolls to the side under the finger has it, though it says so a picture later.
    override func fits(_ d: CGPoint) -> Bool { d.x * (view?.toPagesBefore ?? 1) > abs(d.y) && fingers.first?.hears.prefix { $0 !== self }.contains { ($0 as? UIPanGestureRecognizer)?.isHeld == true } != true }
}
extension UIView {
    /// The side that the screens before lie on
    fileprivate var toPagesBefore: CGFloat { effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1 }
}

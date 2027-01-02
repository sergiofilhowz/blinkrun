import CoreGraphics
@_spi(Modules) import QuartzCore

// A screen that a finger draws away to the side, for the one that it lies over: for the stacks of UIKit and of SwiftUI.

/// How far the upper screen is, by the finger, and from where that lets it go by a spring.
@_spi(Modules) @MainActor public final class PagePull {
    /// Where the finger has it. 0: it covers the other; 1: it is away.
    public private(set) var share: CGFloat = 0
    /// The screen is a little behind the finger: each step of that begins a picture later, and takes two and a half.
    private var steps: [(time: Double, share: CGFloat)] = []
    private static let late = 0.021, takes = 0.042
    private var shown: CGFloat {
        let t = Frame.time - Self.late
        if let last = steps.last, t - last.time < Self.takes { Frame.moves = true }
        var (at, was) = (0.0, 0.0)
        for s in steps { at += Double(s.share - was) * max(0, min(1, (t - s.time) / Self.takes)); was = s.share }
        return at
    }
    private let width: CGFloat
    /// Whether it goes away, once that is settled.
    public private(set) var goes: Bool?
    private var swing: Swing?
    private let over: (Bool) -> Void, moves: () -> Void
    public private(set) var isOver = false
    /// Hears that the finger has let go, and how fast; at once if it has already.
    var hears: ((CGFloat) -> Void)? { didSet { if let speed { hears?(speed) } } }
    private var speed: CGFloat? { didSet { if let speed { hears?(speed) } } }
    /// `moves`: it is somewhere else, and has to be drawn again. `over`: it is away, or back.
    public init(width: CGFloat, moves: @escaping () -> Void, over: @escaping (_ away: Bool) -> Void) { (self.width, self.moves, self.over) = (max(1, width), moves, over) }
    public var part: CGFloat { guard let swing, let goes else { return shown }; return shown + ((goes ? 1 : 0) - share) * swing.part }
    /// The spring by which buttons come and go
    static let buttons = 25.0
    func part(after d: Double) -> CGFloat { goes == true ? swing?.part(after: d, Self.buttons) ?? 1 : 0 }
    public var isMoving: Bool { !isOver && swing?.isMoving != false }
    public func follows(_ s: CGFloat) {
        guard goes == nil, !isOver else { return }
        let t = Frame.time
        share = max(0, min(1, s))
        while steps.count > 1, steps[1].time < t - 0.1 { steps.removeFirst() }
        steps.append((t, share))
        moves()
    }
    /// `speed`: how many times the width of the screen the finger goes to the side in a second.
    public func lets(_ away: Bool, speed: CGFloat) {
        guard goes == nil, !isOver else { return }
        // It begins at rest, but for a finger that was gone before much had moved: that gives it a push.
        let way = (away ? 1 : 0) - share, t = Frame.time, quick: CGFloat = (steps.last { $0.time < t - 0.017 }?.share ?? 0) < 0.05 ? 4.25 : 1
        (goes, swing) = (away, abs(way) < 0.001 ? nil : .page(way: Double(way * width), push: away && quick > 1 ? Double(quick * speed / way) : 0))
        moves()
        self.speed = (away ? 1 : -1) * max(abs(way), quick * speed * 0.35)
        if let swing { swing.after { [weak self] in self?.ends() } } else { ends() }
    }
    /// The phone is turned with the finger on it: the screen is where it was at once.
    func comesBack() {
        guard goes == nil, !isOver else { return }
        goes = false
        speed = 0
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
    public let edge = PageEdge(), inside = PagePan()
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
    /// What is further than that goes away, and what goes as fast as that. (A finger that lifts within a millisecond of its last step counts as slower at Apple's, up to 700.)
    private static let far: CGFloat = 0.455, fast: CGFloat = 465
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
        pull.lets(g.state == .ended && (pull.share > Self.far || pull.share > 0 && speed * v.bounds.width > Self.fast), speed: speed)
    }
}
/// One from the very edge of the screen.
@_spi(Modules) public final class PageEdge: UIScreenEdgePanGestureRecognizer {
    override var near: CGFloat { 5 }
    override var least: CGFloat { 15 }
    override var countsFromStep: Bool { true }
}
/// One that goes to the side of where the pages before lie, and further than any other before it begins: that one comes first.
@_spi(Modules) public final class PagePan: UIPanGestureRecognizer {
    override public var holdsBack: Bool { false }
    override var least: CGFloat { 30 }
    override var countsFromStep: Bool { true }
    /// What scrolls to the side under the finger has it, though it says so a picture later. One that goes 30 degrees askew is taken, and one at 40 isn't.
    override func fits(_ d: CGPoint) -> Bool { d.x * 0.7 * (view?.toPagesBefore ?? 1) > abs(d.y) && fingers.first?.hears.prefix { $0 !== self }.contains { ($0 as? UIPanGestureRecognizer)?.isHeld == true } != true }
}
extension UIView {
    /// The side that the screens before lie on
    fileprivate var toPagesBefore: CGFloat { effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1 }
}

import CoreGraphics
@_spi(Modules) import QuartzCore

// A screen that a finger draws away to the side, for the one that it lies over: for the stacks of UIKit and of SwiftUI.

/// How far the upper screen is, by the finger, and from where that lets it go by a spring.
@_spi(Modules) @MainActor public final class PagePull {
    /// Where the finger has it. 0: it covers the other; 1: it is away.
    public private(set) var share: CGFloat = 0
    /// One that goes back into what it grew out of goes with the finger wherever that goes: by where it has it, how far by now, and when it was let go.
    public struct Grip { let at: CGPoint, side: CGPoint }
    let grip: Grip?
    var way: CGPoint { shown }
    private(set) var left: Double?
    /// The screen is a little behind the finger: each step of that begins a picture later, and takes two and a half.
    private var steps: [(time: Double, at: CGPoint)] = []
    private static let late = 0.021, takes = 0.042
    private var shown: CGPoint {
        let t = Frame.time - Self.late
        if let last = steps.last, t - last.time < Self.takes { Frame.moves = true }
        var at = CGPoint.zero, was = CGPoint.zero
        for s in steps { let k = CGFloat(max(0, min(1, (t - s.time) / Self.takes))); at.x += (s.at.x - was.x) * k; at.y += (s.at.y - was.y) * k; was = s.at }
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
    public init(width: CGFloat, grip: Grip? = nil, moves: @escaping () -> Void, over: @escaping (_ away: Bool) -> Void) { (self.width, self.grip, self.moves, self.over) = (max(1, width), grip, moves, over) }
    public var part: CGFloat { guard let swing, let goes else { return shown.x }; return shown.x + ((goes ? 1 : 0) - share) * swing.part }
    /// The spring by which buttons come and go
    static let buttons = 25.0
    func part(after d: Double) -> CGFloat { goes == true ? swing?.part(after: d, Self.buttons) ?? 1 : 0 }
    public var isMoving: Bool { !isOver && swing?.isMoving != false }
    public func follows(_ s: CGFloat) { let s = max(0, min(1, s)); follows(CGPoint(x: s, y: 0), share: s) }
    /// The same for one that goes with the finger: `share` is how much smaller it is by that.
    func follows(_ p: CGPoint, share s: CGFloat) {
        guard goes == nil, !isOver else { return }
        let t = Frame.time
        share = s
        while steps.count > 1, steps[1].time < t - 0.1 { steps.removeFirst() }
        steps.append((t, p))
        moves()
    }
    /// `speed`: how many times the width of the screen the finger goes to the side in a second.
    public func lets(_ away: Bool, speed: CGFloat) {
        guard goes == nil, !isOver else { return }
        if grip != nil {
            (goes, left, swing) = (away, Frame.time, away ? .falls : .returns)
            moves()
            self.speed = away ? max(0, speed) : -max(0, -speed)
            return swing!.after { [weak self] in self?.ends() }
        }
        // It begins at rest, but for a finger that was gone before much had moved: that gives it a push.
        let way = (away ? 1 : 0) - share, t = Frame.time, quick: CGFloat = (steps.last { $0.time < t - 0.017 }?.at.x ?? 0) < 0.05 ? 4.25 : 1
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

/// The fingers that draw it: from the edge, where nothing else gets them, or from anywhere if nothing under them wants them. One that grew out of something goes with the third, and the other two rest.
@_spi(Modules) @MainActor public final class PageFinger: NSObject, UIGestureRecognizerDelegate {
    private let may: (CGPoint) -> Bool, zooms: () -> Bool, begins: (PagePull.Grip?) -> PagePull?
    private var pull: PagePull?
    public let edge = PageEdge(), inside = PagePan(), whole = ZoomPan()
    /// What an app says to one that is about to begin: where it is, how fast, and whether it would.
    var asks: ((CGPoint, CGPoint, Bool) -> Bool)?
    private var all: [UIPanGestureRecognizer] { [edge, inside, whole] }
    /// `zooms`: whether the upper screen grew out of something. `begins`: gives what follows the finger.
    public init(on v: UIView, may: @escaping (CGPoint) -> Bool, zooms: @escaping () -> Bool = { false }, begins: @escaping (PagePull.Grip?) -> PagePull?) {
        (self.may, self.zooms, self.begins) = (may, zooms, begins)
        super.init()
        edge.edges = v.toPagesBefore < 0 ? .right : .left
        for g in all {
            g.maximumNumberOfTouches = 1
            g.delegate = self
            g.ear = { [weak self, weak g] in if let g { self?.goes(g) } }
            v.addGestureRecognizer(g)
        }
        inside.require(toFail: edge)
        whole.zooms = { [weak self] in self?.zooms() == true }
    }
    public func leaves() { for g in all { g.view?.removeGestureRecognizer(g) } }
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let g = g as? UIPanGestureRecognizer, zooms() == (g === whole) else { return false }
        let d = g.whole, at = g.location(in: g.view), yes = may(CGPoint(x: at.x - d.x, y: at.y - d.y))
        return g === whole ? asks?(at, g.velocity(in: g.view), yes) ?? yes : yes
    }
    /// What is further than that goes away, and what goes as fast as that. (A finger that lifts within a millisecond of its last step counts as slower at Apple's, up to 700.)
    private static let far: CGFloat = 0.455, fast: CGFloat = 465
    /// How many points one has to go that goes back into what it grew out of: 140 are too few, and 160 enough, and ten of them don't count; for a quick one down 120 are, and 110 to the side aren't.
    private static let back: CGFloat = 140
    private static weak var now: PagePull?
    static func stop() { now?.comesBack() }
    private func goes(_ g: UIPanGestureRecognizer) {
        guard let v = g.view else { return }
        if g.state == .began {
            // What the finger was on is no longer pressed in the picture that is taken of the screen.
            v.window?.takes(g)
            pull = begins(g === whole ? PagePull.Grip(at: g.location(in: v), side: whole.side) : nil)
            Self.now = pull
        }
        let d = g.translation(in: v), speed = g.velocity(in: v), ends = g.state == .ended || g.state == .cancelled
        guard let pull else { return }
        if ends { self.pull = nil }
        if let grip = pull.grip {
            let far = grip.along(d)
            pull.follows(d, share: Flight.share(far, grip, v.bounds.size))
            if ends { pull.lets(g.state == .ended && (far > Self.back || grip.side.y != 0 && far > 90 && speed.y > Self.fast), speed: grip.along(speed) / max(1, grip.side.y == 0 ? v.bounds.width : v.bounds.height)) }
            return
        }
        let way = v.toPagesBefore / max(1, v.bounds.width)
        pull.follows(d.x * way)
        if ends { pull.lets(g.state == .ended && (pull.share > Self.far || pull.share > 0 && speed.x * way * v.bounds.width > Self.fast), speed: speed.x * way) }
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
/// One that takes a screen back into what it grew out of: down, or to where the pages before lie, from anywhere, but not askew between the two. What scrolls that way has it first, unless it is at its start.
@_spi(Modules) public final class ZoomPan: UIPanGestureRecognizer {
    override public var holdsBack: Bool { false }
    override var least: CGFloat { 13 }
    /// The way that it goes
    private(set) var side = CGPoint(x: 0, y: 1)
    private func way(_ d: CGPoint) -> CGPoint? {
        let before = view?.toPagesBefore ?? 1
        // 20 degrees askew is taken, and 32 isn't; nor is one that goes up as well.
        return d.y * 0.5 > abs(d.x) ? CGPoint(x: 0, y: 1) : d.x * before * 0.5 > abs(d.y) && d.y > -d.x * before * 0.2 ? CGPoint(x: before, y: 0) : nil
    }
    override func fits(_ d: CGPoint) -> Bool {
        guard let to = way(d), fingers.first?.hears.prefix(while: { $0 !== self }).contains(where: { ($0 as? UIPanGestureRecognizer)?.isHeld == true }) != true else { return false }
        side = to
        return true
    }
    fileprivate var zooms: () -> Bool = { false }
    /// What scrolls up and down is asked first, and leaves it to this one where it could only go past its start.
    func wants(_ d: CGPoint, from s: UIScrollView) -> Bool { isEnabled && state == .possible && d.y > abs(d.x) && s.contentOffset.y <= s.ends.y.lowerBound + 0.5 && zooms() }
}
extension PagePull.Grip { func along(_ d: CGPoint) -> CGFloat { d.x * side.x + d.y * side.y } }
extension UIView {
    /// The side that the screens before lie on
    fileprivate var toPagesBefore: CGFloat { effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1 }
}

import CoreGraphics
@_spi(Modules) import QuartzCore

// The phone is turned: how somebody holds it, how the app then stands on the screen, and what its controllers hear of it.

extension UIInterfaceOrientation {
    /// The way of a phone that is held so. What the phone calls left the screen calls right, and both have the same number.
    init?(held o: UIDeviceOrientation) { guard (1...4).contains(o.rawValue) else { return nil }; self.init(rawValue: o.rawValue) }
    var mask: UIInterfaceOrientationMask { UIInterfaceOrientationMask(rawValue: 1 << UInt(rawValue)) }
}
extension UIInterfaceOrientationMask {
    fileprivate static let named: [(Self, String)] = [(.portrait, "portrait"), (.portraitUpsideDown, "portraitUpsideDown"), (.landscapeLeft, "landscapeLeft"), (.landscapeRight, "landscapeRight")]
    var names: String { Self.named.filter { contains($0.0) }.map(\.1).joined(separator: ", ") }
}
extension Phone {
    /// How the app stands on the screen.
    nonisolated(unsafe) static var way = MainActor.assumeIsolated { Turning.first }
    var isLying: Bool { Self.way.isLandscape }
    /// The screen as the app has it.
    var screen: CGSize { isLying ? CGSize(width: size.height, height: size.width) : size }
}

@MainActor enum Turning {
    /// How the phone is held.
    private(set) static var held = ProcessInfo.processInfo.environment["BLINKRUN_HELD"].flatMap(Int.init).flatMap(UIDeviceOrientation.init) ?? .portrait
    /// How an app opens: as the phone is held then, if it may
    fileprivate static var first: UIInterfaceOrientation { let all = said.subtracting(.portraitUpsideDown); return order(nil).first { all.contains($0.mask) } ?? .portrait }
    private static func order(_ now: UIInterfaceOrientation?) -> [UIInterfaceOrientation] { [UIInterfaceOrientation(held: held), now, .portrait, .landscapeRight, .landscapeLeft].compactMap { $0 } }
    /// How many want to hear of it. The system is one.
    static var listeners = 1
    private static var isHeard: Bool { listeners > 0 }
    static func hold(_ o: UIDeviceOrientation) {
        guard o != held, o != .unknown else { return }
        held = o
        if isHeard { NotificationCenter.default.post(name: UIDevice.orientationDidChangeNotification, object: UIDevice.current) }
        settle()
    }

    /// The ways that the app names in its Info.plist. One that names none stands in any but on its head.
    static let said: UIInterfaceOrientationMask = {
        let named: [String: UIInterfaceOrientationMask] = ["UIInterfaceOrientationPortrait": .portrait, "UIInterfaceOrientationPortraitUpsideDown": .portraitUpsideDown, "UIInterfaceOrientationLandscapeLeft": .landscapeLeft, "UIInterfaceOrientationLandscapeRight": .landscapeRight]
        let info = Bundle.main.infoDictionary ?? [:], list = (info["UISupportedInterfaceOrientations~iphone"] ?? info["UISupportedInterfaceOrientations"]) as? [String] ?? []
        let all = list.reduce(into: UIInterfaceOrientationMask()) { $0.formUnion(named[$1] ?? []) }
        return all.isEmpty ? .allButUpsideDown : all
    }()
    /// The ways that the app may stand: what it says of itself, its delegate for the window, and the controller that covers the window.
    private static func ways(_ w: UIWindow?) -> UIInterfaceOrientationMask {
        let app = UIApplication.shared
        let scene = w?.windowScene, own = scene.flatMap { s in (s.delegate as? any UIWindowSceneDelegate)?.supportedInterfaceOrientations(for: s) }
        var all = own ?? app.delegate?.application(app, supportedInterfaceOrientationsFor: w) ?? said
        // A phone without a button under its screen never stands on its head.
        all.remove(.portraitUpsideDown)
        guard let top = w?.topmost, !all.intersection(top.supportedInterfaceOrientations).isEmpty else { return all }
        return all.intersection(top.supportedInterfaceOrientations)
    }
    /// Turns the app to where it may stand, as the phone is held, or as it is wanted.
    /// Gives back the ways that there are if none of them is wanted.
    @discardableResult static func settle(wanted: UIInterfaceOrientationMask? = nil, animated: Bool = true) -> UIInterfaceOrientationMask? {
        let w = UIApplication.shared.keyWindow ?? UIWindow.seen.first, all = ways(w), may = wanted.map { all.intersection($0) } ?? all
        guard !may.isEmpty else { return all }
        // Who wants the phone as it is keeps it so, where it may be.
        if let top = w?.topmost, top !== asked { asks(top) }
        if wanted == nil, stays, may.contains(Phone.way.mask), UIInterfaceOrientation(held: held) != kept { missed = UIInterfaceOrientation(held: held) != Phone.way; return nil }
        if let new = order(Phone.way).first(where: { may.contains($0.mask) }) { turn(to: new, animated) }
        return nil
    }
    /// Who was asked last whether the phone stays as it is, and what it said. It is asked once when it comes, and again when it says that it thinks otherwise.
    private static weak var asked: UIViewController?
    private(set) static var stays = false
    /// How it stood then: should it be elsewhere by the app's own word, it still goes back there with the phone.
    private static var kept: UIInterfaceOrientation?
    private static func asks(_ top: UIViewController) { let was = stays; (asked, stays) = (top, top.staysTurned); kept = stays ? was ? kept : Phone.way : nil }
    /// The phone was turned meanwhile, and the app didn't go along.
    private static var missed = false
    /// An app that lets go stays as it stands, as Apple's does. That it goes along with what it missed isn't measured.
    static func asksWhetherItStays() {
        guard let top = (UIApplication.shared.keyWindow ?? UIWindow.seen.first)?.topmost else { return }
        asks(top)
        if !stays, missed { missed = false; settle() }
    }
    /// While it is announced that the phone turns: how it was.
    fileprivate(set) static var wasLying: Bool?
    /// And which way it stood, for as long as controllers are told
    fileprivate(set) static var from: UIInterfaceOrientation?
    private static func turn(to new: UIInterfaceOrientation, _ animated: Bool) {
        let old = Phone.way
        guard new != old else { return }
        PageFinger.stop()
        // The notifications of before are told by nobody any more: measured.
        defer { NotificationCenter.default.post(name: UIApplication.hasTurned, object: nil) }
        let quarter = old.isLandscape != new.isLandscape, windows = UIWindow.seen, was = UIScreen.main.bounds
        Phone.way = new
        let screen = UIScreen.main.bounds, side: CGFloat = new == .landscapeRight || old == .landscapeLeft ? 1 : -1
        for w in windows where w.windowScene != nil {
            let moves = Coordinator(w, lasts: quarter ? 0.3 : 0.6, turn: quarter ? CGAffineTransform(a: 0, b: side, c: -side, d: 0, tx: 0, ty: 0) : CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: 0, ty: 0), animated), size = w.frame == was ? screen.size : w.frame.size
            func each(_ f: (UIViewController) -> Void) { var at = w.rootViewController; while let c = at { f(c); at = c.over } }
            if quarter {
                let traits = UIScreen.main.traitCollection
                each { $0.willTransition(to: traits, with: moves) }
            }
            // Everybody has the traits of before until they are told that they changed.
            if quarter { wasLying = old.isLandscape }
            from = old
            each { $0.viewWillTransition(to: $0.viewIfLoaded?.superview === w || $0 === w.rootViewController ? size : $0.viewIfLoaded?.bounds.size ?? size, with: moves) }
            (wasLying, from) = (nil, nil)
            func changes() {
                if quarter { UITraitCollection.current = UIScreen.main.traitCollection; w.traitsMayHaveChanged() }
                if w.frame == was { w.frame = screen }
                w.clearChanged()
                w.layoutIfNeeded()
                moves.goesAlong()
            }
            if animated { UIView.animate(withDuration: moves.transitionDuration, delay: 0, options: .curveEaseInOut, animations: changes); Frame.after(moves.transitionDuration) { moves.ends() } } else { UIView.performWithoutAnimation(changes); moves.ends() }
        }
        for s in Set(windows.compactMap(\.windowScene)) { (s.delegate as? any UIWindowSceneDelegate)?.windowScene(s, didUpdateEffectiveGeometry: UIWindowScene.Geometry(old)) }
        Keyboard.update(again: true)
    }
}

@_spi(Modules) extension UIApplication { /// For the other modules: the app stands another way now.
    public nonisolated static let hasTurned = Notification.Name("_hasTurned") }
extension UIWindow {
    /// Something else is said of how all in it look. Its controllers hear of that beforehand, and what they want done along with it is done once everybody has heard: measured.
    func turns(_ new: UITraitCollection, hasDyes: Bool) -> (() -> Void)? {
        guard rootViewController != nil else { return nil }
        let moves = Coordinator(self, lasts: 0)
        var at = rootViewController
        while let c = at { c.willTransition(to: new, with: moves); at = c.over }
        if hasDyes { tintTurned() }
        return { moves.goesAlong(); moves.ends() }
    }
    /// The controller that is over all others
    var topmost: UIViewController? { var at = rootViewController; while let c = at?.over { at = c }; return at }
}

// MARK: What goes along

@MainActor @preconcurrency public protocol UIViewControllerTransitionCoordinatorContext: NSObjectProtocol {
    var isAnimated: Bool { get }
    var presentationStyle: UIModalPresentationStyle { get }
    var initiallyInteractive: Bool { get }
    var isInterruptible: Bool { get }
    var isInteractive: Bool { get }
    var isCancelled: Bool { get }
    var transitionDuration: TimeInterval { get }
    var percentComplete: CGFloat { get }
    var completionVelocity: CGFloat { get }
    var completionCurve: UIView.AnimationCurve { get }
    var containerView: UIView { get }
    var targetTransform: CGAffineTransform { get }
    func viewController(forKey: UITransitionContextViewControllerKey) -> UIViewController?
    func view(forKey: UITransitionContextViewKey) -> UIView?
}
@MainActor @preconcurrency public protocol UIViewControllerTransitionCoordinator: UIViewControllerTransitionCoordinatorContext {
    @discardableResult func animate(alongsideTransition: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?, completion: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool
    @discardableResult func animateAlongsideTransition(in: UIView?, animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?, completion: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool
    func notifyWhenInteractionChanges(_ f: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void)
}
extension UIViewControllerTransitionCoordinator {
    @discardableResult public func animate(alongsideTransition a: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: a, completion: nil) }
    @discardableResult public func animateAlongsideTransition(in v: UIView?, animation a: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animateAlongsideTransition(in: v, animation: a, completion: nil) }
}

/// A finger that takes away what is presented. What is said to go along stands on the same part of the way.
@MainActor final class Taking {
    private final class Hand: Meter, @unchecked Sendable {
        weak var of: Taking?
        override var part: Double { MainActor.assumeIsolated { Double(of?.share() ?? 1) } }
        override var isMoving: Bool { MainActor.assumeIsolated { of?.isOver == false } }
    }
    let share: () -> CGFloat
    private let hand = Hand()
    private var isOver = false
    /// Whether it goes, once the finger has let go
    var goes: Bool?
    /// What says that it is away
    var told: () -> Void = {}
    init(_ s: @escaping () -> CGFloat) { share = s; hand.of = self }
    func moves(_ f: () -> Void) { Motion(0.506, 0, .curveLinear, meter: hand).run(f, nil) }
    func ends() { isOver = true; hand.ends(at: goes == true ? 1 : 0) }
}
/// What a controller is given while its window turns, or while one takes the place of another.
final class Coordinator: NSObject, UIViewControllerTransitionCoordinator {
    private weak var place: UIView?
    let presentationStyle: UIModalPresentationStyle
    private weak var from: UIViewController?, to: UIViewController?
    private var along: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = [], after: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = [], changes: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = []
    private var isOver = false
    /// A finger does it, and how fast that was when it let go
    private let pull: PagePull?, taking: Taking?
    private var speed: CGFloat = 1
    private(set) var transitionDuration: TimeInterval
    let targetTransform: CGAffineTransform, isAnimated: Bool
    init(_ v: UIView, lasts: TimeInterval, turn: CGAffineTransform = .identity, _ animated: Bool = true, from: UIViewController? = nil, to: UIViewController? = nil, pull: PagePull? = nil, taking: Taking? = nil, style: UIModalPresentationStyle = .none, after old: Coordinator? = nil) {
        presentationStyle = style == .automatic ? .formSheet : style
        // What was said before anything moved goes along with what comes in its place.
        if let old, !old.isOver { (along, after) = (old.along, old.after) }
        (place, transitionDuration, targetTransform, isAnimated, self.from, self.to, self.pull, self.taking) = (v, animated ? lasts : 0, turn, animated, from, to, pull, taking)
    }
    var initiallyInteractive: Bool { pull != nil || taking != nil }
    /// It says so once it is over, and no sooner.
    var isInterruptible: Bool { isOver }
    var isInteractive: Bool { pull.map { $0.goes == nil } ?? taking.map { $0.goes == nil } ?? false }
    var isCancelled: Bool { pull?.goes == false || taking?.goes == false }
    var percentComplete: CGFloat { pull?.share ?? taking?.share() ?? 0 }
    var completionVelocity: CGFloat { speed }
    var completionCurve: UIView.AnimationCurve { UIView.AnimationCurve(rawValue: 7)! }
    var containerView: UIView { place ?? UIView() }
    func viewController(forKey k: UITransitionContextViewControllerKey) -> UIViewController? { k == .from ? from : k == .to ? to : nil }
    func view(forKey k: UITransitionContextViewKey) -> UIView? { k == .from ? from?.view : k == .to ? to?.view : nil }
    func animate(alongsideTransition a: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?, completion c: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool {
        if let a { along.append(a) }
        if let c { after.append(c) }
        return true
    }
    func animateAlongsideTransition(in: UIView?, animation a: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?, completion c: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: a, completion: c) }
    func notifyWhenInteractionChanges(_ f: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void) { changes.append(f) }
    /// The finger has let go.
    func letsGo(_ v: CGFloat) { speed = v; let all = changes; changes = []; for f in all { f(self) } }
    func goesAlong() { let all = along; along = []; for f in all { f(self) } }
    /// With a finger that has it
    func goesAlong(with t: Taking) { if !along.isEmpty { t.moves(goesAlong) } }
    /// As a sheet goes, or a question; without a motion once all is laid out.
    func goesAlong(with s: Swing?) {
        if let s { transitionDuration = s.lasts }
        Frame.over { [self] in if let s, !along.isEmpty { s.motion.run(goesAlong, nil) } else { UIView.performWithoutAnimation(goesAlong) } }
    }
    func arrives() { isOver = true }
    func ends() { arrives(); let all = after; after = []; for f in all { f(self) } }
}

@_foreign public struct UITransitionContextViewControllerKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let from = Self(rawValue: "UITransitionContextFromViewController"), to = Self(rawValue: "UITransitionContextToViewController") }
@_foreign public struct UITransitionContextViewKey: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let from = Self(rawValue: "UITransitionContextFromView"), to = Self(rawValue: "UITransitionContextToView") }

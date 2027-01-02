import Foundation
@_spi(Modules) import QuartzCore

// What goes along with each picture of the screen, in the phases that one is made in. Times aren't measured yet.

public nonisolated final class UIUpdateActionPhase: NSObject, @unchecked Sendable {
    let place: Int
    private init(place p: Int) { place = p; super.init() }
    public static let afterUpdateScheduled = UIUpdateActionPhase(place: 0), beforeEventDispatch = UIUpdateActionPhase(place: 1), afterEventDispatch = UIUpdateActionPhase(place: 2), beforeCADisplayLinkDispatch = UIUpdateActionPhase(place: 3), afterCADisplayLinkDispatch = UIUpdateActionPhase(place: 4)
    public static let beforeCATransactionCommit = UIUpdateActionPhase(place: 5), afterCATransactionCommit = UIUpdateActionPhase(place: 6), beforeLowLatencyEventDispatch = UIUpdateActionPhase(place: 7), afterLowLatencyEventDispatch = UIUpdateActionPhase(place: 8)
    public static let beforeLowLatencyCATransactionCommit = UIUpdateActionPhase(place: 9), afterLowLatencyCATransactionCommit = UIUpdateActionPhase(place: 10), afterUpdateComplete = UIUpdateActionPhase(place: 11)
}
@MainActor @preconcurrency public final class UIUpdateInfo: NSObject {
    public let modelTime: TimeInterval, completionDeadlineTime: TimeInterval, estimatedPresentationTime: TimeInterval
    /// Nothing here shows a picture sooner than the next one.
    public let isImmediatePresentationExpected = false, isLowLatencyEventDispatchConfirmed = false, isPerformingLowLatencyPhases = false
    init(_ t: TimeInterval) { (modelTime, completionDeadlineTime, estimatedPresentationTime) = (t, t + 1 / 60, t + 2 / 60); super.init() }
    fileprivate static var now: UIUpdateInfo?
    public class func current(for s: UIWindowScene) -> UIUpdateInfo? { now }
    public class func current(for v: UIView) -> UIUpdateInfo? { v.window == nil ? nil : now }
}
@MainActor @preconcurrency public final class UIUpdateLink: NSObject {
    private weak var view: UIView?
    private let isOfView: Bool
    public init(windowScene: UIWindowScene) { isOfView = false; super.init() }
    /// It goes while the view is in a window.
    public init(view v: UIView) { (view, isOfView) = (v, true); super.init() }
    public convenience init(windowScene: UIWindowScene, actionHandler handler: @escaping (UIUpdateLink, UIUpdateInfo) -> Void) { self.init(windowScene: windowScene); addAction(handler: handler) }
    public convenience init(windowScene: UIWindowScene, actionTarget target: Any, selector: Selector) { self.init(windowScene: windowScene); addAction(target: target, selector: selector) }
    public convenience init(view: UIView, actionHandler handler: @escaping (UIUpdateLink, UIUpdateInfo) -> Void) { self.init(view: view); addAction(handler: handler) }
    public convenience init(view: UIView, actionTarget target: Any, selector: Selector) { self.init(view: view); addAction(target: target, selector: selector) }
    public func currentUpdateInfo() -> UIUpdateInfo? { isOfView && view?.window == nil ? nil : UIUpdateInfo.now }
    private var all: [(phase: UIUpdateActionPhase, does: (UIUpdateLink, UIUpdateInfo) -> Void)] = [], link: CADisplayLink?
    public func addAction(to p: UIUpdateActionPhase, handler: @escaping (UIUpdateLink, UIUpdateInfo) -> Void) { all.append((p, handler)) }
    public func addAction(handler: @escaping (UIUpdateLink, UIUpdateInfo) -> Void) { addAction(to: .beforeCADisplayLinkDispatch, handler: handler) }
    public func addAction(to p: UIUpdateActionPhase, target: Any, selector: Selector) { let t = target as AnyObject; addAction(to: p) { [weak t] l, i in if let t { selector.send(to: t, l, i) } } }
    public func addAction(target: Any, selector: Selector) { addAction(to: .beforeCADisplayLinkDispatch, target: target, selector: selector) }
    public var isEnabled = false { didSet { if isEnabled != oldValue { stands() } } }
    /// Else it only hears of the pictures that somebody else makes.
    public var requiresContinuousUpdates = false { didSet { if requiresContinuousUpdates != oldValue { stands() } } }
    public var wantsLowLatencyEventDispatch = false, wantsImmediatePresentation = false
    public var preferredFrameRateRange = CAFrameRateRange.default { didSet { link?.preferredFrameRateRange = preferredFrameRateRange } }
    deinit { Frame.each[ObjectIdentifier(self)] = nil }
    private func stands() {
        link?.invalidate()
        link = nil
        Frame.each[ObjectIdentifier(self)] = nil
        guard isEnabled else { return }
        guard requiresContinuousUpdates else { Frame.each[ObjectIdentifier(self)] = { [weak self] in MainActor.assumeIsolated { self?.goes(false) } }; return }
        let l = CADisplayLink(target: Ear(self), selector: #selector(Ear.tick))
        l.preferredFrameRateRange = preferredFrameRateRange
        l.add(to: .main, forMode: .common)
        link = l
    }
    private final class Ear: NSObject { weak var own: UIUpdateLink?; init(_ o: UIUpdateLink) { own = o }; @objc func tick(_ l: CADisplayLink) { if let own { own.goes(true) } else { l.invalidate() } } }
    private func goes(_ asks: Bool) {
        if isOfView, view?.window == nil { return }
        let info = UIUpdateInfo(link?.timestamp ?? CACurrentMediaTime())
        func run(_ r: ClosedRange<Int>) { UIUpdateInfo.now = info; for p in r { for a in all where a.phase.place == p && isEnabled { a.does(self, info) } }; UIUpdateInfo.now = nil }
        run(0...4)
        if asks { Frame.first { run(5...5) } } else { run(5...5) }
        Frame.end { run(6...6); run(11...11) }
    }
}

import CoreGraphics

@MainActor @preconcurrency public protocol UIScrollViewDelegate: NSObjectProtocol {
    func scrollViewDidScroll(_ v: UIScrollView)
    func scrollViewDidZoom(_ v: UIScrollView)
    func scrollViewWillBeginDragging(_ v: UIScrollView)
    func scrollViewWillEndDragging(_ v: UIScrollView, withVelocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>)
    func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate: Bool)
    func scrollViewWillBeginDecelerating(_ v: UIScrollView)
    func scrollViewDidEndDecelerating(_ v: UIScrollView)
    func scrollViewDidEndScrollingAnimation(_ v: UIScrollView)
    func viewForZooming(in v: UIScrollView) -> UIView?
    func scrollViewWillBeginZooming(_ v: UIScrollView, with: UIView?)
    func scrollViewDidEndZooming(_ v: UIScrollView, with: UIView?, atScale: CGFloat)
    func scrollViewShouldScrollToTop(_ v: UIScrollView) -> Bool
    func scrollViewDidScrollToTop(_ v: UIScrollView)
}
extension UIScrollViewDelegate {
    public func scrollViewDidScroll(_ v: UIScrollView) {}
    public func scrollViewDidZoom(_ v: UIScrollView) {}
    public func scrollViewWillBeginDragging(_ v: UIScrollView) {}
    public func scrollViewWillEndDragging(_ v: UIScrollView, withVelocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {}
    public func scrollViewDidEndDragging(_ v: UIScrollView, willDecelerate: Bool) {}
    public func scrollViewWillBeginDecelerating(_ v: UIScrollView) {}
    public func scrollViewDidEndDecelerating(_ v: UIScrollView) {}
    public func scrollViewDidEndScrollingAnimation(_ v: UIScrollView) {}
    public func viewForZooming(in v: UIScrollView) -> UIView? { nil }
    public func scrollViewWillBeginZooming(_ v: UIScrollView, with: UIView?) {}
    public func scrollViewDidEndZooming(_ v: UIScrollView, with: UIView?, atScale: CGFloat) {}
    public func scrollViewShouldScrollToTop(_ v: UIScrollView) -> Bool { true }
    public func scrollViewDidScrollToTop(_ v: UIScrollView) {}
}

@MainActor @preconcurrency open class UIScrollView: UIView, UIGestureRecognizerDelegate {
    public nonisolated enum KeyboardDismissMode: Int, Sendable { case none, onDrag, interactive, onDragWithAccessory, interactiveWithAccessory }
    public nonisolated enum ContentInsetAdjustmentBehavior: Int, Sendable { case automatic, scrollableAxes, never, always }
    public nonisolated enum IndicatorStyle: Int, Sendable { case `default`, black, white }
    public nonisolated enum IndexDisplayMode: Int, Sendable { case automatic, alwaysHidden }
    public nonisolated struct DecelerationRate: Hashable, Sendable { public let rawValue: CGFloat; public init(rawValue: CGFloat) { self.rawValue = rawValue }; public static let normal = Self(rawValue: 0.998), fast = Self(rawValue: 0.99) }

    open weak var delegate: (any UIScrollViewDelegate)?
    open var contentOffset: CGPoint {
        get { bounds.origin }
        set {
            let old = bounds.origin
            bounds.origin = newValue
            changed(\UIScrollView.contentOffset, from: old, to: newValue)
            if newValue != old { setNeedsLayout(); delegate?.scrollViewDidScroll(self) }
        }
    }
    open var contentSize = CGSize.zero { didSet { changed(\UIScrollView.contentSize, from: oldValue, to: contentSize) } }
    open var contentInset = UIEdgeInsets.zero { didSet { if contentInset != oldValue { adjustedContentInsetDidChange() } } }
    open var contentInsetAdjustmentBehavior = ContentInsetAdjustmentBehavior.automatic
    open var adjustedContentInset: UIEdgeInsets {
        let safe = contentInsetAdjustmentBehavior == .never ? .zero : safeAreaInsets, across = contentInsetAdjustmentBehavior == .always || contentSize.width > bounds.width
        return UIEdgeInsets(top: contentInset.top + safe.top, left: contentInset.left + (across ? safe.left : 0), bottom: contentInset.bottom + safe.bottom, right: contentInset.right + (across ? safe.right : 0))
    }
    open func adjustedContentInsetDidChange() {}
    open func setContentOffset(_ p: CGPoint, animated: Bool) {
        guard animated, window != nil, UIView.areAnimationsEnabled else { stops(); contentOffset = p; if animated { DispatchQueue.main.async { self.delegate?.scrollViewDidEndScrollingAnimation(self) } }; return }
        // Slowly, faster, slowly.
        glide(0.3, along: { let k = min(1, $0 / 0.3); return k * k * (3 - 2 * k) }) { p }
    }
    private var gliding: Timer?
    /// Goes on for `seconds` to where `to` says, which may be another place at each step; `along`: how far it is, of 1. Whoever
    /// moves the content meanwhile moves the way that is left with it, but for a finger, which stops it.
    @_spi(Modules) public func glide(_ seconds: Double, along: @escaping (Double) -> Double, to: @escaping () -> CGPoint?, done: (() -> Void)? = nil) {
        stops()
        let began = CACurrentMediaTime()
        var from = contentOffset, last = from, goal = to() ?? from
        guard goal != from else { DispatchQueue.main.async { self.delegate?.scrollViewDidEndScrollingAnimation(self); done?() }; return }
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] t in
            MainActor.assumeIsolated {
                guard let self, self.gliding === t else { return t.invalidate() }
                let past = CACurrentMediaTime() - began, now = self.contentOffset
                from.x += now.x - last.x; from.y += now.y - last.y
                goal = to() ?? goal
                let k = past >= seconds ? 1 : along(past)
                last = CGPoint(x: from.x + (goal.x - from.x) * k, y: from.y + (goal.y - from.y) * k)
                if past >= seconds { self.stops() }
                self.contentOffset = last
                if past >= seconds { self.delegate?.scrollViewDidEndScrollingAnimation(self); done?() }
            }
        }
        gliding = t
        RunLoop.main.add(t, forMode: .common)
    }
    @_spi(Modules) public func stops() { gliding?.invalidate(); gliding = nil }
    open func scrollRectToVisible(_ r: CGRect, animated: Bool) {
        let i = adjustedContentInset, seen = bounds.inset(by: i)
        var to = contentOffset
        if r.maxX > seen.maxX { to.x += r.maxX - seen.maxX }
        if r.minX < to.x + i.left { to.x = r.minX - i.left }
        if r.maxY > seen.maxY { to.y += r.maxY - seen.maxY }
        if r.minY < to.y + i.top { to.y = r.minY - i.top }
        if to != contentOffset { setContentOffset(to, animated: animated) }
    }
    open var isScrollEnabled = true, isPagingEnabled = false, isDirectionalLockEnabled = false, bounces = true, alwaysBounceVertical = false, alwaysBounceHorizontal = false, bouncesZoom = true, bouncesVertically = true, bouncesHorizontally = true, transfersVerticalScrollingToParent = true, transfersHorizontalScrollingToParent = true
    open var showsVerticalScrollIndicator = true, showsHorizontalScrollIndicator = true, indicatorStyle = IndicatorStyle.default, verticalScrollIndicatorInsets = UIEdgeInsets.zero, horizontalScrollIndicatorInsets = UIEdgeInsets.zero, automaticallyAdjustsScrollIndicatorInsets = true, scrollIndicatorInsets = UIEdgeInsets.zero
    open func flashScrollIndicators() {}
    open var decelerationRate = DecelerationRate.normal, delaysContentTouches = true, canCancelContentTouches = true, scrollsToTop = true, keyboardDismissMode = KeyboardDismissMode.none, refreshControl: UIRefreshControl?
    var hand = false { didSet { if hand { stops() } } }
    open var isTracking: Bool { hand }
    open var isDragging: Bool { hand }
    open var isDecelerating: Bool { false }
    open var isScrollAnimating: Bool { gliding != nil }
    open var minimumZoomScale: CGFloat = 1, maximumZoomScale: CGFloat = 1
    open var zoomScale: CGFloat = 1 { didSet { if zoomScale != oldValue { delegate?.viewForZooming(in: self)?.transform = CGAffineTransform(scaleX: zoomScale, y: zoomScale); delegate?.scrollViewDidZoom(self) } } }
    open func setZoomScale(_ s: CGFloat, animated: Bool) { zoomScale = max(minimumZoomScale, min(maximumZoomScale, s)) }
    open func zoom(to r: CGRect, animated: Bool) { setZoomScale(min(bounds.width / r.width, bounds.height / r.height), animated: animated); contentOffset = CGPoint(x: r.minX * zoomScale, y: r.minY * zoomScale) }
    open var isZooming: Bool { false }
    open var isZoomBouncing: Bool { false }
    private var pan: UIPanGestureRecognizer?
    public var panGestureRecognizer: UIPanGestureRecognizer {
        if let pan { return pan }
        let g = UIPanGestureRecognizer()
        // Known before it is added: a subclass that is told of it may ask which one is this.
        pan = g
        g.delegate = self
        addGestureRecognizer(g)
        return g
    }
    public private(set) lazy var pinchGestureRecognizer: UIPinchGestureRecognizer? = { let g = UIPinchGestureRecognizer(); addGestureRecognizer(g); return g }()
    open func touchesShouldBegin(_ touches: Set<UITouch>, with event: UIEvent?, in view: UIView) -> Bool { true }
    open func touchesShouldCancel(in view: UIView) -> Bool { true }
    public private(set) lazy var contentLayoutGuide = UILayoutGuide(self) { v in CGRect(origin: .zero, size: (v as! UIScrollView).contentSize) }
    public private(set) lazy var frameLayoutGuide = UILayoutGuide(self) { v in v.bounds }
    open func stopScrollingAndZooming() { stops() }
}

// MARK: Controls

@MainActor @preconcurrency open class UIControl: UIView {
    public nonisolated struct Event: OptionSet, Sendable, Hashable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let touchDown = Self(rawValue: 1), touchDownRepeat = Self(rawValue: 2), touchDragInside = Self(rawValue: 4), touchDragOutside = Self(rawValue: 8), touchDragEnter = Self(rawValue: 16), touchDragExit = Self(rawValue: 32), touchUpInside = Self(rawValue: 64), touchUpOutside = Self(rawValue: 128), touchCancel = Self(rawValue: 256)
        public static let valueChanged = Self(rawValue: 1 << 12), primaryActionTriggered = Self(rawValue: 1 << 13), menuActionTriggered = Self(rawValue: 1 << 14), editingDidBegin = Self(rawValue: 1 << 16), editingChanged = Self(rawValue: 1 << 17), editingDidEnd = Self(rawValue: 1 << 18), editingDidEndOnExit = Self(rawValue: 1 << 19), allEvents = Self(rawValue: .max), allTouchEvents = Self(rawValue: 0xFFF), allEditingEvents = Self(rawValue: 0xF0000)
    }
    public nonisolated struct State: OptionSet, Sendable, Hashable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let normal = Self([]), highlighted = Self(rawValue: 1), disabled = Self(rawValue: 2), selected = Self(rawValue: 4), focused = Self(rawValue: 8) }
    public nonisolated enum ContentVerticalAlignment: Int, Sendable { case center, top, bottom, fill }
    public nonisolated enum ContentHorizontalAlignment: Int, Sendable { case center, left, right, fill, leading, trailing }
    private final class Told { weak var target: AnyObject?; let action: Selector, events: Event; init(_ t: AnyObject?, _ a: Selector, _ e: Event) { (target, action, events) = (t, a, e) } }
    private var told: [Told] = [], actions: [(UIAction, Event)] = []
    open var isEnabled = true, isSelected = false, isHighlighted = false, contentVerticalAlignment = ContentVerticalAlignment.center, contentHorizontalAlignment = ContentHorizontalAlignment.center
    open var state: State { var s: State = []; if !isEnabled { s.insert(.disabled) }; if isSelected { s.insert(.selected) }; if isHighlighted { s.insert(.highlighted) }; return s }
    open var isTracking: Bool { false }
    open var isTouchInside: Bool { false }
    open func addTarget(_ target: Any?, action: Selector, for events: Event) { told.append(Told(target as AnyObject?, action, events)) }
    open func removeTarget(_ target: Any?, action: Selector?, for events: Event) { told.removeAll { (target == nil || $0.target === target as AnyObject?) && (action == nil || $0.action == action) && !$0.events.isDisjoint(with: events) } }
    open func addAction(_ a: UIAction, for events: Event) { actions.append((a, events)) }
    open func removeAction(_ a: UIAction, for events: Event) { actions.removeAll { $0.0 === a } }
    open func sendAction(_ action: Selector, to target: Any?, for event: UIEvent?) { if let on = target ?? self.target(forAction: action, withSender: self) { action.send(to: on as AnyObject, self, event as Any) } }
    open func sendActions(for events: Event) {
        for one in told where !one.events.isDisjoint(with: events) { sendAction(one.action, to: one.target, for: nil) }
        for (action, on) in actions where !on.isDisjoint(with: events) { action.from = self; action.handler(action) }
    }
    open var allTargets: Set<AnyHashable> { Set(told.compactMap { $0.target as? AnyHashable }) }
    open func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool { true }
    open func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool { true }
    open func endTracking(_ touch: UITouch?, with event: UIEvent?) {}
    open func cancelTracking(with event: UIEvent?) {}

    // MARK: A finger on it
    open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { guard isEnabled, let t = touches.first else { return }; isHighlighted = true; if beginTracking(t, with: event) { sendActions(for: .touchDown) } }
    open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { guard isEnabled, let t = touches.first else { return }; let inside = near(t); isHighlighted = inside; if continueTracking(t, with: event) { sendActions(for: inside ? .touchDragInside : .touchDragOutside) } }
    open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isEnabled, let t = touches.first else { return }
        isHighlighted = false
        endTracking(t, with: event)
        if near(t) { tapped() } else { sendActions(for: .touchUpOutside) }
    }
    open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { isHighlighted = false; cancelTracking(with: event); sendActions(for: .touchCancel) }
    private func near(_ t: UITouch) -> Bool { bounds.insetBy(dx: -70, dy: -70).contains(t.location(in: self)) }
    private func tapped() {
        if let s = self as? UISwitch { s.isOn.toggle(); sendActions(for: .valueChanged) }
        if let f = self as? UITextField { _ = f.becomeFirstResponder() }
        sendActions(for: .touchUpInside); sendActions(for: .primaryActionTriggered)
    }
    open override func accessibilityActivate() -> Bool { guard isEnabled else { return false }; tapped(); return true }
}
@MainActor @preconcurrency open class UIButton: UIControl {
    public nonisolated enum ButtonType: Int, Sendable { case custom, system, detailDisclosure, infoLight, infoDark, contactAdd, close = 7; public static let roundedRect = Self.system }
    private var titles: [State: String] = [:], images: [State: UIImage] = [:], colors: [State: UIColor] = [:]
    public let titleLabel: UILabel? = UILabel(), imageView: UIImageView? = UIImageView()
    open var menu: UIMenu?, showsMenuAsPrimaryAction = false, buttonType = ButtonType.custom
    public convenience init(type: ButtonType) { self.init(frame: .zero); buttonType = type }
    public convenience init(type: ButtonType = .system, primaryAction: UIAction?) { self.init(type: type); if let primaryAction { titles[.normal] = primaryAction.title; addAction(primaryAction, for: .primaryActionTriggered) } }
    open func setTitle(_ t: String?, for s: State) { titles[s] = t }
    open func setImage(_ i: UIImage?, for s: State) { images[s] = i }
    open func setTitleColor(_ c: UIColor?, for s: State) { colors[s] = c }
    open func title(for s: State) -> String? { titles[s] ?? titles[.normal] }
    open var currentTitle: String? { title(for: state) }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (currentTitle, nil, isEnabled ? .button : [.button, .notEnabled]) }
}
@MainActor @preconcurrency open class UIRefreshControl: UIControl { public private(set) var isRefreshing = false; open func beginRefreshing() { isRefreshing = true }; open func endRefreshing() { isRefreshing = false } }
@MainActor @preconcurrency open class UISwitch: UIControl { open var isOn = false, onTintColor: UIColor?; open func setOn(_ on: Bool, animated: Bool) { isOn = on }; override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, isOn ? "1" : "0", [.button, .toggleButton]) } }

@MainActor @preconcurrency public protocol UIPickerViewDataSource: NSObjectProtocol { func numberOfComponents(in v: UIPickerView) -> Int; func pickerView(_ v: UIPickerView, numberOfRowsInComponent: Int) -> Int }
@MainActor @preconcurrency public protocol UIPickerViewDelegate: NSObjectProtocol { func pickerView(_ v: UIPickerView, titleForRow: Int, forComponent: Int) -> String?; func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent: Int) }
extension UIPickerViewDelegate { public func pickerView(_ v: UIPickerView, titleForRow: Int, forComponent: Int) -> String? { nil }; public func pickerView(_ v: UIPickerView, didSelectRow: Int, inComponent: Int) {} }

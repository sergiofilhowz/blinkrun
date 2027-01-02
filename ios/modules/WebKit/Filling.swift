@_spi(Modules) import UIKit

// An element of a page that fills the screen: the web view is in a window of its own meanwhile, as WebKit does it, and an empty view has its place in
// the app. The page waits until there is room, and hears that it is filled when its window is as large as the screen. `fullscreen.kova` has its side.

extension WKWebView {
    @_foreign("WKFullscreenState") public enum FullscreenState: Int, Sendable { case notInFullscreen, enteringFullscreen, inFullscreen, exitingFullscreen }
    public var fullscreenState: FullscreenState { room?.state ?? .notInFullscreen }
    /// What the page wants: room for an element, or its place back
    func fills(_ on: Bool) {
        guard on else { room?.ends(tells: false); return }
        guard room == nil, let scene = window?.windowScene else { return tells(.fills) { $0.flag(false) } }
        room = PageRoom(self, scene)
        room!.begins()
    }
    func leavesFullscreen() { room?.ends(tells: true) }
}

@MainActor final class PageRoom: UIViewController {
    private unowned let web: WKWebView
    private let scene: UIWindowScene, place = UIView()
    private var window: UIWindow?, close = UIButton(type: .system), hiding: Timer?, held: [NSLayoutConstraint] = [], frame = CGRect.zero, offset = CGPoint.zero, behaviour = UIScrollView.ContentInsetAdjustmentBehavior.always
    private(set) var state = WKWebView.FullscreenState.notInFullscreen { didSet { web.changed(\WKWebView.fullscreenState, from: oldValue, to: state); web.whenTurned?() } }

    init(_ w: WKWebView, _ s: UIWindowScene) { (web, scene) = (w, s); super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { nil }
    override var prefersStatusBarHidden: Bool { close.alpha == 0 }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    func begins() {
        state = .enteringFullscreen
        // What its superview knows of its place goes to the view that stands for it.
        (frame, offset, behaviour) = (web.frame, web.scrollView.contentOffset, web.scrollView.contentInsetAdjustmentBehavior)
        (place.frame, place.autoresizingMask, place.translatesAutoresizingMaskIntoConstraints) = (frame, web.autoresizingMask, true)
        held = sequence(first: web.superview, next: { $0?.superview }).prefix { $0 != nil }.flatMap { $0!.constraints }.filter { $0.firstItem === web || $0.secondItem === web }
        web.superview?.insertSubview(place, aboveSubview: web)
        let w = UIWindow(windowScene: scene)
        w.backgroundColor = .black
        w.rootViewController = self
        window = w
        loadViewIfNeeded()
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.translatesAutoresizingMaskIntoConstraints = true
        web.frame = view.bounds
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(web, at: 0)
        web.scrollView.contentOffset = .zero
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        web.measures()
        web.tells(.fills) { $0.flag(true) }
        state = .inFullscreen
        shows()
    }
    func ends(tells: Bool) {
        guard state == .inFullscreen else { return }
        state = .exitingFullscreen
        hiding?.invalidate()
        if tells { web.tells(.fills) { $0.flag(false) } }
        web.scrollView.contentInsetAdjustmentBehavior = behaviour
        if let home = place.superview {
            home.insertSubview(web, aboveSubview: place)
            (web.frame, web.autoresizingMask, web.translatesAutoresizingMaskIntoConstraints) = (place.frame, place.autoresizingMask, held.isEmpty)
            NSLayoutConstraint.activate(held)
            place.removeFromSuperview()
        } else { web.removeFromSuperview() }
        web.scrollView.contentOffset = offset
        window?.isHidden = true
        window = nil
        scene.windows.first { !$0.isHidden }?.makeKey()
        web.measures()
        state = .notInFullscreen
        web.room = nil
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        close.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)), for: .normal)
        close.accessibilityLabel = "Done"
        close.tintColor = .white
        close.backgroundColor = UIColor(white: 0.16, alpha: 0.72)
        close.layer.cornerRadius = 22
        close.addAction(UIAction { [weak self] _ in self?.ends(tells: true) }, for: .touchUpInside)
        view.addSubview(close)
        let tap = UITapGestureRecognizer(target: self, action: #selector(shows)), down = UISwipeGestureRecognizer(target: self, action: #selector(isDragged))
        down.direction = .down
        for g in [tap, down] as [UIGestureRecognizer] { g.cancelsTouchesInView = false; g.delegate = self; view.addGestureRecognizer(g) }
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        close.frame = CGRect(x: view.safeAreaInsets.left + 16, y: max(view.safeAreaInsets.top, 16), width: 44, height: 44)
    }
    /// The button and the bar are there for a while, and again with each tap.
    @objc private func shows() {
        dims(1)
        hiding?.invalidate()
        hiding = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.dims(0) } }
    }
    private func dims(_ a: CGFloat) { UIView.animate(withDuration: 0.1) { [self] in close.alpha = a; setNeedsStatusBarAppearanceUpdate() } }
    @objc private func isDragged() { if web.scrollView.contentOffset.y <= 0 { ends(tells: true) } }
}
extension PageRoom: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}

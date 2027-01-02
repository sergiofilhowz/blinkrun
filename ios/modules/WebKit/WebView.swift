@_spi(Modules) import UIKit
@_spi(Modules) import Foundation

/// Where a page is on its way, as WebKit keeps it: what the app has just asked for counts before all else, then what is being loaded, then what is there.
struct Stand {
    enum Step { case provisional, committed, finished }
    var step = Step.finished, asked: (number: UInt32, url: String)?, coming = "", url = "", title = "", progress = 0.0, back = false, forward = false, theme: UInt32 = 0, origin = "null"
    var isLoading: Bool { asked != nil || step != .finished }
    var shown: String { asked?.url ?? (step == .provisional ? coming : url) }
    var done: Double { asked != nil ? 0.1 : progress }
}

@MainActor @preconcurrency open class WKWebView: UIView {
    let id = Pages.number()
    public let configuration: WKWebViewConfiguration
    let scroll = WKScrollView()
    public var scrollView: UIScrollView { scroll }
    private(set) lazy var content = WKContentView(self)
    public let backForwardList = WKBackForwardList()
    open weak var navigationDelegate: (any WKNavigationDelegate)? { didSet { let judges = Challenges.judges(navigationDelegate); if judges != self.judges { self.judges = judges; behaves() } } }
    /// Whether it looks at servers' certificates
    private var judges = false
    open weak var uiDelegate: (any WKUIDelegate)?
    open var allowsBackForwardNavigationGestures = false { didSet { if allowsBackForwardNavigationGestures != oldValue { swipe?.ends(); swipe = allowsBackForwardNavigationGestures ? PageSwipe(self) : nil } } }
    private var swipe: PageSwipe?
    /// The one of the page that plays over the whole screen
    var film: PageFilm?
    /// Where it is while an element of the page fills the screen
    var room: PageRoom?
    /// What the app's own bars take of the page's window; until it says so, those of the phone do.
    open var obscuredContentInsets = UIEdgeInsets.zero { didSet { hasBars = true; if obscuredContentInsets != oldValue { measures(); looksElsewhere() } } }
    private var hasBars = false
    open var allowsLinkPreview = true, isInspectable = false
    /// The bar over the keys that finds words
    open var isFindInteractionEnabled = false {
        didSet {
            guard isFindInteractionEnabled != oldValue else { return }
            if isFindInteractionEnabled { let i = UIFindInteraction(sessionDelegate: finds); findInteraction = i; addInteraction(i) } else if let i = findInteraction { findInteraction = nil; removeInteraction(i) }
        }
    }
    open private(set) var findInteraction: UIFindInteraction?
    private(set) lazy var finds = PageFinds(self)
    open var customUserAgent: String? { didSet { if customUserAgent != oldValue { behaves() } } }
    /// How much larger the page is laid out than it says itself, in the same room
    open var pageZoom: CGFloat = 1 { didSet { if pageZoom != oldValue { measures() } } }
    /// For a delegate that is no delegate: a page of SwiftUI's
    var keyboardComesByItself = false
    private var under: UIColor?, base: UIColor?
    open var underPageBackgroundColor: UIColor! { get { under ?? base ?? .systemBackground } set { under = newValue; scroll.backgroundColor = newValue } }

    public init(frame: CGRect, configuration c: WKWebViewConfiguration) {
        configuration = c.copy() as! WKWebViewConfiguration
        super.init(frame: frame)
        sets()
    }
    public convenience override init(frame: CGRect) { self.init(frame: frame, configuration: WKWebViewConfiguration()) }
    public required init?(coder: NSCoder) {
        configuration = coder.decodeObject(of: WKWebViewConfiguration.self, forKey: "configuration") ?? WKWebViewConfiguration()
        super.init(coder: coder)
        sets()
    }
    /// The phone may be turned half round, and every size stays.
    @objc private func wasTurned() { measures() }
    private func sets() {
        NotificationCenter.default.addObserver(self, selector: #selector(wasTurned), name: UIApplication.didChangeStatusBarOrientationNotification, object: nil)
        backgroundColor = .white
        scroll.web = self
        scroll.frame = bounds
        scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scroll.contentInsetAdjustmentBehavior = .always
        scroll.isSet = false
        scroll.backgroundColor = .systemBackground
        scroll.addSubview(content)
        addSubview(scroll)
        configuration.userContentController.told.append(Pages.Held(view: self))
        configuration.preferences.told.append(Pages.Held(view: self))
        registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitDisplayScale.self, UITraitAccessibilityContrast.self]) { (v: WKWebView, _) in v.dresses(); v.measures() }
    }
    deinit {
        let id = id
        MainActor.assumeIsolated { if Pages.views.removeValue(forKey: id) != nil { Pages.tell(Note(.closes, id)) } }
    }

    // MARK: What is said to the page

    /// A page runs from the first thing that it is given on.
    private(set) var isOpen = false
    func opens() {
        guard !isOpen else { return }
        isOpen = true
        Pages.views[id] = Pages.Held(view: self)
        let c = configuration
        Pages.tellLetters()
        c.websiteDataStore.opens(agent)
        var n = Note(.opens, id)
        n.word(c.websiteDataStore.id)
        n.word(c.window)
        n.flag(isOpaque)
        n.adds(ways)
        n.word(UInt32(c.schemes.count))
        for s in c.schemes.keys.sorted() { n.text(s) }
        Pages.tell(n)
        if judges { behaves() }
        dresses()
        scripts()
        if !configuration.userContentController.rules.isEmpty || configuration.others != nil { rules() }
        listens()
        looksElsewhere()
    }
    /// How its pages are to be
    private var ways: Note {
        var n = Note()
        let size = windowSize, screen = UIScreen.main.bounds.size
        for x in [size.width / pageZoom, size.height / pageZoom, screen.width, screen.height, pixels] { n.real(x) }
        n.text(agent)
        n.text(named(Self.desktop, ""))
        n.text(Locale.preferredLanguages.first ?? "en-US")
        n.text(TimeZone.current.identifier)
        n.zoom = pageZoom
        n.edges(corners)
        // Each page is asked for with its own word on scripts.
        n.flag(true)
        n.flag(!configuration.preferences.javaScriptCanOpenWindowsAutomatically)
        n.real(configuration.preferences.minimumFontSize)
        n.flag(configuration.preferences.isElementFullscreenEnabled)
        n.byte(configuration.films)
        return n
    }
    func behaves() { if isOpen { tells(.ways) { n in n.text(agent); n.text(named(Self.desktop, "")); n.real(configuration.preferences.minimumFontSize); n.flag(configuration.preferences.isElementFullscreenEnabled); n.byte(configuration.films); n.flag(judges) } } }
    func tells(_ kind: Asks, _ more: (inout Note) -> Void) {
        opens()
        var n = Note(kind, id)
        n.zoom = pageZoom
        more(&n)
        Pages.tell(n)
    }
    func presses(_ key: String) { content.holds.closes(); givesPasteboard(); tells(.presses) { $0.text(key) } }
    /// Whether a finger chooses words of the page
    var choosesWords: Bool { allowsChoice && configuration.preferences.isTextInteractionEnabled }
    var allowsChoice = true
    /// How often something was copied when the page heard of it last
    var pasted = 0
    /// What the page can do with words goes by what is chosen in it, and whether it has a field that is written into.
    open override func canPerformAction(_ a: Selector, withSender s: Any?) -> Bool {
        let now = content.holds.now, some = !now.lines.isEmpty, isField = content.field != nil && now.isWritten, isSecret = content.isSecureTextEntry
        switch a.name {
        case "copy:": return some && !isSecret
        case "cut:": return some && isField && !isSecret
        case "paste:": return isField && UIPasteboard.general.hasStrings
        case "select:": return isField && !some && now.hasText
        case "selectAll:": return isField ? !some && now.hasText : some
        default: return super.canPerformAction(a, withSender: s)
        }
    }
    open override func copy(_ sender: Any?) { content.holds.edits("Copy") }
    open override func select(_ sender: Any?) { let c = content.holds.now.caret; content.holds.picks(.word, CGPoint(x: c.midX, y: c.midY), thenOffers: true) }
    open override func cut(_ sender: Any?) { content.holds.edits("Cut") }
    open override func paste(_ sender: Any?) { content.holds.edits("Paste") }
    open override func selectAll(_ sender: Any?) { content.holds.picks(.all, thenOffers: true) }
    var agent: String { named(Self.agent, "Mobile/15E148") }
    private func named(_ agent: String, _ usual: String) -> String {
        if let own = customUserAgent, !own.isEmpty { return own }
        let name = configuration.applicationNameForUserAgent ?? usual
        return name.isEmpty ? agent : agent + " " + name
    }
    /// WebKit says the same of every phone of late.
    private static var agent: String { "Mozilla/5.0 (\(WKWebViewConfiguration.hasSmallScreen ? "iPhone; CPU iPhone OS" : "iPad; CPU OS") 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko)" }
    private static let desktop = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko)"
    /// The page is none of the app's own domains, and the app has nothing to say there.
    private var isBarred = false
    /// Of the configuration's scripts and handlers
    func scripts() {
        guard isOpen else { return }
        let all = isBarred ? [] : configuration.userContentController.userScripts
        tells(.scripts) { n in
            n.word(UInt32(all.count))
            for s in all { n.flag(s.injectionTime == .atDocumentEnd); n.flag(s.isForMainFrameOnly); n.word(s.world.id); n.text(s.source) }
        }
    }
    func rules() {
        guard isOpen else { return }
        let all = (configuration.userContentController.rules + [configuration.others].compactMap(\.self)).map { $0.told() }
        tells(.usesRules) { n in n.word(UInt32(all.count)); for x in all { n.word(x) } }
    }
    func listens() {
        guard isOpen else { return }
        let all = isBarred ? [] : configuration.userContentController.handlers
        tells(.listens) { n in
            n.word(UInt32(all.count))
            for h in all { n.text(h.name); n.flag(h.to is any WKScriptMessageHandlerWithReply); n.word(h.world.id) }
        }
    }

    // MARK: Where it is and what of it is seen

    private var pixels: CGFloat { let s = traitCollection.displayScale; return s > 0 ? s : UIScreen.main.scale }
    /// What the page calls its window: without what bars and the phone's corners take, unless it wants to be under them too.
    private var windowSize: CGSize { let i = hasBars ? obscuredContentInsets : scroll.contentInsetAdjustmentBehavior == .never ? .zero : clear; return CGSize(width: max(0, bounds.width - i.left - i.right), height: max(0, bounds.height - i.top - i.bottom)) }
    /// Between the window and what of the page is seen
    private var bars: UIEdgeInsets { hasBars ? obscuredContentInsets : scroll.adjustedContentInset }
    /// A page that goes on under the phone's bars and corners (`viewport-fit=cover`) hears how much they take: `env(safe-area-inset-top)`.
    private var isUnder = false
    private var corners: UIEdgeInsets { isUnder ? clear : .zero }
    /// What the phone's bars and corners take. SwiftUI counts the keys to it, and a page has its window as it was before they came.
    private var clear: UIEdgeInsets { var i = safeAreaInsets; if let calm { i.bottom = min(i.bottom, calm) }; return i }
    private var calm: CGFloat?
    private func goesUnder(_ on: Bool) {
        guard on != isUnder else { return }
        isUnder = on
        if !scroll.isSet {
            let was = scroll.adjustedContentInset, at = scroll.contentOffset
            scroll.adjusts(on ? .never : .always)
            let now = scroll.adjustedContentInset
            scroll.contentOffset = CGPoint(x: at.x + was.left - now.left, y: at.y + was.top - now.top)
        }
        measures()
    }
    private var told: (CGSize, CGFloat, Bool, CGFloat, UIEdgeInsets)?, screen = (CGSize.zero, 0)
    open override func layoutSubviews() { super.layoutSubviews(); makesRoom(); measures(); looksElsewhere() }
    open override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        makesRoom()
        if !Keyboard.isThere || safeAreaInsets.bottom < over { calm = safeAreaInsets.bottom }
        // As a phone turns this comes before the new frame, and the page must not hear of a window that there never was.
        setNeedsLayout()
        if wasOver, !Keyboard.isThere { wasOver = false; staysWithin() }
    }
    open override func didMoveToWindow() { super.didMoveToWindow(); measures(); looksElsewhere() }
    open override var isOpaque: Bool { didSet { measures(); wears() } }
    func measures() {
        let way = UIApplication.shared.statusBarOrientation, held = way == .landscapeRight ? 90 : way == .landscapeLeft ? -90 : 0, now = (UIScreen.main.bounds.size, held)
        guard isOpen, told == nil || now != screen || told! != (windowSize, pixels, isOpaque, pageZoom, corners) else { return }
        screen = now
        if let told, told.3 != pageZoom { seen = (.zero, 0) }
        told = (windowSize, pixels, isOpaque, pageZoom, corners)
        tells(.sizes) { n in n.long(windowSize.width); n.long(windowSize.height); n.real(now.0.width); n.real(now.0.height); n.word(UInt32(bitPattern: Int32(held))); n.real(pixels); n.flag(isOpaque); n.edges(corners) }
        looksElsewhere()
    }
    private func dresses() {
        guard isOpen else { return }
        let t = traitCollection
        tells(.looks) { n in n.flag(t.userInterfaceStyle == .dark); n.flag(UIAccessibility.isReduceMotionEnabled); n.flag(t.accessibilityContrast == .high); for c in Looks.choice(content).components ?? [0, 0, 0, 0] { n.real(c) } }
    }
    private func wears() { scroll.backgroundColor = under ?? (isOpaque ? base ?? .systemBackground : .clear) }
    private var seen = (CGRect.zero, CGFloat(0))
    /// Whether something of it still moves after the finger has left
    var isCoasting: Bool { scroll.isDecelerating || content.parts.values.contains { $0.isDecelerating } }
    /// And whether one moves it
    var isMoving: Bool { isCoasting || scroll.isDragging || content.parts.values.contains { $0.isDragging } }
    /// Nothing is painted of a page that is in no window.
    func looksElsewhere() {
        content.holds.shows()
        guard isOpen, !isResizing else { return }
        let zoom = scroll.zoomScale, i = bars, b = scroll.bounds
        // The page is where the part is that no bar is over; its picture goes on under them.
        let at = CGRect(x: (b.minX + i.left) / zoom, y: (b.minY + i.top) / zoom, width: window == nil ? 0 : b.width / zoom, height: window == nil ? 0 : b.height / zoom)
        let open = CGSize(width: windowSize.width / zoom, height: max(0, min(windowSize.height, b.height - i.top - keys)) / zoom)
        guard seen != (at, zoom) || open != self.open else { return }
        seen = (at, zoom)
        self.open = open
        let isWhole = zoom == scale && open.height >= windowSize.height / zoom - 0.5
        tells(.scrolls) { n in n.long(at.minX); n.long(at.minY); n.long(at.width); n.long(at.height); n.real(zoom * pageZoom); n.long(open.width); n.long(open.height); n.real(zoom); n.flag(isWhole) }
    }
    /// What is left of the page's window, which goes on under the keys (`visualViewport`)
    private var open = CGSize.zero
    /// How much of it the phone's keys are over, while somebody writes into the page or looks for words in it
    private var keys: CGFloat = 0
    @_spi(Modules) open override func keyboardMoved() { super.keyboardMoved(); makesRoom() }
    private func makesRoom() {
        let now = content.isFirstResponder || findInteraction?.isFindNavigatorVisible == true ? over : 0
        guard now != keys else { return }
        keys = now
        scroll.covered = now
        scroll.setNeedsLayout()
        scroll.layoutIfNeeded()
        wasOver = true
        staysWithin()
        looksElsewhere()
    }
    private var over: CGFloat { Keyboard.isThere && window != nil ? max(0, convert(bounds, to: nil).maxY - Keyboard.top(in: window)) : 0 }
    /// Where it could only be for the keys it stays no longer than they do; SwiftUI takes back what it has given for them a bit later.
    private func staysWithin() {
        let i = scroll.adjustedContentInset, end = max(-i.top, scroll.contentSize.height + i.bottom - scroll.bounds.height)
        if scroll.contentOffset.y > end, !scroll.isDragging { scroll.contentOffset.y = end }
    }
    private var wasOver = false
    /// A field that somebody writes into is in the middle of what the keys leave, and its letters have 16 points at least where fingers could make them as large.
    func goes(toField box: CGRect, caret: CGRect, _ font: CGFloat) {
        let was = scroll.zoomScale, i = scroll.adjustedContentInset, page = content.bounds.size
        let k = WKWebViewConfiguration.hasSmallScreen && font > 0 && range.least < range.most ? max(range.least, min(16 / (font * pageZoom), range.most)) : was
        func place(_ box: (CGFloat, CGFloat), _ caret: (CGFloat, CGFloat), _ room: CGFloat, _ whole: CGFloat) -> CGFloat {
            let middle = ((box.0 + box.1) * k - room) / 2, seen = max(caret.1 * k + 8 - room, min(middle, caret.0 * k - 8))
            return max(0, min(seen, whole * k - room))
        }
        let x = place((box.minX, box.maxX), (caret.minX, caret.maxX), scroll.bounds.width - i.left - i.right, page.width), y = place((box.minY, box.maxY), (caret.minY, caret.maxY), scroll.bounds.height - i.top - i.bottom, page.height)
        UIView.animate(withDuration: 0.25) { [self] in
            if k != was { scroll.setZoomScale(k, animated: false) }
            scroll.contentOffset = CGPoint(x: x - i.left, y: y - i.top)
        }
    }
    /// The caret doesn't go under the keys as somebody writes.
    func keepsSeen(_ caret: CGRect) {
        guard !caret.isNull, keys > 0 else { return }
        let k = scroll.zoomScale, i = scroll.adjustedContentInset, top = scroll.bounds.minY + i.top, end = scroll.bounds.maxY - i.bottom
        if caret.maxY * k + 8 > end { scroll.contentOffset.y += caret.maxY * k + 8 - end } else if caret.minY * k < top { scroll.contentOffset.y -= top - caret.minY * k }
    }
    /// How large fingers may make the page, as it says itself
    private var range: (least: CGFloat, most: CGFloat) = (1, 1)
    /// The page is as large as it says, at the scale that it says, as long as nobody has made it larger.
    private var scale: CGFloat = 1
    /// What the scroll view does on the way to another size is nothing that the page hears of.
    private var isResizing = false
    private func takesSize(_ r: inout Reader) {
        let size = CGSize(width: r.long(), height: r.long()), scale = r.real(), told = (least: CGFloat(r.real()), most: CGFloat(r.real())), was = scroll.zoomScale
        range = told
        // The app may say that fingers make any page larger, up to five times.
        let least = configuration.ignoresViewportScaleLimits ? min(told.least, 1) : told.least, most = configuration.ignoresViewportScaleLimits ? max(told.most, 5) : told.most
        let stays = was != self.scale, i = bars, shown = CGPoint(x: (scroll.contentOffset.x + i.left) / was, y: (scroll.contentOffset.y + i.top) / was)
        // Where the page couldn't go yet when it was told, it can now perhaps.
        let before = content.bounds.size, isShort = seen.0.minY > max(0, before.height - windowSize.height / was) || seen.0.minX > max(0, before.width - windowSize.width / was)
        self.scale = scale
        goesUnder(r.flag())
        // Of a page that has just come: what was shown of the one before it is no matter.
        let corner = r.flag() ? .zero : shown, room = bars
        isResizing = true
        let k = stays ? max(least, min(was, most)) : scale
        content.transform = .identity
        content.bounds = CGRect(origin: .zero, size: size)
        scroll.minimumZoomScale = min(least, k)
        scroll.maximumZoomScale = max(most, k)
        if k != was { scroll.setZoomScale(k, animated: false) }
        content.transform = CGAffineTransform(scaleX: k, y: k)
        content.center = .zero
        scroll.contentSize = CGSize(width: size.width * k, height: size.height * k)
        // At another scale of its own the page shows the same corner as before, not the same middle.
        if k != was { scroll.contentOffset = CGPoint(x: max(0, min(corner.x * k, scroll.contentSize.width - windowSize.width)) - room.left, y: max(0, min(corner.y * k, scroll.contentSize.height - windowSize.height)) - room.top) }
        if isShort { seen = (.zero, 0) }
        isResizing = false
        looksElsewhere()
    }

    // MARK: What the page says

    private(set) var stand = Stand()
    /// Changes where the page is, and whoever watches hears of it in WebKit's order.
    private func turns(_ change: (inout Stand) -> Void) {
        let old = stand
        change(&stand)
        let new = stand
        if old.done != new.done { changed(\WKWebView.estimatedProgress, from: old.done, to: new.done) }
        if old.shown != new.shown { changed(\WKWebView.url, from: URL(string: old.shown), to: url) }
        if old.isLoading != new.isLoading { changed(\WKWebView.isLoading, from: old.isLoading, to: new.isLoading) }
        if old.title != new.title { changed(\WKWebView.title, from: old.title, to: new.title) }
        if old.forward != new.forward { changed(\WKWebView.canGoForward, from: old.forward, to: new.forward) }
        if old.back != new.back { changed(\WKWebView.canGoBack, from: old.back, to: new.back) }
        if old.theme != new.theme { changed(\WKWebView.themeColor, from: Self.color(old.theme), to: themeColor) }
        whenTurned?()
    }
    var whenTurned: (() -> Void)?
    open var url: URL? { stand.shown.isEmpty ? nil : URL(string: stand.shown) }
    open var title: String? { stand.title }
    open var isLoading: Bool { stand.isLoading }
    open var estimatedProgress: Double { stand.done }
    open var canGoBack: Bool { stand.back }
    open var canGoForward: Bool { stand.forward }
    open var hasOnlySecureContent: Bool { stand.url.hasPrefix("https:") }
    /// What the page says by `<meta name=theme-color>`
    open nonisolated var themeColor: UIColor? { MainActor.assumeIsolated { Self.color(stand.theme) } }
    private static func color(_ c: UInt32) -> UIColor? { c == 0 ? nil : UIColor(red: CGFloat(c >> 24) / 255, green: CGFloat(c >> 16 & 255) / 255, blue: CGFloat(c >> 8 & 255) / 255, alpha: CGFloat(c & 255) / 255) }

    /// What the app has begun, by its own number, until the page has one for it; what is under way, by the page's; and what is there and not done.
    private var asked: [UInt32: WKNavigation] = [:], trips: [UInt32: WKNavigation] = [:], here: WKNavigation?, frames: [UInt32: URLRequest] = [:]
    /// Pictures of a page that the app wants to be seen only when it is whole; the one before it is seen until then.
    private var waiting: [Reader] = []
    private func showsWhole() { let all = waiting; waiting = []; for var r in all { hears(.tiles, &r) } }
    /// Whether all of the document has come: what is drawn from then on is more than its beginning.
    private var isRead = false, hasAnswer = false, begun = ContinuousClock.now
    private func trip(_ id: UInt32) -> WKNavigation { if let n = trips[id] { return n }; let n = WKNavigation(); trips[id] = n; return n }
    func frame(_ number: UInt32, _ url: String? = nil) -> WKFrameInfo {
        let blank = URL(string: "about:blank")!, top = WKSecurityOrigin(stand.origin)
        if number == 1 { return WKFrameInfo(number, URLRequest(url: URL(string: url ?? stand.url) ?? blank), top, self) }
        let r = url.map { URL(string: $0).map { URLRequest(url: $0) } } ?? frames[number]
        // A blank document in a page is that page's.
        guard let r, let u = r.url, u.scheme != "about" else { return WKFrameInfo(number, r ?? URLRequest(url: .nothing), top, self) }
        return WKFrameInfo(number, r, WKSecurityOrigin(u.scheme == "data" ? "null" : u.absoluteString), self)
    }

    func hears(_ kind: Says, _ r: inout Reader) {
        r.zoom = pageZoom
        switch kind {
        case .tiles:
            if here != nil, configuration.suppressesIncrementalRendering { return waiting.append(r) }
            let c = content.takes(&r)
            if c != base { base = c; wears() }
            swipe?.isDrawn()
            if isRead, stand.step == .committed, begun.duration(to: .now) > .milliseconds(100) { turns { $0.progress = max($0.progress, 0.8) } }
        case .size: takesSize(&r)
        case .scroll:
            let i = bars, ends = scroll.adjustedContentInset, k = scroll.zoomScale, x = r.long(), y = r.long()
            // For the caret of somebody who writes: the page doesn't know that keys are over its window.
            if r.flag(), keys > 0, content.field != nil { seen = (.zero, 0); return looksElsewhere() }
            scroll.setContentOffset(CGPoint(x: max(-ends.left, x * k - i.left), y: max(-ends.top, y * k - i.top)), animated: false)
        case .parts: content.takesParts(&r)
        case .action: decides(&r)
        case .response: shows(&r)
        case .starts:
            let n = r.word(), id = r.word(), t = asked.removeValue(forKey: n)
            if id != 0 { trips[id] = t; t?.number = n } else if stand.asked?.number == n { turns { $0.asked = nil } }
        case .begun:
            let t = trip(r.word())
            hasAnswer = false
            turns { s in if let a = s.asked, a.number == t.number { s.coming = a.url; s.asked = nil }; s.step = .provisional; s.progress = 0.1 }
            navigationDelegate?.webView(self, didStartProvisionalNavigation: t)
        case .moved:
            let t = trip(r.word()), to = r.text()
            turns { $0.coming = to }
            navigationDelegate?.webView(self, didReceiveServerRedirectForProvisionalNavigation: t)
        case .committed:
            let id = r.word(), t = trip(id), to = r.text()
            trips[id] = nil
            here = t
            if isFindInteractionEnabled { finds.ends() }
            (isRead, begun) = (false, .now)
            turns { s in s.url = to; s.step = .committed; if hasAnswer { s.progress = max(s.progress, 0.5) } }
            navigationDelegate?.webView(self, didCommit: t)
        case .read: isRead = true
        case .finished:
            guard let t = here else { return }
            here = nil
            showsWhole()
            turns { s in if s.step == .committed { s.step = .finished; s.progress = 1 } }
            detects()
            navigationDelegate?.webView(self, didFinish: t)
        case .failed:
            swipe?.leaves()
            let id = r.word(), url = r.text(), e = Trouble.of(r.text(), url)
            guard let t = trips.removeValue(forKey: id) else {
                // What is there was stopped before it was whole.
                guard let t = here else { return }
                here = nil
                showsWhole()
                turns { s in (s.step, s.progress) = (.finished, 1) }
                navigationDelegate?.webView(self, didFail: t, withError: e)
                return
            }
            let hasBegun = stand.step == .provisional && stand.asked?.number != t.number
            // WebKit itself goes on saying that it loads when nothing has come yet of what is stopped.
            guard hasBegun else { return }
            turns { $0.step = .finished }
            navigationDelegate?.webView(self, didFailProvisionalNavigation: t, withError: e)
            turns { $0.progress = 1 }
        case .state:
            let url = r.text(), title = r.text(), back = r.flag(), forward = r.flag(), theme = r.word(), origin = r.text()
            turns { s in (s.back, s.forward) = (back, forward) }
            // The list of pages tells it once more, but later: who hears the title finds it there too.
            if let i = backForwardList.currentItem, i.url.absoluteString == url, !title.isEmpty { i.title = title }
            turns { s in (s.url, s.title, s.theme, s.origin) = (url, title, theme, origin) }
        case .result: answers(&r)
        case .message: posts(&r)
        case .dialog: asks(&r)
        case .popup: opensAnother(&r)
        case .focus: content.focuses(&r)
        case .history:
            let was = backForwardList.currentItem
            backForwardList.takes(&r)
            // The page that is left is still what is drawn.
            if let swipe, backForwardList.currentItem !== was { was?.picture = swipe.picture(); backForwardList.thins(); swipe.came() }
            whenTurned?()
        case .closed: uiDelegate?.webViewDidClose(self)
        case .chooses: Choice.begins(&r, in: self)
        case .chosen: content.holds.chose(&r)
        case .copied: takesCopied(&r)
        case .found: finds.hears(&r)
        case .film: PageFilm.hears(&r, in: self)
        case .fills: fills(r.flag())
        case .goesWithin: asksToMove(&r)
        case .answer, .task, .taskEnds, .cookiesMoved, .kept, .saved, .challenge: break
        }
    }

    // MARK: Going somewhere

    private func begins(_ url: String) -> (UInt32, WKNavigation) {
        let n = Pages.number(), t = WKNavigation()
        t.number = n
        asked[n] = t
        opens()
        turns { $0.asked = (n, url) }
        return (n, t)
    }
    /// As a page reads it: without what leads nowhere
    private static func written(_ u: URL) -> String {
        let s = u.standardized, isBare = ["http", "https"].contains(s.scheme) && s.path.isEmpty && s.query == nil && s.fragment == nil
        return isBare ? s.absoluteString + "/" : s.absoluteString
    }
    @discardableResult open func load(_ r: URLRequest) -> WKNavigation? {
        guard let url = r.url else { return nil }
        let (n, t) = begins(Self.written(url))
        tells(.loads) { o in o.word(n); o.text(url.absoluteString); o.text(r.httpMethod ?? "GET"); o.data([UInt8](r.httpBody ?? Data())); o.fields((r.allHTTPHeaderFields ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value) }) }
        return t
    }
    /// What an app gives as a page is no place of the history, unless it stands for an answer to a request.
    private func show(_ d: [UInt8], _ kind: String, _ url: URL?, stays: Bool = false) -> WKNavigation {
        let at = url.map { $0.absoluteString.isEmpty ? "about:blank" : Self.written($0) } ?? "about:blank", (n, t) = begins(at)
        tells(.shows) { o in o.word(n); o.text(at); o.text(kind); o.data(d); o.flag(stays) }
        return t
    }
    @discardableResult open func load(_ d: Data, mimeType: String, characterEncodingName e: String, baseURL: URL) -> WKNavigation? { show([UInt8](d), e.isEmpty ? mimeType : "\(mimeType); charset=\(e)", baseURL) }
    @discardableResult open func loadHTMLString(_ s: String, baseURL: URL?) -> WKNavigation? { show(Array(s.utf8), "text/html; charset=utf-8", baseURL) }
    @discardableResult open func loadFileURL(_ u: URL, allowingReadAccessTo a: URL) -> WKNavigation? {
        guard u.isFileURL else { NSException(name: .invalidArgumentException, reason: "\(u) is not a file URL", userInfo: nil).raise(); return nil }
        guard a.isFileURL else { NSException(name: .invalidArgumentException, reason: "\(a) is not a file URL", userInfo: nil).raise(); return nil }
        return load(URLRequest(url: u))
    }
    @discardableResult open func loadFileRequest(_ r: URLRequest, allowingReadAccessTo a: URL) -> WKNavigation { loadFileURL(r.url!, allowingReadAccessTo: a)! }
    @discardableResult open func loadSimulatedRequest(_ r: URLRequest, response: URLResponse, responseData: Data) -> WKNavigation { show([UInt8](responseData), (response.mimeType ?? "text/html") + (response.textEncodingName.map { "; charset=" + $0 } ?? ""), r.url, stays: true) }
    @discardableResult open func loadSimulatedRequest(_ r: URLRequest, responseHTML: String) -> WKNavigation { show(Array(responseHTML.utf8), "text/html; charset=utf-8", r.url, stays: true) }
    @discardableResult open func reload() -> WKNavigation? {
        guard !stand.url.isEmpty else { return nil }
        let (n, t) = begins(stand.url)
        tells(.reloads) { $0.word(n) }
        return t
    }
    @discardableResult open func reloadFromOrigin() -> WKNavigation? { reload() }
    @discardableResult open func goBack() -> WKNavigation? { goes(-1) }
    @discardableResult open func goForward() -> WKNavigation? { goes(1) }
    @discardableResult open func go(to i: WKBackForwardListItem) -> WKNavigation? { backForwardList.way(to: i).flatMap { goes($0) } }
    private func goes(_ by: Int) -> WKNavigation? {
        guard by != 0, let to = backForwardList.item(at: by) else { return nil }
        let (n, t) = begins(to.url.absoluteString)
        tells(.goes) { o in o.word(n); o.word(UInt32(bitPattern: Int32(by))) }
        return t
    }
    /// Where the view has been, how far down and with what state of the page's own, as bytes that an app may write to a file
    open var interactionState: Any? {
        get {
            guard isOpen else { return Data(Self.kept + [UInt8](repeating: 0, count: 8)) }
            let n = Pages.number()
            guard var r = Pages.ask({ var o = Note(.keeps, id); o.word(n); return o }(), n) else { return nil }
            return Data(Self.kept + r.rest())
        }
        set {
            guard let d = newValue as? Data, d.starts(with: Self.kept) else { return }
            let places = [UInt8](d.dropFirst(Self.kept.count))
            var r = Reader(places)
            let list = WKBackForwardList()
            list.recalls(&r)
            guard let to = list.currentItem else { return }
            r = Reader(places)
            backForwardList.recalls(&r)
            let (n, _) = begins(to.url.absoluteString)
            turns { ($0.back, $0.forward) = (backForwardList.backItem != nil, backForwardList.forwardItem != nil) }
            tells(.recalls) { o in o.word(n); o.adds(bytes: places) }
        }
    }
    private static let kept = Array("blinkrun places 1\n".utf8)
    open func stopLoading() { if isOpen { tells(.stops) { _ in } } }

    private func decides(_ r: inout Reader) {
        let question = r.word(), id = r.word(), cause = r.byte(), frame = r.word(), from = r.word(), isWindow = r.flag(), isFile = r.flag(), url = r.text()
        var q = URLRequest(url: URL(string: url) ?? URL(string: "about:blank")!)
        q.httpMethod = r.text()
        let body = r.data()
        if !body.isEmpty { q.httpBody = Data(body) }
        for (k, v) in r.fields() { q.setValue(v, forHTTPHeaderField: k) }
        q.mainDocumentURL = frame == 1 ? q.url : URL(string: stand.url)
        let isOurs = frame == 1 && !isWindow && stand.asked != nil && trips[id]?.number == stand.asked!.number, to = self.frame(frame, frame == 1 ? nil : frames[frame]?.url?.absoluteString ?? "")
        if frame == 1, !isOurs, !isWindow { trip(id).number = 0; turns { $0.coming = url } }
        if !isWindow { frames[frame] = q }
        let a = WKNavigationAction(from == 0 || from == frame ? to : self.frame(from), isWindow ? nil : to, Self.types[Int(cause)], q, isFile)
        if isWindow { wished = a }
        func say(_ p: WKNavigationActionPolicy, _ how: WKWebpagePreferences) {
            let stays = p == .allow && frame == 1 && !configuration.lets(q.url), p = stays ? .cancel : p
            if p != .allow, isOurs { turns { $0.asked = nil } }
            if p == .allow, frame == 1, configuration.bars(q.url) != isBarred { isBarred.toggle(); scripts(); listens() }
            if how.isLockdownModeEnabled { unready("web pages in Lockdown Mode (`isLockdownModeEnabled`)") as Void }
            let isDesktop = frame == 1 && (how.preferredContentMode == .desktop || how.preferredContentMode == .recommended && !WKWebViewConfiguration.hasSmallScreen)
            if isDesktop { trips[id]?.effectiveContentMode = .desktop }
            let saved = p == .download ? WKDownload(q, a.sourceFrame, self, byUser: cause == 1 || cause == 2) : nil
            var n = Note(.decides, 0)
            n.word(question)
            n.byte(saved != nil ? 2 : p != .allow ? 0 : 1)
            if let saved { n.word(saved.number) } else if p == .allow {
                // As `Manner.of` of secure.kova reads it
                n.byte(frame != 1 ? 0 : (how.allowsContentJavaScript ? 0 : 1) | (isDesktop ? 2 : 0) | (isDesktop && WKWebViewConfiguration.hasSmallScreen ? 4 : 0) | UInt8(how.preferredHTTPSNavigationPolicy.rawValue) * 8)
            }
            Pages.tell(n)
            if let saved { navigationDelegate?.webView(self, navigationAction: a, didBecome: saved) }
            if stays { navigationDelegate?.webView(self, didFailProvisionalNavigation: trips.removeValue(forKey: id) ?? WKNavigation(), withError: WKError(.navigationAppBoundDomain)) }
        }
        let usual = configuration.defaultWebpagePreferences.copied
        guard let d = navigationDelegate else { return say(isFile ? .download : .allow, usual) }
        let owed = Owed<(WKNavigationActionPolicy, WKWebpagePreferences)>("webView:decidePolicyForNavigationAction:decisionHandler:", d) { say($0.0, $0.1) }
        d.webView(self, decidePolicyFor: a, preferences: usual) { p, c in owed.say((p, c)) }
    }
    /// Another place of the page that is there: it stands still until the app has said whether it may go.
    private func asksToMove(_ r: inout Reader) {
        let frame = r.word(), cause = r.byte(), to = self.frame(frame)
        var q = URLRequest(url: URL(string: r.text()) ?? URL(string: "about:blank")!)
        q.mainDocumentURL = frame == 1 ? q.url : URL(string: stand.url)
        func say(_ p: WKNavigationActionPolicy) { Pages.answer([p == .allow ? 1 : 0]) }
        guard let d = navigationDelegate else { return say(.allow) }
        let owed = Owed<WKNavigationActionPolicy>("webView:decidePolicyForNavigationAction:decisionHandler:", d, say)
        d.webView(self, decidePolicyFor: WKNavigationAction(to, to, Self.types[Int(cause)], q, false), preferences: configuration.defaultWebpagePreferences.copied) { p, _ in owed.say(p) }
    }
    private func shows(_ r: inout Reader) {
        let question = r.word(), frame = r.word(), (answer, _) = r.answer(), can = r.flag()
        let a = WKNavigationResponse(frame == 1, answer, can)
        if frame == 1 { hasAnswer = true }
        func say(_ p: WKNavigationResponsePolicy) {
            let saved = p == .download ? WKDownload(frames[frame] ?? answer.url.map { URLRequest(url: $0) }, self.frame(frame), self, byUser: false) : nil
            var n = Note(.decides, 0)
            n.word(question)
            n.byte(saved != nil ? 2 : p == .allow ? 1 : 0)
            if let saved { n.word(saved.number) }
            Pages.tell(n)
            if let saved { navigationDelegate?.webView(self, navigationResponse: a, didBecome: saved) }
        }
        guard let d = navigationDelegate else { return say(can ? .allow : .cancel) }
        let owed = Owed<WKNavigationResponsePolicy>("webView:decidePolicyForNavigationResponse:decisionHandler:", d, say)
        d.webView(self, decidePolicyFor: a) { owed.say($0) }
    }

    // MARK: Words of the page to the person

    /// The page stands still until there is an answer.
    private func asks(_ r: inout Reader) {
        let kind = r.byte(), text = r.text(), given = r.text()
        func say(_ yes: Bool, _ words: String = "") { var n = Note(); n.flag(yes); n.text(words); Pages.answer(n.bytes) }
        guard let d = uiDelegate else { return say(kind == 0) }
        switch kind {
        case 0: let o = Owed<Void>("webView:runJavaScriptAlertPanelWithMessage:initiatedByFrame:completionHandler:", d) { say(true) }; d.webView(self, runJavaScriptAlertPanelWithMessage: text, initiatedByFrame: frame(1)) { o.say(()) }
        case 1: let o = Owed<Bool>("webView:runJavaScriptConfirmPanelWithMessage:initiatedByFrame:completionHandler:", d) { say($0) }; d.webView(self, runJavaScriptConfirmPanelWithMessage: text, initiatedByFrame: frame(1)) { o.say($0) }
        default: let o = Owed<String?>("webView:runJavaScriptTextInputPanelWithPrompt:defaultText:initiatedByFrame:completionHandler:", d) { say($0 != nil, $0 ?? "") }; d.webView(self, runJavaScriptTextInputPanelWithPrompt: text, defaultText: given, initiatedByFrame: frame(1)) { o.say($0) }
        }
    }
    private static let types: [WKNavigationType] = [.other, .linkActivated, .formSubmitted, .backForward, .reload]
    /// The last link or form that wanted a window, which comes next if it may
    private var wished: WKNavigationAction?
    /// The page stands still until the app has made a view for its window, or none.
    private func opensAnother(_ r: inout Reader) {
        let from = frame(r.word()), tab = r.word(), cause = r.byte(), url = r.text(), f = WKWindowFeatures(r.text())
        let c = configuration.copy() as! WKWebViewConfiguration
        c.window = tab
        let a = cause == 0 ? nil : wished
        wished = nil
        var n = Note()
        if let w = uiDelegate?.webView(self, createWebViewWith: c, for: a ?? WKNavigationAction(from, nil, .other, URLRequest(url: URL(string: url) ?? .nothing), false), windowFeatures: f) {
            if w.configuration.window != tab { NSException(name: .internalInconsistencyException, reason: "Returned WKWebView was not created with the given configuration.", userInfo: nil).raise() }
            w.opens()
            n.flag(true)
            n.adds(w.ways)
        } else { n.flag(false) }
        Pages.answer(n.bytes)
    }

    // MARK: Scripts

    /// What an app wants to be a link though the page has it as text only: nobody finds and makes them yet, so a page that has some says so.
    private func detects() {
        let t = configuration.dataDetectorTypes, all = (t.contains(.link) ? [#"(https?://|www\.)\w|\w@\w+\.\w"#] : []) + (t.contains(.phoneNumber) ? [#"(^|[^\d.])(\+\d{1,3}[ .-]?)?\(?\d{3}\)?[ .-]\d{3}[ .-]\d{4}(?!\d)"#] : [])
        guard !all.isEmpty, let way = String(data: try! JSONEncoder().encode(all.joined(separator: "|")), encoding: .utf8) else { return }
        runs("(() => { const all = document.createTreeWalker(document, 4), way = new RegExp(\(way)); while (all.nextNode()) { const t = all.currentNode; if (way.test(t.data) && !t.parentElement?.closest('a, script, style, textarea, noscript')) return t.data.trim() } return null })()", nil, nil, .defaultClient) { r in
            if case .success(let s as String) = r { unready("a link of its own for \"\(s)\" in a web page (`dataDetectorTypes`)") as Void }
        }
    }
    private var calls: [UInt32: (Result<Any?, any Error>) -> Void] = [:]
    private func runs(_ s: String, _ arguments: [String: Any]?, _ f: WKFrameInfo?, _ w: WKContentWorld, _ done: @escaping (Result<Any?, any Error>) -> Void) {
        if isBarred { return done(.failure(WKError(.javaScriptAppBoundDomain))) }
        var given = Note()
        if let arguments {
            given.word(UInt32(arguments.count))
            for (k, v) in arguments.sorted(by: { $0.key < $1.key }) {
                given.text(k)
                guard given.value(v) else { return done(.failure(Trouble.script("Function argument values must be one of the following types, or contain only the following types: NSString, NSNumber, NSDate, NSArray, and NSDictionary", 0, 0, ""))) }
            }
        }
        let n = Pages.number()
        calls[n] = done
        opens()
        var o = Note(.runs, id)
        o.word(n); o.word(f?.number ?? 0); o.word(w.id); o.text(s); o.flag(arguments != nil)
        o.adds(given)
        Pages.tell(o)
    }
    private func answers(_ r: inout Reader) {
        guard let done = calls.removeValue(forKey: r.word()) else { return }
        switch r.byte() {
        case 0: done(.success(r.value()))
        case 1: done(.failure(Trouble.script(r.text(), Int(r.word()), Int(r.word()), r.text())))
        case 2: done(.failure(WKError(.javaScriptResultTypeIsUnsupported, "JavaScript execution returned a result of an unsupported type")))
        default: done(.failure(WKError(.webContentProcessTerminated, "The web content process was terminated")))
        }
    }
    private func awaits(_ s: String, _ a: [String: Any]?, _ f: WKFrameInfo?, _ w: WKContentWorld) async throws -> Any? { try await withCheckedThrowingContinuation { c in runs(s, a, f, w) { c.resume(with: $0) } } }
    open func evaluateJavaScript(_ s: String) async throws -> Any? { try await awaits(s, nil, nil, .page) }
    open func evaluateJavaScript(_ s: String, completionHandler: (@MainActor (Any?, (any Error)?) -> Void)? = nil) { runs(s, nil, nil, .page) { r in switch r { case .success(let v): completionHandler?(v, nil); case .failure(let e): completionHandler?(nil, e) } } }
    open func evaluateJavaScript(_ s: String, in f: WKFrameInfo?, in w: WKContentWorld, completionHandler: (@MainActor (Result<Any, any Error>) -> Void)? = nil) { runs(s, nil, f, w) { completionHandler?($0.map { $0 ?? NSNull() }) } }
    open func evaluateJavaScript(_ s: String, in f: WKFrameInfo?, contentWorld w: WKContentWorld) async throws -> Any? { try await awaits(s, nil, f, w) }
    open func callAsyncJavaScript(_ s: String, arguments: [String: Any] = [:], in f: WKFrameInfo? = nil, contentWorld w: WKContentWorld) async throws -> Any? { try await awaits(s, arguments, f, w) }
    open func callAsyncJavaScript(_ s: String, arguments: [String: Any] = [:], in f: WKFrameInfo? = nil, in w: WKContentWorld, completionHandler: (@MainActor (Result<Any, any Error>) -> Void)? = nil) { runs(s, arguments, f, w) { completionHandler?($0.map { $0 ?? NSNull() }) } }
    private func posts(_ r: inout Reader) {
        let number = r.word(), url = r.text(), call = r.word(), world = WKContentWorld.of(r.word()), name = r.text(), from = frame(number, url)
        let body = r.value() ?? NSNull(), c = configuration.userContentController
        guard let to = c.handlers.first(where: { $0.name == name && $0.world === world })?.to else { return }
        let m = WKScriptMessage(body, name, from, world, self)
        if let h = to as? any WKScriptMessageHandler { return h.userContentController(c, didReceive: m) }
        guard let h = to as? any WKScriptMessageHandlerWithReply else { return }
        let owed = Owed<(Any?, String?)>("userContentController:didReceiveScriptMessage:replyHandler:", h) { [weak self] value, trouble in
            var given = Note()
            let trouble = trouble ?? (given.value(value) ? nil : "The reply has a value that a page can't have")
            self?.tells(.replies) { n in n.word(number); n.word(call); n.flag(trouble == nil); if let trouble { n.text(trouble) } else { n.adds(given) } }
        }
        h.userContentController(c, didReceive: m) { owed.say(($0, $1)) }
    }

    // MARK: Pictures and words

    /// What is seen of the view, or a part of it, as wide as it is asked for
    open func takeSnapshot(with c: WKSnapshotConfiguration?, completionHandler done: @escaping @MainActor (UIImage?, (any Error)?) -> Void) {
        let part = c.map { $0.rect.isNull ? bounds : $0.rect } ?? bounds, width = c?.snapshotWidth.map { CGFloat($0.doubleValue) } ?? part.width, k = scroll.zoomScale
        guard part.width > 0, part.height > 0, width > 0 else { return DispatchQueue.main.async { MainActor.assumeIsolated { done(nil, WKError(.unknown, "An unknown error occurred")) } } }
        opens()
        measures()
        let dots = pixels, at = CGRect(x: (part.minX + scroll.bounds.minX) / k, y: (part.minY + scroll.bounds.minY) / k, width: part.width / k, height: part.height / k)
        snaps(at, k * width / part.width * dots, opaque: isOpaque) { done(UIImage(cgImage: $0, scale: dots, orientation: .up), nil) }
    }
    /// The page's own picture at a place, as large as its file says; nobody hears of one that is gone.
    func takes(pictureAt p: CGPoint, _ frame: UInt32, _ done: @escaping (UIImage) -> Void) {
        let n = Pages.later { r in if r.flag() { done(UIImage(cgImage: CGImage(painted: r.word(), width: Int(r.word()), height: Int(r.word())))) } }
        tells(.takesPicture) { o in o.word(n); o.word(frame); o.long(p.x); o.long(p.y) }
    }
    /// A part of the page, in points of its own, with so many dots for each
    func snaps(_ part: CGRect, _ dots: CGFloat, opaque: Bool, _ done: @escaping (CGImage) -> Void) {
        let n = Pages.later { r in done(CGImage(painted: r.word(), width: Int(r.word()), height: Int(r.word()))) }
        tells(.snaps) { o in o.word(n); o.long(part.minX); o.long(part.minY); o.long(part.width); o.long(part.height); o.real(dots * pageZoom); o.flag(opaque) }
    }
    open func takeSnapshot(configuration c: WKSnapshotConfiguration?) async throws -> UIImage { try await withCheckedThrowingContinuation { k in takeSnapshot(with: c) { i, e in if let i { k.resume(returning: i) } else { k.resume(throwing: e!) } } } }
    open func find(_ s: String, configuration c: WKFindConfiguration = .init(), completionHandler done: @escaping @MainActor (WKFindResult) -> Void) {
        let n = Pages.later { r in done(WKFindResult(r.flag())) }
        tells(.finds) { o in o.word(n); o.text(s); o.flag(c.backwards); o.flag(c.caseSensitive); o.flag(c.wraps) }
    }
    open func find(_ s: String, configuration c: WKFindConfiguration = .init()) async throws -> WKFindResult { await withCheckedContinuation { k in find(s, configuration: c) { k.resume(returning: $0) } } }

    override open var part: AskedPart? { AskedPart(.webView, [scroll]) }
    /// What is in the page for who hears it or tests it; nil while it stands still.
    func recites() -> [PagePiece]? {
        guard isOpen else { return [] }
        let number = Pages.number()
        var n = Note(.reads, id)
        n.word(number)
        guard var r = Pages.ask(n, number) else { return nil }
        r.zoom = pageZoom
        return PagePiece.all(&r, in: content)
    }

    // MARK: On paper

    open override func viewPrintFormatter() -> UIViewPrintFormatter { PageOnPaper(self) }
    open func pdf(configuration: WKPDFConfiguration = .init()) async throws -> Data { try await paper(configuration) }
    open func createPDF(configuration: WKPDFConfiguration = .init(), completionHandler: @escaping @MainActor (Result<Data, any Error>) -> Void) { Task { do { completionHandler(.success(try await paper(configuration))) } catch { completionHandler(.failure(error)) } } }
    public class func handlesURLScheme(_ s: String) -> Bool { ["http", "https", "file", "about", "data", "blob", "ftp"].contains(s.lowercased()) }
}

/// The errors of a page, in Apple's words
enum Trouble {
    /// Those that an app gave itself, under the number that they went by
    @MainActor static var given: [UInt32: any Error] = [:]
    @MainActor static func of(_ said: String, _ url: String) -> any Error {
        if said.hasPrefix("app:"), let n = UInt32(said.dropFirst(4)), let e = given.removeValue(forKey: n) { return e }
        if said == "asks for plain" { unready("the question whether a web page may go on without HTTPS (`userMediatedFallbackToHTTP`)") as Void }
        let name = said.prefix { $0 != "\n" }, known = all.first { "net::ERR_" + $0.0 == name || $0.0 == name }
        var more: [String: Any] = [:]
        more[NSURLErrorFailingURLErrorKey] = URL(string: url)
        // Those of WebKit's own say less than those of the network.
        let own: (Int, String)? = ["interrupted": (102, "Frame load interrupted"), "blocked": (104, "The URL was blocked by a content blocker"), "net::ERR_UNSAFE_PORT": (103, "Not allowed to use restricted network port"), "only secure": (305, "Navigation failed because the request was for an HTTP URL with HTTPS-Only enabled")][said]
        if let own {
            more[NSLocalizedDescriptionKey] = own.1
            return NSError(domain: "WebKitErrorDomain", code: own.0, userInfo: more)
        }
        if known?.1 == NSURLErrorCancelled { return NSError(domain: NSURLErrorDomain, code: NSURLErrorCancelled, userInfo: more) }
        more[NSLocalizedDescriptionKey] = known?.2 ?? "unknown error"
        more[NSURLErrorFailingURLStringErrorKey] = url
        return NSError(domain: NSURLErrorDomain, code: known?.1 ?? -1, userInfo: more)
    }
    private static let all: [(String, Int, String)] = [
        ("insecure", -1022, "The resource could not be loaded because the App Transport Security policy requires the use of a secure connection."),
        ("ABORTED", -999, "cancelled"), ("TIMED_OUT", -1001, "The request timed out."), ("CONNECTION_TIMED_OUT", -1001, "The request timed out."), ("UNKNOWN_URL_SCHEME", -1002, "unsupported URL"), ("INVALID_URL", -1000, "bad URL"),
        ("NAME_NOT_RESOLVED", -1003, "A server with the specified hostname could not be found."), ("CONNECTION_REFUSED", -1004, "Could not connect to the server."), ("CONNECTION_RESET", -1005, "The network connection was lost."), ("CONNECTION_CLOSED", -1005, "The network connection was lost."),
        ("EMPTY_RESPONSE", -1005, "The network connection was lost."), ("TOO_MANY_REDIRECTS", -1007, "too many HTTP redirects"), ("INTERNET_DISCONNECTED", -1009, "The Internet connection appears to be offline."), ("FILE_NOT_FOUND", -1100, "The requested URL was not found on this server."), ("ACCESS_DENIED", -1102, "You do not have permission to access the requested resource."),
        ("SSL_PROTOCOL_ERROR", -1200, "An SSL error has occurred and a secure connection to the server cannot be made."), ("CERT_COMMON_NAME_INVALID", -1202, "The certificate for this server is invalid."), ("CERT_AUTHORITY_INVALID", -1202, "The certificate for this server is invalid."), ("CERT_DATE_INVALID", -1202, "The certificate for this server is invalid."),
    ]
    static func script(_ words: String, _ line: Int, _ column: Int, _ url: String) -> any Error {
        var more: [String: Any] = ["WKJavaScriptExceptionMessage": words, "WKJavaScriptExceptionLineNumber": line, "WKJavaScriptExceptionColumnNumber": column]
        more["WKJavaScriptExceptionSourceURL"] = URL(string: url)
        return WKError(.javaScriptExceptionOccurred, "A JavaScript exception occurred", more)
    }
}
extension WKError {
    init(_ c: Code, _ words: String, _ more: [String: Any] = [:]) { self.init(_nsError: NSError(domain: WKErrorDomain, code: c.rawValue, userInfo: more.merging([NSLocalizedDescriptionKey: words]) { a, _ in a })) }
}

/// A word that an app owes. WebKit ends an app that lets go of it unsaid, or says it twice.
final class Owed<T> {
    private let name: String, who: String, to: (T) -> Void
    private var isSaid = false
    init(_ name: String, _ who: AnyObject, _ to: @escaping (T) -> Void) { (self.name, self.who, self.to) = (name, "\(type(of: who))", to) }
    func say(_ x: T) { if isSaid { ends("was called more than once") }; isSaid = true; to(x) }
    private func ends(_ why: String) { NSException(name: .internalInconsistencyException, reason: "Completion handler passed to -[\(who) \(name)] \(why)", userInfo: nil).raise() }
    deinit { if !isSaid { ends("was not called") } }
}

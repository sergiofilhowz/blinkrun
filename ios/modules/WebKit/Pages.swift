@_spi(Modules) import SwiftUI
@_spi(Modules) import UIKit
import Observation

// A page and its view in SwiftUI: a `WKWebView` that nobody sees, and what it says for whoever watches.

@MainActor @Observable public final class WebPage {
    public enum NavigationEvent: Hashable, Sendable { case startedProvisionalNavigation, receivedServerRedirect, committed, finished }
    public enum NavigationError: Error { case failedProvisionalNavigation(any Error), pageClosed, webContentProcessTerminated, invalidURL }
    public enum FullscreenState: Hashable, Sendable { case enteringFullscreen, exitingFullscreen, inFullscreen, notInFullscreen }
    @MainActor public struct Configuration {
        public var websiteDataStore = WKWebsiteDataStore.default(), userContentController = WKUserContentController(), defaultNavigationPreferences = NavigationPreferences(), urlSchemeHandlers: [URLScheme: any URLSchemeHandler] = [:]
        public var applicationNameForUserAgent: String?, limitsNavigationsToAppBoundDomains = false, upgradeKnownHostsToHTTPS = false, suppressesIncrementalRendering = false, allowsInlinePredictions = false, supportsAdaptiveImageGlyph = false, loadsSubresources = true
        public var showsSystemScreenTimeBlockingView = true, mediaPlaybackBehavior = MediaPlaybackBehavior.automatic, dataDetectorTypes: WKDataDetectorTypes = [], ignoresViewportScaleLimits = false, allowsAirPlayForMediaPlayback = true
        public enum MediaPlaybackBehavior: Hashable, Sendable { case automatic, allowsInlinePlayback, alwaysFullscreen }
        public init() {}
        var own: WKWebViewConfiguration {
            let c = WKWebViewConfiguration()
            (c.websiteDataStore, c.userContentController, c.applicationNameForUserAgent, c.limitsNavigationsToAppBoundDomains, c.upgradeKnownHostsToHTTPS, c.suppressesIncrementalRendering) = (websiteDataStore, userContentController, applicationNameForUserAgent, limitsNavigationsToAppBoundDomains, upgradeKnownHostsToHTTPS, suppressesIncrementalRendering)
            (c.supportsAdaptiveImageGlyph, c.showsSystemScreenTimeBlockingView, c.dataDetectorTypes, c.ignoresViewportScaleLimits, c.allowsAirPlayForMediaPlayback) = (supportsAdaptiveImageGlyph, showsSystemScreenTimeBlockingView, dataDetectorTypes, ignoresViewportScaleLimits, allowsAirPlayForMediaPlayback)
            (c.allowsInlinePredictions, c.others) = (allowsInlinePredictions, loadsSubresources ? nil : .others)
            if mediaPlaybackBehavior != .automatic { c.allowsInlineMediaPlayback = mediaPlaybackBehavior == .allowsInlinePlayback }
            c.defaultWebpagePreferences = defaultNavigationPreferences.own
            for (scheme, h) in urlSchemeHandlers { c.setURLSchemeHandler(Answers(h), forURLScheme: scheme.rawValue) }
            return c
        }
    }
    public struct NavigationPreferences: Sendable {
        public enum ContentMode: Hashable, Sendable { case recommended, mobile, desktop }
        public typealias UpgradeToHTTPSPolicy = WKWebpagePreferences.UpgradeToHTTPSPolicy
        public var preferredContentMode = ContentMode.recommended, preferredHTTPSNavigationPolicy = UpgradeToHTTPSPolicy.keepAsRequested, allowsContentJavaScript = true, isLockdownModeEnabled = false
        public init() {}
        @MainActor var own: WKWebpagePreferences { let p = WKWebpagePreferences(); p.allowsContentJavaScript = allowsContentJavaScript; p.preferredContentMode = preferredContentMode == .mobile ? .mobile : preferredContentMode == .desktop ? .desktop : .recommended; p.isLockdownModeEnabled = isLockdownModeEnabled; p.preferredHTTPSNavigationPolicy = preferredHTTPSNavigationPolicy; return p }
        @MainActor init(_ p: WKWebpagePreferences) { allowsContentJavaScript = p.allowsContentJavaScript; preferredContentMode = p.preferredContentMode == .mobile ? .mobile : p.preferredContentMode == .desktop ? .desktop : .recommended; isLockdownModeEnabled = p.isLockdownModeEnabled; preferredHTTPSNavigationPolicy = p.preferredHTTPSNavigationPolicy }
    }
    @MainActor public struct FrameInfo { public let isMainFrame: Bool, request: URLRequest, securityOrigin: WKSecurityOrigin; let own: WKFrameInfo; init(_ f: WKFrameInfo) { (own, isMainFrame, request, securityOrigin) = (f, f.isMainFrame, f.request, f.securityOrigin) } }
    @MainActor public struct NavigationAction { public let source: FrameInfo, target: FrameInfo?, navigationType: WKNavigationType, request: URLRequest, shouldPerformDownload: Bool }
    @MainActor public struct NavigationResponse { public let isForMainFrame: Bool, response: URLResponse, canShowMimeType: Bool }
    @MainActor public protocol NavigationDeciding {
        mutating func decidePolicy(for action: NavigationAction, preferences: inout NavigationPreferences) async -> WKNavigationActionPolicy
        mutating func decidePolicy(for response: NavigationResponse) async -> WKNavigationResponsePolicy
        mutating func decideAuthenticationChallengeDisposition(for challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
    }
    public enum JavaScriptConfirmResult: Hashable, Sendable { case ok, cancel }
    public enum JavaScriptPromptResult: Hashable, Sendable { case ok(String), cancel }
    public enum FileInputPromptResult: Hashable, Sendable { case selected([URL]), cancel }
    @MainActor public protocol DialogPresenting {
        mutating func handleJavaScriptAlert(message: String, initiatedBy frame: FrameInfo) async
        mutating func handleJavaScriptConfirm(message: String, initiatedBy frame: FrameInfo) async -> JavaScriptConfirmResult
        mutating func handleJavaScriptPrompt(message: String, defaultText: String?, initiatedBy frame: FrameInfo) async -> JavaScriptPromptResult
    }
    /// Where it has been
    @MainActor public struct BackForwardList: Equatable {
        @MainActor public struct Item: @preconcurrency Equatable, Identifiable, Sendable {
            public struct ID: Hashable, Sendable { let own: UInt32 }
            public let id: ID, title: String?, url: URL, initialURL: URL
            let own: WKBackForwardListItem
            init(_ i: WKBackForwardListItem) { (own, id, title, url, initialURL) = (i, ID(own: i.id), i.title, i.url, i.initialURL) }
            public static func == (a: Item, b: Item) -> Bool { a.id == b.id && a.title == b.title && a.url == b.url }
        }
        public private(set) var currentItem: Item?, backList: [Item] = [], forwardList: [Item] = []
        public subscript(_ i: Int) -> Item? { i == 0 ? currentItem : i < 0 ? backList.count + i >= 0 ? backList[backList.count + i] : nil : i <= forwardList.count ? forwardList[i - 1] : nil }
        init() {}
        init(_ l: WKBackForwardList) { (currentItem, backList, forwardList) = (l.currentItem.map(Item.init), l.backList.map(Item.init), l.forwardList.map(Item.init)) }
    }
    /// What a page tells while it goes somewhere
    public struct Navigations: AsyncSequence, Sendable {
        public typealias Element = NavigationEvent
        public typealias Failure = any Error
        let own: AsyncThrowingStream<NavigationEvent, any Error>
        public struct AsyncIterator: AsyncIteratorProtocol { var own: AsyncThrowingStream<NavigationEvent, any Error>.Iterator; public mutating func next() async throws -> NavigationEvent? { try await own.next() } }
        public nonisolated func makeAsyncIterator() -> AsyncIterator { AsyncIterator(own: own.makeAsyncIterator()) }
    }

    public init(configuration: Configuration = Configuration()) { self.configuration = configuration; begins(nil, nil) }
    public init(configuration: Configuration = Configuration(), navigationDecider: some NavigationDeciding) { self.configuration = configuration; begins(navigationDecider, nil) }
    public init(configuration: Configuration = Configuration(), dialogPresenter: some DialogPresenting) { self.configuration = configuration; begins(nil, dialogPresenter) }
    public init(configuration: Configuration = Configuration(), navigationDecider: some NavigationDeciding, dialogPresenter: some DialogPresenting) { self.configuration = configuration; begins(navigationDecider, dialogPresenter) }
    @ObservationIgnored let configuration: Configuration
    @ObservationIgnored private(set) lazy var web = WKWebView(frame: .zero, configuration: configuration.own)
    @ObservationIgnored private var ear: Ear?
    private func begins(_ d: (any NavigationDeciding)?, _ p: (any DialogPresenting)?) {
        let e = Ear(self, d, p)
        ear = e
        web.navigationDelegate = e
        web.uiDelegate = e
        web.keyboardComesByItself = true
        web.whenTurned = { [weak self] in self?.looks() }
    }
    /// What has changed of the view, for whoever watches this
    private func looks() {
        if url != web.url { url = web.url }
        let bars = web.themeColor.map { Color(uiColor: $0) }
        if bars != themeColor { themeColor = bars }
        if title != web.title ?? "" { title = web.title ?? "" }
        if isLoading != web.isLoading { isLoading = web.isLoading }
        if estimatedProgress != web.estimatedProgress { estimatedProgress = web.estimatedProgress }
        let full: FullscreenState = switch web.fullscreenState { case .notInFullscreen: .notInFullscreen; case .enteringFullscreen: .enteringFullscreen; case .inFullscreen: .inFullscreen; case .exitingFullscreen: .exitingFullscreen }
        if full != fullscreenState { fullscreenState = full }
        let l = BackForwardList(web.backForwardList)
        if l != backForwardList { backForwardList = l }
    }
    public private(set) var url: URL?
    public private(set) var title = ""
    public private(set) var isLoading = false
    public private(set) var estimatedProgress = 0.0
    public private(set) var backForwardList = BackForwardList()
    public var hasOnlySecureContent: Bool { url?.scheme == "https" }
    public var serverTrust: SecTrust? { nil }
    public private(set) var themeColor: Color?
    public var isWritingToolsActive: Bool { false }
    public private(set) var fullscreenState = FullscreenState.notInFullscreen
    public var isBlockedByScreenTime: Bool { false }
    public var cameraCaptureState: WKMediaCaptureState { .none }
    public var microphoneCaptureState: WKMediaCaptureState { .none }
    public var customUserAgent: String? { didSet { web.customUserAgent = customUserAgent } }
    public var isInspectable = false
    public var mediaType: String?

    // MARK: Going somewhere

    @ObservationIgnored private var all: [UUID: AsyncThrowingStream<NavigationEvent, any Error>.Continuation] = [:]
    @ObservationIgnored private var ways: [ObjectIdentifier: (WKNavigation, AsyncThrowingStream<NavigationEvent, any Error>.Continuation)] = [:]
    /// Every event of the page, as long as somebody hears and nothing fails
    public var navigations: Navigations {
        let key = UUID(), (s, c) = AsyncThrowingStream.makeStream(of: NavigationEvent.self, throwing: (any Error).self)
        all[key] = c
        c.onTermination = { [weak self] _ in _ = Task { @MainActor in self?.all[key] = nil } }
        return Navigations(own: s)
    }
    /// The events of one way, which ends with it
    private func way(_ n: WKNavigation?) -> Navigations {
        let (s, c) = AsyncThrowingStream.makeStream(of: NavigationEvent.self, throwing: (any Error).self)
        if let n { ways[ObjectIdentifier(n)] = (n, c) } else { c.finish() }
        looks()
        return Navigations(own: s)
    }
    fileprivate func tells(_ n: WKNavigation?, _ e: NavigationEvent) {
        looks()
        for c in all.values { c.yield(e) }
        guard let n, let c = ways[ObjectIdentifier(n)]?.1 else { return }
        c.yield(e)
        if e == .finished { c.finish(); ways[ObjectIdentifier(n)] = nil }
    }
    fileprivate func fails(_ n: WKNavigation?, _ e: NavigationError) {
        looks()
        for c in all.values { c.finish(throwing: e) }
        all = [:]
        if let n { ways.removeValue(forKey: ObjectIdentifier(n))?.1.finish(throwing: e) } else { for w in ways.values { w.1.finish(throwing: e) }; ways = [:] }
    }
    @discardableResult public func load(_ r: URLRequest) -> Navigations { way(web.load(r)) }
    @discardableResult public func load(_ u: URL?) -> Navigations { u.map { way(web.load(URLRequest(url: $0))) } ?? Navigations(own: AsyncThrowingStream { $0.finish(throwing: NavigationError.invalidURL) }) }
    @discardableResult public func load(_ d: Data, mimeType: String, characterEncoding: String.Encoding, baseURL: URL) -> Navigations {
        way(web.load(d, mimeType: mimeType, characterEncodingName: characterEncoding.nameOnTheWeb, baseURL: baseURL))
    }
    @discardableResult public func load(html: String, baseURL: URL = URL(string: "about:blank")!) -> Navigations { way(web.loadHTMLString(html, baseURL: baseURL)) }
    @discardableResult public func load(simulatedRequest r: URLRequest, response: URLResponse, responseData: Data) -> Navigations { way(web.loadSimulatedRequest(r, response: response, responseData: responseData)) }
    @discardableResult public func load(simulatedRequest r: URLRequest, responseHTML: String) -> Navigations { way(web.loadSimulatedRequest(r, responseHTML: responseHTML)) }
    @discardableResult public func load(_ i: BackForwardList.Item) -> Navigations { way(web.go(to: i.own)) }
    @discardableResult public func reload(fromOrigin: Bool = false) -> Navigations { way(fromOrigin ? web.reloadFromOrigin() : web.reload()) }
    public func stopLoading() { web.stopLoading() }
    @discardableResult public func callJavaScript(_ body: String, arguments: [String: Any] = [:], in f: FrameInfo? = nil, contentWorld: WKContentWorld? = nil) async throws -> sending Any? { try await web.callAsyncJavaScript(body, arguments: arguments, in: f?.own, contentWorld: contentWorld ?? .page) }
    public func setCameraCaptureState(_ s: WKMediaCaptureState) async {}
    public func setMicrophoneCaptureState(_ s: WKMediaCaptureState) async {}
    public func pauseAllMediaPlayback() async { await web.pauseAllMediaPlayback() }
    public func setAllMediaPlaybackSuspended(_ on: Bool) async { await web.setAllMediaPlaybackSuspended(on) }
    public func closeAllMediaPresentations() async { await web.closeAllMediaPresentations() }
    public func mediaPlaybackState() async -> WKMediaPlaybackState { await web.requestMediaPlaybackState() }
}
extension WebPage.NavigationDeciding {
    public mutating func decidePolicy(for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy { .allow }
    public mutating func decidePolicy(for response: WebPage.NavigationResponse) async -> WKNavigationResponsePolicy { .allow }
    public mutating func decideAuthenticationChallengeDisposition(for challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { (.performDefaultHandling, nil) }
}
extension WebPage.DialogPresenting {
    public mutating func handleJavaScriptAlert(message: String, initiatedBy frame: WebPage.FrameInfo) async {}
    public mutating func handleJavaScriptConfirm(message: String, initiatedBy frame: WebPage.FrameInfo) async -> WebPage.JavaScriptConfirmResult { .cancel }
    public mutating func handleJavaScriptPrompt(message: String, defaultText: String?, initiatedBy frame: WebPage.FrameInfo) async -> WebPage.JavaScriptPromptResult { .cancel }
}
@_foreign public enum WKMediaCaptureState: Int, Sendable { case none, active, muted }
public struct URLScheme: Hashable, Sendable {
    public let rawValue: String
    /// The schemes that WebKit knows itself are no app's.
    public init?(_ s: String) { guard let c = s.first, c.isASCII, c.isLetter, s.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "+-.".contains($0)) }), !["http", "https", "file", "about", "data", "blob", "ftp", "javascript"].contains(s.lowercased()) else { return nil }; rawValue = s }
}
public enum URLSchemeTaskResult: Sendable { case response(URLResponse), data(Data) }
public protocol URLSchemeHandler { associatedtype TaskSequence: AsyncSequence where TaskSequence.Element == URLSchemeTaskResult; func reply(for request: URLRequest) -> TaskSequence }

extension String.Encoding {
    fileprivate var nameOnTheWeb: String {
        switch self {
        case .utf8: "utf-8"; case .ascii: "us-ascii"; case .isoLatin1: "iso-8859-1"; case .isoLatin2: "iso-8859-2"; case .macOSRoman: "macintosh"; case .japaneseEUC: "euc-jp"; case .shiftJIS: "shift_jis"; case .iso2022JP: "iso-2022-jp"
        case .utf16, .unicode, .utf16LittleEndian: "utf-16le"; case .utf16BigEndian: "utf-16be"; case .windowsCP1250: "windows-1250"; case .windowsCP1251: "windows-1251"; case .windowsCP1252: "windows-1252"; case .windowsCP1253: "windows-1253"; case .windowsCP1254: "windows-1254"
        default: unready("a web page in the encoding \(rawValue)")
        }
    }
}
/// The view's delegate, which asks those that the page was made with
private final class Ear: NSObject, WKNavigationDelegate, WKUIDelegate {
    weak var page: WebPage?
    var decider: (any WebPage.NavigationDeciding)?, presenter: (any WebPage.DialogPresenting)?
    init(_ p: WebPage, _ d: (any WebPage.NavigationDeciding)?, _ s: (any WebPage.DialogPresenting)?) { (page, decider, presenter) = (p, d, s) }
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, preferences p: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) {
        guard var d = decider else { return (.allow, p) }
        var mine = WebPage.NavigationPreferences(p)
        let policy = await d.decidePolicy(for: WebPage.NavigationAction(source: WebPage.FrameInfo(a.sourceFrame), target: a.targetFrame.map { WebPage.FrameInfo($0) }, navigationType: a.navigationType, request: a.request, shouldPerformDownload: a.shouldPerformDownload), preferences: &mine)
        decider = d
        return (policy, mine.own)
    }
    func webView(_ w: WKWebView, decidePolicyFor r: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        guard var d = decider else { return r.canShowMIMEType ? .allow : .cancel }
        let policy = await d.decidePolicy(for: WebPage.NavigationResponse(isForMainFrame: r.isForMainFrame, response: r.response, canShowMimeType: r.canShowMIMEType))
        decider = d
        return policy
    }
    func webView(_ w: WKWebView, didStartProvisionalNavigation n: WKNavigation!) { page?.tells(n, .startedProvisionalNavigation) }
    func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation n: WKNavigation!) { page?.tells(n, .receivedServerRedirect) }
    func webView(_ w: WKWebView, didCommit n: WKNavigation!) { page?.tells(n, .committed) }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { page?.tells(n, .finished) }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { page?.fails(n, .failedProvisionalNavigation(e)) }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: any Error) { page?.fails(n, .failedProvisionalNavigation(e)) }
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { page?.fails(nil, .webContentProcessTerminated) }
    func webViewDidClose(_ w: WKWebView) { page?.fails(nil, .pageClosed) }
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo) async { guard var p = presenter else { return }; await p.handleJavaScriptAlert(message: m, initiatedBy: WebPage.FrameInfo(f)); presenter = p }
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo) async -> Bool { guard var p = presenter else { return false }; let a = await p.handleJavaScriptConfirm(message: m, initiatedBy: WebPage.FrameInfo(f)); presenter = p; return a == .ok }
    func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt m: String, defaultText t: String?, initiatedByFrame f: WKFrameInfo) async -> String? {
        guard var p = presenter else { return nil }
        let a = await p.handleJavaScriptPrompt(message: m, defaultText: t, initiatedBy: WebPage.FrameInfo(f))
        presenter = p
        if case .ok(let s) = a { return s }
        return nil
    }
}
/// A handler of SwiftUI's kind, in a task of its own for each request
private final class Answers: NSObject, WKURLSchemeHandler {
    let to: any URLSchemeHandler
    private var under: [ObjectIdentifier: Task<Void, Never>] = [:]
    init(_ h: any URLSchemeHandler) { to = h }
    func webView(_ w: WKWebView, start t: any WKURLSchemeTask) { under[ObjectIdentifier(t)] = Task { await self.answers(self.to, t) } }
    func webView(_ w: WKWebView, stop t: any WKURLSchemeTask) { under.removeValue(forKey: ObjectIdentifier(t))?.cancel() }
    private func answers<H: URLSchemeHandler>(_ h: H, _ t: any WKURLSchemeTask) async {
        do {
            for try await r in h.reply(for: t.request) {
                if Task.isCancelled { return }
                switch r { case .response(let r): t.didReceive(r); case .data(let d): t.didReceive(d) }
            }
            if !Task.isCancelled { t.didFinish() }
        } catch { if !Task.isCancelled { t.didFailWithError(error) } }
        under[ObjectIdentifier(t)] = nil
    }
}

/// How a page is used, as the modifiers say it
struct WebViewRules: EnvironmentKey {
    static var defaultValue: WebViewRules { WebViewRules() }
    var goesBack: Bool?, zooms: Bool?, previews: Bool?, fills: Bool?, hasGround = true, selects = true, spot: Binding<ScrollPosition>?, watches: [(ScrollGeometry) -> Void] = []
}
extension EnvironmentValues { var webViewRules: WebViewRules { get { self[WebViewRules.self] } set { self[WebViewRules.self] = newValue } } }

/// Shows a page, or the address that it is given.
public struct WebView: View {
    private let page: WebPage?, url: URL?
    @State private var own = WebPageOfAView()
    public init(_ page: WebPage) { (self.page, url) = (page, nil) }
    public init(url: URL?) { (page, self.url) = (nil, url) }
    public var body: some View {
        if let page { Held(page: page) } else { Held(page: own.page).onChange(of: url, initial: true) { _, u in if let u { own.page.load(u) } } }
    }
    /// Made with the first look at it, not with each value of the view
    @MainActor final class WebPageOfAView { lazy var page = WebPage() }
    private struct Held: UIViewRepresentable {
        let page: WebPage
        final class Watch { var spot: ScrollPosition?, waits = false, seen: NSKeyValueObservation?, more: NSKeyValueObservation?, watches: [(ScrollGeometry) -> Void] = [] }
        func makeCoordinator() -> Watch { Watch() }
        func makeUIView(context c: Context) -> WKWebView {
            let w = c.coordinator, v = page.web
            func tells(_ s: UIScrollView) {
                let i = s.adjustedContentInset, g = ScrollGeometry(contentOffset: s.contentOffset, contentSize: s.contentSize, contentInsets: EdgeInsets(top: i.top, leading: i.left, bottom: i.bottom, trailing: i.right), containerSize: s.bounds.size)
                for f in w.watches { f(g) }
            }
            w.seen = v.scrollView.observe(\.contentOffset) { s, _ in MainActor.assumeIsolated { tells(s) } }
            w.more = v.scrollView.observe(\.contentSize) { [weak w] s, _ in MainActor.assumeIsolated { if let w, w.waits, let p = w.spot { w.waits = !goes(s, p, false) }; tells(s) } }
            return v
        }
        func updateUIView(_ v: WKWebView, context c: Context) {
            let r = c.environment.webViewRules, s = v.scrollView, w = c.coordinator
            w.watches = r.watches
            v.allowsBackForwardNavigationGestures = r.goesBack ?? true
            v.allowsLinkPreview = r.previews ?? true
            v.allowsChoice = r.selects
            if let f = r.fills, f != v.configuration.preferences.isElementFullscreenEnabled { v.configuration.preferences.isElementFullscreenEnabled = f }
            v.isFindInteractionEnabled = c.environment.canFind
            c.environment.finds(with: v.findInteraction) { [weak v] in v?.window != nil }
            s.isScrollEnabled = c.environment.isScrollEnabled
            s.pinchGestureRecognizer?.isEnabled = r.zooms ?? true
            if v.isOpaque != r.hasGround { v.isOpaque = r.hasGround; if !r.hasGround { v.backgroundColor = .clear } }
            guard let spot = r.spot?.wrappedValue, spot != w.spot else { return }
            w.spot = spot
            w.waits = !goes(s, spot, c.transaction.animation != nil)
        }
        /// False as long as there is no page yet that could go there
        private func goes(_ s: UIScrollView, _ spot: ScrollPosition, _ animated: Bool) -> Bool {
            guard s.contentSize.height > 0, s.window != nil else { return false }
            let i = s.adjustedContentInset, b = s.bounds.size, far = CGPoint(x: max(-i.left, s.contentSize.width + i.right - b.width), y: max(-i.top, s.contentSize.height + i.bottom - b.height))
            var to = s.contentOffset
            if let p = spot.goal(from: CGPoint(x: to.x + i.left, y: to.y + i.top)) { to = CGPoint(x: p.x - i.left, y: p.y - i.top) }
            switch spot.edge { case .top?: to.y = -i.top; case .bottom?: to.y = far.y; case .leading?: to.x = -i.left; case .trailing?: to.x = far.x; default: break }
            s.setContentOffset(to, animated: animated)
            return true
        }
    }
}
extension WebView {
    public struct BackForwardNavigationGesturesBehavior: Sendable { let on: Bool?; public static let automatic = Self(on: nil), enabled = Self(on: true), disabled = Self(on: false) }
    public struct MagnificationGesturesBehavior: Sendable { let on: Bool?; public static let automatic = Self(on: nil), enabled = Self(on: true), disabled = Self(on: false) }
    public struct LinkPreviewBehavior: Sendable { let on: Bool?; public static let automatic = Self(on: nil), enabled = Self(on: true), disabled = Self(on: false) }
    public struct ElementFullscreenBehavior: Sendable { let on: Bool?; public static let automatic = Self(on: nil), enabled = Self(on: true), disabled = Self(on: false) }
    public struct ActivatedElementInfo: Hashable, Sendable { public let linkURL: URL? }
}
extension View {
    private nonisolated func webViews(_ change: @escaping (inout WebViewRules) -> Void) -> some View { transformEnvironment(\.webViewRules) { change(&$0) } }
    public nonisolated func webViewBackForwardNavigationGestures(_ b: WebView.BackForwardNavigationGesturesBehavior) -> some View { webViews { $0.goesBack = b.on } }
    public nonisolated func webViewMagnificationGestures(_ b: WebView.MagnificationGesturesBehavior) -> some View { webViews { $0.zooms = b.on } }
    public nonisolated func webViewLinkPreviews(_ b: WebView.LinkPreviewBehavior) -> some View { webViews { $0.previews = b.on } }
    public nonisolated func webViewElementFullscreenBehavior(_ b: WebView.ElementFullscreenBehavior) -> some View { webViews { $0.fills = b.on } }
    public nonisolated func webViewTextSelection<S: TextSelectability>(_ s: S) -> some View { webViews { $0.selects = S.allowsSelection } }
    public nonisolated func webViewContentBackground(_ v: Visibility) -> some View { webViews { $0.hasGround = v != .hidden } }
    public nonisolated func webViewScrollPosition(_ p: Binding<ScrollPosition>) -> some View { webViews { $0.spot = p } }
    public nonisolated func webViewOnScrollGeometryChange<T: Hashable>(for t: T.Type, of f: @escaping (ScrollGeometry) -> T, action: @escaping (T, T) -> Void) -> some View { modifier(WebViewWatch(of: f, action: action)) }
    public nonisolated func webViewContextMenu<M: View>(@ViewBuilder menu: @MainActor @escaping (WebView.ActivatedElementInfo) -> M) -> some View { unready("an own menu for what a finger holds in a WebView") as Self }
}
private struct WebViewWatch<T: Hashable>: ViewModifier {
    let of: (ScrollGeometry) -> T, action: (T, T) -> Void
    final class Last { var value: T? }
    @State private var last = Last()
    func body(content: Content) -> some View { content.transformEnvironment(\.webViewRules) { r in r.watches.append { g in let new = of(g), old = last.value; last.value = new; if let old, old != new { action(old, new) } } } }
}

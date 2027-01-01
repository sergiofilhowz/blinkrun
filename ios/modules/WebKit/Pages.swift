import SwiftUI
import Observation

// A page and its view in SwiftUI. As with `WKWebView` no page runs here: one that is empty is an empty view, and the first load says so.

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
    }
    public struct NavigationPreferences: Sendable {
        public enum ContentMode: Hashable, Sendable { case recommended, mobile, desktop }
        public enum UpgradeToHTTPSPolicy: Hashable, Sendable { case keepAsRequested, automaticFallbackToHTTP, userMediatedFallbackToHTTP, errorOnFailure }
        public var preferredContentMode = ContentMode.recommended, preferredHTTPSNavigationPolicy = UpgradeToHTTPSPolicy.keepAsRequested, allowsContentJavaScript = true, isLockdownModeEnabled = false
        public init() {}
    }
    @MainActor public struct FrameInfo { public let isMainFrame: Bool, request: URLRequest, securityOrigin: WKSecurityOrigin }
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
    /// Where it has been. Nowhere yet
    @MainActor public struct BackForwardList: Equatable {
        public struct Item: Equatable, Identifiable, Sendable { public struct ID: Hashable, Sendable { let own = UUID() }; public let id = ID(), title: String?, url: URL, initialURL: URL }
        public var currentItem: Item? { nil }
        public var backList: [Item] { [] }
        public var forwardList: [Item] { [] }
        public subscript(_ i: Int) -> Item? { nil }
    }
    /// What a page tells while it goes somewhere
    public struct Navigations: AsyncSequence, Sendable {
        public typealias Element = NavigationEvent
        public typealias Failure = any Error
        let own: AsyncThrowingStream<NavigationEvent, any Error>
        public struct AsyncIterator: AsyncIteratorProtocol { var own: AsyncThrowingStream<NavigationEvent, any Error>.Iterator; public mutating func next() async throws -> NavigationEvent? { try await own.next() } }
        public nonisolated func makeAsyncIterator() -> AsyncIterator { AsyncIterator(own: own.makeAsyncIterator()) }
    }

    public init(configuration: Configuration = Configuration()) { self.configuration = configuration }
    public convenience init(configuration: Configuration = Configuration(), navigationDecider: some NavigationDeciding) { self.init(configuration: configuration) }
    public convenience init(configuration: Configuration = Configuration(), dialogPresenter: some DialogPresenting) { self.init(configuration: configuration) }
    public convenience init(configuration: Configuration = Configuration(), navigationDecider: some NavigationDeciding, dialogPresenter: some DialogPresenting) { self.init(configuration: configuration) }
    @ObservationIgnored let configuration: Configuration
    public var url: URL? { nil }
    public var title: String { "" }
    public var isLoading: Bool { false }
    public var estimatedProgress: Double { 0 }
    public var hasOnlySecureContent: Bool { false }
    public var serverTrust: SecTrust? { nil }
    public var themeColor: Color? { nil }
    public var isWritingToolsActive: Bool { false }
    public var fullscreenState: FullscreenState { .notInFullscreen }
    public var isBlockedByScreenTime: Bool { false }
    public var cameraCaptureState: WKMediaCaptureState { .none }
    public var microphoneCaptureState: WKMediaCaptureState { .none }
    public var backForwardList: BackForwardList { BackForwardList() }
    public var customUserAgent: String?
    public var isInspectable = false
    public var mediaType: String?
    /// Every event of the page, as long as somebody hears. A page that goes nowhere has none.
    public var navigations: Navigations { Navigations(own: AsyncThrowingStream { _ in }) }
    @discardableResult public func load(_ r: URLRequest) -> Navigations { unready("showing a web page") }
    @discardableResult public func load(_ u: URL?) -> Navigations { unready("showing a web page") }
    @discardableResult public func load(_ d: Data, mimeType: String, characterEncoding: String.Encoding, baseURL: URL) -> Navigations { unready("showing a web page") }
    @discardableResult public func load(html: String, baseURL: URL = URL(string: "about:blank")!) -> Navigations { unready("showing a web page") }
    @discardableResult public func load(simulatedRequest: URLRequest, response: URLResponse, responseData: Data) -> Navigations { unready("showing a web page") }
    @discardableResult public func load(simulatedRequest: URLRequest, responseHTML: String) -> Navigations { unready("showing a web page") }
    @discardableResult public func load(_ i: BackForwardList.Item) -> Navigations { unready("showing a web page") }
    @discardableResult public func reload(fromOrigin: Bool = false) -> Navigations { navigations }
    public func stopLoading() {}
    @discardableResult public func callJavaScript(_ body: String, arguments: [String: Any] = [:], in: FrameInfo? = nil, contentWorld: WKContentWorld? = nil) async throws -> sending Any? { unready("running a page's JavaScript") }
    public func setCameraCaptureState(_ s: WKMediaCaptureState) async {}
    public func setMicrophoneCaptureState(_ s: WKMediaCaptureState) async {}
    public func pauseAllMediaPlayback() async {}
    public func setAllMediaPlaybackSuspended(_ on: Bool) async {}
    public func closeAllMediaPresentations() async {}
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

/// Shows a page, or the address that it is given.
public struct WebView: View {
    private let page: WebPage?, url: URL?
    public init(_ page: WebPage) { (self.page, url) = (page, nil) }
    public init(url: URL?) { (page, self.url) = (nil, url) }
    public var body: some View { Held(url: url) }
    private struct Held: UIViewRepresentable {
        let url: URL?
        func makeUIView(context: Context) -> WKWebView { WKWebView(frame: .zero) }
        func updateUIView(_ v: WKWebView, context: Context) { if let url { v.load(URLRequest(url: url)) } }
    }
}
extension WebView {
    public struct BackForwardNavigationGesturesBehavior: Sendable { public static let automatic = Self(), enabled = Self(), disabled = Self() }
    public struct MagnificationGesturesBehavior: Sendable { public static let automatic = Self(), enabled = Self(), disabled = Self() }
    public struct LinkPreviewBehavior: Sendable { public static let automatic = Self(), enabled = Self(), disabled = Self() }
    public struct ElementFullscreenBehavior: Sendable { public static let automatic = Self(), enabled = Self(), disabled = Self() }
    public struct ActivatedElementInfo: Hashable, Sendable { public let linkURL: URL? }
}
/// How a page is used, once there is one
extension View {
    public nonisolated func webViewBackForwardNavigationGestures(_ b: WebView.BackForwardNavigationGesturesBehavior) -> some View { self }
    public nonisolated func webViewMagnificationGestures(_ b: WebView.MagnificationGesturesBehavior) -> some View { self }
    public nonisolated func webViewLinkPreviews(_ b: WebView.LinkPreviewBehavior) -> some View { self }
    public nonisolated func webViewElementFullscreenBehavior(_ b: WebView.ElementFullscreenBehavior) -> some View { self }
    public nonisolated func webViewTextSelection<S: TextSelectability>(_ s: S) -> some View { self }
    public nonisolated func webViewContentBackground(_ v: Visibility) -> some View { self }
    public nonisolated func webViewScrollPosition(_ p: Binding<ScrollPosition>) -> some View { self }
    public nonisolated func webViewOnScrollGeometryChange<T: Hashable>(for t: T.Type, of f: @escaping (ScrollGeometry) -> T, action: @escaping (T, T) -> Void) -> some View { self }
    public nonisolated func webViewContextMenu<M: View>(@ViewBuilder menu: @MainActor @escaping (WebView.ActivatedElementInfo) -> M) -> some View { self }
}

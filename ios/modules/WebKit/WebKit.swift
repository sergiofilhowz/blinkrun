@_exported import UIKit
@_exported import Network
import UniformTypeIdentifiers

// Web pages. A view keeps its configuration, its delegates and what it was asked to load; no page runs yet, so it says so at the first load.

@MainActor @preconcurrency public final class WKWebViewConfiguration: NSObject {
    public var userContentController = WKUserContentController(), websiteDataStore = WKWebsiteDataStore.default(), preferences = WKPreferences(), defaultWebpagePreferences: WKWebpagePreferences! = WKWebpagePreferences()
    public var allowsInlineMediaPlayback = false, allowsPictureInPictureMediaPlayback = true, allowsAirPlayForMediaPlayback = true, suppressesIncrementalRendering = false, applicationNameForUserAgent: String?, mediaTypesRequiringUserActionForPlayback: WKAudiovisualMediaTypes = [], dataDetectorTypes: WKDataDetectorTypes = [], ignoresViewportScaleLimits = false, limitsNavigationsToAppBoundDomains = false, upgradeKnownHostsToHTTPS = true, supportsAdaptiveImageGlyph = false, writingToolsBehavior = UIWritingToolsBehavior.default, showsSystemScreenTimeBlockingView = true
    private var schemes: [String: any WKURLSchemeHandler] = [:]
    public override init() { super.init() }
    public func setURLSchemeHandler(_ h: (any WKURLSchemeHandler)?, forURLScheme s: String) { schemes[s] = h }
    public func urlSchemeHandler(forURLScheme s: String) -> (any WKURLSchemeHandler)? { schemes[s] }
}
@_foreign public struct WKAudiovisualMediaTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let audio = Self(rawValue: 1), video = Self(rawValue: 2), all = Self(rawValue: .max) }
@_foreign public struct WKDataDetectorTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let phoneNumber = Self(rawValue: 1), link = Self(rawValue: 2), address = Self(rawValue: 4), all = Self(rawValue: .max) }
@MainActor @preconcurrency public final class WKPreferences: NSObject { public var minimumFontSize: CGFloat = 0, javaScriptCanOpenWindowsAutomatically = false, isFraudulentWebsiteWarningEnabled = true, isTextInteractionEnabled = true, isElementFullscreenEnabled = false, isSiteSpecificQuirksModeEnabled = true, shouldPrintBackgrounds = false, inactiveSchedulingPolicy = InactiveSchedulingPolicy.suspend; @_foreign("WKInactiveSchedulingPolicy") public enum InactiveSchedulingPolicy: Int, Sendable { case suspend, throttle, none } }
@MainActor @preconcurrency public final class WKWebpagePreferences: NSObject { @_foreign("WKContentMode") public enum ContentMode: Int, Sendable { case recommended, mobile, desktop }; public var allowsContentJavaScript = true, preferredContentMode = ContentMode.recommended, isLockdownModeEnabled = false }
@MainActor @preconcurrency public protocol WKURLSchemeTask: NSObjectProtocol { var request: URLRequest { get }; func didReceive(_ r: URLResponse); func didReceive(_ d: Data); func didFinish(); func didFailWithError(_ e: any Error) }
@MainActor @preconcurrency public protocol WKURLSchemeHandler: NSObjectProtocol { func webView(_ w: WKWebView, start: any WKURLSchemeTask); func webView(_ w: WKWebView, stop: any WKURLSchemeTask) }

@_foreign public enum WKUserScriptInjectionTime: Int, Sendable { case atDocumentStart, atDocumentEnd }
@MainActor @preconcurrency public final class WKContentWorld: NSObject { public let name: String?; private init(_ n: String?) { name = n }; private static var all: [String: WKContentWorld] = [:]; public static let page = WKContentWorld(nil), defaultClient = WKContentWorld(nil); public static func world(name n: String) -> WKContentWorld { if let w = all[n] { return w }; let w = WKContentWorld(n); all[n] = w; return w } }
@MainActor @preconcurrency public final class WKUserScript: NSObject { public let source: String, injectionTime: WKUserScriptInjectionTime, isForMainFrameOnly: Bool, world: WKContentWorld; public init(source: String, injectionTime: WKUserScriptInjectionTime, forMainFrameOnly: Bool, in w: WKContentWorld) { (self.source, self.injectionTime, isForMainFrameOnly, world) = (source, injectionTime, forMainFrameOnly, w) }; public convenience init(source: String, injectionTime: WKUserScriptInjectionTime, forMainFrameOnly: Bool) { self.init(source: source, injectionTime: injectionTime, forMainFrameOnly: forMainFrameOnly, in: .page) } }
@MainActor @preconcurrency public protocol WKScriptMessageHandler: NSObjectProtocol { func userContentController(_ c: WKUserContentController, didReceive: WKScriptMessage) }
@MainActor @preconcurrency public protocol WKScriptMessageHandlerWithReply: NSObjectProtocol { func userContentController(_ c: WKUserContentController, didReceive: WKScriptMessage) async -> (Any?, String?) }
@MainActor @preconcurrency public final class WKScriptMessage: NSObject { public let body: Any, name: String, frameInfo: WKFrameInfo, world: WKContentWorld; public private(set) weak var webView: WKWebView?; init(_ b: Any, _ n: String, _ f: WKFrameInfo, _ w: WKContentWorld, _ v: WKWebView?) { (body, name, frameInfo, world, webView) = (b, n, f, w, v) } }
@MainActor @preconcurrency public final class WKUserContentController: NSObject {
    public private(set) var userScripts: [WKUserScript] = []
    var handlers: [(name: String, world: WKContentWorld, to: AnyObject)] = [], rules: [WKContentRuleList] = []
    public override init() { super.init() }
    public func addUserScript(_ s: WKUserScript) { userScripts.append(s) }
    public func removeAllUserScripts() { userScripts = [] }
    public func add(_ h: any WKScriptMessageHandler, name: String) { handlers.append((name, .page, h)) }
    public func add(_ h: any WKScriptMessageHandler, contentWorld w: WKContentWorld, name: String) { handlers.append((name, w, h)) }
    public func addScriptMessageHandler(_ h: any WKScriptMessageHandlerWithReply, contentWorld w: WKContentWorld, name: String) { handlers.append((name, w, h)) }
    public func removeScriptMessageHandler(forName n: String) { handlers.removeAll { $0.name == n } }
    public func removeScriptMessageHandler(forName n: String, contentWorld w: WKContentWorld) { handlers.removeAll { $0.name == n && $0.world === w } }
    public func removeAllScriptMessageHandlers() { handlers = [] }
    public func add(_ r: WKContentRuleList) { rules.append(r) }
    public func remove(_ r: WKContentRuleList) { rules.removeAll { $0 === r } }
    public func removeAllContentRuleLists() { rules = [] }
}
@MainActor @preconcurrency public final class WKContentRuleList: NSObject { public let identifier: String; let rules: [Any]; init(_ i: String, _ r: [Any]) { (identifier, rules) = (i, r) } }
public struct WKError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; @_foreign("WKErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = WKError; case unknown = 1, webContentProcessTerminated, webViewInvalidated, javaScriptExceptionOccurred, javaScriptResultTypeIsUnsupported, contentRuleListStoreCompileFailed, contentRuleListStoreLookUpFailed }; public static var errorDomain: String { "WKErrorDomain" } }
public let WKErrorDomain = "WKErrorDomain"
@MainActor @preconcurrency public final class WKContentRuleListStore: NSObject {
    private static let one = WKContentRuleListStore()
    public class func `default`() -> WKContentRuleListStore! { one }
    private var lists: [String: WKContentRuleList] = [:]
    /// The rules are read and kept; there is no page yet for them to act on.
    public func compileContentRuleList(forIdentifier i: String!, encodedContentRuleList s: String!) async throws -> WKContentRuleList? {
        guard let r = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [Any], !r.isEmpty else { throw WKError(.contentRuleListStoreCompileFailed) }
        let made = WKContentRuleList(i, r); lists[i] = made; return made
    }
    public func contentRuleList(forIdentifier i: String!) async throws -> WKContentRuleList? { guard let l = lists[i] else { throw WKError(.contentRuleListStoreLookUpFailed) }; return l }
    public func removeContentRuleList(forIdentifier i: String!) async throws { lists[i] = nil }
}
@MainActor @preconcurrency public final class WKWebsiteDataStore: NSObject {
    private static let one = WKWebsiteDataStore(true)
    public class func `default`() -> WKWebsiteDataStore { one }
    public class func nonPersistent() -> WKWebsiteDataStore { WKWebsiteDataStore(false) }
    private init(_ p: Bool) { isPersistent = p }
    public let isPersistent: Bool
    public var proxyConfigurations: [ProxyConfiguration] = []
    public let httpCookieStore = WKHTTPCookieStore()
    public class func allWebsiteDataTypes() -> Set<String> { ["WKWebsiteDataTypeCookies", "WKWebsiteDataTypeDiskCache", "WKWebsiteDataTypeMemoryCache", "WKWebsiteDataTypeLocalStorage"] }
    public func removeData(ofTypes: Set<String>, modifiedSince: Date) async {}
    public func removeData(ofTypes: Set<String>, modifiedSince: Date, completionHandler done: @escaping @MainActor () -> Void) { DispatchQueue.main.async { MainActor.assumeIsolated { done() } } }
}
@MainActor @preconcurrency public final class WKHTTPCookieStore: NSObject { private var kept: [HTTPCookie] = []; public func allCookies() async -> [HTTPCookie] { kept }; public func setCookie(_ c: HTTPCookie) async { kept.removeAll { $0.name == c.name && $0.domain == c.domain && $0.path == c.path }; kept.append(c) }; public func deleteCookie(_ c: HTTPCookie) async { kept.removeAll { $0 == c } } }

@MainActor @preconcurrency public final class WKNavigation: NSObject {}
@_foreign public enum WKNavigationType: Int, Sendable { case linkActivated, formSubmitted, backForward, reload, formResubmitted, other = -1 }
@_foreign public enum WKNavigationActionPolicy: Int, Sendable { case cancel, allow, download }
@_foreign public enum WKNavigationResponsePolicy: Int, Sendable { case cancel, allow, download }
@_foreign public enum WKPermissionDecision: Int, Sendable { case prompt, grant, deny }
@_foreign public enum WKMediaCaptureType: Int, Sendable { case camera, microphone, cameraAndMicrophone }
@MainActor @preconcurrency public final class WKSecurityOrigin: NSObject { public let `protocol`: String, host: String, port: Int; init(_ u: URL?) { (`protocol`, host, port) = (u?.scheme ?? "", u?.host ?? "", u?.port ?? 0) } }
@MainActor @preconcurrency public final class WKFrameInfo: NSObject { public let isMainFrame: Bool, request: URLRequest, securityOrigin: WKSecurityOrigin; public private(set) weak var webView: WKWebView?; init(_ m: Bool, _ r: URLRequest, _ w: WKWebView?) { (isMainFrame, request, securityOrigin, webView) = (m, r, WKSecurityOrigin(r.url), w) } }
@MainActor @preconcurrency public final class WKNavigationAction: NSObject { public let sourceFrame: WKFrameInfo!, targetFrame: WKFrameInfo?, navigationType: WKNavigationType, request: URLRequest, shouldPerformDownload: Bool; public var modifierFlags: UIKeyModifierFlags = [], buttonNumber = 0; init(_ s: WKFrameInfo, _ t: WKFrameInfo?, _ n: WKNavigationType, _ r: URLRequest, _ d: Bool) { (sourceFrame, targetFrame, navigationType, request, shouldPerformDownload) = (s, t, n, r, d) } }
@MainActor @preconcurrency public final class WKNavigationResponse: NSObject { public let isForMainFrame: Bool, response: URLResponse, canShowMIMEType: Bool; init(_ m: Bool, _ r: URLResponse, _ c: Bool) { (isForMainFrame, response, canShowMIMEType) = (m, r, c) } }
@MainActor @preconcurrency public final class WKDownload: NSObject { public weak var delegate: (any WKDownloadDelegate)?; public private(set) weak var webView: WKWebView?; public func cancel() async -> Data? { nil } }
@MainActor @preconcurrency public protocol WKDownloadDelegate: NSObjectProtocol {}
@MainActor @preconcurrency public protocol WKNavigationDelegate: NSObjectProtocol {
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void)
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationResponse, decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void)
    func webView(_ w: WKWebView, didStartProvisionalNavigation: WKNavigation!)
    func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation: WKNavigation!)
    func webView(_ w: WKWebView, didCommit: WKNavigation!)
    func webView(_ w: WKWebView, didFinish: WKNavigation!)
    func webView(_ w: WKWebView, didFail: WKNavigation!, withError: any Error)
    func webView(_ w: WKWebView, didFailProvisionalNavigation: WKNavigation!, withError: any Error)
    func webViewWebContentProcessDidTerminate(_ w: WKWebView)
}
extension WKNavigationDelegate {
    public func webView(_ w: WKWebView, decidePolicyFor: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) { decisionHandler(.allow) }
    public func webView(_ w: WKWebView, decidePolicyFor: WKNavigationResponse, decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void) { decisionHandler(.allow) }
    public func webView(_ w: WKWebView, didStartProvisionalNavigation: WKNavigation!) {}
    public func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation: WKNavigation!) {}
    public func webView(_ w: WKWebView, didCommit: WKNavigation!) {}
    public func webView(_ w: WKWebView, didFinish: WKNavigation!) {}
    public func webView(_ w: WKWebView, didFail: WKNavigation!, withError: any Error) {}
    public func webView(_ w: WKWebView, didFailProvisionalNavigation: WKNavigation!, withError: any Error) {}
    public func webViewWebContentProcessDidTerminate(_ w: WKWebView) {}
}
@MainActor @preconcurrency public final class WKWindowFeatures: NSObject { public var width: NSNumber?, height: NSNumber? }
@MainActor @preconcurrency public final class WKOpenPanelParameters: NSObject { public let allowsMultipleSelection = false, allowsDirectories = false }
@MainActor @preconcurrency public final class WKContextMenuElementInfo: NSObject { public let linkURL: URL? = nil }
@MainActor @preconcurrency public protocol WKUIDelegate: NSObjectProtocol {
    func webView(_ w: WKWebView, createWebViewWith: WKWebViewConfiguration, for: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView?
    func webViewDidClose(_ w: WKWebView)
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage: String, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor () -> Void)
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage: String, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void)
    func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt: String, defaultText: String?, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor (String?) -> Void)
    func webView(_ w: WKWebView, requestMediaCapturePermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void)
    func webView(_ w: WKWebView, requestDeviceOrientationAndMotionPermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void)
    func webView(_ w: WKWebView, runOpenPanelWith: WKOpenPanelParameters, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor ([URL]?) -> Void)
    func webView(_ w: WKWebView, contextMenuConfigurationForElement: WKContextMenuElementInfo, completionHandler: @escaping @MainActor (UIContextMenuConfiguration?) -> Void)
}
extension WKUIDelegate {
    public func webView(_ w: WKWebView, createWebViewWith: WKWebViewConfiguration, for: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
    public func webViewDidClose(_ w: WKWebView) {}
    public func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage: String, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor () -> Void) { completionHandler() }
    public func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage: String, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void) { completionHandler(false) }
    public func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt: String, defaultText: String?, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor (String?) -> Void) { completionHandler(nil) }
    public func webView(_ w: WKWebView, requestMediaCapturePermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) { decisionHandler(.prompt) }
    public func webView(_ w: WKWebView, requestDeviceOrientationAndMotionPermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) { decisionHandler(.prompt) }
    public func webView(_ w: WKWebView, runOpenPanelWith: WKOpenPanelParameters, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor ([URL]?) -> Void) { completionHandler(nil) }
    public func webView(_ w: WKWebView, contextMenuConfigurationForElement: WKContextMenuElementInfo, completionHandler: @escaping @MainActor (UIContextMenuConfiguration?) -> Void) { completionHandler(nil) }
}
@MainActor @preconcurrency public final class WKBackForwardListItem: NSObject { public let url: URL, initialURL: URL; public var title: String?; init(_ u: URL) { (url, initialURL) = (u, u) } }
@MainActor @preconcurrency public final class WKBackForwardList: NSObject { public private(set) var currentItem: WKBackForwardListItem?, backList: [WKBackForwardListItem] = [], forwardList: [WKBackForwardListItem] = []; public var backItem: WKBackForwardListItem? { backList.last }; public var forwardItem: WKBackForwardListItem? { forwardList.first } }
@MainActor @preconcurrency public final class WKSnapshotConfiguration: NSObject { public var rect = CGRect.null, snapshotWidth: NSNumber?, afterScreenUpdates = true; public override init() { super.init() } }
@MainActor @preconcurrency public final class WKPDFConfiguration: NSObject { public var rect: CGRect?; public override init() { super.init() } }

@MainActor @preconcurrency open class WKWebView: UIView {
    open var interactionState: Any? { get { unready("what a page was at") } set { unready("what a page was at") as Void } }
    public let configuration: WKWebViewConfiguration, scrollView = UIScrollView(), backForwardList = WKBackForwardList()
    open weak var navigationDelegate: (any WKNavigationDelegate)?
    open weak var uiDelegate: (any WKUIDelegate)?
    open var allowsBackForwardNavigationGestures = false, allowsLinkPreview = true, isInspectable = false, customUserAgent: String?, pageZoom: CGFloat = 1, isFindInteractionEnabled = false, underPageBackgroundColor: UIColor! = .systemBackground, obscuredContentInsets = UIEdgeInsets.zero
    public init(frame: CGRect, configuration: WKWebViewConfiguration) { self.configuration = configuration; super.init(frame: frame); scrollView.frame = bounds; scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]; addSubview(scrollView) }
    public convenience override init(frame: CGRect) { self.init(frame: frame, configuration: WKWebViewConfiguration()) }
    public required init?(coder: NSCoder) { unready("a view out of a nib") }
    open var url: URL? { nil }
    open var title: String? { nil }
    open var isLoading: Bool { false }
    open var estimatedProgress: Double { 0 }
    open var hasOnlySecureContent: Bool { false }
    open var canGoBack: Bool { false }
    open var canGoForward: Bool { false }
    open var themeColor: UIColor? { nil }
    @discardableResult open func load(_ r: URLRequest) -> WKNavigation? { unready("showing a web page") }
    @discardableResult open func load(_ d: Data, mimeType: String, characterEncodingName: String, baseURL: URL) -> WKNavigation? { unready("showing a web page") }
    @discardableResult open func loadHTMLString(_ s: String, baseURL: URL?) -> WKNavigation? { unready("showing a web page") }
    @discardableResult open func loadFileURL(_ u: URL, allowingReadAccessTo: URL) -> WKNavigation? { unready("showing a web page") }
    @discardableResult open func loadSimulatedRequest(_ r: URLRequest, response: URLResponse, responseData: Data) -> WKNavigation { unready("showing a web page") }
    @discardableResult open func loadSimulatedRequest(_ r: URLRequest, responseHTML: String) -> WKNavigation { unready("showing a web page") }
    @discardableResult open func reload() -> WKNavigation? { nil }
    @discardableResult open func goBack() -> WKNavigation? { nil }
    @discardableResult open func goForward() -> WKNavigation? { nil }
    @discardableResult open func go(to: WKBackForwardListItem) -> WKNavigation? { unready("showing a web page") }
    open func stopLoading() {}
    open func evaluateJavaScript(_ s: String) async throws -> Any? { unready("running a page's JavaScript") }
    open func evaluateJavaScript(_ s: String, completionHandler: (@MainActor (Any?, (any Error)?) -> Void)? = nil) { unready("running a page's JavaScript") as Void }
    open func evaluateJavaScript(_ s: String, in: WKFrameInfo?, in w: WKContentWorld, completionHandler: (@MainActor (Result<Any, any Error>) -> Void)? = nil) { unready("running a page's JavaScript") as Void }
    open func evaluateJavaScript(_ s: String, in: WKFrameInfo?, contentWorld: WKContentWorld) async throws -> Any? { unready("running a page's JavaScript") }
    open func callAsyncJavaScript(_ s: String, arguments: [String: Any] = [:], in: WKFrameInfo? = nil, contentWorld: WKContentWorld) async throws -> Any? { unready("running a page's JavaScript") }
    open func callAsyncJavaScript(_ s: String, arguments: [String: Any] = [:], in: WKFrameInfo? = nil, in w: WKContentWorld, completionHandler: (@MainActor (Result<Any, any Error>) -> Void)? = nil) { unready("running a page's JavaScript") as Void }
    open func takeSnapshot(configuration: WKSnapshotConfiguration?) async throws -> UIImage { unready("a picture of a web page") }
    open func takeSnapshot(with: WKSnapshotConfiguration?, completionHandler: @escaping @MainActor (UIImage?, (any Error)?) -> Void) { unready("a picture of a web page") as Void }
    open func pdf(configuration: WKPDFConfiguration = .init()) async throws -> Data { unready("the PDF of a web page") }
    open func closeAllMediaPresentations(completionHandler: (@MainActor () -> Void)? = nil) { completionHandler?() }
    open func setAllMediaPlaybackSuspended(_ on: Bool, completionHandler: (@MainActor () -> Void)? = nil) { completionHandler?() }
    open func pauseAllMediaPlayback(completionHandler: (@MainActor () -> Void)? = nil) { completionHandler?() }
    public class func handlesURLScheme(_ s: String) -> Bool { ["http", "https", "file", "about", "data", "blob", "ftp"].contains(s.lowercased()) }
}

extension NSAttributedString {
    public typealias CompletionHandler = (NSAttributedString?, [DocumentAttributeKey: Any]?, (any Error)?) -> Void
    /// Reads a page without a view for it. Here nothing of it needs the network but its pictures.
    public class func loadFromHTML(data d: Data, options o: [DocumentReadingOptionKey: Any] = [:], completionHandler f: @escaping CompletionHandler) {
        nonisolated(unsafe) let (o, f) = (o, f)
        DispatchQueue.main.async {
            var known: NSDictionary?
            do {
                let t = try NSAttributedString(data: d, options: o.merging([.documentType: DocumentType.html]) { $1 }, documentAttributes: &known)
                f(t, Dictionary(uniqueKeysWithValues: (known as? [String: Any] ?? [:]).map { (DocumentAttributeKey(rawValue: $0.key), $0.value) }), nil)
            } catch { f(nil, nil, error) }
        }
    }
    public class func loadFromHTML(string s: String, options o: [DocumentReadingOptionKey: Any] = [:], completionHandler f: @escaping CompletionHandler) { loadFromHTML(data: Data(s.utf8), options: o.merging([.characterEncoding: String.Encoding.utf8.rawValue]) { $1 }, completionHandler: f) }
    public class func loadFromHTML(fileURL u: URL, options o: [DocumentReadingOptionKey: Any] = [:], completionHandler f: @escaping CompletionHandler) { do { loadFromHTML(data: try Data(contentsOf: u), options: o, completionHandler: f) } catch { f(nil, nil, error) } }
    public class func loadFromHTML(request r: URLRequest, options o: [DocumentReadingOptionKey: Any] = [:], completionHandler f: @escaping CompletionHandler) {
        nonisolated(unsafe) let (o, f) = (o, f)
        URLSession.shared.dataTask(with: r) { d, _, e in if let d { loadFromHTML(data: d, options: o, completionHandler: f) } else { DispatchQueue.main.async { f(nil, nil, e) } } }.resume()
    }
    public class func fromHTML(_ s: String, options o: [DocumentReadingOptionKey: Any] = [:]) async throws -> (NSAttributedString, [DocumentAttributeKey: Any]) {
        try await withCheckedThrowingContinuation { c in loadFromHTML(string: s, options: o) { t, a, e in if let t { c.resume(returning: (t, a ?? [:])) } else { c.resume(throwing: e ?? CocoaError(.fileReadCorruptFile)) } } }
    }
}

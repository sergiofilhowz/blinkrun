@_exported import UIKit
@_exported import Network
import UniformTypeIdentifiers

// The types around a web page; the page itself is in WebView.swift.

@MainActor @preconcurrency public final class WKWebViewConfiguration: NSObject, @preconcurrency NSCopying, @preconcurrency NSSecureCoding {
    public var userContentController = WKUserContentController(), websiteDataStore = WKWebsiteDataStore.default(), preferences = WKPreferences(), defaultWebpagePreferences: WKWebpagePreferences! = WKWebpagePreferences(), processPool = WKProcessPool()
    public var allowsInlineMediaPlayback = !hasSmallScreen, allowsPictureInPictureMediaPlayback = true, allowsAirPlayForMediaPlayback = true, suppressesIncrementalRendering = false, applicationNameForUserAgent: String?, mediaTypesRequiringUserActionForPlayback: WKAudiovisualMediaTypes = .audio, dataDetectorTypes: WKDataDetectorTypes = [], ignoresViewportScaleLimits = false, limitsNavigationsToAppBoundDomains = false, upgradeKnownHostsToHTTPS = true, supportsAdaptiveImageGlyph = false, writingToolsBehavior = UIWritingToolsBehavior.default, showsSystemScreenTimeBlockingView = true, allowsInlinePredictions = false
    /// Nil for all of them: what a page asks for besides itself
    var others: WKContentRuleList?
    /// Chosen by the letter or by what is large enough: an iPhone has long done as it likes.
    @available(*, deprecated) public var selectionGranularity: WKSelectionGranularity { get { WKSelectionGranularity(rawValue: granularity)! } set { granularity = newValue.rawValue } }
    private var granularity = 0
    /// The domains that an app calls its own in its Info.plist. A view that stays with them may do there what it likes, and others' pages fail.
    /// One that doesn't say so goes anywhere, but has no scripts there and hears nothing. An app that names none has no such limits.
    private static let bound = (Bundle.main.object(forInfoDictionaryKey: "WKAppBoundDomains") as? [String] ?? []).map { $0.lowercased() }
    private static func isOutside(_ url: URL?) -> Bool {
        guard !bound.isEmpty, let url, ["http", "https"].contains(url.scheme?.lowercased()), let host = url.host?.lowercased() else { return false }
        return host != "localhost" && host != "::1" && !host.hasPrefix("127.")
    }
    func lets(_ url: URL?) -> Bool {
        guard limitsNavigationsToAppBoundDomains, Self.isOutside(url), let host = url?.host?.lowercased() else { return true }
        return Self.bound.contains { host == $0 || host.hasSuffix("." + $0) }
    }
    func bars(_ url: URL?) -> Bool { !limitsNavigationsToAppBoundDomains && Self.isOutside(url) }
    private(set) var schemes: [String: any WKURLSchemeHandler] = [:]
    /// The window of a page that the view is to be, 0 for none
    var window: UInt32 = 0
    public override init() { super.init() }
    public static var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { super.init(); if c.containsValue(forKey: "allowsInlineMediaPlayback") { allowsInlineMediaPlayback = c.decodeBool(forKey: "allowsInlineMediaPlayback") }; if c.containsValue(forKey: "suppressesIncrementalRendering") { suppressesIncrementalRendering = c.decodeBool(forKey: "suppressesIncrementalRendering") } }
    public func encode(with c: NSCoder) { c.encode(allowsInlineMediaPlayback, forKey: "allowsInlineMediaPlayback"); c.encode(suppressesIncrementalRendering, forKey: "suppressesIncrementalRendering") }
    /// A view has one of its own, with the same scripts, handlers and data.
    public func copy(with zone: NSZone? = nil) -> Any {
        let c = WKWebViewConfiguration()
        c.window = window
        (c.userContentController, c.websiteDataStore, c.preferences, c.defaultWebpagePreferences, c.processPool, c.schemes) = (userContentController, websiteDataStore, preferences, defaultWebpagePreferences, processPool, schemes)
        (c.allowsInlineMediaPlayback, c.allowsPictureInPictureMediaPlayback, c.allowsAirPlayForMediaPlayback, c.suppressesIncrementalRendering, c.applicationNameForUserAgent) = (allowsInlineMediaPlayback, allowsPictureInPictureMediaPlayback, allowsAirPlayForMediaPlayback, suppressesIncrementalRendering, applicationNameForUserAgent)
        (c.mediaTypesRequiringUserActionForPlayback, c.dataDetectorTypes, c.ignoresViewportScaleLimits, c.limitsNavigationsToAppBoundDomains) = (mediaTypesRequiringUserActionForPlayback, dataDetectorTypes, ignoresViewportScaleLimits, limitsNavigationsToAppBoundDomains)
        (c.upgradeKnownHostsToHTTPS, c.supportsAdaptiveImageGlyph, c.writingToolsBehavior, c.showsSystemScreenTimeBlockingView) = (upgradeKnownHostsToHTTPS, supportsAdaptiveImageGlyph, writingToolsBehavior, showsSystemScreenTimeBlockingView)
        (c.allowsInlinePredictions, c.others) = (allowsInlinePredictions, others)
        return c
    }
    public func setURLSchemeHandler(_ h: (any WKURLSchemeHandler)?, forURLScheme s: String) {
        if WKWebView.handlesURLScheme(s) { NSException(name: .invalidArgumentException, reason: "'\(s)' is a URL scheme that WKWebView handles natively", userInfo: nil).raise() }
        guard let c = s.first, c.isASCII, c.isLetter, s.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "+-.".contains($0)) }) else { return NSException(name: .invalidArgumentException, reason: "'\(s)' is not a valid URL scheme", userInfo: nil).raise() }
        if schemes[s.lowercased()] != nil { NSException(name: .invalidArgumentException, reason: "URL scheme '\(s)' already has a registered URL scheme handler", userInfo: nil).raise() }
        schemes[s.lowercased()] = h
    }
    public func urlSchemeHandler(forURLScheme s: String) -> (any WKURLSchemeHandler)? { schemes[s.lowercased()] }
}
@MainActor @preconcurrency public final class WKProcessPool: NSObject {}
@_foreign public enum WKSelectionGranularity: Int, Sendable { case dynamic, character }
@_foreign public struct WKAudiovisualMediaTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let audio = Self(rawValue: 1), video = Self(rawValue: 2), all = Self(rawValue: .max) }
@_foreign public struct WKDataDetectorTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let phoneNumber = Self(rawValue: 1), link = Self(rawValue: 2), address = Self(rawValue: 4), calendarEvent = Self(rawValue: 8), trackingNumber = Self(rawValue: 16), flightNumber = Self(rawValue: 32), lookupSuggestion = Self(rawValue: 64), all = Self(rawValue: .max) }
@MainActor @preconcurrency public final class WKPreferences: NSObject { var told: [Pages.Held] = []; public var minimumFontSize: CGFloat = 0 { didSet { for t in told { t.view?.behaves() } } }; public var javaScriptCanOpenWindowsAutomatically = false, isFraudulentWebsiteWarningEnabled = true, isTextInteractionEnabled = true, isSiteSpecificQuirksModeEnabled = true, shouldPrintBackgrounds = false, inactiveSchedulingPolicy = InactiveSchedulingPolicy.suspend; public var isElementFullscreenEnabled = false { didSet { for t in told { t.view?.behaves() } } }; @_foreign("WKInactiveSchedulingPolicy") public enum InactiveSchedulingPolicy: Int, Sendable { case suspend, throttle, none } }
@MainActor @preconcurrency public final class WKWebpagePreferences: NSObject { @_foreign("WKContentMode") public enum ContentMode: Int, Sendable { case recommended, mobile, desktop }; @_foreign("WKWebpagePreferencesUpgradeToHTTPSPolicy") public enum UpgradeToHTTPSPolicy: Int, Sendable { case keepAsRequested, automaticFallbackToHTTP, userMediatedFallbackToHTTP, errorOnFailure }; public var preferredHTTPSNavigationPolicy = UpgradeToHTTPSPolicy.keepAsRequested, allowsContentJavaScript = true, preferredContentMode = ContentMode.recommended, isLockdownModeEnabled = false; var copied: WKWebpagePreferences { let p = WKWebpagePreferences(); (p.allowsContentJavaScript, p.preferredContentMode, p.isLockdownModeEnabled, p.preferredHTTPSNavigationPolicy) = (allowsContentJavaScript, preferredContentMode, isLockdownModeEnabled, preferredHTTPSNavigationPolicy); return p } }
public protocol WKURLSchemeTask: NSObjectProtocol { var request: URLRequest { get }; func didReceive(_ r: URLResponse); func didReceive(_ d: Data); func didFinish(); func didFailWithError(_ e: any Error) }
@MainActor @preconcurrency public protocol WKURLSchemeHandler: NSObjectProtocol { func webView(_ w: WKWebView, start: any WKURLSchemeTask); func webView(_ w: WKWebView, stop: any WKURLSchemeTask) }

@_foreign public enum WKUserScriptInjectionTime: Int, Sendable { case atDocumentStart, atDocumentEnd }
@MainActor @preconcurrency public final class WKContentWorld: NSObject {
    public let name: String?
    let id: UInt32
    private init(_ n: String?, _ i: UInt32) { (name, id) = (n, i) }
    private static var all: [WKContentWorld] = [page, defaultClient]
    public static let page = WKContentWorld(nil, 0), defaultClient = WKContentWorld(nil, 1)
    public static func world(name n: String) -> WKContentWorld { if let w = all.first(where: { $0.name == n }) { return w }; let w = WKContentWorld(n, UInt32(all.count)); all.append(w); return w }
    static func of(_ id: UInt32) -> WKContentWorld { all[Int(id)] }
}
@MainActor @preconcurrency public final class WKUserScript: NSObject { public let source: String, injectionTime: WKUserScriptInjectionTime, isForMainFrameOnly: Bool, world: WKContentWorld; public init(source: String, injectionTime: WKUserScriptInjectionTime, forMainFrameOnly: Bool, in w: WKContentWorld) { (self.source, self.injectionTime, isForMainFrameOnly, world) = (source, injectionTime, forMainFrameOnly, w) }; public convenience init(source: String, injectionTime: WKUserScriptInjectionTime, forMainFrameOnly: Bool) { self.init(source: source, injectionTime: injectionTime, forMainFrameOnly: forMainFrameOnly, in: .page) } }
@MainActor @preconcurrency public protocol WKScriptMessageHandler: NSObjectProtocol { func userContentController(_ c: WKUserContentController, didReceive: WKScriptMessage) }
/// What is asked for in two ways, with a handler or by waiting, an app has in one of them: each of ours goes on to the next.
@MainActor @preconcurrency public protocol WKScriptMessageHandlerWithReply: NSObjectProtocol {
    func userContentController(_ c: WKUserContentController, didReceive: WKScriptMessage) async -> (Any?, String?)
    func userContentController(_ c: WKUserContentController, didReceive: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void)
}
extension WKScriptMessageHandlerWithReply {
    public func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) async -> (Any?, String?) { (nil, nil) }
    public func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void) { Task { let (v, e) = await userContentController(c, didReceive: m); replyHandler(v, e) } }
}
@MainActor @preconcurrency public final class WKScriptMessage: NSObject { public let body: Any, name: String, frameInfo: WKFrameInfo, world: WKContentWorld; public private(set) weak var webView: WKWebView?; init(_ b: Any, _ n: String, _ f: WKFrameInfo, _ w: WKContentWorld, _ v: WKWebView?) { (body, name, frameInfo, world, webView) = (b, n, f, w, v) } }
@MainActor @preconcurrency public final class WKUserContentController: NSObject {
    public private(set) var userScripts: [WKUserScript] = [] { didSet { for t in told { t.view?.scripts() } } }
    private(set) var handlers: [(name: String, world: WKContentWorld, to: AnyObject)] = [] { didSet { for t in told { t.view?.listens() } } }
    private(set) var rules: [WKContentRuleList] = [] { didSet { for t in told { t.view?.rules() } } }
    /// The views that are made with it
    var told: [Pages.Held] = [] { didSet { if told.count > oldValue.count, told.contains(where: { $0.view == nil }) { told.removeAll { $0.view == nil } } } }
    public override init() { super.init() }
    public func addUserScript(_ s: WKUserScript) { userScripts.append(s) }
    public func removeAllUserScripts() { userScripts = [] }
    private func adds(_ h: AnyObject, _ w: WKContentWorld, _ n: String) {
        if handlers.contains(where: { $0.name == n && $0.world === w }) { NSException(name: .invalidArgumentException, reason: "Attempt to add script message handler with name '\(n)' when one already exists.", userInfo: nil).raise() }
        handlers.append((n, w, h))
    }
    public func add(_ h: any WKScriptMessageHandler, name: String) { adds(h, .page, name) }
    public func add(_ h: any WKScriptMessageHandler, contentWorld w: WKContentWorld, name: String) { adds(h, w, name) }
    public func addScriptMessageHandler(_ h: any WKScriptMessageHandlerWithReply, contentWorld w: WKContentWorld, name: String) { adds(h, w, name) }
    public func removeScriptMessageHandler(forName n: String) { removeScriptMessageHandler(forName: n, contentWorld: .page) }
    public func removeScriptMessageHandler(forName n: String, contentWorld w: WKContentWorld) { handlers.removeAll { $0.name == n && $0.world === w } }
    public func removeAllScriptMessageHandlers(from w: WKContentWorld) { handlers.removeAll { $0.world === w } }
    public func removeAllScriptMessageHandlers() { handlers = [] }
    public func add(_ r: WKContentRuleList) { rules.append(r) }
    public func remove(_ r: WKContentRuleList) { rules.removeAll { $0 === r } }
    public func removeAllContentRuleLists() { rules = [] }
}
public struct WKError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; @_foreign("WKErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = WKError; case unknown = 1, webContentProcessTerminated, webViewInvalidated, javaScriptExceptionOccurred, javaScriptResultTypeIsUnsupported, contentRuleListStoreCompileFailed, contentRuleListStoreLookUpFailed, contentRuleListStoreRemoveFailed, contentRuleListStoreVersionMismatch, attributedStringContentFailedToLoad, attributedStringContentLoadTimedOut, javaScriptInvalidFrameTarget, navigationAppBoundDomain, javaScriptAppBoundDomain, duplicateCredential, malformedCredential, credentialNotFound }; public static var errorDomain: String { "WKErrorDomain" } }
public let WKErrorDomain = "WKErrorDomain"
@MainActor @preconcurrency public final class WKNavigation: NSObject {
    /// The app's own number for what it has begun, 0 for what a page did
    var number: UInt32 = 0
    public internal(set) var effectiveContentMode: WKWebpagePreferences.ContentMode = .mobile
}
@_foreign public enum WKNavigationType: Int, Sendable { case linkActivated, formSubmitted, backForward, reload, formResubmitted, other = -1 }
@_foreign public enum WKNavigationActionPolicy: Int, Sendable { case cancel, allow, download }
@_foreign public enum WKNavigationResponsePolicy: Int, Sendable { case cancel, allow, download }
@_foreign public enum WKPermissionDecision: Int, Sendable { case prompt, grant, deny }
@_foreign public enum WKMediaCaptureType: Int, Sendable { case camera, microphone, cameraAndMicrophone }
@MainActor @preconcurrency public final class WKSecurityOrigin: NSObject { public let `protocol`: String, host: String, port: Int; /// "null" is one that nobody shares.
    init(_ origin: String) { let u = origin == "null" ? nil : URL(string: origin); (`protocol`, host, port) = (u?.scheme ?? "", u?.host ?? "", u?.port ?? 0) } }
@MainActor @preconcurrency public final class WKFrameInfo: NSObject { public let isMainFrame: Bool, request: URLRequest, securityOrigin: WKSecurityOrigin; public private(set) weak var webView: WKWebView?; let number: UInt32; init(_ n: UInt32, _ r: URLRequest, _ o: WKSecurityOrigin, _ w: WKWebView?) { (number, isMainFrame, request, securityOrigin, webView) = (n, n == 1, r, o, w) } }
@MainActor @preconcurrency public final class WKNavigationAction: NSObject { public let sourceFrame: WKFrameInfo!, targetFrame: WKFrameInfo?, navigationType: WKNavigationType, request: URLRequest, shouldPerformDownload: Bool; public var modifierFlags: UIKeyModifierFlags = [], buttonNumber = 0; init(_ s: WKFrameInfo, _ t: WKFrameInfo?, _ n: WKNavigationType, _ r: URLRequest, _ d: Bool) { (sourceFrame, targetFrame, navigationType, request, shouldPerformDownload) = (s, t, n, r, d) } }
@MainActor @preconcurrency public final class WKNavigationResponse: NSObject { public let isForMainFrame: Bool, response: URLResponse, canShowMIMEType: Bool; init(_ m: Bool, _ r: URLResponse, _ c: Bool) { (isForMainFrame, response, canShowMIMEType) = (m, r, c) } }
@MainActor @preconcurrency public protocol WKNavigationDelegate: NSObjectProtocol {
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationAction, preferences: WKWebpagePreferences, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void)
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationAction, preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences)
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void)
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationAction) async -> WKNavigationActionPolicy
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationResponse) async -> WKNavigationResponsePolicy
    func webView(_ w: WKWebView, decidePolicyFor: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void)
    func webView(_ w: WKWebView, didStartProvisionalNavigation: WKNavigation!)
    func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation: WKNavigation!)
    func webView(_ w: WKWebView, didCommit: WKNavigation!)
    func webView(_ w: WKWebView, didFinish: WKNavigation!)
    func webView(_ w: WKWebView, didFail: WKNavigation!, withError: any Error)
    func webView(_ w: WKWebView, didFailProvisionalNavigation: WKNavigation!, withError: any Error)
    func webViewWebContentProcessDidTerminate(_ w: WKWebView)
    func webView(_ w: WKWebView, didReceive: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
    func webView(_ w: WKWebView, respondTo: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
    func webView(_ w: WKWebView, authenticationChallenge: URLAuthenticationChallenge, shouldAllowDeprecatedTLS: @escaping @MainActor @Sendable (Bool) -> Void)
    func webView(_ w: WKWebView, shouldAllowDeprecatedTLSFor: URLAuthenticationChallenge) async -> Bool
    func webView(_ w: WKWebView, navigationAction: WKNavigationAction, didBecome: WKDownload)
    func webView(_ w: WKWebView, navigationResponse: WKNavigationResponse, didBecome: WKDownload)
}
extension WKNavigationDelegate {
    public func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, preferences p: WKWebpagePreferences, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) { webView(w, decidePolicyFor: a) { decisionHandler($0, p) } }
    public func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) { Task { decisionHandler(await webView(w, decidePolicyFor: a, preferences: w.configuration.defaultWebpagePreferences).0) } }
    public func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, preferences p: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) { (await webView(w, decidePolicyFor: a), p) }
    /// A link that says that it leads to a file leads to one.
    public func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction) async -> WKNavigationActionPolicy { a.shouldPerformDownload ? .download : .allow }
    public func webView(_ w: WKWebView, decidePolicyFor r: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) { Task { decisionHandler(await webView(w, decidePolicyFor: r)) } }
    public func webView(_ w: WKWebView, decidePolicyFor r: WKNavigationResponse) async -> WKNavigationResponsePolicy { r.canShowMIMEType ? .allow : .cancel }
    public func webView(_ w: WKWebView, didReceive c: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { Task { let (d, with) = await webView(w, respondTo: c); completionHandler(d, with) } }
    public func webView(_ w: WKWebView, respondTo: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { (.performDefaultHandling, nil) }
    /// Nobody speaks anything older than TLS 1.2 here, so nobody is asked.
    public func webView(_ w: WKWebView, authenticationChallenge c: URLAuthenticationChallenge, shouldAllowDeprecatedTLS h: @escaping @MainActor @Sendable (Bool) -> Void) { Task { h(await webView(w, shouldAllowDeprecatedTLSFor: c)) } }
    public func webView(_ w: WKWebView, shouldAllowDeprecatedTLSFor: URLAuthenticationChallenge) async -> Bool { false }
    public func webView(_ w: WKWebView, didStartProvisionalNavigation: WKNavigation!) {}
    public func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation: WKNavigation!) {}
    public func webView(_ w: WKWebView, didCommit: WKNavigation!) {}
    public func webView(_ w: WKWebView, didFinish: WKNavigation!) {}
    public func webView(_ w: WKWebView, didFail: WKNavigation!, withError: any Error) {}
    public func webView(_ w: WKWebView, didFailProvisionalNavigation: WKNavigation!, withError: any Error) {}
    public func webViewWebContentProcessDidTerminate(_ w: WKWebView) {}
    public func webView(_ w: WKWebView, navigationAction: WKNavigationAction, didBecome: WKDownload) {}
    public func webView(_ w: WKWebView, navigationResponse: WKNavigationResponse, didBecome: WKDownload) {}
}
@MainActor @preconcurrency public final class WKWindowFeatures: NSObject {
    public let menuBarVisibility: NSNumber?, statusBarVisibility: NSNumber?, toolbarsVisibility: NSNumber?, allowsResizing: NSNumber?, x: NSNumber?, y: NSNumber?, width: NSNumber?, height: NSNumber?
    /// Out of the words of `window.open`: `width=100,height=200`
    init(_ words: String) {
        let all = Dictionary(words.split(whereSeparator: { ", ".contains($0) }).map { w in let p = w.split(separator: "=", maxSplits: 1); return (p[0].lowercased(), p.count > 1 ? String(p[1]) : "yes") }) { $1 }
        func number(_ k: String...) -> NSNumber? { k.lazy.compactMap { all[$0] }.first.flatMap { Double($0) }.map { NSNumber(value: $0) } }
        func yes(_ k: String) -> NSNumber? { all[k].map { NSNumber(value: $0 == "yes" || $0 == "1") } }
        (menuBarVisibility, statusBarVisibility, toolbarsVisibility, allowsResizing) = (yes("menubar"), yes("status"), yes("toolbar"), yes("resizable"))
        (x, y, width, height) = (number("left", "screenx"), number("top", "screeny"), number("width", "innerwidth"), number("height", "innerheight"))
    }
}
@MainActor @preconcurrency public final class WKContextMenuElementInfo: NSObject { public let linkURL: URL?; init(_ u: URL?) { linkURL = u } }
@MainActor @preconcurrency public protocol WKUIDelegate: NSObjectProtocol {
    func webView(_ w: WKWebView, createWebViewWith: WKWebViewConfiguration, for: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView?
    func webViewDidClose(_ w: WKWebView)
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage: String, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor () -> Void)
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage: String, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void)
    func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt: String, defaultText: String?, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor (String?) -> Void)
    func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage: String, initiatedByFrame: WKFrameInfo) async
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage: String, initiatedByFrame: WKFrameInfo) async -> Bool
    func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt: String, defaultText: String?, initiatedByFrame: WKFrameInfo) async -> String?
    func webView(_ w: WKWebView, requestMediaCapturePermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void)
    func webView(_ w: WKWebView, requestDeviceOrientationAndMotionPermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void)
    func webView(_ w: WKWebView, runOpenPanelWith: WKOpenPanelParameters, initiatedByFrame: WKFrameInfo, completionHandler: @escaping @MainActor ([URL]?) -> Void)
    func webView(_ w: WKWebView, runOpenPanelWith: WKOpenPanelParameters, initiatedByFrame: WKFrameInfo) async -> [URL]?
    func webView(_ w: WKWebView, contextMenuConfigurationForElement: WKContextMenuElementInfo, completionHandler: @escaping @MainActor (UIContextMenuConfiguration?) -> Void)
    func webView(_ w: WKWebView, contextMenuConfigurationForElement: WKContextMenuElementInfo) async -> UIContextMenuConfiguration?
    func webView(_ w: WKWebView, contextMenuWillPresentForElement: WKContextMenuElementInfo)
    func webView(_ w: WKWebView, contextMenuForElement: WKContextMenuElementInfo, willCommitWithAnimator: any UIContextMenuInteractionCommitAnimating)
    func webView(_ w: WKWebView, contextMenuDidEndForElement: WKContextMenuElementInfo)
}
extension WKUIDelegate {
    public func webView(_ w: WKWebView, createWebViewWith: WKWebViewConfiguration, for: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
    public func webViewDidClose(_ w: WKWebView) {}
    public func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor () -> Void) { Task { await webView(w, runJavaScriptAlertPanelWithMessage: m, initiatedByFrame: f); completionHandler() } }
    public func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void) { Task { completionHandler(await webView(w, runJavaScriptConfirmPanelWithMessage: m, initiatedByFrame: f)) } }
    public func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt m: String, defaultText d: String?, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor (String?) -> Void) { Task { completionHandler(await webView(w, runJavaScriptTextInputPanelWithPrompt: m, defaultText: d, initiatedByFrame: f)) } }
    public func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage: String, initiatedByFrame: WKFrameInfo) async {}
    public func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage: String, initiatedByFrame: WKFrameInfo) async -> Bool { false }
    public func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt: String, defaultText: String?, initiatedByFrame: WKFrameInfo) async -> String? { nil }
    public func webView(_ w: WKWebView, requestMediaCapturePermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) { decisionHandler(.prompt) }
    public func webView(_ w: WKWebView, requestDeviceOrientationAndMotionPermissionFor: WKSecurityOrigin, initiatedByFrame: WKFrameInfo, decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) { decisionHandler(.prompt) }
    public func webView(_ w: WKWebView, runOpenPanelWith p: WKOpenPanelParameters, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor ([URL]?) -> Void) { Task { completionHandler(await webView(w, runOpenPanelWith: p, initiatedByFrame: f)) } }
    public func webView(_ w: WKWebView, runOpenPanelWith: WKOpenPanelParameters, initiatedByFrame: WKFrameInfo) async -> [URL]? { Choice.goesOn(); return nil }
    public func webView(_ w: WKWebView, contextMenuConfigurationForElement e: WKContextMenuElementInfo, completionHandler: @escaping @MainActor (UIContextMenuConfiguration?) -> Void) { Task { completionHandler(await webView(w, contextMenuConfigurationForElement: e)) } }
    public func webView(_ w: WKWebView, contextMenuConfigurationForElement: WKContextMenuElementInfo) async -> UIContextMenuConfiguration? { nil }
    public func webView(_ w: WKWebView, contextMenuWillPresentForElement: WKContextMenuElementInfo) {}
    public func webView(_ w: WKWebView, contextMenuForElement: WKContextMenuElementInfo, willCommitWithAnimator: any UIContextMenuInteractionCommitAnimating) {}
    public func webView(_ w: WKWebView, contextMenuDidEndForElement: WKContextMenuElementInfo) {}
}
@MainActor @preconcurrency public final class WKBackForwardListItem: NSObject { fileprivate(set) var id: UInt32; var picture: UIImage?; public let url: URL, initialURL: URL; public internal(set) var title: String?; init(_ i: UInt32, _ u: URL, _ from: URL) { (id, url, initialURL) = (i, u, from) } }
@MainActor @preconcurrency public final class WKBackForwardList: NSObject {
    private var all: [WKBackForwardListItem] = [], at = -1
    public var currentItem: WKBackForwardListItem? { item(at: 0) }
    public var backItem: WKBackForwardListItem? { item(at: -1) }
    public var forwardItem: WKBackForwardListItem? { item(at: 1) }
    public var backList: [WKBackForwardListItem] { at > 0 ? Array(all[..<at]) : [] }
    public var forwardList: [WKBackForwardListItem] { at + 1 < all.count ? Array(all[(at + 1)...]) : [] }
    public func item(at i: Int) -> WKBackForwardListItem? { all.indices.contains(at + i) ? all[at + i] : nil }
    /// Pictures of pages that are far away by now are not kept.
    func thins() { for (i, x) in all.enumerated() where abs(i - at) > 2 { x.picture = nil } }
    func way(to i: WKBackForwardListItem) -> Int? { all.firstIndex { $0 === i }.map { $0 - at } }
    /// What the page says of it. One that was there before stays the same object.
    func takes(_ r: inout Reader) {
        at = Int(Int32(bitPattern: r.word()))
        let was = all
        all = (0 ..< r.word()).map { at in
            let id = r.word(), url = URL(string: r.text()) ?? URL(string: "about:blank")!, from = URL(string: r.text()) ?? url, title = r.text()
            let i = was.first { $0.id == id && $0.url == url } ?? was.dropFirst(Int(at)).prefix(1).first { $0.id == 0 && $0.url == url } ?? WKBackForwardListItem(id, url, from)
            (i.id, i.title) = (id, title.isEmpty ? nil : title)
            return i
        }
    }
    /// The places that the app has kept, which the page has no numbers for yet
    func recalls(_ r: inout Reader) {
        at = Int(r.word())
        all = (0 ..< r.word()).map { _ in
            let url = URL(string: r.text()) ?? URL(string: "about:blank")!, i = WKBackForwardListItem(0, url, url), title = r.text()
            i.title = title.isEmpty ? nil : title
            _ = (r.word(), r.point(), r.flag(), r.data())
            return i
        }
    }
}
@MainActor @preconcurrency public final class WKFindConfiguration: NSObject { public var backwards = false, caseSensitive = false, wraps = true; public override init() { super.init() } }
@MainActor @preconcurrency public final class WKFindResult: NSObject { public let matchFound: Bool; init(_ f: Bool) { matchFound = f } }
@MainActor @preconcurrency public final class WKSnapshotConfiguration: NSObject { public var rect = CGRect.null, snapshotWidth: NSNumber?, afterScreenUpdates = true; public override init() { super.init() } }
@MainActor @preconcurrency public final class WKPDFConfiguration: NSObject { public var rect: CGRect?, allowTransparentBackground = false; public override init() { super.init() } }

/// Requests that an app answers itself, by their scheme
@MainActor enum Tasks {
    private static var all: [UInt64: Task] = [:]
    final class Task: NSObject, WKURLSchemeTask {
        let request: URLRequest, store: UInt32, id: UInt32, handler: any WKURLSchemeHandler
        weak var view: WKWebView?
        private var hasHead = false, isOver = false
        var isStopped = false
        init(_ r: URLRequest, _ s: UInt32, _ i: UInt32, _ h: any WKURLSchemeHandler, _ v: WKWebView) { (request, store, id, handler, view) = (r, s, i, h, v) }
        /// WebKit's own words for those who go on when it is over
        private func may(_ needsHead: Bool = false) {
            func ends(_ why: String) { NSException(name: .internalInconsistencyException, reason: why, userInfo: nil).raise() }
            if isStopped { ends("This task has already been stopped") }
            if isOver { ends("This task has already completed") }
            if needsHead, !hasHead { ends("No response has been sent for this task") }
        }
        private func say(_ k: Asks, _ more: (inout Note) -> Void) { var n = Note(k, 0); n.word(store); n.word(id); more(&n); Pages.tell(n) }
        func didReceive(_ r: URLResponse) {
            may()
            hasHead = true
            let h = r as? HTTPURLResponse
            var all = (h?.allHeaderFields ?? [:]).map { ("\($0.key)", "\($0.value)") }
            if !all.contains(where: { $0.0.lowercased() == "content-type" }), let t = r.mimeType { all.append(("Content-Type", t + (r.textEncodingName.map { "; charset=" + $0 } ?? ""))) }
            say(.heads) { n in n.text((r.url ?? request.url)!.absoluteString); n.word(UInt32(h?.statusCode ?? 200)); n.fields(all); n.real(Double(r.expectedContentLength)) }
        }
        func didReceive(_ d: Data) { may(true); say(.feeds) { $0.data([UInt8](d)) } }
        func didFinish() { may(true); isOver = true; leaves(); say(.ends) { $0.flag(true) } }
        func didFailWithError(_ e: any Error) { may(); isOver = true; leaves(); let n = Pages.number(); Trouble.given[n] = e; say(.ends) { o in o.flag(false); o.text("app:\(n)") } }
        private func leaves() { all[key(store, id)] = nil }
    }
    private static func key(_ s: UInt32, _ i: UInt32) -> UInt64 { UInt64(s) << 32 | UInt64(i) }
    static func begin(_ r: inout Reader, _ v: WKWebView?) {
        let store = r.word(), id = r.word(), url = URL(string: r.text())
        guard let v, let url, let h = v.configuration.schemes[url.scheme?.lowercased() ?? ""] else { return }
        var q = URLRequest(url: url)
        q.httpMethod = r.text()
        let body = r.data()
        if !body.isEmpty { q.httpBody = Data(body) }
        for (k, x) in r.fields() { q.setValue(x, forHTTPHeaderField: k) }
        q.mainDocumentURL = v.url
        let t = Task(q, store, id, h, v)
        all[key(store, id)] = t
        h.webView(v, start: t)
    }
    /// The page wants it no more.
    static func end(_ r: inout Reader) {
        guard let t = all.removeValue(forKey: key(r.word(), r.word())) else { return }
        t.isStopped = true
        if let v = t.view { t.handler.webView(v, stop: t) }
    }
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

@_spi(Modules) import Foundation
import UIKit
import WebKit

// What Safari's controller and signing in on a page share: a page with bars. How the bars look hasn't been compared with Apple's yet.

@_spi(Modules) public final class PageScreen: UIViewController, WKNavigationDelegate, WKUIDelegate {
    /// Whose cookies a page has: those of all pages that the app shows this way, those of Safari, or none that stay
    public enum Cookies { case app, safari, none }
    private static func store(_ c: Cookies) -> WKWebsiteDataStore {
        switch c {
        case .app: WKWebsiteDataStore(forIdentifier: UUID(uuidString: "5AFA2100-0000-4000-8000-000000000001")!)
        case .safari: WKWebsiteDataStore(forIdentifier: UUID(uuidString: "5AFA2100-0000-4000-8000-000000000002")!)
        case .none: .nonPersistent()
        }
    }
    static func forgets(_ c: Cookies, _ done: @escaping @MainActor () -> Void) { store(c).removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast, completionHandler: done) }

    public let web: WKWebView
    public var ending = UIBarButtonItem.SystemItem.done { didSet { if isViewLoaded { bars() } } }
    public var ends: () -> Void = {}, loaded: (Bool) -> Void = { _ in }, redirected: (URL) -> Void = { _ in }, leaves: () -> Void = {}
    /// Takes an address that the page goes to, instead of the page.
    public var takes: (URL) -> Bool = { _ in false }
    public var shares: (URL, String?) -> ([UIActivity], [UIActivity.ActivityType]) = { _, _ in ([], []) }
    private var isFirst = true, watches: [NSKeyValueObservation] = []
    public init(_ c: Cookies) {
        let how = WKWebViewConfiguration()
        how.websiteDataStore = Self.store(c)
        how.applicationNameForUserAgent = "Version/27.0 Mobile/15E148 Safari/604.1"
        web = WKWebView(frame: .zero, configuration: how)
        super.init(nibName: nil, bundle: nil)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
    }
    public required init?(coder: NSCoder) { unready() }
    public override func loadView() { view = web }
    public override func viewDidLoad() {
        super.viewDidLoad()
        bars()
        let turned: (WKWebView, Any) -> Void = { [weak self] _, _ in MainActor.assumeIsolated { self?.bars() } }
        watches = [web.observe(\.canGoBack, changeHandler: turned), web.observe(\.canGoForward, changeHandler: turned), web.observe(\.isLoading, changeHandler: turned), web.observe(\.url, changeHandler: turned)]
    }
    private func item(_ label: String, _ image: String, _ on: Bool = true, _ does: @escaping (PageScreen) -> Void) -> UIBarButtonItem {
        let i = UIBarButtonItem(title: label, image: UIImage(systemName: image), primaryAction: UIAction { [weak self] _ in self.map(does) })
        i.accessibilityLabel = label
        i.isEnabled = on
        return i
    }
    private func bars() {
        navigationItem.title = web.url?.host() ?? ""
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: ending, primaryAction: UIAction { [weak self] _ in self?.ends() })
        navigationItem.rightBarButtonItem = web.isLoading ? item(String(system: "Stop"), "xmark") { $0.web.stopLoading() } : item(String(system: "Reload"), "arrow.clockwise") { $0.web.reload() }
        toolbarItems = [
            item(String(system: "Back"), "chevron.backward", web.canGoBack) { $0.web.goBack() }, .flexibleSpace(), item(String(system: "Forward"), "chevron.forward", web.canGoForward) { $0.web.goForward() }, .flexibleSpace(),
            item(String(system: "Share"), "square.and.arrow.up", web.url != nil) { $0.share() }, .flexibleSpace(),
            item(String(system: "Open in Safari"), "safari", web.url != nil) { me in me.leaves(); if let u = me.web.url { UIApplication.shared.open(u) } },
        ]
    }
    private func share() {
        guard let u = web.url else { return }
        let (more, without) = shares(u, web.title), c = UIActivityViewController(activityItems: [u], applicationActivities: more)
        c.excludedActivityTypes = without
        present(c, animated: true)
    }
    private func first(_ ok: Bool) { if isFirst { isFirst = false; loaded(ok) } }

    public func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        guard let u = a.request.url, a.targetFrame?.isMainFrame != false else { return decisionHandler(.allow) }
        if takes(u) { return decisionHandler(.cancel) }
        // What no page is at belongs to another app.
        guard ["http", "https", "about", "data", "blob"].contains(u.scheme?.lowercased()) else { decisionHandler(.cancel); return UIApplication.shared.open(u) }
        decisionHandler(.allow)
    }
    public func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation n: WKNavigation!) { if isFirst, let u = w.url { redirected(u) } }
    public func webView(_ w: WKWebView, didFinish n: WKNavigation!) { first(true) }
    public func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) {
        first(false)
        guard (e as NSError).code == NSURLErrorCancelled || (e as NSError).domain == "WebKitErrorDomain" else {
            func plain(_ s: String) -> String { s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;") }
            let failed = (e as NSError).userInfo[NSURLErrorFailingURLErrorKey] as? URL
            w.loadSimulatedRequest(URLRequest(url: failed ?? URL(string: "about:blank")!), responseHTML: "<!doctype html><meta name=viewport content='width=device-width'><title>Failed to open page</title><style>:root { color-scheme: light dark } body { font: -apple-system-body; text-align: center; margin: 30vh 24px 0; color: GrayText }</style><p>Safari can’t open the page because:<p>\(plain(e.localizedDescription))")
            return
        }
    }
    /// There is one page: what wants a window of its own takes its place.
    public func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { w.load(a.request); return nil }

    private func says(_ f: WKFrameInfo, _ message: String, _ field: String?, _ answers: [(String, UIAlertAction.Style, (String?) -> Void)]) {
        let c = UIAlertController(title: f.securityOrigin.host, message: message, preferredStyle: .alert)
        if let field { c.addTextField { $0.text = field } }
        for (title, style, then) in answers { c.addAction(UIAlertAction(title: title, style: style) { [weak c] _ in then(c?.textFields?.first?.text) }) }
        present(c, animated: true)
    }
    public func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable () -> Void) { says(f, m, nil, [(String(system: "Close"), .cancel, { _ in completionHandler() })]) }
    public func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (Bool) -> Void) { says(f, m, nil, [(String(system: "Cancel"), .cancel, { _ in completionHandler(false) }), (String(system: "OK"), .default, { _ in completionHandler(true) })]) }
    public func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt m: String, defaultText: String?, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (String?) -> Void) { says(f, m, defaultText ?? "", [(String(system: "Cancel"), .cancel, { _ in completionHandler(nil) }), (String(system: "OK"), .default, { completionHandler($0 ?? "") })]) }
}

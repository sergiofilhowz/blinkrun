@_exported import UIKit

@objc @MainActor @preconcurrency public protocol SFSafariViewControllerDelegate: NSObjectProtocol {
    @objc optional func safariViewController(_ c: SFSafariViewController, activityItemsFor url: URL, title: String?) -> [UIActivity]
    @objc optional func safariViewController(_ c: SFSafariViewController, excludedActivityTypesFor url: URL, title: String?) -> [UIActivity.ActivityType]
    @objc optional func safariViewControllerDidFinish(_ c: SFSafariViewController)
    @objc optional func safariViewController(_ c: SFSafariViewController, didCompleteInitialLoad didLoadSuccessfully: Bool)
    @objc optional func safariViewController(_ c: SFSafariViewController, initialLoadDidRedirectTo url: URL)
    @objc optional func safariViewControllerWillOpenInBrowser(_ c: SFSafariViewController)
}
/// A page of the web over the app, which the app can't look into: it has cookies of its own, and bars as Safari has them.
@MainActor @preconcurrency open class SFSafariViewController: UIViewController {
    public final class Configuration: NSObject, NSCopying {
        public var entersReaderIfAvailable = false, barCollapsingEnabled = true, activityButton: ActivityButton?
        public override init() { super.init() }
        public func copy(with z: NSZone? = nil) -> Any { let c = Configuration(); (c.entersReaderIfAvailable, c.barCollapsingEnabled, c.activityButton) = (entersReaderIfAvailable, barCollapsingEnabled, activityButton); return c }
    }
    public final class ActivityButton: NSObject {
        public let templateImage: UIImage?, extensionIdentifier: String?
        public init(templateImage: UIImage, extensionIdentifier: String) { (self.templateImage, self.extensionIdentifier) = (templateImage, extensionIdentifier) }
    }
    /// What `prewarmConnections` gives: connections to where the app will go perhaps. Here they begin when it does.
    public final class PrewarmingToken: NSObject { public func invalidate() {} }
    public final class DataStore: NSObject {
        public static let `default` = DataStore()
        public func clearWebsiteData(completionHandler: (() -> Void)? = nil) { PageScreen.forgets(.app) { completionHandler?() } }
    }
    public class func prewarmConnections(to urls: [URL]) -> PrewarmingToken { PrewarmingToken() }
    @_foreign public enum DismissButtonStyle: Int, Sendable { case done, close, cancel }

    public let configuration: Configuration
    private let url: URL, page: PageScreen
    open weak var delegate: (any SFSafariViewControllerDelegate)?
    open var preferredBarTintColor: UIColor? { didSet { bars.navigationBar.barTintColor = preferredBarTintColor; bars.toolbar.barTintColor = preferredBarTintColor } }
    open var preferredControlTintColor: UIColor? { didSet { bars.view.tintColor = preferredControlTintColor } }
    open var dismissButtonStyle = DismissButtonStyle.done { didSet { page.ending = ending } }
    private lazy var bars = UINavigationController(rootViewController: page)
    public init(url: URL, configuration: Configuration = Configuration()) {
        if !["http", "https"].contains(url.scheme?.lowercased()) { NSException(name: .invalidArgumentException, reason: "The specified URL has an unsupported scheme. Only HTTP and HTTPS URLs are supported.").raise() }
        (self.url, self.configuration, page) = (url, configuration.copy() as! Configuration, PageScreen(.app))
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }
    public convenience init(url: URL, entersReaderIfAvailable: Bool) { let c = Configuration(); c.entersReaderIfAvailable = entersReaderIfAvailable; self.init(url: url, configuration: c) }
    public required init?(coder: NSCoder) { unready("a controller out of a nib") }
    private var ending: UIBarButtonItem.SystemItem { switch dismissButtonStyle { case .done: .done; case .close: .close; case .cancel: .cancel } }
    open override func viewDidLoad() {
        super.viewDidLoad()
        page.ending = ending
        page.ends = { [weak self] in guard let self else { return }; delegate?.safariViewControllerDidFinish?(self); if presentingViewController != nil { dismiss(animated: true) } }
        page.loaded = { [weak self] ok in guard let self else { return }; delegate?.safariViewController?(self, didCompleteInitialLoad: ok) }
        page.redirected = { [weak self] u in guard let self else { return }; delegate?.safariViewController?(self, initialLoadDidRedirectTo: u) }
        page.leaves = { [weak self] in guard let self else { return }; delegate?.safariViewControllerWillOpenInBrowser?(self) }
        page.shares = { [weak self] u, title in guard let self else { return ([], []) }; return (delegate?.safariViewController?(self, activityItemsFor: u, title: title) ?? [], delegate?.safariViewController?(self, excludedActivityTypesFor: u, title: title) ?? []) }
        bars.setToolbarHidden(false, animated: false)
        addChild(bars)
        bars.view.frame = view.bounds
        bars.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(bars.view)
        bars.didMove(toParent: self)
        page.web.load(URLRequest(url: url))
    }
    open override var childForStatusBarStyle: UIViewController? { bars }
}

/// Pages to read later: the phone has nobody who reads them.
public final class SSReadingList: NSObject {
    private static let one = SSReadingList()
    public class func `default`() -> SSReadingList? { one }
    public class func supportsURL(_ u: URL) -> Bool { ["http", "https"].contains(u.scheme?.lowercased()) }
    public func addItem(with u: URL, title: String?, previewText: String?) throws { if !Self.supportsURL(u) { throw NSError(domain: SSReadingListErrorDomain, code: 1) } }
}
public let SSReadingListErrorDomain = "SSReadingListErrorDomain"

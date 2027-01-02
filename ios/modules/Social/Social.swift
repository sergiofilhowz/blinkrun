@_exported import Accounts
@_exported import Foundation
@_exported import UIKit

// What posted to social networks until iOS 11. No service is there any more; the sheet of a share extension is.

public let SLServiceTypeTwitter: String? = "com.apple.social.twitter", SLServiceTypeFacebook: String? = "com.apple.social.facebook", SLServiceTypeSinaWeibo: String? = "com.apple.social.sinaweibo", SLServiceTypeTencentWeibo: String? = "com.apple.social.tencentweibo", SLServiceTypeLinkedIn: String? = "com.apple.social.linkedin"
@_foreign public enum SLComposeViewControllerResult: Int, Sendable { case cancelled, done }
@_foreign public enum SLRequestMethod: Int, Sendable { case GET, POST, DELETE, PUT }
public typealias SLComposeViewControllerCompletionHandler = (SLComposeViewControllerResult) -> Void
public typealias SLRequestHandler = (Data?, HTTPURLResponse?, (any Error)?) -> Void
open class SLComposeViewController: UIViewController {
    open var serviceType: String? { nil }
    open var completionHandler: SLComposeViewControllerCompletionHandler?
    open class func isAvailable(forServiceType s: String?) -> Bool { false }
    public convenience init?(forServiceType s: String?) { return nil }
    open func setInitialText(_ t: String?) -> Bool { false }
    open func add(_ i: UIImage?) -> Bool { false }
    open func add(_ u: URL?) -> Bool { false }
    open func removeAllImages() -> Bool { false }
    open func removeAllURLs() -> Bool { false }
}
open class SLRequest: NSObject, @unchecked Sendable {
    open var account: ACAccount?
    public let requestMethod: SLRequestMethod, url: URL?, parameters: [AnyHashable: Any]?
    public init?(forServiceType s: String?, requestMethod m: SLRequestMethod, url u: URL?, parameters p: [AnyHashable: Any]?) { (requestMethod, url, parameters) = (m, u, p) }
    open func addMultipartData(_ d: Data?, withName: String?, type: String?, filename: String?) {}
    open func preparedURLRequest() -> URLRequest? { url.map { URLRequest(url: $0) } }
    open func perform(handler f: SLRequestHandler?) { DispatchQueue.main.async { f?(nil, nil, NSError(domain: "SLRequestErrorDomain", code: 1)) } }
}
open class SLComposeSheetConfigurationItem: NSObject { public override init() {}; open var title: String?, value: String?, valuePending = false, tapHandler: (() -> Void)? }
open class SLComposeServiceViewController: UIViewController, UITextViewDelegate {
    public let textView = UITextView()
    open var contentText: String { textView.text }
    open var placeholder: String?, charactersRemaining: NSNumber?, autoCompletionViewController: UIViewController?
    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        textView.delegate = self; textView.font = .preferredFont(forTextStyle: .body); textView.frame = view.bounds; textView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(textView)
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.cancel() })
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Post", primaryAction: UIAction { [weak self] _ in self?.didSelectPost() })
    }
    open override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); validateContent(); presentationAnimationDidFinish() }
    open func presentationAnimationDidFinish() {}
    open func didSelectPost() {}
    open func didSelectCancel() {}
    open func cancel() { didSelectCancel() }
    open func isContentValid() -> Bool { true }
    open func validateContent() { navigationItem.rightBarButtonItem?.isEnabled = isContentValid() }
    open func configurationItems() -> [Any]! { [] }
    open func reloadConfigurationItems() {}
    open func pushConfigurationViewController(_ c: UIViewController!) { navigationController?.pushViewController(c, animated: true) }
    open func popConfigurationViewController() { navigationController?.popViewController(animated: true) }
    open func loadPreviewView() -> UIView! { nil }
    open func textViewDidChange(_ t: UITextView) { validateContent() }
}

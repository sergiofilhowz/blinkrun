import CoreGraphics
@_spi(Modules) import Foundation
import UniformTypeIdentifiers

// A file as the system shows it to somebody who only wants to look at it: for a UIDocumentInteractionController and for QuickLook.

/// One file: a picture that can be made larger, the pages of a PDF, words, or else its sign, name and size
@_spi(Modules) public final class FilePage: UIViewController, UIScrollViewDelegate, UITableViewDataSource, UITableViewDelegate {
    public let url: URL?
    private var picture: UIImageView?, paper: CGPDFDocument?
    fileprivate private(set) var words: UITextView?
    public init(_ u: URL?) { url = u; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }
    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nothing(url) }
        let t = UTType(filenameExtension: url.pathExtension) ?? .data
        func fill(_ v: UIView) { (v.frame, v.autoresizingMask) = (view.bounds, [.flexibleWidth, .flexibleHeight]); view.addSubview(v) }
        if t.conforms(to: .image), let i = UIImage(contentsOfFile: url.path) {
            let s = UIScrollView(), p = UIImageView(image: i)
            (s.delegate, s.maximumZoomScale, s.contentInsetAdjustmentBehavior, p.contentMode) = (self, 8, .never, .scaleAspectFit)
            p.accessibilityLabel = url.lastPathComponent
            p.isAccessibilityElement = true
            fill(s)
            (p.frame, p.autoresizingMask) = (s.bounds, [.flexibleWidth, .flexibleHeight])
            s.addSubview(p)
            picture = p
        } else if t.conforms(to: .pdf), let d = CGPDFDocument(url as CFURL), d.numberOfPages > 0 {
            paper = d
            let l = UITableView()
            (l.dataSource, l.delegate, l.separatorStyle, l.allowsSelection, l.backgroundColor) = (self, self, .none, false, .secondarySystemBackground)
            fill(l)
        } else if t.conforms(to: .text), !t.conforms(to: .rtf), !t.conforms(to: .html), let s = try? String(contentsOf: url, encoding: .utf8) {
            let w = UITextView()
            (w.text, w.font, w.isEditable, w.textContainerInset) = (s, .systemFont(ofSize: 14), false, UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0))
            w.isFindInteractionEnabled = true
            words = w
            fill(w)
        } else { nothing(url) }
    }
    /// Its sign, and what is known of it
    private func nothing(_ u: URL?) {
        var c = UIContentUnavailableConfiguration.empty()
        let f = u.map(Filed.init)
        (c.image, c.text, c.secondaryText) = (f?.sign ?? UIImage(systemName: "doc"), u?.lastPathComponent, f.flatMap { $0.made == .distantPast ? nil : [$0.type.localizedDescription, ByteCountFormatter.string(fromByteCount: Int64($0.size), countStyle: .file)].compactMap { $0 }.joined(separator: "\n") })
        contentUnavailableConfiguration = c
    }
    public func viewForZooming(in s: UIScrollView) -> UIView? { picture }

    // The pages of a PDF, each as wide as the screen
    private final class Sheet: UITableViewCell {
        var page: CGPDFPage?
        let paper = Paper()
        final class Paper: UIView {
            var page: CGPDFPage?
            override func draw(_ r: CGRect) {
                guard let page, let c = UIGraphicsGetCurrentContext() else { return }
                let b = page.getBoxRect(.cropBox), k = bounds.width / max(1, b.width)
                c.translateBy(x: 0, y: bounds.height)
                c.scaleBy(x: k, y: -k)
                c.translateBy(x: -b.minX, y: -b.minY)
                c.drawPDFPage(page)
            }
        }
        override func layoutSubviews() {
            super.layoutSubviews()
            paper.backgroundColor = .white
            if paper.superview == nil { contentView.addSubview(paper) }
            paper.frame = CGRect(x: 0, y: 0, width: bounds.width, height: max(0, bounds.height - 8))
            paper.page = page
            backgroundColor = .clear
        }
    }
    public func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { paper?.numberOfPages ?? 0 }
    public func tableView(_ t: UITableView, heightForRowAt i: IndexPath) -> CGFloat { let b = paper?.page(at: i.row + 1)?.getBoxRect(.cropBox) ?? .zero; return b.width > 0 ? (t.bounds.width * b.height / b.width).rounded() + 8 : 44 }
    public func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = Sheet(style: .default, reuseIdentifier: nil); c.page = paper?.page(at: i.row + 1); c.accessibilityLabel = String(system: "Page {0}", i.row + 1); return c }
}

/// Several files beside each other, with the name of the one that is seen, a way to share it and one to leave. It is put into the controller that
/// an app knows: in a bar of its own, if that one isn't in a stack.
@_spi(Modules) public final class FileScreen: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    public struct Item { let url: URL?, title: String; public init(_ u: URL?, _ t: String?) { (url, title) = (u, t ?? u?.deletingPathExtension().lastPathComponent ?? "") } }
    public var items: [Item] = [], index = 0
    /// What shows a kind that isn't known here
    public var other: (URL) -> UIViewController? = { _ in nil }
    public var closes: () -> Void = {}, turned: (Int) -> Void = { _ in }
    private let pages = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
    private weak var item: UINavigationItem?, top: UIViewController?
    private final class Leaf: UIViewController {
        var at = 0, inner: UIViewController!
        override func viewDidLoad() { super.viewDidLoad(); addChild(inner); (inner.view.frame, inner.view.autoresizingMask) = (view.bounds, [.flexibleWidth, .flexibleHeight]); view.addSubview(inner.view); inner.didMove(toParent: self) }
    }
    public override init() { super.init(); (pages.dataSource, pages.delegate) = (self, self) }
    /// The view of this one has been loaded.
    public func goes(into c: UIViewController) {
        let bare = c.navigationController != nil, inner: UIViewController = bare ? pages : UINavigationController(rootViewController: pages)
        (top, item) = (c, bare ? c.navigationItem : pages.navigationItem)
        c.view.backgroundColor = .systemBackground
        pages.view.backgroundColor = .systemBackground
        c.addChild(inner)
        (inner.view.frame, inner.view.autoresizingMask) = (c.view.bounds, [.flexibleWidth, .flexibleHeight])
        c.view.addSubview(inner.view)
        inner.didMove(toParent: c)
        share.accessibilityIdentifier = "QLOverlayDefaultActionButtonAccessibilityIdentifier"
        if bare { item?.rightBarButtonItem = share } else {
            let x = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [unowned self] _ in closes() })
            (x.accessibilityIdentifier, x.accessibilityLabel) = ("QLOverlayDoneButtonAccessibilityIdentifier", "close")
            item?.leftBarButtonItem = x
            (inner as! UINavigationController).isToolbarHidden = false
        }
        show()
    }
    /// Once more, with what it has now
    public func show() {
        guard item != nil else { return }
        index = max(0, min(index, items.count - 1))
        if let l = leaf(index) { pages.setViewControllers([l], direction: .forward, animated: false) }
        told()
    }
    private func told() {
        let one = items.indices.contains(index) ? items[index] : nil
        item?.title = one?.title
        share.isEnabled = one?.url != nil
        guard top?.navigationController == nil else { return }
        // Words can be searched.
        let words = ((pages.viewControllers?.first as? Leaf)?.inner as? FilePage).flatMap { p in p.loadViewIfNeeded(); return p.words }
        let seeks = words.map { w in UIBarButtonItem(image: UIImage(systemName: "magnifyingglass"), primaryAction: UIAction { [weak w] _ in w?.findInteraction?.presentFindNavigator(showingReplace: false) }) }
        seeks?.accessibilityLabel = String(system: "Search")
        seeks?.accessibilityIdentifier = "QLTextItemViewControllerBarSearchRightButtonAccessibilityIdentifier"
        pages.toolbarItems = [seeks, .flexibleSpace(), share].compactMap { $0 }
    }
    private lazy var share = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [unowned self] _ in shares() })
    private func shares() {
        guard let u = items[index].url else { return }
        let c = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        c.popoverPresentationController?.barButtonItem = share
        top?.present(c, animated: true)
    }
    private func leaf(_ i: Int) -> Leaf? {
        guard items.indices.contains(i) else { return nil }
        let l = Leaf(), c: UIViewController = items[i].url.flatMap(other) ?? FilePage(items[i].url)
        (l.at, l.inner) = (i, c)
        return l
    }
    public func pageViewController(_ p: UIPageViewController, viewControllerBefore c: UIViewController) -> UIViewController? { leaf((c as! Leaf).at - 1) }
    public func pageViewController(_ p: UIPageViewController, viewControllerAfter c: UIViewController) -> UIViewController? { leaf((c as! Leaf).at + 1) }
    public func pageViewController(_ p: UIPageViewController, didFinishAnimating: Bool, previousViewControllers: [UIViewController], transitionCompleted ok: Bool) {
        guard ok, let l = p.viewControllers?.first as? Leaf else { return }
        index = l.at
        told()
        turned(index)
    }
}

@MainActor @preconcurrency public protocol UIDocumentInteractionControllerDelegate: NSObjectProtocol {
    func documentInteractionControllerViewControllerForPreview(_ c: UIDocumentInteractionController) -> UIViewController
    func documentInteractionControllerRectForPreview(_ c: UIDocumentInteractionController) -> CGRect
    func documentInteractionControllerViewForPreview(_ c: UIDocumentInteractionController) -> UIView?
    func documentInteractionControllerWillBeginPreview(_ c: UIDocumentInteractionController)
    func documentInteractionControllerDidEndPreview(_ c: UIDocumentInteractionController)
    func documentInteractionControllerWillPresentOptionsMenu(_ c: UIDocumentInteractionController)
    func documentInteractionControllerDidDismissOptionsMenu(_ c: UIDocumentInteractionController)
    func documentInteractionControllerWillPresentOpenInMenu(_ c: UIDocumentInteractionController)
    func documentInteractionControllerDidDismissOpenInMenu(_ c: UIDocumentInteractionController)
    func documentInteractionController(_ c: UIDocumentInteractionController, willBeginSendingToApplication: String?)
    func documentInteractionController(_ c: UIDocumentInteractionController, didEndSendingToApplication: String?)
}
extension UIDocumentInteractionControllerDelegate {
    public func documentInteractionControllerViewControllerForPreview(_ c: UIDocumentInteractionController) -> UIViewController { UIViewController() }
    public func documentInteractionControllerRectForPreview(_ c: UIDocumentInteractionController) -> CGRect { .zero }
    public func documentInteractionControllerViewForPreview(_ c: UIDocumentInteractionController) -> UIView? { nil }
    public func documentInteractionControllerWillBeginPreview(_ c: UIDocumentInteractionController) {}
    public func documentInteractionControllerDidEndPreview(_ c: UIDocumentInteractionController) {}
    public func documentInteractionControllerWillPresentOptionsMenu(_ c: UIDocumentInteractionController) {}
    public func documentInteractionControllerDidDismissOptionsMenu(_ c: UIDocumentInteractionController) {}
    public func documentInteractionControllerWillPresentOpenInMenu(_ c: UIDocumentInteractionController) {}
    public func documentInteractionControllerDidDismissOpenInMenu(_ c: UIDocumentInteractionController) {}
    public func documentInteractionController(_ c: UIDocumentInteractionController, willBeginSendingToApplication: String?) {}
    public func documentInteractionController(_ c: UIDocumentInteractionController, didEndSendingToApplication: String?) {}
}

@MainActor @preconcurrency open class UIDocumentInteractionController: NSObject {
    open weak var delegate: (any UIDocumentInteractionControllerDelegate)?
    open var url: URL?, annotation: Any?
    private var ownType: String?, ownName: String?
    /// What its file's name says, if the app doesn't
    open var uti: String? { get { ownType ?? url.flatMap { UTType(filenameExtension: $0.pathExtension)?.identifier } } set { ownType = newValue } }
    open var name: String? { get { ownName ?? url?.lastPathComponent } set { ownName = newValue } }
    open var icons: [UIImage] { [Filed(url ?? URL(fileURLWithPath: "/")).sign].compactMap { $0 } }
    open var gestureRecognizers: [UIGestureRecognizer] { unready("the gestures of a UIDocumentInteractionController") }
    public override init() { super.init() }
    public init(url u: URL) { url = u; super.init() }

    /// Over the controller that the delegate names
    private final class Look: UIViewController {
        let screen = FileScreen()
        override func viewDidLoad() { super.viewDidLoad(); screen.goes(into: self) }
    }
    private weak var open: UIViewController?
    @discardableResult open func presentPreview(animated: Bool) -> Bool {
        var says = Says(delegate)
        guard let delegate, let url, says.has("documentInteractionControllerViewControllerForPreview:") else { return false }
        let c = Look(), from = delegate.documentInteractionControllerViewControllerForPreview(self)
        c.modalPresentationStyle = .fullScreen
        c.screen.items = [FileScreen.Item(url, ownName)]
        c.screen.closes = { [self, weak c] in c?.presentingViewController?.dismiss(animated: true) { delegate.documentInteractionControllerDidEndPreview(self) } }
        delegate.documentInteractionControllerWillBeginPreview(self)
        if let n = from as? UINavigationController { n.pushViewController(c, animated: animated) } else { from.present(c, animated: animated) }
        open = c
        return true
    }
    open func dismissPreview(animated: Bool) { guard let c = open as? Look else { return }; c.presentingViewController?.dismiss(animated: animated) { [self] in delegate?.documentInteractionControllerDidEndPreview(self) } }

    /// Shows it, among what can be done with it, if the delegate says over what.
    private final class LooksAt: UIActivity {
        private let own: UIDocumentInteractionController
        init(_ c: UIDocumentInteractionController) { own = c; super.init() }
        override var activityTitle: String? { String(system: "Quick Look") }
        override var activityImage: UIImage? { UIImage(systemName: "eye") }
        override func canPerform(withActivityItems a: [Any]) -> Bool { var says = Says(own.delegate); return says.has("documentInteractionControllerViewControllerForPreview:") }
        override func perform() { activityDidFinish(true); DispatchQueue.main.async { [own] in own.presentPreview(animated: true) } }
    }
    /// The sheet that shares it. There is no other app on this phone that could open it.
    private func menu(_ v: UIView?, _ r: CGRect, _ b: UIBarButtonItem?, _ animated: Bool, looks: Bool = false, _ gone: @escaping () -> Void) -> Bool {
        guard let url, let from = (v?.window ?? UIWindow.seen.last)?.rootViewController else { return false }
        let c = UIActivityViewController(activityItems: [url], applicationActivities: looks ? [LooksAt(self)] : nil)
        if let p = c.popoverPresentationController { (p.sourceView, p.sourceRect, p.barButtonItem) = (v, r, b) }
        c.completionWithItemsHandler = { _, _, _, _ in gone() }
        sequence(first: from) { $0.presentedViewController }.reversed().first!.present(c, animated: animated)
        open = c
        return true
    }
    private func options(_ v: UIView?, _ r: CGRect, _ b: UIBarButtonItem?, _ animated: Bool) -> Bool {
        delegate?.documentInteractionControllerWillPresentOptionsMenu(self)
        return menu(v, r, b, animated, looks: true) { [self] in delegate?.documentInteractionControllerDidDismissOptionsMenu(self) }
    }
    @discardableResult open func presentOptionsMenu(from r: CGRect, in v: UIView, animated: Bool) -> Bool { options(v, r, nil, animated) }
    @discardableResult open func presentOptionsMenu(from b: UIBarButtonItem, animated: Bool) -> Bool { options(nil, .zero, b, animated) }
    @discardableResult open func presentOpenInMenu(from r: CGRect, in v: UIView, animated: Bool) -> Bool { false }
    @discardableResult open func presentOpenInMenu(from b: UIBarButtonItem, animated: Bool) -> Bool { false }
    open func dismissMenu(animated: Bool) { if open is UIActivityViewController { open?.presentingViewController?.dismiss(animated: animated) } }
}

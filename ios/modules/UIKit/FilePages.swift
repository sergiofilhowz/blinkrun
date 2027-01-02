import CoreGraphics
@_spi(Modules) import Foundation
import UniformTypeIdentifiers

// A file as the system shows it to somebody who only wants to look at it: for a UIDocumentInteractionController and for QuickLook.

/// One file: a picture that can be made larger, the pages of a PDF, words, or else its name, kind and size
@_spi(Modules) public final class FilePage: UIViewController, UIScrollViewDelegate {
    public let url: URL?
    private let name: String
    private var picture: UIImageView?, paper: Paper?
    fileprivate private(set) var words: UITextView?
    fileprivate var isPicture: Bool { picture != nil }
    /// Somebody can look for words in it.
    fileprivate var hasWords: Bool { words != nil || paper != nil }
    public init(_ u: URL?, _ n: String? = nil) { (url, name) = (u, n ?? u?.deletingPathExtension().lastPathComponent ?? ""); super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }
    public override func viewDidLoad() {
        super.viewDidLoad()
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nothing(url) }
        let t = UTType(filenameExtension: url.pathExtension) ?? .data
        func fill(_ v: UIScrollView) { (v.frame, v.autoresizingMask) = (view.bounds, [.flexibleWidth, .flexibleHeight]); v.topEdgeEffect.style = .hard; view.addSubview(v) }
        if t.conforms(to: .image), let i = UIImage(contentsOfFile: url.path) {
            let s = UIScrollView(), p = UIImageView(image: i)
            (s.delegate, s.maximumZoomScale, s.contentInsetAdjustmentBehavior) = (self, 8, .never)
            (p.accessibilityLabel, p.accessibilityIdentifier, p.isAccessibilityElement) = (name, "QLImageItemViewControllerImageViewAccessibilityIdentifier", true)
            fill(s)
            s.addSubview(p)
            picture = p
        } else if t.conforms(to: .pdf), let d = CGPDFDocument(url as CFURL), d.numberOfPages > 0 {
            let s = UIScrollView(), p = Paper(d)
            // Measured: the first page begins at the top of the screen, under the bar.
            s.contentInsetAdjustmentBehavior = .never
            s.accessibilityIdentifier = "QLPDFViewControllerViewAccessibilityIdentifier"
            fill(s)
            s.addSubview(p)
            paper = p
        } else if t.conforms(to: .text), !t.conforms(to: .rtf), !t.conforms(to: .html), let s = try? String(contentsOf: url, encoding: .utf8) {
            let w = UITextView()
            (w.text, w.font, w.isEditable, w.textContainerInset) = (s, .systemFont(ofSize: 14), false, UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0))
            w.isFindInteractionEnabled = true
            words = w
            fill(w)
        } else { nothing(url) }
    }
    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let picture, let s = picture.superview as? UIScrollView, let i = picture.image, s.bounds.size != room, i.size.width > 0, i.size.height > 0 {
            room = s.bounds.size
            s.zoomScale = 1
            let k = min(room.width / i.size.width, (room.height - Self.spare) / i.size.height)
            picture.frame = CGRect(x: 0, y: 0, width: i.size.width * k, height: i.size.height * k)
            s.contentSize = picture.frame.size
            centers(s)
        }
        guard let paper, let s = paper.superview as? UIScrollView, paper.frame.width != view.bounds.width else { return }
        paper.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: paper.lays(view.bounds.width))
        s.contentSize = paper.frame.size
    }
    /// A picture is as large as it can be in this room, but for so much of its height: measured.
    private var room = CGSize.zero
    private static let spare: CGFloat = 101.33
    /// What is smaller than the screen lies in its middle.
    private func centers(_ s: UIScrollView) {
        let x = max(0, (s.bounds.width - s.contentSize.width) / 2), y = max(0, (s.bounds.height - s.contentSize.height) / 2), i = UIEdgeInsets(top: y, left: x, bottom: y, right: x)
        if s.contentInset != i { s.contentInset = i }
        if x > 0 { s.contentOffset.x = -x }
        if y > 0 { s.contentOffset.y = -y }
    }
    public func scrollViewDidZoom(_ s: UIScrollView) { centers(s) }
    /// What is known of it. Measured: the sign of its kind has its place over that, and isn't there.
    private func nothing(_ u: URL?) {
        let f = u.map(Filed.init), all = [name] + (f.flatMap { $0.made == .distantPast ? nil : [$0.type.localizedDescription ?? String(system: "data"), ByteCountFormatter.string(fromByteCount: Int64($0.size), countStyle: .file)] } ?? [])
        let title = UILabel(), rest = UILabel()
        (title.text, title.font, title.textAlignment) = (u == nil ? String(system: "No file to preview") : all[0], .boldSystemFont(ofSize: 22), .center)
        (rest.text, rest.font, rest.textColor, rest.textAlignment, rest.numberOfLines) = (all.dropFirst().joined(separator: "\n"), .systemFont(ofSize: 16), .secondaryLabel, .center, 0)
        for l in [title, rest] { l.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(l); l.centerXAnchor.constraint(equalTo: view.centerXAnchor).isActive = true; l.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -32).isActive = true }
        NSLayoutConstraint.activate([u == nil ? title.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor, constant: -27) : title.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor, constant: -33.67), rest.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 3)])
    }
    public func viewForZooming(in s: UIScrollView) -> UIView? { picture }
    /// Two taps make a picture as high, or as wide, as there is room, and small again.
    fileprivate func zooms(_ g: UITapGestureRecognizer) {
        guard let picture, let s = picture.superview as? UIScrollView else { return }
        guard s.zoomScale == s.minimumZoomScale else { return s.setZoomScale(s.minimumZoomScale, animated: true) }
        let size = picture.bounds.size, fits = max(s.bounds.width / size.width, (s.bounds.height - Self.spare) / size.height)
        // One that fills both already: a guess.
        let k = min(s.maximumZoomScale, fits > 1.05 ? fits : 2), p = g.location(in: picture), z = CGSize(width: s.bounds.width / k, height: s.bounds.height / k)
        s.zoom(to: CGRect(x: p.x - z.width / 2, y: p.y - z.height / 2, width: z.width, height: z.height), animated: true)
    }

    /// The pages of a PDF one under the other: as PDFKit puts them, 4.75 of their own units over and under each and 4 beside them, all as wide as the
    /// screen. Only those that are seen are drawn.
    private final class Paper: UIView {
        private let all: [Page]
        private final class Page: UIView {
            let page: CGPDFPage, box: CGRect
            init(_ p: CGPDFPage, _ n: Int) {
                (page, box) = (p, p.getBoxRect(.cropBox))
                super.init(frame: .zero)
                backgroundColor = .white
                (layer.shadowColor, layer.shadowOpacity, layer.shadowRadius, layer.shadowOffset) = (UIColor.black.cgColor, 0.1, 3, .zero)
                (accessibilityLabel, isAccessibilityElement) = (String(system: "Page {0}", n), true)
            }
            required init?(coder: NSCoder) { nil }
            override func draw(_ r: CGRect) {
                guard let c = UIGraphicsGetCurrentContext() else { return }
                let k = bounds.width / max(1, box.width)
                c.translateBy(x: 0, y: bounds.height)
                c.scaleBy(x: k, y: -k)
                c.translateBy(x: -box.minX, y: -box.minY)
                c.drawPDFPage(page)
            }
        }
        init(_ d: CGPDFDocument) {
            all = (1...d.numberOfPages).compactMap { n in d.page(at: n).map { Page($0, n) } }
            super.init(frame: .zero)
            backgroundColor = UIColor(white: 0.98, alpha: 1)
            all.forEach(addSubview)
        }
        required init?(coder: NSCoder) { nil }
        /// Where each page is on a screen so wide, and how high that makes all of them
        func lays(_ w: CGFloat) -> CGFloat {
            let k = w / ((all.map(\.box.width).max() ?? 0) + 8)
            return all.reduce(0) { y, p in
                let s = CGSize(width: p.box.width * k, height: p.box.height * k)
                p.frame = CGRect(x: (w - s.width) / 2, y: y + 4.75 * k, width: s.width, height: s.height)
                return y + (p.box.height + 9.5) * k
            }
        }
    }
}

/// Several files beside each other, with the name of the one that is seen, a way to share it and one to leave. It is put into the controller that
/// an app knows: in a bar of its own, if that one isn't in a stack. A picture is there without any bar, on black, until a finger taps.
@_spi(Modules) public final class FileScreen: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    public struct Item { let url: URL?, title: String; public init(_ u: URL?, _ t: String?) { (url, title) = (u, t ?? u?.deletingPathExtension().lastPathComponent ?? "") } }
    /// How many there are, and each of them, which is asked for when it or the one before it shows
    public var count = 0, item: (Int) -> Item = { _ in Item(nil, nil) }, index = 0
    /// What shows a kind that isn't known here
    public var other: (URL) -> UIViewController? = { _ in nil }
    public var closes: () -> Void = {}, turned: (Int) -> Void = { _ in }
    /// There are no bars now, not even the phone's own.
    public private(set) var isBare = false
    private let pages = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
    private weak var bar: UINavigationItem?, top: UIViewController?
    private var own: UINavigationController?
    private final class Leaf: UIViewController {
        var at = 0, inner: UIViewController!
        override func viewDidLoad() { super.viewDidLoad(); addChild(inner); (inner.view.frame, inner.view.autoresizingMask) = (view.bounds, [.flexibleWidth, .flexibleHeight]); view.addSubview(inner.view); inner.didMove(toParent: self) }
    }
    public override init() { super.init(); (pages.dataSource, pages.delegate) = (self, self) }
    /// The view of this one has been loaded.
    public func goes(into c: UIViewController) {
        let pushed = c.navigationController != nil
        own = pushed ? nil : UINavigationController(rootViewController: pages)
        let inner: UIViewController = own ?? pages
        (top, bar) = (c, pushed ? c.navigationItem : pages.navigationItem)
        c.view.accessibilityIdentifier = "QLPreviewControllerView"
        c.addChild(inner)
        (inner.view.frame, inner.view.autoresizingMask) = (c.view.bounds, [.flexibleWidth, .flexibleHeight])
        c.view.addSubview(inner.view)
        inner.didMove(toParent: c)
        share.accessibilityIdentifier = "QLOverlayDefaultActionButtonAccessibilityIdentifier"
        if !pushed {
            let x = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [unowned self] _ in closes() })
            (x.accessibilityIdentifier, x.accessibilityLabel) = ("QLOverlayDoneButtonAccessibilityIdentifier", "close")
            bar?.leftBarButtonItem = x
        }
        let one = UITapGestureRecognizer(target: self, action: #selector(taps)), two = UITapGestureRecognizer(target: self, action: #selector(tapsTwice))
        two.numberOfTapsRequired = 2
        one.require(toFail: two)
        for g in [one, two] { g.cancelsTouchesInView = false; pages.view.addGestureRecognizer(g) }
        show()
        if own != nil, page?.isPicture == true { bares(true, false) }
    }
    @objc private func taps() { if own != nil { bares(!isBare, true) } }
    @objc private func tapsTwice(_ g: UITapGestureRecognizer) { page?.zooms(g) }
    private func bares(_ b: Bool, _ moves: Bool) {
        isBare = b
        own?.setNavigationBarHidden(b, animated: moves)
        own?.setToolbarHidden(b || pages.toolbarItems?.isEmpty != false, animated: moves)
        top?.setNeedsStatusBarAppearanceUpdate()
        if moves { UIView.animate(withDuration: 0.25) { self.grounds() } } else { grounds() }
    }
    private func grounds() { let c: UIColor = isBare && page?.isPicture == true ? .black : .systemBackground; top?.view.backgroundColor = c; pages.view.backgroundColor = c }
    /// What shows the file that is seen, if that is known here
    private var page: FilePage? { let p = (pages.viewControllers?.first as? Leaf)?.inner as? FilePage; p?.loadViewIfNeeded(); return p }
    /// Once more, with what it has now
    public func show() {
        guard bar != nil else { return }
        index = max(0, min(index, count - 1))
        if let l = leaf(index) { pages.setViewControllers([l], direction: .forward, animated: false) } else { let l = Leaf(); l.inner = FilePage(nil); pages.setViewControllers([l], direction: .forward, animated: false) }
        told()
    }
    private func told() {
        let one = count > 0 ? item(index) : nil, page = page
        if index + 1 < count { _ = item(index + 1) }
        pages.setContentScrollView(page?.view.subviews.first as? UIScrollView)
        bar?.title = one?.title
        bar?.titleMenuProvider = one == nil ? nil : { _ in unready("the menu of a file's title") }
        share.isEnabled = one?.url != nil
        // What has words has a way to look for them at the bottom, and there what shares it is too.
        let seeks = own == nil || page?.hasWords != true ? nil : UIBarButtonItem(image: UIImage(systemName: "magnifyingglass"), primaryAction: UIAction { [weak page] _ in
            if let w = page?.words { w.findInteraction?.presentFindNavigator(showingReplace: false) } else { unready("looking for words in the pages of a file") }
        })
        seeks?.accessibilityLabel = String(system: "Search")
        seeks?.accessibilityIdentifier = "QLTextItemViewControllerBarSearchRightButtonAccessibilityIdentifier"
        bar?.rightBarButtonItem = seeks == nil && one != nil ? share : nil
        pages.toolbarItems = seeks.map { [$0, .flexibleSpace(), share] }
        own?.isToolbarHidden = isBare || seeks == nil
        grounds()
    }
    private lazy var share = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [unowned self] _ in shares() })
    private func shares() {
        guard let u = item(index).url else { return }
        let c = UIActivityViewController(activityItems: [u], applicationActivities: nil)
        c.popoverPresentationController?.barButtonItem = share
        top?.present(c, animated: true)
    }
    private func leaf(_ i: Int) -> Leaf? {
        guard i >= 0, i < count else { return nil }
        let l = Leaf(), one = item(i), c: UIViewController = one.url.flatMap(other) ?? FilePage(one.url, one.title)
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

    /// Over the controller that the delegate names, out of the view that it names
    private final class Look: UIViewController {
        let screen = FileScreen()
        var source: () -> UIView? = { nil }
        override func viewDidLoad() { super.viewDidLoad(); screen.goes(into: self) }
        override var prefersStatusBarHidden: Bool { screen.isBare }
        override func grower(goes: Bool, over near: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { grows(from: source()); return super.grower(goes: goes, over: near) }
    }
    private weak var open: UIViewController?
    @discardableResult open func presentPreview(animated: Bool) -> Bool {
        var says = Says(delegate)
        guard let delegate, let url, says.has("documentInteractionControllerViewControllerForPreview:") else { return false }
        let c = Look(), from = delegate.documentInteractionControllerViewControllerForPreview(self)
        c.modalPresentationStyle = .fullScreen
        (c.screen.count, c.screen.item) = (1, { [ownName] _ in FileScreen.Item(url, ownName) })
        c.source = { [unowned self, weak delegate] in delegate?.documentInteractionControllerViewForPreview(self) }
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

import CoreGraphics
@_spi(Modules) import Foundation

// The sheet that shares: what is shared at its head, and what can be done with it, the system's own actions and the app's.
// Where things are and how large is as it was measured on a phone. Other apps stand in its first row: there are none here, and
// whoever picks one is told so.

@MainActor @preconcurrency open class UIActivity: NSObject {
    @_foreign("UIActivityType") public nonisolated struct ActivityType: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        private init(own: String) { rawValue = "com.apple.UIKit.activity." + own }
        public static let postToTwitter = Self(own: "PostToTwitter"), postToWeibo = Self(own: "PostToWeibo"), postToVimeo = Self(own: "PostToVimeo"), postToFlickr = Self(own: "PostToFlickr"), postToTencentWeibo = Self(own: "TencentWeibo")
        public static let postToFacebook = Self(own: "PostToFacebook"), message = Self(own: "Message"), mail = Self(own: "Mail"), print = Self(own: "Print"), copyToPasteboard = Self(own: "CopyToPasteboard"), assignToContact = Self(own: "AssignToContact"), saveToCameraRoll = Self(own: "SaveToCameraRoll"), addToReadingList = Self(own: "AddToReadingList")
        public static let airDrop = Self(own: "AirDrop"), openInIBooks = Self(own: "OpenInIBooks"), markupAsPDF = Self(own: "MarkupAsPDF"), sharePlay = Self(own: "SharePlay"), collaborationInviteWithLink = Self(own: "CollaborationInviteWithLink"), collaborationCopyLink = Self(own: "CollaborationCopyLink"), addToHomeScreen = Self(own: "AddToHomeScreen")
    }
    @_foreign public nonisolated enum Category: Int, Sendable { case action, share }
    public override init() { super.init() }
    open class var activityCategory: Category { .action }
    open var activityType: ActivityType? { nil }
    open var activityTitle: String? { nil }
    open var activityImage: UIImage? { nil }
    open func canPerform(withActivityItems: [Any]) -> Bool { false }
    open func prepare(withActivityItems: [Any]) {}
    /// A screen of its own, that is shown instead of asking it to do its work.
    open var activityViewController: UIViewController? { nil }
    open func perform() { activityDidFinish(true) }
    open func activityDidFinish(_ done: Bool) { let f = finished; finished = nil; f?(done) }
    fileprivate var finished: ((Bool) -> Void)?
}

/// Gives what is shared when it is known what is done with it.
@MainActor @preconcurrency public protocol UIActivityItemSource: NSObjectProtocol {
    func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any
    func activityViewController(_ c: UIActivityViewController, itemForActivityType: UIActivity.ActivityType?) -> Any?
    func activityViewController(_ c: UIActivityViewController, subjectForActivityType: UIActivity.ActivityType?) -> String
    func activityViewController(_ c: UIActivityViewController, dataTypeIdentifierForActivityType: UIActivity.ActivityType?) -> String
    func activityViewController(_ c: UIActivityViewController, thumbnailImageForActivityType: UIActivity.ActivityType?, suggestedSize: CGSize) -> UIImage?
}
/// What tells of a page or of a thing what stands at the head of the sheet. Who makes such is a module over this one.
@_spi(Modules) public protocol Introduces: NSObject { var introduced: (title: String?, from: URL?, icon: NSItemProvider?, picture: NSItemProvider?) { get } }
extension UIActivityItemSource {
    public func activityViewController(_ c: UIActivityViewController, subjectForActivityType: UIActivity.ActivityType?) -> String { "" }
    public func activityViewController(_ c: UIActivityViewController, dataTypeIdentifierForActivityType: UIActivity.ActivityType?) -> String { "" }
    public func activityViewController(_ c: UIActivityViewController, thumbnailImageForActivityType: UIActivity.ActivityType?, suggestedSize: CGSize) -> UIImage? { nil }
}
/// Makes what is shared away from the main thread, as one of its queue's.
open class UIActivityItemProvider: Operation, UIActivityItemSource, @unchecked Sendable {
    public let placeholderItem: Any?
    nonisolated(unsafe) public private(set) var activityType: UIActivity.ActivityType?
    nonisolated(unsafe) private var made: Any?
    public init(placeholderItem p: Any) { placeholderItem = p; super.init() }
    open var item: Any { placeholderItem ?? "" }
    open override func main() { made = item }
    public func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any { placeholderItem ?? "" }
    public func activityViewController(_ c: UIActivityViewController, itemForActivityType t: UIActivity.ActivityType?) -> Any? { activityType = t; if made == nil, !isFinished, !isExecuting { start() }; return made }
}

/// A copy of something, or the thing itself for several people
@_foreign public nonisolated enum UIActivityCollaborationMode: Int, Sendable { case sendCopy, collaborate }
@MainActor @preconcurrency open class UIActivityViewController: UIViewController {
    public typealias CompletionWithItemsHandler = (UIActivity.ActivityType?, Bool, [Any]?, (any Error)?) -> Void
    public private(set) var activityItems: [Any]
    /// Why something can't be worked on together, or only so
    @MainActor @preconcurrency public final class CollaborationModeRestriction: NSObject, NSCopying {
        public let disabledMode: UIActivityCollaborationMode, alertTitle: String?, alertMessage: String?, alertDismissButtonTitle: String?, alertRecoverySuggestionButtonTitle: String?, alertRecoverySuggestionButtonLaunchURL: URL?
        private init(_ m: UIActivityCollaborationMode, _ t: String?, _ s: String?, _ d: String?, _ r: String?, _ u: URL?) { (disabledMode, alertTitle, alertMessage, alertDismissButtonTitle, alertRecoverySuggestionButtonTitle, alertRecoverySuggestionButtonLaunchURL) = (m, t, s, d, r, u); super.init() }
        public convenience init(disabledMode: UIActivityCollaborationMode) { self.init(disabledMode, nil, nil, nil, nil, nil) }
        public convenience init(disabledMode: UIActivityCollaborationMode, alertTitle: String, alertMessage: String) { self.init(disabledMode, alertTitle, alertMessage, nil, nil, nil) }
        public convenience init(disabledMode: UIActivityCollaborationMode, alertTitle: String, alertMessage: String, alertDismissButtonTitle: String) { self.init(disabledMode, alertTitle, alertMessage, alertDismissButtonTitle, nil, nil) }
        public convenience init(disabledMode: UIActivityCollaborationMode, alertTitle: String, alertMessage: String, alertDismissButtonTitle: String, alertRecoverySuggestionButtonTitle: String, alertRecoverySuggestionButtonLaunchURL url: URL) { self.init(disabledMode, alertTitle, alertMessage, alertDismissButtonTitle, alertRecoverySuggestionButtonTitle, url) }
        public required init?(coder: NSCoder) { unready("a restriction of a collaboration out of an archive") }
        public func copy(with zone: NSZone? = nil) -> Any { self }
    }
    private let own: [UIActivity]
    open var excludedActivityTypes: [UIActivity.ActivityType]?, completionWithItemsHandler: CompletionWithItemsHandler?, allowsProminentActivity = true, excludedActivitySectionTypes: UIActivitySectionTypes = []
    public init(activityItems: [Any], applicationActivities: [UIActivity]?) {
        self.activityItems = activityItems
        own = applicationActivities ?? []
        super.init(nibName: nil, bundle: nil)
        // It says that it is a popover, on a phone too.
        modalPresentationStyle = .popover
        sheet.detents = [.medium(), .large()]
        // It stands at the lower edge of a phone on its side too.
        sheet.prefersEdgeAttachedInCompactHeight = true
        sheet.chose = { [weak self] _ in self?.page.again() }
    }
    public required init?(coder: NSCoder) { unready("a share sheet out of an archive") }

    /// What each thing that is shared is before it is known what for
    private lazy var shown = placeholders
    /// What the first of them says of itself
    private var told: (any Introduces)? { (activityItems.first as? any UIActivityItemSource).flatMap { _message($0, "activityViewControllerLinkMetadata:", 0)?($0, self, nil) as? any Introduces } ?? activityItems.first as? any Introduces }
    private var placeholders: [Any] { activityItems.map { ($0 as? any UIActivityItemSource)?.activityViewControllerPlaceholderItem(self) ?? $0 } }
    /// What can be done with it: the app's own come right after what copies it.
    private lazy var all = able
    private var able: [UIActivity] {
        let system: [UIActivity] = [Copies(), SavesPicture(), Elsewhere.contact, Elsewhere.markup, Prints(), Elsewhere.safari, Elsewhere.reading, Elsewhere.album, Elsewhere.face, SavesFile()]
        return ([system[0]] + own.filter { type(of: $0).activityCategory == .action } + system.dropFirst()).filter(may)
    }
    /// Whom it can be given to
    private var takers: [UIActivity] { own.filter { type(of: $0).activityCategory == .share }.filter(may) }
    private func may(_ a: UIActivity) -> Bool { a.activityType.map { excludedActivityTypes?.contains($0) != true } != false && a.canPerform(withActivityItems: shown) }
    /// One of those that come later, in their order, and what the app calls all of it
    var name: String?
    /// What the app shows of it
    var face: UIImage? { didSet { if let face { page.head.show(face) } } }
    private var late: [Int: Any] = [:]
    func brings(_ o: Any, at i: Int) {
        late[i] = o
        activityItems = late.sorted { $0.key < $1.key }.map(\.value)
        // What can be done goes by what is shown.
        shown = placeholders
        all = able
        if isViewLoaded { fill(); stage?.setNeedsLayout() }
    }
    private let page = SharePage()
    open override func loadView() { view = page }
    open override func viewDidLoad() {
        super.viewDidLoad()
        page.accessibilityIdentifier = "ActivityListView"
        page.isUp = { [weak self] in self?.isMore == true }
        page.fills = { [weak self] in self?.fill(); self?.stage?.setNeedsLayout() }
        page.takes = { [weak self] in self?.take($0) }
        page.grows = { [weak self] in if let self { self.sheet.selectedDetentIdentifier = self.isMore ? .medium : .large; self.page.again(); self.sheet.invalidateDetents() } }
        page.head.close.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true) { self?.leftByHand() } }, for: .touchUpInside)
        fill()
    }
    private func fill() {
        // A link says the most of what there is.
        let links = shown.filter { ($0 as? URL)?.isFileURL == false }
        page.head.show(links.first ?? shown.first, name)
        told.map(page.head.show)
        if let face { page.head.show(face) }
        let isPaper = (shown.first as? URL).map { $0.isFileURL && UTType(filenameExtension: $0.pathExtension)?.conforms(to: .pdf) == true } == true
        page.fill(takers, all, others: [isPaper ? .preview : .reminders] + (!links.isEmpty && links.count == shown.count ? [.safari] : []))
    }
    /// It stands as high as the screen lets it. There it has a row for each thing that there was no room for.
    private var isMore: Bool { sheet.selectedDetentIdentifier == .large || isBig }
    /// For who reads large letters it is always that high.
    var isBig: Bool { (stage ?? viewIfLoaded)?.traitCollection.preferredContentSizeCategory.isAccessibilityCategory ?? UITraitCollection.current.preferredContentSizeCategory.isAccessibilityCategory }
    func hasMore(_ wide: CGFloat) -> Bool { loadViewIfNeeded(); return all.count > SharePage.columns(wide) }
    func low(_ wide: CGFloat) -> CGFloat { SharePage.edge(wide) + 80 + 122 + 403 / 3 }
    /// How wide it is in a screen: on its side it leaves a tenth of that free at both sides.
    static func wide(_ screen: CGSize) -> CGFloat { screen.width > screen.height ? screen.width * 0.8 : screen.width - 18 }
    private var asked: CGSize?
    open override var preferredContentSize: CGSize {
        get { asked ?? { () -> CGSize in let s = UIScreen.main.bounds.size, w = Self.wide(s); return isBig ? s : CGSize(width: w, height: low(w)) }() }
        set { asked = newValue; super.preferredContentSize = newValue }
    }
    /// Told when it is gone.
    override func leftByHand() { ends(nil, false) }
    private func ends(_ t: UIActivity.ActivityType?, _ done: Bool) { let f = completionWithItemsHandler; completionWithItemsHandler = nil; f?(t, done, nil, nil) }
    private func take(_ a: UIActivity) {
        let items = activityItems.compactMap { i in if let s = i as? any UIActivityItemSource { return s.activityViewController(self, itemForActivityType: a.activityType) }; return i }
        a.prepare(withActivityItems: items)
        a.finished = { [self] done in
            // An action that came to nothing leaves the sheet where it is. Of one that is done the app hears when the sheet is gone.
            guard done, let below = presentingViewController else { return ends(a.activityType, done) }
            below.dismiss(animated: true) { self.ends(a.activityType, done) }
        }
        // What asks for the pictures does so when the sheet is gone.
        if a is SavesPicture, let below = presentingViewController { a.finished = { self.ends(a.activityType, $0) }; return below.dismiss(animated: true) { a.perform() } }
        if let c = a.activityViewController { present(c, animated: true) } else { a.perform() }
    }
}
@_foreign public nonisolated struct UIActivitySectionTypes: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let peopleSuggestions = Self(rawValue: 1) }

/// All that is in the sheet. In glass it is made of the glass; as high as the screen it is a page. In large letters all that it does stands in rows.
private final class SharePage: UIView {
    enum Other { case reminders, preview, safari }
    let head = ShareHead()
    private let scroll = UIScrollView(), apps = UIScrollView(), edit = UIButton(configuration: .glass())
    private var takers: [ShareCell] = [], doers: [ShareCell] = [], rows: [ShareCell] = [], lines = [ShareLine(), ShareLine()], groups = [ShareLine(), ShareLine()]
    private lazy var grow = ShareCell(ShareSign("chevron.down", 30), String(system: "View More"))
    private var given: ([UIActivity], [UIActivity], [Other]) = ([], [], []), many = 4
    var isUp: () -> Bool = { false }, takes: (UIActivity) -> Void = { _ in }, grows: () -> Void = {}, fills: () -> Void = {}
    /// How many round buttons there is room for. Where between both it changes isn't measured.
    static func columns(_ wide: CGFloat) -> Int { wide > 500 ? 6 : 4 }
    /// How far all stands from its edges, which goes by the room that its round buttons leave
    static func edge(_ wide: CGFloat) -> CGFloat { let n = CGFloat(columns(wide)); return px((wide - 66 * n - 12) / (n + 1) + 6) }
    static func px(_ x: CGFloat) -> CGFloat { (x * 3 - 0.01).rounded(.up) / 3 }
    private var isBig: Bool { traitCollection.preferredContentSizeCategory.isAccessibilityCategory }
    /// A phone on its side has the head of it lower.
    private var top: CGFloat { isUp() ? 10 : bounds.width > 500 ? 24 : 0 }
    private var side: CGFloat { isBig ? 16 : Self.edge(bounds.width) }
    init() {
        super.init(frame: .zero)
        scroll.contentInsetAdjustmentBehavior = .never
        (apps.contentInsetAdjustmentBehavior, apps.clipsToBounds, apps.showsHorizontalScrollIndicator) = (.never, false, false)
        edit.configuration?.title = String(system: "Edit Actions")
        edit.accessibilityIdentifier = "editButton"
        edit.addAction(UIAction { _ in unready("putting the actions of a share sheet in another order") }, for: .touchUpInside)
        grow.addAction(UIAction { [weak self] _ in self?.grows() }, for: .touchUpInside)
        groups.forEach { ($0.corner, $0.isUserInteractionEnabled) = (26, false) }
        lines.forEach(scroll.addSubview)
        scroll.addSubview(apps)
        addSubview(scroll)
        addSubview(head)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (v: SharePage, _) in v.fills() }
    }
    required init?(coder: NSCoder) { nil }
    func fill(_ to: [UIActivity], _ all: [UIActivity], others: [Other]) {
        (takers + doers + rows).forEach { $0.removeFromSuperview() }
        given = (to, all, others)
        let big = isBig
        func cell(_ a: UIActivity, _ v: UIView, _ l: ShareCell.Lies) -> ShareCell {
            let c = ShareCell(v, a.activityTitle ?? "", l)
            c.addAction(UIAction { [weak self] _ in self?.takes(a) }, for: .touchUpInside)
            return c
        }
        func other(_ o: Other?) -> ShareCell {
            let n = switch o { case .reminders: String(system: "Reminders"); case .preview: String(system: "Preview"); case .safari: "Safari"; case nil: String(system: "More") }
            let c = ShareCell(ShareTile(o), n, big ? .wide : .under)
            c.addAction(UIAction { _ in unready(o == nil ? "another app to share with" : "sharing with \(n)") }, for: .touchUpInside)
            return c
        }
        takers = others.map { other($0) } + to.map { cell($0, ShareTile($0.activityImage), big ? .wide : .under) } + [other(nil)]
        takers.forEach { $0.name = "shareCell"; apps.addSubview($0) }
        doers = big ? [] : all.map { cell($0, ShareSign($0), .under) }
        rows = (big ? all[...] : all.dropFirst(many - 1)).map { cell($0, ShareSign($0, big ? .large : .small), big ? .largeRow : .row) }
        again()
    }
    /// It went up or down, and shows its rows or not.
    func again() {
        let up = isUp(), tight = doers.count > many, lists = up && (tight || isBig)
        backgroundColor = up ? .systemBackground : nil
        (head.isPage, head.isBig, head.top) = (up, isBig, top)
        grow.name(String(system: up ? "View Less" : "View More"), ShareSign(up ? "chevron.up" : "chevron.down", 30))
        let all = (tight ? doers.prefix(many - 1) + [grow] : doers) + (lists ? rows : [])
        for c in doers + rows + [grow] { if all.contains(c) { if c.superview == nil { scroll.addSubview(c) } } else { c.removeFromSuperview() } }
        if lists { groups.prefix(isBig ? 2 : 1).forEach { scroll.insertSubview($0, at: 0) }; scroll.addSubview(edit) } else { (groups + [edit]).forEach { $0.removeFromSuperview() } }
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, n = Self.columns(w), big = isBig
        if n != many { many = n; fill(given.0, given.1, others: given.2) }
        let edge = side, step = Self.px((w - 2 * (edge - 8) - 82) / CGFloat(n - 1)), safe = safeAreaInsets.top, head = safe + (big ? 18 : edge) + 80
        self.head.top = top
        self.head.frame = CGRect(x: 0, y: safe, width: w, height: head - safe)
        scroll.frame = CGRect(x: 0, y: head, width: w, height: bounds.height - head)
        let from = big ? edge : edge - 8, one = big ? CGSize(width: 252, height: 121) : CGSize(width: 82, height: 361 / 3), by = big ? 268 : step
        apps.frame = CGRect(x: from, y: 0, width: w - 2 * from, height: 121)
        apps.contentSize = CGSize(width: CGFloat(takers.count - 1) * by + one.width, height: 121)
        for (i, c) in takers.enumerated() { c.frame = CGRect(origin: CGPoint(x: CGFloat(i) * by, y: 0), size: one) }
        let round = doers.count > n ? doers.prefix(n - 1) + [grow] : doers
        for (i, c) in round.enumerated() { c.frame = CGRect(x: from + CGFloat(i) * step, y: 122, width: 82, height: 403 / 3) }
        for (i, l) in lines.enumerated() { l.frame = CGRect(x: edge, y: CGFloat(i) * 121, width: w - 2 * edge, height: 1) }
        var y: CGFloat = big ? 122 : 122 + 403 / 3
        if edit.superview != nil {
            // In large letters what copies it stands alone. More than two of them weren't seen.
            let parts = big ? [Array(rows.prefix(1)), Array(rows.dropFirst())] : [rows]
            y += 10
            for (g, part) in zip(groups, parts) where !part.isEmpty {
                g.frame = CGRect(x: 16, y: y, width: w - 32, height: CGFloat(part.count) * 151 / 3)
                for (i, c) in part.enumerated() { (c.frame, c.isLast) = (CGRect(x: 16, y: y + CGFloat(i) * 151 / 3, width: w - 32, height: 151 / 3), i == part.count - 1) }
                y = g.frame.maxY + 20
            }
            let s = edit.sizeThatFits(bounds.size)
            edit.frame = CGRect(x: Self.px((w - s.width) / 2), y: y, width: s.width, height: s.height)
            y = edit.frame.maxY + 20
        }
        scroll.contentSize = CGSize(width: w, height: y)
    }
    override var part: AskedPart? { AskedPart(.other, [head, AskedPiece(self, .collectionView, nil, name: "activityCollectionView", bounds, in: [AskedPiece(scroll, .scrollView, nil, apps.frame, in: takers)] + scroll.subviews.filter { !($0 is ShareLine) && $0 !== apps })]) }
}
/// A line, or the ground of rows
private final class ShareLine: UIView {
    var corner: CGFloat = 0
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        if corner == 0 { list.fill(.rect(bounds), .color(Looks.ink(.separator, traitCollection))) } else { ShareSign.ground(self, .rounded(bounds, [corner, corner, corner, corner], smooth: true), into: list) }
    }
}
/// Another app, or somebody to give it to: a white tile, in the dark too. What an app shows of its own stands there as it is: a sign of the system in the blue of old, and grey where there is nothing.
private final class ShareTile: UIView {
    private let sign: UIImage?, of: SharePage.Other??
    init(_ i: UIImage?) { (sign, of) = (i, nil); super.init(frame: .zero); shines(); if i == nil { layer.shadowOpacity = 0 } }
    init(_ o: SharePage.Other?) { (sign, of) = (o == .safari ? UIImage(systemName: "safari", withConfiguration: UIImage.SymbolConfiguration(pointSize: 44))?.withTintColor(.systemBlue, renderingMode: .alwaysOriginal) : nil, .some(o)); super.init(frame: .zero); shines() }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: CGRect) {
        let p = UIBezierPath(roundedRect: bounds, cornerRadius: bounds.height * 0.225)
        guard let of else {
            guard let sign else { UIColor(white: 0, alpha: 0.05).setFill(); return p.fill() }
            // It fills the tile.
            let k = max(bounds.width / sign.size.width, bounds.height / sign.size.height), s = CGSize(width: sign.size.width * k, height: sign.size.height * k), r = CGRect(x: bounds.midX - s.width / 2, y: bounds.midY - s.height / 2, width: s.width, height: s.height)
            if sign.isSymbolImage { return sign.withTintColor(UIColor(red: 0, green: 122 / 255, blue: 1, alpha: 1), renderingMode: .alwaysOriginal).draw(in: r) }
            UIColor.white.setFill(); p.fill(); p.addClip()
            return sign.draw(in: r)
        }
        UIColor.white.setFill(); p.fill()
        let m = CGPoint(x: bounds.midX, y: bounds.midY)
        func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: UIColor) { c.setFill(); UIBezierPath(ovalIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)).fill() }
        switch of {
        case nil: for i in -1...1 { dot(m.x + CGFloat(i) * 12.2, m.y, 4, UIColor(red: 104 / 255, green: 104 / 255, blue: 113 / 255, alpha: 1)) }
        case .safari: sign.map { $0.draw(in: ShareSign.fit($0.size, in: bounds, least: 0)) }
        case .reminders:
            for (i, c) in [UIColor.systemBlue, .systemRed, .systemOrange].enumerated() {
                let y = m.y + CGFloat(i - 1) * 16.4
                dot(13.3, y, 6, c); dot(13.3, y, 2.9, c.withAlphaComponent(1).mixed(with: .white, 0.8))
                UIColor(white: 0.78, alpha: 1).setFill(); UIBezierPath(roundedRect: CGRect(x: 24.3, y: y - 0.75, width: 34, height: 1.5), cornerRadius: 0.75).fill()
            }
        case .preview:
            let r = CGRect(x: 10, y: 10, width: 46, height: 46)
            UIColor.systemCyan.setFill(); UIBezierPath(roundedRect: r, cornerRadius: 7).fill()
            dot(44, 44, 15, UIColor(white: 0.9, alpha: 1)); dot(44, 44, 12, UIColor(white: 0.15, alpha: 1)); dot(44, 44, 5, .systemIndigo)
        }
        UIColor(white: 0.88, alpha: 1).setStroke()
        if case .some(.some) = self.of { p.lineWidth = 2 / 3; p.addClip(); p.stroke() }
    }
}
extension UIColor { fileprivate func mixed(with c: UIColor, _ part: CGFloat) -> UIColor { let a = cgColor.rgba, b = c.cgColor.rgba; return UIColor(red: a.0 + (b.0 - a.0) * part, green: a.1 + (b.1 - a.1) * part, blue: a.2 + (b.2 - a.2) * part, alpha: 1) } }
extension UIView { fileprivate func shines() { (backgroundColor, isOpaque, contentMode, layer.shadowOpacity, layer.shadowRadius, layer.shadowOffset) = (.clear, false, .redraw, 0.065, 6, .zero) } }
/// What an action does, in black on a round ground or at the head of a row
private final class ShareSign: UIView {
    enum Size: CGFloat { case round = 1, small = 0.74, large = 1.064 }
    private let sign: UIImage?, size: Size
    private let picture = UIImageView()
    init(_ n: String, _ points: CGFloat, _ size: Size = .round) { (sign, self.size) = (UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: points * size.rawValue)), size); super.init(frame: .zero); made() }
    convenience init(_ a: UIActivity, _ size: Size = .round) { if let s = a as? SystemActivity { self.init(s.sign.0, s.sign.1, size) } else { self.init(a.activityImage, size) } }
    private init(_ i: UIImage?, _ size: Size) { (sign, self.size) = (i?.isSymbolImage == true ? i?.applyingSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 30 * size.rawValue)) : i, size); super.init(frame: .zero); made() }
    required init?(coder: NSCoder) { nil }
    private func made() {
        (picture.image, picture.tintColor, picture.contentMode) = (sign?.withRenderingMode(.alwaysTemplate), .label, .scaleToFill)
        picture.shines()
        addSubview(picture)
        isUserInteractionEnabled = false
    }
    /// As large as it is, if that is neither too much for the room nor less than the least.
    static func fit(_ s: CGSize, in r: CGRect, least: CGFloat) -> CGRect { let m = max(1, s.width, s.height), k = min(r.width / max(1, s.width), r.height / max(1, s.height), max(1, least / m)); return CGRect(x: r.midX - s.width * k / 2, y: r.midY - s.height * k / 2, width: s.width * k, height: s.height * k) }
    override func layoutSubviews() {
        super.layoutSubviews()
        let isRound = size == .round
        if let sign { picture.frame = sign.isSymbolImage ? Self.fit(sign.size, in: bounds.insetBy(dx: -20, dy: -20), least: 0) : Self.fit(sign.size, in: isRound ? bounds.insetBy(dx: 34 / 3, dy: 34 / 3) : bounds, least: 32) }
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { if size == .round { Self.ground(self, Looks.capsule(bounds), into: list) } }
    /// In glass it is made of the glass.
    static func ground(_ v: UIView, _ s: Outline, into list: DisplayList) {
        let dark = v.traitCollection.userInterfaceStyle == .dark
        if (sequence(first: v, next: \.superview).first { $0 is SharePage })?.backgroundColor == nil { list.backdrop(Looks.pressed(dark: dark), in: s) }
        else { list.fill(s, .color(CGColor(gray: dark ? 1 : 0, alpha: 0.075))) }
    }
}
extension Looks {
    /// A round button in the glass of a popover, and the less important words on it. Measured on five greys and an orange ground in both looks (iOS 27.2), each within 2 levels.
    fileprivate static func pressed(dark: Bool) -> [ListFilter] { [.tone(dark ? ListTone(1.095, [0.1224, 0.9615, 0, 0]) : ListTone(1.26, [-0.081, 1, 0, 0]))] }
    fileprivate static func less(dark: Bool) -> [ListFilter] { [.tone(dark ? ListTone(1.6, [0.557, 0.407, 0, 0]) : ListTone(2.05, [0.043, 0.5, 0, 0]))] }
}
private final class ShareCell: UIControl {
    /// Its words under its picture or beside it, as a row or as the name of an app in large letters
    enum Lies { case under, row, largeRow, wide }
    private var sign: UIView
    private let words = UILabel(), lies: Lies
    private var isRow: Bool { lies == .row || lies == .largeRow }
    /// The last of the rows has no line under it.
    var isLast = false { didSet { if isLast != oldValue { setNeedsDisplay() } } }
    var name = "actionGroupCell"
    init(_ s: UIView, _ n: String, _ l: Lies = .under) {
        (sign, lies) = (s, l)
        super.init(frame: .zero)
        words.numberOfLines = isRow ? 1 : 2
        write(n)
        sign.isUserInteractionEnabled = false
        addSubview(sign)
        addSubview(words)
    }
    required init?(coder: NSCoder) { nil }
    private func write(_ n: String) {
        accessibilityLabel = n
        let p = NSMutableParagraphStyle()
        (p.alignment, p.lineSpacing) = (lies == .under ? .center : .natural, isRow ? 0 : 5 / 3)
        words.attributedText = NSAttributedString(string: n, attributes: [.font: UIFont.systemFont(ofSize: isRow ? 17 : 12), .paragraphStyle: p, .foregroundColor: UIColor.label])
    }
    func name(_ n: String, _ s: UIView) { guard words.text != n else { return }; write(n); sign.removeFromSuperview(); sign = s; addSubview(s); setNeedsLayout() }
    override var isHighlighted: Bool { didSet { sign.alpha = isHighlighted && !isRow ? 0.6 : 1; backgroundColor = isHighlighted && isRow ? .systemFill : nil } }
    /// Where the words of a row begin
    private var left: CGFloat { lies == .largeRow ? 74 : 60 }
    override func layoutSubviews() {
        super.layoutSubviews()
        func high(_ w: CGFloat) -> CGFloat { words.sizeThatFits(CGSize(width: w, height: 40)).height }
        switch lies {
        case .under: (sign.frame, words.frame) = (CGRect(x: 8, y: 16, width: 66, height: 66), CGRect(x: 0, y: name == "shareCell" ? 90 : 88, width: 82, height: high(82)))
        case .wide: let h = high(172); (sign.frame, words.frame) = (CGRect(x: 0, y: 83 / 3, width: 66, height: 66), CGRect(x: 80, y: SharePage.px((121 - h) / 2), width: 172, height: h))
        case .row, .largeRow: let s: CGFloat = lies == .row ? 32 : 46; (sign.frame, words.frame) = (CGRect(x: 20, y: ((bounds.height - s) / 2 * 3).rounded(.up) / 3, width: s, height: s), CGRect(x: left, y: 15, width: bounds.width - left - 20, height: 61 / 3))
        }
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { super.paint(layer, into: list, scale: scale); if isRow, !isLast { list.fill(.rect(CGRect(x: left, y: bounds.height - 1, width: bounds.width - left - 20, height: 1)), .color(Looks.ink(.separator, traitCollection))) } }
    override var part: AskedPart? { AskedPart(.cell, [AskedPiece(self, .image, nil, name: "activityImageView", sign.frame), AskedPiece(self, .staticText, words.text, name: isRow ? "titleLabel" : "cellTitleLabel", words.frame)]) }
    override var accessibilityIdentifier: String? { get { name } set {} }
}

/// What is shared: its picture, its name and what it is.
private final class ShareHead: UIView {
    let close = UIButton(configuration: .glass())
    private let picture = ShareFace(), name = UILabel(), kind = UILabel()
    /// As high as the screen it is a page, and not in glass. `top`: where the head itself begins.
    var isPage = false
    var isBig = false { didSet { close.configuration?.image = UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: isBig ? 26.8 : 22)) } }
    var top: CGFloat = 0 { didSet { setNeedsLayout() } }
    init() {
        super.init(frame: .zero)
        (name.font, kind.font, kind.textColor) = (.systemFont(ofSize: 15, weight: .semibold), .systemFont(ofSize: 15), .secondaryLabel)
        close.configuration?.baseForegroundColor = .label
        (close.accessibilityIdentifier, close.accessibilityLabel) = ("header.closeButton", String(system: "Close"))
        [picture, name, kind, close].forEach(addSubview)
    }
    required init?(coder: NSCoder) { nil }
    func show(_ what: Any?, _ said: String?) {
        defer { if let said { name.text = said }; setNeedsLayout() }
        // Of a picture there is nothing to read.
        switch what {
        case let u as URL where u.isFileURL:
            (name.text, kind.text) = FileWords.of(u)
            picture.face = FileWords.picture(u).map { .picture($0) } ?? .page
        case let u as URL: (name.text, kind.text, picture.face) = (nil, u.host ?? u.absoluteString, .sign("safari", 28))
        case let s as String: (name.text, kind.text, picture.face) = (nil, s, .sign("character.cursor.ibeam", 28))
        case let s as NSAttributedString: (name.text, kind.text, picture.face) = (nil, s.string, .sign("character.cursor.ibeam", 28))
        default: (name.text, kind.text, picture.face) = (nil, nil, .grid)
        }
    }
    func show(_ face: UIImage) { picture.face = .picture(face); setNeedsLayout() }
    /// The picture comes when it is loaded.
    func show(_ said: any Introduces) {
        let all = said.introduced
        if let t = all.title { name.text = t }
        if let u = all.from { kind.text = u.isFileURL ? FileWords.kind(u.pathExtension) : u.host; if !u.isFileURL { picture.face = .sign("safari", 28) } }
        for one in [all.icon, all.picture].compactMap({ $0 }).prefix(1) { one.loadObject(ofClass: UIImage.self) { i, _ in DispatchQueue.main.async { if let i = i as? UIImage { self.picture.face = .picture(i); self.setNeedsLayout() } } } }
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        close.isHidden = top == 0
        let w = bounds.width, edge = isBig ? 16 : SharePage.edge(w), high = bounds.height - 80, wide = picture.wide, left = edge + wide + 15
        close.frame = CGRect(x: w - (isPage ? 16 : 20) - 44, y: top, width: 44, height: 44)
        let room = (close.isHidden ? w - edge : close.frame.minX - 15) - left
        picture.frame = CGRect(x: edge, y: high, width: wide, height: 64)
        // In glass what it is is made of the glass.
        kind.dye = isPage ? nil : Looks.less(dark: traitCollection.userInterfaceStyle == .dark)
        let two = name.text != nil && kind.text != nil, mid = high + 32
        name.frame = CGRect(x: left, y: two ? mid - 19 : mid - 9, width: room, height: 18)
        kind.frame = CGRect(x: left, y: (two ? mid - 1 : mid - 10) + 2, width: room, height: 18)
    }
    override var part: AskedPart? {
        let words = [(name, "LP.CaptionBar.TopCaption", 0), (kind, "LP.CaptionBar.BottomCaption", 2)].filter { $0.0.text != nil }.map { l, n, more in AskedPiece(self, .other, l.text, name: n, CGRect(x: l.frame.minX, y: l.frame.minY - more, width: l.frame.width, height: 18 + more)) }
        return AskedPart(.navigationBar, [AskedPiece(self, .image, picture.said?.0, name: picture.said?.1, picture.frame)] + words + (close.isHidden ? [] : [AskedPiece(close, .button, close.accessibilityLabel, name: close.accessibilityIdentifier, close.bounds.insetBy(dx: 4, dy: 4))]), frame: convert(CGRect(x: 0, y: top, width: bounds.width, height: bounds.height - top), to: nil))
    }
    override var accessibilityIdentifier: String? { get { "UIActivityContentView" } set {} }
}
/// The picture of what is shared, on white
private final class ShareFace: UIView {
    /// A sign for what has no picture, a page for a file, and what an app without an icon has
    enum Face { case sign(String, CGFloat), picture(UIImage), page, grid }
    var face = Face.grid { didSet { setNeedsDisplay() } }
    var wide: CGFloat { switch face { case .page: 134.4 / 3; case .picture(let i) where i.size.height > i.size.width: max(20, 64 * i.size.width / i.size.height); default: 64 } }
    var said: (String, String)? { if case .sign(let n, _) = face { n == "safari" ? ("safari", "safari") : ("insert text", "text.cursor") } else { nil } }
    init() { super.init(frame: .zero); shines() }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: CGRect) {
        // That of a link is a little smaller than its room.
        let b = said?.0 == "safari" ? bounds.insetBy(dx: 3, dy: 3) : bounds, p = UIBezierPath(roundedRect: b, cornerRadius: b.height * 0.225)
        UIColor.white.setFill(); p.fill()
        switch face {
        case .page: break
        case .sign(let n, let s): if let i = UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: s))?.withTintColor(UIColor(red: 138 / 255, green: 138 / 255, blue: 142 / 255, alpha: 1), renderingMode: .alwaysOriginal) { i.draw(at: CGPoint(x: b.midX - i.size.width / 2, y: b.midY - i.size.height / 2)) }
        case .picture(let i): p.addClip(); let k = max(b.width / i.size.width, b.height / i.size.height); i.draw(in: CGRect(x: b.midX - i.size.width * k / 2, y: b.midY - i.size.height * k / 2, width: i.size.width * k, height: i.size.height * k))
        case .grid:
            p.addClip()
            let l = UIBezierPath(), m = CGPoint(x: b.midX, y: b.midY)
            for x in [b.minX + 4, m.x - 12, m.x, m.x + 12, b.maxX - 4] as [CGFloat] { l.move(to: CGPoint(x: x, y: b.minY)); l.addLine(to: CGPoint(x: x, y: b.maxY)); l.move(to: CGPoint(x: b.minX, y: x)); l.addLine(to: CGPoint(x: b.maxX, y: x)) }
            l.move(to: .zero); l.addLine(to: CGPoint(x: b.maxX, y: b.maxY)); l.move(to: CGPoint(x: b.maxX, y: 0)); l.addLine(to: CGPoint(x: 0, y: b.maxY))
            for r in [12, 17, 28] as [CGFloat] { l.move(to: CGPoint(x: m.x + r, y: m.y)); l.addArc(withCenter: m, radius: r, startAngle: 0, endAngle: 2 * .pi, clockwise: true) }
            UIColor(white: 0.6, alpha: 1).setStroke(); l.lineWidth = 1 / 3; l.stroke()
            UIColor(white: 0.85, alpha: 1).setStroke(); p.lineWidth = 1; p.stroke()
        }
    }
}

// MARK: The system's own actions

/// One of the system's: what it is called, its picture, and what it can take.
private class SystemActivity: UIActivity {
    var items: [Any] = []
    override func prepare(withActivityItems a: [Any]) { items = a }
    static func isPicture(_ a: Any) -> Bool { a is UIImage }
    static func isFile(_ a: Any) -> Bool { (a as? URL)?.isFileURL == true }
    /// What is on its button, and how large
    var sign: (String, CGFloat) { ("square.and.arrow.down", 27) }
}
/// What another app would do, which isn't here.
private final class Elsewhere: SystemActivity {
    private let type: ActivityType?, name: String, looks: (String, CGFloat), takes: ([Any]) -> Bool, goes: (([Any]) -> Void)?
    private init(_ t: ActivityType?, _ n: String, _ s: String, _ size: CGFloat, goes: (([Any]) -> Void)? = nil, _ f: @escaping ([Any]) -> Bool) { (type, name, looks, takes, self.goes) = (t, n, (s, size), f, goes) }
    override var activityType: ActivityType? { type }
    override var activityTitle: String? { String(system: name) }
    override var sign: (String, CGFloat) { looks }
    override func canPerform(withActivityItems a: [Any]) -> Bool { takes(a) }
    override func perform() { guard let goes else { unready("\(name), of a share sheet") }; goes(items); activityDidFinish(true) }
    private static func pages(_ a: [Any]) -> [URL] { a.compactMap { $0 as? URL }.filter { ["http", "https"].contains($0.scheme?.lowercased()) } }
    static var contact: Elsewhere { Elsewhere(.assignToContact, "Assign to Contact", "person.crop.circle", 27) { $0.filter(isPicture).count == 1 } }
    static var markup: Elsewhere { Elsewhere(.markupAsPDF, "Markup", "pencil.tip.crop.circle", 27) { $0.count == 1 && isFile($0[0]) && UTType(filenameExtension: ($0[0] as! URL).pathExtension)?.conforms(to: .pdf) == true } }
    static var album: Elsewhere { Elsewhere(nil, "Add to Shared Album", "rectangle.stack.badge.person.crop", 23.4) { !$0.isEmpty && $0.allSatisfy(isPicture) } }
    static var face: Elsewhere { Elsewhere(nil, "Create Watch Face", "applewatch", 29.7) { !$0.isEmpty && $0.allSatisfy(isPicture) } }
    static var safari: Elsewhere { Elsewhere(nil, "Open in Safari", "safari", 29, goes: { pages($0).first.map { UIApplication.shared.open($0) } }) { !pages($0).isEmpty } }
    static var reading: Elsewhere { Elsewhere(.addToReadingList, "Add to Reading List", "eyeglasses", 28) { !pages($0).isEmpty } }
}
private final class Copies: SystemActivity {
    override var activityType: ActivityType? { .copyToPasteboard }
    override var activityTitle: String? { String(system: "Copy") }
    override var sign: (String, CGFloat) { ("document.on.document", 27) }
    override func canPerform(withActivityItems a: [Any]) -> Bool { a.contains { $0 is String || $0 is URL || $0 is UIImage || $0 is NSAttributedString || $0 is UIColor } }
    override func perform() {
        UIPasteboard.general.items = items.compactMap { i in
            switch i {
            case let s as String: [UTType.utf8PlainText.identifier: s]
            case let s as NSAttributedString: [UTType.utf8PlainText.identifier: s.string]
            case let u as URL: [UTType.url.identifier: u]
            case let p as UIImage: [UTType.png.identifier: p]
            case let c as UIColor: ["com.apple.uikit.color": c]
            default: nil
            }
        }
        activityDidFinish(true)
    }
}
private final class SavesPicture: SystemActivity {
    override var activityType: ActivityType? { .saveToCameraRoll }
    override var activityTitle: String? { items.count > 1 ? String(system: "Save {0} Images", one: "Save Image", items.count) : String(system: "Save Image") }
    /// Only an app that says why it keeps pictures may do so.
    override func canPerform(withActivityItems a: [Any]) -> Bool { items = a.filter(Self.isPicture); return !items.isEmpty && ["NSPhotoLibraryAddUsageDescription", "NSPhotoLibraryUsageDescription"].contains { Bundle.main.object(forInfoDictionaryKey: $0) != nil } }
    override func perform() {
        var left = items.compactMap { $0 as? UIImage }
        func next(_ e: (any Error)?) {
            guard e == nil, let i = left.first else { return activityDidFinish(e == nil) }
            left.removeFirst()
            Pictures.add("JPG", { i.jpegData(compressionQuality: 0.9) }) { e in DispatchQueue.main.async { next(e) } }
        }
        next(nil)
    }
}
private final class SavesFile: SystemActivity, UIDocumentPickerDelegate {
    override var activityType: ActivityType? { ActivityType(rawValue: "com.apple.DocumentManagerUICore.SaveToFiles") }
    override var activityTitle: String? { String(system: "Save to Files") }
    override var sign: (String, CGFloat) { ("folder", 29) }
    override func canPerform(withActivityItems a: [Any]) -> Bool { a.contains { Self.isPicture($0) || Self.isFile($0) || $0 is String } }
    private lazy var picker: UIDocumentPickerViewController = {
        let c = UIDocumentPickerViewController(forExporting: items.compactMap { i in
            if let u = i as? URL, u.isFileURL { return u }
            guard let p = (i as? UIImage)?.pngData() ?? (i as? String).map({ Data($0.utf8) }) else { return nil }
            let u = Filed.free(i is String ? "text.txt" : "Image.png", in: FileManager.default.temporaryDirectory)
            return (try? p.write(to: u)) == nil ? nil : u
        }, asCopy: true)
        c.delegate = self
        return c
    }()
    override var activityViewController: UIViewController? { picker }
    func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt all: [URL]) { activityDidFinish(!all.isEmpty) }
    func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) { activityDidFinish(false) }
}
private final class Prints: SystemActivity {
    override var activityType: ActivityType? { .print }
    override var activityTitle: String? { String(system: "Print") }
    override var sign: (String, CGFloat) { ("printer", 27) }
    private static func prints(_ a: Any) -> Bool { isPicture(a) || isFile(a) && UTType(filenameExtension: (a as! URL).pathExtension).map { $0.conforms(to: .pdf) || $0.conforms(to: .image) } == true }
    override func canPerform(withActivityItems a: [Any]) -> Bool { a.contains(where: Self.prints) }
    override func perform() {
        let c = UIPrintInteractionController.shared
        c.printingItems = items.filter(Self.prints)
        if !c.present(animated: true, completionHandler: { [self] _, done, _ in activityDidFinish(done) }) { activityDidFinish(false) }
    }
}

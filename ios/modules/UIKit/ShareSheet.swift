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
        public convenience init(disabledMode: UIActivityCollaborationMode, alertTitle: String, alertMessage: String, alertDismissButtonTitle: String, alertRecoverySuggestionButtonTitle: String, alertRecoverySuggestionButtonLaunch url: URL) { self.init(disabledMode, alertTitle, alertMessage, alertDismissButtonTitle, alertRecoverySuggestionButtonTitle, url) }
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
        let system: [UIActivity] = [Copies(), SavesPicture(), Elsewhere.contact, Prints(), Elsewhere.safari, Elsewhere.reading, Elsewhere.album, Elsewhere.face, SavesFile()]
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
        page.takes = { [weak self] in self?.take($0) }
        page.grows = { [weak self] in if let self { self.sheet.selectedDetentIdentifier = self.isMore ? .medium : .large; self.page.again(); self.sheet.invalidateDetents() } }
        page.head.close.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true); self?.leftByHand() }, for: .touchUpInside)
        fill()
    }
    private func fill() {
        page.head.show(shown.first, name)
        told.map(page.head.show)
        if let face { page.head.show(face) }
        page.fill(takers, all, hasLink: shown.contains { ($0 as? URL)?.isFileURL == false })
    }
    /// It stands as high as the screen lets it. There it has a row for each thing that there was no room for.
    private var isMore: Bool { sheet.selectedDetentIdentifier == .large || stage?.fills == true }
    var hasMore: Bool { loadViewIfNeeded(); return all.count > 4 }
    func low(_ wide: CGFloat) -> CGFloat { SharePage.edge(wide) + 80 + 122 + 403 / 3 }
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
        if let c = a.activityViewController { present(c, animated: true) } else { a.perform() }
    }
}
@_foreign public nonisolated struct UIActivitySectionTypes: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let peopleSuggestions = Self(rawValue: 1) }

/// All that is in the sheet. In glass it is made of the glass; as high as the screen it is a page.
private final class SharePage: UIView {
    let head = ShareHead()
    private let scroll = UIScrollView(), more = ShareCell(ShareTile("ellipsis"), String(system: "More")), edit = UIButton(configuration: .glass())
    private var takers: [ShareCell] = [], doers: [ShareCell] = [], rest: [ShareCell] = [], lines = [ShareLine(), ShareLine()], group = ShareLine()
    private lazy var grow = ShareCell(ShareSign("chevron.down", 30), String(system: "View More"))
    var isUp: () -> Bool = { false }, takes: (UIActivity) -> Void = { _ in }, grows: () -> Void = {}
    /// How far all stands from its edges, which goes by the room that four round buttons leave
    static func edge(_ wide: CGFloat) -> CGFloat { px((wide - 276) / 5 + 6) }
    private static func px(_ x: CGFloat) -> CGFloat { (x * 3 - 0.01).rounded(.up) / 3 }
    init() {
        super.init(frame: .zero)
        scroll.accessibilityIdentifier = "activityCollectionView"
        scroll.contentInsetAdjustmentBehavior = .never
        edit.configuration?.title = String(system: "Edit Actions")
        edit.accessibilityIdentifier = "editButton"
        edit.addAction(UIAction { _ in unready("putting the actions of a share sheet in another order") }, for: .touchUpInside)
        more.addAction(UIAction { _ in unready("another app to share with") }, for: .touchUpInside)
        grow.addAction(UIAction { [weak self] _ in self?.grows() }, for: .touchUpInside)
        (group.corner, group.isUserInteractionEnabled) = (26, false)
        lines.forEach(scroll.addSubview)
        addSubview(scroll)
        addSubview(head)
    }
    required init?(coder: NSCoder) { nil }
    func fill(_ to: [UIActivity], _ all: [UIActivity], hasLink: Bool) {
        (takers + doers + rest).forEach { $0.removeFromSuperview() }
        func cell(_ a: UIActivity, _ v: UIView, lies: Bool = false) -> ShareCell {
            let c = ShareCell(v, a.activityTitle ?? "", lies: lies)
            c.addAction(UIAction { [weak self] _ in self?.takes(a) }, for: .touchUpInside)
            return c
        }
        func other(_ name: String, _ sign: String) -> ShareCell { let c = ShareCell(ShareTile(sign), name); c.addAction(UIAction { _ in unready("sharing with \(name)") }, for: .touchUpInside); return c }
        takers = [other(String(system: "Reminders"), "list.bullet")] + (hasLink ? [other("Safari", "safari")] : []) + to.map { cell($0, ShareTile($0.activityImage)) } + [more]
        doers = all.map { cell($0, ShareSign($0)) }
        rest = all.dropFirst(3).map { cell($0, ShareSign($0, small: true), lies: true) }
        takers.forEach { $0.name = "shareCell" }
        again()
    }
    /// It went up or down, and shows its rows or not.
    func again() {
        let up = isUp(), tight = doers.count > 4
        backgroundColor = up ? .systemBackground : nil
        head.close.isHidden = !up
        grow.name(String(system: up ? "View Less" : "View More"), ShareSign(up ? "chevron.up" : "chevron.down", 30))
        let all = takers + (tight ? doers.prefix(3) + [grow] : doers) + (up && tight ? rest : [])
        for c in takers + doers + rest + [grow] { if all.contains(c) { if c.superview == nil { scroll.addSubview(c) } } else { c.removeFromSuperview() } }
        if up, tight { scroll.insertSubview(group, at: 0); scroll.addSubview(edit) } else { group.removeFromSuperview(); edit.removeFromSuperview() }
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, edge = Self.edge(w), step = Self.px((w - 2 * (edge - 8) - 82) / 3), top = safeAreaInsets.top, head = edge + 80
        self.head.frame = CGRect(x: 0, y: top, width: w, height: head)
        scroll.frame = CGRect(x: 0, y: top + head, width: w, height: bounds.height - top - head)
        for (i, c) in takers.enumerated() { c.frame = CGRect(x: edge - 8 + CGFloat(i) * step, y: 0, width: 82, height: 361 / 3) }
        let round = doers.count > 4 ? doers.prefix(3) + [grow] : doers
        for (i, c) in round.enumerated() { c.frame = CGRect(x: edge - 8 + CGFloat(i) * step, y: 122, width: 82, height: 403 / 3) }
        for (i, l) in lines.enumerated() { l.frame = CGRect(x: edge, y: CGFloat(i) * 121, width: w - 2 * edge, height: 1) }
        var y: CGFloat = 122 + 403 / 3
        if group.superview != nil {
            group.frame = CGRect(x: 16, y: y + 10, width: w - 32, height: CGFloat(rest.count) * 151 / 3)
            for (i, c) in rest.enumerated() { (c.frame, c.isLast) = (CGRect(x: 16, y: y + 10 + CGFloat(i) * 151 / 3, width: w - 32, height: 151 / 3), i == rest.count - 1) }
            let s = edit.sizeThatFits(bounds.size)
            edit.frame = CGRect(x: Self.px((w - s.width) / 2), y: group.frame.maxY + 20, width: s.width, height: s.height)
            y = group.frame.maxY + 223 / 3
        }
        scroll.contentSize = CGSize(width: w, height: y)
    }
    override var part: AskedPart? { AskedPart(.other, [head, AskedPiece(self, .collectionView, nil, name: "activityCollectionView", scroll.frame, in: scroll.subviews.filter { !($0 is ShareLine) })]) }
}
/// A line, or the ground of rows
private final class ShareLine: UIView {
    var corner: CGFloat = 0
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        if corner == 0 { list.fill(.rect(bounds), .color(Looks.ink(.separator, traitCollection))) } else { ShareSign.ground(self, .rounded(bounds, [corner, corner, corner, corner], smooth: true), into: list) }
    }
}
/// Another app, or somebody to give it to: a white tile, in the dark too.
private final class ShareTile: UIView {
    private let sign: UIImage?, dots: Bool
    init(_ i: UIImage?) { (sign, dots) = (i, false); super.init(frame: .zero); shines() }
    init(_ n: String) { (sign, dots) = (UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: n == "safari" ? 44 : 32))?.withTintColor(n == "safari" ? .systemBlue : .systemGray, renderingMode: .alwaysOriginal), n == "ellipsis"); super.init(frame: .zero); shines() }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: CGRect) {
        let p = UIBezierPath(roundedRect: bounds, cornerRadius: bounds.height * 0.225)
        UIColor.white.setFill(); p.fill()
        if dots { UIColor(red: 104 / 255, green: 104 / 255, blue: 113 / 255, alpha: 1).setFill(); for i in -1...1 { UIBezierPath(ovalIn: CGRect(x: bounds.midX + CGFloat(i) * 12.2 - 4, y: bounds.midY - 4, width: 8, height: 8)).fill() }; return }
        p.addClip()
        sign.map { $0.draw(in: ShareSign.fit($0.size, in: $0.isSymbolImage ? bounds : bounds)) }
    }
}
extension UIView { fileprivate func shines() { (backgroundColor, isOpaque, contentMode, layer.shadowOpacity, layer.shadowRadius, layer.shadowOffset) = (.clear, false, .redraw, 0.065, 6, .zero) } }
/// What an action does, in black on a round ground or at the head of a row
private final class ShareSign: UIView {
    private let sign: UIImage?, small: Bool
    private let picture = UIImageView()
    init(_ n: String, _ size: CGFloat, small: Bool = false) { (sign, self.small) = (UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: size * (small ? 0.74 : 1))), small); super.init(frame: .zero); made() }
    convenience init(_ a: UIActivity, small: Bool = false) { if let s = a as? SystemActivity { self.init(s.sign.0, s.sign.1, small: small) } else { self.init(a.activityImage, small: small) } }
    private init(_ i: UIImage?, small: Bool) { (sign, self.small) = (i?.isSymbolImage == true ? i?.applyingSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: small ? 22 : 30)) : i, small); super.init(frame: .zero); made() }
    required init?(coder: NSCoder) { nil }
    private func made() {
        (picture.image, picture.tintColor, picture.contentMode) = (sign?.withRenderingMode(.alwaysTemplate), .label, .scaleAspectFit)
        picture.shines()
        addSubview(picture)
        isUserInteractionEnabled = false
    }
    static func fit(_ s: CGSize, in r: CGRect) -> CGRect { let k = min(r.width / max(1, s.width), r.height / max(1, s.height), 1); return CGRect(x: r.midX - s.width * k / 2, y: r.midY - s.height * k / 2, width: s.width * k, height: s.height * k) }
    override func layoutSubviews() { super.layoutSubviews(); if let sign { picture.frame = Self.fit(sign.size, in: sign.isSymbolImage ? bounds.insetBy(dx: -20, dy: -20) : bounds.insetBy(dx: small ? 0 : 34 / 3, dy: small ? 0 : 34 / 3)) } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { if !small { Self.ground(self, Looks.capsule(bounds), into: list) } }
    /// In glass it is made of the glass.
    static func ground(_ v: UIView, _ s: Outline, into list: DisplayList) {
        let dark = v.traitCollection.userInterfaceStyle == .dark
        if (sequence(first: v, next: \.superview).first { $0 is SharePage })?.backgroundColor == nil { list.backdrop(Looks.sunk(dark: dark), in: s) }
        else { list.fill(s, .color(CGColor(gray: dark ? 1 : 0, alpha: 0.075))) }
    }
}
private final class ShareCell: UIControl {
    private var sign: UIView
    private let words = UILabel(), lies: Bool
    /// The last of the rows has no line under it.
    var isLast = false { didSet { if isLast != oldValue { setNeedsDisplay() } } }
    var name = "actionGroupCell"
    init(_ s: UIView, _ n: String, lies: Bool = false) {
        (sign, self.lies) = (s, lies)
        super.init(frame: .zero)
        words.numberOfLines = lies ? 1 : 2
        write(n)
        sign.isUserInteractionEnabled = false
        addSubview(sign)
        addSubview(words)
    }
    required init?(coder: NSCoder) { nil }
    private func write(_ n: String) {
        accessibilityLabel = n
        let p = NSMutableParagraphStyle()
        (p.alignment, p.lineSpacing) = (lies ? .natural : .center, lies ? 0 : 5 / 3)
        words.attributedText = NSAttributedString(string: n, attributes: [.font: UIFont.systemFont(ofSize: lies ? 17 : 12), .paragraphStyle: p, .foregroundColor: UIColor.label])
    }
    func name(_ n: String, _ s: UIView) { guard words.text != n else { return }; write(n); sign.removeFromSuperview(); sign = s; addSubview(s); setNeedsLayout() }
    override var isHighlighted: Bool { didSet { sign.alpha = isHighlighted && !lies ? 0.6 : 1; backgroundColor = isHighlighted && lies ? .systemFill : nil } }
    override func layoutSubviews() {
        super.layoutSubviews()
        sign.frame = lies ? CGRect(x: 20, y: 28 / 3, width: 32, height: 32) : CGRect(x: 8, y: 16, width: 66, height: 66)
        words.frame = lies ? CGRect(x: 60, y: 15, width: bounds.width - 80, height: 61 / 3) : CGRect(x: 0, y: name == "shareCell" ? 90 : 88, width: 82, height: words.sizeThatFits(CGSize(width: 82, height: 40)).height)
    }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { super.paint(layer, into: list, scale: scale); if lies, !isLast { list.fill(.rect(CGRect(x: 60, y: bounds.height - 1, width: bounds.width - 80, height: 1)), .color(Looks.ink(.separator, traitCollection))) } }
    override var part: AskedPart? { AskedPart(.cell, [AskedPiece(self, .image, nil, name: "activityImageView", sign.frame), AskedPiece(self, .staticText, words.text, name: lies ? "titleLabel" : "cellTitleLabel", words.frame)]) }
    override var accessibilityIdentifier: String? { get { name } set {} }
}

/// What is shared: its picture, its name and what it is.
private final class ShareHead: UIView {
    let close = UIButton(configuration: .glass())
    private let picture = ShareFace(), name = UILabel(), kind = UILabel()
    init() {
        super.init(frame: .zero)
        (name.font, kind.font, kind.textColor) = (.systemFont(ofSize: 15, weight: .semibold), .systemFont(ofSize: 15), .secondaryLabel)
        close.configuration?.image = UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 22))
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
            let size = (try? u.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
            (name.text, kind.text) = (u.deletingPathExtension().lastPathComponent, [Self.kind(u.pathExtension), size.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) }].compactMap { $0 }.joined(separator: " \u{b7} "))
            picture.face = UTType(filenameExtension: u.pathExtension)?.conforms(to: .image) == true ? UIImage(contentsOfFile: u.path).map { .picture($0) } ?? .page : .page
        case let u as URL: (name.text, kind.text, picture.face) = (nil, u.host ?? u.absoluteString, .sign("safari", 28))
        case let s as String: (name.text, kind.text, picture.face) = (nil, s, .sign("character.cursor.ibeam", 28))
        case let s as NSAttributedString: (name.text, kind.text, picture.face) = (nil, s.string, .sign("character.cursor.ibeam", 28))
        default: (name.text, kind.text, picture.face) = (nil, nil, .grid)
        }
    }
    private static func kind(_ ending: String) -> String {
        switch ending.lowercased() {
        case "txt", "text": return String(system: "Text Document")
        case "pdf": return String(system: "PDF Document")
        case let e: return UTType(filenameExtension: e)?.localizedDescription?.capitalized ?? e.uppercased()
        }
    }
    func show(_ face: UIImage) { picture.face = .picture(face); setNeedsLayout() }
    /// The picture comes when it is loaded.
    func show(_ said: any Introduces) {
        let all = said.introduced
        if let t = all.title { name.text = t }
        if let u = all.from { kind.text = u.isFileURL ? Self.kind(u.pathExtension) : u.host; if !u.isFileURL { picture.face = .sign("safari", 28) } }
        for one in [all.icon, all.picture].compactMap({ $0 }).prefix(1) { one.loadObject(ofClass: UIImage.self) { i, _ in DispatchQueue.main.async { if let i = i as? UIImage { self.picture.face = .picture(i); self.setNeedsLayout() } } } }
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, edge = SharePage.edge(w), wide = picture.wide, left = edge + wide + 15, room = w - edge - left - (close.isHidden ? 0 : 36)
        picture.frame = CGRect(x: edge, y: edge, width: wide, height: 64)
        // In glass what it is is made of the glass.
        let dark = traitCollection.userInterfaceStyle == .dark
        kind.vibrance = close.isHidden ? dark ? 0.302 : 0.4 : nil
        let two = name.text != nil && kind.text != nil, mid = edge + 32
        name.frame = CGRect(x: left, y: two ? mid - 19 : mid - 9, width: room, height: 18)
        kind.frame = CGRect(x: left, y: (two ? mid - 1 : mid - 10) + 2, width: room, height: 18)
        close.frame = CGRect(x: w - 16 - 44, y: 10, width: 44, height: 44)
    }
    override var part: AskedPart? {
        let words = [(name, "LP.CaptionBar.TopCaption"), (kind, "LP.CaptionBar.BottomCaption")].filter { $0.0.text != nil }.map { l, n in AskedPiece(self, .other, l.text, name: n, l.frame) }
        return AskedPart(.navigationBar, [AskedPiece(self, .image, picture.said?.0, name: picture.said?.1, picture.frame)] + words + (close.isHidden ? [] : [AskedPiece(close, .button, close.accessibilityLabel, name: close.accessibilityIdentifier, close.bounds.insetBy(dx: 4, dy: 4))]))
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
        let b = bounds, p = UIBezierPath(roundedRect: b, cornerRadius: 14.4)
        UIColor.white.setFill(); p.fill()
        switch face {
        case .page: break
        case .sign(let n, let s): if let i = UIImage(systemName: n, withConfiguration: UIImage.SymbolConfiguration(pointSize: s))?.withTintColor(UIColor(white: 138 / 255, alpha: 1), renderingMode: .alwaysOriginal) { i.draw(at: CGPoint(x: b.midX - i.size.width / 2, y: b.midY - i.size.height / 2)) }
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
    static var contact: Elsewhere { Elsewhere(.assignToContact, "Assign to Contact", "person.crop.circle", 27) { $0.count == 1 && isPicture($0[0]) } }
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

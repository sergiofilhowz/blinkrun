import CoreGraphics
@_spi(Modules) import Foundation

// The sheet that shares: what is shared at its head, and what can be done with it, the system's own actions and the app's.
// How it is laid out is not measured yet.

@MainActor @preconcurrency open class UIActivity: NSObject {
    @_foreign("UIActivityType") public nonisolated struct ActivityType: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        private init(own: String) { rawValue = "com.apple.UIKit.activity." + own }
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

@MainActor @preconcurrency open class UIActivityViewController: UIViewController {
    public typealias CompletionWithItemsHandler = (UIActivity.ActivityType?, Bool, [Any]?, (any Error)?) -> Void
    public private(set) var activityItems: [Any]
    private let own: [UIActivity]
    open var excludedActivityTypes: [UIActivity.ActivityType]?, completionWithItemsHandler: CompletionWithItemsHandler?, allowsProminentActivity = true, excludedActivitySectionTypes: UIActivitySectionTypes = []
    public init(activityItems: [Any], applicationActivities: [UIActivity]?) { (self.activityItems, own) = (activityItems, applicationActivities ?? []); super.init(nibName: nil, bundle: nil); sheetPresentationController?.detents = [.medium(), .large()] }
    public required init?(coder: NSCoder) { unready("a share sheet out of an archive") }

    /// What each thing that is shared is before it is known what for
    private lazy var shown = placeholders
    /// What the first of them says of itself
    private var told: (any Introduces)? { (activityItems.first as? any UIActivityItemSource).flatMap { _message($0, "activityViewControllerLinkMetadata:", 0)?($0, self, nil) as? any Introduces } ?? activityItems.first as? any Introduces }
    private var placeholders: [Any] { activityItems.map { ($0 as? any UIActivityItemSource)?.activityViewControllerPlaceholderItem(self) ?? $0 } }
    private lazy var all = able
    private var able: [UIActivity] { (own.filter { $0.canPerform(withActivityItems: shown) } + [Copies(), SavesPicture(), SavesFile(), Prints()].filter { $0.canPerform(withActivityItems: shown) })
        .filter { a in a.activityType.map { excludedActivityTypes?.contains($0) != true } ?? true } }
    /// One of those that come later, in their order, and what the app calls all of it
    var name: String?
    /// What the app shows of it
    var face: UIImage? { didSet { if let face { head.show(face) } } }
    private var late: [Int: Any] = [:]
    func brings(_ o: Any, at i: Int) {
        late[i] = o
        activityItems = late.sorted { $0.key < $1.key }.map(\.value)
        shown = placeholders
        all = able
        if isViewLoaded { head.show(shown.first, name); told.map(head.show); if let face { head.show(face) }; table.reloadData() }
    }
    private let head = ShareHead()
    private lazy var table = UITableView(frame: .zero, style: .insetGrouped)
    private lazy var ears = Ears(self)
    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        view.accessibilityIdentifier = "ActivityListView"
        head.show(shown.first, name)
        told.map(head.show)
        head.close.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true); self?.leftByHand() }, for: .touchUpInside)
        table.register(UITableViewCell.self, forCellReuseIdentifier: "activity")
        (table.dataSource, table.delegate, table.backgroundColor) = (ears, ears, .clear)
        view.addSubview(table)
        view.addSubview(head)
    }
    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        head.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: 80)
        table.frame = CGRect(x: 0, y: 80, width: view.bounds.width, height: view.bounds.height - 80)
    }
    override func leftByHand() { ends(nil, false) }
    private func ends(_ t: UIActivity.ActivityType?, _ done: Bool) { let f = completionWithItemsHandler; completionWithItemsHandler = nil; f?(t, done, nil, nil) }
    fileprivate func take(_ a: UIActivity) {
        let items = activityItems.compactMap { i in if let s = i as? any UIActivityItemSource { return s.activityViewController(self, itemForActivityType: a.activityType) }; return i }
        a.prepare(withActivityItems: items)
        a.finished = { [self] done in
            // An action that came to nothing leaves the sheet where it is.
            if done { if a.activityViewController != nil { presentedViewController?.dismiss(animated: true) }; presentingViewController?.dismiss(animated: true) }
            ends(a.activityType, done)
        }
        if let c = a.activityViewController { present(c, animated: true) } else { a.perform() }
    }
    private final class Ears: NSObject, UITableViewDataSource, UITableViewDelegate {
        private unowned let page: UIActivityViewController
        init(_ p: UIActivityViewController) { page = p }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { page.all.count }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
            let c = t.dequeueReusableCell(withIdentifier: "activity", for: i), a = page.all[i.row]
            var l = UIListContentConfiguration.cell()
            l.text = a.activityTitle
            c.contentConfiguration = l
            c.accessibilityLabel = a.activityTitle
            let v = UIImageView(image: a.activityImage)
            v.tintColor = .label
            v.contentMode = .scaleAspectFit
            v.frame = CGRect(x: 0, y: 0, width: 24, height: 24)
            c.accessoryView = v
            return c
        }
        func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) { t.deselectRow(at: i, animated: true); page.take(page.all[i.row]) }
    }
}
@_foreign public nonisolated struct UIActivitySectionTypes: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let peopleSuggestions = Self(rawValue: 1) }

/// What is shared, in a line: its picture, its name and what it is.
private final class ShareHead: UIView {
    let close = UIButton(type: .close)
    private let picture = UIImageView(), name = UILabel(), kind = UILabel()
    init() {
        super.init(frame: .zero)
        (name.font, kind.font, kind.textColor) = (.systemFont(ofSize: 15, weight: .semibold), .systemFont(ofSize: 13), .secondaryLabel)
        (picture.contentMode, picture.clipsToBounds, picture.tintColor, picture.layer.cornerRadius) = (.scaleAspectFill, true, .secondaryLabel, 8)
        close.accessibilityIdentifier = "header.closeButton"
        [picture, name, kind, close].forEach(addSubview)
    }
    required init?(coder: NSCoder) { nil }
    func show(_ what: Any?, _ said: String?) {
        defer { if let said { name.text = said } }
        switch what {
        case let u as URL where u.isFileURL: (name.text, kind.text, picture.image) = (u.deletingPathExtension().lastPathComponent, u.pathExtension.uppercased(), UIImage(systemName: "doc"))
        case let u as URL: (name.text, kind.text, picture.image) = (u.host ?? u.absoluteString, u.host, UIImage(systemName: "safari"))
        case let i as UIImage: (name.text, kind.text, picture.image) = (String(system: "Image"), nil, i)
        case let s as String: (name.text, kind.text, picture.image) = (s, String(system: "Plain Text"), UIImage(systemName: "text.alignleft"))
        case let s as NSAttributedString: (name.text, kind.text, picture.image) = (s.string, String(system: "Plain Text"), UIImage(systemName: "text.alignleft"))
        default: break
        }
    }
    func show(_ face: UIImage) { picture.image = face }
    /// The picture comes when it is loaded.
    func show(_ said: any Introduces) {
        let all = said.introduced
        if let t = all.title { name.text = t }
        if let u = all.from { kind.text = u.isFileURL ? u.pathExtension.uppercased() : u.host }
        for one in [all.icon, all.picture].compactMap({ $0 }).prefix(1) { one.loadObject(ofClass: UIImage.self) { i, _ in DispatchQueue.main.async { if let i = i as? UIImage { self.picture.image = i } } } }
        setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, left: CGFloat = 20 + 48 + 12
        picture.frame = CGRect(x: 20, y: 18, width: 48, height: 48)
        name.frame = CGRect(x: left, y: kind.text == nil ? 32 : 22, width: w - left - 72, height: 20)
        kind.frame = CGRect(x: left, y: 43, width: w - left - 72, height: 18)
        close.frame = CGRect(x: w - 20 - 44, y: 20, width: 44, height: 44)
    }
}

// MARK: The system's own actions

/// One of the system's: what it is called, its picture, and what it can take.
private class SystemActivity: UIActivity {
    var items: [Any] = []
    override func prepare(withActivityItems a: [Any]) { items = a }
    static func isPicture(_ a: Any) -> Bool { a is UIImage }
    static func isFile(_ a: Any) -> Bool { (a as? URL)?.isFileURL == true }
}
private final class Copies: SystemActivity {
    override var activityType: ActivityType? { .copyToPasteboard }
    override var activityTitle: String? { String(system: "Copy") }
    override var activityImage: UIImage? { UIImage(systemName: "document.on.document") ?? UIImage(systemName: "doc.on.doc") }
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
    override var activityImage: UIImage? { UIImage(systemName: "square.and.arrow.down") }
    override func canPerform(withActivityItems a: [Any]) -> Bool { items = a.filter(Self.isPicture); return !items.isEmpty }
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
    override var activityImage: UIImage? { UIImage(systemName: "folder") }
    override func canPerform(withActivityItems a: [Any]) -> Bool { a.contains { Self.isPicture($0) || Self.isFile($0) } }
    private lazy var picker: UIDocumentPickerViewController = {
        let c = UIDocumentPickerViewController(forExporting: items.compactMap { i in
            if let u = i as? URL, u.isFileURL { return u }
            guard let p = (i as? UIImage)?.pngData() else { return nil }
            let u = Filed.free("Image.png", in: FileManager.default.temporaryDirectory)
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
    override var activityImage: UIImage? { UIImage(systemName: "printer") }
    override func canPerform(withActivityItems a: [Any]) -> Bool { a.contains { Self.isPicture($0) || Self.isFile($0) } }
    override func perform() {
        let c = UIPrintInteractionController.shared
        c.printingItems = items.filter { Self.isPicture($0) || Self.isFile($0) }
        if !c.present(animated: true, completionHandler: { [self] _, done, _ in activityDidFinish(done) }) { activityDidFinish(false) }
    }
}

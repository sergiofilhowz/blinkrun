import CoreGraphics
@_spi(Modules) import Foundation
import UniformTypeIdentifiers

// Files of this phone, chosen and put away by the system's own screen. What is "On My iPhone" is the folder `Files` in the app's home, as its
// pictures are in `Photos`; the app's own documents are a folder in it where the app lets them be seen. How the screen looks is not measured yet.

/// What a screen for files shows of one of them
struct Filed {
    let url: URL, type: UTType, made: Date, size: Int, isFolder: Bool
    /// The app's own folder has its name, not the one that it has in its home.
    var name: String { url == Self.own ? Self.app : url.lastPathComponent }
    static var folder: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Files", isDirectory: true) }
    private static var own: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Documents", isDirectory: true) }
    private static var app: String { let b = Bundle.main; return b.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? b.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "App" }
    /// Both of these, and the app's documents are among those that the phone shows.
    private static var isOpen: Bool { ["UIFileSharingEnabled", "LSSupportsOpeningDocumentsInPlace"].allSatisfy { Bundle.main.object(forInfoDictionaryKey: $0) as? Bool == true } }
    init(_ u: URL) {
        let v = try? u.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey, .fileSizeKey])
        (url, isFolder, made, size) = (u, v?.isDirectory == true, v?.contentModificationDate ?? .distantPast, v?.fileSize ?? 0)
        type = isFolder ? .folder : UTType(filenameExtension: u.pathExtension) ?? .data
    }
    /// What is in a folder by name, as a person sorts it. Names that begin with a point are for no one.
    static func all(in f: URL) -> [Filed] {
        var all = ((try? FileManager.default.contentsOfDirectory(at: f, includingPropertiesForKeys: nil)) ?? []).filter { !$0.lastPathComponent.hasPrefix(".") }.map(Filed.init)
        if f == folder, isOpen { all.append(Filed(own)) }
        return all.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    /// Where a file of this name can go: what is there stays.
    static func free(_ name: String, in f: URL) -> URL {
        let n = name as NSString, base = n.deletingPathExtension, end = n.pathExtension.isEmpty ? "" : "." + n.pathExtension
        return (1...).lazy.map { f.appendingPathComponent($0 == 1 ? name : "\(base) \($0)\(end)") }.first { !FileManager.default.fileExists(atPath: $0.path) }!
    }
    var sign: UIImage? { UIImage(systemName: isFolder ? "folder.fill" : type.conforms(to: .image) ? "photo" : type.conforms(to: .movie) ? "film" : type.conforms(to: .audio) ? "waveform" : type.conforms(to: .text) ? "doc.text" : type.conforms(to: .pdf) ? "doc.richtext" : "doc") }
}

@_foreign public enum UIDocumentPickerMode: UInt, Sendable { case `import`, open, exportToService, moveToService }
@MainActor @preconcurrency public protocol UIDocumentPickerDelegate: NSObjectProtocol {
    func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt: [URL])
    func documentPickerWasCancelled(_ c: UIDocumentPickerViewController)
    func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentAt: URL)
}
extension UIDocumentPickerDelegate {
    /// Who only knows the older way, for one file, is told by that.
    public func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt all: [URL]) { if let one = all.first { documentPicker(c, didPickDocumentAt: one) } }
    public func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) {}
    public func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentAt: URL) {}
}

@MainActor @preconcurrency open class UIDocumentPickerViewController: UIViewController {
    open weak var delegate: (any UIDocumentPickerDelegate)?
    open var allowsMultipleSelection = false, shouldShowFileExtensions = false, directoryURL: URL?
    open private(set) var documentPickerMode: UIDocumentPickerMode
    let types: [UTType], exported: [URL], copies: Bool
    private init(_ t: [UTType], _ out: [URL], _ copies: Bool, _ m: UIDocumentPickerMode) { (types, exported, self.copies, documentPickerMode) = (t, out, copies, m); super.init(nibName: nil, bundle: nil) }
    public convenience init(forOpeningContentTypes t: [UTType], asCopy: Bool) { self.init(t, [], asCopy, asCopy ? .import : .open) }
    public convenience init(forOpeningContentTypes t: [UTType]) { self.init(t, [], false, .open) }
    public convenience init(forExporting u: [URL], asCopy: Bool) { self.init([], u, asCopy, asCopy ? .exportToService : .moveToService) }
    public convenience init(forExporting u: [URL]) { self.init([], u, false, .moveToService) }
    public convenience init(documentTypes t: [String], in m: UIDocumentPickerMode) { self.init(t.compactMap { UTType($0) }, [], m == .import, m) }
    public convenience init(url u: URL, in m: UIDocumentPickerMode) { self.init([], [u], m == .exportToService, m) }
    public convenience init(urls u: [URL], in m: UIDocumentPickerMode) { self.init([], u, m == .exportToService, m) }
    public required init?(coder: NSCoder) { (types, exported, copies, documentPickerMode) = ([.item], [], false, .open); super.init(coder: coder) }

    private lazy var shelves = UINavigationController(rootViewController: FileShelf(Filed.folder, self))
    open override func viewDidLoad() {
        super.viewDidLoad()
        let c = shelves
        addChild(c)
        (c.view.frame, c.view.autoresizingMask) = (view.bounds, [.flexibleWidth, .flexibleHeight])
        view.addSubview(c.view)
        c.didMove(toParent: self)
        // It opens where the app says, if that is one of its own.
        if let d = directoryURL?.standardizedFileURL, d.path.hasPrefix(Filed.folder.path + "/") || d.path.hasPrefix(NSHomeDirectory() + "/Documents") { c.pushViewController(FileShelf(d, self), animated: false) }
    }
    override func leftByHand() { delegate?.documentPickerWasCancelled(self) }

    /// Whether somebody may take it
    func takes(_ f: Filed) -> Bool { exported.isEmpty && types.contains { f.type.conforms(to: $0) } }
    fileprivate var wantsFolder: Bool { types.contains { $0 == .folder || $0 == .directory } }
    /// It goes by itself, and then the app hears of it.
    private func goes(_ then: @escaping () -> Void) { if let p = presentingViewController { p.dismiss(animated: true, completion: then) } else { then() } }
    fileprivate func cancel() { goes { [self] in delegate?.documentPickerWasCancelled(self) } }
    fileprivate func pick(_ all: [URL]) {
        var all = all
        if copies {
            // What it gets is its own, and may be changed.
            let inbox = FileManager.default.temporaryDirectory.appendingPathComponent((Bundle.main.bundleIdentifier ?? "app") + "-Inbox", isDirectory: true)
            try? FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
            all = all.compactMap { let to = Filed.free($0.lastPathComponent, in: inbox); return (try? FileManager.default.copyItem(at: $0, to: to)) == nil ? nil : to }
        }
        goes { [self] in delegate?.documentPicker(self, didPickDocumentsAt: all) }
    }
    fileprivate func put(in f: URL) {
        let m = FileManager.default
        try? m.createDirectory(at: f, withIntermediateDirectories: true)
        let all: [URL] = exported.compactMap { u in
            let to = Filed.free(u.lastPathComponent, in: f)
            do { if copies { try m.copyItem(at: u, to: to) } else { try m.moveItem(at: u, to: to) }; return to } catch { return nil }
        }
        goes { [self] in delegate?.documentPicker(self, didPickDocumentsAt: all) }
    }
}

/// What is in a folder
private final class FileShelf: UITableViewController {
    private let folder: URL
    private unowned let own: UIDocumentPickerViewController
    private var all: [Filed] = []
    init(_ f: URL, _ c: UIDocumentPickerViewController) { (folder, own) = (f, c); super.init(style: .plain); title = f == Filed.folder ? String(system: "On My iPhone") : Filed(f).name }
    required init?(coder: NSCoder) { nil }
    private var puts: Bool { !own.exported.isEmpty }
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [own] _ in own.cancel() })
        navigationItem.leftItemsSupplementBackButton = true
        if puts { navigationItem.rightBarButtonItem = UIBarButtonItem(title: own.copies ? String(system: "Save") : String(system: "Move"), primaryAction: UIAction { [own, folder] _ in own.put(in: folder) }) }
        else if own.allowsMultipleSelection || own.wantsFolder { navigationItem.rightBarButtonItem = UIBarButtonItem(title: String(system: "Open"), primaryAction: UIAction { [unowned self] _ in opens() }) }
        if own.allowsMultipleSelection { tableView.allowsMultipleSelectionDuringEditing = true; tableView.isEditing = true }
    }
    override func viewWillAppear(_ a: Bool) {
        super.viewWillAppear(a)
        all = Filed.all(in: folder)
        tableView.reloadData()
        var none = UIContentUnavailableConfiguration.empty()
        (none.image, none.text, none.secondaryText) = (UIImage(systemName: "folder"), String(system: "Folder is Empty"), folder == Filed.folder ? "What is in the folder Files of the app's home shows here." : nil)
        contentUnavailableConfiguration = all.isEmpty ? none : nil
        told()
    }
    private var chosen: [Filed] { (tableView.indexPathsForSelectedRows ?? []).sorted().map { all[$0.row] } }
    /// A folder is opened itself where nothing in it is chosen.
    private func told() { navigationItem.rightBarButtonItem?.isEnabled = puts || !chosen.isEmpty || own.wantsFolder }
    private func opens() { let c = chosen; own.pick(c.isEmpty ? [folder] : c.map(\.url)) }
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { all.count }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let f = all[i.row], c = UITableViewCell(style: .subtitle, reuseIdentifier: nil), n = f.name as NSString, ok = f.isFolder || own.takes(f)
        var q = c.defaultContentConfiguration()
        q.text = own.shouldShowFileExtensions || f.isFolder ? f.name : n.deletingPathExtension
        q.secondaryText = f.isFolder ? String(system: "{0} items", one: "{0} item", Filed.all(in: f.url).count) : "\(f.made.formatted(date: .numeric, time: .omitted)) - \(ByteCountFormatter.string(fromByteCount: Int64(f.size), countStyle: .file))"
        (q.image, q.secondaryTextProperties.color) = (f.sign, .secondaryLabel)
        if !ok { (q.textProperties.color, q.secondaryTextProperties.color, q.imageProperties.tintColor) = (.tertiaryLabel, .tertiaryLabel, .tertiaryLabel) }
        c.contentConfiguration = q
        c.accessoryType = f.isFolder ? .disclosureIndicator : .none
        c.isUserInteractionEnabled = ok
        // As the system's own says it: the name, and then what ends it
        c.accessibilityIdentifier = f.isFolder || n.pathExtension.isEmpty ? f.name : "\(n.deletingPathExtension), \(n.pathExtension)"
        return c
    }
    override func tableView(_ t: UITableView, shouldBeginMultipleSelectionInteractionAt i: IndexPath) -> Bool { false }
    override func tableView(_ t: UITableView, canEditRowAt i: IndexPath) -> Bool { all[i.row].isFolder ? own.wantsFolder : own.takes(all[i.row]) }
    override func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) {
        let f = all[i.row]
        if f.isFolder, !(t.isEditing && own.wantsFolder) { t.deselectRow(at: i, animated: true); navigationController?.pushViewController(FileShelf(f.url, own), animated: true) }
        else if t.isEditing { told() } else { own.pick([f.url]) }
    }
    override func tableView(_ t: UITableView, didDeselectRowAt i: IndexPath) { told() }
}

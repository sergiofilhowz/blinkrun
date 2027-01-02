import Foundation
import UniformTypeIdentifiers

// Screens of an app whose things are documents: the one that shows a document, and the browser that an app begins with.

extension UIDocument {
    /// What a new document is made of: from nothing, from a template, or whatever else an app names
    public nonisolated struct CreationIntent: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Self(rawValue: "UIDocumentCreationIntentDefault")
    }
}

/// Opens its document, says so to the app's own class, keeps the bar as the document is, and closes it when it goes.
@MainActor @preconcurrency open class UIDocumentViewController: UIViewController {
    public init(document d: UIDocument?) { document = d; super.init(nibName: nil, bundle: nil); if d != nil { takes() } }
    public override init(nibName n: String?, bundle b: Bundle?) { super.init(nibName: n, bundle: b) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var document: UIDocument? { didSet { guard oldValue !== document else { return }; if let o = oldValue { leaves(o) }; takes() } }
    /// What the app's first screen looks like while there is no document
    open var launchOptions = LaunchOptions()
    private var hears: [any NSObjectProtocol] = []

    private func takes() {
        guard let d = document else { return }
        hears = [UIDocument.stateChangedNotification].map { NotificationCenter.default.addObserver(forName: $0, object: d, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.says() } } }
        // Not the one that is told whenever somebody asks whether there is something to do again.
        hears += [NSNotification.Name.NSUndoManagerDidUndoChange, .NSUndoManagerDidRedoChange, .NSUndoManagerDidCloseUndoGroup].map { NotificationCenter.default.addObserver(forName: $0, object: nil, queue: .main) { [weak self] n in
            nonisolated(unsafe) let who = n.object as AnyObject?
            MainActor.assumeIsolated { if let self, who === self.document?.undoManager { self.dresses() } }
        } }
        says()
        if !d.documentState.contains(.closed) { documentDidOpen() } else if isViewLoaded { openDocument { _ in } }
    }
    private func leaves(_ d: UIDocument) { hears.forEach(NotificationCenter.default.removeObserver); hears = []; if !d.documentState.contains(.closed) { d.close() } }
    private func says() {
        navigationItem.title = document?.localizedName
        dresses()
        navigationItemDidUpdate()
    }
    private func dresses() {
        let m = document?.undoManager
        undoRedoItemGroup.isHidden = m == nil
        (back.isEnabled, again.isEnabled) = (m?.canUndo == true, m?.canRedo == true)
    }
    open func openDocument(completionHandler done: @escaping (Bool) -> Void) {
        guard let d = document else { return done(false) }
        guard d.documentState.contains(.closed) else { return done(true) }
        d.open { [weak self] ok in
            if let self, ok, document === d { says(); documentDidOpen() }
            done(ok)
        }
    }
    public func openDocument() async -> Bool { await withCheckedContinuation { c in openDocument { c.resume(returning: $0) } } }
    /// For the app's own class: what it has is there now.
    open func documentDidOpen() {}
    /// And this, each time that something of the bar is another
    open func navigationItemDidUpdate() {}

    private lazy var back = UIBarButtonItem(systemItem: .undo, primaryAction: UIAction { [weak self] _ in self?.document?.undoManager?.undo(); self?.dresses() })
    private lazy var again = UIBarButtonItem(systemItem: .redo, primaryAction: UIAction { [weak self] _ in self?.document?.undoManager?.redo(); self?.dresses() })
    open private(set) lazy var undoRedoItemGroup: UIBarButtonItemGroup = { let g = UIBarButtonItemGroup(barButtonItems: [back, again], representativeItem: nil); g.isHidden = true; return g }()

    open override func viewDidLoad() {
        super.viewDidLoad()
        if document == nil { unready("the screen on which somebody chooses or makes a document: UIDocumentViewController without one") as Void }
        openDocument { _ in }
    }
    open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); if let d = document, isMovingFromParent || isBeingDismissed, !d.documentState.contains(.closed) { d.close() } }

    @MainActor @preconcurrency open class LaunchOptions: NSObject {
        open var title = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "", subtitle: String?
        open var background = UIBackgroundConfiguration.clear()
        open weak var documentTargetView: UIView?
        open var backgroundAccessoryView: UIView?, foregroundAccessoryView: UIView?
        open var primaryAction: UIAction?, secondaryAction: UIAction?
        open private(set) lazy var browserViewController = UIDocumentBrowserViewController(forOpening: nil)
        public class func createDocumentAction(withIntent i: UIDocument.CreationIntent) -> UIAction {
            UIAction(title: String(system: "Create Document")) { _ in unready("a document made from the first screen of an app") as Void }
        }
    }
}

public let UIDocumentBrowserErrorDomain = "com.apple.DocumentManager"
@_foreign public struct UIDocumentBrowserError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("UIDocumentBrowserErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = UIDocumentBrowserError; case generic = 1, noLocationAvailable }
    public static var _nsErrorDomain: String { UIDocumentBrowserErrorDomain }
    public static var errorDomain: String { UIDocumentBrowserErrorDomain }
    public static var generic: Code { .generic }
    public static var noLocationAvailable: Code { .noLocationAvailable }
}

@MainActor @preconcurrency public protocol UIDocumentBrowserViewControllerDelegate: NSObjectProtocol {
    func documentBrowser(_ controller: UIDocumentBrowserViewController, didPickDocumentsAt documentURLs: [URL])
    func documentBrowser(_ controller: UIDocumentBrowserViewController, didRequestDocumentCreationWithHandler importHandler: @escaping (URL?, UIDocumentBrowserViewController.ImportMode) -> Void)
    func documentBrowser(_ controller: UIDocumentBrowserViewController, didImportDocumentAt sourceURL: URL, toDestinationURL destinationURL: URL)
    func documentBrowser(_ controller: UIDocumentBrowserViewController, failedToImportDocumentAt documentURL: URL, error: (any Error)?)
    func documentBrowser(_ controller: UIDocumentBrowserViewController, applicationActivitiesForDocumentURLs documentURLs: [URL]) -> [UIActivity]
    func documentBrowser(_ controller: UIDocumentBrowserViewController, willPresent activityViewController: UIActivityViewController)
}
extension UIDocumentBrowserViewControllerDelegate {
    public func documentBrowser(_ controller: UIDocumentBrowserViewController, didPickDocumentsAt documentURLs: [URL]) {}
    public func documentBrowser(_ controller: UIDocumentBrowserViewController, didRequestDocumentCreationWithHandler importHandler: @escaping (URL?, UIDocumentBrowserViewController.ImportMode) -> Void) { importHandler(nil, .none) }
    public func documentBrowser(_ controller: UIDocumentBrowserViewController, didImportDocumentAt sourceURL: URL, toDestinationURL destinationURL: URL) {}
    public func documentBrowser(_ controller: UIDocumentBrowserViewController, failedToImportDocumentAt documentURL: URL, error: (any Error)?) {}
    public func documentBrowser(_ controller: UIDocumentBrowserViewController, applicationActivitiesForDocumentURLs documentURLs: [URL]) -> [UIActivity] { [] }
    public func documentBrowser(_ controller: UIDocumentBrowserViewController, willPresent activityViewController: UIActivityViewController) {}
}
/// All documents of an app, as the Files app shows them. What it does to files is here; the screen itself isn't.
@MainActor @preconcurrency open class UIDocumentBrowserViewController: UIViewController {
    @_foreign("UIDocumentBrowserImportMode") public nonisolated enum ImportMode: UInt, Sendable { case none, copy, move }
    @_foreign("UIDocumentBrowserUserInterfaceStyle") public nonisolated enum BrowserUserInterfaceStyle: UInt, Sendable { case white, light, dark }
    public let contentTypesForRecentDocuments: [UTType]
    public init(forOpening t: [UTType]?) { contentTypesForRecentDocuments = t ?? []; super.init(nibName: nil, bundle: nil) }
    public convenience init(forOpeningContentTypes t: [UTType]?) { self.init(forOpening: t) }
    public required init?(coder: NSCoder) { contentTypesForRecentDocuments = []; super.init(coder: coder) }
    open weak var delegate: (any UIDocumentBrowserViewControllerDelegate)?
    open var allowsDocumentCreation = true, allowsPickingMultipleItems = false, shouldShowFileExtensions = false
    open var browserUserInterfaceStyle = BrowserUserInterfaceStyle.white, localizedCreateDocumentActionTitle = String(system: "Create Document"), defaultDocumentAspectRatio: CGFloat = 2.0 / 3
    open var additionalLeadingNavigationBarButtonItems: [UIBarButtonItem] = [], additionalTrailingNavigationBarButtonItems: [UIBarButtonItem] = [], customActions: [UIDocumentBrowserAction] = []
    open var activeDocumentCreationIntent: UIDocument.CreationIntent? { nil }
    open override func viewDidLoad() { super.viewDidLoad(); unready("the browser of an app's documents: UIDocumentBrowserViewController") as Void }

    private func free(_ name: String, in folder: URL) -> URL {
        let (base, kind) = { ($0.deletingPathExtension().lastPathComponent, $0.pathExtension) }(URL(fileURLWithPath: name))
        var n = 1, u = folder.appendingPathComponent(name)
        while FileManager.default.fileExists(atPath: u.path) { n += 1; u = folder.appendingPathComponent("\(base) \(n)" + (kind.isEmpty ? "" : "." + kind)) }
        return u
    }
    open func importDocument(at u: URL, nextToDocumentAt neighbour: URL, mode: ImportMode, completionHandler done: @escaping (URL?, (any Error)?) -> Void) {
        guard mode != .none else { return done(nil, UIDocumentBrowserError(.generic)) }
        let to = free(u.lastPathComponent, in: neighbour.deletingLastPathComponent())
        do { if mode == .move { try FileManager.default.moveItem(at: u, to: to) } else { try FileManager.default.copyItem(at: u, to: to) }; DispatchQueue.main.async { done(to, nil) } } catch { DispatchQueue.main.async { done(nil, error) } }
    }
    public func importDocument(at u: URL, nextToDocumentAt neighbour: URL, mode: ImportMode) async throws -> URL { try await withCheckedThrowingContinuation { c in importDocument(at: u, nextToDocumentAt: neighbour, mode: mode) { u, e in if let u { c.resume(returning: u) } else { c.resume(throwing: e!) } } } }
    open func renameDocument(at u: URL, proposedName: String, completionHandler done: @escaping (URL?, (any Error)?) -> Void) {
        let kind = u.pathExtension, name = kind.isEmpty || proposedName.hasSuffix("." + kind) ? proposedName : proposedName + "." + kind
        let to = name == u.lastPathComponent ? u : free(name, in: u.deletingLastPathComponent())
        do { if to != u { try FileManager.default.moveItem(at: u, to: to) }; DispatchQueue.main.async { done(to, nil) } } catch { DispatchQueue.main.async { done(nil, error) } }
    }
    public func renameDocument(at u: URL, proposedName: String) async throws -> URL { try await withCheckedThrowingContinuation { c in renameDocument(at: u, proposedName: proposedName) { u, e in if let u { c.resume(returning: u) } else { c.resume(throwing: e!) } } } }
    open func revealDocument(at u: URL, importIfNeeded: Bool, completion: ((URL?, (any Error)?) -> Void)? = nil) { unready("a document that the browser scrolls to") }
    open func transitionController(forDocumentAt u: URL) -> UIDocumentBrowserTransitionController { UIDocumentBrowserTransitionController() }
}
/// A screen that grows out of the picture of its document
@MainActor @preconcurrency open class UIDocumentBrowserTransitionController: NSObject, UIViewControllerAnimatedTransitioning {
    open var loadingProgress: Progress?
    open weak var targetView: UIView?
    open func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { 0.5 }
    open func animateTransition(using c: any UIViewControllerContextTransitioning) { unready("a screen that grows out of the picture of its document") }
}
@MainActor @preconcurrency open class UIDocumentBrowserAction: NSObject {
    public nonisolated struct Availability: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let menu = Self(rawValue: 1), navigationBar = Self(rawValue: 2) }
    public let identifier: String, localizedTitle: String, availability: Availability
    private let handler: ([URL]) -> Void
    open var image: UIImage?, supportedContentTypes = ["public.item"], supportsMultipleItems = true
    public init(identifier: String, localizedTitle: String, availability: Availability, handler: @escaping ([URL]) -> Void) { (self.identifier, self.localizedTitle, self.availability, self.handler) = (identifier, localizedTitle, availability, handler); super.init() }
}

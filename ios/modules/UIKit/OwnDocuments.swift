import Foundation
import UniformTypeIdentifiers

// A document of an app's own: what it holds goes to its file away from the main thread, and comes back on it. In which order an app is asked isn't measured yet.

@MainActor @preconcurrency open class UIDocument: NSObject, NSFilePresenter, ProgressReporting {
    @_foreign("UIDocumentChangeKind") public nonisolated enum ChangeKind: Int, Sendable { case done, undone, redone, cleared }
    @_foreign("UIDocumentSaveOperation") public nonisolated enum SaveOperation: Int, Sendable { case forCreating, forOverwriting }
    @_foreign("UIDocumentState") public nonisolated struct State: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let normal = Self([]), closed = Self(rawValue: 1), inConflict = Self(rawValue: 2), savingError = Self(rawValue: 4), editingDisabled = Self(rawValue: 8), progressAvailable = Self(rawValue: 16)
    }
    public nonisolated static let stateChangedNotification = Notification.Name("UIDocumentStateChangedNotification"), userActivityURLKey = "NSUserActivityDocumentURL"
    /// A file that can't be written is copied before it is changed. All that an app gets here can be.
    public nonisolated static let didMoveToWritableLocationNotification = Notification.Name("UIDocumentDidMoveToWritableLocationNotification"), didMoveToWritableLocationOldURLKey = "UIDocumentDidMoveToWritableLocationOldURLKey"
    /// What is asked for off the main thread is behind a lock.
    private nonisolated let kept: Kept
    private final class Kept: @unchecked Sendable {
        private let lock = NSLock()
        private var url: URL, date: Date?
        init(_ u: URL) { url = u }
        var at: URL { get { lock.withLock { url } } set { lock.withLock { url = newValue } } }
        var when: Date? { get { lock.withLock { date } } set { lock.withLock { date = newValue } } }
    }
    /// What reads and writes does so one after the other.
    private nonisolated let line = DispatchQueue(label: "UIDocument File Access")
    public init(fileURL: URL) {
        precondition(fileURL.isFileURL, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'fileURL must be a file URL'")
        kept = Kept(fileURL)
        super.init()
    }
    deinit { NSFileCoordinator.removeFilePresenter(self); for h in heard { NotificationCenter.default.removeObserver(h) } }

    public nonisolated var fileURL: URL { kept.at }
    open nonisolated var fileModificationDate: Date? { get { kept.when } set { kept.when = newValue } }
    open var localizedName: String { fileURL.deletingPathExtension().lastPathComponent }
    open var fileType: String? { UTType(filenameExtension: fileURL.pathExtension)?.identifier }
    open var savingFileType: String? { fileType }
    open private(set) var documentState = State.closed { didSet { if documentState != oldValue { NotificationCenter.default.post(name: Self.stateChangedNotification, object: self) } } }
    public let progress = Progress(totalUnitCount: 1)
    private func says(_ s: State, _ on: Bool) { var new = documentState; if on { new.insert(s) } else { new.remove(s) }; documentState = new }

    // MARK: What an app says of it
    open func contents(forType: String) throws -> Any {
        unwritten("-contentsForType:error:")
    }
    open func load(fromContents: Any, ofType: String?) throws {
        unwritten("-loadFromContents:ofType:error:")
    }
    private func unwritten(_ what: String) -> Never { preconditionFailure("*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: '\(what) is not implemented by \(type(of: self)): a subclass has to'") }
    open func disableEditing() {}
    open func enableEditing() {}

    // MARK: Opening and closing
    open func open(completionHandler done: ((Bool) -> Void)? = nil) { takes(fileURL, opens: true, done) }
    open func revert(toContentsOf u: URL, completionHandler done: ((Bool) -> Void)? = nil) {
        disableEditing()
        says(.editingDisabled, true)
        takes(u, opens: false) { [self] ok in says(.editingDisabled, false); enableEditing(); done?(ok) }
    }
    private func takes(_ u: URL, opens: Bool, _ done: ((Bool) -> Void)?) {
        performAsynchronousFileAccess { [self] in
            var wrong: (any Error)?
            NSFileCoordinator(filePresenter: self).coordinate(readingItemAt: u, error: nil) { at in do { try read(from: at); kept.when = Self.date(at) } catch { wrong = error } }
            let end = wrong
            DispatchQueue.main.async { MainActor.assumeIsolated { [self] in
                if let end { handleError(end, userInteractionPermitted: true); done?(false); return }
                updateChangeCount(.cleared)
                if opens { stands() }
                done?(true)
            } }
        }
    }
    /// It is open from now on, and hears of what others do to its file.
    private func stands() { guard documentState.contains(.closed) else { return }; NSFileCoordinator.addFilePresenter(self); says(.closed, false) }
    private nonisolated static func date(_ u: URL) -> Date? { (try? FileManager.default.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date }
    open nonisolated func read(from u: URL) throws {
        var folder: ObjCBool = false
        let all: Any = FileManager.default.fileExists(atPath: u.path, isDirectory: &folder) && folder.boolValue ? try FileWrapper(url: u, options: .immediate) : try Data(contentsOf: u)
        nonisolated(unsafe) let what = all
        let wrong: (any Error)? = Self.onMain { do { try self.load(fromContents: what, ofType: self.fileType); return nil } catch { return error } }
        if let wrong { throw wrong }
    }
    private nonisolated static func onMain<T>(_ f: @MainActor () -> T) -> T { nonisolated(unsafe) var all: T?; if Thread.isMainThread { all = MainActor.assumeIsolated(f) } else { DispatchQueue.main.sync { all = MainActor.assumeIsolated(f) } }; return all! }
    open func close(completionHandler done: ((Bool) -> Void)? = nil) {
        guard !documentState.contains(.closed) else { done?(true); return }
        let end: (Bool) -> Void = { [self] ok in
            waits?.invalidate()
            NSFileCoordinator.removeFilePresenter(self)
            if ok { says(.closed, true) }
            done?(ok)
        }
        if hasUnsavedChanges { autosave(completionHandler: end) } else { performAsynchronousFileAccess { DispatchQueue.main.async { MainActor.assumeIsolated { end(true) } } } }
    }

    // MARK: Saving
    open func save(to u: URL, for o: SaveOperation, completionHandler done: ((Bool) -> Void)? = nil) {
        let what: Any, more: [AnyHashable: Any]
        do { (what, more) = (try contents(forType: savingFileType ?? "public.data"), try fileAttributesToWrite(to: u, for: o)) } catch {
            handleError(error, userInteractionPermitted: true)
            done?(false)
            return
        }
        let token = changeCountToken(for: o)
        performAsynchronousFileAccess { [self] in
            var wrong: (any Error)?
            NSFileCoordinator(filePresenter: self).coordinate(writingItemAt: u, options: o == .forOverwriting ? .forReplacing : [], error: nil) { at in do { try writeContents(what, andAttributes: more, safelyTo: at, for: o); kept.when = Self.date(at) } catch { wrong = error } }
            let end = wrong
            DispatchQueue.main.async { MainActor.assumeIsolated { [self] in
                if let end { says(.savingError, true); handleError(end, userInteractionPermitted: true); done?(false); return }
                says(.savingError, false)
                kept.at = u
                updateChangeCount(withToken: token, for: o)
                stands()
                done?(true)
            } }
        }
    }
    open func autosave(completionHandler done: ((Bool) -> Void)? = nil) { if hasUnsavedChanges { save(to: fileURL, for: .forOverwriting, completionHandler: done) } else { done?(true) } }
    /// First beside the file, and then in its place.
    open nonisolated func writeContents(_ c: Any, andAttributes a: [AnyHashable: Any]? = nil, safelyTo u: URL, for o: SaveOperation) throws {
        let files = FileManager.default, dir = files.temporaryDirectory.appendingPathComponent(UUID().uuidString), new = dir.appendingPathComponent(u.lastPathComponent), old = files.fileExists(atPath: u.path)
        try files.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: dir) }
        try writeContents(c, to: new, for: o, originalContentsURL: old ? u : nil)
        if let a { let known = Dictionary(uniqueKeysWithValues: a.compactMap { k, v in (k.base as? FileAttributeKey ?? (k.base as? String).map { FileAttributeKey(rawValue: $0) }).map { ($0, v) } }); if !known.isEmpty { try files.setAttributes(known, ofItemAtPath: new.path) } }
        if old { _ = try files.replaceItemAt(u, withItemAt: new) } else { try files.moveItem(at: new, to: u) }
    }
    open nonisolated func writeContents(_ c: Any, to u: URL, for: SaveOperation, originalContentsURL: URL?) throws {
        if let d = c as? Data { try d.write(to: u) } else if let f = c as? FileWrapper { try f.write(to: u, options: [], originalContentsURL: originalContentsURL) }
        else { preconditionFailure("*** Terminating app due to uncaught exception 'NSInternalInconsistencyException', reason: 'The default implementation of -[UIDocument writeContents:toURL:forSaveOperation:originalContentsURL:error:] only understands contents of type NSFileWrapper or NSData, not \(type(of: c)). You must override one of the write methods to support custom content types'") }
    }
    open nonisolated func fileAttributesToWrite(to: URL, for: SaveOperation) throws -> [AnyHashable: Any] { [FileAttributeKey.extensionHidden: true] }
    open func fileNameExtension(forType t: String?, saveOperation: SaveOperation) -> String { t.flatMap { UTType($0)?.preferredFilenameExtension } ?? fileURL.pathExtension }
    open nonisolated func performAsynchronousFileAccess(_ f: @escaping () -> Void) { nonisolated(unsafe) let f = f; line.async { f() } }

    // MARK: What has changed
    private var changes = 0, waits: Timer?, heard: [any NSObjectProtocol] = [], undoes: UndoManager?
    open var hasUnsavedChanges: Bool { changes != 0 }
    open func updateChangeCount(_ k: ChangeKind) {
        switch k { case .done, .redone: changes += 1; case .undone: changes -= 1; case .cleared: changes = 0 }
        asksToSave()
    }
    /// It saves itself some time after it has changed.
    private func asksToSave() {
        guard hasUnsavedChanges, !documentState.contains(.closed) else { waits?.invalidate(); waits = nil; return }
        guard waits?.isValid != true else { return }
        waits = Timer.scheduledTimer(withTimeInterval: 15, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.autosave() } }
    }
    private final class Token { let n: Int; init(_ n: Int) { self.n = n } }
    /// What changes while it is being written isn't saved yet.
    open func changeCountToken(for: SaveOperation) -> Any { Token(changes) }
    open func updateChangeCount(withToken t: Any, for: SaveOperation) { if let t = t as? Token { changes -= t.n }; asksToSave() }
    open var undoManager: UndoManager! {
        get { if undoes == nil { undoes = UndoManager(); hears() }; return undoes }
        set { undoes = newValue; hears() }
    }
    private func hears() {
        let c = NotificationCenter.default
        for h in heard { c.removeObserver(h) }
        heard = []
        guard let u = undoes else { return }
        for (n, k) in [(NSNotification.Name.NSUndoManagerDidCloseUndoGroup, ChangeKind.done), (.NSUndoManagerDidUndoChange, .undone), (.NSUndoManagerDidRedoChange, .redone)] {
            heard.append(c.addObserver(forName: n, object: u, queue: nil) { [weak self, weak u] _ in MainActor.assumeIsolated { if let u, k != .done || u.groupingLevel == 0 && u.canUndo && !u.isUndoing { self?.updateChangeCount(k) } } })
        }
    }

    // MARK: What goes wrong
    open func handleError(_ e: any Error, userInteractionPermitted: Bool) { finishedHandlingError(e, recovered: false) }
    open func finishedHandlingError(_ e: any Error, recovered: Bool) {}
    open func userInteractionNoLongerPermitted(forError: any Error) {}

    // MARK: What others do to its file, and what somebody does with it
    open nonisolated var presentedItemURL: URL? { fileURL }
    open nonisolated var presentedItemOperationQueue: OperationQueue { .main }
    open nonisolated func presentedItemDidMove(to u: URL) { kept.at = u }
    /// Another has written to it: what it holds is read again, if nothing of it waits to be saved.
    open nonisolated func presentedItemDidChange() {
        Self.onMain { [self] in
            guard !documentState.contains(.closed), let now = Self.date(fileURL), now != fileModificationDate else { return }
            if hasUnsavedChanges { says(.inConflict, true) } else { revert(toContentsOf: fileURL) }
        }
    }
    open nonisolated func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { Self.onMain { [self] in autosave { ok in completionHandler(ok ? nil : CocoaError(.fileWriteUnknown)) } } }
    open var userActivity: NSUserActivity?
    open func updateUserActivityState(_ a: NSUserActivity) { a.addUserInfoEntries(from: [Self.userActivityURLKey: fileURL]) }
    open func restoreUserActivityState(_ a: NSUserActivity) {}
}
extension UIDocument {
    @discardableResult public func open() async -> Bool { await withCheckedContinuation { c in open { c.resume(returning: $0) } } }
    @discardableResult public func close() async -> Bool { await withCheckedContinuation { c in close { c.resume(returning: $0) } } }
    @discardableResult public func save(to u: URL, for o: SaveOperation) async -> Bool { await withCheckedContinuation { c in save(to: u, for: o) { c.resume(returning: $0) } } }
    @discardableResult public func autosave() async -> Bool { await withCheckedContinuation { c in autosave { c.resume(returning: $0) } } }
    @discardableResult public func revert(toContentsOf u: URL) async -> Bool { await withCheckedContinuation { c in revert(toContentsOf: u) { c.resume(returning: $0) } } }
}

@_foreign("NSProgressKind") public struct ProgressKind: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue s: String) { rawValue = s }; public static let file = Self(rawValue: "NSProgressKindFile") }
public struct ProgressUserInfoKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue s: String) { rawValue = s }
    public static let estimatedTimeRemainingKey = Self(rawValue: "NSProgressEstimatedTimeRemainingKey"), throughputKey = Self(rawValue: "NSProgressThroughputKey"), fileOperationKindKey = Self(rawValue: "NSProgressFileOperationKindKey"), fileURLKey = Self(rawValue: "NSProgressFileURLKey"), fileTotalCountKey = Self(rawValue: "NSProgressFileTotalCountKey"), fileCompletedCountKey = Self(rawValue: "NSProgressFileCompletedCountKey")
}
/// How far something has come, of which others may be a part.
open class Progress: NSObject, @unchecked Sendable {
    nonisolated(unsafe) private static var stack: [(Progress, Int64)] = []
    @available(*, noasync, message: "Progress for the current thread cannot be used in async contexts.") open class func current() -> Progress? { stack.last?.0 }
    private weak var parent: Progress?
    private var share: Int64 = 0, inner: [(Progress, Int64)] = [], info: [ProgressUserInfoKey: Any] = [:], said: String?, more: String?
    public init(parent p: Progress?, userInfo: [ProgressUserInfoKey: Any]? = nil) { info = userInfo ?? [:]; super.init(); if let p { p.take(self) } }
    public override convenience init() { self.init(parent: nil) }
    public convenience init(totalUnitCount n: Int64) { self.init(parent: Progress.current()); totalUnitCount = n }
    public convenience init(totalUnitCount n: Int64, parent: Progress, pendingUnitCount: Int64) { self.init(parent: nil); totalUnitCount = n; parent.addChild(self, withPendingUnitCount: pendingUnitCount) }
    open class func discreteProgress(totalUnitCount n: Int64) -> Progress { let p = Progress(parent: nil); p.totalUnitCount = n; return p }
    private func take(_ p: Progress) { guard let i = Progress.stack.lastIndex(where: { $0.0 === self }), Progress.stack[i].1 > 0 else { return }; let n = Progress.stack[i].1; Progress.stack[i].1 = 0; addChild(p, withPendingUnitCount: n) }
    @available(*, noasync, message: "Progress for the current thread cannot be used in async contexts.") open func becomeCurrent(withPendingUnitCount n: Int64) { Progress.stack.append((self, n)) }
    @available(*, noasync, message: "Progress for the current thread cannot be used in async contexts.") open func resignCurrent() { guard let (p, n) = Progress.stack.popLast(), p === self else { preconditionFailure("Progress was not the current progress on this thread") }; if n > 0 { completedUnitCount += n } }
    open func performAsCurrent<R>(withPendingUnitCount n: Int64, using f: () throws -> R) rethrows -> R { becomeCurrent(withPendingUnitCount: n); defer { resignCurrent() }; return try f() }
    open func addChild(_ p: Progress, withPendingUnitCount n: Int64) { p.parent = self; p.share = n; inner.append((p, n)); if p.isFinished { p.finished() }; changed() }
    @objc open var totalUnitCount: Int64 = 0 { didSet { changed(\Progress.totalUnitCount, from: oldValue, to: totalUnitCount); changed() } }
    @objc open var completedUnitCount: Int64 = 0 { didSet { changed(\Progress.completedUnitCount, from: oldValue, to: completedUnitCount); changed() } }
    private var seen = (part: 0.0, done: false)
    /// Called at each change, for what watches it.
    public var whenChanged: ((Progress) -> Void)?
    private func changed() {
        if isFinished { finished() }
        let old = seen
        seen = (fractionCompleted, isFinished)
        if old.part != seen.part { changed(\Progress.fractionCompleted, from: old.part, to: seen.part) }
        if old.done != seen.done { changed(\Progress.isFinished, from: old.done, to: seen.done) }
        whenChanged?(self)
        parent?.changed()
    }
    private func finished() { guard let p = parent, let i = p.inner.firstIndex(where: { $0.0 === self }) else { return }; p.inner.remove(at: i); parent = nil; p.completedUnitCount += share }
    @objc open var fractionCompleted: Double {
        if totalUnitCount <= 0 { return completedUnitCount > 0 && totalUnitCount == 0 ? 1 : 0 }
        return (Double(completedUnitCount) + inner.reduce(0) { $0 + Double($1.1) * $1.0.fractionCompleted }) / Double(totalUnitCount)
    }
    open var isIndeterminate: Bool { totalUnitCount < 0 || completedUnitCount < 0 || totalUnitCount == 0 && completedUnitCount == 0 }
    @objc open var isFinished: Bool { !isIndeterminate && completedUnitCount >= totalUnitCount }
    open var isCancellable = true, isPausable = false, kind: ProgressKind?
    @objc open private(set) var isCancelled = false { didSet { changed(\Progress.isCancelled, from: oldValue, to: isCancelled) } }
    @objc open private(set) var isPaused = false { didSet { changed(\Progress.isPaused, from: oldValue, to: isPaused) } }
    open var cancellationHandler: (() -> Void)?, pausingHandler: (() -> Void)?, resumingHandler: (() -> Void)?
    open func cancel() { guard !isCancelled else { return }; isCancelled = true; cancellationHandler?(); for p in inner { p.0.cancel() } }
    open func pause() { guard !isPaused else { return }; isPaused = true; pausingHandler?(); for p in inner { p.0.pause() } }
    open func resume() { guard isPaused else { return }; isPaused = false; resumingHandler?(); for p in inner { p.0.resume() } }
    open var userInfo: [ProgressUserInfoKey: Any] { info }
    open func setUserInfoObject(_ v: Any?, forKey k: ProgressUserInfoKey) { info[k] = v }
    @_foreign("NSProgressFileOperationKind") public struct FileOperationKind: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue s: String) { rawValue = s }
        private init(own s: String) { rawValue = "NSProgressFileOperationKind" + s }
        public static let downloading = Self(own: "Downloading"), decompressingAfterDownloading = Self(own: "DecompressingAfterDownloading"), receiving = Self(own: "Receiving"), copying = Self(own: "Copying"), uploading = Self(own: "Uploading"), duplicating = Self(own: "Duplicating")
    }
    // Of files: all of it is in `userInfo`.
    open var fileOperationKind: FileOperationKind? { get { (info[.fileOperationKindKey] as? String).map { FileOperationKind(rawValue: $0) } } set { info[.fileOperationKindKey] = newValue?.rawValue } }
    open var fileURL: URL? { get { info[.fileURLKey] as? URL } set { info[.fileURLKey] = newValue } }
    open var fileTotalCount: Int? { get { info[.fileTotalCountKey] as? Int } set { info[.fileTotalCountKey] = newValue } }
    open var fileCompletedCount: Int? { get { info[.fileCompletedCountKey] as? Int } set { info[.fileCompletedCountKey] = newValue } }
    open var throughput: Int? { get { info[.throughputKey] as? Int } set { info[.throughputKey] = newValue } }
    open var estimatedTimeRemaining: TimeInterval? { get { info[.estimatedTimeRemainingKey] as? TimeInterval } set { info[.estimatedTimeRemainingKey] = newValue } }
    open var localizedDescription: String! { get { if kind == .file { unready("the words of the progress of files") }; return said ?? (isIndeterminate ? "" : fractionCompleted.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down)) + " completed") } set { said = newValue } }
    open var localizedAdditionalDescription: String! { get { if kind == .file { unready("the words of the progress of files") }; return more ?? (isIndeterminate ? "" : "\(completedUnitCount.formatted()) of \(totalUnitCount.formatted())") } set { more = newValue } }
    open override var description: String { "\(super.description) : Parent: \(parent.map { ObjectBox.at($0) } ?? "0x0") (portion: \(share)) / Fraction completed: \(String(format: "%.4f", fractionCompleted)) / Completed: \(completedUnitCount) of \(totalUnitCount)  " }
}
public protocol ProgressReporting: NSObjectProtocol { var progress: Progress { get } }

extension NSNotification.Name {
    public static let NSUndoManagerCheckpoint = Self("NSUndoManagerCheckpointNotification"), NSUndoManagerDidOpenUndoGroup = Self("NSUndoManagerDidOpenUndoGroupNotification"), NSUndoManagerDidCloseUndoGroup = Self("NSUndoManagerDidCloseUndoGroupNotification"), NSUndoManagerWillCloseUndoGroup = Self("NSUndoManagerWillCloseUndoGroupNotification"), NSUndoManagerDidUndoChange = Self("NSUndoManagerDidUndoChangeNotification"), NSUndoManagerDidRedoChange = Self("NSUndoManagerDidRedoChangeNotification"), NSUndoManagerWillUndoChange = Self("NSUndoManagerWillUndoChangeNotification"), NSUndoManagerWillRedoChange = Self("NSUndoManagerWillRedoChangeNotification")
}
@MainActor open class UndoManager: NSObject {
    private final class Group { var name = "", acts: [(AnyObject, () -> Void)] = [], inner: [Group] = [] }
    private var undos: [Group] = [], redos: [Group] = [], open_: [Group] = [], off = 0, late = false
    public override init() {}
    open var groupsByEvent = true
    open var levelsOfUndo = 0 { didSet { trim() } }
    open private(set) var isUndoing = false, isRedoing = false
    open var groupingLevel: Int { open_.count }
    open var isUndoRegistrationEnabled: Bool { off == 0 }
    open func disableUndoRegistration() { off += 1 }
    open func enableUndoRegistration() { precondition(off > 0, "NSInternalInconsistencyException: enableUndoRegistration may only be invoked with matching call to disableUndoRegistration"); off -= 1 }
    private func say(_ n: NSNotification.Name) { NotificationCenter.default.post(name: n, object: self) }
    private func trim() { if levelsOfUndo > 0, undos.count > levelsOfUndo { undos.removeFirst(undos.count - levelsOfUndo) } }

    open func beginUndoGrouping() { say(.NSUndoManagerCheckpoint); open_.append(Group()); say(.NSUndoManagerDidOpenUndoGroup) }
    open func endUndoGrouping() {
        precondition(!open_.isEmpty, "NSInternalInconsistencyException: endUndoGrouping called with no matching begin")
        say(.NSUndoManagerCheckpoint); say(.NSUndoManagerWillCloseUndoGroup)
        let g = open_.removeLast()
        if let up = open_.last { up.acts += g.acts; if up.name.isEmpty { up.name = g.name } }
        else if !g.acts.isEmpty { undos.append(g); trim() }
        say(.NSUndoManagerDidCloseUndoGroup)
    }
    private func add(_ target: AnyObject, _ f: @escaping () -> Void) {
        guard off == 0 else { return }
        if open_.isEmpty {
            precondition(groupsByEvent, "NSInternalInconsistencyException: must begin a group before registering undo")
            beginUndoGrouping()
            late = true
            // The event that is being dealt with is over once its thread turns to the next one.
            RunLoop.current.perform { [weak self] in self?.close() }
        }
        open_.last!.acts.append((target, f))
        if !isUndoing, !isRedoing { redos = [] }
    }
    private func close() { if late, !open_.isEmpty { late = false; while !open_.isEmpty { endUndoGrouping() } } }
    open func registerUndo<T: AnyObject>(withTarget t: T, handler: @escaping (T) -> Void) { add(t) { [unowned t] in handler(t) } }
    open var canUndo: Bool { !undos.isEmpty || open_.contains { !$0.acts.isEmpty } }
    open var canRedo: Bool { say(.NSUndoManagerCheckpoint); return !redos.isEmpty }
    open func undo() { if open_.count == 1 { late = false; endUndoGrouping() }; undoNestedGroup() }
    open func undoNestedGroup() {
        precondition(open_.isEmpty, "NSInternalInconsistencyException: undo was called with too many nested undo groups")
        guard let g = undos.popLast() else { return }
        say(.NSUndoManagerWillUndoChange)
        isUndoing = true
        run(g)
        isUndoing = false
        say(.NSUndoManagerDidUndoChange)
    }
    open func redo() {
        guard open_.isEmpty, let g = redos.popLast() else { return }
        say(.NSUndoManagerWillRedoChange)
        isRedoing = true
        run(g)
        isRedoing = false
        say(.NSUndoManagerDidRedoChange)
    }
    /// What is registered meanwhile makes a group of its own, of which nobody is told.
    private func run(_ g: Group) {
        let new = Group()
        new.name = g.name; open_.append(new)
        for a in g.acts.reversed() { a.1() }
        open_.removeAll()
        if !new.acts.isEmpty { if isUndoing { redos.append(new) } else { undos.append(new); trim() } }
    }
    open func removeAllActions() { (undos, redos, open_, late) = ([], [], [], false) }
    open func removeAllActions(withTarget t: Any) { let o = t as AnyObject; for list in [undos, redos, open_] { for g in list { g.acts.removeAll { $0.0 === o } } }; undos.removeAll { $0.acts.isEmpty }; redos.removeAll { $0.acts.isEmpty } }
    open func setActionName(_ s: String) { if let g = open_.last ?? undos.last { g.name = s } }
    open var undoActionName: String { (open_.first { !$0.name.isEmpty } ?? undos.last)?.name ?? "" }
    open var redoActionName: String { redos.last?.name ?? "" }
    open func undoMenuTitle(forUndoActionName s: String) -> String { "Undo " + s }
    open func redoMenuTitle(forUndoActionName s: String) -> String { "Redo " + s }
    open var undoMenuItemTitle: String { undoActionName.isEmpty ? "Undo" : undoMenuTitle(forUndoActionName: undoActionName) }
    open var redoMenuItemTitle: String { redoActionName.isEmpty ? "Redo" : redoMenuTitle(forUndoActionName: redoActionName) }
}

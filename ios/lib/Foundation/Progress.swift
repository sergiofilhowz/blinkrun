@_foreign("NSProgressKind") public struct ProgressKind: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue s: String) { rawValue = s }; public static let file = Self(rawValue: "NSProgressKindFile") }
public struct ProgressUserInfoKey: NamedText, Hashable, Sendable {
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
    open func addChild(_ p: Progress, withPendingUnitCount n: Int64) { turn { p.parent = self; p.share = n; inner.append((p, n)); if p.isFinished { p.finished() } } }
    private var all: Int64 = 0, done: Int64 = 0
    open var totalUnitCount: Int64 { get { all } set { if newValue != all { turn { all = newValue } } } }
    open var completedUnitCount: Int64 { get { done } set { if newValue != done { turn { done = newValue } } } }
    /// Called at each change, for what watches it.
    public var whenChanged: ((Progress) -> Void)?
    /// What hangs on the counts, in the order in which who watches it hears of what is another one: of those above it too
    private static let hang = ["isFinished", "completedUnitCount", "totalUnitCount", "fractionCompleted", "isIndeterminate"]
    private var values: [NSObject] { [isFinished as NSNumber, done as NSNumber, all as NSNumber, fractionCompleted as NSNumber, isIndeterminate as NSNumber] }
    open override class func automaticallyNotifiesObservers(forKey key: String) -> Bool { !hang.contains(key) && super.automaticallyNotifiesObservers(forKey: key) }
    open override class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> { key.hasPrefix("localized") ? ["completedUnitCount", "totalUnitCount", "fractionCompleted"] : super.keyPathsForValuesAffectingValue(forKey: key) }
    private func turn(_ f: () -> Void) {
        let up = Array(sequence(first: self) { $0.parent })
        defer { for p in up { p.whenChanged?(p) } }
        func all() { f(); for p in up where p.isFinished { p.finished() } }
        if KeyWatchers.all.isEmpty { return all() }
        let old = up.map { ($0, $0.values) }, was = up.map { ($0.all, $0.done, $0.parent, $0.inner) }
        all()
        let new = up.map { ($0.all, $0.done, $0.parent, $0.inner) }
        var told: [(Progress, String)] = []
        for (p, old) in old { for ((k, a), b) in zip(zip(Self.hang, old), p.values) where a != b { told.append((p, k)) } }
        // Each hears what was while that is still so.
        for (p, w) in zip(up, was) { (p.all, p.done, p.parent, p.inner) = w }
        for (p, k) in told { p.willChangeValue(forKey: k) }
        for (p, n) in zip(up, new) { (p.all, p.done, p.parent, p.inner) = n }
        for (p, k) in told { p.didChangeValue(forKey: k) }
    }
    /// What has come to its end counts as the part that it was of the one above.
    private func finished() { guard let p = parent, let i = p.inner.firstIndex(where: { $0.0 === self }) else { return }; p.inner.remove(at: i); parent = nil; p.done += share }
    @objc open var fractionCompleted: Double {
        if totalUnitCount <= 0 { return completedUnitCount > 0 && totalUnitCount == 0 ? 1 : 0 }
        return (Double(completedUnitCount) + inner.reduce(0) { $0 + Double($1.1) * $1.0.fractionCompleted }) / Double(totalUnitCount)
    }
    open var isIndeterminate: Bool { totalUnitCount < 0 || completedUnitCount < 0 || totalUnitCount == 0 && completedUnitCount == 0 }
    @objc open var isFinished: Bool { !isIndeterminate && completedUnitCount >= totalUnitCount }
    open var isCancellable = true, isPausable = false, kind: ProgressKind?
    open private(set) dynamic var isCancelled = false, isPaused = false
    open var cancellationHandler: (() -> Void)?, pausingHandler: (() -> Void)?, resumingHandler: (() -> Void)?
    open func cancel() { guard !isCancelled else { return }; isCancelled = true; cancellationHandler?(); for p in inner { p.0.cancel() } }
    open func pause() { guard !isPaused else { return }; isPaused = true; pausingHandler?(); for p in inner { p.0.pause() } }
    open func resume() { guard isPaused else { return }; isPaused = false; resumingHandler?(); for p in inner { p.0.resume() } }
    open var userInfo: [ProgressUserInfoKey: Any] { info }
    open func setUserInfoObject(_ v: Any?, forKey k: ProgressUserInfoKey) { info[k] = v }
    @_foreign("NSProgressFileOperationKind") public struct FileOperationKind: NamedText, Hashable, Sendable {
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
    open var estimatedTimeRemaining: TimeInterval? { get { info[.estimatedTimeRemainingKey] as? TimeInterval } set { info[.estimatedTimeRemainingKey] = newValue.map { NSNumber(value: $0) } } }
    open var localizedDescription: String! {
        get {
            if let said { return said }
            if kind == .file { return (Progress.verbs[fileOperationKind?.rawValue ?? ""] ?? "Processing") + (files.map { $0 == 1 ? " 1 file…" : " \($0.formatted()) files…" } ?? " files…") }
            return isIndeterminate || totalUnitCount == 0 ? "" : fractionCompleted.formatted(.percent.precision(.fractionLength(0)).rounded(rule: .down)) + " completed"
        }
        set { said = newValue }
    }
    /// What has come of how much, how fast it goes and how long it still takes: `1.2 MB of 5.0 MB (12 KB/s) — About 1 minute remaining`
    open var localizedAdditionalDescription: String! {
        get {
            if let more { return more }
            let (done, all) = (completedUnitCount, totalUnitCount)
            var out = isIndeterminate || all == 0 ? "" : "\(done.formatted()) of \(all.formatted())", speed = ""
            if kind == .file {
                if all == 0, let n = fileTotalCount, n > 0, let c = fileCompletedCount { out = "\(c.formatted()) of \(n.formatted()) \(n == 1 ? "file" : "files")" }
                else if all == 0 || all < 0 && done > all { out = "" }
                else if done <= all { out = "\(Progress.size(done)) of \(Progress.size(all))" }
                // Only what goes over the network tells how fast it goes, and only in bytes.
                if let k = fileOperationKind, [.downloading, .receiving, .uploading].contains(k), !(all == 0 && (fileTotalCount ?? 0) > 0 && fileCompletedCount != nil) { speed = throughput.map { Progress.size(Int64($0)) + "/s" } ?? "" }
            }
            let left = estimatedTimeRemaining.map { t in
                let f = DateComponentsFormatter()
                (f.unitsStyle, f.allowedUnits, f.includesApproximationPhrase, f.includesTimeRemainingPhrase) = (.full, [.year, .month, .weekOfMonth, .day, .hour, .minute, .second], true, true)
                return f.string(from: t) ?? ""
            } ?? ""
            if out.isEmpty { return left.isEmpty ? speed : speed.isEmpty ? left : "\(left) (\(speed))" }
            return out + (speed.isEmpty ? "" : " (\(speed))") + (left.isEmpty ? "" : " — " + left)
        }
        set { more = newValue }
    }
    private static let verbs = ["Downloading", "Receiving", "Copying", "Uploading", "Duplicating"].reduce(into: ["NSProgressFileOperationKindDecompressingAfterDownloading": "Decompressing"]) { $0["NSProgressFileOperationKind" + $1] = $1 }
    private var files: Int? { fileTotalCount.flatMap { $0 > 0 ? $0 : nil } ?? (fileURL == nil ? nil : 1) }
    private static func size(_ n: Int64) -> String {
        if n < 0 { return "\(UInt64(bitPattern: n))" }
        let f = ByteCountFormatter(); f.countStyle = .file; f.zeroPadsFractionDigits = true
        return f.string(fromByteCount: n)
    }
    open override var description: String { "\(super.description) : Parent: \(parent.map { ObjectBox.at($0) } ?? "0x0") (portion: \(share)) / Fraction completed: \(String(format: "%.4f", fractionCompleted)) / Completed: \(completedUnitCount) of \(totalUnitCount) \(isCancelled ? "CANCELLED" : "") \(isPaused ? "PAUSED" : "")" + inner.map { "\n  " + $0.0.description.replacingOccurrences(of: "\n", with: "\n  ") }.joined() }
}
public protocol ProgressReporting: NSObjectProtocol { var progress: Progress { get } }

extension NSNotification.Name {
    public static let NSUndoManagerCheckpoint = Self("NSUndoManagerCheckpointNotification"), NSUndoManagerDidOpenUndoGroup = Self("NSUndoManagerDidOpenUndoGroupNotification"), NSUndoManagerDidCloseUndoGroup = Self("NSUndoManagerDidCloseUndoGroupNotification"), NSUndoManagerWillCloseUndoGroup = Self("NSUndoManagerWillCloseUndoGroupNotification"), NSUndoManagerDidUndoChange = Self("NSUndoManagerDidUndoChangeNotification"), NSUndoManagerDidRedoChange = Self("NSUndoManagerDidRedoChangeNotification"), NSUndoManagerWillUndoChange = Self("NSUndoManagerWillUndoChangeNotification"), NSUndoManagerWillRedoChange = Self("NSUndoManagerWillRedoChangeNotification")
}
public let NSUndoManagerGroupIsDiscardableKey = "NSUndoManagerGroupIsDiscardableKey", NSUndoCloseGroupingRunLoopOrdering = 350000
extension UndoManager {
    /// What an app says of an action besides its name
    public struct UserInfoKey: RawRepresentable, Hashable, Sendable, ExpressibleByStringLiteral {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ s: String) { rawValue = s }
        public init(stringLiteral s: String) { rawValue = s }
    }
}
@MainActor open class UndoManager: NSObject {
    private final class Group {
        var name = "", acts: [(AnyObject, () -> Void)] = [], said: [UserInfoKey: Any] = [:], discardable = false
        /// How many groups were closed in it, each of which counts while it is open
        var closed = 0
    }
    private var undos: [Group] = [], redos: [Group] = [], open_: [Group] = [], off = 0, late = false
    public override init() {}
    open var groupsByEvent = true
    /// In which modes an event is over
    open var runLoopModes: [RunLoop.Mode] = [.default]
    open var levelsOfUndo = 0 { didSet { trim() } }
    open private(set) var isUndoing = false, isRedoing = false
    open var groupingLevel: Int { open_.count }
    open var isUndoRegistrationEnabled: Bool { off == 0 }
    open func disableUndoRegistration() { off += 1 }
    open func enableUndoRegistration() { if off == 0 { wrong("enableUndoRegistration", "enableUndoRegistration may only be invoked with matching call to disableUndoRegistration") }; off -= 1 }
    private func wrong(_ name: String, _ what: String) { _raise(.internalInconsistencyException, "\(name): NSUndoManager \(ObjectBox.at(self)) is in invalid state, \(what)") }
    private func say(_ n: NSNotification.Name, of g: Group? = nil) { NotificationCenter.default.post(name: n, object: self, userInfo: g?.discardable == true ? [NSUndoManagerGroupIsDiscardableKey: 1 as NSNumber] : nil) }
    private func trim() { if levelsOfUndo > 0, undos.count > levelsOfUndo { undos.removeFirst(undos.count - levelsOfUndo) } }

    open func beginUndoGrouping() { say(.NSUndoManagerCheckpoint); open_.append(Group()); say(.NSUndoManagerDidOpenUndoGroup) }
    open func endUndoGrouping() {
        say(.NSUndoManagerCheckpoint)
        if open_.isEmpty { wrong("_endUndoGroupRemovingIfEmpty:", "endUndoGrouping called with no matching begin") }
        say(.NSUndoManagerWillCloseUndoGroup)
        let g = open_.removeLast()
        if let up = open_.last { up.acts += g.acts; up.closed += 1; if up.name.isEmpty { up.name = g.name }; up.said.merge(g.said) { own, _ in own } }
        // (One in which nothing was done is one to go back to all the same.)
        else { undos.append(g); trim() }
        say(.NSUndoManagerDidCloseUndoGroup, of: g)
    }
    private func add(_ target: AnyObject, _ f: @escaping () -> Void) {
        guard off == 0 else { return }
        if open_.isEmpty {
            if !groupsByEvent { wrong("_registerUndoObject:", "must begin a group before registering undo") }
            beginUndoGrouping()
            late = true
            // The event that is being dealt with is over once its thread turns to the next one.
            RunLoop.current.perform(inModes: runLoopModes) { [weak self] in self?.close() }
        }
        open_.last!.acts.append((target, f))
        if !isUndoing, !isRedoing { redos = [] }
    }
    private func close() { if late, !open_.isEmpty { late = false; while !open_.isEmpty { endUndoGrouping() } } }
    open func registerUndo(withTarget t: Any, selector: Selector, object: Any?) { let t = t as AnyObject; add(t) { [unowned t] in selector.send(to: t, object) } }
    open func registerUndo<T: AnyObject>(withTarget t: T, handler: @escaping (T) -> Void) { add(t) { [unowned t] in handler(t) } }
    open var canUndo: Bool { !undos.isEmpty || !open_.isEmpty }
    open var canRedo: Bool { say(.NSUndoManagerCheckpoint); return !redos.isEmpty }
    open func undo() { say(.NSUndoManagerCheckpoint); if open_.count > 1 { wrong("undo", "undo was called with too many nested undo groups") }; if open_.count == 1 { late = false; endUndoGrouping() }; undoNestedGroup() }
    open func undoNestedGroup() {
        say(.NSUndoManagerCheckpoint)
        if !open_.isEmpty { wrong("undoNestedGroup", "undo was called with too many nested undo groups") }
        guard let g = undos.popLast() else { return }
        say(.NSUndoManagerWillUndoChange)
        isUndoing = true
        run(g)
        isUndoing = false
        say(.NSUndoManagerDidUndoChange, of: g)
    }
    open func redo() {
        say(.NSUndoManagerCheckpoint)
        guard open_.isEmpty, let g = redos.popLast() else { return }
        say(.NSUndoManagerWillRedoChange)
        isRedoing = true
        run(g)
        isRedoing = false
        say(.NSUndoManagerCheckpoint)
        say(.NSUndoManagerDidRedoChange, of: g)
    }
    /// What is registered meanwhile makes a group of its own, which is empty after a redo that registered nothing. Nobody is told that it opens.
    private func run(_ g: Group) {
        let new = Group()
        (new.name, new.said, new.discardable) = (g.name, g.said, g.discardable); open_.append(new)
        say(.NSUndoManagerCheckpoint)
        for a in g.acts.reversed() { a.1() }
        say(.NSUndoManagerCheckpoint)
        open_.removeAll()
        if !isUndoing { undos.append(new); trim() } else if !new.acts.isEmpty { redos.append(new) }
    }
    open func removeAllActions() { (undos, redos, open_, late) = ([], [], [], false) }
    open func removeAllActions(withTarget t: Any) { let o = t as AnyObject; for list in [undos, redos, open_] { for g in list { g.acts.removeAll { $0.0 === o } } }; undos.removeAll { $0.acts.isEmpty }; redos.removeAll { $0.acts.isEmpty } }
    open func setActionName(_ s: String) { if let g = open_.last ?? undos.last { g.name = s } }
    open var undoActionName: String { (open_.first { !$0.name.isEmpty } ?? undos.last)?.name ?? "" }
    open var redoActionName: String { redos.last?.name ?? "" }
    /// How many times it can go back and forth; while a group is open, how many were closed in it.
    open var undoCount: Int { open_.last?.closed ?? undos.count }
    open var redoCount: Int { redos.count }
    /// The group that what is said of an action is said of
    private var current: Group? { open_.last ?? undos.last }
    private var next: Group? { open_.last { !$0.acts.isEmpty } ?? undos.last }
    open func setActionUserInfoValue(_ v: Any?, forKey k: UserInfoKey) { current?.said[k] = v }
    open func undoActionUserInfoValue(forKey k: UserInfoKey) -> Any? { next?.said[k] }
    open func redoActionUserInfoValue(forKey k: UserInfoKey) -> Any? { redos.last?.said[k] }
    /// One that says so may be thrown away when a document can't be kept.
    open func setActionIsDiscardable(_ b: Bool) { current?.discardable = b }
    open var undoActionIsDiscardable: Bool { next?.discardable ?? false }
    open var redoActionIsDiscardable: Bool { redos.last?.discardable ?? false }
    /// Something that takes a message and keeps it for later: only Objective-C has those.
    open func prepare(withInvocationTarget t: Any) -> Any { unready("UndoManager.prepare(withInvocationTarget:)") }
    open func undoMenuTitle(forUndoActionName s: String) -> String { "Undo " + s }
    open func redoMenuTitle(forUndoActionName s: String) -> String { "Redo " + s }
    open var undoMenuItemTitle: String { undoActionName.isEmpty ? "Undo" : undoMenuTitle(forUndoActionName: undoActionName) }
    open var redoMenuItemTitle: String { redoActionName.isEmpty ? "Redo" : redoMenuTitle(forUndoActionName: redoActionName) }
}

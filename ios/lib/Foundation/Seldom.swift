// Classes that an app seldom asks for: pointers in a row that may end, notifications that wait their turn, and what iCloud and the store
// keep elsewhere, of which there is nothing here.

// MARK: Pointers in a row

/// Places for pointers, some of them empty. Of objects that are held weakly, one that ends leaves its place empty.
open class NSPointerArray: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    /// Nor does a phone write one into an archive.
    public required init?(coder c: NSCoder) { c.failWithError(CocoaError(.coderInvalidValue)); return nil }
    open func encode(with c: NSCoder) { c.failWithError(CocoaError(.coderInvalidValue)) }
    public class var supportsSecureCoding: Bool { true }
    private struct Place { weak var weakly: AnyObject?; var held: AnyObject?; var bare: UnsafeMutableRawPointer? }
    private enum Way { case weak, strong, bare }
    private var places: [Place] = []
    /// Somebody put nothing into it.
    private var isHollow = false
    private let way: Way, options: NSPointerFunctions.Options
    /// Memory that is none of an object's is kept as it is given.
    public init(options: NSPointerFunctions.Options = []) { self.options = options; way = options.rawValue & 255 == 5 ? .weak : options.rawValue & 255 == 0 ? .strong : .bare; super.init() }
    public convenience init(pointerFunctions f: NSPointerFunctions) { self.init(options: f.options) }
    open var pointerFunctions: NSPointerFunctions { NSPointerFunctions(options: options) }
    open class func weakObjects() -> NSPointerArray { NSPointerArray(options: .weakMemory) }
    open class func strongObjects() -> NSPointerArray { NSPointerArray(options: .strongMemory) }
    private func place(_ p: UnsafeMutableRawPointer?) -> Place {
        guard let p else { isHollow = true; return Place() }
        if way == .bare { return Place(bare: p) }
        let o = Unmanaged<AnyObject>.fromOpaque(p).takeUnretainedValue()
        return way == .weak ? Place(weakly: o) : Place(held: o)
    }
    private func at(_ i: Int, _ most: Int, _ what: String, _ name: String) { if i < 0 || i >= most { _raise(what == "access" ? .rangeException : .invalidArgumentException, "*** -[NSConcretePointerArray \(name)]: attempt to \(what) pointer at index \(UInt(bitPattern: i)) beyond bounds \(places.count)") } }
    open func pointer(at i: Int) -> UnsafeMutableRawPointer? { at(i, places.count, "access", "pointerAtIndex:"); return places[i].bare ?? (places[i].held ?? places[i].weakly).map { Unmanaged.passUnretained($0).toOpaque() } }
    open func addPointer(_ p: UnsafeMutableRawPointer?) { places.append(place(p)) }
    open func insertPointer(_ p: UnsafeMutableRawPointer?, at i: Int) { at(i, places.count + 1, "insert", "insertPointer:atIndex:"); places.insert(place(p), at: i) }
    open func replacePointer(at i: Int, withPointer p: UnsafeMutableRawPointer?) { at(i, places.count, "replace", "replacePointerAtIndex:withPointer:"); places[i] = place(p) }
    open func removePointer(at i: Int) { at(i, places.count, "remove", "removePointerAtIndex:"); places.remove(at: i) }
    open var count: Int {
        get { places.count }
        set { if newValue < places.count { places.removeLast(places.count - max(0, newValue)) } else if newValue > places.count { isHollow = true; places += Array(repeating: Place(), count: newValue - places.count) } }
    }
    /// Takes the empty places out, as an iPhone does it: if the objects of some are gone but nobody put a nothing in, it leaves all as they are.
    open func compact() { if !isHollow { return }; isHollow = false; places.removeAll { $0.bare == nil && $0.held == nil && $0.weakly == nil } }
    open var allObjects: [Any] { places.compactMap { $0.held ?? $0.weakly } }
    open func copy(with zone: NSZone? = nil) -> Any { let other = NSPointerArray(options: options); other.places = places; return other }
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? NSPointerArray, o.count == count else { return false }
        return (0..<count).allSatisfy { o.pointer(at: $0) == pointer(at: $0) }
    }
    open override var hash: Int { count }
    open override var description: String { "<NSConcretePointerArray: \(ObjectBox.at(self))>" }
}

// MARK: Notifications that wait

/// Takes notifications and posts them once its thread is done with what it does, or has nothing to do. Those that are alike become one.
open class NotificationQueue: NSObject, @unchecked Sendable {
    @_foreign("NSPostingStyle") public enum PostingStyle: UInt, Sendable { case whenIdle = 1, asap, now }
    @_foreign("NSNotificationCoalescing") public struct NotificationCoalescing: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let none: Self = [], onName = Self(rawValue: 1), onSender = Self(rawValue: 2)
    }
    private struct Waiting { let note: Notification, modes: Set<RunLoop.Mode>, idle: Bool }
    private var waiting: [Waiting] = []
    private let center: NotificationCenter
    private var observer: CFRunLoopObserver?
    private static let key = "NSNotificationQueue"
    open class var `default`: NotificationQueue {
        if let own = Thread.current.threadDictionary[key] as? NotificationQueue { return own }
        let made = NotificationQueue()
        Thread.current.threadDictionary[key] = made
        return made
    }
    public init(notificationCenter c: NotificationCenter) { center = c }
    public override convenience init() { self.init(notificationCenter: .default) }
    private func alike(_ a: Notification, _ b: Notification, _ by: NotificationCoalescing) -> Bool {
        !by.isEmpty && (!by.contains(.onName) || a.name == b.name) && (!by.contains(.onSender) || (a.object as AnyObject?) === (b.object as AnyObject?))
    }
    open func enqueue(_ n: Notification, postingStyle style: PostingStyle) { enqueue(n, postingStyle: style, coalesceMask: [.onName, .onSender], forModes: nil) }
    open func enqueue(_ n: Notification, postingStyle style: PostingStyle, coalesceMask by: NotificationCoalescing, forModes modes: [RunLoop.Mode]?) {
        let loop = RunLoop.current
        let modes = Set(modes ?? [.default])
        if style == .now {
            if !by.isEmpty { waiting.removeAll { alike($0.note, n, by) } }
            if modes.contains(loop.currentMode ?? .default) || modes.contains(.common) { center.post(n) }
            return
        }
        // The first of those that are alike is the one that stays; but one that only waited for an idle moment gives way to one that doesn't.
        if style == .asap { waiting.removeAll { $0.idle && alike($0.note, n, by) } }
        if waiting.contains(where: { alike($0.note, n, by) }) { return }
        waiting.append(Waiting(note: n, modes: modes, idle: style == .whenIdle))
        listen(loop, modes)
        loop.wake()
    }
    open func dequeueNotifications(matching n: Notification, coalesceMask by: Int) { waiting.removeAll { alike($0.note, n, NotificationCoalescing(rawValue: UInt(by))) } }
    private func listen(_ loop: RunLoop, _ modes: Set<RunLoop.Mode>) {
        let o = observer ?? CFRunLoopObserver([.beforeTimers, .beforeWaiting, .exit], true, 0) { [weak self, weak loop] _, when in
            guard let self, let loop, let mode = loop.currentMode else { return }
            self.post(mode, idle: when != .beforeTimers)
        }
        observer = o
        if !loop.observers.contains(where: { $0 === o }) { loop.observers.append(o) }
        o.modes.formUnion(modes)
    }
    private func post(_ mode: RunLoop.Mode, idle: Bool) {
        func takes(_ w: Waiting) -> Bool { (idle || !w.idle) && (w.modes.contains(mode) || w.modes.contains(.common) && (mode == .default || mode == .tracking)) }
        let now = waiting.filter { takes($0) && !$0.idle } + waiting.filter { takes($0) && $0.idle }
        if now.isEmpty { return }
        waiting.removeAll(where: takes)
        for w in now { center.post(w.note) }
    }
}

// MARK: What iCloud has

/// A file of iCloud's as a search finds it. None is ever found: nobody is signed in.
open class NSMetadataItem: NSObject, @unchecked Sendable {
    public override init() {}
    public init?(url: URL) { nil }
    open func value(forAttribute key: String) -> Any? { nil }
    open func values(forAttributes keys: [String]) -> [String: Any]? { nil }
    open var attributes: [String] { [] }
}
open class NSMetadataQueryAttributeValueTuple: NSObject, @unchecked Sendable { open var attribute: String { "" }; open var value: Any? { nil }; open var count: Int { 0 } }
open class NSMetadataQueryResultGroup: NSObject, @unchecked Sendable { open var attribute: String { "" }; open var value: Any { NSNull() }; open var subgroups: [NSMetadataQueryResultGroup]? { nil }; open var resultCount: Int { 0 }; open func result(at i: Int) -> Any { _raise(.rangeException, "-[NSMetadataQueryResultGroup resultAtIndex:]: index (\(i)) out of bounds (0)") }; open var results: [Any] { [] } }
public protocol NSMetadataQueryDelegate: NSObjectProtocol {
    func metadataQuery(_ q: NSMetadataQuery, replacementObjectForResultObject r: NSMetadataItem) -> Any
    func metadataQuery(_ q: NSMetadataQuery, replacementValueForAttribute a: String, value: Any) -> Any
}
extension NSMetadataQueryDelegate {
    public func metadataQuery(_ q: NSMetadataQuery, replacementObjectForResultObject r: NSMetadataItem) -> Any { r }
    public func metadataQuery(_ q: NSMetadataQuery, replacementValueForAttribute a: String, value: Any) -> Any { value }
}
/// A search of iCloud's files, which begins, finds nothing and goes on watching.
open class NSMetadataQuery: NSObject, @unchecked Sendable {
    open weak var delegate: (any NSMetadataQueryDelegate)?
    open var predicate: NSPredicate? { didSet { again() } }
    open var sortDescriptors: [NSSortDescriptor] = [] { didSet { again() } }
    open var valueListAttributes: [String] = []
    open var groupingAttributes: [String]?
    open var notificationBatchingInterval: TimeInterval = 1
    open var searchScopes: [Any] = [] { didSet { again() } }
    open var searchItems: [Any]?
    open var operationQueue: OperationQueue?
    public private(set) var isStarted = false, isGathering = false, isStopped = true
    private var turn = 0
    public override init() {}
    private func again() { if isStarted { stop(); _ = start() } }
    private func tell(_ n: Notification.Name) { let post = { @Sendable in NotificationCenter.default.post(name: n, object: self) }; if let operationQueue { operationQueue.addOperation(post) } else { post() } }
    @discardableResult open func start() -> Bool {
        guard !isStarted else { return false }
        (isStarted, isGathering, isStopped) = (true, true, false)
        turn += 1
        let now = turn
        RunLoop.current.perform(inModes: [.common]) { [self] in
            guard turn == now, isGathering else { return }
            tell(.NSMetadataQueryDidStartGathering)
            isGathering = false
            tell(.NSMetadataQueryDidFinishGathering)
        }
        return true
    }
    open func stop() { (isStarted, isGathering, isStopped) = (false, false, true) }
    open func disableUpdates() {}
    open func enableUpdates() {}
    open var resultCount: Int { 0 }
    open func result(at i: Int) -> Any { _raise(.rangeException, "*** -[NSMetadataQuery resultAtIndex:]: index (\(i)) out of bounds (0)") }
    open func enumerateResults(_ f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    open func enumerateResults(options: NSEnumerationOptions = [], using f: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    open var results: [Any] { [] }
    open func index(ofResult r: Any) -> Int { NSNotFound }
    open var valueLists: [String: [NSMetadataQueryAttributeValueTuple]] { [:] }
    open var groupedResults: [NSMetadataQueryResultGroup] { [] }
    open func value(ofAttribute a: String, forResultAt i: Int) -> Any? { nil }
}
extension NSNotification.Name {
    public static let NSMetadataQueryDidStartGathering = Self("NSMetadataQueryDidStartGatheringNotification"), NSMetadataQueryGatheringProgress = Self("NSMetadataQueryGatheringProgressNotification")
    public static let NSMetadataQueryDidFinishGathering = Self("NSMetadataQueryDidFinishGatheringNotification"), NSMetadataQueryDidUpdate = Self("NSMetadataQueryDidUpdateNotification")
}
public let NSMetadataQueryUbiquitousDocumentsScope = "NSMetadataQueryUbiquitousDocumentsScope", NSMetadataQueryUbiquitousDataScope = "NSMetadataQueryUbiquitousDataScope"
public let NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope = "NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope"
public let NSMetadataQueryUpdateAddedItemsKey = "kMDQueryUpdateAddedItems", NSMetadataQueryUpdateChangedItemsKey = "kMDQueryUpdateChangedItems", NSMetadataQueryUpdateRemovedItemsKey = "kMDQueryUpdateRemovedItems"
public let NSMetadataQueryResultContentRelevanceAttribute = "NSMetadataQueryResultContentRelevanceAttribute"
public let NSMetadataItemFSNameKey = "kMDItemFSName", NSMetadataItemDisplayNameKey = "kMDItemDisplayName", NSMetadataItemURLKey = "kMDItemURL", NSMetadataItemPathKey = "kMDItemPath"
public let NSMetadataItemFSSizeKey = "kMDItemFSSize", NSMetadataItemFSCreationDateKey = "kMDItemFSCreationDate", NSMetadataItemFSContentChangeDateKey = "kMDItemFSContentChangeDate"
public let NSMetadataItemContentTypeKey = "kMDItemContentType", NSMetadataItemContentTypeTreeKey = "kMDItemContentTypeTree", NSMetadataItemIsUbiquitousKey = "NSMetadataItemIsUbiquitousKey"
public let NSMetadataUbiquitousItemHasUnresolvedConflictsKey = "NSMetadataUbiquitousItemHasUnresolvedConflictsKey", NSMetadataUbiquitousItemDownloadingStatusKey = "NSMetadataUbiquitousItemDownloadingStatusKey"
public let NSMetadataUbiquitousItemDownloadingStatusNotDownloaded = "NSMetadataUbiquitousItemDownloadingStatusNotDownloaded", NSMetadataUbiquitousItemDownloadingStatusDownloaded = "NSMetadataUbiquitousItemDownloadingStatusDownloaded"
public let NSMetadataUbiquitousItemDownloadingStatusCurrent = "NSMetadataUbiquitousItemDownloadingStatusCurrent", NSMetadataUbiquitousItemIsDownloadingKey = "NSMetadataUbiquitousItemIsDownloadingKey"
public let NSMetadataUbiquitousItemIsUploadedKey = "NSMetadataUbiquitousItemIsUploadedKey", NSMetadataUbiquitousItemIsUploadingKey = "NSMetadataUbiquitousItemIsUploadingKey"
public let NSMetadataUbiquitousItemPercentDownloadedKey = "NSMetadataUbiquitousItemPercentDownloadedKey", NSMetadataUbiquitousItemPercentUploadedKey = "NSMetadataUbiquitousItemPercentUploadedKey"
public let NSMetadataUbiquitousItemDownloadingErrorKey = "NSMetadataUbiquitousItemDownloadingErrorKey", NSMetadataUbiquitousItemUploadingErrorKey = "NSMetadataUbiquitousItemUploadingErrorKey"
public let NSMetadataUbiquitousItemDownloadRequestedKey = "NSMetadataUbiquitousItemDownloadRequestedKey", NSMetadataUbiquitousItemIsExternalDocumentKey = "NSMetadataUbiquitousItemIsExternalDocumentKey"
public let NSMetadataUbiquitousItemContainerDisplayNameKey = "NSMetadataUbiquitousItemContainerDisplayNameKey", NSMetadataUbiquitousItemURLInLocalContainerKey = "NSMetadataUbiquitousItemURLInLocalContainerKey", NSMetadataUbiquitousItemIsSharedKey = "NSMetadataUbiquitousItemIsSharedKey"

/// One of the states of a file that iCloud keeps. A file that is only here has the one that it is in.
open class NSFileVersion: NSObject, @unchecked Sendable {
    @_foreign("NSFileVersionReplacingOptions") public struct ReplacingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let byMoving = Self(rawValue: 1) }
    @_foreign("NSFileVersionAddingOptions") public struct AddingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let byMoving = Self(rawValue: 1) }
    public let url: URL
    private let changed: Date?
    private init(_ u: URL, _ s: [Int]) { url = u; changed = Files.date(s, 10) }
    open class func currentVersionOfItem(at u: URL) -> NSFileVersion? { Files.stat(u.path).map { NSFileVersion(u, $0) } }
    open class func otherVersionsOfItem(at u: URL) -> [NSFileVersion]? { [] }
    open class func unresolvedConflictVersionsOfItem(at u: URL) -> [NSFileVersion]? { [] }
    open class func getNonlocalVersionsOfItem(at u: URL, completionHandler f: @escaping @Sendable ([NSFileVersion]?, (any Error)?) -> Void) { f([], nil) }
    public convenience init?(ofItemAtURL u: URL, forPersistentIdentifier id: Any) { guard id as? Data == Data(u.path.utf8), let s = Files.stat(u.path) else { return nil }; self.init(u, s) }
    open class func version(itemAt u: URL, forPersistentIdentifier id: Any) -> NSFileVersion? { (id as? Data).flatMap { $0 == Data(u.path.utf8) ? currentVersionOfItem(at: u) : nil } }
    open class func removeOtherVersionsOfItem(at u: URL) throws {}
    open var localizedName: String? { Files.shown(url.path) }
    open var localizedNameOfSavingComputer: String? { nil }
    open var originatorNameComponents: PersonNameComponents? { nil }
    open var modificationDate: Date? { changed }
    open var persistentIdentifier: any NSCoding { NSData(data: Data(url.path.utf8)) }
    open var isConflict: Bool { false }
    open var isResolved: Bool { get { true } set {} }
    open var hasLocalContents: Bool { true }
    open var hasThumbnail: Bool { false }
    open func replaceItem(at u: URL, options: ReplacingOptions = []) throws -> URL {
        if u.standardizedFileURL != url.standardizedFileURL { try Data(contentsOf: url).write(to: u); if options.contains(.byMoving) { try FileManager.default.removeItem(at: url) } }
        return u
    }
    open func remove() throws { throw CocoaError(.fileWriteUnknown) }
}

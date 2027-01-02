import Native

// What an app gives to others and takes from them: files that are shared, what is copied or dragged, what it was doing.

public final class NSFileCoordinator: NSObject {
    public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withoutChanges = Self(rawValue: 1), resolvesSymbolicLink = Self(rawValue: 2), immediatelyAvailableMetadataOnly = Self(rawValue: 4), forUploading = Self(rawValue: 8)
    }
    public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let forDeleting = Self(rawValue: 1), forMoving = Self(rawValue: 2), forMerging = Self(rawValue: 4), forReplacing = Self(rawValue: 8), contentIndependentMetadataOnly = Self(rawValue: 16)
    }
    public let filePresenter: (any NSFilePresenter)?
    public init(filePresenter: (any NSFilePresenter)? = nil) { self.filePresenter = filePresenter }
    /// Who has a file now: no other process shares an app's files here, but what it does at the same time does.
    private static var held: [(path: String, stack: Int, writes: Bool)] = []
    private static let line = _Line()
    /// One who writes is alone with the file, those who read have it together. Who has it already, goes on.
    private func hold(_ url: URL, _ writes: Bool, _ body: (URL) -> Void) {
        let path = url.standardizedFileURL.path, me = _stackSerial()
        while Self.held.contains(where: { $0.path == path && $0.stack != me && (writes || $0.writes) }) { Self.line.wait() }
        Self.held.append((path, me, writes))
        body(url)
        Self.held.remove(at: Self.held.lastIndex { $0.path == path && $0.stack == me }!)
        Self.line.callAll()
    }
    public func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor read: (URL) -> Void) { hold(url, false, read) }
    public func coordinate(writingItemAt url: URL, options: WritingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor write: (URL) -> Void) { hold(url, true, write); tells(url) { $0.presentedItemDidChange() } }
    public func coordinate(readingItemAt a: URL, options: ReadingOptions = [], writingItemAt b: URL, options o: WritingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor f: (URL, URL) -> Void) { hold(a, false) { a in hold(b, true) { f(a, $0) } }; tells(b) { $0.presentedItemDidChange() } }
    public func coordinate(writingItemAt a: URL, options: WritingOptions = [], writingItemAt b: URL, options o: WritingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor f: (URL, URL) -> Void) { hold(a, true) { a in hold(b, true) { f(a, $0) } }; for u in [a, b] { tells(u) { $0.presentedItemDidChange() } } }
    public var purposeIdentifier = UUID().uuidString
    public func cancel() {}
    public func item(at a: URL, willMoveTo b: URL) {}
    public func item(at a: URL, didMoveTo b: URL) { tells(a) { $0.presentedItemDidMove(to: b) } }

    /// Those that want to hear of what others do to a file, each on a queue of its own
    private static let known = NSLock()
    nonisolated(unsafe) private static var presenters: [any NSFilePresenter] = []
    public class func addFilePresenter(_ p: any NSFilePresenter) { known.withLock { if !presenters.contains(where: { $0 === p }) { presenters.append(p) } } }
    public class func removeFilePresenter(_ p: any NSFilePresenter) { known.withLock { presenters.removeAll { $0 === p } } }
    public class var filePresenters: [any NSFilePresenter] { known.withLock { presenters } }
    private func tells(_ url: URL, _ f: @escaping (any NSFilePresenter) -> Void) {
        let path = url.standardizedFileURL.path
        for p in Self.filePresenters where p !== filePresenter && p.presentedItemURL?.standardizedFileURL.path == path { p.presentedItemOperationQueue.addOperation { f(p) } }
    }
}

/// Who hears of what others in the app do to a file.
public protocol NSFilePresenter: NSObjectProtocol {
    var presentedItemURL: URL? { get }
    var presentedItemOperationQueue: OperationQueue { get }
    var primaryPresentedItemURL: URL? { get }
    func relinquishPresentedItem(toReader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
    func relinquishPresentedItem(toWriter: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
    func savePresentedItemChanges(completionHandler: @escaping @Sendable ((any Error)?) -> Void)
    func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable ((any Error)?) -> Void)
    func presentedItemDidMove(to: URL)
    func presentedItemDidChange()
    func presentedSubitemDidAppear(at: URL)
    func presentedSubitemDidChange(at: URL)
    func presentedSubitem(at: URL, didMoveTo: URL)
    func accommodatePresentedSubitemDeletion(at: URL, completionHandler: @escaping @Sendable ((any Error)?) -> Void)
    func presentedItemDidGain(_ version: NSFileVersion)
    func presentedItemDidLose(_ version: NSFileVersion)
    func presentedItemDidResolveConflict(_ version: NSFileVersion)
    func presentedSubitem(at: URL, didGain: NSFileVersion)
    func presentedSubitem(at: URL, didLose: NSFileVersion)
    func presentedSubitem(at: URL, didResolve: NSFileVersion)
    var observedPresentedItemUbiquityAttributes: Set<URLResourceKey> { get }
    func presentedItemDidChangeUbiquityAttributes(_ attributes: Set<URLResourceKey>)
    func accommodatePresentedItemEviction(completionHandler: @escaping @Sendable ((any Error)?) -> Void)
}
extension NSFilePresenter {
    public var primaryPresentedItemURL: URL? { nil }
    public func relinquishPresentedItem(toReader f: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { f(nil) }
    public func relinquishPresentedItem(toWriter f: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { f(nil) }
    public func savePresentedItemChanges(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    public func accommodatePresentedItemDeletion(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    public func presentedItemDidMove(to: URL) {}
    public func presentedItemDidChange() {}
    public func presentedSubitemDidAppear(at: URL) {}
    public func presentedSubitemDidChange(at: URL) {}
    public func presentedSubitem(at: URL, didMoveTo: URL) {}
    public func accommodatePresentedSubitemDeletion(at: URL, completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    // Of iCloud's, which never come here.
    public func presentedItemDidGain(_ version: NSFileVersion) {}
    public func presentedItemDidLose(_ version: NSFileVersion) {}
    public func presentedItemDidResolveConflict(_ version: NSFileVersion) {}
    public func presentedSubitem(at: URL, didGain: NSFileVersion) {}
    public func presentedSubitem(at: URL, didLose: NSFileVersion) {}
    public func presentedSubitem(at: URL, didResolve: NSFileVersion) {}
    public var observedPresentedItemUbiquityAttributes: Set<URLResourceKey> { [] }
    public func presentedItemDidChangeUbiquityAttributes(_ attributes: Set<URLResourceKey>) {}
    public func accommodatePresentedItemEviction(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
}

/// What somebody is doing in an app, for it to be taken up again. There's no other device here that could take it up.
open class NSUserActivity: NSObject, @unchecked Sendable {
    public typealias PersistentIdentifier = String
    public let activityType: String
    open var title: String?, userInfo: [AnyHashable: Any]?, webpageURL: URL?, referrerURL: URL?, targetContentIdentifier: String?, persistentIdentifier: String?
    open var requiredUserInfoKeys: Set<String>?, keywords: Set<String> = [], expirationDate: Date = .distantFuture, needsSave = false, supportsContinuationStreams = false
    open var isEligibleForHandoff = true, isEligibleForSearch = false, isEligibleForPublicIndexing = false, isEligibleForPrediction = false
    open weak var delegate: (any NSUserActivityDelegate)?
    public init(activityType: String) { self.activityType = activityType }
    /// Of the first type that the Info.plist names
    public override convenience init() {
        guard let t = (Bundle.main.object(forInfoDictionaryKey: "NSUserActivityTypes") as? [String])?.first else { preconditionFailure("*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: 'Caller did not provide an activityType, and this process does not have a NSUserActivityTypes in its Info.plist.'") }
        self.init(activityType: t)
    }
    open func addUserInfoEntries(from d: [AnyHashable: Any]) { userInfo = (userInfo ?? [:]).merging(d) { $1 } }
    open func becomeCurrent() { if needsSave { needsSave = false; delegate?.userActivityWillSave(self) } }
    open func resignCurrent() {}
    open func invalidate() { resignCurrent() }
    open func getContinuationStreams(completionHandler f: @escaping @Sendable (InputStream?, OutputStream?, (any Error)?) -> Void) { f(nil, nil, CocoaError(.userActivityConnectionUnavailable)) }
    open class func deleteSavedUserActivities(withPersistentIdentifiers i: [PersistentIdentifier], completionHandler f: @escaping () -> Void) { DispatchQueue.global().async(execute: f) }
    open class func deleteAllSavedUserActivities(completionHandler f: @escaping () -> Void) { DispatchQueue.global().async(execute: f) }
}
public protocol NSUserActivityDelegate: NSObjectProtocol {
    func userActivityWillSave(_ a: NSUserActivity)
    func userActivityWasContinued(_ a: NSUserActivity)
    func userActivity(_ a: NSUserActivity, didReceive i: InputStream, outputStream: OutputStream)
}
extension NSUserActivityDelegate { public func userActivityWillSave(_ a: NSUserActivity) {}; public func userActivityWasContinued(_ a: NSUserActivity) {}; public func userActivity(_ a: NSUserActivity, didReceive i: InputStream, outputStream: OutputStream) {} }
public let NSUserActivityTypeBrowsingWeb = "NSUserActivityTypeBrowsingWeb"

import Native

// What an app gives to others and takes from them: files that are shared, what is copied or dragged, what it was doing.

public final class NSFileCoordinator: NSObject {
    public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withoutChanges = Self(rawValue: 1), resolvesSymbolicLink = Self(rawValue: 2)
    }
    public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let forDeleting = Self(rawValue: 1), forMoving = Self(rawValue: 2), forMerging = Self(rawValue: 4), forReplacing = Self(rawValue: 8)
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
    public func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error: UnsafeMutablePointer<NSError?>?, byAccessor read: (URL) -> Void) { hold(url, false, read) }
    public func coordinate(writingItemAt url: URL, options: WritingOptions = [], error: UnsafeMutablePointer<NSError?>?, byAccessor write: (URL) -> Void) { hold(url, true, write) }
}

/// Who hears of what others do to a file: here nobody does.
public protocol NSFilePresenter: NSObjectProtocol {
    var presentedItemURL: URL? { get }
    var presentedItemOperationQueue: OperationQueue { get }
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

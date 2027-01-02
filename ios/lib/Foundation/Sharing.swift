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
    public func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor read: (URL) -> Void) { go([.init(url, options)], error) { read($0[0]) } }
    public func coordinate(writingItemAt url: URL, options: WritingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor write: (URL) -> Void) { go([.init(url, options)], error) { write($0[0]) } }
    public func coordinate(readingItemAt a: URL, options: ReadingOptions = [], writingItemAt b: URL, options o: WritingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor f: (URL, URL) -> Void) { go([.init(a, options), .init(b, o)], error) { f($0[0], $0[1]) } }
    public func coordinate(writingItemAt a: URL, options: WritingOptions = [], writingItemAt b: URL, options o: WritingOptions = [], error: AutoreleasingUnsafeMutablePointer<NSError?>?, byAccessor f: (URL, URL) -> Void) { go([.init(a, options), .init(b, o)], error) { f($0[0], $0[1]) } }
    struct Claim {
        let url: URL, reads: ReadingOptions?, writes: WritingOptions?
        init(_ u: URL, _ o: ReadingOptions) { (url, reads, writes) = (u, o, nil) }
        init(_ u: URL, _ o: WritingOptions) { (url, reads, writes) = (u, nil, o) }
    }
    /// Who presents the files lets go of them first, then they are ours, and who presents them hears what became of them.
    func go(_ claims: [Claim], _ error: AutoreleasingUnsafeMutablePointer<NSError?>?, _ body: ([URL]) -> Void) {
        let asked = Asked()
        for c in claims { ask(c, asked) }
        asked.group.wait()
        if let e = asked.wrong { error?.pointee = e as NSError; asked.all.forEach { $0() }; return }
        var urls: [URL] = [], left: [URL] = []
        func next(_ i: Int) {
            guard i < claims.count else { return body(urls) }
            let c = claims[i]
            hold(c.url, c.writes != nil) { u in
                if c.reads?.contains(.forUploading) == true, let whole = Zip.copy(u) { left.append(whole.deletingLastPathComponent()); urls.append(whole) } else { urls.append(u) }
                next(i + 1)
            }
        }
        let was = claims.map { $0.writes == nil ? nil : Files.stat($0.url.path) }, had = claims.map { Self.shown($0.url).map { ObjectIdentifier($0.0) } }
        next(0)
        for u in left { try? FileManager.default.removeItem(at: u) }
        for (i, c) in claims.enumerated() {
            guard let o = c.writes else { continue }
            let was = was[i], now = Files.stat(c.url.path)
            guard was != now else { continue }
            // Who was told that it goes, or came with it from elsewhere, hears nothing more.
            if now != nil, o.isDisjoint(with: [.forDeleting, .forReplacing]) { tells(c.url, #selector(NSFilePresenter.presentedItemDidChange), of: had[i]) { $0.presentedItemDidChange() } }
            let appeared = was == nil
            tells(c.url, appeared ? #selector(NSFilePresenter.presentedSubitemDidAppear(at:)) : #selector(NSFilePresenter.presentedSubitemDidChange(at:)), of: had[i], inside: true) { appeared ? $0.presentedSubitemDidAppear(at: c.url) : $0.presentedSubitemDidChange(at: c.url) }
        }
        asked.all.forEach { $0() }
    }
    private final class Asked: @unchecked Sendable {
        let group = DispatchGroup(), lock = NSLock()
        var wrong: (any Error)?, all: [() -> Void] = []
        func went(_ e: (any Error)?) { lock.withLock { wrong = wrong ?? e } }
    }
    /// Each on its own queue, one question after the other, and only what it answers
    private func ask(_ c: Claim, _ asked: Asked) {
        for (one, inside) in Self.shown(c.url) where !isMine(one.who) {
            let p = one.who
            var steps: [(@escaping () -> Void) -> Void] = []
            if !inside {
                func back(_ next: @escaping () -> Void) -> @Sendable ((@Sendable () -> Void)?) -> Void { { f in if let f { asked.lock.withLock { asked.all.append { p.presentedItemOperationQueue.addOperation(f) } } }; next() } }
                if c.writes == nil, Self.has(p, #selector(NSFilePresenter.relinquishPresentedItem(toReader:))) { steps.append { p.relinquishPresentedItem(toReader: back($0)) } }
                if c.writes != nil, Self.has(p, #selector(NSFilePresenter.relinquishPresentedItem(toWriter:))) { steps.append { p.relinquishPresentedItem(toWriter: back($0)) } }
                if c.reads?.contains(.withoutChanges) == false || c.writes?.contains(.forMerging) == true, Self.has(p, #selector(NSFilePresenter.savePresentedItemChanges(completionHandler:))) { steps.append { next in p.savePresentedItemChanges { asked.went($0); next() } } }
            }
            if let o = c.writes, !o.isDisjoint(with: [.forDeleting, .forReplacing]) {
                if inside { if Self.has(p, #selector(NSFilePresenter.accommodatePresentedSubitemDeletion(at:completionHandler:))) { steps.append { next in p.accommodatePresentedSubitemDeletion(at: c.url) { asked.went($0); next() } } } }
                else if Self.has(p, #selector(NSFilePresenter.accommodatePresentedItemDeletion(completionHandler:))) { steps.append { next in p.accommodatePresentedItemDeletion { asked.went($0); next() } } }
            }
            guard !steps.isEmpty else { continue }
            asked.group.enter()
            func next(_ i: Int) { if i < steps.count { steps[i]({ next(i + 1) }) } else { asked.group.leave() } }
            p.presentedItemOperationQueue.addOperation { next(0) }
        }
    }
    /// The one that we work for, or another with the same purpose
    private func isMine(_ p: any NSFilePresenter) -> Bool { p === filePresenter || Self.known.withLock { Self.purposes[ObjectIdentifier(p)] } == purposeIdentifier }
    private static func has(_ p: any NSFilePresenter, _ s: Selector) -> Bool { _answers(type(of: p as AnyObject), s.name) }

    private var purpose: String?, usual = UUID().uuidString
    /// All those that work for the same one have the same.
    public var purposeIdentifier: String {
        get {
            guard purpose == nil, let filePresenter else { return purpose ?? usual }
            let p = ObjectIdentifier(filePresenter)
            return Self.known.withLock { if Self.purposes[p] == nil { Self.purposes[p] = usual }; return Self.purposes[p]! }
        }
        set {
            if newValue.isEmpty { _raise(.invalidArgumentException, "*** -[NSFileCoordinator setPurposeIdentifier:]: A nil or zero-length purpose identifier is not allowed.") }
            if purpose != nil || filePresenter != nil { _raise(.genericException, "*** -[NSFileCoordinator setPurposeIdentifier:]: A purpose identifier can't be set more than once.") }
            purpose = newValue
        }
    }
    public func cancel() {}
    public func item(at a: URL, willMoveTo b: URL) {}
    public func item(at a: URL, didMoveTo b: URL) {
        tells(a, #selector(NSFilePresenter.presentedSubitem(at:didMoveTo:)), inside: true) { $0.presentedSubitem(at: a, didMoveTo: b) }
        tells(a, #selector(NSFilePresenter.presentedItemDidMove(to:))) { $0.presentedItemDidMove(to: b) }
        for (one, inside) in Self.shown(a) where !inside { one.path = b.standardizedFileURL.path }
    }

    /// Those that want to hear of what others do to a file, each on a queue of its own
    private static let known = NSLock()
    nonisolated(unsafe) private static var presenters: [Shown] = [], purposes: [ObjectIdentifier: String] = [:]
    /// What somebody presents: where it says, and once it was told that this moved, there.
    private final class Shown {
        let who: any NSFilePresenter
        var said: URL?, path: String?
        init(_ p: any NSFilePresenter) { who = p; look() }
        func look() { let u = who.presentedItemURL; if u != said { (said, path) = (u, u?.standardizedFileURL.path) } }
    }
    public class func addFilePresenter(_ p: any NSFilePresenter) { let one = Shown(p); known.withLock { if !presenters.contains(where: { $0.who === p }) { presenters.append(one) } } }
    public class func removeFilePresenter(_ p: any NSFilePresenter) { known.withLock { presenters.removeAll { $0.who === p }; purposes[ObjectIdentifier(p)] = nil } }
    public class var filePresenters: [any NSFilePresenter] { known.withLock { presenters.map(\.who) } }
    /// Those that present that file, and those that present a folder around it
    private static func shown(_ url: URL) -> [(Shown, inside: Bool)] {
        let path = url.standardizedFileURL.path, all = known.withLock { presenters }
        for one in all { one.look() }
        return all.compactMap { one in one.path == path ? (one, false) : one.path.map { path.hasPrefix($0.hasSuffix("/") ? $0 : $0 + "/") } == true ? (one, true) : nil }
    }
    /// A folder's that doesn't ask what became of a part of it hears that it changed.
    private func tells(_ url: URL, _ what: Selector, of: [ObjectIdentifier]? = nil, inside: Bool = false, _ f: @escaping (any NSFilePresenter) -> Void) {
        for (one, within) in Self.shown(url) where !isMine(one.who) && within == inside && of?.contains(ObjectIdentifier(one)) != false {
            let p = one.who
            if Self.has(p, what) { p.presentedItemOperationQueue.addOperation { f(p) } } else if inside, Self.has(p, #selector(NSFilePresenter.presentedItemDidChange)) { p.presentedItemOperationQueue.addOperation { p.presentedItemDidChange() } }
        }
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
    open var userInfo: [AnyHashable: Any]? { didSet { for (_, v) in userInfo ?? [:] { Self.check(v) } } }
    private static func check(_ v: Any) {
        switch v {
        case let all as [Any]: all.forEach(check)
        case let all as [AnyHashable: Any]: all.forEach { check($0.key.base); check($0.value) }
        case let all as NSSet: all.allObjects.forEach(check)
        case is NSString, is NSNumber, is NSDate, is NSURL, is NSData, is NSNull, is String, is Date, is URL, is Data, is Bool, is any BinaryInteger, is any BinaryFloatingPoint, is NSCoding: if v is NSError { fallthrough }
        default: _raise(.invalidArgumentException, "userInfo contained an invalid object type")
        }
    }
    open var webpageURL: URL? {
        willSet { if let u = newValue, !["http", "https"].contains(u.scheme?.lowercased()) { _raise(.invalidArgumentException, "NSUserActivity.webpageURL scheme \"\(u.scheme ?? "(null)")\" is not allowed.") } }
    }
    open var title: String?, referrerURL: URL?, targetContentIdentifier: String?, persistentIdentifier: String?
    open var requiredUserInfoKeys: Set<String>?, keywords: Set<String> = [], expirationDate: Date?, needsSave = true, supportsContinuationStreams = false
    open var isEligibleForHandoff = true, isEligibleForSearch = false, isEligibleForPublicIndexing = false, isEligibleForPrediction = false
    open weak var delegate: (any NSUserActivityDelegate)?
    public init(activityType: String) { if activityType.isEmpty { Self.noType() }; self.activityType = activityType }
    private static func noType() -> Never { _raise(.invalidArgumentException, "Caller did not provide an activityType, and this process does not have a NSUserActivityTypes in its Info.plist.") }
    /// Of the first type that the Info.plist names
    public override convenience init() {
        guard let t = (Bundle.main.object(forInfoDictionaryKey: "NSUserActivityTypes") as? [String])?.first else { Self.noType() }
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
/// As what one window gives another that is dragged out of it
extension NSUserActivity: NSItemProviderReading, NSItemProviderWriting {
    public static var readableTypeIdentifiersForItemProvider: [String] { [kind] }
    public static var writableTypeIdentifiersForItemProvider: [String] { [kind] }
    private static let kind = "com.apple.uikit.useractivity"
    public func loadData(withTypeIdentifier t: String, forItemProviderCompletionHandler f: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress? { unready("an NSUserActivity as what is dragged or copied") }
    public static func object(withItemProviderData d: Data, typeIdentifier t: String) throws -> Self { unready("an NSUserActivity from what was dragged or copied") }
}
public protocol NSUserActivityDelegate: NSObjectProtocol {
    func userActivityWillSave(_ a: NSUserActivity)
    func userActivityWasContinued(_ a: NSUserActivity)
    func userActivity(_ a: NSUserActivity, didReceive i: InputStream, outputStream: OutputStream)
}
extension NSUserActivityDelegate { public func userActivityWillSave(_ a: NSUserActivity) {}; public func userActivityWasContinued(_ a: NSUserActivity) {}; public func userActivity(_ a: NSUserActivity, didReceive i: InputStream, outputStream: OutputStream) {} }
public let NSUserActivityTypeBrowsingWeb = "NSUserActivityTypeBrowsingWeb"

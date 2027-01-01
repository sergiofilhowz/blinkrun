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

/// What an app offers and takes when it copies, drags or opens.
public class NSItemProvider: NSObject, @unchecked Sendable {
    public var suggestedName: String?
    private var types: [(id: String, load: (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?)] = []
    private var file: URL?
    /// Its type is asked for when somebody wants it: who knows the types may come after the file.
    private func file(as id: String) -> URL? { file.flatMap { Self.conforms(Self.typeOfFile($0), id) ? $0 : nil } }
    private var objects: [Any] = []

    public override init() {}
    public convenience init(object: Any) {
        self.init()
        objects = [object]
        switch object {
        case let text as NSString: registerDataRepresentation(forTypeIdentifier: "public.utf8-plain-text") { $0(Data((text as String).utf8), nil); return nil }
        case let url as NSURL: registerDataRepresentation(forTypeIdentifier: url.isFileURL ? "public.file-url" : "public.url") { $0(Data((url as URL).absoluteString.utf8), nil); return nil }
        default: break
        }
    }
    public func registerObject(_ o: Any, visibility: NSItemProviderRepresentationVisibility = .all) { let more = NSItemProvider(object: o); objects += more.objects; types += more.types }
    public convenience init(item: Any?, typeIdentifier: String?) {
        self.init()
        let bytes = item as? Data ?? (item as? String).map { Data($0.utf8) } ?? (item as? URL).map { Data($0.absoluteString.utf8) }
        registerDataRepresentation(forTypeIdentifier: typeIdentifier ?? "public.data") { $0(bytes, nil); return nil }
    }
    public convenience init?(contentsOf url: URL!) {
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nil }
        self.init()
        suggestedName = url.lastPathComponent
        file = url
    }
    /// Set by UniformTypeIdentifiers: which type a file's name says, and which types another one is.
    nonisolated(unsafe) public static var typeOfFile: (URL) -> String = { _ in "public.data" }
    nonisolated(unsafe) public static var conforms: (String, String) -> Bool = { $0 == $1 }

    public func registerDataRepresentation(forTypeIdentifier id: String, visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?) { types.append((id, loadHandler)) }
    public func registerFileRepresentation(forTypeIdentifier id: String, visibility: NSItemProviderRepresentationVisibility = .all, loadHandler: @escaping (@escaping (URL?, Bool, (any Error)?) -> Void) -> Progress?) {
        types.append((id, { done in loadHandler { url, _, error in done(url.flatMap { try? Data(contentsOf: $0) }, error) } }))
    }
    public var registeredTypeIdentifiers: [String] { (file.map { [Self.typeOfFile($0)] } ?? []) + types.map(\.id) }
    public func hasItemConformingToTypeIdentifier(_ id: String) -> Bool { registeredTypeIdentifiers.contains { Self.conforms($0, id) } }
    public func hasRepresentationConforming(toTypeIdentifier id: String, fileOptions: Int = 0) -> Bool { hasItemConformingToTypeIdentifier(id) }

    @discardableResult public func loadDataRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress {
        let progress = Progress(totalUnitCount: 1)
        if let file = file(as: id) { done(try? Data(contentsOf: file), nil) }
        else if let one = types.first(where: { Self.conforms($0.id, id) }) { return one.load(done) ?? progress }
        else { done(nil, CocoaError(.fileNoSuchFile)) }
        return progress
    }
    @discardableResult public func loadFileRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (URL?, (any Error)?) -> Void) -> Progress {
        let name = suggestedName ?? "file"
        return loadDataRepresentation(forTypeIdentifier: id) { data, error in
            guard let data else { return done(nil, error) }
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true), to = folder.appendingPathComponent(name)
            defer { try? FileManager.default.removeItem(at: folder) }
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try data.write(to: to)
                done(to, nil)
            } catch { done(nil, error) }
        }
    }
    @discardableResult public func loadInPlaceFileRepresentation(forTypeIdentifier id: String, completionHandler done: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress {
        if let file = file(as: id) { done(file, true, nil); return Progress(totalUnitCount: 1) }
        return loadFileRepresentation(forTypeIdentifier: id) { done($0, false, $1) }
    }
    public func canLoadObject<T>(ofClass: T.Type) -> Bool {
        objects.contains { $0 is T } || (T.self == String.self || T.self == NSString.self) && (hasItemConformingToTypeIdentifier("public.text") || hasItemConformingToTypeIdentifier("public.url")) || (T.self == URL.self || T.self == NSURL.self) && hasItemConformingToTypeIdentifier("public.url")
    }
    @discardableResult public func loadObject<T>(ofClass: T.Type, completionHandler done: @escaping @Sendable (T?, (any Error)?) -> Void) -> Progress {
        if let own = objects.first(where: { $0 is T }) { done((own as! T), nil); return Progress(totalUnitCount: 1) }
        let text = T.self == String.self || T.self == NSString.self
        guard text || T.self == URL.self || T.self == NSURL.self else { unready("NSItemProvider.loadObject(ofClass: \(T.self))") }
        return loadDataRepresentation(forTypeIdentifier: text && hasItemConformingToTypeIdentifier("public.text") ? "public.text" : "public.url") { data, error in
            let said = data.map { String(decoding: $0, as: UTF8.self) }
            done(text ? said as Any as? T : said.flatMap(URL.init(string:)) as Any as? T, error)
        }
    }
}
@_foreign public enum NSItemProviderRepresentationVisibility: Int, Sendable { case all, team = 1, group, ownProcess }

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

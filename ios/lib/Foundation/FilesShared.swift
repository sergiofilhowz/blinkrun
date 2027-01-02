// What a file that others may have too is asked and told: intentions to read and write, and what iCloud does with one.

/// That a file will be read or written, with others at once
open class NSFileAccessIntent: NSObject, @unchecked Sendable {
    public private(set) var url: URL
    let writes: Bool, reading: NSFileCoordinator.ReadingOptions, writing: NSFileCoordinator.WritingOptions
    public required init(_own u: URL, _ w: Bool, _ r: NSFileCoordinator.ReadingOptions, _ o: NSFileCoordinator.WritingOptions) { (url, writes, reading, writing) = (u, w, r, o) }
    open class func readingIntent(with u: URL, options: NSFileCoordinator.ReadingOptions = []) -> Self { Self(_own: u, false, options, []) }
    open class func writingIntent(with u: URL, options: NSFileCoordinator.WritingOptions = []) -> Self { Self(_own: u, true, [], options) }
    func found(_ u: URL) { url = u }
}
extension NSFileCoordinator {
    /// All of them together, one in the other, and then what is to be done with them, on that queue
    public func coordinate(with all: [NSFileAccessIntent], queue: OperationQueue, byAccessor f: @escaping @Sendable ((any Error)?) -> Void) {
        queue.addOperation { [self] in
            func next(_ i: Int) {
                guard i < all.count else { f(nil); return }
                let one = all[i]
                var error: NSError?
                let go = { (u: URL) in one.found(u); next(i + 1) }
                if one.writes { coordinate(writingItemAt: one.url, options: one.writing, error: &error, byAccessor: go) } else { coordinate(readingItemAt: one.url, options: one.reading, error: &error, byAccessor: go) }
                if let error { f(error) }
            }
            next(0)
        }
    }
    /// It only saves those that have the files from being asked one by one: nobody is asked twice here.
    public func prepare(forReadingItemsAt: [URL], options: ReadingOptions = [], writingItemsAt: [URL], options o: WritingOptions = [], error: NSErrorPointer, byAccessor f: (@escaping @Sendable () -> Void) -> Void) { f {} }
}

@_foreign public enum NSFileManagerResumeSyncBehavior: Int, Sendable { case preserveLocalChanges, afterUploadWithFailOnConflict, dropLocalChanges }
@_foreign public enum NSFileManagerUploadLocalVersionConflictPolicy: Int, Sendable { case conflictPolicyDefault, conflictPolicyFailOnConflict }
@_foreign public struct NSFileManagerSupportedSyncControls: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let pauseSync = Self(rawValue: 1), failUploadOnConflict = Self(rawValue: 2)
}
@_foreign("NSFileProviderServiceName") public struct NSFileProviderServiceName: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}
/// What the app that a file comes from does for others. No file here comes from another app.
open class NSFileProviderService: NSObject, @unchecked Sendable {
    public let name: NSFileProviderServiceName
    init(_ n: NSFileProviderServiceName) { name = n }
    open func getFileProviderConnection(completionHandler f: @escaping @Sendable (NSXPCConnection?, (any Error)?) -> Void) { unready("NSFileProviderService.getFileProviderConnection") as Void }
}
extension FileManager {
    public struct VolumeEnumerationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let skipHiddenVolumes = Self(rawValue: 2), produceFileReferenceURLs = Self(rawValue: 4)
    }
    open func getFileProviderServicesForItem(at u: URL, completionHandler f: @escaping @Sendable ([NSFileProviderServiceName: NSFileProviderService]?, (any Error)?) -> Void) { f([:], nil) }
    /// None of iCloud's is here: nobody is signed in.
    private func noCloud(_ u: URL) -> any Error { CocoaError(Files.there(u.path) ? .featureUnsupported : .fileNoSuchFile, userInfo: [NSURLErrorKey: u]) }
    open func pauseSyncForUbiquitousItem(at u: URL, completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(noCloud(u)) }
    open func resumeSyncForUbiquitousItem(at u: URL, with: NSFileManagerResumeSyncBehavior, completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(noCloud(u)) }
    open func fetchLatestRemoteVersionOfItem(at u: URL, completionHandler f: @escaping @Sendable (NSFileVersion?, (any Error)?) -> Void) { f(nil, noCloud(u)) }
    open func uploadLocalVersionOfUbiquitousItem(at u: URL, withConflictResolutionPolicy: NSFileManagerUploadLocalVersionConflictPolicy, completionHandler f: @escaping @Sendable (NSFileVersion?, (any Error)?) -> Void) { f(nil, noCloud(u)) }
}
extension FileWrapper {
    public func keyForChildFileWrapper(_ w: FileWrapper) -> String? { fileWrappers?.first { $0.value === w }?.key }
}

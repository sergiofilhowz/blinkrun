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
            var error: NSError?
            go(all.map { $0.writes ? .init($0.url, $0.writing) : .init($0.url, $0.reading) }, &error) { for (one, u) in zip(all, $0) { one.found(u) }; f(nil) }
            if let error { f(error) }
        }
    }
    /// It only saves those that have the files from being asked one by one: nobody is asked twice here.
    public func prepare(forReadingItemsAt: [URL], options: ReadingOptions = [], writingItemsAt: [URL], options o: WritingOptions = [], error: NSErrorPointer, byAccessor f: (@escaping @Sendable () -> Void) -> Void) { f {} }
}

/// What is made of a file that will be sent somewhere, in a folder of its own: a copy of it as it is now, and of a folder one file with all of it.
enum Zip {
    static func copy(_ u: URL) -> URL? {
        let place = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), name = u.lastPathComponent
        guard Files.there(u.path), (try? FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)) != nil else { return nil }
        var isFolder: ObjCBool = false
        _ = FileManager.default.fileExists(atPath: u.path, isDirectory: &isFolder)
        let to = place.appendingPathComponent(isFolder.boolValue ? name + ".zip" : name)
        if isFolder.boolValue { return FileManager.default.createFile(atPath: to.path, contents: packed(u, name)) ? to : nil }
        return (try? FileManager.default.copyItem(at: u, to: to)) == nil ? nil : to
    }
    private static let sums: [UInt32] = (0..<256).map { n in (0..<8).reduce(UInt32(n)) { c, _ in c & 1 == 1 ? 0xEDB88320 ^ c >> 1 : c >> 1 } }
    private static func packed(_ folder: URL, _ name: String) -> Data {
        var out = Data(), list = Data(), count = 0
        func put(_ path: String, _ at: URL) {
            guard let about = try? FileManager.default.attributesOfItem(atPath: at.path) else { return }
            let type = about[.type] as? FileAttributeType, isFolder = type == .typeDirectory
            let whole = isFolder ? Data() : type == .typeSymbolicLink ? Data(((try? FileManager.default.destinationOfSymbolicLink(atPath: at.path)) ?? "").utf8) : (try? Data(contentsOf: at)) ?? Data()
            let small = whole.isEmpty ? whole : (try? (whole as NSData).compressed(using: .zlib) as Data) ?? whole, isSmall = small.count < whole.count, held = isSmall ? small : whole
            let t = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: about[.modificationDate] as? Date ?? Date())
            let said = Array((isFolder ? path + "/" : path).utf8), from = out.count
            var sum = ~UInt32(0)
            for b in whole { sum = sums[Int(UInt8(truncatingIfNeeded: sum) ^ b)] ^ sum >> 8 }
            func two(_ n: Int) -> [UInt8] { [UInt8(n & 255), UInt8(n >> 8 & 255)] }
            func four(_ n: Int) -> [UInt8] { two(n) + two(n >> 16) }
            let day = max(t.year! - 1980, 0) << 9 | t.month! << 5 | t.day!, hour = t.hour! << 11 | t.minute! << 5 | t.second! / 2
            // (Names are in UTF-8.)
            let head = two(20) + two(0x800) + two(isSmall ? 8 : 0) + two(hour) + two(day) + four(Int(~sum)) + four(held.count) + four(whole.count) + two(said.count) + two(0)
            out += four(0x04034B50) + head + said + held
            let mode = ((about[.posixPermissions] as? Int ?? 0o644) | (isFolder ? 0o40000 : type == .typeSymbolicLink ? 0o120000 : 0o100000)) << 16
            list += four(0x02014B50) + two(0x314) + head + two(0) + two(0) + two(0) + four(mode) + four(from) + said
            count += 1
            guard isFolder else { return }
            for one in ((try? FileManager.default.contentsOfDirectory(atPath: at.path)) ?? []).sorted() { put(path + "/" + one, at.appendingPathComponent(one)) }
        }
        put(name, folder)
        let from = out.count, n = [UInt8(count & 255), UInt8(count >> 8 & 255)]
        func four(_ n: Int) -> [UInt8] { (0..<4).map { UInt8(n >> ($0 * 8) & 255) } }
        return out + list + four(0x06054B50) + [0, 0, 0, 0] + n + n + four(list.count) + four(from) + [0, 0]
    }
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

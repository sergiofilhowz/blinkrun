@_foreign("NSFileAttributeKey") public struct FileAttributeKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let appendOnly = Self(rawValue: "NSFileAppendOnly")
    public static let busy = Self(rawValue: "NSFileBusy")
    public static let creationDate = Self(rawValue: "NSFileCreationDate")
    public static let deviceIdentifier = Self(rawValue: "NSFileDeviceIdentifier")
    public static let extensionHidden = Self(rawValue: "NSFileExtensionHidden")
    public static let groupOwnerAccountID = Self(rawValue: "NSFileGroupOwnerAccountID")
    public static let groupOwnerAccountName = Self(rawValue: "NSFileGroupOwnerAccountName")
    public static let hfsCreatorCode = Self(rawValue: "NSFileHFSCreatorCode")
    public static let hfsTypeCode = Self(rawValue: "NSFileHFSTypeCode")
    public static let immutable = Self(rawValue: "NSFileImmutable")
    public static let modificationDate = Self(rawValue: "NSFileModificationDate")
    public static let ownerAccountID = Self(rawValue: "NSFileOwnerAccountID")
    public static let ownerAccountName = Self(rawValue: "NSFileOwnerAccountName")
    public static let posixPermissions = Self(rawValue: "NSFilePosixPermissions")
    public static let protectionKey = Self(rawValue: "NSFileProtectionKey")
    public static let referenceCount = Self(rawValue: "NSFileReferenceCount")
    public static let size = Self(rawValue: "NSFileSize")
    public static let systemFileNumber = Self(rawValue: "NSFileSystemFileNumber")
    public static let systemFreeNodes = Self(rawValue: "NSFileSystemFreeNodes")
    public static let systemFreeSize = Self(rawValue: "NSFileSystemFreeSize")
    public static let systemNodes = Self(rawValue: "NSFileSystemNodes")
    public static let systemNumber = Self(rawValue: "NSFileSystemNumber")
    public static let systemSize = Self(rawValue: "NSFileSystemSize")
    public static let type = Self(rawValue: "NSFileType")
}
@_foreign("NSFileAttributeType") public struct FileAttributeType: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let typeBlockSpecial = Self(rawValue: "NSFileTypeBlockSpecial")
    public static let typeCharacterSpecial = Self(rawValue: "NSFileTypeCharacterSpecial")
    public static let typeDirectory = Self(rawValue: "NSFileTypeDirectory")
    public static let typeRegular = Self(rawValue: "NSFileTypeRegular")
    public static let typeSocket = Self(rawValue: "NSFileTypeSocket")
    public static let typeSymbolicLink = Self(rawValue: "NSFileTypeSymbolicLink")
    public static let typeUnknown = Self(rawValue: "NSFileTypeUnknown")
}
@_foreign("NSFileProtectionType") public struct FileProtectionType: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let complete = Self(rawValue: "NSFileProtectionComplete")
    public static let completeUnlessOpen = Self(rawValue: "NSFileProtectionCompleteUnlessOpen")
    public static let completeUntilFirstUserAuthentication = Self(rawValue: "NSFileProtectionCompleteUntilFirstUserAuthentication")
    public static let inactive = Self(rawValue: "NSFileProtectionCompleteWhenUserInactive")
    public static let none = Self(rawValue: "NSFileProtectionNone")
}
extension NSDictionary {
    open func fileSize() -> UInt64 { (object(forKey: FileAttributeKey.size.rawValue) as? NSNumber)?.uint64Value ?? 0 }
    open func fileModificationDate() -> Date? { object(forKey: FileAttributeKey.modificationDate.rawValue) as? Date }
    open func fileCreationDate() -> Date? { object(forKey: FileAttributeKey.creationDate.rawValue) as? Date }
    open func fileType() -> String? { object(forKey: FileAttributeKey.type.rawValue) as? String }
    open func filePosixPermissions() -> Int { (object(forKey: FileAttributeKey.posixPermissions.rawValue) as? NSNumber)?.intValue ?? 0 }
}

public protocol FileManagerDelegate: AnyObject, Sendable {
    func fileManager(_ m: FileManager, shouldCopyItemAtPath from: String, toPath to: String) -> Bool
    func fileManager(_ m: FileManager, shouldMoveItemAtPath from: String, toPath to: String) -> Bool
    func fileManager(_ m: FileManager, shouldRemoveItemAtPath path: String) -> Bool
    func fileManager(_ m: FileManager, shouldRemoveItemAt url: URL) -> Bool
    func fileManager(_ m: FileManager, shouldCopyItemAt from: URL, to: URL) -> Bool
    func fileManager(_ m: FileManager, shouldMoveItemAt from: URL, to: URL) -> Bool
}
extension FileManagerDelegate {
    public func fileManager(_ m: FileManager, shouldCopyItemAtPath from: String, toPath to: String) -> Bool { fileManager(m, shouldCopyItemAt: URL(fileURLWithPath: from), to: URL(fileURLWithPath: to)) }
    public func fileManager(_ m: FileManager, shouldMoveItemAtPath from: String, toPath to: String) -> Bool { fileManager(m, shouldMoveItemAt: URL(fileURLWithPath: from), to: URL(fileURLWithPath: to)) }
    public func fileManager(_ m: FileManager, shouldRemoveItemAtPath path: String) -> Bool { fileManager(m, shouldRemoveItemAt: URL(fileURLWithPath: path)) }
    public func fileManager(_ m: FileManager, shouldRemoveItemAt url: URL) -> Bool { true }
    public func fileManager(_ m: FileManager, shouldCopyItemAt from: URL, to: URL) -> Bool { true }
    public func fileManager(_ m: FileManager, shouldMoveItemAt from: URL, to: URL) -> Bool { true }
}

open class FileManager: NSObject, @unchecked Sendable {
    @_foreign("NSSearchPathDirectory") public enum SearchPathDirectory: UInt, Sendable {
        case applicationDirectory = 1, demoApplicationDirectory, developerApplicationDirectory, adminApplicationDirectory, libraryDirectory, developerDirectory, userDirectory, documentationDirectory, documentDirectory, coreServiceDirectory, autosavedInformationDirectory
        case desktopDirectory, cachesDirectory, applicationSupportDirectory, downloadsDirectory, inputMethodsDirectory, moviesDirectory, musicDirectory, picturesDirectory, printerDescriptionDirectory, sharedPublicDirectory, preferencePanesDirectory, applicationScriptsDirectory
        case itemReplacementDirectory = 99, allApplicationsDirectory, allLibrariesDirectory, trashDirectory
    }
    @_foreign("NSSearchPathDomainMask") public struct SearchPathDomainMask: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let userDomainMask = Self(rawValue: 1), localDomainMask = Self(rawValue: 2), networkDomainMask = Self(rawValue: 4), systemDomainMask = Self(rawValue: 8), allDomainsMask = Self(rawValue: 65535)
    }
    @_foreign("NSDirectoryEnumerationOptions") public struct DirectoryEnumerationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let skipsSubdirectoryDescendants = Self(rawValue: 1), skipsPackageDescendants = Self(rawValue: 2), skipsHiddenFiles = Self(rawValue: 4), includesDirectoriesPostOrder = Self(rawValue: 8), producesRelativePathURLs = Self(rawValue: 16)
    }
    public struct ItemReplacementOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let usingNewMetadataOnly = Self(rawValue: 1), withoutDeletingBackupItem = Self(rawValue: 2)
    }
    @_foreign("NSURLRelationship") public enum URLRelationship: Int, Sendable { case contains, same, other }

    private static let one = FileManager()
    open class var `default`: FileManager { one }
    open weak var delegate: (any FileManagerDelegate)?
    public override init() {}

    // MARK: Places

    open var temporaryDirectory: URL { URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true) }
    open var homeDirectoryForCurrentUser: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true) }
    open func homeDirectory(forUser name: String) -> URL? { NSHomeDirectoryForUser(name).map { URL(fileURLWithPath: $0, isDirectory: true) } }
    open var currentDirectoryPath: String { _native_cwd() }
    @discardableResult open func changeCurrentDirectoryPath(_ path: String) -> Bool { _native_chdir(path) >= 0 }

    static func places(_ d: SearchPathDirectory, _ mask: SearchPathDomainMask) -> [String] {
        let inHome: String?
        switch d {
        case .applicationDirectory: inHome = "Applications"
        case .libraryDirectory, .allLibrariesDirectory: inHome = "Library"
        case .documentDirectory: inHome = "Documents"
        case .desktopDirectory: inHome = "Desktop"
        case .cachesDirectory: inHome = "Library/Caches"
        case .applicationSupportDirectory: inHome = "Library/Application Support"
        case .downloadsDirectory: inHome = "Downloads"
        case .moviesDirectory: inHome = "Movies"
        case .musicDirectory: inHome = "Music"
        case .picturesDirectory: inHome = "Pictures"
        case .sharedPublicDirectory: inHome = "Public"
        case .autosavedInformationDirectory: inHome = "Library/Autosave Information"
        case .inputMethodsDirectory: inHome = "Library/Input Methods"
        case .preferencePanesDirectory: inHome = "Library/PreferencePanes"
        case .documentationDirectory: inHome = "Library/Documentation"
        case .trashDirectory: inHome = ".Trash"
        default: inHome = nil
        }
        // An app of a phone sees only its own place.
        return mask.contains(.userDomainMask) ? inHome.map { [Paths.join(NSHomeDirectory(), $0)] } ?? [] : []
    }
    open func urls(for d: SearchPathDirectory, in mask: SearchPathDomainMask) -> [URL] { FileManager.places(d, mask).map { URL(fileURLWithPath: $0, isDirectory: true) } }
    open func url(for d: SearchPathDirectory, in mask: SearchPathDomainMask, appropriateFor near: URL?, create: Bool) throws -> URL {
        if d == .itemReplacementDirectory {
            let u = temporaryDirectory.appendingPathComponent("(A Document Being Saved By \(ProcessInfo.processInfo.processName)) \(UUID().uuidString.prefix(8))", isDirectory: true)
            try createDirectory(at: u, withIntermediateDirectories: true)
            return u
        }
        guard let u = urls(for: d, in: mask).first else { throw CocoaError(.fileReadUnknown) }
        if create { try createDirectory(at: u, withIntermediateDirectories: true) }
        return u
    }
    open func containerURL(forSecurityApplicationGroupIdentifier id: String) -> URL? {
        let u = URL(fileURLWithPath: Paths.join(ProcessInfo.processInfo.value("BLINKRUN_GROUPS") ?? Paths.join(NSHomeDirectory(), "Groups"), id), isDirectory: true)
        try? createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    open func url(forUbiquityContainerIdentifier id: String?) -> URL? { nil }
    // Nobody is signed in to a cloud: nothing is there.
    open func isUbiquitousItem(at url: URL) -> Bool { false }
    open func startDownloadingUbiquitousItem(at url: URL) throws { throw CocoaError(.fileWriteUnknown, userInfo: [NSURLErrorKey: url]) }
    open func evictUbiquitousItem(at url: URL) throws { throw CocoaError(.featureUnsupported, userInfo: [NSURLErrorKey: url]) }
    open func setUbiquitous(_ flag: Bool, itemAt url: URL, destinationURL to: URL) throws { throw CocoaError(fileExists(atPath: to.path) ? .fileWriteFileExists : .ubiquitousFileUnavailable, userInfo: [NSURLErrorKey: url]) }
    open func url(forPublishingUbiquitousItemAt url: URL, expiration e: AutoreleasingUnsafeMutablePointer<NSDate?>?) throws -> URL { throw CocoaError(.fileReadUnknown, userInfo: [NSURLErrorKey: url]) }
    open var ubiquityIdentityToken: (any NSCoding & NSCopying & NSObjectProtocol)? { nil }

    // MARK: What is there

    open func fileExists(atPath p: String) -> Bool { !p.isEmpty && Files.there(p) }
    open func fileExists(atPath p: String, isDirectory: UnsafeMutablePointer<ObjCBool>?) -> Bool {
        guard !p.isEmpty, let s = Files.stat(p) else { return false }
        isDirectory?.pointee = ObjCBool(Files.type(s) == Files.folderBit)
        return true
    }
    open func fileExists(atPath p: String, isDirectory: inout Bool) -> Bool { guard !p.isEmpty, let s = Files.stat(p) else { return false }; isDirectory = Files.type(s) == Files.folderBit; return true }
    open func isReadableFile(atPath p: String) -> Bool { _native_access(p, 4) == 0 }
    open func isWritableFile(atPath p: String) -> Bool { _native_access(p, 2) == 0 && (Files.stat(p)?[16] ?? 0) & Files.locked == 0 }
    open func isExecutableFile(atPath p: String) -> Bool { _native_access(p, 1) == 0 }
    open func isDeletableFile(atPath p: String) -> Bool { _native_access(Paths.parent(p).isEmpty ? "." : Paths.parent(p), 2) == 0 }
    open func contents(atPath p: String) -> Data? { Files.read(p).map { Data($0) } }
    @discardableResult open func createFile(atPath p: String, contents: Data?, attributes: [FileAttributeKey: Any]? = nil) -> Bool {
        do {
            try (contents ?? Data()).withUnsafeBytes { try Files.save($0, p, atomic: false, mode: (attributes?[.posixPermissions] as? NSNumber)?.int32Value) }
            if let attributes { try? setAttributes(attributes, ofItemAtPath: p) }
            return true
        } catch { return false }
    }
    open func contentsEqual(atPath a: String, andPath b: String) -> Bool {
        guard let x = Files.stat(a, follow: false), let y = Files.stat(b, follow: false), Files.type(x) == Files.type(y) else { return false }
        if x[2] == y[2], x[3] == y[3] { return true }
        switch Files.type(x) {
        case Files.linkBit: return _native_readlink(a) == _native_readlink(b)
        case Files.folderBit:
            let names = _native_list(a).sorted()
            return names == _native_list(b).sorted() && names.allSatisfy { contentsEqual(atPath: "\(a)/\($0)", andPath: "\(b)/\($0)") }
        default: return x[1] == y[1] && Files.read(a) == Files.read(b)
        }
    }
    open func displayName(atPath p: String) -> String { Files.shown(p) }
    /// It is the pool's: good for as long as what runs now does.
    open func fileSystemRepresentation(withPath p: String) -> UnsafePointer<CChar> { NSString(string: p).fileSystemRepresentation }
    open func componentsToDisplay(forPath p: String) -> [String]? { fileExists(atPath: p) ? Paths.parts(p).map { $0 == "/" ? "/" : $0 } : nil }

    // MARK: Folders

    open func contentsOfDirectory(atPath p: String) throws -> [String] {
        guard let s = Files.stat(p) else {
            let e = _native_error()
            var info = CocoaError.file(e, p, reading: true, how: "Folder").userInfo
            guard e == 2 else { throw CocoaError.file(e, p, reading: true, how: "Folder") }
            info[NSUnderlyingErrorKey] = NSError(domain: NSOSStatusErrorDomain, code: -43)
            throw CocoaError(.fileReadNoSuchFile, userInfo: info)
        }
        guard Files.type(s) == Files.folderBit else { throw CocoaError.file(20, p, reading: true, how: "Folder") }
        guard _native_access(p, 4) == 0 else { throw CocoaError.file(13, p, reading: true, how: "Folder") }
        return _native_list(p)
    }
    open func contentsOfDirectory(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?, options: DirectoryEnumerationOptions = []) throws -> [URL] {
        let p = url.path
        guard let s = Files.stat(p) else { throw CocoaError.file(_native_error(), p, reading: true) }
        guard Files.type(s) == Files.folderBit else { throw CocoaError.file(20, p, reading: true) }
        let base = URL(fileURLWithPath: p, isDirectory: true)
        return try contentsOfDirectory(atPath: p).filter { !(options.contains(.skipsHiddenFiles) && Files.isHidden(p + "/" + $0)) }.map { name in
            let folder = Files.stat(p + "/" + name, follow: false).map { Files.type($0) == Files.folderBit } ?? false
            return options.contains(.producesRelativePathURLs) ? URL(fileURLWithPath: name, isDirectory: folder, relativeTo: base) : base.appendingPathComponent(name, isDirectory: folder)
        }
    }
    open func subpathsOfDirectory(atPath p: String) throws -> [String] {
        var out: [String] = []
        guard Files.stat(p) != nil else { throw CocoaError.file(_native_error(), p, reading: true) }
        func go(_ inside: String) throws {
            for name in try contentsOfDirectory(atPath: inside.isEmpty ? p : "\(p)/\(inside)") {
                let sub = inside.isEmpty ? name : "\(inside)/\(name)"
                out.append(sub)
                if let s = Files.stat("\(p)/\(sub)", follow: false), Files.type(s) == Files.folderBit { try go(sub) }
            }
        }
        try go("")
        return out
    }
    open func subpaths(atPath p: String) -> [String]? { try? subpathsOfDirectory(atPath: p) }

    open class DirectoryEnumerator: NSEnumerator, @unchecked Sendable {
        fileprivate let top: String, base: URL?, options: DirectoryEnumerationOptions, failed: ((URL, any Error) -> Bool)?
        /// What is still to be seen of each folder that is open, the last name first.
        private var open: [(folder: String, names: [String])] = []
        private var now = "", into = false, done = false
        fileprivate init(_ top: String, _ base: URL?, _ options: DirectoryEnumerationOptions, _ failed: ((URL, any Error) -> Bool)?) {
            (self.top, self.base, self.options, self.failed) = (top, base, options, failed)
            super.init()
            enter("")
        }
        private func enter(_ inside: String) {
            let p = inside.isEmpty ? top : "\(top)/\(inside)"
            do { open.append((inside, try FileManager.default.contentsOfDirectory(atPath: p).reversed())) } catch { if let failed, !failed(URL(fileURLWithPath: p), CocoaError.file((error as? CocoaError)?.code == .fileReadNoPermission ? 13 : 2, p, reading: true)) { done = true } }
        }
        open var level: Int { open.count }
        open func skipDescendants() { into = false }
        open func skipDescendents() { into = false }
        open var fileAttributes: [FileAttributeKey: Any]? { try? FileManager.default.attributesOfItem(atPath: "\(top)/\(now)") }
        open var directoryAttributes: [FileAttributeKey: Any]? { try? FileManager.default.attributesOfItem(atPath: top) }
        open override func nextObject() -> Any? {
            if into { into = false; enter(now) }
            while !done, let last = open.last {
                guard let name = open[open.count - 1].names.popLast() else {
                    open.removeLast()
                    // Each folder once more, when all in it was seen
                    guard options.contains(.includesDirectoriesPostOrder), !last.folder.isEmpty else { continue }
                    (now, isEnumeratingDirectoryPostOrder) = (last.folder, true)
                    return shown(true)
                }
                isEnumeratingDirectoryPostOrder = false
                now = last.folder.isEmpty ? name : "\(last.folder)/\(name)"
                if options.contains(.skipsHiddenFiles), Files.isHidden("\(top)/\(now)") { continue }
                let folder = Files.stat("\(top)/\(now)", follow: false).map { Files.type($0) == Files.folderBit } ?? false
                into = folder && !options.contains(.skipsSubdirectoryDescendants) && !(options.contains(.skipsPackageDescendants) && FileManager.isPackage("\(top)/\(now)"))
                return shown(folder)
            }
            return nil
        }
        /// Whether the folder that it gave is one that it comes back to
        open private(set) var isEnumeratingDirectoryPostOrder = false
        private func shown(_ folder: Bool) -> Any {
            guard let base else { return now }
            return options.contains(.producesRelativePathURLs) ? URL(fileURLWithPath: now, isDirectory: folder, relativeTo: base) : base.appendingPathComponent(now, isDirectory: folder)
        }
    }
    static func isPackage(_ name: String) -> Bool { ["app", "bundle", "framework", "xcodeproj", "xcworkspace", "playground", "rtfd", "pages", "numbers", "key", "photoslibrary", "xcassets"].contains(Paths.ext(name)) || Files.finder(name) & Files.Finder.package != 0 }
    open func enumerator(atPath p: String) -> DirectoryEnumerator? { Files.isFolder(p) ? DirectoryEnumerator(p, nil, [], nil) : nil }
    open func enumerator(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?, options: DirectoryEnumerationOptions = [], errorHandler: ((URL, any Error) -> Bool)? = nil) -> DirectoryEnumerator? {
        DirectoryEnumerator(url.path, URL(fileURLWithPath: url.path, isDirectory: true), options, errorHandler)
    }

    open func createDirectory(atPath p: String, withIntermediateDirectories all: Bool, attributes: [FileAttributeKey: Any]? = nil) throws {
        let p = Paths.trimmed(p)
        if Files.isShut(p), !Files.there(p) { throw CocoaError.file(1, p, reading: false) }
        var e = -_native_mkdir(p, 0o777)
        if e == 2, all { try createDirectory(atPath: Paths.parent(p), withIntermediateDirectories: true, attributes: attributes); e = -_native_mkdir(p, 0o777) }
        if e == 17, all, Files.isFolder(p) { return }
        // What isn't a folder on the way is what the error is about.
        if e == 20, all, Files.stat(Paths.parent(p), follow: true) != nil { throw CocoaError.file(e, Paths.parent(p), reading: false) }
        // One that is there says that, and not that nobody may write by it.
        if e != 0 { throw CocoaError.file(e == 21 ? 17 : e, p, reading: false) }
        if let attributes { try setAttributes(attributes, ofItemAtPath: p) }
    }
    open func createDirectory(at url: URL, withIntermediateDirectories all: Bool, attributes: [FileAttributeKey: Any]? = nil) throws {
        guard url.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme, userInfo: [NSURLErrorKey: url, NSFilePathErrorKey: url.path]) }
        try createDirectory(atPath: url.path, withIntermediateDirectories: all, attributes: attributes)
    }

    // MARK: Links

    open func createSymbolicLink(atPath p: String, withDestinationPath to: String) throws { let e = Files.isShut(p) ? -1 : _native_symlink(to, p); if e < 0 { throw CocoaError.file(-e, p, reading: false) } }
    open func createSymbolicLink(at url: URL, withDestinationURL to: URL) throws { try createSymbolicLink(atPath: url.path, withDestinationPath: to.baseURL == nil ? to.path : to.relativePath) }
    open func destinationOfSymbolicLink(atPath p: String) throws -> String {
        guard let to = _native_readlink(p) else { throw CocoaError.file(Files.stat(p, follow: false) == nil ? _native_error() : 22, p, reading: true) }
        return to
    }
    open func linkItem(atPath a: String, toPath b: String) throws { let e = Files.isShut(b) ? -1 : _native_link(a, b); if e < 0 { throw CocoaError.file(-e, a, reading: false, how: "Link", to: b) } }
    open func linkItem(at a: URL, to b: URL) throws { try linkItem(atPath: a.path, toPath: b.path) }

    // MARK: Copying, moving, removing

    open func copyItem(atPath a: String, toPath b: String) throws {
        guard delegate?.fileManager(self, shouldCopyItemAtPath: a, toPath: b) ?? true else { return }
        guard Files.stat(a, follow: false) != nil else { throw CocoaError.file(_native_error(), a, reading: true) }
        guard Files.stat(b, follow: false) == nil else { throw CocoaError.file(17, a, reading: false, how: "Copy", to: b) }
        if Files.isShut(b) { throw CocoaError.file(1, a, reading: false, how: "Copy", to: b) }
        if let (e, at) = Files.copy(Paths.trimmed(a), Paths.trimmed(b)) { throw CocoaError.file(e, at.hasPrefix(b) ? a : at, reading: !at.hasPrefix(b) && e == 13, how: "Copy", to: b) }
    }
    open func copyItem(at a: URL, to b: URL) throws { try copyItem(atPath: try own(a, true), toPath: try own(b, false)) }
    private func own(_ u: URL, _ reading: Bool) throws -> String { guard u.isFileURL else { throw CocoaError(reading ? .fileReadUnsupportedScheme : .fileWriteUnsupportedScheme, userInfo: [NSURLErrorKey: u]) }; return u.path }
    open func moveItem(atPath a: String, toPath b: String) throws {
        guard delegate?.fileManager(self, shouldMoveItemAtPath: a, toPath: b) ?? true else { return }
        guard let x = Files.stat(a, follow: false) else { throw CocoaError.file(_native_error(), a, reading: false, how: "Move", to: b) }
        // Only a change of its own letters' case is let through.
        if let y = Files.stat(b, follow: false), !(x[2] == y[2] && x[3] == y[3]) { throw CocoaError.file(17, a, reading: false, how: "Move", to: b) }
        let e = Files.isShut(a) || Files.isShut(b) ? 1 : -_native_rename(a, b)
        if e == 18 {
            if let (e, _) = Files.copy(a, b) { _ = Files.remove(b); throw CocoaError.file(e, a, reading: false, how: "Move", to: b) }
            _ = Files.remove(a)
        } else if e != 0 { throw CocoaError.file(e, a, reading: false, how: "Move", to: b) }
    }
    open func moveItem(at a: URL, to b: URL) throws { try moveItem(atPath: try own(a, false), toPath: try own(b, false)) }
    open func removeItem(atPath p: String) throws {
        guard delegate?.fileManager(self, shouldRemoveItemAtPath: p) ?? true else { return }
        if let (e, at) = Files.remove(Paths.trimmed(p)) { throw CocoaError.file(e, at, reading: false, how: "Remove") }
    }
    open func removeItem(at url: URL) throws { try removeItem(atPath: try own(url, false)) }
    open func trashItem(at url: URL, resultingItemURL: AutoreleasingUnsafeMutablePointer<NSURL?>?) throws { throw CocoaError(.featureUnsupported, userInfo: [NSURLErrorKey: url]) }
    @discardableResult open func replaceItemAt(_ old: URL, withItemAt new: URL, backupItemName: String? = nil, options: ItemReplacementOptions = []) throws -> URL? {
        func failed(_ e: any Error) -> any Error { CocoaError(.fileWriteUnknown, userInfo: ["NSFileOriginalItemLocationKey": old, NSURLErrorKey: old, "NSFileNewItemLocationKey": new, NSUnderlyingErrorKey: _convertErrorToNSError(e)]) }
        let a = old.path, b = new.path
        guard Files.stat(b, follow: false) != nil else { throw failed(CocoaError.file(_native_error(), b, reading: true)) }
        let had = Files.stat(a), aside = Paths.join(Paths.parent(a), backupItemName ?? ".\(UUID().uuidString)")
        if had != nil {
            if backupItemName != nil { _ = Files.remove(aside) }
            let e = -_native_rename(a, aside)
            if e != 0 { throw failed(CocoaError.file(e, a, reading: false)) }
        }
        do { try moveItem(atPath: b, toPath: a) } catch { if had != nil { _ = _native_rename(aside, a) }; throw failed(error) }
        if let had {
            if !options.contains(.usingNewMetadataOnly) { _ = _native_chmod(a, Int32(had[0] & 0o7777)) }
            if !options.contains(.withoutDeletingBackupItem) { _ = Files.remove(aside) }
        }
        return old
    }
    open func replaceItem(at old: URL, withItemAt new: URL, backupItemName: String?, options: ItemReplacementOptions = [], resultingItemURL: AutoreleasingUnsafeMutablePointer<NSURL?>?) throws {
        let u = try replaceItemAt(old, withItemAt: new, backupItemName: backupItemName, options: options)
        resultingItemURL?.pointee = u.map { NSURL($0) }
    }

    // MARK: Attributes

    open func attributesOfItem(atPath p: String) throws -> [FileAttributeKey: Any] {
        guard let s = Files.stat(p, follow: false) else { throw CocoaError.file(_native_error(), p, reading: true) }
        let type: FileAttributeType
        switch Files.type(s) {
        case Files.fileBit: type = .typeRegular
        case Files.folderBit: type = .typeDirectory
        case Files.linkBit: type = .typeSymbolicLink
        case 0o140000: type = .typeSocket
        case 0o060000: type = .typeBlockSpecial
        case 0o020000: type = .typeCharacterSpecial
        default: type = .typeUnknown
        }
        var out: [FileAttributeKey: Any] = [
            .type: type.rawValue as NSString, .size: NSNumber(value: UInt64(s[1])), .modificationDate: Files.date(s, 10), .creationDate: Files.made(p, s), .posixPermissions: NSNumber(value: s[0] & 0o7777), .referenceCount: NSNumber(value: s[4]),
            .systemNumber: NSNumber(value: s[3]), .systemFileNumber: NSNumber(value: UInt64(s[2])), .ownerAccountID: NSNumber(value: s[5]), .groupOwnerAccountID: NSNumber(value: s[6]),
        ]
        if let n = Files.owner(s[5], "/etc/passwd") { out[.ownerAccountName] = n }
        if let n = Files.owner(s[6], "/etc/group") { out[.groupOwnerAccountName] = n }
        if type == .typeRegular || type == .typeDirectory {
            // How it is protected is not among these in a simulator, whatever was set.
            out[.extensionHidden] = NSNumber(value: Files.finder(p) & Files.Finder.ending != 0); out[.appendOnly] = NSNumber(value: s[16] & Files.growing != 0); out[.immutable] = NSNumber(value: s[16] & Files.locked != 0)
        }
        return out
    }
    open func setAttributes(_ attributes: [FileAttributeKey: Any], ofItemAtPath p: String) throws {
        if attributes.isEmpty { return }
        guard let s = Files.stat(p) else { throw CocoaError.file(_native_error(), p, reading: false) }
        func date(_ k: FileAttributeKey) -> Date? {
            guard let v = attributes[k] else { return nil }
            guard let d = v as? Date else { _raise(.invalidArgumentException, "-[\(v as AnyObject is NSString ? "__NSCFString" : "\(type(of: v as AnyObject))") timeIntervalSinceReferenceDate]: unrecognized selector sent to instance") }
            return d
        }
        func flag(_ k: FileAttributeKey) -> Bool? { (attributes[k] as? NSNumber)?.boolValue }
        // What is locked has to be opened before anything else of it changes, and what is to be locked is that in the end.
        var held = s[16] & (Files.locked | Files.growing)
        for (k, bit) in [(FileAttributeKey.immutable, Files.locked), (.appendOnly, Files.growing)] where flag(k) == false && held & bit != 0 { Files.setFlag(p, bit, false); held &= ~bit }
        let rest = attributes.keys.contains { ![.immutable, .appendOnly, .size, .type, .busy, .protectionKey, .hfsCreatorCode, .hfsTypeCode].contains($0) }
        // Nobody gives a file away, or to a group that he isn't in.
        func another(_ k: FileAttributeKey, _ own: Int) -> Bool { (attributes[k] as? NSNumber).map { $0.intValue != own } ?? false }
        if held != 0 && rest || another(.ownerAccountID, s[5]) || another(.groupOwnerAccountID, s[6]) { throw CocoaError.file(1, p, reading: false) }
        if let mode = attributes[.posixPermissions] as? NSNumber { let e = -_native_chmod(p, mode.int32Value); if e != 0 { throw CocoaError.file(e, p, reading: false) } }
        if let d = date(.creationDate) { Files.setMade(p, d) }
        if let d = date(.modificationDate) { let e = -Files.setTimes(p, s, written: d); if e != 0 { throw CocoaError.file(e, p, reading: false) } }
        if let on = flag(.extensionHidden) { Files.setFinder(p, Files.Finder.ending, on) }
        for (k, bit) in [(FileAttributeKey.immutable, Files.locked), (.appendOnly, Files.growing)] where flag(k) == true { Files.setFlag(p, bit, true) }
    }
    open func attributesOfFileSystem(forPath p: String) throws -> [FileAttributeKey: Any] {
        let v = _native_volume(p)
        guard !v.isEmpty else { throw CocoaError.file(_native_error(), p, reading: true) }
        return [.systemSize: NSNumber(value: v[0]), .systemFreeSize: NSNumber(value: v[2]), .systemNodes: NSNumber(value: v[3]), .systemFreeNodes: NSNumber(value: v[4]), .systemNumber: NSNumber(value: Files.stat(p)?[3] ?? 0)]
    }
    open func mountedVolumeURLs(includingResourceValuesForKeys keys: [URLResourceKey]?, options: VolumeEnumerationOptions = []) -> [URL]? { [URL(fileURLWithPath: "/", isDirectory: true)] }

    open func getRelationship(_ out: UnsafeMutablePointer<URLRelationship>, ofDirectoryAt folder: URL, toItemAt other: URL) throws {
        let a = Paths.real(folder.path), b = Paths.real(other.path)
        out.pointee = a == b ? .same : b.hasPrefix(a == "/" ? a : a + "/") ? .contains : .other
    }
    open func withFileSystemRepresentation<R>(for path: String, _ f: (UnsafePointer<CChar>?) throws -> R) rethrows -> R { try path.withCString { try f($0) } }
    open func string(withFileSystemRepresentation p: UnsafePointer<CChar>, length n: Int) -> String { String(decoding: UnsafeRawBufferPointer(start: p, count: n), as: UTF8.self) }
}
public func NSSearchPathForDirectoriesInDomains(_ d: FileManager.SearchPathDirectory, _ mask: FileManager.SearchPathDomainMask, _ expand: Bool) -> [String] {
    FileManager.places(d, mask).map { expand ? $0 : $0.replacingOccurrences(of: NSHomeDirectory(), with: "~", options: .anchored) }
}
extension NSNotification.Name { public static let NSUbiquityIdentityDidChange = NSNotification.Name("NSUbiquityIdentityDidChangeNotification") }

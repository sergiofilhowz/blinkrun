// What else a URL tells of a file, and where it is when it's only known by a bookmark or as something of the app's own.

extension URLResourceKey {
    public static let directoryEntryCountKey = Self(rawValue: "NSURLDirectoryEntryCountKey"), fileContentIdentifierKey = Self(rawValue: "NSURLFileContentIdentifierKey"), isPurgeableKey = Self(rawValue: "NSURLIsPurgeableKey")
    public static let isSparseKey = Self(rawValue: "NSURLIsSparseKey"), mayHaveExtendedAttributesKey = Self(rawValue: "NSURLMayHaveExtendedAttributesKey"), mayShareFileContentKey = Self(rawValue: "NSURLMayShareFileContentKey")
    public static let fileIdentifierKey = Self(rawValue: "NSURLFileIdentifierKey"), volumeSupportsFileProtectionKey = Self(rawValue: "NSURLVolumeSupportsFileProtectionKey"), volumeTypeNameKey = Self(rawValue: "NSURLVolumeTypeNameKey")
    public static let volumeSubtypeKey = Self(rawValue: "NSURLVolumeSubtypeKey"), volumeMountFromLocationKey = Self(rawValue: "NSURLVolumeMountFromLocationKey"), volumeSupportsAccessPermissionsKey = Self(rawValue: "NSURLVolumeSupportsAccessPermissionsKey")
    public static let volumeSupportsImmutableFilesKey = Self(rawValue: "NSURLVolumeSupportsImmutableFilesKey"), ubiquitousSharedItemMostRecentEditorNameComponentsKey = Self(rawValue: "NSURLUbiquitousSharedItemMostRecentEditorNameComponentsKey"), ubiquitousItemIsExcludedFromSyncKey = Self(rawValue: "NSURLUbiquitousItemIsExcludedFromSyncKey")
    public static let ubiquitousSharedItemOwnerNameComponentsKey = Self(rawValue: "NSURLUbiquitousSharedItemOwnerNameComponentsKey"), ubiquitousSharedItemCurrentUserPermissionsKey = Self(rawValue: "NSURLUbiquitousSharedItemCurrentUserPermissionsKey"), ubiquitousSharedItemCurrentUserRoleKey = Self(rawValue: "NSURLUbiquitousSharedItemCurrentUserRoleKey")
    public static let ubiquitousItemIsSharedKey = Self(rawValue: "NSURLUbiquitousItemIsSharedKey"), ubiquitousItemIsSyncPausedKey = Self(rawValue: "NSURLUbiquitousItemIsSyncPausedKey"), ubiquitousItemSupportedSyncControlsKey = Self(rawValue: "NSURLUbiquitousItemSupportedSyncControlsKey")
}
@_foreign("NSURLUbiquitousSharedItemRole") public struct URLUbiquitousSharedItemRole: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let owner = Self(rawValue: "NSURLUbiquitousSharedItemRoleOwner"), participant = Self(rawValue: "NSURLUbiquitousSharedItemRoleParticipant")
}
@_foreign("NSURLUbiquitousSharedItemPermissions") public struct URLUbiquitousSharedItemPermissions: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let readOnly = Self(rawValue: "NSURLUbiquitousSharedItemPermissionsReadOnly"), readWrite = Self(rawValue: "NSURLUbiquitousSharedItemPermissionsReadWrite")
}
@_foreign("NSURLThumbnailDictionaryItem") public struct URLThumbnailDictionaryItem: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let NSThumbnail1024x1024SizeKey = Self(rawValue: "NSThumbnail1024x1024SizeKey")
}
/// Who may do what with a file, beside its nine bits: nobody has said anything of that here.
open class NSFileSecurity: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public override init() {}
    public required init?(coder: NSCoder) { unready("NSFileSecurity(coder:)") }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { unready("NSFileSecurity.encode(with:)") as Void }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}

extension URLResourceValues {
    public var isApplication: Bool? { held(.isApplicationKey) }
    public var directoryEntryCount: Int? { held(.directoryEntryCountKey) }
    public var fileContentIdentifier: Int64? { held(.fileContentIdentifierKey) }
    public var isPurgeable: Bool? { held(.isPurgeableKey) }
    public var isSparse: Bool? { held(.isSparseKey) }
    public var mayHaveExtendedAttributes: Bool? { held(.mayHaveExtendedAttributesKey) }
    public var mayShareFileContent: Bool? { held(.mayShareFileContentKey) }
    public var isMountTrigger: Bool? { held(.isMountTriggerKey) }
    public var localizedLabel: String? { held(.localizedLabelKey) }

    public var volumeIsAutomounted: Bool? { held(.volumeIsAutomountedKey) }
    public var volumeIsEncrypted: Bool? { held(.volumeIsEncryptedKey) }
    public var volumeIsJournaling: Bool? { held(.volumeIsJournalingKey) }
    public var volumeTypeName: String? { held(.volumeTypeNameKey) }
    public var volumeSubtype: Int? { held(.volumeSubtypeKey) }
    public var volumeMountFromLocation: String? { held(.volumeMountFromLocationKey) }
    public var volumeCreationDate: Date? { held(.volumeCreationDateKey) }
    public var volumeLocalizedFormatDescription: String? { held(.volumeLocalizedFormatDescriptionKey) }
    public var volumeMaximumFileSize: Int? { held(.volumeMaximumFileSizeKey) }
    public var volumeResourceCount: Int? { held(.volumeResourceCountKey) }

    public var volumeSupportsAccessPermissions: Bool? { held(.volumeSupportsAccessPermissionsKey) }
    public var volumeSupportsAdvisoryFileLocking: Bool? { held(.volumeSupportsAdvisoryFileLockingKey) }
    public var volumeSupportsCompression: Bool? { held(.volumeSupportsCompressionKey) }
    public var volumeSupportsExclusiveRenaming: Bool? { held(.volumeSupportsExclusiveRenamingKey) }
    public var volumeSupportsExtendedSecurity: Bool? { held(.volumeSupportsExtendedSecurityKey) }
    public var volumeSupportsImmutableFiles: Bool? { held(.volumeSupportsImmutableFilesKey) }
    public var volumeSupportsJournaling: Bool? { held(.volumeSupportsJournalingKey) }
    public var volumeSupportsPersistentIDs: Bool? { held(.volumeSupportsPersistentIDsKey) }
    public var volumeSupportsRenaming: Bool? { held(.volumeSupportsRenamingKey) }
    public var volumeSupportsRootDirectoryDates: Bool? { held(.volumeSupportsRootDirectoryDatesKey) }
    public var volumeSupportsSparseFiles: Bool? { held(.volumeSupportsSparseFilesKey) }
    public var volumeSupportsSwapRenaming: Bool? { held(.volumeSupportsSwapRenamingKey) }
    public var volumeSupportsVolumeSizes: Bool? { held(.volumeSupportsVolumeSizesKey) }
    public var volumeSupportsZeroRuns: Bool? { held(.volumeSupportsZeroRunsKey) }
    public var volumeURLForRemounting: URL? { held(.volumeURLForRemountingKey) }
    public var volumeUUIDString: String? { held(.volumeUUIDStringKey) }

    public var ubiquitousItemIsShared: Bool? { held(.ubiquitousItemIsSharedKey) }
    public var ubiquitousSharedItemCurrentUserPermissions: URLUbiquitousSharedItemPermissions? { held(.ubiquitousSharedItemCurrentUserPermissionsKey) }
    public var ubiquitousSharedItemCurrentUserRole: URLUbiquitousSharedItemRole? { held(.ubiquitousSharedItemCurrentUserRoleKey) }
    public var ubiquitousSharedItemMostRecentEditorNameComponents: PersonNameComponents? { held(.ubiquitousSharedItemMostRecentEditorNameComponentsKey) }
    public var ubiquitousSharedItemOwnerNameComponents: PersonNameComponents? { held(.ubiquitousSharedItemOwnerNameComponentsKey) }
    public var ubiquitousItemContainerDisplayName: String? { held(.ubiquitousItemContainerDisplayNameKey) }
    public var ubiquitousItemDownloadRequested: Bool? { held(.ubiquitousItemDownloadRequestedKey) }
    public var ubiquitousItemDownloadingError: NSError? { held(.ubiquitousItemDownloadingErrorKey) }
    public var ubiquitousItemHasUnresolvedConflicts: Bool? { held(.ubiquitousItemHasUnresolvedConflictsKey) }
    public var ubiquitousItemIsDownloading: Bool? { held(.ubiquitousItemIsDownloadingKey) }
    public var ubiquitousItemIsUploaded: Bool? { held(.ubiquitousItemIsUploadedKey) }
    public var ubiquitousItemIsUploading: Bool? { held(.ubiquitousItemIsUploadingKey) }
    public var ubiquitousItemUploadingError: NSError? { held(.ubiquitousItemUploadingErrorKey) }
    public var ubiquitousItemIsSyncPaused: Bool? { held(.ubiquitousItemIsSyncPausedKey) }
    public var ubiquitousItemSupportedSyncControls: NSFileManagerSupportedSyncControls? { held(.ubiquitousItemSupportedSyncControlsKey) }
    public var fileSecurity: NSFileSecurity? { get { held(.fileSecurityKey) } set { set(.fileSecurityKey, newValue) } }
    public var ubiquitousItemIsExcludedFromSync: Bool? { get { held(.ubiquitousItemIsExcludedFromSyncKey) } set { set(.ubiquitousItemIsExcludedFromSyncKey, newValue) } }
    public var generationIdentifier: (any NSCopying & NSSecureCoding & NSObjectProtocol)? { allValues[.generationIdentifierKey] as? NSData }
}

extension URL {
    /// What only this URL is told of its file, until it is asked to forget it
    public mutating func setTemporaryResourceValue(_ v: any Sendable, forKey k: URLResourceKey) { unready("URL.setTemporaryResourceValue") as Void }
    /// A file that is only a bookmark, which opens what it stands for
    public static func writeBookmarkData(_ data: Data, to url: URL) throws { try data.write(to: url) }
    public static func bookmarkData(withContentsOf url: URL) throws -> Data { try Data(contentsOf: url) }
    public static func resourceValues(forKeys keys: Set<URLResourceKey>, fromBookmarkData data: Data) -> URLResourceValues? {
        var stale = false
        return try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale).resourceValues(forKeys: keys)
    }
}

extension NSURL {
    public struct BookmarkCreationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let minimalBookmark = Self(rawValue: 1 << 9), suitableForBookmarkFile = Self(rawValue: 1 << 10), withoutImplicitSecurityScope = Self(rawValue: 1 << 29)
    }
    public struct BookmarkResolutionOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withoutUI = Self(rawValue: 1 << 8), withoutMounting = Self(rawValue: 1 << 9), withoutImplicitStartAccessing = Self(rawValue: 1 << 15)
    }
    public convenience init(resolvingBookmarkData d: Data, options: BookmarkResolutionOptions = [], relativeTo base: URL?, bookmarkDataIsStale stale: UnsafeMutablePointer<ObjCBool>?) throws {
        var old = false
        self.init(try URL(resolvingBookmarkData: d, options: .init(rawValue: options.rawValue), relativeTo: base, bookmarkDataIsStale: &old))
        stale?.pointee = ObjCBool(old)
    }
    public typealias BookmarkFileCreationOptions = Int
    open class func fileURL(withPath p: String) -> URL { URL(fileURLWithPath: p) }
    open class func fileURL(withPath p: String, isDirectory: Bool) -> URL { URL(fileURLWithPath: p, isDirectory: isDirectory) }
    open class func fileURL(withPath p: String, relativeTo base: URL?) -> URL { URL(fileURLWithPath: p, relativeTo: base) }
    open class func fileURL(withPath p: String, isDirectory: Bool, relativeTo base: URL?) -> URL { URL(fileURLWithPath: p, isDirectory: isDirectory, relativeTo: base) }
    open class func fileURL(withPathComponents all: [String]) -> URL? { all.isEmpty ? nil : URL(fileURLWithPath: NSString.path(withComponents: all)) }
    open class func fileURL(withFileSystemRepresentation p: UnsafePointer<CChar>, isDirectory: Bool, relativeTo base: URL?) -> URL { URL(fileURLWithFileSystemRepresentation: p, isDirectory: isDirectory, relativeTo: base) }
    open class func absoluteURL(withDataRepresentation d: Data, relativeTo base: URL?) -> URL { URL(dataRepresentation: d, relativeTo: base, isAbsolute: true)! }
    open func getFileSystemRepresentation(_ into: UnsafeMutablePointer<CChar>, maxLength: Int) -> Bool {
        let all = Array((path ?? "").utf8CString)
        guard all.count <= maxLength else { return false }
        into.update(from: all, count: all.count)
        return true
    }
    open var filePathURL: URL? { isFileURL ? held : nil }
    private static func told(_ error: NSErrorPointer, _ f: () throws -> Bool) -> Bool { do { return try f() } catch let e { error?.pointee = e as NSError; return false } }
    open func checkResourceIsReachableAndReturnError(_ error: NSErrorPointer) -> Bool { Self.told(error) { try held.checkResourceIsReachable() } }
    open func checkPromisedItemIsReachableAndReturnError(_ error: NSErrorPointer) -> Bool { Self.told(error) { try held.checkPromisedItemIsReachable() } }
    open func getResourceValue(_ v: AutoreleasingUnsafeMutablePointer<AnyObject?>, forKey k: URLResourceKey) throws { v.pointee = try held.resourceValues(forKeys: [k]).allValues[k].map { ($0 as? any RawRepresentable)?.rawValue as AnyObject? ?? $0 as AnyObject } }
    open func getPromisedItemResourceValue(_ v: AutoreleasingUnsafeMutablePointer<AnyObject?>, forKey k: URLResourceKey) throws { try getResourceValue(v, forKey: k) }
    open func resourceValues(forKeys keys: [URLResourceKey]) throws -> [URLResourceKey: Any] { try held.resourceValues(forKeys: Set(keys)).allValues }
    open func promisedItemResourceValues(forKeys keys: [URLResourceKey]) throws -> [URLResourceKey: Any] { try resourceValues(forKeys: keys) }
    open func setResourceValue(_ v: Any?, forKey k: URLResourceKey) throws { try setResourceValues([k: v as Any]) }
    open func setResourceValues(_ all: [URLResourceKey: Any]) throws { var values = URLResourceValues(), u = held; for (k, v) in all { values.set(k, (v as? any OptionalValue)?.inner ?? v) }; try u.setResourceValues(values) }
    open func setTemporaryResourceValue(_ v: (any Sendable)?, forKey k: URLResourceKey) { unready("NSURL.setTemporaryResourceValue") as Void }
    open func removeCachedResourceValue(forKey k: URLResourceKey) {}
    open func removeAllCachedResourceValues() {}
    open func startAccessingSecurityScopedResource() -> Bool { held.startAccessingSecurityScopedResource() }
    open func stopAccessingSecurityScopedResource() { held.stopAccessingSecurityScopedResource() }
    open func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: [URLResourceKey]?, relativeTo base: URL?) throws -> Data { try held.bookmarkData(options: .init(rawValue: options.rawValue), includingResourceValuesForKeys: keys.map(Set.init), relativeTo: base) }
    open class func bookmarkData(withContentsOf u: URL) throws -> Data { try URL.bookmarkData(withContentsOf: u) }
    open class func writeBookmarkData(_ d: Data, to u: URL, options: BookmarkFileCreationOptions) throws { try URL.writeBookmarkData(d, to: u) }
    open class func resourceValues(forKeys keys: [URLResourceKey], fromBookmarkData d: Data) -> [URLResourceKey: Any]? { URL.resourceValues(forKeys: Set(keys), fromBookmarkData: d)?.allValues }
}

/// A file of a bundle's by its name, in the language of a place, which goes where a text that is to be translated would.
public struct URLResource: Hashable, Codable, Sendable {
    public let name: String, subdirectory: String?, bundleURL: URL
    public var locale: Locale
    public init(name: String, subdirectory: String? = nil, locale: Locale = .current, bundle: Bundle = .main) { (self.name, self.subdirectory, self.locale, bundleURL) = (name, subdirectory, locale, bundle.bundleURL) }
}
extension URL {
    public init?(resource r: URLResource) {
        guard let b = Bundle(url: r.bundleURL), let u = b.url(forResource: r.name, withExtension: nil, subdirectory: r.subdirectory, localization: Bundle.preferredLocalizations(from: b.localizations, forPreferences: [r.locale.identifier]).first) ?? b.url(forResource: r.name, withExtension: nil, subdirectory: r.subdirectory) else { return nil }
        self = u
    }
}

extension URL {
    /// A file among the app's own, which Xcode writes into a text as a picture of it
    public init(fileReferenceLiteralResourceName name: String) {
        guard let u = Bundle.main.url(forResource: name, withExtension: nil) else { fatalError("Resource file with name \"\(name)\" not found") }
        self = u
    }
    public init(for directory: FileManager.SearchPathDirectory, in domain: FileManager.SearchPathDomainMask, appropriateFor url: URL? = nil, create: Bool = false) throws { self = try FileManager.default.url(for: directory, in: domain, appropriateFor: url, create: create) }
    /// What a file that stands for another one opens, or the file itself
    public init(resolvingAliasFileAt url: URL, options: BookmarkResolutionOptions = []) throws {
        var stale = false
        if try url.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile == true, !url.hasDirectoryPath, let d = try? URL.bookmarkData(withContentsOf: url), let u = try? URL(resolvingBookmarkData: d, options: options, bookmarkDataIsStale: &stale) { self = u } else { self = url.resolvingSymlinksInPath() }
    }
}

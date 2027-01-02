@_foreign("NSURLResourceKey") public struct URLResourceKey: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ s: String) { rawValue = s }
    public static let addedToDirectoryDateKey = Self(rawValue: "NSURLAddedToDirectoryDateKey"), applicationIsScriptableKey = Self(rawValue: "NSURLApplicationIsScriptableKey"), attributeModificationDateKey = Self(rawValue: "NSURLAttributeModificationDateKey")
    public static let canonicalPathKey = Self(rawValue: "NSURLCanonicalPathKey"), contentAccessDateKey = Self(rawValue: "NSURLContentAccessDateKey"), contentModificationDateKey = Self(rawValue: "NSURLContentModificationDateKey")
    public static let creationDateKey = Self(rawValue: "NSURLCreationDateKey"), customIconKey = Self(rawValue: "NSURLCustomIconKey"), documentIdentifierKey = Self(rawValue: "NSURLDocumentIdentifierKey")
    public static let effectiveIconKey = Self(rawValue: "NSURLEffectiveIconKey"), fileAllocatedSizeKey = Self(rawValue: "NSURLFileAllocatedSizeKey"), fileResourceIdentifierKey = Self(rawValue: "NSURLFileResourceIdentifierKey")
    public static let fileResourceTypeKey = Self(rawValue: "NSURLFileResourceTypeKey"), fileSecurityKey = Self(rawValue: "NSURLFileSecurityKey"), fileSizeKey = Self(rawValue: "NSURLFileSizeKey")
    public static let generationIdentifierKey = Self(rawValue: "NSURLGenerationIdentifierKey"), hasHiddenExtensionKey = Self(rawValue: "NSURLHasHiddenExtensionKey"), isAliasFileKey = Self(rawValue: "NSURLIsAliasFileKey")
    public static let isApplicationKey = Self(rawValue: "_NSURLIsApplicationKey"), isDirectoryKey = Self(rawValue: "NSURLIsDirectoryKey"), isExcludedFromBackupKey = Self(rawValue: "NSURLIsExcludedFromBackupKey")
    public static let isExecutableKey = Self(rawValue: "NSURLIsExecutableKey"), isHiddenKey = Self(rawValue: "NSURLIsHiddenKey"), isMountTriggerKey = Self(rawValue: "NSURLIsMountTriggerKey")
    public static let isPackageKey = Self(rawValue: "NSURLIsPackageKey"), isReadableKey = Self(rawValue: "NSURLIsReadableKey"), isRegularFileKey = Self(rawValue: "NSURLIsRegularFileKey")
    public static let isSymbolicLinkKey = Self(rawValue: "NSURLIsSymbolicLinkKey"), isSystemImmutableKey = Self(rawValue: "NSURLIsSystemImmutableKey"), isUbiquitousItemKey = Self(rawValue: "NSURLIsUbiquitousItemKey")
    public static let isUserImmutableKey = Self(rawValue: "NSURLIsUserImmutableKey"), isVolumeKey = Self(rawValue: "NSURLIsVolumeKey"), isWritableKey = Self(rawValue: "NSURLIsWritableKey")
    public static let fileProtectionKey = Self(rawValue: "NSURLFileProtectionKey")
    public static let keysOfUnsetValuesKey = Self(rawValue: "NSURLKeysOfUnsetValuesKey"), labelColorKey = Self(rawValue: "NSURLLabelColorKey"), labelNumberKey = Self(rawValue: "NSURLLabelNumberKey")
    public static let linkCountKey = Self(rawValue: "NSURLLinkCountKey"), localizedLabelKey = Self(rawValue: "NSURLLocalizedLabelKey"), localizedNameKey = Self(rawValue: "NSURLLocalizedNameKey")
    public static let localizedTypeDescriptionKey = Self(rawValue: "NSURLLocalizedTypeDescriptionKey"), nameKey = Self(rawValue: "NSURLNameKey"), parentDirectoryURLKey = Self(rawValue: "NSURLParentDirectoryURLKey")
    public static let pathKey = Self(rawValue: "NSURLPathKey"), preferredIOBlockSizeKey = Self(rawValue: "NSURLPreferredIOBlockSizeKey"), quarantinePropertiesKey = Self(rawValue: "NSURLQuarantinePropertiesKey")
    @available(iOS, unavailable) public static let tagNamesKey = Self(rawValue: "NSURLTagNamesKey")
    public static let thumbnailDictionaryKey = Self(rawValue: "NSURLThumbnailDictionaryKey"), thumbnailKey = Self(rawValue: "NSURLThumbnailKey")
    public static let totalFileAllocatedSizeKey = Self(rawValue: "NSURLTotalFileAllocatedSizeKey"), totalFileSizeKey = Self(rawValue: "NSURLTotalFileSizeKey"), typeIdentifierKey = Self(rawValue: "NSURLTypeIdentifierKey")
    public static let ubiquitousItemContainerDisplayNameKey = Self(rawValue: "NSURLUbiquitousItemContainerDisplayNameKey"), ubiquitousItemDownloadRequestedKey = Self(rawValue: "NSURLUbiquitousItemDownloadRequestedKey"), ubiquitousItemDownloadingErrorKey = Self(rawValue: "NSURLUbiquitousItemDownloadingErrorKey")
    public static let ubiquitousItemDownloadingStatusKey = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusKey"), ubiquitousItemHasUnresolvedConflictsKey = Self(rawValue: "NSURLUbiquitousItemHasUnresolvedConflictsKey"), ubiquitousItemIsDownloadingKey = Self(rawValue: "NSURLUbiquitousItemIsDownloadingKey")
    public static let ubiquitousItemIsUploadedKey = Self(rawValue: "NSURLUbiquitousItemIsUploadedKey"), ubiquitousItemIsUploadingKey = Self(rawValue: "NSURLUbiquitousItemIsUploadingKey"), ubiquitousItemUploadingErrorKey = Self(rawValue: "NSURLUbiquitousItemUploadingErrorKey")
    public static let volumeAvailableCapacityKey = Self(rawValue: "NSURLVolumeAvailableCapacityKey"), volumeCreationDateKey = Self(rawValue: "NSURLVolumeCreationDateKey"), volumeIdentifierKey = Self(rawValue: "NSURLVolumeIdentifierKey")
    public static let volumeIsAutomountedKey = Self(rawValue: "NSURLVolumeIsAutomountedKey"), volumeIsBrowsableKey = Self(rawValue: "NSURLVolumeIsBrowsableKey"), volumeIsEjectableKey = Self(rawValue: "NSURLVolumeIsEjectableKey")
    public static let volumeIsEncryptedKey = Self(rawValue: "NSURLVolumeIsEncryptedKey"), volumeIsInternalKey = Self(rawValue: "NSURLVolumeIsInternalKey"), volumeIsJournalingKey = Self(rawValue: "NSURLVolumeIsJournalingKey")
    public static let volumeIsLocalKey = Self(rawValue: "NSURLVolumeIsLocalKey"), volumeIsReadOnlyKey = Self(rawValue: "NSURLVolumeIsReadOnlyKey"), volumeIsRemovableKey = Self(rawValue: "NSURLVolumeIsRemovableKey")
    public static let volumeIsRootFileSystemKey = Self(rawValue: "NSURLVolumeIsRootFileSystemKey"), volumeLocalizedFormatDescriptionKey = Self(rawValue: "NSURLVolumeLocalizedFormatDescriptionKey"), volumeLocalizedNameKey = Self(rawValue: "NSURLVolumeLocalizedNameKey")
    public static let volumeMaximumFileSizeKey = Self(rawValue: "NSURLVolumeMaximumFileSizeKey"), volumeNameKey = Self(rawValue: "NSURLVolumeNameKey"), volumeResourceCountKey = Self(rawValue: "NSURLVolumeResourceCountKey")
    public static let volumeSupportsAdvisoryFileLockingKey = Self(rawValue: "NSURLVolumeSupportsAdvisoryFileLockingKey"), volumeSupportsCasePreservedNamesKey = Self(rawValue: "NSURLVolumeSupportsCasePreservedNamesKey"), volumeSupportsCaseSensitiveNamesKey = Self(rawValue: "NSURLVolumeSupportsCaseSensitiveNamesKey")
    public static let volumeSupportsCompressionKey = Self(rawValue: "NSURLVolumeSupportsCompressionKey"), volumeSupportsExclusiveRenamingKey = Self(rawValue: "NSURLVolumeSupportsExclusiveRenamingKey"), volumeSupportsExtendedSecurityKey = Self(rawValue: "NSURLVolumeSupportsExtendedSecurityKey")
    public static let volumeSupportsFileCloningKey = Self(rawValue: "NSURLVolumeSupportsFileCloningKey"), volumeSupportsHardLinksKey = Self(rawValue: "NSURLVolumeSupportsHardLinksKey"), volumeSupportsJournalingKey = Self(rawValue: "NSURLVolumeSupportsJournalingKey")
    public static let volumeSupportsPersistentIDsKey = Self(rawValue: "NSURLVolumeSupportsPersistentIDsKey"), volumeSupportsRenamingKey = Self(rawValue: "NSURLVolumeSupportsRenamingKey"), volumeSupportsRootDirectoryDatesKey = Self(rawValue: "NSURLVolumeSupportsRootDirectoryDatesKey")
    public static let volumeSupportsSparseFilesKey = Self(rawValue: "NSURLVolumeSupportsSparseFilesKey"), volumeSupportsSwapRenamingKey = Self(rawValue: "NSURLVolumeSupportsSwapRenamingKey"), volumeSupportsSymbolicLinksKey = Self(rawValue: "NSURLVolumeSupportsSymbolicLinksKey")
    public static let volumeSupportsVolumeSizesKey = Self(rawValue: "NSURLVolumeSupportsVolumeSizesKey"), volumeSupportsZeroRunsKey = Self(rawValue: "NSURLVolumeSupportsZeroRunsKey"), volumeTotalCapacityKey = Self(rawValue: "NSURLVolumeTotalCapacityKey")
    public static let volumeURLForRemountingKey = Self(rawValue: "NSURLVolumeURLForRemountingKey"), volumeURLKey = Self(rawValue: "NSURLVolumeURLKey"), volumeUUIDStringKey = Self(rawValue: "NSURLVolumeUUIDStringKey")
    public static let volumeAvailableCapacityForImportantUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForImportantUsageKey"), volumeAvailableCapacityForOpportunisticUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForOpportunisticUsageKey"), contentTypeKey = Self(rawValue: "NSURLContentTypeKey")
}
@_foreign("NSURLFileResourceType") public struct URLFileResourceType: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let namedPipe = Self(rawValue: "NSURLFileResourceTypeNamedPipe"), characterSpecial = Self(rawValue: "NSURLFileResourceTypeCharacterSpecial"), directory = Self(rawValue: "NSURLFileResourceTypeDirectory"), blockSpecial = Self(rawValue: "NSURLFileResourceTypeBlockSpecial")
    public static let regular = Self(rawValue: "NSURLFileResourceTypeRegular"), symbolicLink = Self(rawValue: "NSURLFileResourceTypeSymbolicLink"), socket = Self(rawValue: "NSURLFileResourceTypeSocket"), unknown = Self(rawValue: "NSURLFileResourceTypeUnknown")
}
public struct URLUbiquitousItemDownloadingStatus: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let current = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusCurrent"), downloaded = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusDownloaded"), notDownloaded = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusNotDownloaded")
}

public struct URLResourceValues: @unchecked Sendable {
    public private(set) var allValues: [URLResourceKey: Any] = [:]
    var changed: Set<URLResourceKey> = []
    public init() {}
    init(_ all: [URLResourceKey: Any]) { allValues = all }
    /// A file whose kind was asked for before anybody knew the kinds: it is told when somebody reads it.
    struct Untold { let url: URL }
    @_spi(Modules) public func kind(_ k: URLResourceKey) -> Any? {
        guard let u = allValues[k] as? Untold else { return allValues[k] }
        guard let kind = URL.kind else { unready("the kind of a file (\(k.rawValue)) without UniformTypeIdentifiers") }
        return kind(u.url, k)
    }
    func held<T>(_ k: URLResourceKey) -> T? { allValues[k] as? T }
    mutating func set(_ k: URLResourceKey, _ v: Any?) { allValues[k] = v; changed.insert(k) }

    public var name: String? { get { held(.nameKey) } set { set(.nameKey, newValue) } }
    public var localizedName: String? { held(.localizedNameKey) }
    public var isRegularFile: Bool? { held(.isRegularFileKey) }
    public var isDirectory: Bool? { held(.isDirectoryKey) }
    public var isSymbolicLink: Bool? { held(.isSymbolicLinkKey) }
    public var isVolume: Bool? { held(.isVolumeKey) }
    public var isPackage: Bool? { get { held(.isPackageKey) } set { set(.isPackageKey, newValue) } }
    public var isHidden: Bool? { get { held(.isHiddenKey) } set { set(.isHiddenKey, newValue) } }
    public var isReadable: Bool? { held(.isReadableKey) }
    public var isWritable: Bool? { held(.isWritableKey) }
    public var isExecutable: Bool? { held(.isExecutableKey) }
    public var isAliasFile: Bool? { held(.isAliasFileKey) }
    public var isUbiquitousItem: Bool? { held(.isUbiquitousItemKey) }
    public var hasHiddenExtension: Bool? { get { held(.hasHiddenExtensionKey) } set { set(.hasHiddenExtensionKey, newValue) } }
    public var isUserImmutable: Bool? { get { held(.isUserImmutableKey) } set { set(.isUserImmutableKey, newValue) } }
    public var isSystemImmutable: Bool? { held(.isSystemImmutableKey) }
    public var labelNumber: Int? { get { held(.labelNumberKey) } set { set(.labelNumberKey, newValue) } }
    public var fileProtection: URLFileProtection? { held(.fileProtectionKey) }
    public var isExcludedFromBackup: Bool? { get { held(.isExcludedFromBackupKey) } set { set(.isExcludedFromBackupKey, newValue) } }
    public var creationDate: Date? { get { held(.creationDateKey) } set { set(.creationDateKey, newValue) } }
    public var contentAccessDate: Date? { get { held(.contentAccessDateKey) } set { set(.contentAccessDateKey, newValue) } }
    public var contentModificationDate: Date? { get { held(.contentModificationDateKey) } set { set(.contentModificationDateKey, newValue) } }
    public var attributeModificationDate: Date? { held(.attributeModificationDateKey) }
    public var addedToDirectoryDate: Date? { held(.addedToDirectoryDateKey) }
    public var linkCount: Int? { held(.linkCountKey) }
    public var parentDirectory: URL? { held(.parentDirectoryURLKey) }
    public var path: String? { held(.pathKey) }
    public var canonicalPath: String? { held(.canonicalPathKey) }
    public var typeIdentifier: String? { kind(.typeIdentifierKey) as? String }
    public var localizedTypeDescription: String? { kind(.localizedTypeDescriptionKey) as? String }
    public var preferredIOBlockSize: Int? { held(.preferredIOBlockSizeKey) }
    public var fileResourceType: URLFileResourceType? { held(.fileResourceTypeKey) }
    public var fileResourceIdentifier: (any NSCopying & NSSecureCoding & NSObjectProtocol)? { allValues[.fileResourceIdentifierKey] as? NSData }
    public var volumeIdentifier: (any NSCopying & NSSecureCoding & NSObjectProtocol)? { allValues[.volumeIdentifierKey] as? NSNumber }
    public var volume: URL? { held(.volumeURLKey) }
    public var fileSize: Int? { held(.fileSizeKey) }
    public var fileAllocatedSize: Int? { held(.fileAllocatedSizeKey) }
    public var totalFileSize: Int? { held(.totalFileSizeKey) }
    public var totalFileAllocatedSize: Int? { held(.totalFileAllocatedSizeKey) }
    public var volumeName: String? { held(.volumeNameKey) }
    public var volumeLocalizedName: String? { held(.volumeLocalizedNameKey) }
    public var volumeTotalCapacity: Int? { held(.volumeTotalCapacityKey) }
    public var volumeAvailableCapacity: Int? { held(.volumeAvailableCapacityKey) }
    public var volumeAvailableCapacityForImportantUsage: Int64? { held(.volumeAvailableCapacityForImportantUsageKey) }
    public var volumeAvailableCapacityForOpportunisticUsage: Int64? { held(.volumeAvailableCapacityForOpportunisticUsageKey) }
    public var volumeIsReadOnly: Bool? { held(.volumeIsReadOnlyKey) }
    public var volumeIsLocal: Bool? { held(.volumeIsLocalKey) }
    public var volumeIsInternal: Bool? { held(.volumeIsInternalKey) }
    public var volumeIsRemovable: Bool? { held(.volumeIsRemovableKey) }
    public var volumeIsEjectable: Bool? { held(.volumeIsEjectableKey) }
    public var volumeIsBrowsable: Bool? { held(.volumeIsBrowsableKey) }
    public var volumeIsRootFileSystem: Bool? { held(.volumeIsRootFileSystemKey) }
    public var volumeSupportsFileCloning: Bool? { held(.volumeSupportsFileCloningKey) }
    public var volumeSupportsCaseSensitiveNames: Bool? { held(.volumeSupportsCaseSensitiveNamesKey) }
    public var volumeSupportsCasePreservedNames: Bool? { held(.volumeSupportsCasePreservedNamesKey) }
    public var volumeSupportsSymbolicLinks: Bool? { held(.volumeSupportsSymbolicLinksKey) }
    public var volumeSupportsHardLinks: Bool? { held(.volumeSupportsHardLinksKey) }
    public var ubiquitousItemDownloadingStatus: URLUbiquitousItemDownloadingStatus? { held(.ubiquitousItemDownloadingStatusKey) }
}
@_foreign("NSURLFileProtectionType") public struct URLFileProtection: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let none = Self(rawValue: "NSURLFileProtectionNone"), complete = Self(rawValue: "NSURLFileProtectionComplete"), completeUnlessOpen = Self(rawValue: "NSURLFileProtectionCompleteUnlessOpen")
    public static let completeUntilFirstUserAuthentication = Self(rawValue: "NSURLFileProtectionCompleteUntilFirstUserAuthentication"), completeWhenUserInactive = Self(rawValue: "NSURLFileProtectionCompleteWhenUserInactive")
}

extension URL {
    static let backup = "user.com.apple.metadata.com_apple_backup_excludeItem"
    public func checkResourceIsReachable() throws -> Bool {
        guard isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
        guard Files.stat(path) != nil else { throw missing() }
        return true
    }
    /// Nothing is promised here: what isn't there yet, iCloud's, is none of ours.
    public func checkPromisedItemIsReachable() throws -> Bool { try checkResourceIsReachable() }
    public func promisedItemResourceValues(forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues { try resourceValues(forKeys: keys) }
    private func missing() -> CocoaError { let e = CocoaError.file(_native_error(), path, reading: true); var info = e.userInfo; info[NSURLErrorKey] = self; return CocoaError(e.code, userInfo: info) }

    public func resourceValues(forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues {
        guard isFileURL else { return URLResourceValues() }
        let p = path
        guard let s = Files.stat(p, follow: false) else {
            // Some are known of what isn't there.
            guard keys.allSatisfy({ $0 == .isExcludedFromBackupKey || $0 == .localizedLabelKey || $0.rawValue.contains("Ubiquitous") }) else { throw missing() }
            return URLResourceValues(keys.contains(.isExcludedFromBackupKey) ? [.isExcludedFromBackupKey: false] : [:])
        }
        let type = Files.type(s), folder = type == Files.folderBit
        var out: [URLResourceKey: Any] = [:], volume: [Int]?
        func room(_ i: Int) -> Int { if volume == nil { volume = _native_volume(p) }; return volume!.isEmpty ? 0 : volume![i] }
        for k in keys {
            let v: Any?
            switch k {
            case .nameKey: v = p == "/" ? "/" : Paths.last(p)
            case .localizedNameKey: v = p == "/" ? "/" : Files.shown(p)
            case .pathKey: v = p
            case .canonicalPathKey: v = Paths.real(p)
            case .isRegularFileKey: v = type == Files.fileBit
            case .isDirectoryKey: v = folder
            case .isSymbolicLinkKey: v = type == Files.linkBit
            case .isVolumeKey: v = p == "/"
            case .isPackageKey: v = folder && FileManager.isPackage(p)
            case .isApplicationKey: v = folder && Paths.ext(p) == "app"
            case .isHiddenKey: v = Paths.last(p).utf8.first == 46 || s[16] & Files.unseen != 0
            case .hasHiddenExtensionKey: v = Files.finder(p) & Files.Finder.ending != 0
            case .isUserImmutableKey: v = s[16] & Files.locked != 0
            case .isAliasFileKey: v = type == Files.linkBit
            case .isSystemImmutableKey, .isMountTriggerKey, .volumeIsRemovableKey, .volumeIsEjectableKey: v = false
            case .isReadableKey: v = type == Files.linkBit || _native_access(p, 4) == 0
            case .isWritableKey: v = type == Files.linkBit || FileManager.default.isWritableFile(atPath: p)
            case .isExecutableKey: v = type == Files.linkBit || _native_access(p, 1) == 0
            case .isExcludedFromBackupKey: v = _native_mark(p, URL.backup) != nil
            case .labelNumberKey: v = 0
            case .fileProtectionKey: v = type == Files.fileBit ? URLFileProtection.completeUntilFirstUserAuthentication : nil
            case .creationDateKey: v = Files.made(p, s)
            case .addedToDirectoryDateKey: v = Files.date(s, 14)
            case .contentAccessDateKey: v = Files.date(s, 8)
            case .contentModificationDateKey: v = Files.date(s, 10)
            case .attributeModificationDateKey: v = Files.date(s, 12)
            case .linkCountKey: v = folder ? 1 : s[4]
            case .parentDirectoryURLKey: v = p == "/" ? nil : deletingLastPathComponent()
            case .preferredIOBlockSizeKey: v = 1 << 20
            case .fileSizeKey, .totalFileSizeKey: v = folder ? nil : s[1]
            case .fileAllocatedSizeKey, .totalFileAllocatedSizeKey: v = folder ? nil : type == Files.linkBit ? 0 : s[7] * 512
            case .fileResourceTypeKey: v = folder ? URLFileResourceType.directory : type == Files.fileBit ? .regular : type == Files.linkBit ? .symbolicLink : type == 0o140000 ? .socket : type == 0o010000 ? .namedPipe : type == 0o020000 ? .characterSpecial : type == 0o060000 ? .blockSpecial : .unknown
            case .fileResourceIdentifierKey: v = NSData(data: Data((0..<16).map { UInt8(truncatingIfNeeded: ($0 < 8 ? s[2] : s[3]) >> (($0 & 7) * 8)) }))
            case .volumeIdentifierKey: v = NSNumber(value: s[3])
            case .volumeURLKey: v = URL(fileURLWithPath: "/", isDirectory: true)
            case .volumeNameKey, .volumeLocalizedNameKey: v = "Data"
            case .volumeTotalCapacityKey: v = room(0)
            case .volumeAvailableCapacityKey: v = room(2)
            case .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityForOpportunisticUsageKey: v = Int64(room(2))
            case .volumeIsReadOnlyKey: v = false
            case .volumeIsLocalKey, .volumeIsInternalKey, .volumeIsEncryptedKey, .volumeIsJournalingKey: v = true
            case .volumeIsBrowsableKey, .volumeIsRootFileSystemKey, .volumeIsAutomountedKey, .volumeSupportsRenamingKey: v = false
            case .contentTypeKey, .typeIdentifierKey, .localizedTypeDescriptionKey: v = URL.kind.map { $0(self, k) as Any } ?? URLResourceValues.Untold(url: self)
            case .directoryEntryCountKey: v = folder ? _native_list(p).count : nil
            case .isSparseKey: v = type == Files.fileBit && s[7] * 512 < s[1]
            case .isPurgeableKey, .mayShareFileContentKey, .mayHaveExtendedAttributesKey: v = false
            case .fileIdentifierKey, .fileContentIdentifierKey: v = Int64(truncatingIfNeeded: s[2])
            case .volumeMaximumFileSizeKey: v = (1 << 55) - 1
            // An iPhone's disk can do all else that there is a name for. (A simulator's, which is a Mac's, takes `a` and `A` for one name.)
            default: v = k.rawValue.hasPrefix("NSURLVolumeSupports") ? true : nil
            }
            if let v { out[k] = v }
        }
        return URLResourceValues(out)
    }
    /// What kind of file it is, which only UniformTypeIdentifiers knows and sets here.
    nonisolated(unsafe) public static var kind: ((URL, URLResourceKey) -> Any?)?
    public mutating func setResourceValues(_ values: URLResourceValues) throws {
        let p = path
        guard let s = Files.stat(p) else { throw CocoaError.file(_native_error(), p, reading: false) }
        var written: Date?, read: Int?
        if values.changed.contains(.isUserImmutableKey), !(values.isUserImmutable ?? false) { Files.setFlag(p, Files.locked, false) } else if s[16] & (Files.locked | Files.growing) != 0, values.changed.contains(where: { $0 != .isUserImmutableKey }) { throw CocoaError.file(1, p, reading: false) }
        for k in values.changed {
            switch k {
            case .isHiddenKey: Files.setFlag(p, Files.unseen, values.isHidden ?? false)
            case .hasHiddenExtensionKey: Files.setFinder(p, Files.Finder.ending, values.hasHiddenExtension ?? false)
            case .isPackageKey: if Files.type(s) == Files.folderBit { Files.setFinder(p, Files.Finder.package, values.isPackage ?? false) }
            case .isExcludedFromBackupKey: _ = _native_set_mark(p, URL.backup, values.isExcludedFromBackup ?? false ? [1] : nil)
            case .creationDateKey: if let d = values.creationDate { Files.setMade(p, d) }
            case .contentModificationDateKey: written = values.contentModificationDate
            case .contentAccessDateKey: read = values.contentAccessDate.map(Files.nanoseconds)
            default: break
            }
        }
        if written != nil || read != nil { _ = Files.setTimes(p, s, read: read, written: written) }
        // The address goes on to say the old name.
        let now = values.name.map { deletingLastPathComponent().appendingPathComponent($0).path } ?? p
        if now != p { try FileManager.default.moveItem(atPath: p, toPath: now) }
        if values.changed.contains(.isUserImmutableKey), values.isUserImmutable ?? false { Files.setFlag(now, Files.locked, true) }
    }
    public mutating func removeCachedResourceValue(forKey k: URLResourceKey) {}
    public mutating func removeAllCachedResourceValues() {}
    public func startAccessingSecurityScopedResource() -> Bool { true }
    public func stopAccessingSecurityScopedResource() {}

    public struct BookmarkCreationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let minimalBookmark = Self(rawValue: 1 << 9), suitableForBookmarkFile = Self(rawValue: 1 << 10), withoutImplicitSecurityScope = Self(rawValue: 1 << 29) }
    public struct BookmarkResolutionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let withoutUI = Self(rawValue: 1 << 8), withoutMounting = Self(rawValue: 1 << 9), withoutImplicitStartAccessing = Self(rawValue: 1 << 15) }
    /// A bookmark here is the path and the file's number, so that one that moved in its folder is still found.
    public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo: URL? = nil) throws -> Data {
        guard let s = Files.stat(path) else { throw CocoaError.file(_native_error(), path, reading: true) }
        return try PropertyListSerialization.data(fromPropertyList: ["path": path, "file": s[2]] as [String: Any], format: .binary, options: 0)
    }
    public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo: URL? = nil, bookmarkDataIsStale stale: inout Bool) throws {
        guard let d = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any], let p = d["path"] as? String, let n = d["file"] as? Int else { throw CocoaError(.fileReadCorruptFile) }
        stale = false
        if Files.stat(p) != nil { self.init(fileURLWithPath: p); return }
        let folder = Paths.parent(p)
        guard let name = _native_list(folder).first(where: { Files.stat(Paths.join(folder, $0))?[2] == n }) else { throw CocoaError.file(2, p, reading: true) }
        stale = true
        self.init(fileURLWithPath: Paths.join(folder, name))
    }
}

import Darwin

// Core Foundation's URLs, bundles, preferences, property lists and plug-ins.

extension CFURL { fileprivate var own: URL { self as URL } }
private extension CFStringEncoding { var own: String.Encoding { String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(self)) } }
typealias _CFErrorPlace = UnsafeMutablePointer<Unmanaged<CFError>?>
/// For who is told why by a pointer, and gets nothing else
func _told<T>(_ error: _CFErrorPlace?, _ body: () throws -> T) -> T? { do { return try body() } catch let e { error?.pointee = .passRetained(e as NSError); return nil } }

// MARK: URLs and what they are made of

public func CFURLCreateWithBytes(_ allocator: CFAllocator!, _ URLBytes: UnsafePointer<UInt8>!, _ length: CFIndex, _ encoding: CFStringEncoding, _ baseURL: CFURL!) -> CFURL! { CFStringCreateWithBytes(nil, URLBytes, length, encoding, false).flatMap { CFURLCreateWithString(nil, $0, baseURL) } }
public func CFURLCreateWithFileSystemPathRelativeToBase(_ allocator: CFAllocator!, _ filePath: CFString!, _ pathStyle: CFURLPathStyle, _ isDirectory: Bool, _ baseURL: CFURL!) -> CFURL! {
    if pathStyle != .cfurlposixPathStyle { unready("a path of another system than this") }
    return URL(fileURLWithPath: filePath as String, isDirectory: isDirectory, relativeTo: baseURL?.own) as CFURL
}
public func CFURLCreateFromFileSystemRepresentation(_ allocator: CFAllocator!, _ buffer: UnsafePointer<UInt8>!, _ bufLen: CFIndex, _ isDirectory: Bool) -> CFURL! { CFURLCreateFromFileSystemRepresentationRelativeToBase(allocator, buffer, bufLen, isDirectory, nil) }
public func CFURLCreateFromFileSystemRepresentationRelativeToBase(_ allocator: CFAllocator!, _ buffer: UnsafePointer<UInt8>!, _ bufLen: CFIndex, _ isDirectory: Bool, _ baseURL: CFURL!) -> CFURL! { URL(fileURLWithPath: String(decoding: UnsafeBufferPointer(start: buffer, count: bufLen), as: UTF8.self), isDirectory: isDirectory, relativeTo: baseURL?.own) as CFURL }
public func CFURLGetFileSystemRepresentation(_ url: CFURL!, _ resolveAgainstBase: Bool, _ buffer: UnsafeMutablePointer<UInt8>!, _ maxBufLen: CFIndex) -> Bool {
    let all = Array((resolveAgainstBase ? url.own.path : url.own.relativePath).utf8) + [0]
    if all.count > maxBufLen { return false }
    buffer.update(from: all, count: all.count)
    return true
}
public func CFURLCreateData(_ allocator: CFAllocator!, _ url: CFURL!, _ encoding: CFStringEncoding, _ escapeWhitespace: Bool) -> CFData! { url.absoluteString.flatMap { CFStringCreateExternalRepresentation(nil, $0 as CFString, encoding, 0) } }
public func CFURLCreateCopyAppendingPathComponent(_ allocator: CFAllocator!, _ url: CFURL!, _ pathComponent: CFString!, _ isDirectory: Bool) -> CFURL! { url.own.appendingPathComponent(pathComponent as String, isDirectory: isDirectory) as CFURL }
public func CFURLCreateCopyAppendingPathExtension(_ allocator: CFAllocator!, _ url: CFURL!, _ extension: CFString!) -> CFURL! { url.own.appendingPathExtension(`extension` as String) as CFURL }
public func CFURLCreateCopyDeletingLastPathComponent(_ allocator: CFAllocator!, _ url: CFURL!) -> CFURL! { url.own.deletingLastPathComponent() as CFURL }
public func CFURLCreateCopyDeletingPathExtension(_ allocator: CFAllocator!, _ url: CFURL!) -> CFURL! { url.own.deletingPathExtension() as CFURL }
/// Every file here has a path; one that goes by its number in the file system is no URL of ours.
public func CFURLCreateFilePathURL(_ allocator: CFAllocator!, _ url: CFURL!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFURL>! { .passRetained(url) }
public func CFURLCreateFileReferenceURL(_ allocator: CFAllocator!, _ url: CFURL!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFURL>! { unready("CFURLCreateFileReferenceURL: a file by its number") }
public func CFURLIsFileReferenceURL(_ url: CFURL!) -> Bool { url.isFileURL && url.own.path.hasPrefix("/.file/") }
/// What has no `/` behind its scheme can't be taken apart.
public func CFURLCanBeDecomposed(_ anURL: CFURL!) -> Bool { let s = (anURL.absoluteString ?? "").drop { $0 != ":" }.dropFirst(); return anURL.scheme == nil || s.hasPrefix("/") }
private func part(_ url: CFURL, _ c: CFURLComponentType) -> String? {
    let r = CFURLGetByteRangeForComponent(url, c, nil)
    return r.location == kCFNotFound ? nil : String(decoding: Array(url.relativeString.utf8)[r.location..<r.location + r.length], as: UTF8.self)
}
/// A part that it hasn't itself comes from its base, as the scheme and who it is asked of do.
private func lasting(_ url: CFURL, _ c: CFURLComponentType) -> String? { part(url, .scheme) == nil && part(url, .netLocation) == nil ? url.baseURL.flatMap { lasting($0 as CFURL, c) } ?? part(url, c) : part(url, c) }
private func plain(_ s: String?) -> CFString? { s.map { ($0.removingPercentEncoding ?? $0) as CFString } }
public func CFURLCopyScheme(_ anURL: CFURL!) -> CFString! { anURL.scheme as CFString? }
public func CFURLCopyNetLocation(_ anURL: CFURL!) -> CFString! { lasting(anURL, .netLocation) as CFString? }
public func CFURLCopyHostName(_ anURL: CFURL!) -> CFString! { plain(lasting(anURL, .host)) }
public func CFURLGetPortNumber(_ anURL: CFURL!) -> Int32 { lasting(anURL, .port).flatMap { Int32($0) } ?? -1 }
public func CFURLCopyUserName(_ anURL: CFURL!) -> CFString! { plain(lasting(anURL, .user)) }
public func CFURLCopyPassword(_ anURL: CFURL!) -> CFString! { plain(lasting(anURL, .password)) }
public func CFURLCopyPath(_ anURL: CFURL!) -> CFString! { part(anURL, .path) as CFString? }
/// Without the `/` in front, of which the other says that it was there
public func CFURLCopyStrictPath(_ anURL: CFURL!, _ isAbsolute: UnsafeMutablePointer<DarwinBoolean>!) -> CFString! {
    let p = part(anURL, .path), whole = p?.hasPrefix("/") ?? false
    isAbsolute?.pointee = DarwinBoolean(whole)
    return p.map { whole ? String($0.dropFirst()) : $0 } as CFString?
}
public func CFURLHasDirectoryPath(_ anURL: CFURL!) -> Bool { anURL.own.hasDirectoryPath }
public func CFURLCopyLastPathComponent(_ url: CFURL!) -> CFString! { url.own.lastPathComponent as CFString }
public func CFURLCopyPathExtension(_ url: CFURL!) -> CFString! { let e = url.own.pathExtension; return e.isEmpty ? nil : e as CFString }
public func CFURLCopyResourceSpecifier(_ anURL: CFURL!) -> CFString! {
    let r = CFURLGetByteRangeForComponent(anURL, .resourceSpecifier, nil), all = Array(anURL.relativeString.utf8)
    if r.location == kCFNotFound { return nil }
    return String(decoding: all[(CFURLCanBeDecomposed(anURL) ? r.location - 1 : r.location)...], as: UTF8.self) as CFString
}
public func CFURLCopyQueryString(_ anURL: CFURL!, _ charactersToLeaveEscaped: CFString!) -> CFString! { part(anURL, .query).map { CFURLCreateStringByReplacingPercentEscapes(nil, $0 as CFString, charactersToLeaveEscaped) ?? $0 as CFString } }
public func CFURLCopyFragment(_ anURL: CFURL!, _ charactersToLeaveEscaped: CFString!) -> CFString! { part(anURL, .fragment).map { CFURLCreateStringByReplacingPercentEscapes(nil, $0 as CFString, charactersToLeaveEscaped) ?? $0 as CFString } }
/// None to leave are all replaced, and no word about it leaves all as they are.
public func CFURLCreateStringByReplacingPercentEscapes(_ allocator: CFAllocator!, _ originalString: CFString!, _ charactersToLeaveEscaped: CFString!) -> CFString! {
    guard let leave = charactersToLeaveEscaped as String? else { return originalString }
    let all = Array((originalString as String).utf8)
    func digit(_ b: UInt8) -> UInt8? { switch b { case 48...57: b - 48; case 65...70: b - 55; case 97...102: b - 87; default: nil } }
    var out: [UInt8] = [], i = 0
    while i < all.count {
        guard all[i] == 0x25 else { out.append(all[i]); i += 1; continue }
        // A letter of several bytes is taken as one.
        var bytes: [UInt8] = [], from = i
        while from + 2 < all.count, all[from] == 0x25, let h = digit(all[from + 1]), let l = digit(all[from + 2]), bytes.isEmpty || bytes.count < (bytes[0] < 0x80 ? 1 : bytes[0] < 0xE0 ? 2 : bytes[0] < 0xF0 ? 3 : 4) { bytes.append(h << 4 | l); from += 3 }
        guard !bytes.isEmpty, let s = String(validating: bytes, as: UTF8.self) else { return nil }
        if s.contains(where: { leave.contains($0) }) { out += all[i..<from] } else { out += bytes }
        i = from
    }
    return String(decoding: out, as: UTF8.self) as CFString
}

// MARK: What a file is

public func CFURLResourceIsReachable(_ url: CFURL!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _told(error) { try url.own.checkResourceIsReachable() } ?? false }
public func CFURLClearResourcePropertyCache(_ url: CFURL!) { url.removeAllCachedResourceValues() }
public func CFURLClearResourcePropertyCacheForKey(_ url: CFURL!, _ key: CFString!) { url.removeCachedResourceValue(forKey: URLResourceKey(rawValue: key as String)) }
private func asked(_ url: CFURL, _ keys: CFArray) throws -> [String: Any] {
    let keys = (keys as? [String] ?? []).map { URLResourceKey(rawValue: $0) }
    return Dictionary(uniqueKeysWithValues: try url.resourceValues(forKeys: keys).map { ($0.key.rawValue, $0.value) })
}
public func CFURLCopyResourcePropertiesForKeys(_ url: CFURL!, _ keys: CFArray!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFDictionary>! { _told(error) { try asked(url, keys) }.map { .passRetained($0 as CFDictionary) } }
/// What is asked for is put where the pointer says, and its receiver has to let go of it. A file without it has a nil there, which is no mistake.
public func CFURLCopyResourcePropertyForKey(_ url: CFURL!, _ key: CFString!, _ propertyValueTypeRefPtr: UnsafeMutableRawPointer!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool {
    guard let all = _told(error, { try asked(url, [key as String] as CFArray) }) else { return false }
    let p = all[key as String].map { Unmanaged.passRetained($0 as AnyObject).toOpaque() }
    propertyValueTypeRefPtr.storeBytes(of: p, as: UnsafeMutableRawPointer?.self)
    return true
}
public func CFURLSetResourcePropertiesForKeys(_ url: CFURL!, _ keyedPropertyValues: CFDictionary!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool {
    _told(error) { try url.setResourceValues(Dictionary(uniqueKeysWithValues: (keyedPropertyValues as? [String: Any] ?? [:]).map { (URLResourceKey(rawValue: $0.key), $0.value) })) } != nil
}
public func CFURLSetResourcePropertyForKey(_ url: CFURL!, _ key: CFString!, _ propertyValue: CFTypeRef!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _told(error) { try url.setResourceValue(propertyValue, forKey: URLResourceKey(rawValue: key as String)) } != nil }
public func CFURLSetTemporaryResourcePropertyForKey(_ url: CFURL!, _ key: CFString!, _ propertyValue: CFTypeRef!) { url.setTemporaryResourceValue(propertyValue, forKey: URLResourceKey(rawValue: key as String)) }

public struct CFURLBookmarkCreationOptions: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let minimalBookmarkMask = Self(rawValue: 1 << 9), suitableForBookmarkFile = Self(rawValue: 1 << 10), withSecurityScope = Self(rawValue: 1 << 11), securityScopeAllowOnlyReadAccess = Self(rawValue: 1 << 12), withoutImplicitSecurityScope = Self(rawValue: 1 << 29)
}
public struct CFURLBookmarkResolutionOptions: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let cfurlBookmarkResolutionWithoutUIMask = Self(rawValue: 1 << 8), cfurlBookmarkResolutionWithoutMountingMask = Self(rawValue: 1 << 9), cfurlBookmarkResolutionWithSecurityScope = Self(rawValue: 1 << 10), cfurlBookmarkResolutionWithoutImplicitStartAccessing = Self(rawValue: 1 << 15)
    public static let cfBookmarkResolutionWithoutUIMask = Self(rawValue: 1 << 8), cfBookmarkResolutionWithoutMountingMask = Self(rawValue: 1 << 9)
}
public typealias CFURLBookmarkFileCreationOptions = CFOptionFlags
private func keys(_ a: CFArray?) -> Set<URLResourceKey>? { (a as? [String]).map { Set($0.map { URLResourceKey(rawValue: $0) }) } }
public func CFURLCreateBookmarkData(_ allocator: CFAllocator!, _ url: CFURL!, _ options: CFURLBookmarkCreationOptions, _ resourcePropertiesToInclude: CFArray!, _ relativeToURL: CFURL!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFData>! {
    _told(error) { try url.own.bookmarkData(options: URL.BookmarkCreationOptions(rawValue: options.rawValue), includingResourceValuesForKeys: keys(resourcePropertiesToInclude), relativeTo: relativeToURL?.own) }.map { .passRetained($0 as CFData) }
}
public func CFURLCreateByResolvingBookmarkData(_ allocator: CFAllocator!, _ bookmark: CFData!, _ options: CFURLBookmarkResolutionOptions, _ relativeToURL: CFURL!, _ resourcePropertiesToInclude: CFArray!, _ isStale: UnsafeMutablePointer<DarwinBoolean>!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFURL>! {
    var old = false
    let url = _told(error) { try URL(resolvingBookmarkData: bookmark as Data, options: URL.BookmarkResolutionOptions(rawValue: options.rawValue), relativeTo: relativeToURL?.own, bookmarkDataIsStale: &old) }
    isStale?.pointee = DarwinBoolean(old)
    return url.map { .passRetained($0 as CFURL) }
}
public func CFURLCreateBookmarkDataFromFile(_ allocator: CFAllocator!, _ fileURL: CFURL!, _ errorRef: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFData>! { _told(errorRef) { try URL.bookmarkData(withContentsOf: fileURL.own) }.map { .passRetained($0 as CFData) } }
public func CFURLWriteBookmarkDataToFile(_ bookmarkRef: CFData!, _ fileURL: CFURL!, _ options: CFURLBookmarkFileCreationOptions, _ errorRef: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { _told(errorRef) { try URL.writeBookmarkData(bookmarkRef as Data, to: fileURL.own) } != nil }
public func CFURLCreateResourcePropertiesForKeysFromBookmarkData(_ allocator: CFAllocator!, _ resourcePropertiesToReturn: CFArray!, _ bookmark: CFData!) -> Unmanaged<CFDictionary>! { unready("what a bookmark says of its file besides where it is") }
public func CFURLCreateResourcePropertyForKeyFromBookmarkData(_ allocator: CFAllocator!, _ resourcePropertyKey: CFString!, _ bookmark: CFData!) -> Unmanaged<CFTypeRef>! { unready("what a bookmark says of its file besides where it is") }
public func CFURLStartAccessingSecurityScopedResource(_ url: CFURL!) -> Bool { url.own.startAccessingSecurityScopedResource() }
public func CFURLStopAccessingSecurityScopedResource(_ url: CFURL!) { url.own.stopAccessingSecurityScopedResource() }

// MARK: What is in a folder

public struct CFURLEnumeratorOptions: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let descendRecursively = Self(rawValue: 1), skipInvisibles = Self(rawValue: 2), generateFileReferenceURLs = Self(rawValue: 4), skipPackageContents = Self(rawValue: 8), includeDirectoriesPreOrder = Self(rawValue: 16), includeDirectoriesPostOrder = Self(rawValue: 32), generateRelativePathURLs = Self(rawValue: 64)
}
public enum CFURLEnumeratorResult: CFIndex, Sendable { case success = 1, end, error, directoryPostOrderSuccess }
public final class CFURLEnumerator: _CFKind, @unchecked Sendable {
    fileprivate let all: FileManager.DirectoryEnumerator?, options: CFURLEnumeratorOptions
    fileprivate var volumes: [URL], failed: (any Error)?
    /// Folders that were told of once, before what is in them
    fileprivate var open: Set<String> = []
    fileprivate init(_ u: URL?, _ o: CFURLEnumeratorOptions, _ keys: [URLResourceKey]?, _ v: [URL] = []) {
        if o.contains(.generateFileReferenceURLs) { unready("a CFURLEnumerator of files by their numbers") }
        (options, volumes) = (o, v)
        var own: FileManager.DirectoryEnumerationOptions = []
        if !o.contains(.descendRecursively) { own.insert(.skipsSubdirectoryDescendants) }
        if o.contains(.skipInvisibles) { own.insert(.skipsHiddenFiles) }
        if o.contains(.skipPackageContents) { own.insert(.skipsPackageDescendants) }
        if o.contains(.includeDirectoriesPostOrder) { own.insert(.includesDirectoriesPostOrder) }
        if o.contains(.generateRelativePathURLs) { own.insert(.producesRelativePathURLs) }
        var bad: (any Error)?
        all = u.flatMap { FileManager.default.enumerator(at: $0, includingPropertiesForKeys: keys, options: own) { _, e in bad = e; return true } }
        failed = bad
    }
    public var _cfType: CFTypeID { CFURLEnumeratorGetTypeID() }
}
public func CFURLEnumeratorCreateForDirectoryURL(_ alloc: CFAllocator!, _ directoryURL: CFURL!, _ option: CFURLEnumeratorOptions, _ propertyKeys: CFArray!) -> CFURLEnumerator! { CFURLEnumerator(directoryURL.own, option, (propertyKeys as? [String])?.map { URLResourceKey(rawValue: $0) }) }
public func CFURLEnumeratorCreateForMountedVolumes(_ alloc: CFAllocator!, _ option: CFURLEnumeratorOptions, _ propertyKeys: CFArray!) -> CFURLEnumerator! { CFURLEnumerator(nil, option, nil, FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: option.contains(.skipInvisibles) ? .skipHiddenVolumes : []) ?? []) }
public func CFURLEnumeratorGetNextURL(_ enumerator: CFURLEnumerator!, _ url: UnsafeMutablePointer<Unmanaged<CFURL>?>!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> CFURLEnumeratorResult {
    let e: CFURLEnumerator = enumerator
    if let bad = e.failed { e.failed = nil; error?.pointee = .passRetained(bad as NSError); return .error }
    if !e.volumes.isEmpty { url?.pointee = .passRetained(e.volumes.removeFirst() as CFURL); return .success }
    while let u = e.all?.nextObject() as? URL {
        let after = e.options.contains(.includeDirectoriesPostOrder) && e.all!.isEnumeratingDirectoryPostOrder
        // Folders only after what is in them, where nothing else is said
        if !after, e.options.contains(.includeDirectoriesPostOrder), !e.options.contains(.includeDirectoriesPreOrder), u.hasDirectoryPath { continue }
        url?.pointee = .passRetained(u as CFURL)
        return after ? .directoryPostOrderSuccess : .success
    }
    return .end
}
public func CFURLEnumeratorSkipDescendents(_ enumerator: CFURLEnumerator!) { enumerator.all?.skipDescendants() }
public func CFURLEnumeratorGetDescendentLevel(_ enumerator: CFURLEnumerator!) -> CFIndex { enumerator.all?.level ?? 0 }

// MARK: Bundles

public typealias CFBundleRefNum = Int32
public class CFBundle: Hashable, _CFKind, @unchecked Sendable {
    fileprivate let own: Bundle
    fileprivate init(_ b: Bundle) { own = b }
    nonisolated(unsafe) private static var all: [String: CFBundle] = [:]
    private static let lock = NSLock()
    /// There is one of each.
    fileprivate static func of(_ b: Bundle) -> CFBundle { lock.withLock { if let old = all[b.bundlePath] { return old }; let new = CFBundle(b); all[b.bundlePath] = new; return new } }
    fileprivate static func of(_ u: CFURL?) -> Bundle? { u.flatMap { Bundle(url: $0.own) } }
    public static func == (a: CFBundle, b: CFBundle) -> Bool { a.own.bundlePath == b.own.bundlePath }
    public func hash(into h: inout Hasher) { h.combine(own.bundlePath) }
    public var _cfType: CFTypeID { CFBundleGetTypeID() }
}
public var kCFBundleExecutableArchitectureI386: Int { 7 }
public var kCFBundleExecutableArchitecturePPC: Int { 0x12 }
public var kCFBundleExecutableArchitectureX86_64: Int { 0x0100_0007 }
public var kCFBundleExecutableArchitecturePPC64: Int { 0x0100_0012 }
public var kCFBundleExecutableArchitectureARM64: Int { 0x0100_000C }
public func CFBundleGetMainBundle() -> CFBundle! { .of(.main) }
public func CFBundleGetBundleWithIdentifier(_ bundleID: CFString!) -> CFBundle! { Bundle(identifier: bundleID as String).map { .of($0) } }
public func CFBundleGetAllBundles() -> CFArray! { NSArray(array: (Bundle.allBundles + Bundle.allFrameworks).map { CFBundle.of($0) }) }
public func CFBundleCreate(_ allocator: CFAllocator!, _ bundleURL: CFURL!) -> CFBundle! { CFBundle.of(bundleURL).map { .of($0) } }
public func CFBundleCreateBundlesFromDirectory(_ allocator: CFAllocator!, _ directoryURL: CFURL!, _ bundleType: CFString!) -> CFArray! {
    let all = (try? FileManager.default.contentsOfDirectory(at: directoryURL.own, includingPropertiesForKeys: nil)) ?? []
    return NSArray(array: all.filter { bundleType == nil || $0.pathExtension == bundleType as String }.compactMap { Bundle(url: $0) }.map { CFBundle.of($0) })
}
public func CFBundleCopyBundleURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.bundleURL as CFURL }
public func CFBundleGetIdentifier(_ bundle: CFBundle!) -> CFString! { bundle.own.bundleIdentifier as CFString? }
public func CFBundleGetDevelopmentRegion(_ bundle: CFBundle!) -> CFString! { bundle.own.developmentLocalization as CFString? }
public func CFBundleGetInfoDictionary(_ bundle: CFBundle!) -> CFDictionary! { (bundle.own.infoDictionary ?? [:]) as CFDictionary }
public func CFBundleGetLocalInfoDictionary(_ bundle: CFBundle!) -> CFDictionary! { bundle.own.localizedInfoDictionary.flatMap { $0.isEmpty ? nil : $0 as CFDictionary } }
public func CFBundleGetValueForInfoDictionaryKey(_ bundle: CFBundle!, _ key: CFString!) -> CFTypeRef! { bundle.own.object(forInfoDictionaryKey: key as String) as CFTypeRef? }
public func CFBundleCopyInfoDictionaryInDirectory(_ bundleURL: CFURL!) -> CFDictionary! { CFBundle.of(bundleURL)?.infoDictionary as CFDictionary? }
public func CFBundleCopyInfoDictionaryForURL(_ url: CFURL!) -> CFDictionary! { CFBundleCopyInfoDictionaryInDirectory(url) }
private func letters(_ x: Any?) -> UInt32 { let u = Array((x as? String ?? "????").utf8); return u.count == 4 ? u.reduce(0) { $0 << 8 | UInt32($1) } : 0x3F3F3F3F }
private func kind(_ b: Bundle, _ type: UnsafeMutablePointer<UInt32>?, _ creator: UnsafeMutablePointer<UInt32>?) {
    type?.pointee = b.infoDictionary?["CFBundlePackageType"] == nil ? (b.bundlePath.hasSuffix(".app") ? letters("APPL") : b.bundlePath.hasSuffix(".framework") ? letters("FMWK") : letters("BNDL")) : letters(b.infoDictionary?["CFBundlePackageType"])
    creator?.pointee = letters(b.infoDictionary?["CFBundleSignature"])
}
public func CFBundleGetPackageInfo(_ bundle: CFBundle!, _ packageType: UnsafeMutablePointer<UInt32>!, _ packageCreator: UnsafeMutablePointer<UInt32>!) { kind(bundle.own, packageType, packageCreator) }
public func CFBundleGetPackageInfoInDirectory(_ url: CFURL!, _ packageType: UnsafeMutablePointer<UInt32>!, _ packageCreator: UnsafeMutablePointer<UInt32>!) -> Bool {
    guard let b = CFBundle.of(url), b.infoDictionary?.isEmpty == false else { return false }
    kind(b, packageType, packageCreator)
    return true
}
/// "1.2.3b4" as Mac OS kept it: two digits, a digit, a digit, how ready it is and which of those
public func CFBundleGetVersionNumber(_ bundle: CFBundle!) -> UInt32 {
    let s = Array((bundle.own.infoDictionary?["CFBundleVersion"] as? String ?? "").utf8)
    var i = 0
    func number() -> UInt32? { let from = i; while i < s.count, (48...57).contains(s[i]) { i += 1 }; return i == from ? nil : s[from..<i].reduce(0) { min($0 * 10 + UInt32($1 - 48), 1 << 24) } }
    guard let major = number() else { return 0 }
    // One number alone is that number.
    if i == s.count, major > 99 { return major }
    var small: [UInt32] = [0, 0]
    for k in 0..<2 where i < s.count && s[i] == 46 { i += 1; small[k] = number() ?? 0 }
    var stage: UInt32 = 0x80, n: UInt32 = 0
    if i < s.count {
        switch s[i] {
        case UInt8(ascii: "d"): stage = 0x20
        case UInt8(ascii: "a"): stage = 0x40
        case UInt8(ascii: "b"): stage = 0x60
        case UInt8(ascii: "f"): stage = 0x80
        default: return 0
        }
        i += 1
        n = number() ?? 0
    }
    if major > 99 || small[0] > 9 || small[1] > 9 || n > 255 { return 0 }
    return (major / 10 << 4 | major % 10) << 24 | small[0] << 20 | small[1] << 16 | stage << 8 | n
}
public func CFBundleCopyExecutableURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.executableURL as CFURL? }
public func CFBundleCopyAuxiliaryExecutableURL(_ bundle: CFBundle!, _ executableName: CFString!) -> CFURL! { let u = bundle.own.bundleURL.appendingPathComponent(executableName as String); return FileManager.default.isExecutableFile(atPath: u.path) ? u as CFURL : nil }
public func CFBundleCopyBuiltInPlugInsURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.builtInPlugInsURL as CFURL? }
public func CFBundleCopyPrivateFrameworksURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.privateFrameworksURL as CFURL? }
public func CFBundleCopySharedFrameworksURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.sharedFrameworksURL as CFURL? }
public func CFBundleCopySharedSupportURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.sharedSupportURL as CFURL? }
public func CFBundleCopyResourcesDirectoryURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.resourceURL as CFURL? }
public func CFBundleCopySupportFilesDirectoryURL(_ bundle: CFBundle!) -> CFURL! { bundle.own.bundleURL as CFURL }
public func CFBundleCopyExecutableArchitectures(_ bundle: CFBundle!) -> CFArray! { [kCFBundleExecutableArchitectureARM64] as CFArray }
public func CFBundleCopyExecutableArchitecturesForURL(_ url: CFURL!) -> CFArray! { FileManager.default.fileExists(atPath: url.own.path) ? [kCFBundleExecutableArchitectureARM64] as CFArray : nil }
private func found(_ b: Bundle, _ n: CFString?, _ t: CFString?, _ d: CFString?, _ l: CFString?) -> CFURL? { b.url(forResource: n as String?, withExtension: t as String?, subdirectory: d as String?, localization: l as String?) as CFURL? }
private func list(_ b: Bundle?, _ t: CFString?, _ d: CFString?, _ l: CFString?) -> CFArray? { NSArray(array: (b?.urls(forResourcesWithExtension: t as String?, subdirectory: d as String?, localization: l as String?) ?? []).map { $0 as CFURL }) }
public func CFBundleCopyResourceURL(_ bundle: CFBundle!, _ resourceName: CFString!, _ resourceType: CFString!, _ subDirName: CFString!) -> CFURL! { found(bundle.own, resourceName, resourceType, subDirName, nil) }
public func CFBundleCopyResourceURLInDirectory(_ bundleURL: CFURL!, _ resourceName: CFString!, _ resourceType: CFString!, _ subDirName: CFString!) -> CFURL! { CFBundle.of(bundleURL).flatMap { found($0, resourceName, resourceType, subDirName, nil) } }
public func CFBundleCopyResourceURLForLocalization(_ bundle: CFBundle!, _ resourceName: CFString!, _ resourceType: CFString!, _ subDirName: CFString!, _ localizationName: CFString!) -> CFURL! { found(bundle.own, resourceName, resourceType, subDirName, localizationName) }
public func CFBundleCopyResourceURLsOfType(_ bundle: CFBundle!, _ resourceType: CFString!, _ subDirName: CFString!) -> CFArray! { list(bundle.own, resourceType, subDirName, nil) }
public func CFBundleCopyResourceURLsOfTypeInDirectory(_ bundleURL: CFURL!, _ resourceType: CFString!, _ subDirName: CFString!) -> CFArray! { list(CFBundle.of(bundleURL), resourceType, subDirName, nil) }
public func CFBundleCopyResourceURLsOfTypeForLocalization(_ bundle: CFBundle!, _ resourceType: CFString!, _ subDirName: CFString!, _ localizationName: CFString!) -> CFArray! { list(bundle.own, resourceType, subDirName, localizationName) }
public func CFBundleCopyLocalizedString(_ bundle: CFBundle!, _ key: CFString!, _ value: CFString!, _ tableName: CFString!) -> CFString! { bundle.own.localizedString(forKey: key as String, value: value as String?, table: tableName as String?) as CFString }
public func CFBundleCopyLocalizedStringForLocalizations(_ bundle: CFBundle!, _ key: CFString!, _ value: CFString!, _ tableName: CFString!, _ localizations: CFArray!) -> CFString! { bundle.own.localizedString(forKey: key as String, value: value as String?, table: tableName as String?, localizations: (localizations as? [String] ?? []).map { Locale.Language(identifier: $0) }) as CFString }
public func CFBundleCopyBundleLocalizations(_ bundle: CFBundle!) -> CFArray! { bundle.own.localizations as CFArray }
public func CFBundleCopyPreferredLocalizationsFromArray(_ locArray: CFArray!) -> CFArray! { Bundle.preferredLocalizations(from: locArray as? [String] ?? []) as CFArray }
public func CFBundleCopyLocalizationsForPreferences(_ locArray: CFArray!, _ prefArray: CFArray!) -> CFArray! { Bundle.preferredLocalizations(from: locArray as? [String] ?? [], forPreferences: prefArray as? [String]) as CFArray }
public func CFBundleCopyLocalizationsForURL(_ url: CFURL!) -> CFArray! { CFBundle.of(url)?.localizations as CFArray? }
/// What a program is made of is there from its start: nothing is loaded later, and nothing leaves.
public func CFBundleIsExecutableLoaded(_ bundle: CFBundle!) -> Bool { bundle.own.isLoaded }
public func CFBundlePreflightExecutable(_ bundle: CFBundle!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { bundle.own.isLoaded }
public func CFBundleLoadExecutable(_ bundle: CFBundle!) -> Bool { bundle.own.load() }
public func CFBundleLoadExecutableAndReturnError(_ bundle: CFBundle!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { bundle.own.load() }
public func CFBundleUnloadExecutable(_ bundle: CFBundle!) {}
private func symbol(_ n: CFString) -> UnsafeMutableRawPointer? { dlsym(nil, n as String) }
public func CFBundleGetFunctionPointerForName(_ bundle: CFBundle!, _ functionName: CFString!) -> UnsafeMutableRawPointer! { symbol(functionName) }
public func CFBundleGetDataPointerForName(_ bundle: CFBundle!, _ symbolName: CFString!) -> UnsafeMutableRawPointer! { symbol(symbolName) }
public func CFBundleGetFunctionPointersForNames(_ bundle: CFBundle!, _ functionNames: CFArray!, _ ftbl: UnsafeMutablePointer<UnsafeMutableRawPointer?>!) { for (i, n) in (functionNames as? [String] ?? []).enumerated() { ftbl[i] = symbol(n as CFString) } }
public func CFBundleGetDataPointersForNames(_ bundle: CFBundle!, _ symbolNames: CFArray!, _ stbl: UnsafeMutablePointer<UnsafeMutableRawPointer?>!) { CFBundleGetFunctionPointersForNames(bundle, symbolNames, stbl) }
public func CFCopyHomeDirectoryURL() -> CFURL! { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true) as CFURL }

// MARK: Plug-ins, which say by numbers what they can make

public typealias CFPlugInFactoryFunction = @convention(c) (CFAllocator?, CFUUID?) -> UnsafeMutableRawPointer?
public typealias CFPlugInDynamicRegisterFunction = @convention(c) (CFPlugIn?) -> Void
public typealias CFPlugInUnloadFunction = @convention(c) (CFPlugIn?) -> Void
public typealias CFPlugInInstanceDeallocateInstanceDataFunction = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CFPlugInInstanceGetInterfaceFunction = @convention(c) (CFPlugInInstance?, CFString?, UnsafeMutablePointer<UnsafeMutableRawPointer?>?) -> DarwinBoolean
/// A bundle that has plug-ins
public typealias CFPlugIn = CFBundle
public final class CFPlugInInstance: @unchecked Sendable { private init() {} }
private final class Makers: @unchecked Sendable {
    nonisolated(unsafe) static var all: [CFUUID: CFPlugInFactoryFunction] = [:], kinds: [CFUUID: [CFUUID]] = [:], lazy: Set<CFPlugIn> = []
    static let lock = NSLock()
}
public func CFPlugInCreate(_ allocator: CFAllocator!, _ plugInURL: CFURL!) -> CFPlugIn! { CFBundleCreate(allocator, plugInURL) }
public func CFPlugInGetBundle(_ plugIn: CFPlugIn!) -> CFBundle! { plugIn }
public func CFBundleGetPlugIn(_ bundle: CFBundle!) -> CFPlugIn! { bundle.own.infoDictionary?["CFPlugInFactories"] == nil && bundle.own.infoDictionary?["CFPlugInDynamicRegistration"] == nil ? nil : bundle }
public func CFPlugInSetLoadOnDemand(_ plugIn: CFPlugIn!, _ flag: Bool) { Makers.lock.withLock { if flag { Makers.lazy.insert(plugIn) } else { Makers.lazy.remove(plugIn) } } }
public func CFPlugInIsLoadOnDemand(_ plugIn: CFPlugIn!) -> Bool { Makers.lock.withLock { Makers.lazy.contains(plugIn) } }
public func CFPlugInRegisterFactoryFunction(_ factoryUUID: CFUUID!, _ func: CFPlugInFactoryFunction!) -> Bool { Makers.lock.withLock { if Makers.all[factoryUUID] != nil { return false }; Makers.all[factoryUUID] = `func`; return true } }
public func CFPlugInRegisterFactoryFunctionByName(_ factoryUUID: CFUUID!, _ plugIn: CFPlugIn!, _ functionName: CFString!) -> Bool { symbol(functionName).map { CFPlugInRegisterFactoryFunction(factoryUUID, unsafeBitCast($0, to: CFPlugInFactoryFunction.self)) } ?? false }
public func CFPlugInUnregisterFactory(_ factoryUUID: CFUUID!) -> Bool { Makers.lock.withLock { Makers.all.removeValue(forKey: factoryUUID) != nil } }
public func CFPlugInRegisterPlugInType(_ factoryUUID: CFUUID!, _ typeUUID: CFUUID!) -> Bool { Makers.lock.withLock { if Makers.all[factoryUUID] == nil { return false }; Makers.kinds[typeUUID, default: []].append(factoryUUID); return true } }
public func CFPlugInUnregisterPlugInType(_ factoryUUID: CFUUID!, _ typeUUID: CFUUID!) -> Bool { Makers.lock.withLock { guard let i = Makers.kinds[typeUUID]?.firstIndex(of: factoryUUID) else { return false }; Makers.kinds[typeUUID]!.remove(at: i); return true } }
public func CFPlugInFindFactoriesForPlugInType(_ typeUUID: CFUUID!) -> CFArray! { NSArray(array: Makers.lock.withLock { Makers.kinds[typeUUID] ?? [] }) }
public func CFPlugInFindFactoriesForPlugInTypeInPlugIn(_ typeUUID: CFUUID!, _ plugIn: CFPlugIn!) -> CFArray! { NSArray() }
public func CFPlugInInstanceCreate(_ allocator: CFAllocator!, _ factoryUUID: CFUUID!, _ typeUUID: CFUUID!) -> UnsafeMutableRawPointer! { Makers.lock.withLock { Makers.kinds[typeUUID]?.contains(factoryUUID) == true ? Makers.all[factoryUUID] : nil }.flatMap { $0(allocator, typeUUID) } }
/// Only for who unloads a plug-in that has none left
public func CFPlugInAddInstanceForFactory(_ factoryID: CFUUID!) {}
public func CFPlugInRemoveInstanceForFactory(_ factoryID: CFUUID!) {}

// MARK: Preferences

public typealias CFPropertyList = CFTypeRef
public let kCFPreferencesAnyApplication: CFString = "kCFPreferencesAnyApplication" as CFString, kCFPreferencesCurrentApplication: CFString = "kCFPreferencesCurrentApplication" as CFString
public let kCFPreferencesAnyHost: CFString = "kCFPreferencesAnyHost" as CFString, kCFPreferencesCurrentHost: CFString = "kCFPreferencesCurrentHost" as CFString
public let kCFPreferencesAnyUser: CFString = "kCFPreferencesAnyUser" as CFString, kCFPreferencesCurrentUser: CFString = "kCFPreferencesCurrentUser" as CFString
private func kept(_ app: CFString) -> UserDefaults? { app == kCFPreferencesCurrentApplication || app as String == Bundle.main.bundleIdentifier ? .standard : UserDefaults(suiteName: app == kCFPreferencesAnyApplication ? UserDefaults.globalDomain : app as String) }
private func name(_ app: CFString) -> String { app == kCFPreferencesCurrentApplication ? Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName : app == kCFPreferencesAnyApplication ? UserDefaults.globalDomain : app as String }
public func CFPreferencesCopyAppValue(_ key: CFString, _ applicationID: CFString) -> CFPropertyList? { kept(applicationID)?.object(forKey: key as String) as CFPropertyList? }
public func CFPreferencesSetAppValue(_ key: CFString, _ value: CFPropertyList?, _ applicationID: CFString) { kept(applicationID)?.set(value, forKey: key as String) }
public func CFPreferencesAppSynchronize(_ applicationID: CFString) -> Bool { kept(applicationID)?.synchronize() ?? false }
public func CFPreferencesAppValueIsForced(_ key: CFString, _ applicationID: CFString) -> Bool { false }
public func CFPreferencesGetAppIntegerValue(_ key: CFString, _ applicationID: CFString, _ keyExistsAndHasValidFormat: UnsafeMutablePointer<DarwinBoolean>?) -> CFIndex {
    let n: Int? = switch CFPreferencesCopyAppValue(key, applicationID) {
    case let n as NSNumber: n.intValue
    case let s as String: Int(s)
    default: nil
    }
    keyExistsAndHasValidFormat?.pointee = DarwinBoolean(n != nil)
    return n ?? 0
}
public func CFPreferencesGetAppBooleanValue(_ key: CFString, _ applicationID: CFString, _ keyExistsAndHasValidFormat: UnsafeMutablePointer<DarwinBoolean>?) -> Bool {
    let yes: Bool? = switch CFPreferencesCopyAppValue(key, applicationID) {
    case let n as NSNumber: n.boolValue
    case let s as String: ["yes", "true"].contains(s.lowercased()) ? true : ["no", "false"].contains(s.lowercased()) ? false : nil
    default: nil
    }
    keyExistsAndHasValidFormat?.pointee = DarwinBoolean(yes != nil)
    return yes ?? false
}
public func CFPreferencesAddSuitePreferencesToApp(_ applicationID: CFString, _ suiteID: CFString) { kept(applicationID)?.addSuite(named: suiteID as String) }
public func CFPreferencesRemoveSuitePreferencesFromApp(_ applicationID: CFString, _ suiteID: CFString) { kept(applicationID)?.removeSuite(named: suiteID as String) }
// Those that name a user and a machine see what that one place has, and nothing of where else one would look.
private func place(_ app: CFString, _ user: CFString, _ host: CFString) -> [String: Any] { user == kCFPreferencesCurrentUser && host == kCFPreferencesAnyHost ? UserDefaults.standard.persistentDomain(forName: name(app)) ?? [:] : [:] }
public func CFPreferencesCopyValue(_ key: CFString, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> CFPropertyList? { place(applicationID, userName, hostName)[key as String] as CFPropertyList? }
public func CFPreferencesCopyKeyList(_ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> CFArray? { let all = place(applicationID, userName, hostName); return all.isEmpty ? nil : Array(all.keys) as CFArray }
public func CFPreferencesCopyMultiple(_ keysToFetch: CFArray?, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> CFDictionary { let all = place(applicationID, userName, hostName), keys = keysToFetch as? [String]; return (keys.map { k in all.filter { k.contains($0.key) } } ?? all) as CFDictionary }
public func CFPreferencesSetValue(_ key: CFString, _ value: CFPropertyList?, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) {
    if userName != kCFPreferencesCurrentUser || hostName != kCFPreferencesAnyHost { unready("preferences of another user or of this phone alone") }
    kept(applicationID)?.set(value, forKey: key as String)
}
public func CFPreferencesSetMultiple(_ keysToSet: CFDictionary?, _ keysToRemove: CFArray?, _ applicationID: CFString, _ userName: CFString, _ hostName: CFString) {
    for k in keysToRemove as? [String] ?? [] { CFPreferencesSetValue(k as CFString, nil, applicationID, userName, hostName) }
    for (k, v) in keysToSet as? [String: Any] ?? [:] { CFPreferencesSetValue(k as CFString, v as CFPropertyList, applicationID, userName, hostName) }
}
public func CFPreferencesSynchronize(_ applicationID: CFString, _ userName: CFString, _ hostName: CFString) -> Bool { CFPreferencesAppSynchronize(applicationID) }

// MARK: Property lists

public enum CFPropertyListFormat: CFIndex, Sendable { case openStepFormat = 1, xmlFormat_v1_0 = 100, binaryFormat_v1_0 = 200; fileprivate var own: PropertyListSerialization.PropertyListFormat { PropertyListSerialization.PropertyListFormat(rawValue: UInt(rawValue))! } }
public struct CFPropertyListMutabilityOptions: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let mutableContainers = Self(rawValue: 1), mutableContainersAndLeaves = Self(rawValue: 2) }
public var kCFPropertyListReadCorruptError: CFIndex { 3840 }
public var kCFPropertyListReadUnknownVersionError: CFIndex { 3841 }
public var kCFPropertyListReadStreamError: CFIndex { 3842 }
public var kCFPropertyListWriteStreamError: CFIndex { 3851 }
private func listed(_ d: Data, _ options: CFOptionFlags, _ format: UnsafeMutablePointer<CFPropertyListFormat>?, _ error: _CFErrorPlace?) -> Unmanaged<CFPropertyList>? {
    var f = PropertyListSerialization.PropertyListFormat.xml
    guard let x = _told(error, { try PropertyListSerialization.propertyList(from: d, options: PropertyListSerialization.MutabilityOptions(rawValue: options), format: &f) }) else { return nil }
    format?.pointee = CFPropertyListFormat(rawValue: CFIndex(f.rawValue))!
    return .passRetained(x as AnyObject)
}
public func CFPropertyListCreateWithData(_ allocator: CFAllocator!, _ data: CFData!, _ options: CFOptionFlags, _ format: UnsafeMutablePointer<CFPropertyListFormat>!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFPropertyList>! { listed(data as Data, options, format, error) }
/// No length is all of it.
public func CFPropertyListCreateWithStream(_ allocator: CFAllocator!, _ stream: CFReadStream!, _ streamLength: CFIndex, _ options: CFOptionFlags, _ format: UnsafeMutablePointer<CFPropertyListFormat>!, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFPropertyList>! {
    var all = Data(), piece = [UInt8](repeating: 0, count: 65536)
    while streamLength == 0 || all.count < streamLength {
        let n = stream.read(&piece, maxLength: streamLength == 0 ? piece.count : min(piece.count, streamLength - all.count))
        if n < 0 { error?.pointee = .passRetained(CocoaError(.propertyListReadStream) as NSError); return nil }
        if n == 0 { break }
        all.append(contentsOf: piece[..<n])
    }
    return listed(all, options, format, error)
}
public func CFPropertyListCreateData(_ allocator: CFAllocator!, _ propertyList: CFPropertyList!, _ format: CFPropertyListFormat, _ options: CFOptionFlags, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<CFData>! { _told(error) { try PropertyListSerialization.data(fromPropertyList: propertyList!, format: format.own, options: 0) }.map { .passRetained($0 as CFData) } }
public func CFPropertyListWrite(_ propertyList: CFPropertyList!, _ stream: CFWriteStream!, _ format: CFPropertyListFormat, _ options: CFOptionFlags, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> CFIndex {
    guard let d = _told(error, { try PropertyListSerialization.data(fromPropertyList: propertyList!, format: format.own, options: 0) }) else { return 0 }
    let all = Array(d)
    var at = 0
    while at < all.count {
        let n = all.withUnsafeBufferPointer { stream.write($0.baseAddress! + at, maxLength: all.count - at) }
        if n <= 0 { error?.pointee = .passRetained(CocoaError(.propertyListWriteStream) as NSError); return 0 }
        at += n
    }
    return at
}
public func CFPropertyListIsValid(_ plist: CFPropertyList!, _ format: CFPropertyListFormat) -> Bool { PropertyListSerialization.propertyList(plist!, isValidFor: format.own) }
public func CFPropertyListCreateDeepCopy(_ allocator: CFAllocator!, _ propertyList: CFPropertyList!, _ mutabilityOption: CFOptionFlags) -> CFPropertyList! {
    func copy(_ x: Any) -> Any? {
        switch x {
        case let d as NSDictionary:
            let out = NSMutableDictionary()
            for (k, v) in d { guard let k = k as? String, let v = copy(v) else { return nil }; out[k] = v }
            return mutabilityOption == 0 ? out.copy() : out
        case let a as NSArray:
            let out = NSMutableArray()
            for v in a { guard let v = copy(v) else { return nil }; out.add(v) }
            return mutabilityOption == 0 ? out.copy() : out
        case let s as NSString: return mutabilityOption & 2 != 0 ? s.mutableCopy() : s.copy()
        case let d as NSData: return mutabilityOption & 2 != 0 ? d.mutableCopy() : d.copy()
        case is NSNumber, is NSDate: return x
        default: return nil
        }
    }
    return copy(propertyList!) as CFPropertyList?
}

// MARK: Who may do what with a file

public struct CFFileSecurityClearOptions: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let owner = Self(rawValue: 1), group = Self(rawValue: 2), mode = Self(rawValue: 4), ownerUUID = Self(rawValue: 8), groupUUID = Self(rawValue: 16), accessControlList = Self(rawValue: 32)
}
public typealias acl_t = OpaquePointer
/// `NSFileSecurity` by another name
public final class CFFileSecurity: NSObject, _CFKind, @unchecked Sendable {
    fileprivate var owner: uid_t?, group: gid_t?, mode: mode_t?, ownerID: CFUUID?, groupID: CFUUID?
    public var _cfType: CFTypeID { CFFileSecurityGetTypeID() }
}
private func put<T>(_ x: T?, _ p: UnsafeMutablePointer<T>?) -> Bool { if let x { p?.pointee = x; return true }; return false }
public func CFFileSecurityCreate(_ allocator: CFAllocator!) -> CFFileSecurity! { CFFileSecurity() }
public func CFFileSecurityCreateCopy(_ allocator: CFAllocator!, _ fileSec: CFFileSecurity!) -> CFFileSecurity! { let f = CFFileSecurity(); (f.owner, f.group, f.mode, f.ownerID, f.groupID) = (fileSec.owner, fileSec.group, fileSec.mode, fileSec.ownerID, fileSec.groupID); return f }
public func CFFileSecurityGetOwner(_ fileSec: CFFileSecurity!, _ owner: UnsafeMutablePointer<uid_t>!) -> Bool { put(fileSec.owner, owner) }
public func CFFileSecuritySetOwner(_ fileSec: CFFileSecurity!, _ owner: uid_t) -> Bool { fileSec.owner = owner; return true }
public func CFFileSecurityGetGroup(_ fileSec: CFFileSecurity!, _ group: UnsafeMutablePointer<gid_t>!) -> Bool { put(fileSec.group, group) }
public func CFFileSecuritySetGroup(_ fileSec: CFFileSecurity!, _ group: gid_t) -> Bool { fileSec.group = group; return true }
public func CFFileSecurityGetMode(_ fileSec: CFFileSecurity!, _ mode: UnsafeMutablePointer<mode_t>!) -> Bool { put(fileSec.mode, mode) }
public func CFFileSecuritySetMode(_ fileSec: CFFileSecurity!, _ mode: mode_t) -> Bool { fileSec.mode = mode; return true }
public func CFFileSecurityCopyOwnerUUID(_ fileSec: CFFileSecurity!, _ ownerUUID: UnsafeMutablePointer<Unmanaged<CFUUID>?>!) -> Bool { fileSec.ownerID.map { ownerUUID.pointee = .passRetained($0); return true } ?? false }
public func CFFileSecuritySetOwnerUUID(_ fileSec: CFFileSecurity!, _ ownerUUID: CFUUID!) -> Bool { fileSec.ownerID = ownerUUID; return true }
public func CFFileSecurityCopyGroupUUID(_ fileSec: CFFileSecurity!, _ groupUUID: UnsafeMutablePointer<Unmanaged<CFUUID>?>!) -> Bool { fileSec.groupID.map { groupUUID.pointee = .passRetained($0); return true } ?? false }
public func CFFileSecuritySetGroupUUID(_ fileSec: CFFileSecurity!, _ groupUUID: CFUUID!) -> Bool { fileSec.groupID = groupUUID; return true }
public func CFFileSecurityCopyAccessControlList(_ fileSec: CFFileSecurity!, _ accessControlList: UnsafeMutablePointer<acl_t?>!) -> Bool { false }
public func CFFileSecuritySetAccessControlList(_ fileSec: CFFileSecurity!, _ accessControlList: acl_t!) -> Bool { unready("a file's list of who may do what (acl_t)") }
public func CFFileSecurityClearProperties(_ fileSec: CFFileSecurity!, _ clearPropertyMask: CFFileSecurityClearOptions) -> Bool {
    if clearPropertyMask.contains(.owner) { fileSec.owner = nil }
    if clearPropertyMask.contains(.group) { fileSec.group = nil }
    if clearPropertyMask.contains(.mode) { fileSec.mode = nil }
    if clearPropertyMask.contains(.ownerUUID) { fileSec.ownerID = nil }
    if clearPropertyMask.contains(.groupUUID) { fileSec.groupID = nil }
    return true
}

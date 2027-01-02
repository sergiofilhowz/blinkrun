// Errors, and what they say to who reads them.

public protocol LocalizedError: Error {
    var errorDescription: String? { get }
    var failureReason: String? { get }
    var recoverySuggestion: String? { get }
    var helpAnchor: String? { get }
}
extension LocalizedError {
    public var errorDescription: String? { nil }
    public var failureReason: String? { nil }
    public var recoverySuggestion: String? { nil }
    public var helpAnchor: String? { nil }
}
public protocol RecoverableError: Error {
    var recoveryOptions: [String] { get }
    func attemptRecovery(optionIndex: Int, resultHandler: @escaping (Bool) -> Void)
    func attemptRecovery(optionIndex: Int) -> Bool
}
extension RecoverableError {
    public func attemptRecovery(optionIndex: Int, resultHandler: @escaping (Bool) -> Void) { resultHandler(attemptRecovery(optionIndex: optionIndex)) }
}
public protocol CustomNSError: Error {
    static var errorDomain: String { get }
    var errorCode: Int { get }
    var errorUserInfo: [String: Any] { get }
}
extension CustomNSError {
    public static var errorDomain: String { String(reflecting: self) }
    public var errorCode: Int { _errorCode(self) }
    public var errorUserInfo: [String: Any] { [:] }
}
extension CustomNSError where Self: RawRepresentable, RawValue: FixedWidthInteger {
    public var errorCode: Int { Int(truncatingIfNeeded: rawValue) }
}
extension Error where Self: CustomNSError {
    public var _domain: String { Self.errorDomain }
    public var _code: Int { errorCode }
}
extension Error {
    public var localizedDescription: String { (self as? any LocalizedError)?.errorDescription ?? _convertErrorToNSError(self).localizedDescription }
}

/// `error as NSError` calls it.
public func _convertErrorToNSError(_ error: any Error) -> NSError {
    if let own = error as? any _OwnError { return own._own }
    if let one = error as? any _BridgedNSError { return one._nsError }
    if let own = error as? any CustomNSError { return NSError(of: error, type(of: own).errorDomain, own.errorCode, own.errorUserInfo) }
    // What a coder couldn't read or write says where.
    var at: ([any CodingKey], String, (any Error)?)?
    if let e = error as? DecodingError {
        switch e { case let .typeMismatch(_, c), let .valueNotFound(_, c), let .keyNotFound(_, c), let .dataCorrupted(c): at = (c.codingPath, c.debugDescription, c.underlyingError); @unknown default: break }
    } else if let e = error as? EncodingError, case let .invalidValue(_, c) = e { at = (c.codingPath, c.debugDescription, c.underlyingError) }
    var info: [String: Any] = [:]
    if let at { info = ["NSCodingPath": at.0, NSDebugDescriptionErrorKey: at.1]; if let e = at.2 { info[NSUnderlyingErrorKey] = _convertErrorToNSError(e) } }
    return NSError(of: error, error._domain, error._code, info)
}
/// And the other way.
public func _convertNSErrorToError(_ error: NSError?) -> any Error {
    guard let error else { return NSError(domain: "Foundation._GenericObjCError", code: 0) }
    if let origin = error.origin { return origin }
    // Of its type by itself it would be asked for here once more.
    let same: any Error & NSObjectProtocol = error
    return same
}
/// The Swift error that an object stands for, if it is a `T`
public func _originOfNSError<T>(_ error: AnyObject) -> T? { (error as? NSError)?.origin as? T }

open class NSError: NSObject, NSCopying, NSSecureCoding, Error, @unchecked Sendable {
    public let domain: String, code: Int
    let info: [String: Any]
    /// The Swift error that this one stands for.
    let origin: (any Error)?

    public init(domain: String, code: Int, userInfo: [String: Any]? = nil) { (self.domain, self.code, info, origin) = (domain, code, userInfo ?? [:], nil) }
    init(of error: any Error, _ domain: String, _ code: Int, _ info: [String: Any]) { (self.domain, self.code, self.info, origin) = (domain, code, info, error) }
    public required init?(coder: NSCoder) {
        guard let domain = coder.decodeObject(forKey: "NSDomain") as? String else { return nil }
        (self.domain, code, info, origin) = (domain, coder.decodeInteger(forKey: "NSCode"), coder.decodeObject(forKey: "NSUserInfo") as? [String: Any] ?? [:], nil)
    }
    public func encode(with coder: NSCoder) { coder.encode(domain, forKey: "NSDomain"); coder.encode(code, forKey: "NSCode"); coder.encode(info, forKey: "NSUserInfo") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }

    public var _domain: String { domain }
    public var _code: Int { code }
    public var _userInfo: AnyObject? { nil }
    open var userInfo: [String: Any] { info }

    nonisolated(unsafe) private static var providers: [String: @Sendable (any Error, String) -> Any?] = [:]
    public class func setUserInfoValueProvider(forDomain domain: String, provider: (@Sendable (any Error, String) -> Any?)?) { providers[domain] = provider }
    public class func userInfoValueProvider(forDomain domain: String) -> (@Sendable (any Error, String) -> Any?)? { providers[domain] }
    private func value(_ key: String) -> Any? { info[key] ?? NSError.providers[domain]?(self, key) }
    private var spoken: (any LocalizedError)? { origin as? any LocalizedError }

    open var localizedDescription: String {
        if let said = value(NSLocalizedDescriptionKey) as? String ?? spoken?.errorDescription { return said }
        let reason = value(NSLocalizedFailureReasonErrorKey) as? String ?? (origin == nil ? nil : spoken?.failureReason)
        if let failure = value(NSLocalizedFailureErrorKey) as? String { return (reason ?? ownReason).map { "\(failure) \($0)" } ?? failure }
        if let said = ownDescription { return said }
        if let reason = reason ?? (domain == NSPOSIXErrorDomain ? ownReason : nil) { return "The operation couldn’t be completed. \(reason)" }
        if domain == NSPOSIXErrorDomain { return "The operation couldn’t be completed. (POSIX error \(code) - Unknown error: \(code))" }
        let from = domain == NSCocoaErrorDomain ? "Cocoa" : domain == NSOSStatusErrorDomain ? "OSStatus" : domain == NSMachErrorDomain ? "Mach" : domain
        // What the makers of the error said of it, who didn't say it for everybody
        return "The operation couldn’t be completed. (\(from) error \(code)\((info["NSDescription"] as? String).map { " - " + $0 } ?? "."))"
    }
    open var localizedFailureReason: String? { value(NSLocalizedFailureReasonErrorKey) as? String ?? spoken?.failureReason ?? ownReason }
    open var localizedRecoverySuggestion: String? { value(NSLocalizedRecoverySuggestionErrorKey) as? String ?? spoken?.recoverySuggestion ?? ownSuggestion }
    open var localizedRecoveryOptions: [String]? { value(NSLocalizedRecoveryOptionsErrorKey) as? [String] ?? (origin as? any RecoverableError)?.recoveryOptions }
    open var recoveryAttempter: Any? { value(NSRecoveryAttempterErrorKey) ?? (origin as? any RecoverableError).map { _Recovery($0) } }
    open var helpAnchor: String? { value(NSHelpAnchorErrorKey) as? String ?? spoken?.helpAnchor }
    open var underlyingErrors: [any Error] {
        // Core Data keeps its several ones under a key of its own.
        (info[NSMultipleUnderlyingErrorsKey] as? [any Error] ?? info["NSDetailedErrors"] as? [any Error] ?? []) + ((info[NSUnderlyingErrorKey] as? any Error).map { [$0] } ?? [])
    }

    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? NSError else { return false }
        return other === self || domain == other.domain && code == other.code && NSDictionary(info).isEqual(NSDictionary(other.info))
    }
    open override var hash: Int { domain.hashValue ^ code }

    open override var description: String {
        if let origin { return String(reflecting: origin) }
        let said = info[NSDebugDescriptionErrorKey] as? String ?? info[NSLocalizedDescriptionKey] as? String ?? info["NSDescription"] as? String ?? value(NSLocalizedFailureReasonErrorKey) as? String ?? ownDescription ?? (domain == NSPOSIXErrorDomain ? ownReason : domain == NSOSStatusErrorDomain && code == -43 ? "fnfErr: File not found" : nil)
        var all = "Error Domain=\(domain) Code=\(code) \"\(said ?? "(null)")\""
        if !info.isEmpty { all += " UserInfo={" + NSError.inOrder(info).map { "\($0)=\(NSError.said($1))" }.joined(separator: ", ") + "}" }
        return all
    }
    /// Apple's order is that of a hash table. This one is as theirs mostly comes out.
    private static func inOrder(_ info: [String: Any]) -> [(String, Any)] {
        let last = ["NSSourceFilePathErrorKey", "NSUserStringVariant", "NSDestinationFilePath", NSFilePathErrorKey, NSURLErrorKey, NSUnderlyingErrorKey, NSLocalizedDescriptionKey]
        return info.keys.filter { !last.contains($0) }.sorted().map { ($0, info[$0]!) } + last.compactMap { k in info[k].map { (k, $0) } }
    }
    private static func said(_ value: Any) -> String {
        if let error = value as? any Error {
            let error = _convertErrorToNSError(error)
            return "0x\(String(UInt(bitPattern: ObjectIdentifier(error)), radix: 16)) {\(error.description)}"
        }
        return boxed(value)?.description ?? "\(value)"
    }

    // MARK: What the system's own domains say

    private var ownDescription: String? {
        guard domain == NSCocoaErrorDomain else { return nil }
        guard code == 4 || code >= 255 else { return nil }
        let path = info[NSFilePathErrorKey] as? String ?? (info[NSURLErrorKey] as? URL).flatMap { $0.isFileURL || !$0.isOpaque && !["", "/"].contains($0.path) ? $0.path : nil }
        let name = path.map { Paths.last($0) }, folder = path.map { Paths.last(Paths.parent($0)) }
        let to = (info["NSDestinationFilePath"] as? String).map { Paths.last(Paths.parent($0)) } ?? folder ?? ""
        if code == 261 || code == 517, let e = info[NSStringEncodingErrorKey] as? NSNumber { return "The file \(name.map { "“\($0)” " } ?? "")couldn’t be \(code == 261 ? "opened" : "saved") using text encoding \(String.localizedName(of: String.Encoding(rawValue: e.uintValue)))." }
        if let name {
            let how = info["NSUserStringVariant"] as? [String] ?? (info["NSUserStringVariant"] as? String).map { [$0] } ?? []
            let done = how.contains("Copy") ? "copied" : how.contains("Move") ? "moved" : how.contains("Link") ? "linked" : nil
            switch (code, done) {
            case (4, "moved"?): return "“\(name)” couldn’t be moved to “\(to)” because either the former doesn’t exist, or the folder containing the latter doesn’t exist."
            case (512, let done?): return "“\(name)” couldn’t be \(done) to “\(to)”."
            case (513, let done?): return "“\(name)” couldn’t be \(done) because you don’t have permission to access “\(to)”."
            case (516, let done?): return "“\(name)” couldn’t be \(done) to “\(to)” because an item with the same name already exists."
            case (640, let done?): return "“\(name)” couldn’t be \(done) to “\(to)” because there isn’t enough space."
            case (4, _) where how.contains("Remove"), (512, _) where how.contains("Remove"): return "“\(name)” couldn’t be removed."
            case (513, _) where how.contains("Remove"): return "“\(name)” couldn’t be removed because you don’t have permission to access it."
            case (4, _) where how.contains("Folder"), (260, _) where how.contains("Folder"): return "The folder “\(name)” doesn’t exist."
            default: break
            }
        }
        if code == 518, info[NSFilePathErrorKey] != nil, let name, let url = info[NSURLErrorKey] as? URL { return "The file “\(name)” couldn’t be saved because URL type \(url.scheme ?? "") isn’t supported." }
        if code == 2048, let value = info["NSInvalidValue"] { return "The value “\(value)” is invalid." }
        guard let line = ownLine else { return nil }
        guard let name, !line[2].isEmpty else { return String(line[1]) }
        return line[2].replacingOccurrences(of: "%N", with: name).replacingOccurrences(of: "%F", with: folder ?? "")
    }
    private var ownReason: String? {
        if domain == NSPOSIXErrorDomain { return posixText(code) }
        guard domain == NSCocoaErrorDomain else { return nil }
        switch code {
        case 4 where (info["NSUserStringVariant"] as? [String])?.contains("Folder") == true, 260 where (info["NSUserStringVariant"] as? [String])?.contains("Folder") == true: return "The folder doesn’t exist."
        case 516: if let p = info[NSFilePathErrorKey] as? String { return "A file with the name “\(Paths.last(p))” already exists." }
        case 2048: return ownDescription
        default: break
        }
        return ownLine.flatMap { $0.count > 3 && !$0[3].isEmpty ? String($0[3]) : nil }
    }
    private var ownSuggestion: String? {
        guard domain == NSCocoaErrorDomain else { return nil }
        return ownLine.flatMap { $0.count > 4 ? String($0[4]) : nil }
    }
    private var ownLine: [Substring]? {
        let mark = "\(code)|"
        return NSError.cocoaTexts.split(separator: "\n").first { $0.hasPrefix(mark) }?.split(separator: "|", omittingEmptySubsequences: false)
    }
    /// The code, what is said without a file and with one (%N is its name and %F that of its folder), the reason, and what to do.
    private static let cocoaTexts = """
        4|The file doesn’t exist.|The file “%N” doesn’t exist.|The file doesn’t exist.
        255|The file couldn’t be locked.|The file “%N” couldn’t be locked.|The file couldn’t be locked.|The file might already be locked, or you may not have permission to lock it.
        256|The file couldn’t be opened.|The file “%N” couldn’t be opened.
        257|The file couldn’t be opened because you don’t have permission to view it.|The file “%N” couldn’t be opened because you don’t have permission to view it.|You don’t have permission.|To view or change permissions, select the item in the Finder and choose File > Get Info.
        258|The file name is invalid.|The item couldn’t be opened because the file name “%N” is invalid.|The file name is invalid.
        259|The file couldn’t be opened because it isn’t in the correct format.|The file “%N” couldn’t be opened because it isn’t in the correct format.|The file isn’t in the correct format.|The file might be corrupted, truncated, or in an unexpected format.
        260|The file couldn’t be opened because it doesn’t exist.|The file “%N” couldn’t be opened because there is no such file.|The file doesn’t exist.
        261|The file couldn’t be opened using the specified text encoding.||The specified text encoding isn’t applicable.|The file may have been saved using a different text encoding, or it may not be a text file.
        262|The file couldn’t be opened because the specified URL type isn’t supported.||The specified URL type isn’t supported.
        263|The item couldn’t be opened because it is too large.|The item “%N” couldn’t be opened because it is too large.|The item is too large.
        264|The file couldn’t be opened because the text encoding of the contents couldn’t be determined.|The file “%N” couldn’t be opened because the text encoding of its contents can’t be determined.|The text encoding of the contents couldn’t be determined.|You may be able to open the file by specifying a text encoding.
        512|The file couldn’t be saved.|The file “%N” couldn’t be saved in the folder “%F”.
        513|The file couldn’t be saved because you don’t have permission.|You don’t have permission to save the file “%N” in the folder “%F”.|You don’t have permission.|To view or change permissions, select the item in the Finder and choose File > Get Info.
        514|The item couldn’t be saved because the file name is invalid.|The item couldn’t be saved because the file name “%N” is invalid.|The file name is invalid.
        516|The file couldn’t be saved because a file with the same name already exists.|The file “%N” couldn’t be saved in the folder “%F” because a file with the same name already exists.|A file with the same name already exists.|To save the file, either provide a different name, or move aside or delete the existing file, and try again.
        517|The file couldn’t be saved using the specified text encoding.||The specified text encoding isn’t applicable.|If possible, select a different text encoding.
        518|The file couldn’t be saved because the specified URL type isn’t supported.||The specified URL type isn’t supported.
        640|The file couldn’t be saved because there isn’t enough space.|You can’t save the file “%N” because there isn’t enough space.|There isn’t enough space.|Remove some files from the volume, and then try again.
        642|The file couldn’t be saved because the volume is read only.|You can’t save the file “%N” because the volume is read only.|The volume is read only.|Try saving the file to another volume.
        768|The disk could not be ejected because it is in use.|
        769|The disk could not be ejected.|
        1024|The value is invalid.||The value is invalid.|Please provide a valid value.
        1550|%{PROPERTY}@ is not valid.|
        1551|One or more constraints were violated.|
        1560|Multiple validation errors occurred.|
        1570|%{PROPERTY}@ is a required value.|
        1580|Too few items in %{PROPERTY}@.|
        1590|Too many items in %{PROPERTY}@.|
        1600|Items cannot be deleted from %{PROPERTY}@.|
        1610|%{PROPERTY}@ is too large.|
        1620|%{PROPERTY}@ is too small.|
        1630|%{PROPERTY}@ is too late.|
        1640|%{PROPERTY}@ is too soon.|
        1650|%{PROPERTY}@ is invalid.|
        1660|%{PROPERTY}@ is too long.|
        1670|%{PROPERTY}@ is too short.|
        1680|%{PROPERTY}@ is invalid.|
        2048|The value is invalid.||The value is invalid.|Please provide a valid value.
        3072|The operation was cancelled.||The operation was cancelled.
        3328|The requested operation couldn’t be completed because the feature is not supported.||The requested operation is not supported.
        3840|The data couldn’t be read because it isn’t in the correct format.||The data is not in the correct format.
        3841|The data couldn’t be read because it is in a format that this application doesn’t understand.||The data is in a format that this application doesn’t understand.
        3842|The data couldn’t be read because of an error in the source of the data.||An error occurred in the source of the data.
        3851|The data couldn’t be written because of an error in the destination for the data.||An error occurred in the destination for the data.
        3852|The data couldn’t be written because of an error in the content of the data.||An error occurred in the content of the data.
        4097|Couldn’t communicate with a helper application.|||Try your operation again. If that fails, quit and relaunch the application and try again.
        4099|Couldn’t communicate with a helper application.|||Try your operation again. If that fails, quit and relaunch the application and try again.
        4101|Couldn’t communicate with a helper application.|||Try your operation again. If that fails, quit and relaunch the application and try again.
        4102|Couldn’t communicate with a helper application.|
        4353|Couldn’t retrieve the contents of the file because it is not available on iCloud yet.|Couldn’t retrieve the contents of “%N” because it is not available on iCloud yet.|The file is not available on iCloud yet.|Please wait for the device which created this document to upload it to iCloud.
        4354|Couldn’t upload the file to iCloud because there isn’t enough space in your account.|Couldn’t upload “%N” to iCloud because there isn’t enough space in your account.|There isn’t enough space in your account.|Please visit iCloud settings to make more space available on your account.
        4355|Couldn’t access your iCloud account. The iCloud servers might be unreachable or your settings might be incorrect.||The iCloud servers might be unreachable or your settings might be incorrect.|Please check your network and your iCloud settings.
        4608|Handoff couldn’t be completed.|
        4609|Handoff couldn’t be completed because the network is not available.|||Please enable network connectivity and try again.
        4610|Handoff couldn’t be completed because the application on your other device did not respond in time.|
        4611|Handoff couldn’t be completed because the application on your other device sent too much information.|
        4864|The data couldn’t be read because it isn’t in the correct format.||The data isn’t in the correct format.
        4865|The data couldn’t be read because it is missing.||The data is missing.
        4866|The data couldn’t be written because it isn’t in the correct format.||The data isn’t in the correct format.
        4992|The requested application data could not be downloaded because there is not enough storage on the device.||There isn’t enough storage on the device.|Remove some data or applications from your device and try again.
        4993|The requested application data will exceed the size limit allowed for this application.|
        4994|The requested application data doesn’t exist.|
        4995|The App Store is temporarily unavailable.|||Try again later.
        5120|Your invitation couldn’t be sent.|||There may be a problem with the server. Please try again later.
        5121|Your invitation couldn’t be sent.|||You don’t have enough iCloud storage to share this. Upgrade your storage plan, or delete other items from iCloud.
        5122|You’ve reached the maximum number of invites.|||New invitations can’t be sent. Reduce the number of people you’re inviting or have previously invited, then try again.
        5123|Your invitation couldn’t be sent.|||Changes were made on another device. Please try again.
        5124|Your invitation couldn’t be sent.|||You don’t have permission to share this.
        5375|Sorry, your invitation couldn’t be sent.|
        132000|Could not acquire a lock in a managed object context.|
        132010|Could not acquire a lock in a managed persistent store coordinator.|
        133000|Attempt to access an object not found in store.|
        133010|Cannot save objects with references outside of their own stores.|
        133020|Could not merge changes.|
        134000|Failed to save. Unknown store type, format, or version.|
        134010|The store type is inconsistent with the data format.|
        134020|The model configuration used to open the store is incompatible with the one that was used to create the store.|
        134030|An error occurred while saving.|
        134040|Save operation could not be completed.|
        134060|A Core Data error occurred.|
        134070|An error occurred in the persistent store.|
        134080|An error occurred while opening the persistent store.|
        134090|A timeout error occurred while connecting to the persistent store.|
        134100|The managed object model version used to open the persistent store is incompatible with the one that was used to create the persistent store.|
        134110|An error occurred during persistent store migration.|
        134120|Persistent store migration was cancelled before completion.|
        134130|Persistent store migration failed, missing source managed object model.|
        134140|Persistent store migration failed, missing mapping model.|
        134150|Persistent store migration failed, there was a problem with the source persistent store.|
        134160|Persistent store migration failed, there was a problem with the destination persistent store.|
        134170|Persistent store migration failed while processing entity migration policy.|
        134180|An SQLite error occurred.|
        """
}
public typealias NSErrorPointer = AutoreleasingUnsafeMutablePointer<NSError?>?

// MARK: The errors that Swift has a type for

public protocol _BridgedNSError: Error {
    var _nsError: NSError { get }
}
public protocol _ErrorCodeProtocol: Equatable {
    associatedtype _ErrorType: _BridgedStoredNSError where _ErrorType.Code == Self
}
public protocol _BridgedStoredNSError: _BridgedNSError, CustomNSError, Hashable, ObjectBridged where _ObjectiveCType == NSError {
    associatedtype Code: _ErrorCodeProtocol, RawRepresentable where Code.RawValue: FixedWidthInteger, Code._ErrorType == Self
    init(_nsError: NSError)
}
extension _ErrorCodeProtocol {
    /// For `catch CocoaError.fileNoSuchFile`.
    public static func ~= (code: Self, error: any Error) -> Bool { (error as? _ErrorType ?? _ErrorType(bridged: error))?.code == code }
}
extension _BridgedStoredNSError {
    public init(_ code: Code, userInfo: [String: Any] = [:]) { self.init(_nsError: NSError(domain: Self.errorDomain, code: Int(code.rawValue), userInfo: userInfo)) }
    /// From an NSError of the same domain.
    public func _bridgeToObjectiveC() -> NSError { _nsError }
    public static func from(_ o: NSError) -> Self? { o.domain == errorDomain ? Self(_nsError: o) : nil }
    public init?(bridged error: any Error) {
        guard let error = error as? NSError, error.domain == Self.errorDomain else { return nil }
        self.init(_nsError: error)
    }
    /// What takes its place as an `any Error`, as Apple's has it: what is caught prints as an NSError.
    public func _getEmbeddedNSError() -> AnyObject? { _nsError }
    public var code: Code { Code(rawValue: Code.RawValue(_nsError.code))! }
    public var errorCode: Int { _nsError.code }
    public var userInfo: [String: Any] { _nsError.userInfo }
    public var errorUserInfo: [String: Any] { _nsError.userInfo }
    public var localizedDescription: String { _nsError.localizedDescription }
    public static func == (a: Self, b: Self) -> Bool { a._nsError.isEqual(b._nsError) }
    public func hash(into h: inout Hasher) { h.combine(_nsError.hash) }
    public var hashValue: Int { _nsError.hash }
}

public struct CocoaError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NSCocoaErrorDomain }
    public var filePath: String? { userInfo[NSFilePathErrorKey] as? String }
    public var url: URL? { userInfo[NSURLErrorKey] as? URL }
    public var underlying: (any Error)? { userInfo[NSUnderlyingErrorKey] as? any Error }
    public var underlyingErrors: [any Error] { _nsError.underlyingErrors }
    public var stringEncoding: String.Encoding? { (userInfo[NSStringEncodingErrorKey] as? NSNumber).map { String.Encoding(rawValue: $0.uintValue) } }
    public var isFileError: Bool { code.rawValue <= 1023 }
    public var isExecutableError: Bool { (3584...3839).contains(code.rawValue) }
    public var isXPCConnectionError: Bool { (4096...4224).contains(code.rawValue) }
    public var isUbiquitousFileError: Bool { (4352...4607).contains(code.rawValue) }
    public var isUserActivityError: Bool { (4608...4863).contains(code.rawValue) }
    public var isFormattingError: Bool { (2048...2559).contains(code.rawValue) }
    public var isValidationError: Bool { (1024...2047).contains(code.rawValue) }
    public var isPropertyListError: Bool { (3840...4095).contains(code.rawValue) }
    public var isCoderError: Bool { (4864...4991).contains(code.rawValue) }
    public static func error(_ code: Code, userInfo: [AnyHashable: Any]? = nil, url: URL? = nil) -> any Error {
        var info: [String: Any] = [:]
        for (k, v) in userInfo ?? [:] { if let k = k as? String { info[k] = v } }
        if let url { info[NSURLErrorKey] = url }
        return CocoaError(code, userInfo: info)
    }

    /// Of an operation on a file: what the system said, and what Apple makes of it.
    static func file(_ errno: Int32, _ path: String, reading: Bool, how: String? = nil, to: String? = nil, folder: Bool = false) -> CocoaError {
        let code: Code
        switch errno {
        case 2: code = reading ? .fileReadNoSuchFile : .fileNoSuchFile
        case 1, 13: code = reading ? .fileReadNoPermission : .fileWriteNoPermission
        case 63: code = reading ? .fileReadInvalidFileName : .fileWriteInvalidFileName
        case 27 where reading: code = .fileReadTooLarge
        case 17 where !reading: code = .fileWriteFileExists
        case 28 where !reading, 69 where !reading: code = .fileWriteOutOfSpace
        case 30 where !reading: code = .fileWriteVolumeReadOnly
        default: code = reading ? .fileReadUnknown : .fileWriteUnknown
        }
        var info: [String: Any] = [NSFilePathErrorKey: path, NSURLErrorKey: URL(fileURLWithPath: path, isDirectory: folder), NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(errno))]
        if let how { info["NSUserStringVariant"] = [how] }
        if let to { info["NSDestinationFilePath"] = to; info["NSSourceFilePathErrorKey"] = path }
        return CocoaError(code, userInfo: info)
    }
}
public struct URLError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NSURLErrorDomain }
    public var failingURL: URL? { userInfo[NSURLErrorFailingURLErrorKey] as? URL }
    public var failureURLString: String? { userInfo[NSURLErrorFailingURLStringErrorKey] as? String }
    /// What the server showed of itself, where that is what went wrong
    public var failureURLPeerTrust: SecTrust? { userInfo[NSURLErrorFailingURLPeerTrustErrorKey] as? SecTrust }
    /// With these a download or an upload that broke off goes on where it was.
    public var downloadTaskResumeData: Data? { userInfo[NSURLSessionDownloadTaskResumeData] as? Data }
    public var uploadTaskResumeData: Data? { userInfo[NSURLSessionUploadTaskResumeData] as? Data }
    public enum BackgroundTaskCancelledReason: Int, Sendable { case userForceQuitApplication, backgroundUpdatesDisabled, insufficientSystemResources }
    public enum NetworkUnavailableReason: Int, Sendable { case cellular, expensive, constrained, ultraConstrained }
    public var backgroundTaskCancelledReason: BackgroundTaskCancelledReason? { (userInfo[NSURLErrorBackgroundTaskCancelledReasonKey] as? Int).flatMap(BackgroundTaskCancelledReason.init) }
    public var networkUnavailableReason: NetworkUnavailableReason? { (userInfo[NSURLErrorNetworkUnavailableReasonKey] as? Int).flatMap(NetworkUnavailableReason.init) }
}
public struct POSIXError: _BridgedStoredNSError, @unchecked Sendable {
    public typealias Code = POSIXErrorCode
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NSPOSIXErrorDomain }
}
/// One of C's: it prints without the name of its case.
extension POSIXErrorCode: _ErrorCodeProtocol, CustomStringConvertible, CustomDebugStringConvertible {
    public typealias _ErrorType = POSIXError
    public var description: String { "POSIXErrorCode" }
    public var debugDescription: String { "Darwin.POSIXErrorCode" }
}

/// Who is an `NSError` already: `as? NSError` is what asks for the function above.
protocol _OwnError { var _own: NSError { get } }
extension NSError: _OwnError { var _own: NSError { self } }

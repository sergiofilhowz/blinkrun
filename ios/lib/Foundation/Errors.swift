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
    public var errorCode: Int { (self as any Error)._code }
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
    if let own = error as? NSError { return own }
    if let one = error as? any _BridgedNSError { return one._nsError }
    if let own = error as? any CustomNSError { return NSError(of: error, type(of: own).errorDomain, own.errorCode, own.errorUserInfo) }
    return NSError(of: error, error._domain, error._code, [:])
}
/// And the other way.
public func _convertNSErrorToError(_ error: NSError?) -> any Error { error?.origin ?? error ?? NSError(domain: "Foundation._GenericObjCError", code: 0) }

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
        return "The operation couldn’t be completed. (\(from) error \(code).)"
    }
    open var localizedFailureReason: String? { value(NSLocalizedFailureReasonErrorKey) as? String ?? spoken?.failureReason ?? ownReason }
    open var localizedRecoverySuggestion: String? { value(NSLocalizedRecoverySuggestionErrorKey) as? String ?? spoken?.recoverySuggestion ?? ownSuggestion }
    open var localizedRecoveryOptions: [String]? { value(NSLocalizedRecoveryOptionsErrorKey) as? [String] ?? (origin as? any RecoverableError)?.recoveryOptions }
    open var recoveryAttempter: Any? { value(NSRecoveryAttempterErrorKey) }
    open var helpAnchor: String? { value(NSHelpAnchorErrorKey) as? String ?? spoken?.helpAnchor }
    open var underlyingErrors: [any Error] {
        (info[NSMultipleUnderlyingErrorsKey] as? [any Error] ?? []) + ((info[NSUnderlyingErrorKey] as? any Error).map { [$0] } ?? [])
    }

    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? NSError else { return false }
        return other === self || domain == other.domain && code == other.code && NSDictionary(info).isEqual(NSDictionary(other.info))
    }
    open override var hash: Int { domain.hashValue ^ code }

    open override var description: String {
        if let origin { return String(reflecting: origin) }
        let said = info[NSLocalizedDescriptionKey] as? String ?? info[NSDebugDescriptionErrorKey] as? String ?? value(NSLocalizedFailureReasonErrorKey) as? String ?? ownDescription ?? (domain == NSPOSIXErrorDomain ? ownReason : nil)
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
        let path = info[NSFilePathErrorKey] as? String ?? (info[NSURLErrorKey] as? URL).flatMap { $0.isFileURL ? $0.path : nil }
        let name = path.map { Paths.last($0) }, folder = path.map { Paths.last(Paths.parent($0)) }
        let to = (info["NSDestinationFilePath"] as? String).map { Paths.last(Paths.parent($0)) } ?? folder ?? ""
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
        if code == 2048, let value = info["NSInvalidValue"] { return "The value “\(value)” is invalid." }
        guard let line = NSError.cocoaTexts.first(where: { $0.code == code }) else { return nil }
        guard let name, let named = line.named else { return line.plain }
        return named.replacingOccurrences(of: "%N", with: name).replacingOccurrences(of: "%F", with: folder ?? "")
    }
    private var ownReason: String? {
        if domain == NSPOSIXErrorDomain {
            let all = posixTexts.split(separator: "\n")
            return code >= 0 && code < all.count ? String(all[code]) : nil
        }
        guard domain == NSCocoaErrorDomain else { return nil }
        switch code {
        case 4, 260: return (info["NSUserStringVariant"] as? [String])?.contains("Folder") == true ? "The folder doesn’t exist." : "The file doesn’t exist."
        case 257, 513: return "You don’t have permission."
        case 259: return "The file isn’t in the correct format."
        case 516: return (info[NSFilePathErrorKey] as? String).map { "A file with the name “\(Paths.last($0))” already exists." } ?? "A file with the same name already exists."
        case 261, 517: return "The specified text encoding isn’t applicable."
        case 640: return "There isn’t enough space."
        case 642: return "The volume is read only."
        case 2048: return ownDescription
        case 3840: return "The data is not in the correct format."
        case 4864, 4866: return "The data isn’t in the correct format."
        case 4865: return "The data is missing."
        default: return nil
        }
    }
    private var ownSuggestion: String? {
        guard domain == NSCocoaErrorDomain else { return nil }
        switch code {
        case 259: return "The file might be corrupted, truncated, or in an unexpected format."
        case 516: return "To save the file, either provide a different name, or move aside or delete the existing file, and try again."
        case 261, 517: return "If possible, select a different text encoding."
        case 2048: return "Please provide a valid value."
        default: return nil
        }
    }
    /// Without a file, and with one: %N is its name and %F that of its folder.
    private static let cocoaTexts: [(code: Int, plain: String, named: String?)] = """
        4|The file doesn’t exist.|The file “%N” doesn’t exist.
        255|The file couldn’t be locked.|The file “%N” couldn’t be locked.
        256|The file couldn’t be opened.|The file “%N” couldn’t be opened.
        257|The file couldn’t be opened because you don’t have permission to view it.|The file “%N” couldn’t be opened because you don’t have permission to view it.
        258|The file name is invalid.|The item couldn’t be opened because the file name “%N” is invalid.
        259|The file couldn’t be opened because it isn’t in the correct format.|The file “%N” couldn’t be opened because it isn’t in the correct format.
        260|The file couldn’t be opened because it doesn’t exist.|The file “%N” couldn’t be opened because there is no such file.
        261|The file couldn’t be opened using the specified text encoding.
        262|The file couldn’t be opened because the specified URL type isn’t supported.
        263|The item couldn’t be opened because it is too large.|The item “%N” couldn’t be opened because it is too large.
        264|The file couldn’t be opened because the text encoding of the contents couldn’t be determined.|The file “%N” couldn’t be opened because the text encoding of its contents can’t be determined.
        512|The file couldn’t be saved.|The file “%N” couldn’t be saved in the folder “%F”.
        513|The file couldn’t be saved because you don’t have permission.|You don’t have permission to save the file “%N” in the folder “%F”.
        514|The item couldn’t be saved because the file name is invalid.|The item couldn’t be saved because the file name “%N” is invalid.
        516|The file couldn’t be saved because a file with the same name already exists.|The file “%N” couldn’t be saved in the folder “%F” because a file with the same name already exists.
        517|The file couldn’t be saved using the specified text encoding.
        518|The file couldn’t be saved because the specified URL type isn’t supported.
        640|The file couldn’t be saved because there isn’t enough space.|You can’t save the file “%N” because there isn’t enough space.
        642|The file couldn’t be saved because the volume is read only.|You can’t save the file “%N” because the volume is read only.
        768|The disk could not be ejected because it is in use.
        769|The disk could not be ejected.
        1024|The value is invalid.
        2048|The value is invalid.
        3072|The operation was cancelled.
        3328|The requested operation couldn’t be completed because the feature is not supported.
        3840|The data couldn’t be read because it isn’t in the correct format.
        3841|The data couldn’t be read because it is in a format that this application doesn’t understand.
        3842|The data couldn’t be read because of an error in the source of the data.
        3851|The data couldn’t be written because of an error in the destination for the data.
        3852|The data couldn’t be written because of an error in the content of the data.
        4097|Couldn’t communicate with a helper application.
        4099|Couldn’t communicate with a helper application.
        4101|Couldn’t communicate with a helper application.
        4102|Couldn’t communicate with a helper application.
        4353|Couldn’t retrieve the contents of the file because it is not available on iCloud yet.|Couldn’t retrieve the contents of “%N” because it is not available on iCloud yet.
        4354|Couldn’t upload the file to iCloud because there isn’t enough space in your account.|Couldn’t upload “%N” to iCloud because there isn’t enough space in your account.
        4355|Couldn’t access your iCloud account. The iCloud servers might be unreachable or your settings might be incorrect.
        4608|Handoff couldn’t be completed.
        4609|Handoff couldn’t be completed because the network is not available.
        4610|Handoff couldn’t be completed because the application on your other device did not respond in time.
        4611|Handoff couldn’t be completed because the application on your other device sent too much information.
        4864|The data couldn’t be read because it isn’t in the correct format.
        4865|The data couldn’t be read because it is missing.
        4866|The data couldn’t be written because it isn’t in the correct format.
        4992|The requested application data could not be downloaded because there is not enough storage on the device.
        4993|The requested application data will exceed the size limit allowed for this application.
        4994|The requested application data doesn’t exist.
        4995|The App Store is temporarily unavailable.
        """.split(separator: "\n").map { line in
            let parts = line.split(separator: "|")
            return (Int(parts[0])!, String(parts[1]), parts.count > 2 ? String(parts[2]) : nil)
        }
}
public typealias NSErrorPointer = UnsafeMutablePointer<NSError?>?

// MARK: The errors that Swift has a type for

public protocol _BridgedNSError: Error {
    var _nsError: NSError { get }
}
public protocol _ErrorCodeProtocol: Equatable {
    associatedtype _ErrorType: _BridgedStoredNSError where _ErrorType.Code == Self
}
public protocol _BridgedStoredNSError: _BridgedNSError, CustomNSError, Hashable, CustomStringConvertible, CustomDebugStringConvertible {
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
    public init?(bridged error: any Error) {
        guard let error = error as? NSError, error.domain == Self.errorDomain else { return nil }
        self.init(_nsError: error)
    }
    public var code: Code { Code(rawValue: Code.RawValue(_nsError.code))! }
    public var errorCode: Int { _nsError.code }
    public var userInfo: [String: Any] { _nsError.userInfo }
    public var errorUserInfo: [String: Any] { _nsError.userInfo }
    public var localizedDescription: String { _nsError.localizedDescription }
    public var description: String { _nsError.description }
    public var debugDescription: String { _nsError.description }
    public static func == (a: Self, b: Self) -> Bool { a._nsError.isEqual(b._nsError) }
    public func hash(into h: inout Hasher) { h.combine(_nsError.hash) }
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
    public enum BackgroundTaskCancelledReason: Int, Sendable { case userForceQuitApplication, backgroundUpdatesDisabled, insufficientSystemResources }
    public enum NetworkUnavailableReason: Int, Sendable { case cellular, expensive, constrained }
    public var backgroundTaskCancelledReason: BackgroundTaskCancelledReason? { (userInfo[NSURLErrorBackgroundTaskCancelledReasonKey] as? Int).flatMap(BackgroundTaskCancelledReason.init) }
    public var networkUnavailableReason: NetworkUnavailableReason? { (userInfo["NSURLErrorNetworkUnavailableReasonKey"] as? Int).flatMap(NetworkUnavailableReason.init) }
}
public struct POSIXError: _BridgedStoredNSError, @unchecked Sendable {
    public typealias Code = POSIXErrorCode
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NSPOSIXErrorDomain }
}
extension POSIXErrorCode: _ErrorCodeProtocol { public typealias _ErrorType = POSIXError }

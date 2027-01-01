@_exported import Foundation

public let AAAttributionErrorDomain = "AAAttributionErrorDomain"
public struct AAAttributionError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("AAAttributionErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = AAAttributionError; case networkError = 1, internalError, platformNotSupported }
    public static var errorDomain: String { AAAttributionErrorDomain }
}
open class AAAttribution: NSObject, @unchecked Sendable { open class func attributionToken() throws -> String { throw AAAttributionError(.platformNotSupported) } }

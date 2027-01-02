@_exported import CoreLocation
@_exported import Foundation

// A small part of an app that is opened by a code in the street. Whether that code is where one stands can't be known here.

public let APActivationPayloadErrorDomain = "APActivationPayloadErrorDomain"
public struct APActivationPayloadError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; public static var errorDomain: String { APActivationPayloadErrorDomain }; @_foreign("APActivationPayloadErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = APActivationPayloadError; case doesNotMatch = 1, disallowed } }
open class APActivationPayload: NSObject, @unchecked Sendable { public let url: URL?; init(_ u: URL?) { url = u }; open func confirmAcquired(in r: CLRegion, completionHandler f: @escaping (Bool, (any Error)?) -> Void) { DispatchQueue.main.async { f(false, APActivationPayloadError(.disallowed)) } } }
extension NSUserActivity { public var appClipActivationPayload: APActivationPayload? { nil } }

@_exported import Foundation

// Whether this is a phone of Apple's that nobody has tampered with. A simulator can't say so.

public let DCErrorDomain = "com.apple.devicecheck.error"
public struct DCError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("DCErrorCode") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = DCError; case unknownSystemFailure, featureUnsupported, invalidInput, invalidKey, serverUnavailable }
    public static var errorDomain: String { DCErrorDomain }
}
open class DCDevice: NSObject, @unchecked Sendable {
    private static let one = DCDevice()
    open class var current: DCDevice { one }
    open var isSupported: Bool { false }
    open func generateToken(completionHandler f: @escaping @Sendable (Data?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, DCError(.featureUnsupported)) } }
    open func generateToken() async throws -> Data { throw DCError(.featureUnsupported) }
}
open class DCAppAttestService: NSObject, @unchecked Sendable {
    private static let one = DCAppAttestService()
    open class var shared: DCAppAttestService { one }
    open var isSupported: Bool { false }
    open func generateKey(completionHandler f: @escaping @Sendable (String?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, DCError(.featureUnsupported)) } }
    open func generateKey() async throws -> String { throw DCError(.featureUnsupported) }
    open func attestKey(_ k: String, clientDataHash: Data, completionHandler f: @escaping @Sendable (Data?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, DCError(.featureUnsupported)) } }
    open func attestKey(_ k: String, clientDataHash: Data) async throws -> Data { throw DCError(.featureUnsupported) }
    open func generateAssertion(_ k: String, clientDataHash: Data, completionHandler f: @escaping @Sendable (Data?, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, DCError(.featureUnsupported)) } }
    open func generateAssertion(_ k: String, clientDataHash: Data) async throws -> Data { throw DCError(.featureUnsupported) }
}

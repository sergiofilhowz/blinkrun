@_exported import Foundation

// Whether the phone was in a crash. A simulator never is, and doesn't look.

public let SAErrorDomain = "com.apple.SafetyKit.error"
@_foreign public enum SAAuthorizationStatus: Int, Sendable { case notDetermined, denied, authorized }
open class SACrashDetectionEvent: NSObject, @unchecked Sendable { @_foreign("SACrashDetectionEventResponse") public enum Response: Int, Sendable { case attempted, disabled }; public let date: Date, response: Response, location: Any? = nil; init(_ d: Date) { (date, response) = (d, .disabled) } }
public protocol SACrashDetectionDelegate: NSObjectProtocol { func crashDetectionManager(_ m: SACrashDetectionManager, didDetect e: SACrashDetectionEvent) }
open class SACrashDetectionManager: NSObject, @unchecked Sendable {
    public override init() {}
    open class var isAvailable: Bool { false }
    open var authorizationStatus: SAAuthorizationStatus { .notDetermined }
    open weak var delegate: (any SACrashDetectionDelegate)?
    open func requestAuthorization(completionHandler f: @escaping (SAAuthorizationStatus, (any Error)?) -> Void) { DispatchQueue.main.async { f(.notDetermined, NSError(domain: SAErrorDomain, code: 4)) } }
}

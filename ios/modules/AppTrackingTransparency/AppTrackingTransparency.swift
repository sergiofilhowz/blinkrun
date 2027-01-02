@_exported import Foundation

// Whether an app may follow who uses it over the apps of others. The person is asked, as on a phone.

open class ATTrackingManager: NSObject, @unchecked Sendable {
    @_foreign("ATTrackingManagerAuthorizationStatus") public enum AuthorizationStatus: UInt, Sendable { case notDetermined, restricted, denied, authorized }
    open class var trackingAuthorizationStatus: AuthorizationStatus { switch _Permissions.status("tracking") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    open class func requestTrackingAuthorization(completionHandler f: @escaping @Sendable (AuthorizationStatus) -> Void) {
        _Permissions.ask("tracking", "Allow “%@” to track your activity across other companies’ apps and websites?", reason: "NSUserTrackingUsageDescription", deny: "Ask App Not to Track", otherwise: true) { _ in DispatchQueue.global().async { f(trackingAuthorizationStatus) } }
    }
    open class func requestTrackingAuthorization() async -> AuthorizationStatus { await withCheckedContinuation { c in requestTrackingAuthorization { c.resume(returning: $0) } } }
}

@_exported import Foundation

// Who holds the phone. As in a simulator on which nobody has said that there is a face: it can't be known, by face or by code.

public let LAErrorDomain = "com.apple.LocalAuthentication"
public struct LAError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("LAError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = LAError; case authenticationFailed = -1, userCancel = -2, userFallback = -3, systemCancel = -4, passcodeNotSet = -5, biometryNotAvailable = -6, biometryNotEnrolled = -7, biometryLockout = -8, appCancel = -9, invalidContext = -10, companionNotAvailable = -11, notInteractive = -1004; public static var touchIDNotAvailable: Self { .biometryNotAvailable }; public static var touchIDNotEnrolled: Self { .biometryNotEnrolled }; public static var touchIDLockout: Self { .biometryLockout } }
    public init(_ c: Code, userInfo: [String: Any] = [:]) { self.init(_nsError: NSError(domain: Self.errorDomain, code: Int(c.rawValue), userInfo: Self.info(c).merging(userInfo) { $1 })) }
    public static var errorDomain: String { LAErrorDomain }
    private static func info(_ code: Code) -> [String: Any] { [NSLocalizedDescriptionKey: words(code), NSDebugDescriptionErrorKey: words(code)] }
    private static func words(_ code: Code) -> String { switch code { case .biometryNotEnrolled: "No identities are enrolled."; case .passcodeNotSet: "Passcode not set."; case .biometryNotAvailable: "Biometry is not available on this device."; case .biometryLockout: "Biometry is locked out."; case .userCancel: "Canceled by user."; case .userFallback: "Fallback authentication mechanism selected."; case .appCancel: "Canceled by another authentication."; case .invalidContext: "The context is invalid."; case .notInteractive: "User interaction required."; default: "Authentication failed." } }
    public static let authenticationFailed = Code.authenticationFailed, userCancel = Code.userCancel, userFallback = Code.userFallback, systemCancel = Code.systemCancel, passcodeNotSet = Code.passcodeNotSet, biometryNotAvailable = Code.biometryNotAvailable, biometryNotEnrolled = Code.biometryNotEnrolled, biometryLockout = Code.biometryLockout, appCancel = Code.appCancel, invalidContext = Code.invalidContext, notInteractive = Code.notInteractive
}
@_foreign public enum LAPolicy: Int, Sendable { case deviceOwnerAuthenticationWithBiometrics = 1, deviceOwnerAuthentication = 2 }
@_foreign public enum LABiometryType: Int, Sendable { case none = 0, touchID = 1, faceID = 2, opticID = 4 }
@_foreign public enum LACredentialType: Int, Sendable { case applicationPassword = 0 }
@_foreign public enum LAAccessControlOperation: Int, Sendable { case createItem, useItem, createKey, useKeySign, useKeyDecrypt, useKeyKeyExchange }
public let LATouchIDAuthenticationMaximumAllowableReuseDuration: TimeInterval = 300
open class LAContext: NSObject, _AuthenticationContext, @unchecked Sendable {
    open var localizedFallbackTitle: String?, localizedCancelTitle: String?, localizedReason = "", interactionNotAllowed = false, touchIDAuthenticationAllowableReuseDuration: TimeInterval = 0
    open private(set) var evaluatedPolicyDomainState: Data?
    /// What kind the phone has, known only once it was asked whether it can.
    open private(set) var biometryType = LABiometryType.none
    private var isGone = false
    private func problem(_ p: LAPolicy) -> LAError { isGone ? LAError(.invalidContext) : LAError(p == .deviceOwnerAuthentication ? .passcodeNotSet : .biometryNotEnrolled) }
    open func canEvaluatePolicy(_ p: LAPolicy, error: AutoreleasingUnsafeMutablePointer<NSError?>?) -> Bool { if !isGone { biometryType = .faceID }; error?.pointee = problem(p) as NSError; return false }
    open func evaluatePolicy(_ p: LAPolicy, localizedReason r: String, reply f: @escaping (Bool, (any Error)?) -> Void) {
        precondition(!r.isEmpty, "Non-empty localizedReason must be provided.")
        biometryType = .faceID
        let e = problem(p)
        DispatchQueue.global().async { f(false, e) }
    }
    open func evaluatePolicy(_ p: LAPolicy, localizedReason r: String) async throws -> Bool { precondition(!r.isEmpty, "Non-empty localizedReason must be provided."); biometryType = .faceID; throw problem(p) }
    open func invalidate() { isGone = true }
    open func setCredential(_ c: Data?, type: LACredentialType) -> Bool { !isGone }
    open func isCredentialSet(_ t: LACredentialType) -> Bool { false }
}

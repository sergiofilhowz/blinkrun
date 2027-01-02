@_exported import Foundation
import Combine
import CryptoKit
import Observation

// Who holds the phone. As in Apple's simulator on which nobody has said that there is a face: biometry has nobody enrolled, the phone's
// owner may be asked for, and what asks for the owner before a key or a right is used fails, as there is nobody to ask.

public let LAErrorDomain = "com.apple.LocalAuthentication"
public struct LAError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("LAError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = LAError; case authenticationFailed = -1, userCancel = -2, userFallback = -3, systemCancel = -4, passcodeNotSet = -5, biometryNotAvailable = -6, biometryNotEnrolled = -7, biometryLockout = -8, appCancel = -9, invalidContext = -10, companionNotAvailable = -11, notInteractive = -1004; public static var touchIDNotAvailable: Self { .biometryNotAvailable }; public static var touchIDNotEnrolled: Self { .biometryNotEnrolled }; public static var touchIDLockout: Self { .biometryLockout } }
    public init(_ c: Code, userInfo: [String: Any] = [:]) { self.init(_nsError: NSError(domain: Self.errorDomain, code: Int(c.rawValue), userInfo: userInfo)) }
    public static var errorDomain: String { LAErrorDomain }
    public static let authenticationFailed = Code.authenticationFailed, userCancel = Code.userCancel, userFallback = Code.userFallback, systemCancel = Code.systemCancel, passcodeNotSet = Code.passcodeNotSet, biometryNotAvailable = Code.biometryNotAvailable, biometryNotEnrolled = Code.biometryNotEnrolled, biometryLockout = Code.biometryLockout, appCancel = Code.appCancel, invalidContext = Code.invalidContext, notInteractive = Code.notInteractive
}
@_foreign public enum LAPolicy: Int, Sendable { case deviceOwnerAuthenticationWithBiometrics = 1, deviceOwnerAuthentication = 2, deviceOwnerAuthenticationWithCompanion = 3, deviceOwnerAuthenticationWithBiometricsOrCompanion = 4, deviceOwnerAuthenticationWithWristDetection = 5 }
@_foreign public enum LABiometryType: Int, Sendable { case none = 0, touchID = 1, faceID = 2, opticID = 4 }
@_foreign public enum LACredentialType: Int, Sendable { case applicationPassword = 0, smartCardPIN = -3 }
@_foreign public enum LAAccessControlOperation: Int, Sendable { case createItem, useItem, createKey, useKeySign, useKeyDecrypt, useKeyKeyExchange }
@_foreign public enum LACompanionType: Int, Sendable { @available(iOS, unavailable) case watch = 1; case mac = 2, vision = 4 }
public let LATouchIDAuthenticationMaximumAllowableReuseDuration: TimeInterval = 300
private func problem(_ code: Int, _ said: String, _ why: String) -> NSError { NSError(domain: LAErrorDomain, code: code, userInfo: [NSLocalizedDescriptionKey: said, NSDebugDescriptionErrorKey: why]) }
/// What an app compares to hear that somebody else may open the phone by now; here nobody ever does.
private let owners = Data(SHA256.hash(data: Data("Blinkrun's owners".utf8)))

open class LAContext: NSObject, Observable, ObservableObject, _AuthenticationContext, @unchecked Sendable {
    open var localizedFallbackTitle: String?, localizedCancelTitle: String?, localizedReason = "", interactionNotAllowed = false, touchIDAuthenticationAllowableReuseDuration: TimeInterval = 0
    open private(set) var evaluatedPolicyDomainState: Data?
    open var biometryType: LABiometryType { .faceID }
    open var domainState: LADomainState { LADomainState() }
    private var isGone = false
    private func wrong(_ p: LAPolicy) -> NSError? {
        if isGone { return problem(-10, "Authentication failure.", "Invalid context.") }
        switch p {
        case .deviceOwnerAuthentication: return nil
        case .deviceOwnerAuthenticationWithBiometrics: return problem(-7, "Biometry is not enrolled.", "No identities are enrolled.")
        default: unready("LAPolicy \(p.rawValue)")
        }
    }
    open func canEvaluatePolicy(_ p: LAPolicy, error: AutoreleasingUnsafeMutablePointer<NSError?>?) -> Bool {
        if let e = wrong(p) { error?.pointee = e; return false }
        evaluatedPolicyDomainState = owners
        return true
    }
    open func evaluatePolicy(_ p: LAPolicy, localizedReason r: String, reply f: @escaping (Bool, (any Error)?) -> Void) {
        precondition(!r.isEmpty, "Non-empty localizedReason must be provided.")
        guard let e = wrong(p) ?? (interactionNotAllowed ? problem(-1004, "User interaction required.", "User interaction required.") : nil) else { unready("LAContext.evaluatePolicy(.deviceOwnerAuthentication), which asks for the code") }
        DispatchQueue.global().async { f(false, e) }
    }
    open func evaluatePolicy(_ p: LAPolicy, localizedReason r: String) async throws -> Bool {
        try await withCheckedThrowingContinuation { k in evaluatePolicy(p, localizedReason: r) { if let e = $1 { k.resume(throwing: e) } else { k.resume(returning: $0) } } }
    }
    open func evaluateAccessControl(_ a: SecAccessControl, operation o: LAAccessControlOperation, localizedReason r: String, reply f: @escaping @Sendable (Bool, (any Error)?) -> Void) {
        precondition(!r.isEmpty, "Non-empty localizedReason must be provided.")
        let e = isGone ? wrong(.deviceOwnerAuthentication) : a._asks(key: o.rawValue > 1) ? _nobodyToAsk() : nil
        DispatchQueue.global().async { f(e == nil, e) }
    }
    open func evaluateAccessControl(_ a: SecAccessControl, operation o: LAAccessControlOperation, localizedReason r: String) async throws -> Bool {
        try await withCheckedThrowingContinuation { k in evaluateAccessControl(a, operation: o, localizedReason: r) { if let e = $1 { k.resume(throwing: e) } else { k.resume(returning: $0) } } }
    }
    open func invalidate() { isGone = true }
    /// A simulator keeps none.
    open func setCredential(_ c: Data?, type: LACredentialType) -> Bool { false }
    open func isCredentialSet(_ t: LACredentialType) -> Bool { false }
}
public final class LADomainState: NSObject, @unchecked Sendable {
    static let ofNow = LADomainState()
    fileprivate override init() {}
    public var biometry: LADomainStateBiometry { LADomainStateBiometry() }
    public var companion: LADomainStateCompanion { LADomainStateCompanion() }
    public var stateHash: Data? { owners }
}
public final class LADomainStateBiometry: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    public var biometryType: LABiometryType { .faceID }
    public var stateHash: Data? { owners }
}
/// Nothing that goes with the phone: no watch, no computer
public final class LADomainStateCompanion: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    public var availableCompanionTypes: Set<LACompanionType> { [] }
    public var stateHash: Data? { nil }
    public func stateHash(for t: LACompanionType) -> Data? { nil }
}

import Foundation
import SwiftUI
import UIKit

// Around an account: one for all apps of a company, a new one in one step, a better way in for an old one, and what the phone's
// passwords are told. This phone has no account, no profile of a company and no app that keeps passwords.

// MARK: One sign-in for all apps

/// Who can sign in for a place is said by a profile of a company, and there is none.
open class ASAuthorizationSingleSignOnProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
    public let url: URL
    public init(identityProvider url: URL) { self.url = url }
    open func createRequest() -> ASAuthorizationSingleSignOnRequest { ASAuthorizationSingleSignOnRequest(self) }
    open var canPerformAuthorization: Bool { false }
}
open class ASAuthorizationSingleSignOnRequest: ASAuthorizationOpenIDRequest, @unchecked Sendable {
    open var authorizationOptions: [URLQueryItem] = [], isUserInterfaceEnabled = true
    override func takes(_ o: ASAuthorizationRequest) { super.takes(o); let o = o as! ASAuthorizationSingleSignOnRequest; (authorizationOptions, isUserInterfaceEnabled) = (o.authorizationOptions, o.isUserInterfaceEnabled) }
}
open class ASAuthorizationSingleSignOnCredential: NSObject, ASAuthorizationCredential, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let state: String?, accessToken: Data?, identityToken: Data?, authorizedScopes: [ASAuthorization.Scope], authenticatedResponse: HTTPURLResponse?
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { (state, accessToken, identityToken, authenticatedResponse) = (_word(c, "state"), _data(c, "accessToken"), _data(c, "identityToken"), c.decodeObject(of: HTTPURLResponse.self, forKey: "authenticatedResponse")); authorizedScopes = (c.decodeObject(of: [NSArray.self, NSString.self], forKey: "authorizedScopes") as? [String] ?? []).map { ASAuthorization.Scope($0) } }
    open func encode(with c: NSCoder) { c.encode(state, forKey: "state"); c.encode(accessToken, forKey: "accessToken"); c.encode(identityToken, forKey: "identityToken"); c.encode(authorizedScopes.map { $0.rawValue }, forKey: "authorizedScopes"); c.encode(authenticatedResponse, forKey: "authenticatedResponse") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
public struct ASAuthorizationProviderAuthorizationOperation: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let configurationRemoved = Self("configurationRemoved"), directRequest = Self("directRequest") }
@MainActor public protocol ASAuthorizationProviderExtensionAuthorizationRequestHandler: NSObjectProtocol {
    func beginAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest)
    func cancelAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest)
}
extension ASAuthorizationProviderExtensionAuthorizationRequestHandler { public func cancelAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest) {} }
open class ASAuthorizationProviderExtensionAuthorizationResult: NSObject {
    open var httpAuthorizationHeaders: [String: String]?, httpResponse: HTTPURLResponse?, httpBody: Data?
    public init(httpAuthorizationHeaders h: [String: String]) { httpAuthorizationHeaders = h }
    public init(httpResponse r: HTTPURLResponse, httpBody: Data?) { (httpResponse, self.httpBody) = (r, httpBody) }
}
/// Only the phone makes one, for an extension that a profile names.
open class ASAuthorizationProviderExtensionAuthorizationRequest: NSObject {
    private func nobody() -> Never { unready("what an extension that signs in for other apps is asked: nothing has asked it") }
    override init() {}
    open var url: URL { nobody() }
    open var requestedOperation: ASAuthorizationProviderAuthorizationOperation { nobody() }
    open var httpHeaders: [String: String] { nobody() }
    open var httpBody: Data { nobody() }
    open var realm: String { nobody() }
    open var extensionData: [AnyHashable: Any] { nobody() }
    open var callerBundleIdentifier: String { nobody() }
    open var callerTeamIdentifier: String { nobody() }
    open var localizedCallerDisplayName: String { nobody() }
    open var isCallerManaged: Bool { nobody() }
    open var isUserInterfaceEnabled: Bool { nobody() }
    open var authorizationOptions: [AnyHashable: Any] { nobody() }
    open func doNotHandle() { nobody() }
    open func cancel() { nobody() }
    open func complete() { nobody() }
    open func complete(httpAuthorizationHeaders: [String: String]) { nobody() }
    open func complete(httpResponse: HTTPURLResponse, httpBody: Data?) { nobody() }
    open func complete(authorizationResult: ASAuthorizationProviderExtensionAuthorizationResult) { nobody() }
    open func complete(error: any Error) { nobody() }
    open func presentAuthorizationViewController(completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { nobody() }
}

// MARK: A better way in

/// The keys of an extension's property list
public let ASAccountAuthenticationModificationSupportsStrongPasswordChange = "ASAccountAuthenticationModificationSupportsStrongPasswordChange", ASAccountAuthenticationModificationSupportsUpgradeToSignInWithApple = "ASAccountAuthenticationModificationSupportsUpgradeToSignInWithApple", ASAccountAuthenticationModificationPasswordGenerationRequirements = "ASAccountAuthenticationModificationPasswordGenerationRequirements", ASAccountAuthenticationModificationOptOutOfSecurityPromptsOnSignIn = "ASAccountAuthenticationModificationOptOutOfSecurityPromptsOnSignIn"
open class ASAccountAuthenticationModificationRequest: NSObject {}
open class ASAccountAuthenticationModificationReplacePasswordWithSignInWithAppleRequest: ASAccountAuthenticationModificationRequest {
    public let user: String, serviceIdentifier: ASCredentialServiceIdentifier, userInfo: [AnyHashable: Any]?
    public init(user: String, serviceIdentifier: ASCredentialServiceIdentifier, userInfo: [AnyHashable: Any]? = nil) { (self.user, self.serviceIdentifier, self.userInfo) = (user, serviceIdentifier, userInfo) }
}
open class ASAccountAuthenticationModificationUpgradePasswordToStrongPasswordRequest: ASAccountAuthenticationModificationRequest {
    public let user: String, serviceIdentifier: ASCredentialServiceIdentifier, userInfo: [AnyHashable: Any]?
    public init(user: String, serviceIdentifier: ASCredentialServiceIdentifier, userInfo: [AnyHashable: Any]? = nil) { (self.user, self.serviceIdentifier, self.userInfo) = (user, serviceIdentifier, userInfo) }
}
@objc public protocol ASAccountAuthenticationModificationControllerDelegate: NSObjectProtocol {
    @objc optional func accountAuthenticationModificationController(_ controller: ASAccountAuthenticationModificationController, didSuccessfullyComplete request: ASAccountAuthenticationModificationRequest, userInfo: [AnyHashable: Any]?)
    @objc optional func accountAuthenticationModificationController(_ controller: ASAccountAuthenticationModificationController, didFail request: ASAccountAuthenticationModificationRequest, error: any Error)
}
@MainActor public protocol ASAccountAuthenticationModificationControllerPresentationContextProviding: NSObjectProtocol { func presentationAnchor(for: ASAccountAuthenticationModificationController) -> ASPresentationAnchor }
open class ASAccountAuthenticationModificationController: NSObject {
    open weak var delegate: (any ASAccountAuthenticationModificationControllerDelegate)?, presentationContextProvider: (any ASAccountAuthenticationModificationControllerPresentationContextProviding)?
    /// No extension of the app is there to do it.
    open func perform(_ r: ASAccountAuthenticationModificationRequest) { DispatchQueue.main.async { self.delegate?.accountAuthenticationModificationController?(self, didFail: r, error: ASAuthorizationError(.failed)) } }
}
open class ASAccountAuthenticationModificationExtensionContext: NSExtensionContext, @unchecked Sendable {
    private func nobody() -> Never { unready("what an extension that changes an account's way in gives back: nothing has asked it") }
    open func getSignInWithAppleUpgradeAuthorization(state: String?, nonce: String?, completionHandler: @escaping @Sendable (ASAuthorizationAppleIDCredential?, (any Error)?) -> Void) { nobody() }
    open func completeUpgradeToSignInWithApple(userInfo: [AnyHashable: Any]? = nil) { nobody() }
    open func completeChangePasswordRequest(updatedCredential: ASPasswordCredential, userInfo: [AnyHashable: Any]? = nil) { nobody() }
    open override func cancelRequest(withError: any Error) { nobody() }
}
open class ASAccountAuthenticationModificationViewController: UIViewController {
    open override var extensionContext: ASAccountAuthenticationModificationExtensionContext { unready("the context of an extension that changes an account's way in: nothing has asked it") }
    open func convertAccountToSignInWithAppleWithoutUserInteraction(for: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, userInfo: [AnyHashable: Any]? = nil) {}
    open func prepareInterfaceToConvertAccountToSignInWithApple(for: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, userInfo: [AnyHashable: Any]? = nil) {}
    open func changePasswordWithoutUserInteraction(for: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, newPassword: String, userInfo: [AnyHashable: Any]? = nil) {}
    open func prepareInterfaceToChangePassword(for: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, newPassword: String, userInfo: [AnyHashable: Any]? = nil) {}
    open func cancelRequest() {}
}

// MARK: A new account in one step

public struct ASEmailIdentifier: Sendable { public var value: String }
public struct ASPhoneNumberIdentifier: Sendable { public var value: String }
public enum ASContactIdentifier: Sendable { case email(ASEmailIdentifier), phoneNumber(ASPhoneNumberIdentifier) }
public enum ASContactIdentifierRequest: Codable, Hashable, Sendable { case email, phoneNumber }
public final class ASAuthorizationAccountCreationProvider: NSObject, ASAuthorizationProvider {
    public override init() {}
    public func createPlatformPublicKeyCredentialRegistrationRequest(acceptedContactIdentifiers a: [ASContactIdentifierRequest], shouldRequestName: Bool, relyingPartyIdentifier: String, challenge: Data, userID: Data) -> ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest { let r = ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest(self); (r.acceptedContactIdentifiers, r.shouldRequestName, r.relyingPartyIdentifier, r.challenge, r.userID) = (a, shouldRequestName, relyingPartyIdentifier, challenge, userID); return r }
}
public final class ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest: ASAuthorizationRequest, @unchecked Sendable {
    public internal(set) var acceptedContactIdentifiers: [ASContactIdentifierRequest] = [], shouldRequestName = false, relyingPartyIdentifier = "", challenge = Data(), userID = Data()
    override func takes(_ o: ASAuthorizationRequest) { let o = o as! Self; (acceptedContactIdentifiers, shouldRequestName, relyingPartyIdentifier, challenge, userID) = (o.acceptedContactIdentifiers, o.shouldRequestName, o.relyingPartyIdentifier, o.challenge, o.userID) }
}
/// Only ever from the phone.
public final class ASAuthorizationAccountCreationPlatformPublicKeyCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable {
    public let contactIdentifier: ASContactIdentifier, name: PersonNameComponents?, credentialRegistration: ASAuthorizationPlatformPublicKeyCredentialRegistration
    init(_ c: ASContactIdentifier, _ n: PersonNameComponents?, _ r: ASAuthorizationPlatformPublicKeyCredentialRegistration) { (contactIdentifier, name, credentialRegistration) = (c, n, r) }
}

// MARK: What the phone's passwords are told

public struct ASAutoFillURLScope: Codable, Hashable, Sendable {
    public enum Scheme: String, Codable, Sendable { case http, https }
    public var scheme: Scheme, host: String, port: Int?, path: String
    public init(scheme: Scheme = .https, host: String, port: Int? = nil, path: String = "") { (self.scheme, self.host, self.port, self.path) = (scheme, host, port, path) }
    public init?(url: URL) { guard let s = url.scheme.flatMap({ Scheme(rawValue: $0.lowercased()) }), let h = url.host(), !h.isEmpty else { return nil }; self.init(scheme: s, host: h, port: url.port, path: url.path()) }
    public var url: URL? { var c = URLComponents(); (c.scheme, c.host, c.port, c.path) = (scheme.rawValue, host, port, path); return c.url }
}
/// A site is told apart by the app's own list of its domains, and none has one here: the phone takes nothing.
public final class ASCredentialUpdater {
    public init() {}
    public func reportUnknownPublicKeyCredential(relyingPartyIdentifier: String, credentialID: Data) async throws { throw ASAuthorizationError(.failed) }
    public func reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: String, userHandle: Data, acceptedCredentialIDs: [Data]) async throws { throw ASAuthorizationError(.failed) }
    public func reportPublicKeyCredentialUpdate(relyingPartyIdentifier: String, userHandle: Data, newName: String) async throws { throw ASAuthorizationError(.failed) }
    public func reportUnusedPasswordCredential(domain: String, userName: String) async throws { throw ASAuthorizationError(.failed) }
}
public final class ASCredentialDataManager {
    private let same = ASCredentialUpdater()
    public init() {}
    public func reportUnknownPublicKeyCredential(relyingPartyIdentifier r: String, credentialID: Data) async throws { try await same.reportUnknownPublicKeyCredential(relyingPartyIdentifier: r, credentialID: credentialID) }
    public func reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier r: String, userHandle: Data, acceptedCredentialIDs: [Data]) async throws { try await same.reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: r, userHandle: userHandle, acceptedCredentialIDs: acceptedCredentialIDs) }
    public func reportPublicKeyCredentialUpdate(relyingPartyIdentifier r: String, userHandle: Data, newName: String) async throws { try await same.reportPublicKeyCredentialUpdate(relyingPartyIdentifier: r, userHandle: userHandle, newName: newName) }
    public func reportUnusedPasswordCredential(domain: String, userName: String) async throws { try await same.reportUnusedPasswordCredential(domain: domain, userName: userName) }
    public func save(password: ASPasswordCredential, for: ASAutoFillURLScope, title: String? = nil, anchor: ASPresentationAnchor) async throws { unready("asking whether the phone may keep a password") }
}
@MainActor public struct CredentialDataManager: Sendable {
    private var all: ASCredentialDataManager { ASCredentialDataManager() }
    public func reportUnknownPublicKeyCredential(relyingPartyIdentifier r: String, credentialID: Data) async throws { try await all.reportUnknownPublicKeyCredential(relyingPartyIdentifier: r, credentialID: credentialID) }
    public func reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier r: String, userHandle: Data, acceptedCredentialIDs: [Data]) async throws { try await all.reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: r, userHandle: userHandle, acceptedCredentialIDs: acceptedCredentialIDs) }
    public func reportPublicKeyCredentialUpdate(relyingPartyIdentifier r: String, userHandle: Data, newName: String) async throws { try await all.reportPublicKeyCredentialUpdate(relyingPartyIdentifier: r, userHandle: userHandle, newName: newName) }
    public func reportUnusedPasswordCredential(domain: String, userName: String) async throws { try await all.reportUnusedPasswordCredential(domain: domain, userName: userName) }
    public func save(password: ASPasswordCredential, for: ASAutoFillURLScope, title: String? = nil) async throws { unready("asking whether the phone may keep a password") }
}

// MARK: Codes that come by message and mail

public struct ASVerificationCode: Codable, Equatable, Identifiable, Sendable {
    public var code: String, timestamp: Date, domain: String?, embeddedDomains: [String]
    public let id: UUID
    public init(code: String, timestamp: Date, domain: String? = nil, embeddedDomains: [String] = [], id: UUID = UUID()) { (self.code, self.timestamp, self.domain, self.embeddedDomains, self.id) = (code, timestamp, domain, embeddedDomains, id) }
}
/// Only for an app that somebody has turned on as one that keeps passwords, which nobody has here.
public final class ASDeliveredVerificationCodesManager {
    public struct VerificationError: CustomNSError, @unchecked Sendable {
        public enum Code: Int, Sendable { case failed, appIsNotEnabledCredentialProvider, userPermissionDenied; public static func ~= (pattern: Code, value: any Error) -> Bool { (value as? VerificationError)?.code == pattern } }
        public let code: Code
        public let errorUserInfo: [String: Any]
        public init(_ code: Code, userInfo: [String: Any] = [:]) { (self.code, errorUserInfo) = (code, userInfo) }
        public static var errorDomain: String { "ASDeliveredVerificationCodesErrorDomain" }
        public var errorCode: Int { code.rawValue }
        public static var failed: Code { .failed }
        public static var appIsNotEnabledCredentialProvider: Code { .appIsNotEnabledCredentialProvider }
        public static var userPermissionDenied: Code { .userPermissionDenied }
    }
    public init() {}
    public func oneTimeCodes(preferredDuration: TimeInterval, anchor: ASPresentationAnchor) async throws -> some AsyncSequence<ASVerificationCode, any Error> { try Self.none() }
    public func consumeOneTimeCode(_ c: ASVerificationCode) async throws { throw VerificationError(.appIsNotEnabledCredentialProvider) }
    static func none() throws -> AsyncThrowingStream<ASVerificationCode, any Error> { throw VerificationError(.appIsNotEnabledCredentialProvider) }
}
@MainActor public struct DeliveredVerificationCodesManager: Sendable {
    public typealias VerificationError = ASDeliveredVerificationCodesManager.VerificationError
    public func oneTimeCodes(preferredDuration: TimeInterval) async throws -> some AsyncSequence<ASVerificationCode, any Error> { try ASDeliveredVerificationCodesManager.none() }
    public func consumeOneTimeCode(_ c: ASVerificationCode) async throws { throw VerificationError(.appIsNotEnabledCredentialProvider) }
}
extension EnvironmentValues { @MainActor public var credentialDataManager: CredentialDataManager { CredentialDataManager() }; @MainActor public var deliveredVerificationCodesManager: DeliveredVerificationCodesManager { DeliveredVerificationCodesManager() } }

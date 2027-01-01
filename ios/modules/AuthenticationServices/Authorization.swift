@_exported import Foundation
@_spi(Modules) import SafariServices
import SwiftUI
@_exported import UIKit

// Signing in with an account. There is none on this phone, as on a simulator that nobody has signed in on: what asks for one is told so.

public typealias ASPresentationAnchor = UIWindow
public let ASAuthorizationErrorDomain = "com.apple.AuthenticationServices.AuthorizationError", ASWebAuthenticationSessionErrorDomain = "com.apple.AuthenticationServices.WebAuthenticationSession"
public struct ASAuthorizationError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("ASAuthorizationError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = ASAuthorizationError; case unknown = 1000, canceled, invalidResponse, notHandled, failed, notInteractive, matchedExcludedCredential, credentialImport, credentialExport }
    public init(_ c: Code, userInfo: [String: Any] = [:]) { self.init(_nsError: NSError(domain: Self.errorDomain, code: Int(c.rawValue), userInfo: Self.info(c).merging(userInfo) { $1 })) }
    public static var errorDomain: String { ASAuthorizationErrorDomain }
    private static func info(_ code: Code) -> [String: Any] { [NSLocalizedDescriptionKey: "The operation couldn’t be completed. (\(ASAuthorizationErrorDomain) error \(code.rawValue).)"] }
    public static let unknown = Code.unknown, canceled = Code.canceled, invalidResponse = Code.invalidResponse, notHandled = Code.notHandled, failed = Code.failed, notInteractive = Code.notInteractive, matchedExcludedCredential = Code.matchedExcludedCredential
}
public struct ASWebAuthenticationSessionError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("ASWebAuthenticationSessionError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = ASWebAuthenticationSessionError; case canceledLogin = 1, presentationContextNotProvided, presentationContextInvalid }
    public static var errorDomain: String { ASWebAuthenticationSessionErrorDomain }
    public static let canceledLogin = Code.canceledLogin, presentationContextNotProvided = Code.presentationContextNotProvided, presentationContextInvalid = Code.presentationContextInvalid
}
@objc public protocol ASAuthorizationProvider: NSObjectProtocol {}
public protocol ASAuthorizationCredential: NSObjectProtocol {}
open class ASAuthorization: NSObject, @unchecked Sendable {
    public struct Scope: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let fullName = Self("full_name"), email = Self("email") }
    public struct OpenIDOperation: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let operationImplicit = Self("implicit"), operationLogin = Self("login"), operationRefresh = Self("refresh"), operationLogout = Self("logout") }
    public let provider: any ASAuthorizationProvider, credential: any ASAuthorizationCredential
    init(_ p: any ASAuthorizationProvider, _ c: any ASAuthorizationCredential) { (provider, credential) = (p, c) }
}
open class ASAuthorizationRequest: NSObject, @unchecked Sendable { public let provider: any ASAuthorizationProvider; init(_ p: any ASAuthorizationProvider) { provider = p } }
open class ASAuthorizationOpenIDRequest: ASAuthorizationRequest, @unchecked Sendable { open var requestedScopes: [ASAuthorization.Scope]?, state: String?, nonce: String?, requestedOperation = ASAuthorization.OpenIDOperation.operationImplicit }
public final class ASAuthorizationAppleIDRequest: ASAuthorizationOpenIDRequest, @unchecked Sendable { public var user: String? }
public final class ASAuthorizationPasswordRequest: ASAuthorizationRequest, @unchecked Sendable {}
public final class ASAuthorizationAppleIDProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
    @_foreign public enum CredentialState: Int, Sendable { case revoked, authorized, notFound, transferred }
    public static let credentialRevokedNotification = Notification.Name("ASAuthorizationAppleIDProviderCredentialRevokedNotification")
    public func createRequest() -> ASAuthorizationAppleIDRequest { ASAuthorizationAppleIDRequest(self) }
    public func getCredentialState(forUserID u: String, completion f: @escaping (CredentialState, (any Error)?) -> Void) { DispatchQueue.global().async { f(.notFound, nil) } }
    public func credentialState(forUserID u: String) async throws -> CredentialState { .notFound }
}
public final class ASAuthorizationPasswordProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable { public func createRequest() -> ASAuthorizationPasswordRequest { ASAuthorizationPasswordRequest(self) } }
@_foreign public enum ASUserDetectionStatus: Int, Sendable { case unsupported, unknown, likelyReal }
@_foreign public enum ASUserAgeRange: Int, Sendable { case unknown, child, notChild }
public final class ASAuthorizationAppleIDCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable { public let user = "", state: String? = nil, authorizedScopes: [ASAuthorization.Scope] = [], authorizationCode: Data? = nil, identityToken: Data? = nil, email: String? = nil, fullName: PersonNameComponents? = nil, realUserStatus = ASUserDetectionStatus.unknown, userAgeRange = ASUserAgeRange.unknown; override init() {} }
public final class ASPasswordCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable { public let user: String, password: String; public init(user: String, password: String) { (self.user, self.password) = (user, password) } }
@objc public protocol ASAuthorizationControllerDelegate: NSObjectProtocol {
    @objc optional func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization: ASAuthorization)
    @objc optional func authorizationController(controller: ASAuthorizationController, didCompleteWithError: any Error)
}
public protocol ASAuthorizationControllerPresentationContextProviding: NSObjectProtocol { @MainActor func presentationAnchor(for: ASAuthorizationController) -> ASPresentationAnchor }
open class ASAuthorizationController: NSObject, @unchecked Sendable {
    public struct RequestOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let preferImmediatelyAvailableCredentials = Self(rawValue: 1) }
    public let authorizationRequests: [ASAuthorizationRequest]
    open weak var delegate: (any ASAuthorizationControllerDelegate)?, presentationContextProvider: (any ASAuthorizationControllerPresentationContextProviding)?
    open var customAuthorizationMethods: [ASAuthorizationCustomMethod] = []
    private var isGoing = false
    public init(authorizationRequests: [ASAuthorizationRequest]) { precondition(!authorizationRequests.isEmpty, "An authorization controller needs a request"); self.authorizationRequests = authorizationRequests }
    /// Nobody can sign in here: an error, a little later, as on a phone without an account.
    open func performRequests() {
        guard !isGoing else { return }
        isGoing = true
        _noted("AuthenticationServices: there is no account here to sign in with; a test can give the app its own")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { guard self.isGoing else { return }; self.isGoing = false; self.delegate?.authorizationController?(controller: self, didCompleteWithError: ASAuthorizationError(.unknown)) }
    }
    open func performRequests(options: RequestOptions) { performRequests() }
    open func performAutoFillAssistedRequests() {}
    open func cancel() { guard isGoing else { return }; isGoing = false; DispatchQueue.main.async { self.delegate?.authorizationController?(controller: self, didCompleteWithError: ASAuthorizationError(.canceled)) } }
}
public struct ASAuthorizationCustomMethod: Hashable, Sendable { let name: String; public static let videoSubscriberAccount = Self(name: "videoSubscriberAccount"), restorePurchase = Self(name: "restorePurchase"), other = Self(name: "other") }

// MARK: Keys

open class ASAuthorizationPlatformPublicKeyCredentialAssertionRequest: ASAuthorizationRequest, @unchecked Sendable { public let challenge: Data, relyingPartyIdentifier: String; open var allowedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor] = [], userVerificationPreference = "preferred", shouldShowHybridTransport = true; init(_ p: any ASAuthorizationProvider, _ c: Data, _ r: String) { (challenge, relyingPartyIdentifier) = (c, r); super.init(p) } }
open class ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest: ASAuthorizationRequest, @unchecked Sendable { public let challenge: Data, relyingPartyIdentifier: String, name: String, userID: Data; open var displayName: String?, userVerificationPreference = "preferred", attestationPreference = "none", excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]?; init(_ p: any ASAuthorizationProvider, _ c: Data, _ r: String, _ n: String, _ u: Data) { (challenge, relyingPartyIdentifier, name, userID) = (c, r, n, u); super.init(p) } }
public final class ASAuthorizationPlatformPublicKeyCredentialDescriptor: NSObject, @unchecked Sendable { public var credentialID: Data; public init(credentialID: Data) { self.credentialID = credentialID } }
public final class ASAuthorizationPlatformPublicKeyCredentialProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
    public let relyingPartyIdentifier: String
    public init(relyingPartyIdentifier r: String) { relyingPartyIdentifier = r }
    public func createCredentialAssertionRequest(challenge: Data) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { .init(self, challenge, relyingPartyIdentifier) }
    public func createCredentialRegistrationRequest(challenge: Data, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { .init(self, challenge, relyingPartyIdentifier, name, userID) }
}
public protocol ASPublicKeyCredential: ASAuthorizationCredential { var rawClientDataJSON: Data { get }; var credentialID: Data { get } }
public final class ASAuthorizationPlatformPublicKeyCredentialAssertion: NSObject, ASPublicKeyCredential, @unchecked Sendable { public let rawClientDataJSON = Data(), credentialID = Data(), rawAuthenticatorData: Data! = Data(), signature: Data! = Data(), userID: Data! = Data(); override init() {} }
public final class ASAuthorizationPlatformPublicKeyCredentialRegistration: NSObject, ASPublicKeyCredential, @unchecked Sendable { public let rawClientDataJSON = Data(), credentialID = Data(), rawAttestationObject: Data? = nil; override init() {} }

// MARK: By a page of the web

public protocol ASWebAuthenticationPresentationContextProviding: NSObjectProtocol { @MainActor func presentationAnchor(for: ASWebAuthenticationSession) -> ASPresentationAnchor }
open class ASWebAuthenticationSession: NSObject, @unchecked Sendable {
    public typealias CompletionHandler = (URL?, (any Error)?) -> Void
    public struct Callback: Sendable { let scheme: String?, host: String?, path: String?; public static func customScheme(_ s: String) -> Self { Self(scheme: s, host: nil, path: nil) }; public static func https(host: String, path: String) -> Self { Self(scheme: nil, host: host, path: path) }; public func matchesURL(_ u: URL) -> Bool { scheme.map { u.scheme?.lowercased() == $0.lowercased() } ?? (u.scheme == "https" && u.host() == host && u.path() == path) } }
    private let end: CompletionHandler, url: URL, callback: Callback?
    open weak var presentationContextProvider: (any ASWebAuthenticationPresentationContextProviding)?
    open var prefersEphemeralWebBrowserSession = false, additionalHeaderFields: [String: String]?
    public init(url: URL, callbackURLScheme: String?, completionHandler f: @escaping CompletionHandler) { (self.url, callback, end) = (url, callbackURLScheme.map { .customScheme($0) }, f) }
    public init(url: URL, callback: Callback, completionHandler f: @escaping CompletionHandler) { (self.url, self.callback, end) = (url, callback, f) }
    open var canStart: Bool { presentationContextProvider != nil && step == .new }
    private enum Step { case new, asks, shows, over }
    private var step = Step.new
    private var page: UINavigationController?
    /// Safari asks before the page sees its cookies, and shows it on a sheet over the app until the page goes to the address that the app waits for.
    @discardableResult open func start() -> Bool {
        guard let by = presentationContextProvider else { let f = end; DispatchQueue.main.async { f(nil, ASWebAuthenticationSessionError(.presentationContextNotProvided)) }; return false }
        guard step == .new, ["http", "https"].contains(url.scheme?.lowercased()) else { return false }
        step = .asks
        MainActor.assumeIsolated {
            let anchor = by.presentationAnchor(for: self)
            guard !prefersEphemeralWebBrowserSession, let ask = _Permissions.show else { return shows(anchor) }
            let info = Bundle.main.infoDictionary, name = info?["CFBundleDisplayName"] as? String ?? info?["CFBundleName"] as? String ?? ""
            ask("sign in", "“\(name)” Wants to Use “\(url.host() ?? "")” to Sign In", "This allows the app and website to share information about you.", ["Cancel", "Continue"]) { n in
                MainActor.assumeIsolated { if self.step == .asks { if n == 1 { self.shows(anchor) } else { self.ends(nil) } } }
            }
        }
        return true
    }
    @MainActor private func shows(_ on: ASPresentationAnchor) {
        guard var over = on.rootViewController else { step = .over; return end(nil, ASWebAuthenticationSessionError(.presentationContextInvalid)) }
        while let next = over.presentedViewController { over = next }
        step = .shows
        let c = PageScreen(prefersEphemeralWebBrowserSession ? .none : .safari), bars = UINavigationController(rootViewController: c)
        c.ending = .cancel
        c.ends = { self.ends(nil) }
        c.takes = { u in guard self.awaits(u) else { return false }; self.ends(u); return true }
        bars.setToolbarHidden(false, animated: false)
        bars.isModalInPresentation = true
        page = bars
        var r = URLRequest(url: url)
        for (k, v) in additionalHeaderFields ?? [:] { r.setValue(v, forHTTPHeaderField: k) }
        c.web.load(r)
        over.present(bars, animated: true)
    }
    /// Without a scheme of its own it is any that the app has.
    private func awaits(_ u: URL) -> Bool {
        if let callback { return callback.matchesURL(u) }
        let all = Bundle.main.infoDictionary?["CFBundleURLTypes"] as? [[String: Any]] ?? []
        return all.contains { ($0["CFBundleURLSchemes"] as? [String] ?? []).contains { $0.lowercased() == u.scheme?.lowercased() } }
    }
    @MainActor private func ends(_ u: URL?) {
        guard step == .asks || step == .shows else { return }
        step = .over
        page?.dismiss(animated: true)
        page = nil
        end(u, u == nil ? ASWebAuthenticationSessionError(.canceledLogin) : nil)
    }
    open func cancel() { MainActor.assumeIsolated { ends(nil) } }
}

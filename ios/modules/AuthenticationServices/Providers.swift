import Foundation
import UIKit

// An app that keeps passwords for the others. What the phone would hand it and what it hands back are here; nothing ever calls it, as
// nobody has turned one on in the settings of this phone.

// MARK: What it knows

open class ASCredentialServiceIdentifier: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    @_foreign public enum IdentifierType: Int, Sendable { case domain, URL, app }
    public let identifier: String, type: IdentifierType, displayName: String?
    public init(identifier: String, type: IdentifierType) { (self.identifier, self.type, displayName) = (identifier, type, nil) }
    public init(identifier: String, type: IdentifierType, displayName: String) { (self.identifier, self.type, self.displayName) = (identifier, type, displayName) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let s = _word(c, "identifier") else { return nil }; (identifier, type, displayName) = (s, IdentifierType(rawValue: c.decodeInteger(forKey: "type")) ?? .domain, _word(c, "displayName")) }
    open func encode(with c: NSCoder) { c.encode(identifier, forKey: "identifier"); c.encode(type.rawValue, forKey: "type"); c.encode(displayName, forKey: "displayName") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
public protocol ASCredentialIdentity: NSObjectProtocol {
    var serviceIdentifier: ASCredentialServiceIdentifier { get }
    var user: String { get }
    var recordIdentifier: String? { get }
    var rank: Int { get set }
}
open class ASPasswordCredentialIdentity: NSObject, ASCredentialIdentity, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let serviceIdentifier: ASCredentialServiceIdentifier, user: String, recordIdentifier: String?
    open var rank = 0
    public init(serviceIdentifier: ASCredentialServiceIdentifier, user: String, recordIdentifier: String?) { (self.serviceIdentifier, self.user, self.recordIdentifier) = (serviceIdentifier, user, recordIdentifier) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let s = c.decodeObject(of: ASCredentialServiceIdentifier.self, forKey: "serviceIdentifier"), let u = _word(c, "user") else { return nil }; (serviceIdentifier, user, recordIdentifier, rank) = (s, u, _word(c, "recordIdentifier"), c.decodeInteger(forKey: "rank")) }
    open func encode(with c: NSCoder) { c.encode(serviceIdentifier, forKey: "serviceIdentifier"); c.encode(user, forKey: "user"); c.encode(recordIdentifier, forKey: "recordIdentifier"); c.encode(rank, forKey: "rank") }
    open func copy(with zone: NSZone? = nil) -> Any { let n = ASPasswordCredentialIdentity(serviceIdentifier: serviceIdentifier, user: user, recordIdentifier: recordIdentifier); n.rank = rank; return n }
}
open class ASOneTimeCodeCredentialIdentity: NSObject, ASCredentialIdentity, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let serviceIdentifier: ASCredentialServiceIdentifier, label: String, recordIdentifier: String?
    open var rank = 0
    open var user: String { label }
    public init(serviceIdentifier: ASCredentialServiceIdentifier, label: String, recordIdentifier: String?) { (self.serviceIdentifier, self.label, self.recordIdentifier) = (serviceIdentifier, label, recordIdentifier) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let s = c.decodeObject(of: ASCredentialServiceIdentifier.self, forKey: "serviceIdentifier"), let u = _word(c, "label") else { return nil }; (serviceIdentifier, label, recordIdentifier, rank) = (s, u, _word(c, "recordIdentifier"), c.decodeInteger(forKey: "rank")) }
    open func encode(with c: NSCoder) { c.encode(serviceIdentifier, forKey: "serviceIdentifier"); c.encode(label, forKey: "label"); c.encode(recordIdentifier, forKey: "recordIdentifier"); c.encode(rank, forKey: "rank") }
    open func copy(with zone: NSZone? = nil) -> Any { let n = ASOneTimeCodeCredentialIdentity(serviceIdentifier: serviceIdentifier, label: label, recordIdentifier: recordIdentifier); n.rank = rank; return n }
}
open class ASPasskeyCredentialIdentity: NSObject, ASCredentialIdentity, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let relyingPartyIdentifier: String, userName: String, credentialID: Data, userHandle: Data, recordIdentifier: String?
    open var rank = 0
    open var user: String { userName }
    /// The site that it is for, as a domain
    public let serviceIdentifier: ASCredentialServiceIdentifier
    public init(relyingPartyIdentifier r: String, userName: String, credentialID: Data, userHandle: Data, recordIdentifier: String? = nil) { (relyingPartyIdentifier, self.userName, self.credentialID, self.userHandle, self.recordIdentifier) = (r, userName, credentialID, userHandle, recordIdentifier); serviceIdentifier = ASCredentialServiceIdentifier(identifier: r, type: .domain) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let r = _word(c, "relyingPartyIdentifier"), let u = _word(c, "userName"), let i = _data(c, "credentialID"), let h = _data(c, "userHandle") else { return nil }; (relyingPartyIdentifier, userName, credentialID, userHandle, recordIdentifier, rank) = (r, u, i, h, _word(c, "recordIdentifier"), c.decodeInteger(forKey: "rank")); serviceIdentifier = ASCredentialServiceIdentifier(identifier: r, type: .domain) }
    open func encode(with c: NSCoder) { for (k, v) in ["relyingPartyIdentifier": relyingPartyIdentifier, "userName": userName, "recordIdentifier": recordIdentifier] { c.encode(v, forKey: k) }; c.encode(credentialID, forKey: "credentialID"); c.encode(userHandle, forKey: "userHandle"); c.encode(rank, forKey: "rank") }
    open func copy(with zone: NSZone? = nil) -> Any { let n = ASPasskeyCredentialIdentity(relyingPartyIdentifier: relyingPartyIdentifier, userName: userName, credentialID: credentialID, userHandle: userHandle, recordIdentifier: recordIdentifier); n.rank = rank; return n }
}

// MARK: What it is asked

@_foreign public enum ASCredentialRequestType: Int, Sendable { case password, passkeyAssertion, passkeyRegistration, oneTimeCode }
public protocol ASCredentialRequest: NSObjectProtocol, NSSecureCoding, NSCopying { var type: ASCredentialRequestType { get }; var credentialIdentity: any ASCredentialIdentity { get } }
open class ASPasswordCredentialRequest: NSObject, ASCredentialRequest {
    private let who: ASPasswordCredentialIdentity
    open var type: ASCredentialRequestType { .password }
    open var credentialIdentity: any ASCredentialIdentity { who }
    public init(credentialIdentity: ASPasswordCredentialIdentity) { who = credentialIdentity }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let w = c.decodeObject(of: ASPasswordCredentialIdentity.self, forKey: "credentialIdentity") else { return nil }; who = w }
    open func encode(with c: NSCoder) { c.encode(who, forKey: "credentialIdentity") }
    open func copy(with zone: NSZone? = nil) -> Any { ASPasswordCredentialRequest(credentialIdentity: who) }
}
open class ASOneTimeCodeCredentialRequest: NSObject, ASCredentialRequest {
    private let who: ASOneTimeCodeCredentialIdentity
    open var type: ASCredentialRequestType { .oneTimeCode }
    open var credentialIdentity: any ASCredentialIdentity { who }
    public init(credentialIdentity: ASOneTimeCodeCredentialIdentity) { who = credentialIdentity }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let w = c.decodeObject(of: ASOneTimeCodeCredentialIdentity.self, forKey: "credentialIdentity") else { return nil }; who = w }
    open func encode(with c: NSCoder) { c.encode(who, forKey: "credentialIdentity") }
    open func copy(with zone: NSZone? = nil) -> Any { ASOneTimeCodeCredentialRequest(credentialIdentity: who) }
}
public struct ASPasskeyAssertionCredentialExtensionInput { public let largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput?; public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput? = nil) { (self.largeBlob, self.prf) = (largeBlob, prf) } }
public struct ASPasskeyRegistrationCredentialExtensionInput { public let largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput?, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput?; public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput? = nil) { (self.largeBlob, self.prf) = (largeBlob, prf) } }
public struct ASPasskeyAssertionCredentialExtensionOutput { public let largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput?; public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput? = nil) { (self.largeBlob, self.prf) = (largeBlob, prf) } }
public struct ASPasskeyRegistrationCredentialExtensionOutput { public let largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput?, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput?; public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput? = nil) { (self.largeBlob, self.prf) = (largeBlob, prf) } }
public enum ASPasskeyCredentialExtensionInput { case none, assertion(ASPasskeyAssertionCredentialExtensionInput), registration(ASPasskeyRegistrationCredentialExtensionInput) }
open class ASPasskeyCredentialRequest: NSObject, ASCredentialRequest {
    private let who: ASPasskeyCredentialIdentity
    public let clientDataHash: Data, supportedAlgorithms: [ASCOSEAlgorithmIdentifier], type: ASCredentialRequestType, extensionInput: ASPasskeyCredentialExtensionInput
    open var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference
    public internal(set) var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]?
    open var credentialIdentity: any ASCredentialIdentity { who }
    private init(_ w: ASPasskeyCredentialIdentity, _ h: Data, _ v: ASAuthorizationPublicKeyCredentialUserVerificationPreference, _ a: [ASCOSEAlgorithmIdentifier], _ t: ASCredentialRequestType, _ e: ASPasskeyCredentialExtensionInput) { (who, clientDataHash, userVerificationPreference, supportedAlgorithms, type, extensionInput) = (w, h, v, a, t, e) }
    public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [ASCOSEAlgorithmIdentifier]) { self.init(credentialIdentity, clientDataHash, userVerificationPreference, supportedAlgorithms, .passkeyAssertion, .none) }
    public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [NSNumber]) { self.init(credentialIdentity: credentialIdentity, clientDataHash: clientDataHash, userVerificationPreference: userVerificationPreference, supportedAlgorithms: supportedAlgorithms.map { ASCOSEAlgorithmIdentifier($0.intValue) }) }
    public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [ASCOSEAlgorithmIdentifier], extensionInput e: ASPasskeyAssertionCredentialExtensionInput?) { self.init(credentialIdentity, clientDataHash, userVerificationPreference, supportedAlgorithms, .passkeyAssertion, e.map { .assertion($0) } ?? .none) }
    public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [ASCOSEAlgorithmIdentifier], extensionInput e: ASPasskeyRegistrationCredentialExtensionInput?) { self.init(credentialIdentity, clientDataHash, userVerificationPreference, supportedAlgorithms, .passkeyRegistration, e.map { .registration($0) } ?? .none) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { unready("a request for a passkey out of an archive") }
    open func encode(with: NSCoder) { unready("a request for a passkey in an archive") }
    open func copy(with zone: NSZone? = nil) -> Any { let n = ASPasskeyCredentialRequest(who, clientDataHash, userVerificationPreference, supportedAlgorithms, type, extensionInput); n.excludedCredentials = excludedCredentials; return n }
}
/// Only the phone makes one.
open class ASPasskeyCredentialRequestParameters: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let relyingPartyIdentifier: String, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, allowedCredentials: [Data]
    public var extensionInput: ASPasskeyAssertionCredentialExtensionInput? { nil }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { unready("the parameters of a request for a passkey out of an archive") }
    open func encode(with: NSCoder) {}
    open func copy(with zone: NSZone? = nil) -> Any { self }
}

// MARK: What it gives

open class ASOneTimeCodeCredential: NSObject, ASAuthorizationCredential, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let code: String
    public init(code: String) { self.code = code }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let s = _word(c, "code") else { return nil }; code = s }
    open func encode(with c: NSCoder) { c.encode(code, forKey: "code") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class ASPasskeyAssertionCredential: NSObject, ASAuthorizationCredential, NSSecureCoding, NSCopying {
    public let userHandle: Data, relyingParty: String, signature: Data, clientDataHash: Data, authenticatorData: Data, credentialID: Data
    public var extensionOutput: ASPasskeyAssertionCredentialExtensionOutput?
    public init(userHandle: Data, relyingParty: String, signature: Data, clientDataHash: Data, authenticatorData: Data, credentialID: Data) { (self.userHandle, self.relyingParty, self.signature, self.clientDataHash, self.authenticatorData, self.credentialID) = (userHandle, relyingParty, signature, clientDataHash, authenticatorData, credentialID) }
    public convenience init(userHandle: Data, relyingParty: String, signature: Data, clientDataHash: Data, authenticatorData: Data, credentialID: Data, extensionOutput e: ASPasskeyAssertionCredentialExtensionOutput?) { self.init(userHandle: userHandle, relyingParty: relyingParty, signature: signature, clientDataHash: clientDataHash, authenticatorData: authenticatorData, credentialID: credentialID); extensionOutput = e }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let r = _word(c, "relyingParty"), let h = _data(c, "userHandle"), let s = _data(c, "signature"), let d = _data(c, "clientDataHash"), let a = _data(c, "authenticatorData"), let i = _data(c, "credentialID") else { return nil }; (userHandle, relyingParty, signature, clientDataHash, authenticatorData, credentialID) = (h, r, s, d, a, i) }
    open func encode(with c: NSCoder) { c.encode(relyingParty, forKey: "relyingParty"); for (k, v) in ["userHandle": userHandle, "signature": signature, "clientDataHash": clientDataHash, "authenticatorData": authenticatorData, "credentialID": credentialID] { c.encode(v, forKey: k) } }
    open func copy(with zone: NSZone? = nil) -> Any { ASPasskeyAssertionCredential(userHandle: userHandle, relyingParty: relyingParty, signature: signature, clientDataHash: clientDataHash, authenticatorData: authenticatorData, credentialID: credentialID, extensionOutput: extensionOutput) }
}
open class ASPasskeyRegistrationCredential: NSObject, ASAuthorizationCredential, NSSecureCoding, NSCopying {
    public let relyingParty: String, clientDataHash: Data, credentialID: Data, attestationObject: Data
    public var extensionOutput: ASPasskeyRegistrationCredentialExtensionOutput?
    public init(relyingParty: String, clientDataHash: Data, credentialID: Data, attestationObject: Data) { (self.relyingParty, self.clientDataHash, self.credentialID, self.attestationObject) = (relyingParty, clientDataHash, credentialID, attestationObject) }
    public convenience init(relyingParty: String, clientDataHash: Data, credentialID: Data, attestationObject: Data, extensionOutput e: ASPasskeyRegistrationCredentialExtensionOutput?) { self.init(relyingParty: relyingParty, clientDataHash: clientDataHash, credentialID: credentialID, attestationObject: attestationObject); extensionOutput = e }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let r = _word(c, "relyingParty"), let d = _data(c, "clientDataHash"), let i = _data(c, "credentialID"), let a = _data(c, "attestationObject") else { return nil }; (relyingParty, clientDataHash, credentialID, attestationObject) = (r, d, i, a) }
    open func encode(with c: NSCoder) { c.encode(relyingParty, forKey: "relyingParty"); for (k, v) in ["clientDataHash": clientDataHash, "credentialID": credentialID, "attestationObject": attestationObject] { c.encode(v, forKey: k) } }
    open func copy(with zone: NSZone? = nil) -> Any { ASPasskeyRegistrationCredential(relyingParty: relyingParty, clientDataHash: clientDataHash, credentialID: credentialID, attestationObject: attestationObject, extensionOutput: extensionOutput) }
}

// MARK: Passwords that are made and kept

open class ASGeneratedPassword: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public struct Kind: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let passphrase = Self("passphrase"), strong = Self("strong"), alphanumeric = Self("alphanumeric") }
    public let kind: Kind, value: String
    public init(kind: Kind, value: String) { (self.kind, self.value) = (kind, value) }
    /// What the phone calls one of the kind, in the words of its system
    open var localizedName: String { unready("the name of a kind of password") }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let k = _word(c, "kind"), let v = _word(c, "value") else { return nil }; (kind, value) = (Kind(k), v) }
    open func encode(with c: NSCoder) { c.encode(kind.rawValue, forKey: "kind"); c.encode(value, forKey: "value") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class ASGeneratePasswordsRequest: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let serviceIdentifier: ASCredentialServiceIdentifier, passwordFieldPasswordRules: String?, confirmPasswordFieldPasswordRules: String?, passwordRulesFromQuirks: String?
    public init(serviceIdentifier: ASCredentialServiceIdentifier, passwordFieldPasswordRules a: String?, confirmPasswordFieldPasswordRules b: String?, passwordRulesFromQuirks c: String?) { self.serviceIdentifier = serviceIdentifier; (passwordFieldPasswordRules, confirmPasswordFieldPasswordRules, passwordRulesFromQuirks) = (a, b, c) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let s = c.decodeObject(of: ASCredentialServiceIdentifier.self, forKey: "serviceIdentifier") else { return nil }; (serviceIdentifier, passwordFieldPasswordRules, confirmPasswordFieldPasswordRules, passwordRulesFromQuirks) = (s, _word(c, "passwordFieldPasswordRules"), _word(c, "confirmPasswordFieldPasswordRules"), _word(c, "passwordRulesFromQuirks")) }
    open func encode(with c: NSCoder) { c.encode(serviceIdentifier, forKey: "serviceIdentifier"); for (k, v) in ["passwordFieldPasswordRules": passwordFieldPasswordRules, "confirmPasswordFieldPasswordRules": confirmPasswordFieldPasswordRules, "passwordRulesFromQuirks": passwordRulesFromQuirks] { c.encode(v, forKey: k) } }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class ASSavePasswordRequest: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    @_foreign public enum Event: Int, Sendable { case userInitiated, formDidDisappear, generatedPasswordFilled }
    public let serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, title: String?, sessionID: String, event: Event, passwordKind: ASGeneratedPassword.Kind?
    public init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, title: String?, sessionID: String, event: Event, passwordKind: ASGeneratedPassword.Kind?) { (self.serviceIdentifier, self.credential, self.title, self.sessionID, self.event, self.passwordKind) = (serviceIdentifier, credential, title, sessionID, event, passwordKind) }
    public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, title: String?, sessionID: String, event: Event) { self.init(serviceIdentifier: serviceIdentifier, credential: credential, title: title, sessionID: sessionID, event: event, passwordKind: nil) }
    public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, sessionID: String, event: Event) { self.init(serviceIdentifier: serviceIdentifier, credential: credential, title: nil, sessionID: sessionID, event: event, passwordKind: nil) }
    public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, sessionID: String, event: Event, passwordKind: ASGeneratedPassword.Kind?) { self.init(serviceIdentifier: serviceIdentifier, credential: credential, title: nil, sessionID: sessionID, event: event, passwordKind: passwordKind) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let s = c.decodeObject(of: ASCredentialServiceIdentifier.self, forKey: "serviceIdentifier"), let p = c.decodeObject(of: ASPasswordCredential.self, forKey: "credential"), let i = _word(c, "sessionID"), let e = Event(rawValue: c.decodeInteger(forKey: "event")) else { return nil }; (serviceIdentifier, credential, title, sessionID, event, passwordKind) = (s, p, _word(c, "title"), i, e, _word(c, "passwordKind").map { ASGeneratedPassword.Kind($0) }) }
    open func encode(with c: NSCoder) { c.encode(serviceIdentifier, forKey: "serviceIdentifier"); c.encode(credential, forKey: "credential"); for (k, v) in ["title": title, "sessionID": sessionID, "passwordKind": passwordKind?.rawValue] { c.encode(v, forKey: k) }; c.encode(event.rawValue, forKey: "event") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}

// MARK: The extension

public let ASExtensionErrorDomain = "ASExtensionErrorDomain", ASExtensionLocalizedFailureReasonErrorKey = "ASExtensionLocalizedFailureReasonErrorKey", ASCredentialIdentityStoreErrorDomain = "ASCredentialIdentityStoreErrorDomain"
public struct ASExtensionError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("ASExtensionError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = ASExtensionError; case failed = 0, userCanceled = 1, userInteractionRequired = 100, credentialIdentityNotFound = 101, matchedExcludedCredential = 102 }
    public static var errorDomain: String { ASExtensionErrorDomain }
    public static let failed = Code.failed, userCanceled = Code.userCanceled, userInteractionRequired = Code.userInteractionRequired, credentialIdentityNotFound = Code.credentialIdentityNotFound, matchedExcludedCredential = Code.matchedExcludedCredential
}
/// What an extension speaks to. An app that is opened by itself has none, so nobody hears any of this.
open class ASCredentialProviderExtensionContext: NSExtensionContext, @unchecked Sendable {
    private func nobody() -> Never { unready("what an extension for passwords gives back: nothing has asked it") }
    open func completeRequest(withSelectedCredential: ASPasswordCredential, completionHandler: ((Bool) -> Void)? = nil) { nobody() }
    open func completeAssertionRequest(using: ASPasskeyAssertionCredential, completionHandler: (@Sendable (Bool) -> Void)? = nil) { nobody() }
    open func completeRegistrationRequest(using: ASPasskeyRegistrationCredential, completionHandler: (@Sendable (Bool) -> Void)? = nil) { nobody() }
    open func completeOneTimeCodeRequest(using: ASOneTimeCodeCredential, completionHandler: (@Sendable (Bool) -> Void)? = nil) { nobody() }
    open func completeRequest(withTextToInsert: String, completionHandler: (@Sendable (Bool) -> Void)? = nil) { nobody() }
    open func completeGeneratePasswordRequest(results: [ASGeneratedPassword], completionHandler: (@Sendable (Bool) -> Void)? = nil) { nobody() }
    open func completeSavePasswordRequest(completionHandler: (@Sendable (Bool) -> Void)? = nil) { nobody() }
    open func completeExtensionConfigurationRequest() { nobody() }
    open override func cancelRequest(withError: any Error) { nobody() }
}
/// The screen of such an extension: each of these is for it to say, and the phone to call.
open class ASCredentialProviderViewController: UIViewController {
    open override var extensionContext: ASCredentialProviderExtensionContext { unready("the context of an extension for passwords: nothing has asked it") }
    open func prepareCredentialList(for: [ASCredentialServiceIdentifier]) {}
    open func prepareCredentialList(for: [ASCredentialServiceIdentifier], requestParameters: ASPasskeyCredentialRequestParameters) {}
    open func prepareOneTimeCodeCredentialList(for: [ASCredentialServiceIdentifier]) {}
    open func provideCredentialWithoutUserInteraction(for: ASPasswordCredentialIdentity) {}
    open func provideCredentialWithoutUserInteraction(for: any ASCredentialRequest) {}
    open func prepareInterfaceToProvideCredential(for: ASPasswordCredentialIdentity) {}
    open func prepareInterfaceToProvideCredential(for: any ASCredentialRequest) {}
    open func prepareInterfaceForExtensionConfiguration() {}
    open func prepareInterface(forPasskeyRegistration: any ASCredentialRequest) {}
    open func performWithoutUserInteractionIfPossible(passkeyRegistration: ASPasskeyCredentialRequest) {}
    open func prepareInterfaceForUserChoosingTextToInsert() {}
    open func performWithoutUserInteraction(generatePasswordsRequest: ASGeneratePasswordsRequest) {}
    open func performWithoutUserInteractionIfPossible(savePasswordRequest: ASSavePasswordRequest) {}
    open func prepareInterface(for: ASSavePasswordRequest) {}
    open func prepareInterface(for: ASGeneratePasswordsRequest) {}
    open func reportUnknownPublicKeyCredential(forRelyingParty: String, credentialID: Data) {}
    open func reportAllAcceptedPublicKeyCredentials(forRelyingParty: String, userHandle: Data, acceptedCredentialIDs: [Data]) {}
    open func reportPublicKeyCredentialUpdate(forRelyingParty: String, userHandle: Data, newName: String) {}
    open func reportUnusedPasswordCredential(forDomain: String, userName: String) {}
}

// MARK: What the keyboard would offer

public struct ASCredentialIdentityStoreError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("ASCredentialIdentityStoreError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = ASCredentialIdentityStoreError; case internalError = 0, storeDisabled, storeBusy }
    public static var errorDomain: String { ASCredentialIdentityStoreErrorDomain }
    public static let internalError = Code.internalError, storeDisabled = Code.storeDisabled, storeBusy = Code.storeBusy
}
open class ASCredentialIdentityStoreState: NSObject, @unchecked Sendable { open var isEnabled: Bool { false }; open var supportsIncrementalUpdates: Bool { false } }
/// Nobody has turned the app's extension on, so its store is closed, as it is for a new app on a phone.
open class ASCredentialIdentityStore: NSObject, @unchecked Sendable {
    public struct IdentityTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static var password: Self { Self(rawValue: 1) }; public static var passkey: Self { Self(rawValue: 2) }; public static var oneTimeCode: Self { Self(rawValue: 4) } }
    public typealias Ends = @Sendable (Bool, (any Error)?) -> Void
    private static let one = ASCredentialIdentityStore()
    open class var shared: ASCredentialIdentityStore { one }
    private func closed(_ f: Ends?) { if let f { DispatchQueue.global().async { f(false, ASCredentialIdentityStoreError(.storeDisabled)) } } }
    open func getState(_ f: @escaping @Sendable (ASCredentialIdentityStoreState) -> Void) { DispatchQueue.global().async { f(ASCredentialIdentityStoreState()) } }
    open func state() async -> ASCredentialIdentityStoreState { ASCredentialIdentityStoreState() }
    open func credentialIdentities(forService: ASCredentialServiceIdentifier? = nil, credentialIdentityTypes: IdentityTypes = []) async -> [any ASCredentialIdentity] { [] }
    open func saveCredentialIdentities(_ all: [ASPasswordCredentialIdentity], completion: Ends? = nil) { closed(completion) }
    open func saveCredentialIdentities(_ all: [any ASCredentialIdentity], completion: Ends? = nil) { closed(completion) }
    open func removeCredentialIdentities(_ all: [ASPasswordCredentialIdentity], completion: Ends? = nil) { closed(completion) }
    open func removeCredentialIdentities(_ all: [any ASCredentialIdentity], completion: Ends? = nil) { closed(completion) }
    open func removeAllCredentialIdentities(_ completion: Ends? = nil) { closed(completion) }
    open func replaceCredentialIdentities(with all: [ASPasswordCredentialIdentity], completion: Ends? = nil) { closed(completion) }
    open func replaceCredentialIdentities(_ all: [any ASCredentialIdentity], completion: Ends? = nil) { closed(completion) }
    @discardableResult open func saveCredentialIdentities(_ all: [any ASCredentialIdentity]) async throws -> Bool { throw ASCredentialIdentityStoreError(.storeDisabled) }
    @discardableResult open func removeCredentialIdentities(_ all: [any ASCredentialIdentity]) async throws -> Bool { throw ASCredentialIdentityStoreError(.storeDisabled) }
    @discardableResult open func removeAllCredentialIdentities() async throws -> Bool { throw ASCredentialIdentityStoreError(.storeDisabled) }
    @discardableResult open func replaceCredentialIdentities(_ all: [any ASCredentialIdentity]) async throws -> Bool { throw ASCredentialIdentityStoreError(.storeDisabled) }
}
/// The page of the settings for it: an app is left for it, as for its own.
open class ASSettingsHelper: NSObject {
    private static func opens(_ f: (@Sendable ((any Error)?) -> Void)?) { DispatchQueue.main.async { UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) { _ in f?(nil) } } }
    open class func openCredentialProviderAppSettings(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { opens(f) }
    open class func openVerificationCodeAppSettings(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { opens(f) }
    open class func openCredentialProviderAppSettings() async throws { await withCheckedContinuation { c in opens { _ in c.resume() } } }
    open class func openVerificationCodeAppSettings() async throws { await withCheckedContinuation { c in opens { _ in c.resume() } } }
    /// Nothing to turn on: an app's extensions aren't part of what runs here.
    open class func requestToTurnOnCredentialProviderExtension(completionHandler f: @escaping @Sendable (Bool) -> Void) { DispatchQueue.main.async { f(false) } }
    open class func requestToTurnOnCredentialProviderExtension() async -> Bool { false }
}

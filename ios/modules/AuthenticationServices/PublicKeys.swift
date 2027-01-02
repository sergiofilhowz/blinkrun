@_exported import CryptoKit
import LocalAuthentication
import UIKit

// Passkeys and keys on a stick: what is asked for, and what would come back. This phone has neither a code nor an account to keep a
// passkey in, and nobody holds a stick to it, so nothing ever does: whoever asks is told that it didn't work.

/// What of one of these classes is written down is read back by the names of its properties.
func _data(_ c: NSCoder, _ k: String) -> Data? { c.decodeObject(of: NSData.self, forKey: k) as Data? }
func _word(_ c: NSCoder, _ k: String) -> String? { c.decodeObject(of: NSString.self, forKey: k) as String? }

// MARK: What they have in common

public protocol ASPublicKeyCredential: ASAuthorizationCredential, NSSecureCoding, NSCopying { var rawClientDataJSON: Data { get }; var credentialID: Data { get } }
public protocol ASAuthorizationPublicKeyCredentialAssertion: ASPublicKeyCredential { var rawAuthenticatorData: Data! { get }; var userID: Data! { get }; var signature: Data! { get } }
public protocol ASAuthorizationPublicKeyCredentialRegistration: ASPublicKeyCredential { var rawAttestationObject: Data? { get } }
public protocol ASAuthorizationPublicKeyCredentialDescriptor: NSObjectProtocol, NSSecureCoding, NSCopying { var credentialID: Data { get set } }
public protocol ASAuthorizationPublicKeyCredentialAssertionRequest: NSObjectProtocol, NSSecureCoding, NSCopying {
    var challenge: Data { get set }
    var relyingPartyIdentifier: String { get set }
    var allowedCredentials: [any ASAuthorizationPublicKeyCredentialDescriptor] { get set }
    var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference { get set }
    /// Those of the class, which are all of one kind
    var _allowed: [any ASAuthorizationPublicKeyCredentialDescriptor] { get set }
}
extension ASAuthorizationPublicKeyCredentialAssertionRequest { public var allowedCredentials: [any ASAuthorizationPublicKeyCredentialDescriptor] { get { _allowed } set { _allowed = newValue } } }
public protocol ASAuthorizationPublicKeyCredentialRegistrationRequest: NSObjectProtocol, NSSecureCoding, NSCopying {
    var relyingPartyIdentifier: String { get }
    var userID: Data { get set }
    var name: String { get set }
    var displayName: String? { get set }
    var challenge: Data { get set }
    var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference { get set }
    var attestationPreference: ASAuthorizationPublicKeyCredentialAttestationKind { get set }
}
public struct ASAuthorizationPublicKeyCredentialUserVerificationPreference: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let preferred = Self("preferred"), required = Self("required"), discouraged = Self("discouraged") }
public struct ASAuthorizationPublicKeyCredentialAttestationKind: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let none = Self("none"), direct = Self("direct"), indirect = Self("indirect"), enterprise = Self("enterprise") }
public struct ASAuthorizationPublicKeyCredentialResidentKeyPreference: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let discouraged = Self("discouraged"), preferred = Self("preferred"), required = Self("required") }
@_foreign public enum ASAuthorizationPublicKeyCredentialAttachment: Int, Sendable { case platform, crossPlatform }
/// The numbers of COSE, as its registry has them
public struct ASCOSEAlgorithmIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(_ n: Int) { rawValue = n }; public init(rawValue: Int) { self.rawValue = rawValue }; public static var ES256: Self { Self(-7) } }
public struct ASCOSEEllipticCurveIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(_ n: Int) { rawValue = n }; public init(rawValue: Int) { self.rawValue = rawValue }; public static var P256: Self { Self(1) } }
open class ASAuthorizationPublicKeyCredentialParameters: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let algorithm: ASCOSEAlgorithmIdentifier
    public init(algorithm: ASCOSEAlgorithmIdentifier) { self.algorithm = algorithm }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { algorithm = ASCOSEAlgorithmIdentifier(c.decodeInteger(forKey: "algorithm")) }
    open func encode(with c: NSCoder) { c.encode(algorithm.rawValue, forKey: "algorithm") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}
public struct ASPublicKeyCredentialClientData: Sendable {
    public enum CrossOriginValue: Sendable { case sameOriginWithAncestors, crossOrigin }
    public var challenge: Data, origin: String, topOrigin: String?, crossOrigin: CrossOriginValue?
    public init(challenge: Data, origin: String, topOrigin: String? = nil, crossOrigin: CrossOriginValue? = nil) { (self.challenge, self.origin, self.topOrigin, self.crossOrigin) = (challenge, origin, topOrigin, crossOrigin) }
}
@_foreign public enum ASPublicKeyCredentialClientDataCrossOriginValue: Int, Sendable { case notSet, crossOrigin, sameOriginWithAncestors }

// MARK: A large blob, and the function that only the key knows

public struct ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput {
    public enum Operation { case read, write(Data) }
    public var operation: Operation
    public static var read: Self { Self(operation: .read) }
    public static func write(_ d: Data) -> Self { Self(operation: .write(d)) }
}
public struct ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput {
    public enum OperationResult { case read(data: Data?), write(success: Bool) }
    public var result: OperationResult
    public static func read(data: Data?) -> Self { Self(result: .read(data: data)) }
    public static func write(success: Bool) -> Self { Self(result: .write(success: success)) }
}
public struct ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput {
    public enum SupportRequirement { case required, preferred }
    public var supportRequirement: SupportRequirement
    public static var supportRequired: Self { Self(supportRequirement: .required) }
    public static var supportPreferred: Self { Self(supportRequirement: .preferred) }
}
public struct ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput {
    public var isSupported: Bool
    public static var supported: Self { Self(isSupported: true) }
    public static var unsupported: Self { Self(isSupported: false) }
}
public struct ASAuthorizationPublicKeyCredentialPRFAssertionInput {
    public struct InputValues {
        public var saltInput1: Data, saltInput2: Data?
        public init(saltInput1: Data, saltInput2: Data? = nil) { (self.saltInput1, self.saltInput2) = (saltInput1, saltInput2) }
        public static func saltInput1(_ a: Data, saltInput2 b: Data? = nil) -> Self { Self(saltInput1: a, saltInput2: b) }
    }
    public let inputValues: InputValues?, perCredentialInputValues: [Data: InputValues]?
    public static func inputValues(_ v: InputValues, perCredentialInputValues each: [Data: InputValues]? = nil) -> Self { Self(inputValues: v, perCredentialInputValues: each) }
    public static func perCredentialInputValues(_ each: [Data: InputValues]) -> Self { Self(inputValues: nil, perCredentialInputValues: each) }
}
public struct ASAuthorizationPublicKeyCredentialPRFAssertionOutput {
    public let first: SymmetricKey, second: SymmetricKey?
    public init(first: SymmetricKey, second: SymmetricKey?) { (self.first, self.second) = (first, second) }
}
public struct ASAuthorizationPublicKeyCredentialPRFRegistrationInput {
    public typealias InputValues = ASAuthorizationPublicKeyCredentialPRFAssertionInput.InputValues
    public let shouldCheckForSupport: Bool, inputValues: InputValues?
    public static var checkForSupport: Self { Self(shouldCheckForSupport: true, inputValues: nil) }
    public static func inputValues(_ v: InputValues) -> Self { Self(shouldCheckForSupport: false, inputValues: v) }
}
public struct ASAuthorizationPublicKeyCredentialPRFRegistrationOutput {
    public let isSupported: Bool, first: SymmetricKey?, second: SymmetricKey?
    public static var supported: Self { Self(isSupported: true, first: nil, second: nil) }
    public static var unsupported: Self { Self(isSupported: false, first: nil, second: nil) }
    private init(isSupported: Bool, first: SymmetricKey?, second: SymmetricKey?) { (self.isSupported, self.first, self.second) = (isSupported, first, second) }
    public init(first: SymmetricKey, second: SymmetricKey?) { self.init(isSupported: true, first: first, second: second) }
}

// MARK: Passkeys

open class ASAuthorizationPlatformPublicKeyCredentialDescriptor: NSObject, ASAuthorizationPublicKeyCredentialDescriptor, @unchecked Sendable {
    public var credentialID: Data
    public init(credentialID: Data) { self.credentialID = credentialID }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let d = _data(c, "credentialID") else { return nil }; credentialID = d }
    open func encode(with c: NSCoder) { c.encode(credentialID, forKey: "credentialID") }
    open func copy(with zone: NSZone? = nil) -> Any { ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: credentialID) }
}
open class ASAuthorizationPlatformPublicKeyCredentialAssertionRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialAssertionRequest, ASAuthorizationWebBrowserPlatformPublicKeyCredentialAssertionRequest, ASAuthorizationWebBrowserExternallyAuthenticatableRequest, @unchecked Sendable {
    open var challenge = Data(), relyingPartyIdentifier = "", allowedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor] = [], userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred
    open var shouldShowHybridTransport = true, authenticatedContext: LAContext?
    public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput?
    public internal(set) var clientData: ASPublicKeyCredentialClientData?
    public var _allowed: [any ASAuthorizationPublicKeyCredentialDescriptor] { get { allowedCredentials } set { allowedCredentials = newValue.compactMap { $0 as? ASAuthorizationPlatformPublicKeyCredentialDescriptor } } }
    override func takes(_ o: ASAuthorizationRequest) { let o = o as! Self; (challenge, relyingPartyIdentifier, allowedCredentials, userVerificationPreference) = (o.challenge, o.relyingPartyIdentifier, o.allowedCredentials, o.userVerificationPreference); (shouldShowHybridTransport, authenticatedContext, largeBlob, prf, clientData) = (o.shouldShowHybridTransport, o.authenticatedContext, o.largeBlob, o.prf, o.clientData) }
}
open class ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialRegistrationRequest, ASAuthorizationWebBrowserPlatformPublicKeyCredentialRegistrationRequest, @unchecked Sendable {
    @_foreign public enum RequestStyle: Int, Sendable { case standard, conditional }
    open var challenge = Data(), relyingPartyIdentifier = "", name = "", userID = Data(), displayName: String?, userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, attestationPreference = ASAuthorizationPublicKeyCredentialAttestationKind.none
    open var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]?, shouldShowHybridTransport = true, requestStyle = RequestStyle.standard
    public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput?, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput?
    public internal(set) var clientData: ASPublicKeyCredentialClientData?
    override func takes(_ o: ASAuthorizationRequest) { let o = o as! Self; (challenge, relyingPartyIdentifier, name, userID, displayName) = (o.challenge, o.relyingPartyIdentifier, o.name, o.userID, o.displayName); (userVerificationPreference, attestationPreference, excludedCredentials, shouldShowHybridTransport, requestStyle) = (o.userVerificationPreference, o.attestationPreference, o.excludedCredentials, o.shouldShowHybridTransport, o.requestStyle); (largeBlob, prf, clientData) = (o.largeBlob, o.prf, o.clientData) }
}
open class ASAuthorizationPlatformPublicKeyCredentialProvider: NSObject, ASAuthorizationProvider, ASAuthorizationWebBrowserPlatformPublicKeyCredentialProvider, @unchecked Sendable {
    public let relyingPartyIdentifier: String
    public init(relyingPartyIdentifier r: String) { relyingPartyIdentifier = r }
    open func createCredentialAssertionRequest(challenge: Data) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { let r = ASAuthorizationPlatformPublicKeyCredentialAssertionRequest(self); (r.challenge, r.relyingPartyIdentifier) = (challenge, relyingPartyIdentifier); return r }
    open func createCredentialRegistrationRequest(challenge: Data, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { let r = ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest(self); (r.challenge, r.relyingPartyIdentifier, r.name, r.userID) = (challenge, relyingPartyIdentifier, name, userID); return r }
    open func createCredentialRegistrationRequest(challenge: Data, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { let r = createCredentialRegistrationRequest(challenge: challenge, name: name, userID: userID); r.requestStyle = requestStyle; return r }
}
/// What both kinds of an answer have: an app only ever gets one from the phone, or out of an archive.
open class _KeyAnswer: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let rawClientDataJSON: Data, credentialID: Data
    public class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let a = _data(c, "rawClientDataJSON"), let b = _data(c, "credentialID") else { return nil }; (rawClientDataJSON, credentialID) = (a, b) }
    public func encode(with c: NSCoder) { c.encode(rawClientDataJSON, forKey: "rawClientDataJSON"); c.encode(credentialID, forKey: "credentialID") }
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
open class _KeyAssertion: _KeyAnswer, ASAuthorizationPublicKeyCredentialAssertion, @unchecked Sendable {
    public let rawAuthenticatorData: Data!, signature: Data!, userID: Data!
    public required init?(coder c: NSCoder) { (rawAuthenticatorData, signature, userID) = (_data(c, "rawAuthenticatorData"), _data(c, "signature"), _data(c, "userID")); super.init(coder: c) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(rawAuthenticatorData, forKey: "rawAuthenticatorData"); c.encode(signature, forKey: "signature"); c.encode(userID, forKey: "userID") }
    public var prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput? { nil }
}
open class _KeyRegistration: _KeyAnswer, ASAuthorizationPublicKeyCredentialRegistration, @unchecked Sendable {
    public let rawAttestationObject: Data?
    public required init?(coder c: NSCoder) { rawAttestationObject = _data(c, "rawAttestationObject"); super.init(coder: c) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(rawAttestationObject, forKey: "rawAttestationObject") }
    public var prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput? { nil }
}
open class ASAuthorizationPlatformPublicKeyCredentialAssertion: _KeyAssertion, @unchecked Sendable {
    open var attachment: ASAuthorizationPublicKeyCredentialAttachment { .platform }
    public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput? { nil }
}
open class ASAuthorizationPlatformPublicKeyCredentialRegistration: _KeyRegistration, @unchecked Sendable {
    open var attachment: ASAuthorizationPublicKeyCredentialAttachment { .platform }
    public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput? { nil }
}

// MARK: Keys on a stick

open class ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor: NSObject, ASAuthorizationPublicKeyCredentialDescriptor, @unchecked Sendable {
    /// By the names that web pages have for them
    public struct Transport: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(_ s: String) { rawValue = s }; public init(rawValue: String) { self.rawValue = rawValue }; public static let usb = Self("usb"), nfc = Self("nfc"), bluetooth = Self("ble"); public static var allSupported: [Self] { [usb, nfc, bluetooth] } }
    public var credentialID: Data, transports: [Transport]
    public init(credentialID: Data, transports: [Transport]) { (self.credentialID, self.transports) = (credentialID, transports) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { guard let d = _data(c, "credentialID") else { return nil }; credentialID = d; transports = (c.decodeObject(of: [NSArray.self, NSString.self], forKey: "transports") as? [String] ?? []).map { Transport($0) } }
    open func encode(with c: NSCoder) { c.encode(credentialID, forKey: "credentialID"); c.encode(transports.map { $0.rawValue }, forKey: "transports") }
    open func copy(with zone: NSZone? = nil) -> Any { ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor(credentialID: credentialID, transports: transports) }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialAssertionRequest, ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialAssertionRequest, @unchecked Sendable {
    open var challenge = Data(), relyingPartyIdentifier = "", allowedCredentials: [ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor] = [], userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, appID: String?
    public var prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput?
    public internal(set) var clientData: ASPublicKeyCredentialClientData?
    public var _allowed: [any ASAuthorizationPublicKeyCredentialDescriptor] { get { allowedCredentials } set { allowedCredentials = newValue.compactMap { $0 as? ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor } } }
    override func takes(_ o: ASAuthorizationRequest) { let o = o as! Self; (challenge, relyingPartyIdentifier, allowedCredentials, userVerificationPreference) = (o.challenge, o.relyingPartyIdentifier, o.allowedCredentials, o.userVerificationPreference); (appID, prf, clientData) = (o.appID, o.prf, o.clientData) }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialRegistrationRequest, ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialRegistrationRequest, @unchecked Sendable {
    open var challenge = Data(), relyingPartyIdentifier = "", name = "", userID = Data(), displayName: String?, userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, attestationPreference = ASAuthorizationPublicKeyCredentialAttestationKind.none
    open var credentialParameters: [ASAuthorizationPublicKeyCredentialParameters] = [], excludedCredentials: [ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor] = [], residentKeyPreference = ASAuthorizationPublicKeyCredentialResidentKeyPreference.discouraged
    public var prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput?
    public internal(set) var clientData: ASPublicKeyCredentialClientData?
    override func takes(_ o: ASAuthorizationRequest) { let o = o as! Self; (challenge, relyingPartyIdentifier, name, userID, displayName) = (o.challenge, o.relyingPartyIdentifier, o.name, o.userID, o.displayName); (userVerificationPreference, attestationPreference, credentialParameters, excludedCredentials, residentKeyPreference) = (o.userVerificationPreference, o.attestationPreference, o.credentialParameters, o.excludedCredentials, o.residentKeyPreference); (prf, clientData) = (o.prf, o.clientData) }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialProvider: NSObject, ASAuthorizationProvider, ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialProvider, @unchecked Sendable {
    public let relyingPartyIdentifier: String
    public init(relyingPartyIdentifier r: String) { relyingPartyIdentifier = r }
    open func createCredentialAssertionRequest(challenge: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest { let r = ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest(self); (r.challenge, r.relyingPartyIdentifier) = (challenge, relyingPartyIdentifier); return r }
    open func createCredentialRegistrationRequest(challenge: Data, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest { let r = ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest(self); (r.challenge, r.relyingPartyIdentifier, r.displayName, r.name, r.userID) = (challenge, relyingPartyIdentifier, displayName, name, userID); return r }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialAssertion: _KeyAssertion, @unchecked Sendable { open var appID: Bool { false } }
open class ASAuthorizationSecurityKeyPublicKeyCredentialRegistration: _KeyRegistration, @unchecked Sendable { open var transports: [ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor.Transport] { [] } }

// MARK: For a browser, which asks for a page

public protocol ASAuthorizationWebBrowserPlatformPublicKeyCredentialAssertionRequest { var clientData: ASPublicKeyCredentialClientData? { get }; var shouldShowHybridTransport: Bool { get set } }
public protocol ASAuthorizationWebBrowserPlatformPublicKeyCredentialRegistrationRequest { var clientData: ASPublicKeyCredentialClientData? { get }; var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]? { get set }; var shouldShowHybridTransport: Bool { get set } }
public protocol ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialAssertionRequest { var clientData: ASPublicKeyCredentialClientData? { get } }
public protocol ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialRegistrationRequest { var clientData: ASPublicKeyCredentialClientData? { get } }
public protocol ASAuthorizationWebBrowserExternallyAuthenticatableRequest: NSObjectProtocol { var authenticatedContext: LAContext? { get set } }
public protocol ASAuthorizationWebBrowserPlatformPublicKeyCredentialProvider {
    func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest
    func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest
    func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest
}
public protocol ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialProvider {
    func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest
    func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest
}
extension ASAuthorizationPlatformPublicKeyCredentialProvider {
    public func createCredentialAssertionRequest(clientData c: ASPublicKeyCredentialClientData) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { let r = createCredentialAssertionRequest(challenge: c.challenge); r.clientData = c; return r }
    public func createCredentialRegistrationRequest(clientData c: ASPublicKeyCredentialClientData, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { let r = createCredentialRegistrationRequest(challenge: c.challenge, name: name, userID: userID); r.clientData = c; return r }
    public func createCredentialRegistrationRequest(clientData c: ASPublicKeyCredentialClientData, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { let r = createCredentialRegistrationRequest(clientData: c, name: name, userID: userID); r.requestStyle = requestStyle; return r }
}
extension ASAuthorizationSecurityKeyPublicKeyCredentialProvider {
    public func createCredentialAssertionRequest(clientData c: ASPublicKeyCredentialClientData) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest { let r = createCredentialAssertionRequest(challenge: c.challenge); r.clientData = c; return r }
    public func createCredentialRegistrationRequest(clientData c: ASPublicKeyCredentialClientData, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest { let r = createCredentialRegistrationRequest(challenge: c.challenge, displayName: displayName, name: name, userID: userID); r.clientData = c; return r }
}
public struct ASAuthorizationWebBrowserPlatformPublicKeyCredential: Sendable { public let name: String, customTitle: String, relyingParty: String, credentialID: Data, userHandle: Data, providerName: String }
open class ASAuthorizationWebBrowserPublicKeyCredentialManager: NSObject, @unchecked Sendable {
    @_foreign public enum AuthorizationState: Int, Sendable { case authorized, denied, notDetermined }
    public override init() {}
    /// Nobody has been asked, and nobody can be: only a browser may, by a right that Apple gives.
    open var authorizationStateForPlatformCredentials: AuthorizationState { .notDetermined }
    open func requestAuthorizationForPublicKeyCredentials(_ f: @escaping @Sendable (AuthorizationState) -> Void) { unready("asking whether a browser may use passkeys") }
    open func requestAuthorizationForPublicKeyCredentials() async -> AuthorizationState { unready("asking whether a browser may use passkeys") }
    public func platformCredentials(forRelyingParty r: String) async -> [ASAuthorizationWebBrowserPlatformPublicKeyCredential] { [] }
    /// Passkeys need a code on the phone.
    open class var isDeviceConfiguredForPasskeys: Bool { false }
}

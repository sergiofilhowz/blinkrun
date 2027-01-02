import AdAttributionKit
@_spi(Modules) import Foundation
@_spi(Modules) import UIKit

// The App Store's cards for other apps, and telling who paid for a card that it brought somebody. No app here came from a card, and the
// App Store isn't reached: who asks for either hears what a simulator says.

public let SKANErrorDomain = "SKANErrorDomain"
public struct SKANError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("SKANError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = SKANError; case impressionMissingRequiredValue, unsupported, adNetworkIdMissing, mismatchedSourceAppId, impressionNotFound, invalidCampaignId, invalidConversionValue, invalidSourceAppId, invalidAdvertisedAppId, invalidVersion, unknown, impressionTooShort }
    public static var errorDomain: String { SKANErrorDomain }
    public static let impressionMissingRequiredValue = Code.impressionMissingRequiredValue, unsupported = Code.unsupported, adNetworkIdMissing = Code.adNetworkIdMissing, mismatchedSourceAppId = Code.mismatchedSourceAppId, impressionNotFound = Code.impressionNotFound, invalidCampaignId = Code.invalidCampaignId, invalidConversionValue = Code.invalidConversionValue, invalidSourceAppId = Code.invalidSourceAppId, invalidAdvertisedAppId = Code.invalidAdvertisedAppId, invalidVersion = Code.invalidVersion, unknown = Code.unknown, impressionTooShort = Code.impressionTooShort
}
open class SKAdNetwork: NSObject {
    public struct CoarseConversionValue: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let low = Self(rawValue: "low"), medium = Self(rawValue: "medium"), high = Self(rawValue: "high") }
    public typealias Done = (@Sendable ((any Error)?) -> Void)?
    nonisolated(unsafe) private static var shown: [NSNumber: Date] = [:]
    private static func says(_ c: SKANError.Code?, _ f: Done) { if let f { DispatchQueue.global().async { f(c.map { SKANError($0) }) } } }
    /// The ads of other apps that this one shows are counted here as they are on a phone, but nobody hears of it.
    private static func starts(_ i: SKAdImpression) -> SKANError.Code? {
        if i.adNetworkIdentifier.isEmpty || i.signature.isEmpty || i.version.isEmpty || i.advertisedAppStoreItemIdentifier == 0 { return .impressionMissingRequiredValue }
        shown[i.advertisedAppStoreItemIdentifier] = Date()
        return nil
    }
    private static func ends(_ i: SKAdImpression) -> SKANError.Code? { guard let d = shown.removeValue(forKey: i.advertisedAppStoreItemIdentifier) else { return .impressionNotFound }; return Date().timeIntervalSince(d) < 2 ? .impressionTooShort : nil }
    open class func startImpression(_ i: SKAdImpression, completionHandler f: Done = nil) { says(starts(i), f) }
    open class func endImpression(_ i: SKAdImpression, completionHandler f: Done = nil) { says(ends(i), f) }
    open class func startImpression(_ i: SKAdImpression) async throws { if let c = starts(i) { throw SKANError(c) } }
    open class func endImpression(_ i: SKAdImpression) async throws { if let c = ends(i) { throw SKANError(c) } }
    /// An app that no ad has brought has nobody to tell.
    private static func postback(_ v: Int, _ f: Done) { says((0...63).contains(v) ? .unknown : .invalidConversionValue, f) }
    open class func updatePostbackConversionValue(_ v: Int, completionHandler f: Done = nil) { postback(v, f) }
    open class func updatePostbackConversionValue(_ v: Int, coarseValue: CoarseConversionValue, completionHandler f: Done = nil) { postback(v, f) }
    open class func updatePostbackConversionValue(_ v: Int, coarseValue: CoarseConversionValue, lockWindow: Bool, completionHandler f: Done = nil) { postback(v, f) }
    private static func told(_ v: Int) async throws { throw SKANError((0...63).contains(v) ? .unknown : .invalidConversionValue) }
    open class func updatePostbackConversionValue(_ v: Int) async throws { try await told(v) }
    open class func updatePostbackConversionValue(_ v: Int, coarseValue: CoarseConversionValue) async throws { try await told(v) }
    open class func updatePostbackConversionValue(_ v: Int, coarseValue: CoarseConversionValue, lockWindow: Bool) async throws { try await told(v) }
    open class func registerAppForAdNetworkAttribution() {}
    open class func updateConversionValue(_ v: Int) {}
}
/// An ad that an app shows, and what its network says of it
open class SKAdImpression: NSObject, @unchecked Sendable {
    open var sourceAppStoreItemIdentifier: NSNumber = 0, advertisedAppStoreItemIdentifier: NSNumber = 0, adNetworkIdentifier = "", adCampaignIdentifier: NSNumber = 0, sourceIdentifier: NSNumber = 0
    open var adImpressionIdentifier = "", timestamp: NSNumber = 0, signature = "", version = "", adType: String?, adDescription: String?, adPurchaserName: String?
    public override init() {}
    public init(sourceAppStoreItemIdentifier s: NSNumber, advertisedAppStoreItemIdentifier a: NSNumber, adNetworkIdentifier n: String, adCampaignIdentifier c: NSNumber, adImpressionIdentifier i: String, timestamp t: NSNumber, signature g: String, version v: String) {
        super.init()
        (sourceAppStoreItemIdentifier, advertisedAppStoreItemIdentifier, adNetworkIdentifier, adCampaignIdentifier, adImpressionIdentifier, timestamp, signature, version) = (s, a, n, c, i, t, g, v)
    }
}

// MARK: A page of the App Store, and a card of it

public let SKStoreProductParameterITunesItemIdentifier = "id", SKStoreProductParameterProductIdentifier = "productIdentifier", SKStoreProductParameterAffiliateToken = "at", SKStoreProductParameterCampaignToken = "ct", SKStoreProductParameterProviderToken = "pt", SKStoreProductParameterAdvertisingPartnerToken = "advp", SKStoreProductParameterCustomProductPageIdentifier = "ppid"
public let SKStoreProductParameterAdNetworkIdentifier = "adNetworkId", SKStoreProductParameterAdNetworkCampaignIdentifier = "adNetworkCampaignId", SKStoreProductParameterAdNetworkSourceIdentifier = "adNetworkSourceIdentifier", SKStoreProductParameterAdNetworkTimestamp = "adNetworkImpressionTimestamp", SKStoreProductParameterAdNetworkNonce = "adNetworkNonce", SKStoreProductParameterAdNetworkAttributionSignature = "adNetworkAttributionSignature", SKStoreProductParameterAdNetworkVersion = "adNetworkPayloadVersion", SKStoreProductParameterAdNetworkSourceAppStoreIdentifier = "adNetworkSourceAppStoreIdentifier"
@objc public protocol SKStoreProductViewControllerDelegate: NSObjectProtocol { @objc optional func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) }
@MainActor @preconcurrency open class SKStoreProductViewController: UIViewController {
    open weak var delegate: (any SKStoreProductViewControllerDelegate)?
    private var none: any Error { SKError(.cloudServiceNetworkConnectionFailed) }
    /// A page of the App Store, which can't be reached from here.
    open func loadProduct(withParameters: [String: Any], completionBlock: ((Bool, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { completionBlock?(false, self.none) } }
    open func loadProduct(withParameters p: [String: Any], impression: SKAdImpression, completionBlock f: ((Bool, (any Error)?) -> Void)? = nil) { loadProduct(withParameters: p, completionBlock: f) }
    @discardableResult open func loadProduct(withParameters: [String: Any]) async throws -> Bool { throw none }
    open func loadProduct(parameters: [String: Any], impression: AppImpression) async throws { throw none }
    open func loadProduct(parameters: [String: Any], impression: AppImpression, reengagementURL: URL) async throws { throw none }
}
@objc public protocol SKOverlayDelegate: NSObjectProtocol {
    @objc optional func storeOverlayWillStartPresentation(_ overlay: SKOverlay, transitionContext: SKOverlay.TransitionContext)
    @objc optional func storeOverlayDidFinishPresentation(_ overlay: SKOverlay, transitionContext: SKOverlay.TransitionContext)
    @objc optional func storeOverlayWillStartDismissal(_ overlay: SKOverlay, transitionContext: SKOverlay.TransitionContext)
    @objc optional func storeOverlayDidFinishDismissal(_ overlay: SKOverlay, transitionContext: SKOverlay.TransitionContext)
    @objc optional func storeOverlayDidFailToLoad(_ overlay: SKOverlay, error: any Error)
}
@MainActor @preconcurrency open class SKOverlay: NSObject {
    open class Configuration: NSObject, NSCopying {
        public override init() {}
        public func copy(with: NSZone? = nil) -> Any { self }
        fileprivate var others: [String: Any] = [:]
    }
    public final class AppConfiguration: Configuration {
        public var appIdentifier: String, position: Position, userDismissible = true, campaignToken: String?, providerToken: String?, latestReleaseID: String?, customProductPageIdentifier: String?
        public var adAttributionReengagementURL: URL?, appImpression: AppImpression?
        public init(appIdentifier a: String, position p: Position) { (appIdentifier, position) = (a, p) }
        public func setAdditionalValue(_ v: Any?, forKey k: String) { others[k] = v }
        public func additionalValue(forKey k: String) -> Any? { others[k] }
        public func setAdImpression(_ i: SKAdImpression) { others["impression"] = i }
    }
    /// Of an App Clip: its own app
    public final class AppClipConfiguration: Configuration {
        public var position: Position, campaignToken: String?, providerToken: String?, latestReleaseID: String?, customProductPageIdentifier: String?
        public init(position p: Position) { position = p }
        public func setAdditionalValue(_ v: Any?, forKey k: String) { others[k] = v }
        public func additionalValue(forKey k: String) -> Any? { others[k] }
    }
    /// What moves together with the card
    public final class TransitionContext: NSObject { public private(set) var startFrame = CGRect.zero, endFrame = CGRect.zero; public func addAnimation(_ f: @escaping () -> Void) { UIView.animate(withDuration: 0.3, animations: f) } }
    @_foreign public enum Position: Int, Sendable { case bottom, bottomRaised }
    open private(set) var configuration: Configuration
    open weak var delegate: (any SKOverlayDelegate)?
    public init(configuration c: Configuration) { configuration = c }
    /// The card comes from the App Store, which isn't reached.
    open func present(in: UIWindowScene) {
        _noted("StoreKit's banner for another app isn't shown")
        DispatchQueue.main.async { self.delegate?.storeOverlayDidFailToLoad?(self, error: SKError(.overlayTimeout)) }
    }
    open class func dismiss(in: UIWindowScene) {}
}

// MARK: Apple Music and Arcade, as StoreKit has them

@_foreign public enum SKCloudServiceAuthorizationStatus: Int, Sendable { case notDetermined, denied, restricted, authorized }
public struct SKCloudServiceCapability: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let musicCatalogPlayback = Self(rawValue: 1), musicCatalogSubscriptionEligible = Self(rawValue: 2), addToCloudMusicLibrary = Self(rawValue: 256) }
extension NSNotification.Name { public static let SKCloudServiceCapabilitiesDidChange = Self("SKCloudServiceCapabilitiesDidChangeNotification"), SKStorefrontCountryCodeDidChange = Self("SKStorefrontCountryCodeDidChangeNotification"), SKStorefrontIdentifierDidChange = Self("SKStorefrontIdentifierDidChangeNotification") }
/// Nobody on this phone has Apple Music: who is allowed to ask hears that.
open class SKCloudServiceController: NSObject, @unchecked Sendable {
    open class func authorizationStatus() -> SKCloudServiceAuthorizationStatus { switch _Permissions.status("media-library") { case .undetermined: .notDetermined; case .denied: .denied; case .granted: .authorized } }
    open class func requestAuthorization(_ f: @escaping (SKCloudServiceAuthorizationStatus) -> Void) { _Permissions.ask("media-library", "Would Like to Access Apple Music, Your Music and Video Activity, and Your Media Library", reason: "NSAppleMusicUsageDescription", otherwise: true) { _ in f(authorizationStatus()) } }
    open class func requestAuthorization() async -> SKCloudServiceAuthorizationStatus { await withCheckedContinuation { c in requestAuthorization { c.resume(returning: $0) } } }
    private var none: any Error { SKError(Self.authorizationStatus() == .authorized ? .cloudServiceNetworkConnectionFailed : .cloudServicePermissionDenied) }
    private func says<T>(_ v: T, _ f: @escaping (T, (any Error)?) -> Void) { let e = none; DispatchQueue.global().async { f(v, e) } }
    open func requestCapabilities(completionHandler f: @escaping (SKCloudServiceCapability, (any Error)?) -> Void) { says([], f) }
    open func requestStorefrontCountryCode(completionHandler f: @escaping (String?, (any Error)?) -> Void) { says(nil, f) }
    open func requestStorefrontIdentifier(completionHandler f: @escaping (String?, (any Error)?) -> Void) { says(nil, f) }
    open func requestUserToken(forDeveloperToken: String, completionHandler f: @escaping (String?, (any Error)?) -> Void) { says(nil, f) }
    open func requestPersonalizationToken(forClientToken: String, withCompletionHandler f: @escaping (String?, (any Error)?) -> Void) { says(nil, f) }
    open func capabilities() async throws -> SKCloudServiceCapability { throw none }
    open func storefrontCountryCode() async throws -> String { throw none }
    open func storefrontIdentifier() async throws -> String { throw none }
    open func userToken(forDeveloperToken: String) async throws -> String { throw none }
}
public struct SKCloudServiceSetupOptionsKey: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let action = Self(rawValue: "SKCloudServiceSetupOptionsActionKey"), iTunesItemIdentifier = Self(rawValue: "SKCloudServiceSetupOptionsITunesItemIdentifierKey"), affiliateToken = Self(rawValue: "SKCloudServiceSetupOptionsAffiliateTokenKey"), campaignToken = Self(rawValue: "SKCloudServiceSetupOptionsCampaignTokenKey"), messageIdentifier = Self(rawValue: "SKCloudServiceSetupOptionsMessageIdentifierKey") }
public struct SKCloudServiceSetupAction: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let subscribe = Self(rawValue: "SKCloudServiceSetupActionSubscribe") }
public struct SKCloudServiceSetupMessageIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let join = Self(rawValue: "SKCloudServiceSetupMessageIdentifierJoin"), connect = Self(rawValue: "SKCloudServiceSetupMessageIdentifierConnect"), addMusic = Self(rawValue: "SKCloudServiceSetupMessageIdentifierAddMusic"), playMusic = Self(rawValue: "SKCloudServiceSetupMessageIdentifierPlayMusic") }
@objc public protocol SKCloudServiceSetupViewControllerDelegate: NSObjectProtocol { @objc optional func cloudServiceSetupViewControllerDidDismiss(_ c: SKCloudServiceSetupViewController) }
@MainActor @preconcurrency open class SKCloudServiceSetupViewController: UIViewController {
    open weak var delegate: (any SKCloudServiceSetupViewControllerDelegate)?
    /// The offer of Apple Music comes from Apple Music.
    open func load(options: [SKCloudServiceSetupOptionsKey: Any] = [:], completionHandler f: ((Bool, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(false, SKError(.cloudServiceNetworkConnectionFailed)) } }
}
/// Of games that come with Apple Arcade, which none here does
open class SKArcadeService: NSObject {
    private static func none(_ f: @escaping (Data?, UInt32, Data?, UInt32, (any Error)?) -> Void) { DispatchQueue.global().async { f(nil, 0, nil, 0, SKError(.unsupportedPlatform)) } }
    open class func registerArcadeAppWithRandom(fromLib: Data, randomFromLibLength: UInt32, resultHandler f: @escaping (Data?, UInt32, Data?, UInt32, (any Error)?) -> Void) { none(f) }
    open class func arcadeSubscriptionStatus(withNonce: UInt64, resultHandler f: @escaping (Data?, UInt32, Data?, UInt32, (any Error)?) -> Void) { none(f) }
    open class func repairArcadeApp() { unready("StoreKit: a game of Apple Arcade") }
}

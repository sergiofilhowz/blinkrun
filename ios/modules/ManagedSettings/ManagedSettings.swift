@_exported import Foundation

// What a parent forbids. An app keeps what it says, and nothing is shut out for it: there are no other apps.

public struct Token<T>: Hashable, Codable, Sendable { let data: Data; public static func == (a: Self, b: Self) -> Bool { a.data == b.data }; public func hash(into h: inout Hasher) { h.combine(data) } }
public struct Application: Hashable, Codable, Sendable { public let bundleIdentifier: String?, token: ApplicationToken?, localizedDisplayName: String?; public init(bundleIdentifier b: String) { (bundleIdentifier, token, localizedDisplayName) = (b, nil, nil) }; public init(token t: ApplicationToken) { (bundleIdentifier, token, localizedDisplayName) = (nil, t, nil) } }
public struct ActivityCategory: Hashable, Codable, Sendable { public let token: ActivityCategoryToken?, localizedDisplayName: String?; public init(token t: ActivityCategoryToken) { (token, localizedDisplayName) = (t, nil) } }
public struct WebDomain: Hashable, Codable, Sendable { public let domain: String?, token: WebDomainToken?; public init(domain d: String) { (domain, token) = (d, nil) }; public init(token t: WebDomainToken) { (domain, token) = (nil, t) } }
public typealias ApplicationToken = Token<Application>
public typealias ActivityCategoryToken = Token<ActivityCategory>
public typealias WebDomainToken = Token<WebDomain>
public struct ShieldSettings: Sendable {
    public enum ActivityCategoryPolicy<Activity>: Hashable, Codable, Sendable { case none, specific(Set<ActivityCategoryToken>, except: Set<Token<Activity>> = []), all(except: Set<Token<Activity>> = []) }
    public var applications: Set<ApplicationToken>?, applicationCategories: ActivityCategoryPolicy<Application>?, webDomains: Set<WebDomainToken>?, webDomainCategories: ActivityCategoryPolicy<WebDomain>?
}
public struct ApplicationSettings: Sendable { public var blockedApplications: Set<Application>?, denyAppInstallation: Bool?, denyAppRemoval: Bool? }
public struct AppStoreSettings: Sendable { public var denyInAppPurchases: Bool?, maximumRating: Int?, requirePasswordForPurchases: Bool? }
public struct MediaSettings: Sendable { public var denyExplicitContent: Bool?, denyMusicService: Bool?, maximumMovieRating: Int?, maximumTVShowRating: Int? }
public struct WebContentSettings: Sendable { public enum FilterPolicy: Hashable, Sendable { case none, auto(Set<WebDomain> = [], except: Set<WebDomain> = []), specific(Set<WebDomain>), all(except: Set<WebDomain> = []) }; public var blockedByFilter: FilterPolicy? }
public struct AccountSettings: Sendable { public var lockAccounts: Bool? }
public struct CellularSettings: Sendable { public var lockAppCellularData: Bool?, lockCellularPlan: Bool?, lockESIM: Bool? }
public struct DateAndTimeSettings: Sendable { public var requireAutomaticDateAndTime: Bool? }
public struct GameCenterSettings: Sendable { public var denyAddingFriends: Bool?, denyMultiplayerGaming: Bool? }
public struct PasscodeSettings: Sendable { public var lockPasscode: Bool? }
public struct SiriSettings: Sendable { public var denySiri: Bool? }
open class ManagedSettingsStore: @unchecked Sendable {
    public struct Name: RawRepresentable, Hashable, Codable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ s: String) { rawValue = s }; public static let `default` = Self("default") }
    /// Two stores of one name are the same.
    private final class Held: @unchecked Sendable { var shield = ShieldSettings(), application = ApplicationSettings(), appStore = AppStoreSettings(), media = MediaSettings(), webContent = WebContentSettings(), account = AccountSettings(), cellular = CellularSettings(), dateAndTime = DateAndTimeSettings(), gameCenter = GameCenterSettings(), passcode = PasscodeSettings(), siri = SiriSettings() }
    nonisolated(unsafe) private static var all: [Name: Held] = [:]
    private let name: Name
    private var held: Held { get { if Self.all[name] == nil { Self.all[name] = Held() }; return Self.all[name]! } }
    public init() { name = .default }
    public init(named n: Name) { name = n }
    public var shield: ShieldSettings { get { held.shield } set { held.shield = newValue } }
    public var application: ApplicationSettings { get { held.application } set { held.application = newValue } }
    public var appStore: AppStoreSettings { get { held.appStore } set { held.appStore = newValue } }
    public var media: MediaSettings { get { held.media } set { held.media = newValue } }
    public var webContent: WebContentSettings { get { held.webContent } set { held.webContent = newValue } }
    public var account: AccountSettings { get { held.account } set { held.account = newValue } }
    public var cellular: CellularSettings { get { held.cellular } set { held.cellular = newValue } }
    public var dateAndTime: DateAndTimeSettings { get { held.dateAndTime } set { held.dateAndTime = newValue } }
    public var gameCenter: GameCenterSettings { get { held.gameCenter } set { held.gameCenter = newValue } }
    public var passcode: PasscodeSettings { get { held.passcode } set { held.passcode = newValue } }
    public var siri: SiriSettings { get { held.siri } set { held.siri = newValue } }
    public func clearAllSettings() { Self.all[name] = Held() }
}
@_foreign public enum ShieldAction: Int, Sendable { case primaryButtonPressed, secondaryButtonPressed }
@_foreign public enum ShieldActionResponse: Int, Sendable { case none, close, `defer` }
open class ShieldActionDelegate: NSObject, @unchecked Sendable {
    public override init() {}
    open func handle(action a: ShieldAction, for t: ApplicationToken, completionHandler f: @escaping (ShieldActionResponse) -> Void) { f(.none) }
    open func handle(action a: ShieldAction, for t: WebDomainToken, completionHandler f: @escaping (ShieldActionResponse) -> Void) { f(.none) }
    open func handle(action a: ShieldAction, for t: ActivityCategoryToken, completionHandler f: @escaping (ShieldActionResponse) -> Void) { f(.none) }
}

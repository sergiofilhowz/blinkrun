@_exported import Foundation

// Accounts of social networks, which a phone knew until iOS 11. There are none any more.

public let ACErrorDomain = "com.apple.accounts", ACAccountTypeIdentifierTwitter = "com.apple.twitter", ACAccountTypeIdentifierFacebook = "com.apple.facebook", ACAccountTypeIdentifierSinaWeibo = "com.apple.sinaweibo", ACAccountTypeIdentifierTencentWeibo = "com.apple.tencentweibo"
public let ACFacebookAppIdKey = "ACFacebookAppIdKey", ACFacebookPermissionsKey = "ACFacebookPermissionsKey", ACFacebookAudienceKey = "ACFacebookAudienceKey", ACFacebookAudienceEveryone = "everyone", ACFacebookAudienceFriends = "friends", ACFacebookAudienceOnlyMe = "me"
extension Notification.Name { public static let ACAccountStoreDidChange = Self("ACAccountStoreDidChangeNotification") }
@_foreign public enum ACAccountCredentialRenewResult: Int, Sendable { case renewed, rejected, failed }
open class ACAccountType: NSObject, @unchecked Sendable { public let identifier: String?, accountTypeDescription: String?, accessGranted = false; init(_ i: String?) { (identifier, accountTypeDescription) = (i, i.map { $0.hasSuffix("twitter") ? "Twitter" : $0.hasSuffix("facebook") ? "Facebook" : $0 }) } }
open class ACAccountCredential: NSObject, @unchecked Sendable { open var oauthToken: String?; public init?(oAuthToken t: String?, tokenSecret: String?) { oauthToken = t }; public init?(oAuth2Token t: String?, refreshToken: String?, expiryDate: Date?) { oauthToken = t } }
open class ACAccount: NSObject, @unchecked Sendable { public let identifier: NSString? = nil; open var accountType: ACAccountType?, accountDescription: String?, username: String?, credential: ACAccountCredential?; open var userFullName: String? { nil }; public init?(accountType t: ACAccountType?) { accountType = t } }
open class ACAccountStore: NSObject, @unchecked Sendable {
    public override init() {}
    open var accounts: NSArray? { nil }
    open func account(withIdentifier i: String?) -> ACAccount? { nil }
    open func accountType(withAccountTypeIdentifier i: String?) -> ACAccountType? { ACAccountType(i) }
    open func accounts(with t: ACAccountType?) -> [Any]? { nil }
    open func requestAccessToAccounts(with t: ACAccountType?, options: [AnyHashable: Any]? = nil, completion f: ((Bool, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(false, nil) } }
    open func saveAccount(_ a: ACAccount?, withCompletionHandler f: ((Bool, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(false, nil) } }
}

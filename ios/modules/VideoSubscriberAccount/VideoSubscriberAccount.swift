@_exported import Foundation
@_exported import UIKit

// Whether somebody pays for television. Nobody is signed in with a provider.

public let VSErrorDomain = "VSErrorDomain"
@_foreign public enum VSAccountAccessStatus: Int, Sendable { case notDetermined, restricted, denied, granted }
public struct VSCheckAccessOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let prompt = Self(rawValue: "VSCheckAccessOptionPrompt") }
open class VSAccountMetadata: NSObject, @unchecked Sendable { public let accountProviderIdentifier: String? = nil, authenticationExpirationDate: Date? = nil, verificationData: Data? = nil, samlAttributeQueryResponse: String? = nil; override init() {} }
open class VSAccountMetadataRequest: NSObject, @unchecked Sendable { public override init() {}; open var channelIdentifier: String?, supportedAccountProviderIdentifiers: [String] = [], featuredAccountProviderIdentifiers: [String] = [], verificationToken: String?, includeAccountProviderIdentifier = false, includeAuthenticationExpirationDate = false, localizedVideoTitle: String?, isInterruptionAllowed = false, forceAuthentication = false, attributeNames: [String] = [] }
open class VSAccountManagerResult: NSObject, @unchecked Sendable { override init() {}; open func cancel() {} }
public protocol VSAccountManagerDelegate: NSObjectProtocol { func accountManager(_ m: VSAccountManager, present v: UIViewController); func accountManager(_ m: VSAccountManager, dismiss v: UIViewController) }
open class VSAccountManager: NSObject, @unchecked Sendable {
    public override init() {}
    open weak var delegate: (any VSAccountManagerDelegate)?
    open func checkAccessStatus(options: [VSCheckAccessOption: Any] = [:], completionHandler f: @escaping (VSAccountAccessStatus, (any Error)?) -> Void) { DispatchQueue.main.async { f(.notDetermined, nil) } }
    @discardableResult open func enqueue(_ r: VSAccountMetadataRequest, completionHandler f: @escaping (VSAccountMetadata?, (any Error)?) -> Void) -> VSAccountManagerResult { DispatchQueue.main.async { f(nil, NSError(domain: VSErrorDomain, code: 1)) }; return VSAccountManagerResult() }
}

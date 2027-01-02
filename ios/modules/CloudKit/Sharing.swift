import Contacts
@_exported import CoreTransferable
import UIKit

// What several people have together in iCloud. A share is made and filled here as anywhere; the people are at Apple's.

open class CKUserIdentity: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open class LookupInfo: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        public let emailAddress: String?, phoneNumber: String?, userRecordID: CKRecord.ID?
        public init(emailAddress e: String) { (emailAddress, phoneNumber, userRecordID) = (e, nil, nil) }
        public init(phoneNumber p: String) { (emailAddress, phoneNumber, userRecordID) = (nil, p, nil) }
        public init(userRecordID i: CKRecord.ID) { (emailAddress, phoneNumber, userRecordID) = (nil, nil, i) }
        open class func lookupInfos(withEmails all: [String]) -> [LookupInfo] { all.map { LookupInfo(emailAddress: $0) } }
        open class func lookupInfos(withPhoneNumbers all: [String]) -> [LookupInfo] { all.map { LookupInfo(phoneNumber: $0) } }
        open class func lookupInfos(with all: [CKRecord.ID]) -> [LookupInfo] { all.map { LookupInfo(userRecordID: $0) } }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(emailAddress, forKey: "EmailAddress"); c.encode(phoneNumber, forKey: "PhoneNumber"); c.encode(userRecordID, forKey: "UserRecordID") }
        public required init?(coder c: NSCoder) { (emailAddress, phoneNumber, userRecordID) = (c.decodeObject(of: NSString.self, forKey: "EmailAddress") as String?, c.decodeObject(of: NSString.self, forKey: "PhoneNumber") as String?, c.decodeObject(of: CKRecord.ID.self, forKey: "UserRecordID")) }
        public func copy(with: NSZone? = nil) -> Any { self }
        open override func isEqual(_ o: Any?) -> Bool { (o as? LookupInfo).map { $0.emailAddress == emailAddress && $0.phoneNumber == phoneNumber && $0.userRecordID == userRecordID } ?? false }
        open override var hash: Int { emailAddress?.hash ?? phoneNumber?.hash ?? userRecordID?.hash ?? 0 }
    }
    public let userRecordID: CKRecord.ID?, lookupInfo: LookupInfo?, nameComponents: PersonNameComponents?, hasiCloudAccount: Bool
    /// People of the address book whom iCloud knows too: nobody
    open var contactIdentifiers: [String] { [] }
    init(_ i: CKRecord.ID?, _ l: LookupInfo? = nil, _ n: PersonNameComponents? = PersonNameComponents(), has: Bool = false) { (userRecordID, lookupInfo, nameComponents, hasiCloudAccount) = (i, l, n, has) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(userRecordID, forKey: "UserRecordID"); c.encode(lookupInfo, forKey: "LookupInfo"); c.encode(hasiCloudAccount, forKey: "HasCloudAccount") }
    public required init?(coder c: NSCoder) { (userRecordID, lookupInfo, nameComponents, hasiCloudAccount) = (c.decodeObject(of: CKRecord.ID.self, forKey: "UserRecordID"), c.decodeObject(of: LookupInfo.self, forKey: "LookupInfo"), PersonNameComponents(), c.decodeBool(forKey: "HasCloudAccount")) }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override var description: String { _said("CKUserIdentity", "userID=\(userRecordID?._short ?? "(null)"), nameComponents=\(nameComponents.map { "\($0)" } ?? "(null)"), cached=false, publicKeyVersion=2, publicSharingKey=<null>, hasiCloudAccount=\(hasiCloudAccount)") }
}

open class CKShare: CKRecord, @unchecked Sendable {
    @_foreign("CKShareParticipantPermission") public enum ParticipantPermission: Int, Sendable { case unknown, none, readOnly, readWrite }
    @_foreign("CKShareParticipantRole") public enum ParticipantRole: Int, Sendable { case unknown, owner, administrator, privateUser, publicUser }
    @_foreign("CKShareParticipantAcceptanceStatus") public enum ParticipantAcceptanceStatus: Int, Sendable { case unknown, pending, accepted, removed }
    public struct SystemFieldKey { public static let title = "cloudkit.title", thumbnailImageData = "cloudkit.thumbnailImageData", shareType = "cloudkit.type" }
    open class Participant: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        public typealias ID = String
        public typealias Permission = ParticipantPermission
        public typealias Role = ParticipantRole
        public typealias AcceptanceStatus = ParticipantAcceptanceStatus
        public let participantID: ID, userIdentity: CKUserIdentity, acceptanceStatus: ParticipantAcceptanceStatus
        open var role: ParticipantRole, permission: ParticipantPermission
        /// What a server says once the share is there
        open var dateAddedToShare: Date? { nil }
        open var isApprovedRequester: Bool { false }
        fileprivate let isByURL: Bool
        init(_ u: CKUserIdentity, _ r: ParticipantRole, _ p: ParticipantPermission, _ s: ParticipantAcceptanceStatus, id i: ID = UUID().uuidString, byURL: Bool = false) { (participantID, userIdentity, role, permission, acceptanceStatus, isByURL) = (i, u, r, p, s, byURL) }
        /// Who is invited by a link that works once, and has no name until then
        open class func oneTimeURLParticipant() -> Self { self.init(byURL: ()) }
        public required init(byURL: Void) { (participantID, userIdentity, role, permission, acceptanceStatus, isByURL) = (UUID().uuidString, CKUserIdentity(nil), .privateUser, .readOnly, .pending, true) }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(participantID, forKey: "ParticipantID"); c.encode(userIdentity, forKey: "UserIdentity"); c.encode(role.rawValue, forKey: "Type"); c.encode(permission.rawValue, forKey: "Permission"); c.encode(acceptanceStatus.rawValue, forKey: "AcceptanceStatus"); c.encode(isByURL, forKey: "ByURL") }
        public required init?(coder c: NSCoder) {
            guard let i = c.decodeObject(of: NSString.self, forKey: "ParticipantID") as String?, let u = c.decodeObject(of: CKUserIdentity.self, forKey: "UserIdentity") else { return nil }
            (participantID, userIdentity, isByURL) = (i, u, c.decodeBool(forKey: "ByURL"))
            (role, permission, acceptanceStatus) = (ParticipantRole(rawValue: c.decodeInteger(forKey: "Type")) ?? .unknown, ParticipantPermission(rawValue: c.decodeInteger(forKey: "Permission")) ?? .unknown, ParticipantAcceptanceStatus(rawValue: c.decodeInteger(forKey: "AcceptanceStatus")) ?? .unknown)
        }
        public func copy(with: NSZone? = nil) -> Any { Participant(userIdentity, role, permission, acceptanceStatus, id: participantID, byURL: isByURL) }
        open override func isEqual(_ o: Any?) -> Bool { (o as? Participant)?.participantID == participantID }
        open override var hash: Int { participantID.hash }
        fileprivate weak var own: CKShare?
        open override var description: String {
            let accepted = switch acceptanceStatus { case .pending: "Pending"; case .accepted: "Accepted"; case .removed: "Removed"; default: "Unknown" }
            return _said("CKShareParticipant", "participantID=\(participantID), shareID=\(own?.recordID._short ?? "(null)"), isCurrentUser=\(userIdentity.userRecordID?.recordName == CKCurrentUserDefaultName), role=\(role.said), permission=\(permission.said), acceptanceStatus=\(accepted), identity=\(userIdentity), invitationTokenStatus=Healthy, isAnonymousInvitedParticipant=\(isByURL), isApprovedRequester=\(isApprovedRequester), originalParticipantRole=user")
        }
    }
    /// Of a share that somebody was sent. Nobody here is.
    open class Metadata: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        private override init() {}
        public static var supportsSecureCoding: Bool { true }
        public func encode(with: NSCoder) {}
        public required init?(coder: NSCoder) { nil }
        public func copy(with: NSZone? = nil) -> Any { self }
        private func none<T>() -> T { unready("a share of iCloud's") }
        open var share: CKShare { none() }
        open var containerIdentifier: String { none() }
        open var ownerIdentity: CKUserIdentity { none() }
        open var hierarchicalRootRecordID: CKRecord.ID? { none() }
        open var rootRecord: CKRecord? { none() }
        open var rootRecordID: CKRecord.ID { none() }
        open var participantRole: ParticipantRole { none() }
        open var participantPermission: ParticipantPermission { none() }
        open var participantStatus: ParticipantAcceptanceStatus { none() }
    }
    /// Somebody who has a link and asks to be let in: nobody, before a server has the share
    open class AccessRequester: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        public let userIdentity: CKUserIdentity, participantLookupInfo: CKUserIdentity.LookupInfo
        open var contact: CNContact { CNContact() }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(userIdentity, forKey: "UserIdentity"); c.encode(participantLookupInfo, forKey: "LookupInfo") }
        public required init?(coder c: NSCoder) { guard let u = c.decodeObject(of: CKUserIdentity.self, forKey: "UserIdentity"), let l = c.decodeObject(of: CKUserIdentity.LookupInfo.self, forKey: "LookupInfo") else { return nil }; (userIdentity, participantLookupInfo) = (u, l) }
        public func copy(with: NSZone? = nil) -> Any { self }
    }
    open class BlockedIdentity: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        public let userIdentity: CKUserIdentity
        fileprivate init(_ u: CKUserIdentity) { userIdentity = u }
        open var contact: CNContact { CNContact() }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(userIdentity, forKey: "UserIdentity") }
        public required init?(coder c: NSCoder) { guard let u = c.decodeObject(of: CKUserIdentity.self, forKey: "UserIdentity") else { return nil }; userIdentity = u }
        public func copy(with: NSZone? = nil) -> Any { self }
    }
    open var publicPermission = ParticipantPermission.none, allowsAccessRequests = false
    /// Once it is on a server
    open var url: URL? { nil }
    open private(set) var participants: [Participant] = [Participant(CKUserIdentity(CKRecord.ID(recordName: CKCurrentUserDefaultName), has: true), .owner, .readWrite, .accepted)], requesters: [AccessRequester] = [], blockedIdentities: [BlockedIdentity] = []
    open var owner: Participant { participants.first { $0.role == .owner } ?? participants[0] }
    open var currentUserParticipant: Participant? { owner }
    public convenience init(rootRecord r: CKRecord) { self.init(rootRecord: r, shareID: CKRecord.ID(recordName: "Share-" + UUID().uuidString, zoneID: r.recordID.zoneID)) }
    public init(rootRecord r: CKRecord, shareID: CKRecord.ID) { super.init(recordType: CKRecord.SystemType.share, recordID: shareID); root = r.recordID; r.isShared(by: self) }
    private var root: CKRecord.ID?
    public convenience init(rootRecord r: CKRecord, share i: CKRecord.ID) { self.init(rootRecord: r, shareID: i) }
    public init(recordZoneID z: CKRecordZone.ID) { super.init(recordType: CKRecord.SystemType.share, recordID: CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: z)) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(publicPermission.rawValue, forKey: "PublicPermission"); c.encode(participants as NSArray, forKey: "Participants"); c.encode(allowsAccessRequests, forKey: "AllowsAccessRequests") }
    public required init?(coder c: NSCoder) {
        super.init(coder: c)
        (publicPermission, allowsAccessRequests) = (ParticipantPermission(rawValue: c.decodeInteger(forKey: "PublicPermission")) ?? .none, c.decodeBool(forKey: "AllowsAccessRequests"))
        if let all = c.decodeObject(of: [NSArray.self, Participant.self], forKey: "Participants") as? [Participant], !all.isEmpty { participants = all }
    }
    open func addParticipant(_ p: Participant) { participants.removeAll { $0 == p }; participants.append(p) }
    open func removeParticipant(_ p: Participant) { participants.removeAll { $0 == p } }
    open override var description: String {
        for p in participants { p.own = self }
        return _said("CKShare", "recordType=\(recordType), recordID=\(recordID._short), rootRecordID=\(root?._short ?? "<null>"), publicPermission=\(publicPermission.said), participantVisibility=Default, participantSelfRemovalBehavior=Default, participants=\(participants as NSArray), accessRequestsEnabled=\(allowsAccessRequests), currentParticipant=\(currentUserParticipant.map { "\($0)" } ?? "<null>")")
    }
    open func oneTimeURL(for: Participant.ID) -> URL? { nil }
    open func blockRequesters(_ all: [AccessRequester]) { denyRequesters(all); blockedIdentities += all.map { BlockedIdentity($0.userIdentity) } }
    open func denyRequesters(_ all: [AccessRequester]) { requesters.removeAll { all.contains($0) } }
    open func unblockIdentities(_ all: [BlockedIdentity]) { blockedIdentities.removeAll { all.contains($0) } }
}
extension CKShare.ParticipantPermission { fileprivate var said: String { ["unknown", "none", "readOnly", "readWrite"][rawValue] } }
extension CKShare.ParticipantRole { fileprivate var said: String { ["unknown", "owner", "administrator", "privateUser", "publicUser"][rawValue] } }
public typealias CKRecord_Reference_Action = CKRecord.ReferenceAction
public typealias CKShare_Participant_AcceptanceStatus = CKShare.ParticipantAcceptanceStatus
public typealias CKShare_Participant_Permission = CKShare.ParticipantPermission
public typealias CKShare_Participant_Role = CKShare.ParticipantRole

// MARK: How a share goes to others

public struct CKSharingParticipantPermissionOption: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let readOnly = Self(rawValue: 1), readWrite = Self(rawValue: 2), any: Self = [.readOnly, .readWrite] }
public struct CKSharingParticipantAccessOption: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let anyoneWithLink = Self(rawValue: 1), specifiedRecipientsOnly = Self(rawValue: 2), any: Self = [.anyoneWithLink, .specifiedRecipientsOnly] }
open class CKAllowedSharingOptions: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open var allowedParticipantPermissionOptions: CKSharingParticipantPermissionOption, allowedParticipantAccessOptions: CKSharingParticipantAccessOption, allowsParticipantsToInviteOthers = true, allowsAccessRequests = true
    public init(allowedParticipantPermissionOptions p: CKSharingParticipantPermissionOption, allowedParticipantAccessOptions a: CKSharingParticipantAccessOption) { (allowedParticipantPermissionOptions, allowedParticipantAccessOptions) = (p, a) }
    open class var standard: CKAllowedSharingOptions { CKAllowedSharingOptions(allowedParticipantPermissionOptions: .any, allowedParticipantAccessOptions: .any) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(Int(allowedParticipantPermissionOptions.rawValue), forKey: "Permission"); c.encode(Int(allowedParticipantAccessOptions.rawValue), forKey: "Access"); c.encode(allowsParticipantsToInviteOthers, forKey: "Invites"); c.encode(allowsAccessRequests, forKey: "Requests") }
    public required init?(coder c: NSCoder) { (allowedParticipantPermissionOptions, allowedParticipantAccessOptions) = (.init(rawValue: UInt(c.decodeInteger(forKey: "Permission"))), .init(rawValue: UInt(c.decodeInteger(forKey: "Access")))); (allowsParticipantsToInviteOthers, allowsAccessRequests) = (c.decodeBool(forKey: "Invites"), c.decodeBool(forKey: "Requests")) }
    public func copy(with: NSZone? = nil) -> Any { let o = CKAllowedSharingOptions(allowedParticipantPermissionOptions: allowedParticipantPermissionOptions, allowedParticipantAccessOptions: allowedParticipantAccessOptions); (o.allowsParticipantsToInviteOthers, o.allowsAccessRequests) = (allowsParticipantsToInviteOthers, allowsAccessRequests); return o }
}
/// A thing that goes to others as a share of it. The share is made ready as anywhere, and then nobody is there to invite from.
public struct CKShareTransferRepresentation<Item: Transferable>: TransferRepresentation {
    public struct ExportedShare: Transferable, Sendable {
        public static var transferRepresentation: some TransferRepresentation { DataRepresentation<Self>(exportedContentType: UTType(exportedAs: "com.apple.cloudkit.share")) { _ = try await $0.prepares(); throw CKError.signedOut } }
        fileprivate let prepares: @Sendable () async throws -> CKShare, container: CKContainer, options: CKAllowedSharingOptions
        public static func existing(_ s: CKShare, container: CKContainer, allowedSharingOptions o: CKAllowedSharingOptions = .standard) -> Self { Self(prepares: { s }, container: container, options: o) }
        public static func prepareShare(container: CKContainer, allowedSharingOptions o: CKAllowedSharingOptions = .standard, preparationHandler f: @escaping @Sendable () async throws -> CKShare) -> Self { Self(prepares: f, container: container, options: o) }
    }
    private let out: @Sendable (Item) throws -> ExportedShare
    public init(exporter: @escaping @Sendable (Item) throws -> ExportedShare) { out = exporter }
    public var body: some TransferRepresentation<Item> { let out = out; return DataRepresentation<Item>(exportedContentType: UTType(exportedAs: "com.apple.cloudkit.share")) { _ = try await out($0).prepares(); throw CKError.signedOut } }
}
/// Hears of shares that the system's own sheets save or end. There are none without an account.
open class CKSystemSharingUIObserver: NSObject, @unchecked Sendable {
    open var systemSharingUIDidSaveShareBlock: (@Sendable (CKRecord.ID, Result<CKShare, any Error>) -> Void)?, systemSharingUIDidStopSharingBlock: (@Sendable (CKRecord.ID, Result<Void, any Error>) -> Void)?
    public init(container: CKContainer) { super.init() }
}
@MainActor @objc public protocol UICloudSharingControllerDelegate: NSObjectProtocol {
    func cloudSharingController(_ c: UICloudSharingController, failedToSaveShareWithError e: any Error)
    func itemTitle(for c: UICloudSharingController) -> String?
    @objc optional func itemThumbnailData(for c: UICloudSharingController) -> Data?
    @objc optional func itemType(for c: UICloudSharingController) -> String?
    @objc optional func cloudSharingControllerDidSaveShare(_ c: UICloudSharingController)
    @objc optional func cloudSharingControllerDidStopSharing(_ c: UICloudSharingController)
}
/// The sheet that invites people. It gets as far as the account: the share is made ready, the app hears that it can't be saved, and the sheet goes.
@MainActor open class UICloudSharingController: UIViewController {
    @_foreign("UICloudSharingPermissionOptions") public struct PermissionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let allowPublic = Self(rawValue: 1), allowPrivate = Self(rawValue: 2), allowReadOnly = Self(rawValue: 4), allowReadWrite = Self(rawValue: 8) }
    open weak var delegate: (any UICloudSharingControllerDelegate)?
    open private(set) var share: CKShare?
    open var availablePermissions: PermissionOptions = []
    private var prepares: ((UICloudSharingController, @escaping (CKShare?, CKContainer?, (any Error)?) -> Void) -> Void)?
    public init(preparationHandler f: @escaping (UICloudSharingController, @escaping (CKShare?, CKContainer?, (any Error)?) -> Void) -> Void) { prepares = f; super.init(nibName: nil, bundle: nil) }
    public init(share s: CKShare, container: CKContainer) { share = s; super.init(nibName: nil, bundle: nil) }
    public required init?(coder: NSCoder) { nil }
    open func activityItemSource() -> any UIActivityItemSource { unready("iCloud's sheet that invites people, as something to share") }
    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        _noted("iCloud's sheet that invites people isn't shown: nobody is signed in")
        let ends: (CKShare?, CKContainer?, (any Error)?) -> Void = { s, _, e in DispatchQueue.main.async { self.share = s ?? self.share; self.delegate?.cloudSharingController(self, failedToSaveShareWithError: e ?? CKError.signedOut); self.dismiss(animated: true) } }
        if let prepares { self.prepares = nil; prepares(self, ends) } else { ends(share, nil, nil) }
    }
}

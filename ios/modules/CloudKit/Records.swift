@_exported import CoreLocation
@_exported import Foundation

// What is kept in iCloud: records, zones, references and files. They are made, filled and read here as anywhere; only the way to the
// servers is missing (`Databases.swift`).

public let CKErrorDomain = "CKErrorDomain", CKPartialErrorsByItemIDKey = "CKPartialErrors", CKRecordChangedErrorAncestorRecordKey = "AncestorRecord", CKRecordChangedErrorServerRecordKey = "ServerRecord", CKRecordChangedErrorClientRecordKey = "ClientRecord", CKErrorRetryAfterKey = "CKRetryAfter", CKErrorUserDidResetEncryptedDataKey = "CKErrorUserDidResetEncryptedDataKey"
public struct CKError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    @_foreign("CKError") public enum Code: Int, Sendable, _ErrorCodeProtocol {
        public typealias _ErrorType = CKError
        case internalError = 1, partialFailure = 2, networkUnavailable = 3, networkFailure = 4, badContainer = 5, serviceUnavailable = 6, requestRateLimited = 7, missingEntitlement = 8, notAuthenticated = 9, permissionFailure = 10, unknownItem = 11, invalidArguments = 12, resultsTruncated = 13, serverRecordChanged = 14, serverRejectedRequest = 15, assetFileNotFound = 16, assetFileModified = 17, incompatibleVersion = 18, constraintViolation = 19, operationCancelled = 20, changeTokenExpired = 21, batchRequestFailed = 22, zoneBusy = 23, badDatabase = 24, quotaExceeded = 25, zoneNotFound = 26, limitExceeded = 27, userDeletedZone = 28, tooManyParticipants = 29, alreadyShared = 30, referenceViolation = 31, managedAccountRestricted = 32, participantMayNeedVerification = 33, serverResponseLost = 34, assetNotAvailable = 35, accountTemporarilyUnavailable = 36, participantAlreadyInvited = 37
    }
    public static var errorDomain: String { CKErrorDomain }
    public var partialErrorsByItemID: [AnyHashable: any Error]? { userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: any Error] }
    public var ancestorRecord: CKRecord? { userInfo[CKRecordChangedErrorAncestorRecordKey] as? CKRecord }
    public var serverRecord: CKRecord? { userInfo[CKRecordChangedErrorServerRecordKey] as? CKRecord }
    public var clientRecord: CKRecord? { userInfo[CKRecordChangedErrorClientRecordKey] as? CKRecord }
    public var retryAfterSeconds: Double? { (userInfo[CKErrorRetryAfterKey] as? NSNumber)?.doubleValue }
    public static let internalError = Code.internalError, partialFailure = Code.partialFailure, networkUnavailable = Code.networkUnavailable, networkFailure = Code.networkFailure, badContainer = Code.badContainer, serviceUnavailable = Code.serviceUnavailable, requestRateLimited = Code.requestRateLimited, missingEntitlement = Code.missingEntitlement, notAuthenticated = Code.notAuthenticated, permissionFailure = Code.permissionFailure
    public static let unknownItem = Code.unknownItem, invalidArguments = Code.invalidArguments, serverRecordChanged = Code.serverRecordChanged, serverRejectedRequest = Code.serverRejectedRequest, assetFileNotFound = Code.assetFileNotFound, constraintViolation = Code.constraintViolation, operationCancelled = Code.operationCancelled, changeTokenExpired = Code.changeTokenExpired, batchRequestFailed = Code.batchRequestFailed, zoneBusy = Code.zoneBusy, quotaExceeded = Code.quotaExceeded, zoneNotFound = Code.zoneNotFound, limitExceeded = Code.limitExceeded, userDeletedZone = Code.userDeletedZone, accountTemporarilyUnavailable = Code.accountTemporarilyUnavailable
}

/// What a field of a record may have in it.
public protocol CKRecordValueProtocol {}
public protocol CKRecordValue: CKRecordValueProtocol {}
extension String: CKRecordValue {}
extension Int: CKRecordValue {}
extension Int8: CKRecordValue {}
extension Int16: CKRecordValue {}
extension Int32: CKRecordValue {}
extension Int64: CKRecordValue {}
extension UInt: CKRecordValue {}
extension UInt8: CKRecordValue {}
extension UInt16: CKRecordValue {}
extension UInt32: CKRecordValue {}
extension UInt64: CKRecordValue {}
extension Float: CKRecordValue {}
extension Double: CKRecordValue {}
extension Bool: CKRecordValue {}
extension Date: CKRecordValue {}
extension Data: CKRecordValue {}
extension Array: CKRecordValueProtocol where Element: CKRecordValueProtocol {}
extension Array: CKRecordValue where Element: CKRecordValue {}
extension NSString: CKRecordValue {}
extension NSNumber: CKRecordValue {}
extension NSArray: CKRecordValue {}
extension NSDate: CKRecordValue {}
extension NSData: CKRecordValue {}
extension CLLocation: CKRecordValue {}

public let CKCurrentUserDefaultName = "__defaultOwner__", CKOwnerDefaultName = "__defaultOwner__"
open class CKRecordZone: NSObject, NSCopying, @unchecked Sendable {
    public static let defaultZoneName = "_defaultZone"
    open class ID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        public static let defaultZoneName = "_defaultZone", `default` = ID(zoneName: "_defaultZone")
        public let zoneName: String, ownerName: String
        public init(zoneName: String = "_defaultZone", ownerName: String = CKCurrentUserDefaultName) { (self.zoneName, self.ownerName) = (zoneName, ownerName) }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(zoneName, forKey: "ZoneName"); c.encode(ownerName, forKey: "ownerName") }
        public required init?(coder c: NSCoder) { guard let z = (c.decodeObject(of: NSString.self, forKey: "ZoneName") as String?) else { return nil }; (zoneName, ownerName) = (z, (c.decodeObject(of: NSString.self, forKey: "ownerName") as String?) ?? CKCurrentUserDefaultName) }
        public func copy(with: NSZone? = nil) -> Any { self }
        open override func isEqual(_ o: Any?) -> Bool { (o as? ID).map { $0.zoneName == zoneName && $0.ownerName == ownerName } ?? false }
        open override var hash: Int { zoneName.hash ^ ownerName.hash }
        open override var description: String { "<CKRecordZoneID: \(zoneName):\(ownerName)>" }
    }
    public struct Capabilities: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let fetchChanges = Self(rawValue: 1), atomic = Self(rawValue: 2), sharing = Self(rawValue: 4), zoneWideSharing = Self(rawValue: 8) }
    public let zoneID: ID
    /// Known once it is on a server
    open var capabilities: Capabilities { [] }
    open var share: CKRecord.Reference? { nil }
    public init(zoneName: String) { zoneID = ID(zoneName: zoneName) }
    public init(zoneID: ID) { self.zoneID = zoneID }
    open class func `default`() -> CKRecordZone { CKRecordZone(zoneID: .default) }
    public func copy(with: NSZone? = nil) -> Any { self }
}

public typealias CKRecordZoneID = CKRecordZone.ID
public typealias CKRecordID = CKRecord.ID
public typealias CKReference = CKRecord.Reference
open class CKRecord: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public typealias RecordType = String
    public typealias FieldKey = String
    open class ID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        public let recordName: String, zoneID: CKRecordZone.ID
        public init(recordName: String = UUID().uuidString, zoneID: CKRecordZone.ID = .default) { (self.recordName, self.zoneID) = (recordName, zoneID) }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(recordName, forKey: "RecordName"); c.encode(zoneID, forKey: "ZoneID") }
        public required init?(coder c: NSCoder) { guard let n = (c.decodeObject(of: NSString.self, forKey: "RecordName") as String?) else { return nil }; (recordName, zoneID) = (n, c.decodeObject(of: CKRecordZone.ID.self, forKey: "ZoneID") ?? .default) }
        public func copy(with: NSZone? = nil) -> Any { self }
        open override func isEqual(_ o: Any?) -> Bool { (o as? ID).map { $0.recordName == recordName && $0.zoneID.isEqual(zoneID) } ?? false }
        open override var hash: Int { recordName.hash ^ zoneID.hash }
        open override var description: String { "<CKRecordID: recordName=\(recordName), zoneID=\(zoneID.zoneName):\(zoneID.ownerName)>" }
    }
    @_foreign("CKReferenceAction") public enum ReferenceAction: UInt, Sendable { case none, deleteSelf }
    open class Reference: NSObject, NSCopying, NSSecureCoding, CKRecordValue, @unchecked Sendable {
        public typealias Action = ReferenceAction
        public let recordID: ID, action: ReferenceAction
        public init(recordID: ID, action: ReferenceAction) { (self.recordID, self.action) = (recordID, action) }
        public convenience init(record: CKRecord, action: ReferenceAction) { self.init(recordID: record.recordID, action: action) }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(recordID, forKey: "RecordID"); c.encode(Int(action.rawValue), forKey: "ReferenceAction") }
        public required init?(coder c: NSCoder) { guard let i = c.decodeObject(of: ID.self, forKey: "RecordID") else { return nil }; (recordID, action) = (i, ReferenceAction(rawValue: UInt(c.decodeInteger(forKey: "ReferenceAction"))) ?? .none) }
        public func copy(with: NSZone? = nil) -> Any { self }
        open override func isEqual(_ o: Any?) -> Bool { (o as? Reference).map { $0.recordID.isEqual(recordID) && $0.action == action } ?? false }
        open override var hash: Int { recordID.hash }
    }
    public struct SystemType { public static let userRecord = "Users", share = "cloudkit.share" }
    public struct SystemFieldKey { public static let recordID = "___recordID", creationDate = "___createTime", creatorUserRecordID = "___createdBy", modificationDate = "___modTime", lastModifiedUserRecordID = "___modifiedBy", parent = "___parent", share = "___share" }

    public let recordType: RecordType, recordID: ID
    /// What only a server says of it
    open var recordChangeTag: String? { nil }
    open var creatorUserRecordID: ID? { nil }
    open var creationDate: Date? { nil }
    open var lastModifiedUserRecordID: ID? { nil }
    open var modificationDate: Date? { nil }
    open var share: Reference? { nil }
    open var parent: Reference?
    private var all: [String: any CKRecordValueProtocol] = [:], changed: Set<String> = []
    private var hidden: [String: any CKRecordValueProtocol] = [:]

    public init(recordType: RecordType, recordID: ID = ID()) { (self.recordType, self.recordID) = (recordType, recordID) }
    public convenience init(recordType: RecordType, zoneID: CKRecordZone.ID) { self.init(recordType: recordType, recordID: ID(zoneID: zoneID)) }
    /// A number is one, whatever it was: 3 is read as a Double as well.
    private static func kept(_ v: (any CKRecordValueProtocol)?) -> (any CKRecordValueProtocol)? {
        switch v {
        case let i as any BinaryInteger: NSNumber(value: Int64(truncatingIfNeeded: i))
        case let d as Double: NSNumber(value: d)
        case let f as Float: NSNumber(value: f)
        case let b as Bool: NSNumber(value: b)
        default: v
        }
    }
    open func object(forKey k: FieldKey) -> (any CKRecordValueProtocol)? { all[k] }
    open func setObject(_ v: (any CKRecordValueProtocol)?, forKey k: FieldKey) {
        precondition(k.first.map { $0.isASCII && $0.isLetter } == true && k.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: '\"\(k)\" is not a valid field name'")
        all[k] = Self.kept(v); changed.insert(k)
    }
    open subscript(_ k: FieldKey) -> (any CKRecordValueProtocol)? { get { all[k] } set { setObject(newValue, forKey: k) } }
    open subscript<T: CKRecordValueProtocol>(_ k: FieldKey) -> T? { get { all[k] as? T } set { setObject(newValue, forKey: k) } }
    open func allKeys() -> [FieldKey] { all.keys.sorted() }
    open func changedKeys() -> [FieldKey] { changed.sorted() }
    open func allTokens() -> [String] { all.values.compactMap { $0 as? String }.flatMap { $0.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map { $0.lowercased() } } }
    open func setParent(_ r: CKRecord?) { parent = r.map { Reference(record: $0, action: .none) } }
    open func setParent(_ i: ID?) { parent = i.map { Reference(recordID: $0, action: .none) } }
    /// Those that even Apple can't read.
    public final class Encrypted: CKRecordKeyValueSetting, @unchecked Sendable {
        private unowned let own: CKRecord
        init(_ r: CKRecord) { own = r }
        public subscript(_ k: FieldKey) -> (any CKRecordValueProtocol)? { get { own.hidden[k] } set { own.hidden[k] = CKRecord.kept(newValue) } }
        public func object(forKey k: FieldKey) -> (any CKRecordValueProtocol)? { self[k] }
        public func setObject(_ v: (any CKRecordValueProtocol)?, forKey k: FieldKey) { self[k] = v }
        public func allKeys() -> [FieldKey] { own.hidden.keys.sorted() }
        public func changedKeys() -> [FieldKey] { allKeys() }
    }
    open var encryptedValues: any CKRecordKeyValueSetting { Encrypted(self) }

    public static var supportsSecureCoding: Bool { true }
    open func encodeSystemFields(with c: NSCoder) { c.encode(recordType, forKey: "RecordType"); c.encode(recordID, forKey: "RecordID"); c.encode(parent, forKey: "ParentReference") }
    public func encode(with c: NSCoder) { encodeSystemFields(with: c); c.encode(all as NSDictionary, forKey: "RecordValues") }
    public required init?(coder c: NSCoder) {
        guard let t = (c.decodeObject(of: NSString.self, forKey: "RecordType") as String?), let i = c.decodeObject(of: ID.self, forKey: "RecordID") else { return nil }
        (recordType, recordID) = (t, i)
        parent = c.decodeObject(of: Reference.self, forKey: "ParentReference")
        for (k, v) in c.decodeObject(forKey: "RecordValues") as? [String: Any] ?? [:] { all[k] = v as? any CKRecordValueProtocol }
    }
    public func copy(with: NSZone? = nil) -> Any { let r = CKRecord(recordType: recordType, recordID: recordID); (r.all, r.changed, r.hidden, r.parent) = (all, changed, hidden, parent); return r }
    open override var description: String { "<CKRecord: \(recordType); recordID=\(recordID.recordName):(\(recordID.zoneID.zoneName):\(recordID.zoneID.ownerName)), values={\(all.keys.sorted().map { "\($0)=\(all[$0]!)" }.joined(separator: ", "))}>" }
}
public protocol CKRecordKeyValueSetting: AnyObject {
    subscript(_ k: CKRecord.FieldKey) -> (any CKRecordValueProtocol)? { get set }
    func object(forKey k: CKRecord.FieldKey) -> (any CKRecordValueProtocol)?
    func setObject(_ v: (any CKRecordValueProtocol)?, forKey k: CKRecord.FieldKey)
    func allKeys() -> [CKRecord.FieldKey]
    func changedKeys() -> [CKRecord.FieldKey]
}
extension CKRecordKeyValueSetting { public subscript<T: CKRecordValueProtocol>(_ k: CKRecord.FieldKey) -> T? { get { object(forKey: k) as? T } set { setObject(newValue, forKey: k) } } }
extension CKRecord: CKRecordKeyValueSetting {}
open class CKAsset: NSObject, CKRecordValue, @unchecked Sendable { public let fileURL: URL?; public init(fileURL: URL) { self.fileURL = fileURL } }

open class CKQuery: NSObject, NSCopying, @unchecked Sendable {
    public let recordType: CKRecord.RecordType, predicate: NSPredicate
    open var sortDescriptors: [NSSortDescriptor]?
    public init(recordType: CKRecord.RecordType, predicate: NSPredicate) { (self.recordType, self.predicate) = (recordType, predicate) }
    public func copy(with: NSZone? = nil) -> Any { let q = CKQuery(recordType: recordType, predicate: predicate); q.sortDescriptors = sortDescriptors; return q }
}
open class CKLocationSortDescriptor: NSSortDescriptor, @unchecked Sendable { public let relativeLocation: CLLocation; public init(key: String, relativeLocation: CLLocation) { self.relativeLocation = relativeLocation; super.init(key: key, ascending: true, selector: nil) }; public required init?(coder: NSCoder) { unready("CKLocationSortDescriptor in an archive") } }
public final class CKServerChangeToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable { private override init() {}; public static var supportsSecureCoding: Bool { true }; public func encode(with: NSCoder) {}; public init?(coder: NSCoder) { nil }; public func copy(with: NSZone? = nil) -> Any { self } }

// MARK: Who is told of changes

open class CKSubscription: NSObject, NSCopying, @unchecked Sendable {
    public typealias ID = String
    @_foreign("CKSubscriptionType") public enum SubscriptionType: Int, Sendable { case query = 1, recordZone = 2, database = 3 }
    open class NotificationInfo: NSObject, NSCopying, @unchecked Sendable {
        open var alertBody: String?, alertLocalizationKey: String?, alertLocalizationArgs: [CKRecord.FieldKey]?, title: String?, titleLocalizationKey: String?, titleLocalizationArgs: [CKRecord.FieldKey]?, subtitle: String?, subtitleLocalizationKey: String?, subtitleLocalizationArgs: [CKRecord.FieldKey]?
        open var alertActionLocalizationKey: String?, alertLaunchImage: String?, soundName: String?, desiredKeys: [CKRecord.FieldKey]?, shouldBadge = false, shouldSendContentAvailable = false, shouldSendMutableContent = false, category: String?, collapseIDKey: String?
        public override init() { super.init() }
        public convenience init(alertBody: String? = nil, alertLocalizationKey: String? = nil, alertLocalizationArgs: [CKRecord.FieldKey] = [], title: String? = nil, titleLocalizationKey: String? = nil, titleLocalizationArgs: [CKRecord.FieldKey] = [], subtitle: String? = nil, subtitleLocalizationKey: String? = nil, subtitleLocalizationArgs: [CKRecord.FieldKey] = [], alertActionLocalizationKey: String? = nil, alertLaunchImage: String? = nil, soundName: String? = nil, desiredKeys: [CKRecord.FieldKey] = [], shouldBadge: Bool = false, shouldSendContentAvailable: Bool = false, shouldSendMutableContent: Bool = false, category: String? = nil, collapseIDKey: String? = nil) {
            self.init()
            (self.alertBody, self.alertLocalizationKey, self.alertLocalizationArgs, self.title, self.titleLocalizationKey, self.titleLocalizationArgs) = (alertBody, alertLocalizationKey, alertLocalizationArgs, title, titleLocalizationKey, titleLocalizationArgs)
            (self.subtitle, self.subtitleLocalizationKey, self.subtitleLocalizationArgs, self.alertActionLocalizationKey, self.alertLaunchImage, self.soundName) = (subtitle, subtitleLocalizationKey, subtitleLocalizationArgs, alertActionLocalizationKey, alertLaunchImage, soundName)
            (self.desiredKeys, self.shouldBadge, self.shouldSendContentAvailable, self.shouldSendMutableContent, self.category, self.collapseIDKey) = (desiredKeys, shouldBadge, shouldSendContentAvailable, shouldSendMutableContent, category, collapseIDKey)
        }
        public func copy(with: NSZone? = nil) -> Any { self }
    }
    public let subscriptionID: ID, subscriptionType: SubscriptionType
    open var notificationInfo: NotificationInfo?
    fileprivate init(_ i: ID, _ t: SubscriptionType) { (subscriptionID, subscriptionType) = (i, t) }
    public func copy(with: NSZone? = nil) -> Any { self }
}
open class CKQuerySubscription: CKSubscription, @unchecked Sendable {
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let firesOnRecordCreation = Self(rawValue: 1), firesOnRecordUpdate = Self(rawValue: 2), firesOnRecordDeletion = Self(rawValue: 4), firesOnce = Self(rawValue: 8) }
    public let recordType: CKRecord.RecordType?, predicate: NSPredicate, querySubscriptionOptions: Options
    open var zoneID: CKRecordZone.ID?
    public init(recordType: CKRecord.RecordType, predicate: NSPredicate, subscriptionID: ID = UUID().uuidString, options: Options = []) { (self.recordType, self.predicate, querySubscriptionOptions) = (recordType, predicate, options); super.init(subscriptionID, .query) }
}
open class CKRecordZoneSubscription: CKSubscription, @unchecked Sendable { public let zoneID: CKRecordZone.ID; open var recordType: CKRecord.RecordType?; public init(zoneID: CKRecordZone.ID, subscriptionID: ID = UUID().uuidString) { self.zoneID = zoneID; super.init(subscriptionID, .recordZone) } }
open class CKDatabaseSubscription: CKSubscription, @unchecked Sendable { open var recordType: CKRecord.RecordType?; public init(subscriptionID: ID = UUID().uuidString) { super.init(subscriptionID, .database) } }
/// What came by push. None does here; one that a test hands over is read.
open class CKNotification: NSObject, @unchecked Sendable {
    @_foreign("CKNotificationType") public enum NotificationType: Int, Sendable { case query = 1, recordZone = 2, readNotification = 3, database = 4 }
    public let notificationType: NotificationType, containerIdentifier: String?, subscriptionID: CKSubscription.ID?, alertBody: String?
    private init(_ t: NotificationType, _ c: String?, _ s: String?, _ a: String?) { (notificationType, containerIdentifier, subscriptionID, alertBody) = (t, c, s, a) }
    public convenience init?(fromRemoteNotificationDictionary d: [AnyHashable: Any]) {
        guard let ck = d["ck"] as? [String: Any] else { return nil }
        let (kind, own): (NotificationType, [String: Any]?) = ck["qry"] != nil ? (.query, ck["qry"] as? [String: Any]) : ck["fet"] != nil ? (.recordZone, ck["fet"] as? [String: Any]) : (.database, ck["met"] as? [String: Any])
        self.init(kind, ck["cid"] as? String, own?["sid"] as? String, ((d["aps"] as? [String: Any])?["alert"] as? [String: Any])?["body"] as? String)
    }
}

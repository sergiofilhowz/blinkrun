@_exported import CoreLocation
@_exported import Foundation

// What is kept in iCloud: records, zones, references and files. They are made, filled and read here as anywhere; only the way to the
// servers is missing (`Databases.swift`).

public let CKErrorDomain = "CKErrorDomain", CKPartialErrorsByItemIDKey = "CKPartialErrors", CKRecordChangedErrorAncestorRecordKey = "AncestorRecord", CKRecordChangedErrorServerRecordKey = "ServerRecord", CKRecordChangedErrorClientRecordKey = "ClientRecord", CKErrorRetryAfterKey = "CKRetryAfter", CKErrorUserDidResetEncryptedDataKey = "CKUserDidResetEncryptedData"
public struct CKError: _BridgedStoredNSError, CustomStringConvertible, @unchecked Sendable {
    public var description: String { "\(_nsError)" }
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
    public static let alreadyShared = Code.alreadyShared, assetFileModified = Code.assetFileModified, assetNotAvailable = Code.assetNotAvailable, badDatabase = Code.badDatabase, incompatibleVersion = Code.incompatibleVersion, managedAccountRestricted = Code.managedAccountRestricted, participantMayNeedVerification = Code.participantMayNeedVerification, referenceViolation = Code.referenceViolation, resultsTruncated = Code.resultsTruncated, serverResponseLost = Code.serverResponseLost, tooManyParticipants = Code.tooManyParticipants, participantAlreadyInvited = Code.participantAlreadyInvited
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
open class CKRecordZone: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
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
        open override var description: String { _said("CKRecordZoneID", "zoneName=\(zoneName), ownerName=\(ownerName)") }
        final var _short: String { "\(zoneName):\(ownerName)" }
    }
    public struct Capabilities: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let fetchChanges = Self(rawValue: 1), atomic = Self(rawValue: 2), sharing = Self(rawValue: 4), zoneWideSharing = Self(rawValue: 8) }
    public let zoneID: ID
    /// Known once it is on a server
    open var capabilities: Capabilities { [] }
    open var share: CKRecord.Reference? { nil }
    public init(zoneName: String) { zoneID = ID(zoneName: zoneName) }
    public init(zoneID: ID) { self.zoneID = zoneID }
    /// Whether every record has a key of its own, or the zone one for all
    @_foreign("CKRecordZoneEncryptionScope") public enum EncryptionScope: Int, Sendable { case perRecord, perZone }
    open var encryptionScope = EncryptionScope.perRecord
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(zoneID, forKey: "ZoneID"); c.encode(encryptionScope.rawValue, forKey: "EncryptionScope") }
    public required init?(coder c: NSCoder) { guard let i = c.decodeObject(of: ID.self, forKey: "ZoneID") else { return nil }; zoneID = i; super.init(); encryptionScope = EncryptionScope(rawValue: c.decodeInteger(forKey: "EncryptionScope")) ?? .perRecord }
    open class func `default`() -> CKRecordZone { CKRecordZone(zoneID: .default) }
    public func copy(with: NSZone? = nil) -> Any { self }
    open override var description: String { _said("CKRecordZone", "zoneID=\(zoneID._short), capabilities=(none), encryptionScope=per-\(encryptionScope == .perZone ? "zone" : "record"), share=\(share.map { "\($0)" } ?? "<null>")") }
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
        open override var description: String { _said("CKRecordID", "recordName=\(recordName), zoneID=\(zoneID._short)") }
        final var _short: String { "\(recordName):(\(zoneID._short))" }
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
        open override var description: String { _said("CKReference", "recordID=\(recordID)") }
        open override var debugDescription: String { "[\(_said("CKReference")) recordID=\"\(recordID)\"]" }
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
    open private(set) var share: Reference?
    /// A record that a share is made for knows of it at once.
    func isShared(by s: CKShare) { share = Reference(record: s, action: .none) }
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
        precondition(k.hasPrefix("cloudkit.") || k.first.map { $0.isASCII && $0.isLetter } == true && k.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }, "*** Terminating app due to uncaught exception 'NSInvalidArgumentException', reason: '\"\(k)\" is not a valid field name'")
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
    public func copy(with: NSZone? = nil) -> Any { let r = CKRecord(recordType: recordType, recordID: recordID); (r.all, r.changed, r.hidden, r.parent, r.share) = (all, changed, hidden, parent, share); return r }
    open override var description: String { _said("CKRecord") }
    /// With all that is in it: a list of texts is as Swift writes one, and a number says of what type it was.
    open override var debugDescription: String {
        func said(_ v: any CKRecordValueProtocol) -> String {
            switch v {
            case let s as String: "\"\(s)\""
            case let n as NSNumber: "\(n) (type \(String(cString: n.objCType)))"
            case let all as [String]: "\(all)"
            default: "\(v)"
            }
        }
        let server: [(String, Any?)] = [("creatorUserRecordID", creatorUserRecordID), ("lastModifiedUserRecordID", lastModifiedUserRecordID), ("creationTimestamp", creationDate), ("modificationTimestamp", modificationDate), ("creationDate", creationDate), ("modificationDate", modificationDate)]
        let own = allKeys().map { "\($0)\(changed.contains($0) ? " (modified)" : "") -> \(said(all[$0]!))" } + hidden.keys.sorted().map { "\($0) (modified) (encrypted) -> \(said(hidden[$0]!))" }
        return "\(description)\n{\n" + (server.map { "\($0) -> \($1 ?? "(null)")" } + own).map { "\t\($0)\n" }.joined() + "}"
    }
}
extension NSObject {
    /// As everything of CloudKit's says itself: where it is, then what it has
    final func _said(_ name: String, _ more: String = "") -> String { "<\(name): 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))\(more.isEmpty ? "" : "; \(more)")>" }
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
public struct CKRecordKeyValueIterator: IteratorProtocol { fileprivate var all: [(CKRecord.FieldKey, any CKRecordValueProtocol)]; public mutating func next() -> (CKRecord.FieldKey, any CKRecordValueProtocol)? { all.isEmpty ? nil : all.removeFirst() } }
extension CKRecord: Sequence { public func makeIterator() -> CKRecordKeyValueIterator { CKRecordKeyValueIterator(all: allKeys().map { ($0, self[$0]!) }) } }
public let CKRecordNameZoneWideShare = "cloudkit.zoneshare"
open class CKAsset: NSObject, CKRecordValue, @unchecked Sendable {
    public let fileURL: URL?
    private lazy var own = UUID()
    public init(fileURL: URL) { self.fileURL = fileURL }
    open override var description: String { _said("CKAsset", "path=\(fileURL?.path ?? "(null)"), UUID=\(own)") }
    /// Of a file that is in iCloud already, which another app hands over
    public struct ExportedAssetID: Hashable, Codable, Sendable {}
    public convenience init(importing: ExportedAssetID) { unready("a file of iCloud's from another app") }
}

open class CKQuery: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public required init(coder: NSCoder) { unready("an archive of a CKQuery") }
    open func encode(with c: NSCoder) { unready("an archive of a CKQuery") }
    public let recordType: CKRecord.RecordType, predicate: NSPredicate
    open var sortDescriptors: [NSSortDescriptor]?
    public init(recordType: CKRecord.RecordType, predicate: NSPredicate) { (self.recordType, self.predicate) = (recordType, predicate) }
    public func copy(with: NSZone? = nil) -> Any { let q = CKQuery(recordType: recordType, predicate: predicate); q.sortDescriptors = sortDescriptors; return q }
    open override var description: String { _said("CKQuery", "recordType=\(recordType), predicate=\(predicate)") }
}
open class CKLocationSortDescriptor: NSSortDescriptor, @unchecked Sendable { public let relativeLocation: CLLocation; public init(key: String, relativeLocation: CLLocation) { self.relativeLocation = relativeLocation; super.init(key: key, ascending: true, selector: nil) }; public required init(coder: NSCoder) { unready("CKLocationSortDescriptor in an archive") } }
public final class CKServerChangeToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable { private override init() {}; public static var supportsSecureCoding: Bool { true }; public func encode(with: NSCoder) {}; public init?(coder: NSCoder) { nil }; public func copy(with: NSZone? = nil) -> Any { self } }

// MARK: Who is told of changes

open class CKSubscription: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public typealias ID = String
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(subscriptionID, forKey: "SubscriptionID"); c.encode(subscriptionType.rawValue, forKey: "SubscriptionType"); c.encode(notificationInfo, forKey: "NotificationInfo") }
    public required init?(coder c: NSCoder) { guard let i = c.decodeObject(of: NSString.self, forKey: "SubscriptionID") as String?, let t = SubscriptionType(rawValue: c.decodeInteger(forKey: "SubscriptionType")) else { return nil }; (subscriptionID, subscriptionType) = (i, t); super.init(); notificationInfo = c.decodeObject(of: NotificationInfo.self, forKey: "NotificationInfo") }
    @_foreign("CKSubscriptionType") public enum SubscriptionType: Int, Sendable { case query = 1, recordZone = 2, database = 3 }
    open class NotificationInfo: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        private static let words: [ReferenceWritableKeyPath<NotificationInfo, String?>] = [\.alertBody, \.alertLocalizationKey, \.title, \.titleLocalizationKey, \.subtitle, \.subtitleLocalizationKey, \.alertActionLocalizationKey, \.alertLaunchImage, \.soundName, \.category, \.collapseIDKey]
        private static let lists: [ReferenceWritableKeyPath<NotificationInfo, [String]?>] = [\.alertLocalizationArgs, \.titleLocalizationArgs, \.subtitleLocalizationArgs, \.desiredKeys]
        private static let flags: [ReferenceWritableKeyPath<NotificationInfo, Bool>] = [\.shouldBadge, \.shouldSendContentAvailable, \.shouldSendMutableContent]
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) {
            for (i, k) in Self.words.enumerated() { c.encode(self[keyPath: k], forKey: "w\(i)") }
            for (i, k) in Self.lists.enumerated() { c.encode(self[keyPath: k] as NSArray?, forKey: "l\(i)") }
            for (i, k) in Self.flags.enumerated() { c.encode(self[keyPath: k], forKey: "f\(i)") }
        }
        public required convenience init?(coder c: NSCoder) {
            self.init()
            for (i, k) in Self.words.enumerated() { self[keyPath: k] = c.decodeObject(of: NSString.self, forKey: "w\(i)") as String? }
            for (i, k) in Self.lists.enumerated() { self[keyPath: k] = c.decodeObject(of: [NSArray.self, NSString.self], forKey: "l\(i)") as? [String] }
            for (i, k) in Self.flags.enumerated() { self[keyPath: k] = c.decodeBool(forKey: "f\(i)") }
        }
        open var alertBody: String?, alertLocalizationKey: String?, alertLocalizationArgs: [CKRecord.FieldKey]?, title: String?, titleLocalizationKey: String?, titleLocalizationArgs: [CKRecord.FieldKey]?, subtitle: String?, subtitleLocalizationKey: String?, subtitleLocalizationArgs: [CKRecord.FieldKey]?
        open var alertActionLocalizationKey: String?, alertLaunchImage: String?, soundName: String?, desiredKeys: [CKRecord.FieldKey]?, shouldBadge = false, shouldSendContentAvailable = false, shouldSendMutableContent = false, category: String?, collapseIDKey: String?
        public override init() { super.init() }
        public convenience init(alertBody: String? = nil, alertLocalizationKey: String? = nil, alertLocalizationArgs: [CKRecord.FieldKey] = [], title: String? = nil, titleLocalizationKey: String? = nil, titleLocalizationArgs: [CKRecord.FieldKey] = [], subtitle: String? = nil, subtitleLocalizationKey: String? = nil, subtitleLocalizationArgs: [CKRecord.FieldKey] = [], alertActionLocalizationKey: String? = nil, alertLaunchImage: String? = nil, soundName: String? = nil, desiredKeys: [CKRecord.FieldKey] = [], shouldBadge: Bool = false, shouldSendContentAvailable: Bool = false, shouldSendMutableContent: Bool = false, category: String? = nil, collapseIDKey: String? = nil) {
            self.init()
            (self.alertBody, self.alertLocalizationKey, self.alertLocalizationArgs, self.title, self.titleLocalizationKey, self.titleLocalizationArgs) = (alertBody, alertLocalizationKey, alertLocalizationArgs, title, titleLocalizationKey, titleLocalizationArgs)
            (self.subtitle, self.subtitleLocalizationKey, self.subtitleLocalizationArgs, self.alertActionLocalizationKey, self.alertLaunchImage, self.soundName) = (subtitle, subtitleLocalizationKey, subtitleLocalizationArgs, alertActionLocalizationKey, alertLaunchImage, soundName)
            (self.desiredKeys, self.shouldBadge, self.shouldSendContentAvailable, self.shouldSendMutableContent, self.category, self.collapseIDKey) = (desiredKeys, shouldBadge, shouldSendContentAvailable, shouldSendMutableContent, category, collapseIDKey)
        }
        public func copy(with: NSZone? = nil) -> Any {
            let n = NotificationInfo()
            for k in Self.words { n[keyPath: k] = self[keyPath: k] }
            for k in Self.lists { n[keyPath: k] = self[keyPath: k] }
            for k in Self.flags { n[keyPath: k] = self[keyPath: k] }
            return n
        }
        open override var description: String { _said("CKNotificationInfo") }
        open override var debugDescription: String {
            // The mark before a key, and none behind it, is Apple's.
            let all: [(String, Any?)] = [
                ("alertBody", alertBody), ("alertLocalizationKey", "\"" + (alertLocalizationKey ?? "(null)")), ("alertLocalizationArgs", alertLocalizationArgs ?? []),
                ("title", title), ("titleLocalizationKey", "\"" + (titleLocalizationKey ?? "(null)")), ("titleLocalizationArgs", titleLocalizationArgs ?? []),
                ("subtitle", subtitle), ("subtitleLocalizationKey", "\"" + (subtitleLocalizationKey ?? "(null)")), ("subtitleLocalizationArgs", subtitleLocalizationArgs ?? []),
                ("alertActionLocalizationKey", alertActionLocalizationKey), ("alertLaunchImage", alertLaunchImage), ("soundName", soundName), ("desiredKeys", desiredKeys ?? []),
                ("shouldBadge", shouldBadge), ("shouldSendContentAvailable", shouldSendContentAvailable), ("shouldSendMutableContent", shouldSendMutableContent), ("category", category), ("collapseIDKey", collapseIDKey),
            ]
            return all.map { "\t\($0) -> \($1 ?? "(null)")\n" }.joined()
        }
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
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(recordType, forKey: "RecordType"); c.encode(predicate, forKey: "Predicate"); c.encode(Int(querySubscriptionOptions.rawValue), forKey: "Options"); c.encode(zoneID, forKey: "ZoneID") }
    public required init(coder c: NSCoder) {
        guard let p = c.decodeObject(forKey: "Predicate") as? NSPredicate else { fatalError("no condition in the archive of a subscription") }
        (recordType, predicate, querySubscriptionOptions) = (c.decodeObject(of: NSString.self, forKey: "RecordType") as String?, p, Options(rawValue: UInt(c.decodeInteger(forKey: "Options"))))
        super.init(coder: c)!
        zoneID = c.decodeObject(of: CKRecordZone.ID.self, forKey: "ZoneID")
    }
    open override var description: String { _said("CKQuerySubscription", "; Query Subscription: recordType=\(recordType ?? "(null)"), predicate=\(predicate), subscriptionOptions=\(querySubscriptionOptions.rawValue), subscriptionID=\(subscriptionID), zoneID=\(zoneID.map { "\($0)" } ?? "(null)")") }
}
open class CKRecordZoneSubscription: CKSubscription, @unchecked Sendable { public let zoneID: CKRecordZone.ID; open var recordType: CKRecord.RecordType?; public init(zoneID: CKRecordZone.ID, subscriptionID: ID = UUID().uuidString) { self.zoneID = zoneID; super.init(subscriptionID, .recordZone) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(zoneID, forKey: "ZoneID"); c.encode(recordType, forKey: "RecordType") }
    public required init(coder c: NSCoder) { guard let z = c.decodeObject(of: CKRecordZone.ID.self, forKey: "ZoneID") else { fatalError("no subscription in the archive") }; zoneID = z; super.init(coder: c)!; recordType = c.decodeObject(of: NSString.self, forKey: "RecordType") as String? }
    open override var description: String { _said("CKRecordZoneSubscription", "; RecordZone Subscription: zoneID=\(zoneID), recordType=\(recordType ?? "(null)"), subscriptionID=\(subscriptionID)") }
}
open class CKDatabaseSubscription: CKSubscription, @unchecked Sendable { open var recordType: CKRecord.RecordType?; public init(subscriptionID: ID = UUID().uuidString) { super.init(subscriptionID, .database) }
    public override func encode(with c: NSCoder) { super.encode(with: c); c.encode(recordType, forKey: "RecordType") }
    public required init(coder c: NSCoder) { super.init(coder: c)!; recordType = c.decodeObject(of: NSString.self, forKey: "RecordType") as String? }
    open override var description: String { _said("CKDatabaseSubscription", "; Database Subscription: recordType=\(recordType ?? "(null)"), subscriptionID=\(subscriptionID)") }
}
/// What came by push. None does here; one that a test hands over is read.
open class CKNotification: NSObject, @unchecked Sendable {
    @_foreign("CKNotificationType") public enum NotificationType: Int, Sendable { case query = 1, recordZone = 2, readNotification = 3, database = 4 }
    open class ID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
        let own: String
        init(_ s: String) { own = s }
        public static var supportsSecureCoding: Bool { true }
        public func encode(with c: NSCoder) { c.encode(own, forKey: "NotificationUUID") }
        public required init?(coder c: NSCoder) { guard let s = c.decodeObject(of: NSString.self, forKey: "NotificationUUID") as String? else { return nil }; own = s }
        public func copy(with: NSZone? = nil) -> Any { self }
        open override func isEqual(_ o: Any?) -> Bool { (o as? ID)?.own == own }
        open override var hash: Int { own.hash }
    }
    public let notificationType: NotificationType
    /// What iCloud puts into every one, under short names
    fileprivate let all: [String: Any], part: [String: Any], alert: [String: Any], aps: [String: Any]
    fileprivate init(_ t: NotificationType, _ c: [String: Any], _ p: [String: Any], _ a: [String: Any]) { (notificationType, all, part, aps, alert) = (t, c, p, a, a["alert"] as? [String: Any] ?? (a["alert"] as? String).map { ["body": $0] } ?? [:]) }
    /// Apple's gives back one of the class of what it is about. Here it becomes that one: an object begins with its class.
    public convenience init?(fromRemoteNotificationDictionary d: [AnyHashable: Any]) {
        guard let ck = d["ck"] as? [String: Any] else { return nil }
        let a = d["aps"] as? [String: Any] ?? [:]
        if let p = ck["qry"] as? [String: Any] { self.init(.query, ck, p, a) } else if let p = ck["fet"] as? [String: Any] { self.init(.recordZone, ck, p, a) } else { self.init(.database, ck, ck["met"] as? [String: Any] ?? [:], a) }
        guard type(of: self) == CKNotification.self else { return }
        let own = notificationType == .query ? CKQueryNotification(notificationType, all, part, aps) : notificationType == .recordZone ? CKRecordZoneNotification(notificationType, all, part, aps) : CKDatabaseNotification(notificationType, all, part, aps)
        withExtendedLifetime(own) { UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()).copyMemory(from: Unmanaged.passUnretained(own).toOpaque(), byteCount: 8) }
    }
    open var containerIdentifier: String? { all["cid"] as? String }
    open var notificationID: ID? { (all["nid"] as? String).map { ID($0) } }
    open var subscriptionID: CKSubscription.ID? { part["sid"] as? String }
    open var subscriptionOwnerUserRecordID: CKRecord.ID? { (all["ckuserid"] as? String).map { CKRecord.ID(recordName: $0) } }
    /// Whether there was more than fits
    open var isPruned: Bool { (all["p"] as? NSNumber)?.boolValue ?? false }
    open var alertBody: String? { alert["body"] as? String }
    open var alertLocalizationKey: String? { alert["loc-key"] as? String }
    open var alertLocalizationArgs: [String]? { alert["loc-args"] as? [String] }
    open var alertActionLocalizationKey: String? { alert["action-loc-key"] as? String }
    open var alertLaunchImage: String? { alert["launch-image"] as? String }
    open var title: String? { alert["title"] as? String }
    open var titleLocalizationKey: String? { alert["title-loc-key"] as? String }
    open var titleLocalizationArgs: [String]? { alert["title-loc-args"] as? [String] }
    open var subtitle: String? { alert["subtitle"] as? String }
    open var subtitleLocalizationKey: String? { alert["subtitle-loc-key"] as? String }
    open var subtitleLocalizationArgs: [String]? { alert["subtitle-loc-args"] as? [String] }
    open var soundName: String? { aps["sound"] as? String }
    open var badge: NSNumber? { aps["badge"] as? NSNumber }
    open var category: String? { aps["category"] as? String }
    fileprivate var scope: CKDatabase.Scope { (part["dbs"] as? NSNumber).flatMap { CKDatabase.Scope(rawValue: $0.intValue) } ?? .private }
    fileprivate var zone: CKRecordZone.ID? { (part["zid"] as? String).map { CKRecordZone.ID(zoneName: $0, ownerName: part["zoid"] as? String ?? CKCurrentUserDefaultName) } }
}
open class CKQueryNotification: CKNotification, @unchecked Sendable {
    @_foreign("CKQueryNotificationReason") public enum Reason: Int, Sendable { case recordCreated = 1, recordUpdated, recordDeleted }
    open var queryNotificationReason: Reason { (part["fo"] as? NSNumber).flatMap { Reason(rawValue: $0.intValue) } ?? .recordCreated }
    open var recordFields: [String: Any]? { part["af"] as? [String: Any] }
    open var recordID: CKRecord.ID? { (part["rid"] as? String).map { CKRecord.ID(recordName: $0, zoneID: zone ?? .default) } }
    open var databaseScope: CKDatabase.Scope { scope }
}
open class CKRecordZoneNotification: CKNotification, @unchecked Sendable { open var recordZoneID: CKRecordZone.ID? { zone }; open var databaseScope: CKDatabase.Scope { scope } }
open class CKDatabaseNotification: CKNotification, @unchecked Sendable { open var databaseScope: CKDatabase.Scope { scope } }

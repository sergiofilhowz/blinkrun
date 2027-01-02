import Foundation

// What was changed since an app last looked. Apple hands it out to Objective-C only; in Swift all of it can be written and nothing gives one.

open class CNFetchRequest: NSObject {}
public final class CNFetchResult<ValueType: AnyObject>: NSObject { public let value: ValueType, currentHistoryToken: Data; init(_ v: ValueType, _ t: Data) { (value, currentHistoryToken) = (v, t) } }
public final class CNChangeHistoryFetchRequest: CNFetchRequest, NSSecureCoding {
    public var startingToken: Data?, additionalContactKeyDescriptors: [CNKeyDescriptor]?, shouldUnifyResults = true, mutableObjects = false, includeGroupChanges = false, excludedTransactionAuthors: [String]?
    public override init() {}
    public static var supportsSecureCoding: Bool { true }
    public func encode(with c: NSCoder) { c.encode(startingToken, forKey: "token"); c.keep([shouldUnifyResults, mutableObjects, includeGroupChanges]); c.keep(excludedTransactionAuthors, "authors"); c.keep(additionalContactKeyDescriptors.map(keysOf), "keys") }
    public init?(coder c: NSCoder) {
        guard let all = c.kept([Bool].self), all.count == 3 else { return nil }
        (startingToken, shouldUnifyResults, mutableObjects, includeGroupChanges, excludedTransactionAuthors) = (c.decodeObject(of: NSData.self, forKey: "token") as Data?, all[0], all[1], all[2], c.kept([String]?.self, "authors") ?? nil)
        additionalContactKeyDescriptors = c.kept([String]?.self, "keys") ?? nil
    }
}
func keysOf(_ k: [CNKeyDescriptor]) -> [String] { CNContact.names(k).sorted() }

open class CNChangeHistoryEvent: NSObject, NSCopying, NSSecureCoding {
    override init() {}
    public static var supportsSecureCoding: Bool { true }
    public func copy(with: NSZone? = nil) -> Any { self }
    public func encode(with: NSCoder) {}
    public required init?(coder: NSCoder) {}
    open func accept(_ v: any CNChangeHistoryEventVisitor) {}
}
public final class CNChangeHistoryDropEverythingEvent: CNChangeHistoryEvent { public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit(self) } }
public final class CNChangeHistoryAddContactEvent: CNChangeHistoryEvent {
    public let contact: CNContact, containerIdentifier: String?
    init(_ contact: CNContact, _ containerIdentifier: String?) { self.contact = contact; self.containerIdentifier = containerIdentifier; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit(self) }
}
public final class CNChangeHistoryUpdateContactEvent: CNChangeHistoryEvent {
    public let contact: CNContact
    init(_ contact: CNContact) { self.contact = contact; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit(self) }
}
public final class CNChangeHistoryDeleteContactEvent: CNChangeHistoryEvent {
    public let contactIdentifier: String
    init(_ contactIdentifier: String) { self.contactIdentifier = contactIdentifier; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit(self) }
}
public final class CNChangeHistoryAddGroupEvent: CNChangeHistoryEvent {
    public let group: CNGroup, containerIdentifier: String
    init(_ group: CNGroup, _ containerIdentifier: String) { self.group = group; self.containerIdentifier = containerIdentifier; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit?(self) }
}
public final class CNChangeHistoryUpdateGroupEvent: CNChangeHistoryEvent {
    public let group: CNGroup
    init(_ group: CNGroup) { self.group = group; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit?(self) }
}
public final class CNChangeHistoryDeleteGroupEvent: CNChangeHistoryEvent {
    public let groupIdentifier: String
    init(_ groupIdentifier: String) { self.groupIdentifier = groupIdentifier; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visit?(self) }
}
public final class CNChangeHistoryAddMemberToGroupEvent: CNChangeHistoryEvent {
    public let member: CNContact, group: CNGroup
    init(_ member: CNContact, _ group: CNGroup) { self.member = member; self.group = group; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visitAddMember?(self) }
}
public final class CNChangeHistoryRemoveMemberFromGroupEvent: CNChangeHistoryEvent {
    public let member: CNContact, group: CNGroup
    init(_ member: CNContact, _ group: CNGroup) { self.member = member; self.group = group; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visitRemoveMember?(self) }
}
public final class CNChangeHistoryAddSubgroupToGroupEvent: CNChangeHistoryEvent {
    public let subgroup: CNGroup, group: CNGroup
    init(_ subgroup: CNGroup, _ group: CNGroup) { self.subgroup = subgroup; self.group = group; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visitAddSubgroup?(self) }
}
public final class CNChangeHistoryRemoveSubgroupFromGroupEvent: CNChangeHistoryEvent {
    public let subgroup: CNGroup, group: CNGroup
    init(_ subgroup: CNGroup, _ group: CNGroup) { self.subgroup = subgroup; self.group = group; super.init() }
    public required init?(coder: NSCoder) { nil }
    public override func accept(_ v: any CNChangeHistoryEventVisitor) { v.visitRemoveSubgroup?(self) }
}
@objc public protocol CNChangeHistoryEventVisitor: NSObjectProtocol {
    func visit(_ event: CNChangeHistoryDropEverythingEvent)
    func visit(_ event: CNChangeHistoryAddContactEvent)
    func visit(_ event: CNChangeHistoryUpdateContactEvent)
    func visit(_ event: CNChangeHistoryDeleteContactEvent)
    @objc optional func visit(_ event: CNChangeHistoryAddGroupEvent)
    @objc optional func visit(_ event: CNChangeHistoryUpdateGroupEvent)
    @objc optional func visit(_ event: CNChangeHistoryDeleteGroupEvent)
    @objc optional func visitAddMember(_ event: CNChangeHistoryAddMemberToGroupEvent)
    @objc optional func visitRemoveMember(_ event: CNChangeHistoryRemoveMemberFromGroupEvent)
    @objc optional func visitAddSubgroup(_ event: CNChangeHistoryAddSubgroupToGroupEvent)
    @objc optional func visitRemoveSubgroup(_ event: CNChangeHistoryRemoveSubgroupFromGroupEvent)
}

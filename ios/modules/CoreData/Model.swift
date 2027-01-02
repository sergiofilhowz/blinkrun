@_exported import Foundation
import Combine

// What an app says of the things it keeps: entities, what each of them has, and how they belong together.

@_foreign public enum NSAttributeType: UInt, Sendable {
    case undefinedAttributeType = 0, integer16AttributeType = 100, integer32AttributeType = 200, integer64AttributeType = 300, decimalAttributeType = 400, doubleAttributeType = 500, floatAttributeType = 600
    case stringAttributeType = 700, booleanAttributeType = 800, dateAttributeType = 900, binaryDataAttributeType = 1000, UUIDAttributeType = 1100, URIAttributeType = 1200, transformableAttributeType = 1800, objectIDAttributeType = 2000, compositeAttributeType = 2100
}
@_foreign public enum NSDeleteRule: UInt, Sendable { case noActionDeleteRule = 0, nullifyDeleteRule, cascadeDeleteRule, denyDeleteRule }
@_foreign public enum NSFetchIndexElementType: UInt, Sendable { case binary = 0, rTree }

open class NSPropertyDescription: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    open internal(set) unowned(unsafe) var entity: NSEntityDescription
    open var name = "" { didSet { entity._changed() } }
    open var isOptional = true, isTransient = false
    open var userInfo: [AnyHashable: Any]? = [:]
    open var versionHashModifier: String?
    /// What it was called before, and what it is called if nobody says so
    open var renamingIdentifier: String? { get { _was ?? name } set { _was = newValue } }
    final var _was: String?
    open var isIndexed = false, isIndexedBySpotlight = false
    open internal(set) var validationPredicates: [NSPredicate] = [], validationWarnings: [Any] = []
    final var _isBeside = false
    /// Where it stands among all that its entity has. Entities below have it in the same place.
    final var _at = 0
    public override init() { entity = .nobody; super.init() }
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    open func encode(with c: NSCoder) { unready("an archive of a Core Data model") }
    open func setValidationPredicates(_ all: [NSPredicate]?, withValidationWarnings w: [String]?) {
        if (all ?? []).count != (w ?? []).count { _raise(.invalidArgumentException, "Mismatch between length of validation predicates and warnings") }
        (validationPredicates, validationWarnings) = (all ?? [], w ?? [])
    }
    final var _codes: [Int] { get { validationWarnings.compactMap { ($0 as? NSNumber)?.intValue } } set { validationWarnings = newValue.map { NSNumber(value: $0) } } }
    /// What the store's form depends on. The bytes aren't Apple's, when they change is.
    open var versionHash: Data { _hashed(_traits) }
    final var _mark: String { versionHashModifier ?? "" }
    var _traits: String { "\(name)|\(isOptional)|\(isTransient)|\(_mark)" }
    func _copied() -> NSPropertyDescription { unready("a copy of \(type(of: self))") }
    public func copy(with zone: NSZone? = nil) -> Any { _copied() }
    final func _fill(_ c: NSPropertyDescription) {
        (c.name, c.isOptional, c.isTransient, c.userInfo, c.versionHashModifier, c._was) = (name, isOptional, isTransient, userInfo, versionHashModifier, _was)
        (c.validationPredicates, c.validationWarnings, c.isIndexedBySpotlight) = (validationPredicates, validationWarnings, isIndexedBySpotlight)
    }
    final var _said: String { "name \(name), isOptional \(isOptional ? 1 : 0), isTransient \(isTransient ? 1 : 0), entity \(entity === NSEntityDescription.nobody ? "(null)" : entity.name ?? "(null)"), renamingIdentifier \(renamingIdentifier ?? ""), validation predicates (\n\(validationPredicates.map { "    \"\($0)\"\n" }.joined())), warnings (\n\(validationWarnings.map { "    \($0)\n" }.joined())), versionHashModifier \(versionHashModifier ?? "(null)")\n userInfo \(NSDictionary(dictionary: userInfo ?? [:]))" }
    open override var description: String { "(\(super.description)), \(_said)" }
}
func _hashed(_ s: String) -> Data { Data(_digest(3, Array(s.utf8))) }

open class NSAttributeDescription: NSPropertyDescription, @unchecked Sendable {
    public struct AttributeType: RawRepresentable, Hashable, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        init(_ t: NSAttributeType) { rawValue = t.rawValue }
        public static let undefined = Self(.undefinedAttributeType), integer16 = Self(.integer16AttributeType), integer32 = Self(.integer32AttributeType), integer64 = Self(.integer64AttributeType), decimal = Self(.decimalAttributeType), double = Self(.doubleAttributeType), float = Self(.floatAttributeType)
        public static let string = Self(.stringAttributeType), boolean = Self(.booleanAttributeType), date = Self(.dateAttributeType), binaryData = Self(.binaryDataAttributeType), uuid = Self(.UUIDAttributeType), uri = Self(.URIAttributeType), transformable = Self(.transformableAttributeType), objectID = Self(.objectIDAttributeType), composite = Self(.compositeAttributeType)
    }
    open var attributeType = NSAttributeType.undefinedAttributeType { didSet { _own = nil } }
    public final var type: AttributeType { get { AttributeType(attributeType) } set { attributeType = NSAttributeType(rawValue: newValue.rawValue) ?? .undefinedAttributeType } }
    private var _own: String?
    open var attributeValueClassName: String? {
        get {
            if let _own { return _own }
            switch attributeType {
            case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType, .doubleAttributeType, .floatAttributeType, .booleanAttributeType: return "NSNumber"
            case .decimalAttributeType: return "NSDecimalNumber"
            case .stringAttributeType: return "NSString"
            case .dateAttributeType: return "NSDate"
            case .binaryDataAttributeType: return "NSData"
            case .UUIDAttributeType: return "NSUUID"
            case .URIAttributeType: return "NSURL"
            case .objectIDAttributeType: return "NSManagedObjectID"
            case .compositeAttributeType: return "NSDictionary"
            case .transformableAttributeType: return "NSObject"
            case .undefinedAttributeType: return nil
            }
        }
        set { _own = newValue }
    }
    open var defaultValue: Any? { didSet { _first = _Kept(defaultValue, as: self) } }
    /// The same as it is kept
    final var _first = _Kept.none
    /// How SwiftData writes a value that has no plainer form, and reads it
    /// Of which type the one value is that it keeps as a whole, if that has parts of its own
    public final var _whole: Any.Type?
    public final var _code: (out: (Any) -> Data?, back: (Data) -> Any?)?
    open var valueTransformerName: String?, allowsExternalBinaryDataStorage = false, preservesValueInHistoryOnDeletion = false, allowsCloudEncryption = false
    open var elements: [NSAttributeDescription] = []
    override var _traits: String { "a\(super._traits)|\(attributeType.rawValue)|\(valueTransformerName ?? "")" }
    override func _copied() -> NSPropertyDescription {
        let c = Swift.type(of: self) == NSDerivedAttributeDescription.self ? NSDerivedAttributeDescription() : NSAttributeDescription()
        _fill(c)
        (c.attributeType, c.defaultValue, c.valueTransformerName, c.allowsExternalBinaryDataStorage, c.preservesValueInHistoryOnDeletion, c._own) = (attributeType, defaultValue, valueTransformerName, allowsExternalBinaryDataStorage, preservesValueInHistoryOnDeletion, _own)
        (c as? NSDerivedAttributeDescription)?.derivationExpression = (self as? NSDerivedAttributeDescription)?.derivationExpression
        return c
    }
    open override var description: String { "\(super.description), attributeType \(attributeType.rawValue) , attributeValueClassName \(attributeValueClassName ?? "(null)"), defaultValue \(defaultValue.map { "\($0 is Bool ? ($0 as! Bool ? 1 : 0) : $0)" } ?? "(null)"), preservesValueInHistoryOnDeletion \(preservesValueInHistoryOnDeletion ? "YES" : "NO"), allowsCloudEncryption \(allowsCloudEncryption ? "YES" : "NO")" }
}
/// One that the store works out when it is saved: `articles.@count`, `now()`, `canonical:(title)`
open class NSDerivedAttributeDescription: NSAttributeDescription, @unchecked Sendable {
    open var derivationExpression: NSExpression?
}
open class NSCompositeAttributeDescription: NSAttributeDescription, @unchecked Sendable {}

open class NSRelationshipDescription: NSPropertyDescription, @unchecked Sendable {
    open unowned(unsafe) var destinationEntity: NSEntityDescription?
    open unowned(unsafe) var inverseRelationship: NSRelationshipDescription?
    final var _toward: String?, _back: String?
    open var maxCount = 1, minCount = 1, deleteRule = NSDeleteRule.nullifyDeleteRule, isOrdered = false
    open var isToMany: Bool { maxCount != 1 }
    public override init() { super.init(); isOptional = true; minCount = 0 }
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    override var _traits: String { "r\(super._traits)|\(destinationEntity?.name ?? "")|\(inverseRelationship?.name ?? "")|\(minCount)|\(maxCount)|\(isOrdered)" }
    override func _copied() -> NSPropertyDescription {
        let c = NSRelationshipDescription()
        _fill(c)
        (c.maxCount, c.minCount, c.deleteRule, c.isOrdered, c._toward, c._back) = (maxCount, minCount, deleteRule, isOrdered, destinationEntity?.name ?? _toward, inverseRelationship?.name ?? _back)
        return c
    }
    open override var description: String { "\(super.description), destination entity \(destinationEntity?.name ?? "(null)"), inverseRelationship \(inverseRelationship?.name ?? "(null)"), minCount \(minCount), maxCount \(maxCount), isOrdered \(isOrdered ? 1 : 0), deleteRule \(deleteRule.rawValue)" }
}
open class NSFetchedPropertyDescription: NSPropertyDescription, @unchecked Sendable {
    open var fetchRequest: NSFetchRequest<any NSFetchRequestResult>?
    public override init() { super.init(); isTransient = true }
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    override func _copied() -> NSPropertyDescription { let c = NSFetchedPropertyDescription(); _fill(c); c.fetchRequest = fetchRequest; return c }
}
open class NSExpressionDescription: NSPropertyDescription, @unchecked Sendable {
    open var expression: NSExpression?, expressionResultType = NSAttributeType.undefinedAttributeType
    public final var resultType: NSAttributeDescription.AttributeType { get { .init(expressionResultType) } set { expressionResultType = NSAttributeType(rawValue: newValue.rawValue) ?? .undefinedAttributeType } }
    override func _copied() -> NSPropertyDescription { let c = NSExpressionDescription(); _fill(c); (c.expression, c.expressionResultType) = (expression, expressionResultType); return c }
}
open class NSFetchIndexElementDescription: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    open var property: NSPropertyDescription?, collationType: NSFetchIndexElementType, isAscending = true
    open var propertyName: String? { property?.name }
    open internal(set) weak var indexDescription: NSFetchIndexDescription?
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    open func encode(with c: NSCoder) { unready("an archive of a Core Data model") }
    public init(property: NSPropertyDescription, collationType: NSFetchIndexElementType) { (self.property, self.collationType) = (property, collationType) }
    public func copy(with zone: NSZone? = nil) -> Any { let c = NSFetchIndexElementDescription(property: property!, collationType: collationType); c.isAscending = isAscending; return c }
}
open class NSFetchIndexDescription: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    open var name: String, partialIndexPredicate: NSPredicate?
    open var elements: [NSFetchIndexElementDescription] { didSet { join() } }
    private func join() { for e in elements { e.indexDescription = self } }
    open internal(set) weak var entity: NSEntityDescription?
    public init(name: String, elements: [NSFetchIndexElementDescription]?) { (self.name, self.elements) = (name, elements ?? []); super.init(); join() }
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    open func encode(with c: NSCoder) { unready("an archive of a Core Data model") }
    public func copy(with zone: NSZone? = nil) -> Any { let c = NSFetchIndexDescription(name: name, elements: elements); c.partialIndexPredicate = partialIndexPredicate; return c }
}

open class NSEntityDescription: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    /// All that it has, each in its place
    public final var _properties: [NSPropertyDescription] { _all }
    static let nobody = NSEntityDescription()
    open var name: String? { didSet { managedObjectModel?._isRenamed() } }
    open var managedObjectClassName: String! = "NSManagedObject" { didSet { _class = nil } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    open func encode(with c: NSCoder) { unready("an archive of a Core Data model") }
    deinit { for e in subentities where e.superentity === self { e.superentity = nil } }
    open var isAbstract = false
    open internal(set) unowned(unsafe) var managedObjectModel: NSManagedObjectModel!
    open internal(set) unowned(unsafe) var superentity: NSEntityDescription?
    open var subentities: [NSEntityDescription] = [] {
        didSet { for e in oldValue where e.superentity === self { e.superentity = nil }; for e in subentities { e.superentity = self }; _changed() }
    }
    open var subentitiesByName: [String: NSEntityDescription] { Dictionary(subentities.map { ($0.name ?? "", $0) }) { $1 } }
    open var userInfo: [AnyHashable: Any]? = [:]
    open var versionHashModifier: String?
    open var renamingIdentifier: String? { get { _was ?? name } set { _was = newValue } }
    final var _was: String?
    private var ownIndexes: [NSFetchIndexDescription] = []
    /// Also those that a property or `compoundIndexes` asks for, in the way of before there were any of these
    open var indexes: [NSFetchIndexDescription] {
        get { ownIndexes + _own.filter { p in p.isIndexed && !ownIndexes.contains { $0.name == p.name } }.map { index(of: [$0]) } }
        set { ownIndexes = newValue; for i in newValue { i.entity = self } }
    }
    private func index(of all: [NSPropertyDescription]) -> NSFetchIndexDescription {
        let i = NSFetchIndexDescription(name: all.map(\.name).joined(separator: "_"), elements: all.map { NSFetchIndexElementDescription(property: $0, collationType: .binary) })
        i.entity = self
        return i
    }
    open var compoundIndexes: [[Any]] {
        get { ownIndexes.filter { $0.elements.count > 1 }.map { $0.elements.compactMap(\.property) } }
        set { ownIndexes = ownIndexes.filter { $0.elements.count < 2 } + newValue.map { all in index(of: all.compactMap { $0 as? NSPropertyDescription ?? ($0 as? String).flatMap { propertiesByName[$0] } }) } }
    }
    open var coreSpotlightDisplayNameExpression = NSExpression(forKeyPath: "")
    private var ownConstraints: [[Any]] = []
    open var uniquenessConstraints: [[Any]] {
        get { (superentity?.uniquenessConstraints ?? []) + ownConstraints }
        set { ownConstraints = newValue }
    }
    /// What it says by itself, without what it has from above
    final var _own: [NSPropertyDescription] = []
    open var properties: [NSPropertyDescription] {
        get {
            guard let superentity else { return _own }
            // What is from above comes first, but attributes before all else.
            let all = superentity.properties + _own
            return all.filter { $0 is NSAttributeDescription } + all.filter { !($0 is NSAttributeDescription) }
        }
        set {
            _own = newValue.filter { p in p.entity === self || p.entity === NSEntityDescription.nobody || !(superentity?._all.contains { $0 === p } ?? false) }
            for p in _own { p.entity = self }
            _changed()
        }
    }
    private var _known: (all: [NSPropertyDescription], at: [String: Int])?
    private var _table: (all: [NSPropertyDescription], at: [String: Int]) {
        if let _known { return _known }
        // Two models that say the same have it in the same order.
        let all = (superentity?._all ?? []) + _own.sorted { $0.name < $1.name }
        for (i, p) in all.enumerated() { p._at = i }
        let t = (all, Dictionary(all.enumerated().map { ($1.name, $0) }) { $1 })
        _known = t
        return t
    }
    final var _all: [NSPropertyDescription] { _table.all }
    public final func _place(_ key: String) -> Int? { _table.at[key] }
    public final func _name(_ i: Int) -> String { _all[i].name }
    final func _changed() { if self === NSEntityDescription.nobody { return }; (_known, _class, _fresh, _rules) = (nil, nil, nil, nil); for e in subentities { e._changed() } }
    open var propertiesByName: [String: NSPropertyDescription] { Dictionary(_all.map { ($0.name, $0) }) { $1 } }
    open var attributesByName: [String: NSAttributeDescription] { Dictionary(_all.compactMap { p in (p as? NSAttributeDescription).map { (p.name, $0) } }) { $1 } }
    open var relationshipsByName: [String: NSRelationshipDescription] { Dictionary(_all.compactMap { p in (p as? NSRelationshipDescription).map { (p.name, $0) } }) { $1 } }
    open func relationships(forDestination e: NSEntityDescription) -> [NSRelationshipDescription] { _all.compactMap { $0 as? NSRelationshipDescription }.filter { $0.destinationEntity.map { e.isKindOf(entity: $0) } ?? false } }
    open func isKindOf(entity: NSEntityDescription) -> Bool { var at: NSEntityDescription? = self; while let e = at { if e === entity || e.name == entity.name { return true }; at = e.superentity }; return false }
    /// The one at the top: all below it are in one table.
    final var _root: NSEntityDescription { var e = self; while let up = e.superentity { e = up }; return e }
    final var _family: [NSEntityDescription] { [self] + subentities.flatMap { $0._family } }

    /// What a new object begins with
    private var _fresh: [_Kept]?
    final var _nothing: [_Kept] { _all.map { ($0 as? NSRelationshipDescription)?.isToMany ?? false ? .many(nil) : .none } }
    final var _beginning: [_Kept] {
        if let _fresh { return _fresh }
        let all = _all.map { p -> _Kept in (p as? NSAttributeDescription)?._first ?? ((p as? NSRelationshipDescription)?.isToMany == true ? .many(nil) : .none) }
        _fresh = all
        return all
    }
    private var _class: NSManagedObject.Type?
    /// Whether it is what a class of an app stands for: its own, or a model's of SwiftData.
    final func _stands(for t: AnyClass) -> Bool { _modelType == t || _modelType == nil && _type == t }
    /// Whether that class, or one above it, is what this entity is of.
    public final func _isOf(_ t: AnyClass) -> Bool { var e: NSEntityDescription? = self; while let one = e { if one._stands(for: t) { return true }; e = one.superentity }; return false }
    /// SwiftData's class, whose values are in an object of ours
    public final var _modelType: AnyClass?, _objectType = NSManagedObject.self
    final var _type: NSManagedObject.Type {
        if let _class { return _class }
        let found = _found
        _class = found
        return found
    }
    private var _found: NSManagedObject.Type {
        if _modelType != nil { return _objectType }
        let n = managedObjectClassName ?? "NSManagedObject"
        if n == "NSManagedObject" || n.isEmpty { return NSManagedObject.self }
        if let c = NSClassFromString(n) as? NSManagedObject.Type { return c }
        if let c = _classNamed("." + (n.split(separator: ".").last.map(String.init) ?? n)) as? NSManagedObject.Type { return c }
        NSLog("CoreData: warning: Unable to load class named '%@' for entity '%@'.  Class not found, using default NSManagedObject instead.", n, name ?? "")
        return NSManagedObject.self
    }
    /// Which properties want a look before they are saved
    private var _rules: [Int]?
    final var _checked: [Int] {
        if let _rules { return _rules }
        let all = _all.indices.filter { i in let p = _all[i]; return !p.isOptional || !p.validationPredicates.isEmpty || (p as? NSRelationshipDescription).map { $0.isToMany && ($0.minCount > 0 || $0.maxCount > 1) } ?? false }
        _rules = all
        return all
    }
    /// The properties that the class has a `validateName(_:)` of its own for
    private var _asks: (kind: ObjectIdentifier, all: [(Int, (AnyObject, Any?, Any?) throws -> Any?)])?
    final func _asked(of o: NSManagedObject) -> [(Int, (AnyObject, Any?, Any?) throws -> Any?)] {
        let kind = ObjectIdentifier(type(of: o))
        if let _asks, _asks.kind == kind { return _asks.all }
        let all = kind == ObjectIdentifier(NSManagedObject.self) ? [] : _all.indices.compactMap { i in _messageTrying(o, "validate\(_all[i].name.prefix(1).uppercased())\(_all[i].name.dropFirst()):error:").map { (i, $0) } }
        _asks = (kind, all)
        return all
    }

    open var versionHash: Data { _hashed("e\(name ?? "")|\(isAbstract)|\(superentity?.name ?? "")|\(versionHashModifier ?? "")|" + _all.filter { !$0.isTransient || $0 is NSAttributeDescription }.map { $0.versionHash.base64EncodedString() }.sorted().joined(separator: ",")) }
    open func copy(with zone: NSZone? = nil) -> Any { _copied() }
    final func _copied() -> NSEntityDescription {
        let c = NSEntityDescription()
        (c.name, c.managedObjectClassName, c.isAbstract, c.userInfo, c.versionHashModifier, c._was, c.ownConstraints) = (name, managedObjectClassName, isAbstract, userInfo, versionHashModifier, _was, ownConstraints.map { $0.map { ($0 as? NSPropertyDescription)?.name ?? $0 } })
        c.properties = _own.map { $0._copied() }
        c.indexes = indexes.map { i in
            let all = i.elements.compactMap { e -> NSFetchIndexElementDescription? in
                guard let p = c._own.first(where: { $0.name == e.propertyName }) else { return nil }
                let d = NSFetchIndexElementDescription(property: p, collationType: e.collationType)
                d.isAscending = e.isAscending
                return d
            }
            let d = NSFetchIndexDescription(name: i.name, elements: all)
            d.partialIndexPredicate = i.partialIndexPredicate
            return d
        }
        return c
    }
    open class func entity(forEntityName n: String, in context: NSManagedObjectContext) -> NSEntityDescription? {
        guard let m = context.persistentStoreCoordinator?.managedObjectModel else { fatalError("+entityForName: nil is not a legal NSPersistentStoreCoordinator for searching for entity name '\(n)'") }
        return m.entitiesByName[n]
    }
    @discardableResult open class func insertNewObject(forEntityName n: String, into context: NSManagedObjectContext) -> NSManagedObject {
        guard let e = entity(forEntityName: n, in: context) else { _raise(.internalInconsistencyException, "+entityForName: could not locate an entity named '\(n)' in this model.") }
        return e._type.init(entity: e, insertInto: context)
    }
    open override var description: String {
        return "(\(super.description)) name \(name ?? "(null)"), managedObjectClassName \(managedObjectClassName ?? "(null)"), renamingIdentifier \(renamingIdentifier ?? "(null)"), isAbstract \(isAbstract ? 1 : 0), superentity name \(superentity?.name ?? "(null)"), properties \(NSDictionary(dictionary: propertiesByName)), subentities \(NSDictionary(dictionary: subentitiesByName)), userInfo \(NSDictionary(dictionary: userInfo ?? [:])), versionHashModifier \(versionHashModifier ?? "(null)"), uniquenessConstraints (\n\(uniquenessConstraints.map { "    (\n\($0.map { "        \($0)\n" }.joined())    )\n" }.joined()))"
    }
}
extension NSEntityDescription: NSFastEnumeration {}

open class NSManagedObjectModel: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    /// Whether its classes are SwiftData's
    public final var _isSwiftData = false
    /// Only a model that was read from a file has words for its properties: errors of others say `%{PROPERTY}@`.
    final var _hasWords = false
    final var _byClass: [ObjectIdentifier: NSEntityDescription] = [:]
    open var entities: [NSEntityDescription] = [] { didSet { (_byName, _byClass) = (nil, [:]); for e in entities { e.managedObjectModel = self } } }
    private var _byName: [String: NSEntityDescription]?
    final func _isRenamed() { _byName = nil }
    deinit { for e in entities where e.managedObjectModel === self { e.managedObjectModel = nil } }
    /// One that a coordinator has isn't changed any more.
    final var _isUsed = false
    open var entitiesByName: [String: NSEntityDescription] {
        if let _byName { return _byName }
        let all = Dictionary(entities.map { ($0.name ?? "", $0) }) { $1 }
        _byName = all
        return all
    }
    open var versionIdentifiers: Set<AnyHashable> = []
    private var sets: [String: [NSEntityDescription]] = [:]
    open var configurations: [String] { sets.keys.sorted() + ["PF_DEFAULT_CONFIGURATION_NAME"] }
    open func entities(forConfigurationName n: String?) -> [NSEntityDescription]? { n == nil || n == "PF_DEFAULT_CONFIGURATION_NAME" ? entities : sets[n!] }
    open func setEntities(_ all: [NSEntityDescription], forConfigurationName n: String) { sets[n] = all }
    private var requests: [String: NSFetchRequest<any NSFetchRequestResult>] = [:]
    open var fetchRequestTemplatesByName: [String: NSFetchRequest<any NSFetchRequestResult>] { requests }
    open func setFetchRequestTemplate(_ r: NSFetchRequest<any NSFetchRequestResult>?, forName n: String) { requests[n] = r }
    open func fetchRequestTemplate(forName n: String) -> NSFetchRequest<any NSFetchRequestResult>? { requests[n] }
    open func fetchRequestFromTemplate(withName n: String, substitutionVariables v: [String: Any]) -> NSFetchRequest<any NSFetchRequestResult>? {
        guard let r = requests[n]?.copy() as? NSFetchRequest<any NSFetchRequestResult> else { return nil }
        r.predicate = r.predicate?.withSubstitutionVariables(v)
        return r
    }
    open var localizationDictionary: [String: String]?
    open var entityVersionHashesByName: [String: Data] { entitiesByName.mapValues(\.versionHash) }
    open var versionChecksum: String { _hashed(entityVersionHashesByName.sorted { $0.key < $1.key }.map { $0.key + $0.value.base64EncodedString() }.joined()).base64EncodedString() }

    public override init() {}
    public required init?(coder: NSCoder) { unready("an archive of a Core Data model") }
    open func encode(with c: NSCoder) { unready("an archive of a Core Data model") }
    public init?(contentsOf url: URL) {
        super.init()
        guard _read(url) else { return nil }
        _hasWords = true
    }
    open class func mergedModel(from bundles: [Bundle]?) -> NSManagedObjectModel? { NSManagedObjectModel(merging: _models(in: bundles)) }
    open class func mergedModel(from bundles: [Bundle]?, forStoreMetadata m: [String: Any]) -> NSManagedObjectModel? { _models(in: bundles, versions: true).first { $0.isConfiguration(withName: nil, compatibleWithStoreMetadata: m) } }
    public convenience init?(byMerging all: [NSManagedObjectModel]?) { self.init(merging: all ?? []) }
    public convenience init?(byMerging all: [NSManagedObjectModel], forStoreMetadata m: [String: Any]) { self.init(merging: all); if !isConfiguration(withName: nil, compatibleWithStoreMetadata: m) { return nil } }
    convenience init(merging all: [NSManagedObjectModel]) {
        self.init()
        if all.count == 1 { _take(all[0]); return }
        var seen = Set<String>()
        for m in all {
            let c = m._copied()
            for e in c.entities { if !seen.insert(e.name ?? "").inserted { fatalError("Can't merge models with two different entities named '\(e.name ?? "")'") } }
            entities += c.entities
            _hasWords = _hasWords || m._hasWords
            versionIdentifiers.formUnion(m.versionIdentifiers)
            for (n, r) in m.requests { requests[n] = r }
            for (n, s) in c.sets { sets[n, default: []] += s }
        }
    }
    /// Becomes what another is, which is given up.
    final func _take(_ m: NSManagedObjectModel) { _hasWords = m._hasWords; (sets, requests, versionIdentifiers, localizationDictionary) = (m.sets, m.requests, m.versionIdentifiers, m.localizationDictionary); entities = m.entities }

    public func copy(with zone: NSZone? = nil) -> Any { _copied() }
    final func _copied() -> NSManagedObjectModel {
        let m = NSManagedObjectModel()
        m.entities = entities.map { $0._copied() }
        for e in entities { m.entitiesByName[e.name ?? ""]?.subentities = e.subentities.compactMap { m.entitiesByName[$0.name ?? ""] } }
        m._join()
        (m.versionIdentifiers, m.requests, m.localizationDictionary, m._hasWords) = (versionIdentifiers, requests, localizationDictionary, _hasWords)
        m.sets = sets.mapValues { $0.compactMap { m.entitiesByName[$0.name ?? ""] } }
        return m
    }
    /// Relationships know the entities and the relationships on the other side that they only had the names of.
    final func _join() {
        for e in entities { for p in e._own { if let r = p as? NSRelationshipDescription, r.destinationEntity == nil, let to = r._toward { r.destinationEntity = entitiesByName[to] } } }
        for e in entities { for p in e._own { if let r = p as? NSRelationshipDescription, r.inverseRelationship == nil, let back = r._back { r.inverseRelationship = r.destinationEntity?._all.first { $0.name == back } as? NSRelationshipDescription } } }
    }
    open func isConfiguration(withName n: String?, compatibleWithStoreMetadata m: [String: Any]) -> Bool {
        guard let there = m[NSStoreModelVersionHashesKey] as? [String: Data] else { return false }
        return Dictionary((entities(forConfigurationName: n) ?? []).map { ($0.name ?? "", $0.versionHash) }) { $1 } == there
    }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSManagedObjectModel).map { $0 === self || $0.entityVersionHashesByName == entityVersionHashesByName } ?? false }
    open override var hash: Int { entities.count }
    open override var description: String { "(\(super.description)) isEditable \(_isUsed ? 0 : 1), entities \(NSDictionary(dictionary: entitiesByName)), fetch request templates \(NSDictionary(dictionary: requests))" }
}
public let NSStoreTypeKey = "NSStoreType", NSStoreUUIDKey = "NSStoreUUID", NSStoreModelVersionHashesKey = "NSStoreModelVersionHashes", NSStoreModelVersionIdentifiersKey = "NSStoreModelVersionIdentifiers"
public let NSPersistentStoreOSCompatibility = "NSPersistentStoreOSCompatibility"

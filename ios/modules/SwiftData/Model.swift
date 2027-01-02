@_exported import Foundation
@_exported import Observation
import CoreData

// What the compiler makes of `@Model class`: its variables are in an object of Core Data, where each has its place, and this is how they
// are read and written. A model that is in no context yet has such an object too, of an entity that knows nothing of others.

public protocol PersistentModel: AnyObject, Observable, Hashable, Identifiable, SendableMetatype {
    static var _$model: _Model { get }
    static func _$start(_ o: _Object)
    var _$object: _Object? { get set }
    init(_$object o: _Object)
}
extension PersistentModel {
    public var _$o: _Object { _$object ?? _begin(self) }
    public var persistentModelID: PersistentIdentifier { PersistentIdentifier(_$o.objectID) }
    public var id: PersistentIdentifier { persistentModelID }
    public var modelContext: ModelContext? { _$o.managedObjectContext?._owner as? ModelContext }
    public var hasChanges: Bool { let o = _$o; return o.managedObjectContext != nil && (o.hasChanges || o.owner?.isNew(o) == true) }
    public var isDeleted: Bool { let o = _$o; if _isReading { o.seen(-2) }; return o.isDeleted }
    public static var schemaMetadata: [Schema.PropertyMetadata] {
        let m = _$model
        var all = m.written.map { Schema.PropertyMetadata(name: $0.name, keypath: $0.path, defaultValue: $0.first, metadata: $0.said.first) }
        // What belongs to none of them is under a path that is always there.
        func add(_ name: String, _ p: any SchemaProperty) { all.append(Schema.PropertyMetadata(name: "SwiftData.Schema.\(name)", keypath: \Schema.encodingVersion, metadata: p)) }
        if !m.index.isEmpty { add("Index", Schema.Index<Self>(all: m.index.map { i in let p = i.paths.map { $0 as! PartialKeyPath<Self> }; return i.kind == "r-tree" ? .rtree(p) : .binary(p) })) }
        if !m.unique.isEmpty { add("Unique", Schema.Unique<Self>(all: m.unique.map { $0.map { $0 as! PartialKeyPath<Self> } })) }
        return all
    }
    public static func == (a: Self, b: Self) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(persistentModelID) }
    public func getValue<V>(forKey k: KeyPath<Self, V>) -> V { self[keyPath: k] }
    public func setValue<V>(forKey k: KeyPath<Self, V>, to v: V) { if let k = k as? ReferenceWritableKeyPath<Self, V> { self[keyPath: k] = v } }
    public func getTransformableValue<V>(forKey k: KeyPath<Self, V>) -> V { self[keyPath: k] }
    public func setTransformableValue<V>(forKey k: KeyPath<Self, V>, to v: V) { setValue(forKey: k, to: v) }
    public var persistentBackingData: any BackingData<Self> { get { _KKMDBackingData<Self>(_$o) } set { _$object = (newValue as? _KKMDBackingData<Self>)?.object } }
    public static func createBackingData<P: PersistentModel>() -> some BackingData<P> { _KKMDBackingData<P>(_Object(P._$model, nil)) }
    public init(backingData: any BackingData<Self>) { self.init(_$object: (backingData as! _KKMDBackingData<Self>).object) }
}
/// A list of models that belong to another
public protocol RelationshipCollection { associatedtype PersistentElement: PersistentModel }
extension Array: RelationshipCollection where Element: PersistentModel { public typealias PersistentElement = Element }
extension Optional: RelationshipCollection where Wrapped: RelationshipCollection { public typealias PersistentElement = Wrapped.PersistentElement }

public protocol BackingData<Model> {
    associatedtype Model: PersistentModel
    init(for: Model.Type)
    var persistentModelID: PersistentIdentifier? { get set }
    func getValue<V: Decodable>(forKey: KeyPath<Model, V>) -> V
    mutating func setValue<V: Encodable>(forKey: KeyPath<Model, V>, to: V)
    var metadata: Any { get }
    func getTransformableValue<V>(forKey: KeyPath<Model, V>) -> V
    mutating func setTransformableValue<V>(forKey: KeyPath<Model, V>, to: V)
    func getValue<V: PersistentModel>(forKey: KeyPath<Model, V>) -> V
    func getValue<V: PersistentModel>(forKey: KeyPath<Model, V?>) -> V?
    func getValue<V: RelationshipCollection, O: PersistentModel>(forKey: KeyPath<Model, V>) -> V where V.PersistentElement == O
    mutating func setValue<V: PersistentModel>(forKey: KeyPath<Model, V>, to: V)
    mutating func setValue<V: PersistentModel>(forKey: KeyPath<Model, V?>, to: V?)
    mutating func setValue<V: RelationshipCollection, O: PersistentModel>(forKey: KeyPath<Model, V>, to: V) where V.PersistentElement == O
}
final class _KKMDBackingData<Model: PersistentModel>: BackingData, CustomReflectable {
    private(set) var object: _Object
    /// Apple's has parts of these names, by which apps get to what is below.
    var customMirror: Mirror { Mirror(self, children: ["_managedObject": object, "_nsContext": object.managedObjectContext as Any], displayStyle: .class) }
    init(_ o: _Object) { object = o }
    init(for t: Model.Type) { object = _Object(Model._$model, nil); Model._$start(object) }
    var persistentModelID: PersistentIdentifier? {
        get { PersistentIdentifier(object.objectID) }
        set { if newValue != PersistentIdentifier(object.objectID) { unready("another identifier for the values of a model") } }
    }
    private var model: Model { object.model as! Model }
    var metadata: Any { Model.schemaMetadata }
    func getValue<V: Decodable>(forKey k: KeyPath<Model, V>) -> V { model[keyPath: k] }
    func setValue<V: Encodable>(forKey k: KeyPath<Model, V>, to v: V) { model.setValue(forKey: k, to: v) }
    func getTransformableValue<V>(forKey k: KeyPath<Model, V>) -> V { model[keyPath: k] }
    func setTransformableValue<V>(forKey k: KeyPath<Model, V>, to v: V) { model.setValue(forKey: k, to: v) }
    func getValue<V: PersistentModel>(forKey k: KeyPath<Model, V>) -> V { model[keyPath: k] }
    func getValue<V: PersistentModel>(forKey k: KeyPath<Model, V?>) -> V? { model[keyPath: k] }
    func getValue<V: RelationshipCollection, O: PersistentModel>(forKey k: KeyPath<Model, V>) -> V where V.PersistentElement == O { model[keyPath: k] }
    func setValue<V: PersistentModel>(forKey k: KeyPath<Model, V>, to v: V) { model.setValue(forKey: k, to: v) }
    func setValue<V: PersistentModel>(forKey k: KeyPath<Model, V?>, to v: V?) { model.setValue(forKey: k, to: v) }
    func setValue<V: RelationshipCollection, O: PersistentModel>(forKey k: KeyPath<Model, V>, to v: V) where V.PersistentElement == O { model.setValue(forKey: k, to: v) }
}

/// What holds a model's values
public final class _Object: NSManagedObject, @unchecked Sendable {
    private var registrar: ObservationRegistrar?
    init(_ m: _Model, _ owner: AnyObject?) { super.init(entity: m.own, insertInto: nil); _model = owner }
    public required override init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) { super.init(entity: entity, insertInto: context) }

    func seen(_ i: Int) {
        if let registrar { registrar._observed(i); return }
        let r = ObservationRegistrar()
        registrar = r
        r._observed(i)
    }
    /// That it goes is told to nobody who only reads it.
    public override func _willChange(_ i: Int) { if let registrar { if i == -2 { return }; if i < 0 { registrar._changingAll() } else { registrar._changing(i) } } }

    public override func _isLost(_ c: NSManagedObjectContext?) {
        let who = PersistentIdentifier(objectID)
        fatalError(c == nil ? "This model instance was destroyed by calling ModelContext.reset and is no longer usable. \(who)" : "This model instance was invalidated because its backing data could no longer be found the store. \(who)")
    }

    /// The model that it is of: a new one if nobody kept the last one
    var model: any PersistentModel {
        if let m = _model { return m as! any PersistentModel }
        let m = (entity._modelType as! any PersistentModel.Type).init(_$object: self)
        _model = m
        if hasChanges { _held = m }
        return m
    }
    func of<T: PersistentModel>(_ t: T.Type) -> T {
        if let m = _model { return entity._modelType == t ? unsafeDowncast(m, to: T.self) : m as! T }
        return model as! T
    }
    /// Comes into a context, and whoever belongs to it comes too.
    func enter(_ c: ModelContext) {
        let links = _become(c.entity(self)), m = model
        c.core.insert(self)
        _held = m
        for (i, k) in links {
            switch k { case .one(let o): (o as! _Object).join(c); case .many(let all): for o in all?.list ?? [] { (o as! _Object).join(c) }; default: break }
            _set(i, k)
        }
    }
    func join(_ c: ModelContext?) { if managedObjectContext == nil { if let c { enter(c) } else { _held = model } } }
    var owner: ModelContext? { managedObjectContext?._owner as? ModelContext }
}
/// The first time that anybody asks for what a new model has: then it has what its class says at first.
public func _begin<T: PersistentModel>(_ m: T) -> _Object {
    let t = type(of: m), k = t._$model
    if !k.isJoined { Schema([t]).join() }
    let o = _Object(k, m)
    m._$object = o
    t._$start(o)
    return o
}

// MARK: Reading and writing

public func _read<T: _Plain>(_ o: _Object, _ i: Int) -> T { if _isReading { o.seen(i) }; return T(_kept: o._get(i)) }
public func _read<T: _Plain>(_ o: _Object, _ i: Int) -> T? { if _isReading { o.seen(i) }; let k = o._get(i); return k.isNone ? nil : T(_kept: k) }
public func _read<T: PersistentModel>(_ o: _Object, _ i: Int) -> T? { if _isReading { o.seen(i) }; return o._one(i).map { ($0 as! _Object).of(T.self) } }
public func _read<T: PersistentModel>(_ o: _Object, _ i: Int) -> T {
    guard let m: T = _read(o, i) else { fatalError("This model instance was invalidated because its backing data could no longer be found the store. \(o.entity.name ?? "").\(o.entity._name(i))") }
    return m
}
public func _read<T: PersistentModel>(_ o: _Object, _ i: Int) -> [T] { if _isReading { o.seen(i) }; if case .many(let m?) = o._get(i) { return m.list.map { unsafeDowncast($0, to: _Object.self).of(T.self) } }; return [] }
public func _read<T: PersistentModel>(_ o: _Object, _ i: Int) -> [T]? { _read(o, i) as [T] }
public func _read<T>(_ o: _Object, _ i: Int) -> T {
    if _isReading { o.seen(i) }
    switch o._get(i) {
    case .any(let t): if let v = t.value as? T { return v }
    case .none: if let n = Optional<Any>.none as? T { return n }
    case let k: if let t = T.self as? any _Plain.Type, let v = t.init(_kept: k) as? T { return v }
    }
    fatalError("Could not cast the value of \(o.entity.name ?? "").\(o.entity._name(i)) to \(T.self)")
}
public func _write<T: _Plain>(_ o: _Object, _ i: Int, _ v: T) { o._set(i, v._kept) }
public func _write<T: _Plain>(_ o: _Object, _ i: Int, _ v: T?) { o._set(i, v?._kept ?? .none) }
public func _write<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: T?) {
    guard let v else { o._set(i, .none); return }
    let x = v._$o
    x.join(o.owner)
    o._set(i, .one(x))
    if let c = x.owner { o.join(c) }
}
public func _write<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: T) { _write(o, i, v as T?) }
public func _write<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: [T]) {
    let c = o.owner, all = _Many()
    for m in v { let x = m._$o; x.join(c); all.add(x) }
    o._set(i, .many(all))
    if c == nil { for m in v { if let c = m._$o.owner { o.join(c); break } } }
}
public func _write<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: [T]?) { _write(o, i, v ?? []) }
public func _write<T>(_ o: _Object, _ i: Int, _ v: T) { o._set(i, _bareValue(v).map { .any(_Thing($0)) } ?? .none) }
public func _start<T>(_ o: _Object, _ i: Int, _ v: T) { _write(o, i, v) }
public func _start<T: _Plain>(_ o: _Object, _ i: Int, _ v: T) { o._set(i, v._kept) }
public func _start<T: _Plain>(_ o: _Object, _ i: Int, _ v: T?) { o._set(i, v?._kept ?? .none) }
public func _start<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: T?) { _write(o, i, v) }
public func _start<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: [T]) { _write(o, i, v) }
public func _start<T: PersistentModel>(_ o: _Object, _ i: Int, _ v: [T]?) { _write(o, i, v) }

/// What has a form of its own in a store
public protocol _Plain: Codable { static var _type: NSAttributeType { get }; init(_kept: _Kept); var _kept: _Kept { get } }
extension _Plain where Self: FixedWidthInteger {
    public static var _type: NSAttributeType { .integer64AttributeType }
    public init(_kept k: _Kept) { if case .whole(let n) = k { self.init(truncatingIfNeeded: n) } else { self = 0 } }
    public var _kept: _Kept { .whole(Int64(truncatingIfNeeded: self)) }
}
extension Int: _Plain {}
extension Int8: _Plain {}
extension Int16: _Plain { public static var _type: NSAttributeType { .integer16AttributeType } }
extension Int32: _Plain { public static var _type: NSAttributeType { .integer32AttributeType } }
extension Int64: _Plain {}
extension UInt: _Plain {}
extension UInt8: _Plain {}
extension UInt16: _Plain {}
extension UInt32: _Plain {}
extension UInt64: _Plain {}
private func real(_ k: _Kept) -> Double { switch k { case .real(let d): d; case .whole(let n): Double(n); default: 0 } }
extension Bool: _Plain { public static var _type: NSAttributeType { .booleanAttributeType }; public init(_kept k: _Kept) { if case .whole(let n) = k { self = n != 0 } else { self = false } }; public var _kept: _Kept { .whole(self ? 1 : 0) } }
extension Double: _Plain { public static var _type: NSAttributeType { .doubleAttributeType }; public init(_kept k: _Kept) { self = real(k) }; public var _kept: _Kept { .real(self) } }
extension Float: _Plain { public static var _type: NSAttributeType { .floatAttributeType }; public init(_kept k: _Kept) { self = Float(real(k)) }; public var _kept: _Kept { .real(Double(self)) } }
extension CGFloat: _Plain { public static var _type: NSAttributeType { .doubleAttributeType }; public init(_kept k: _Kept) { self = CGFloat(real(k)) }; public var _kept: _Kept { .real(Double(self)) } }
extension String: _Plain { public static var _type: NSAttributeType { .stringAttributeType }; public init(_kept k: _Kept) { if case .text(let s) = k { self = s } else { self = "" } }; public var _kept: _Kept { .text(self) } }
extension Date: _Plain { public static var _type: NSAttributeType { .dateAttributeType }; public init(_kept k: _Kept) { self = Date(timeIntervalSinceReferenceDate: real(k)) }; public var _kept: _Kept { .real(timeIntervalSinceReferenceDate) } }
extension Data: _Plain { public static var _type: NSAttributeType { .binaryDataAttributeType }; public init(_kept k: _Kept) { if case .blob(let b) = k { self = b.data } else { self = Data() } }; public var _kept: _Kept { .blob(_Blob(self)) } }
extension UUID: _Plain { public static var _type: NSAttributeType { .UUIDAttributeType }; public init(_kept k: _Kept) { self = k.uuid ?? UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) }; public var _kept: _Kept { _Kept(self) } }
extension URL: _Plain { public static var _type: NSAttributeType { .URIAttributeType }; public init(_kept k: _Kept) { if case .any(let t) = k, let u = t.value as? URL { self = u } else { self = URL(fileURLWithPath: "/") } }; public var _kept: _Kept { .any(_Thing(self)) } }
extension Decimal: _Plain { public static var _type: NSAttributeType { .decimalAttributeType }; public init(_kept k: _Kept) { if case .any(let t) = k, let n = t.value as? NSNumber { self = n.decimalValue } else { self = 0 } }; public var _kept: _Kept { .any(_Thing(NSDecimalNumber(decimal: self))) } }

/// Everything else that is `Codable` is written as it encodes itself.
enum Coding {
    static func out(_ v: Any) -> Data? {
        guard let v = v as? any Encodable else { return nil }
        let e = JSONEncoder()
        e.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
        return try? e.encode(v)
    }
    static func back(_ d: Data, _ t: any Decodable.Type) -> Any? {
        let r = JSONDecoder()
        r.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
        return try? r.decode(t, from: d)
    }
}

// MARK: The table of a class

protocol Listed { static var inner: Any.Type { get } }
extension Array: Listed { static var inner: Any.Type { Element.self } }
/// Of what a list or a set is. Nothing for a table.
protocol Gathered { static var each: Any.Type? { get } }
extension Array: Gathered { static var each: Any.Type? { Element.self } }
extension Set: Gathered { static var each: Any.Type? { Element.self } }
extension Dictionary: Gathered { static var each: Any.Type? { nil } }

/// One variable of a model
public final class _Field {
    /// `place` is where the class says it among the others
    let name: String, place: Int, path: AnyKeyPath, type: Any.Type, first: Any?, said: [any SchemaProperty]
    /// Without what may be nothing around it
    let bare: Any.Type, isOptional: Bool, target: (any PersistentModel.Type)?, isMany: Bool
    public init<C: PersistentModel, V>(_ name: String, _ place: Int, _ path: KeyPath<C, V>, _ first: V?, _ said: [any SchemaProperty]) {
        (self.name, self.place, self.path, type, self.said) = (name, place, path, V.self, said)
        self.first = first.flatMap { _bareValue($0) }
        bare = (V.self as? any _Maybe.Type)?.inner ?? V.self
        isOptional = V.self is any _Maybe.Type
        let of = (bare as? any Listed.Type)?.inner
        isMany = of is any PersistentModel.Type
        target = (of ?? bare) as? any PersistentModel.Type
    }
}
public final class _Model {
    /// Those that were in a schema, for who reads a name
    nonisolated(unsafe) static var named: [String: _Model] = [:]
    /// Whether the entities of those that are in no context know the other sides of their relationships
    var isJoined = false
    let type: any PersistentModel.Type, name: String, above: _Model?, fields: [_Field], unique: [[AnyKeyPath]], index: [(kind: String, paths: [AnyKeyPath])]
    public init<C: PersistentModel>(_ t: C.Type, _ name: String, above: _Model? = nil, _ fields: [_Field], unique: [[PartialKeyPath<C>]] = [], index: [Schema.Index<C>.Types<C>] = []) {
        (type, self.name, self.above, self.fields, self.unique, self.index) = (t, name, above, fields, unique, index.map(\.parts))
    }
    /// Those of the classes above first
    private(set) lazy var all: [_Field] = (above?.all ?? []) + fields
    /// As the class has them, one after the other
    var written: [_Field] { fields.sorted { $0.place < $1.place } }
    public var count: Int { all.count }
    /// An entity for those that are in no context yet
    private(set) lazy var own: NSEntityDescription = {
        let e = made()
        above?.own.subentities.append(e)
        e.properties = fields.map(property)
        return e
    }()
    func made() -> NSEntityDescription {
        let e = NSEntityDescription()
        (e.name, e.managedObjectClassName, e._modelType, e._objectType) = (name, name, type, _Object.self)
        return e
    }
    func property(_ f: _Field) -> NSPropertyDescription {
        let p: NSPropertyDescription, said = f.said.first
        if f.target != nil {
            let r = NSRelationshipDescription(), s = said as? Schema.Relationship
            r.maxCount = f.isMany ? s?.maximumModelCount ?? 0 : 1
            if r.maxCount == 1, f.isMany { r.maxCount = 0 }
            r.minCount = f.isMany ? s?.minimumModelCount ?? 0 : 0
            switch s?.deleteRule ?? .nullify { case .noAction: r.deleteRule = .noActionDeleteRule; case .nullify: r.deleteRule = .nullifyDeleteRule; case .cascade: r.deleteRule = .cascadeDeleteRule; case .deny: r.deleteRule = .denyDeleteRule }
            r.isOptional = f.isOptional || f.isMany && r.minCount == 0
            p = r
        } else {
            let a = NSAttributeDescription(), s = said as? Schema.Attribute
            if let by = s?.transformer { (a.attributeType, a.valueTransformerName) = (.transformableAttributeType, by) }
            else if let t = f.bare as? any _Plain.Type { a.attributeType = t._type }
            else {
                a.attributeType = .transformableAttributeType
                if let t = f.bare as? any Decodable.Type { a._code = (Coding.out, { Coding.back($0, t) }) }
                if !(f.bare is any Gathered.Type) { a._whole = f.bare }
            }
            for o in s?.options ?? [] { switch o { case .externalStorage: a.allowsExternalBinaryDataStorage = true; case .allowsCloudEncryption: a.allowsCloudEncryption = true; case .preserveValueOnDeletion: a.preservesValueInHistoryOnDeletion = true; case .ephemeral: a.isTransient = true; case .spotlight: a.isIndexedBySpotlight = true; default: break } }
            a.isOptional = f.isOptional
            a.defaultValue = f.first
            p = a
        }
        p.name = f.name
        (p.renamingIdentifier, p.versionHashModifier) = (said.flatMap { ["", f.name].contains($0.originalName) ? nil : $0.originalName }, (said as? Schema.Attribute)?.hashModifier ?? (said as? Schema.Relationship)?.hashModifier)
        return p
    }
}

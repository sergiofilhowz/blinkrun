import CoreData

// What a container is to keep: the entities that classes stand for, with what each of them has, and how they belong together

@_native("rt.type_count") private func partCount(_ t: Any.Type) -> Int
@_native("rt.type_part") private func part(_ t: Any.Type, _ i: Int) -> Any.Type
@_native("rt.type_label") private func partLabel(_ t: Any.Type, _ i: Int) -> String
@_native("rt.case_count") private func caseCount(_ t: Any.Type) -> Int
/// What a case holds, or 0
@_native("rt.case_part") private func casePart(_ t: Any.Type, _ i: Int) -> Int
@_native("rt.case_label") private func caseLabel(_ t: Any.Type, _ i: Int) -> String
private func raw<R: RawRepresentable>(_: R.Type) -> Any.Type { R.RawValue.self }

public protocol SchemaProperty: Codable, Hashable {
    var name: String { get set }
    var originalName: String { get set }
    var isAttribute: Bool { get }
    var isRelationship: Bool { get }
    var isTransient: Bool { get }
    var isOptional: Bool { get }
    var isUnique: Bool { get }
    var valueType: any Any.Type { get set }
}
extension SchemaProperty {
    public var isAttribute: Bool { false }
    public var isRelationship: Bool { false }
    public var isTransient: Bool { false }
    public var isOptional: Bool { false }
    public static func == (a: Self, b: Self) -> Bool { String(reflecting: a) == String(reflecting: b) }
    public func hash(into h: inout Hasher) { h.combine(name); h.combine(originalName) }
}

public final class Schema: Hashable, Codable, CustomDebugStringConvertible, @unchecked Sendable {
    public struct Version: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
        public let major: Int, minor: Int, patch: Int
        public init(_ major: Int, _ minor: Int, _ patch: Int) { (self.major, self.minor, self.patch) = (major, minor, patch) }
        public static func < (a: Version, b: Version) -> Bool { (a.major, a.minor, a.patch) < (b.major, b.minor, b.patch) }
        public var description: String { "\(major).\(minor).\(patch)" }
    }
    public struct PropertyMetadata {
        let name: String, keypath: AnyKeyPath, defaultValue: Any?, metadata: (any SchemaProperty)?
        public init(name: String, keypath: AnyKeyPath, defaultValue: Any? = nil, metadata: (any SchemaProperty)? = nil) { (self.name, self.keypath, self.defaultValue, self.metadata) = (name, keypath, defaultValue, metadata) }
    }

    public class Attribute: SchemaProperty, CustomDebugStringConvertible, @unchecked Sendable {
        public struct Option: Hashable, Codable, Sendable, CustomDebugStringConvertible {
            enum Coders: String, Codable { case json }
            let name: String, transformer: String?
            private var coder: Coders?
            private init(_ n: String, _ t: String? = nil) { (name, transformer) = (n, t) }
            /// A value that encodes itself is kept so here in any case.
            public static let codable = { var c = Self("codable"); c.coder = .json; return c }()
            public static let spotlight = Self("spotlight"), allowsCloudEncryption = Self("allowsCloudEncryption"), externalStorage = Self("externalStorage"), preserveValueOnDeletion = Self("preserveValueOnDeletion"), ephemeral = Self("ephemeral"), unique = Self("unique")
            public static func transformable(by t: ValueTransformer.Type) -> Self {
                let n = NSStringFromClass(t)
                if ValueTransformer(forName: NSValueTransformerName(n)) == nil { ValueTransformer.setValueTransformer(t.init(), forName: NSValueTransformerName(n)) }
                return Self("transformable", n)
            }
            public static func transformable(by n: String) -> Self { Self("transformable", n) }
            public var debugDescription: String { if let coder { return "\(name) with \(Optional(coder))" }; return transformer.map { "\(name) with \($0 as String?)" } ?? name }
        }
        public var name = "", originalName: String, options: [Option], valueType: any Any.Type = Any.self, defaultValue: Any?, hashModifier: String?
        private var mayBeNothing = false
        public init(_ options: Option..., originalName: String? = nil, hashModifier: String? = nil) { (self.options, self.originalName, self.hashModifier) = (options, originalName ?? "", hashModifier) }
        public init(name: String, originalName: String? = nil, options: [Option] = [], valueType: any Any.Type, defaultValue: Any? = nil, hashModifier: String? = nil) {
            (self.name, self.originalName, self.options, self.valueType, self.defaultValue, self.hashModifier) = (name, originalName ?? "", options, valueType, defaultValue, hashModifier)
            mayBeNothing = valueType is any _Maybe.Type
        }
        fileprivate static func of(_ f: _Field) -> Attribute {
            let s = f.said.first as? Attribute
            let value: Any.Type = f.type
            let first = s?.originalName ?? ""
            var all = s?.options ?? []
            // A list or a set of plain values is a whole for Apple's; a table isn't, and has no parts either.
            let list = f.bare as? any Gathered.Type
            if list?.each is any _Plain.Type, s?.transformer == nil { all.append(.transformable(by: "NSSecureUnarchiveFromData")) }
            if !(f.bare is any _Plain.Type), list == nil, f.bare is any Decodable.Type, s?.transformer == nil { return CompositeAttribute(name: f.name, originalName: first.isEmpty ? nil : first, options: all, valueType: value, defaultValue: f.first, hashModifier: s?.hashModifier, properties: parts(f.name, f.bare)) }
            return Attribute(name: f.name, originalName: first.isEmpty ? nil : first, options: all, valueType: value, defaultValue: f.first, hashModifier: s?.hashModifier)
        }
        /// What a value has in it that is kept as a whole: the variables of a struct, the cases of an enum, or the one value that stands for it
        fileprivate static func parts(_ name: String, _ t: Any.Type) -> [Attribute] {
            if let r = t as? any RawRepresentable.Type { return [Attribute(name: name, valueType: raw(r))] }
            // Apple's looks into it, and ends at what it finds.
            if t == TimeZone.self { fatalError("Unexpected property within Persisted Struct/Enum: _TimeZoneProtocol") }
            let n = caseCount(t)
            if n == 0 { return (0..<partCount(t)).map { one(partLabel(t, $0), part(t, $0)) } }
            return (0..<n).map { i in
                let name = caseLabel(t, i), to = casePart(t, i)
                if to == 0 { return Attribute(name: name, valueType: String.self) }
                let held = unsafeBitCast(to, to: Any.Type.self), all = held is any _Plain.Type ? 0 : partCount(held)
                let isTuple = all > 0 && "\(held)".hasPrefix("(")
                return CompositeAttribute(name: name, valueType: held, properties: isTuple ? (0..<all).map { let l = partLabel(held, $0); return one(l.isEmpty ? "_\($0)" : l, part(held, $0)) } : [one("_0", held)])
            }
        }
        private static func one(_ name: String, _ t: Any.Type) -> Attribute {
            let bare = (t as? any _Maybe.Type)?.inner ?? t
            if bare is any _Plain.Type || bare is any Gathered.Type || !(bare is any Decodable.Type) { return Attribute(name: name, valueType: t) }
            return CompositeAttribute(name: name, valueType: t, properties: parts(name, bare))
        }
        var transformer: String? { options.lazy.compactMap(\.transformer).first }
        public var isAttribute: Bool { true }
        public var isOptional: Bool { mayBeNothing }
        public var isUnique: Bool { options.contains(.unique) }
        public var isTransient: Bool { options.contains(.ephemeral) }
        public var isTransformable: Bool { transformer != nil }
        public var isCodable: Bool { options.contains(.codable) }
        public var debugDescription: String { "Attribute - name: \(name), options: \(options), valueType: \(valueType), defaultValue: \(defaultValue.map { "\($0)" } ?? "nil"), hashModifier: \(hashModifier ?? "nil")" }
        private enum Keys: CodingKey { case name, originalName, options, hashModifier, isOptional }
        public required init(from d: any Decoder) throws {
            let c = try d.container(keyedBy: Keys.self)
            (name, originalName, options) = (try c.decode(String.self, forKey: .name), try c.decode(String.self, forKey: .originalName), try c.decode([Option].self, forKey: .options))
            (hashModifier, mayBeNothing) = (try c.decodeIfPresent(String.self, forKey: .hashModifier), try c.decode(Bool.self, forKey: .isOptional))
        }
        public func encode(to e: any Encoder) throws {
            var c = e.container(keyedBy: Keys.self)
            try c.encode(name, forKey: .name); try c.encode(originalName, forKey: .originalName); try c.encode(options, forKey: .options); try c.encodeIfPresent(hashModifier, forKey: .hashModifier); try c.encode(isOptional, forKey: .isOptional)
        }
    }
    /// A value with parts of its own
    public final class CompositeAttribute: Attribute, @unchecked Sendable {
        public var properties: [Attribute]
        public override convenience init(name: String, originalName: String? = nil, options: [Option] = [], valueType: any Any.Type, defaultValue: Any? = nil, hashModifier: String? = nil) { self.init(name: name, originalName: originalName, options: options, valueType: valueType, defaultValue: defaultValue, hashModifier: hashModifier, properties: []) }
        public init(name: String, originalName: String? = nil, options: [Option] = [], valueType: any Any.Type, defaultValue: Any? = nil, hashModifier: String? = nil, properties: [Attribute]) {
            self.properties = properties
            super.init(name: name, originalName: originalName, options: options, valueType: valueType, defaultValue: defaultValue, hashModifier: hashModifier)
        }
        public required init(from d: any Decoder) throws { properties = []; try super.init(from: d) }
        public override var debugDescription: String { "CompositeAttribute - name: \(name), options: \(options), valueType: \(valueType), defaultValue: \(defaultValue.map { "\($0)" } ?? "nil")\n      Properties:\(properties.map { "\n        \($0.debugDescription)" }.joined())" }
    }

    public final class Relationship: SchemaProperty, CustomDebugStringConvertible, @unchecked Sendable {
        public enum DeleteRule: String, Hashable, Codable, Sendable { case noAction, nullify, cascade, deny }
        public struct Option: Hashable, Codable, Sendable, CustomDebugStringConvertible { let name: String; public static let unique = Self(name: "unique"); public var debugDescription: String { name } }
        public var name = "", originalName: String, options: [Option], valueType: any Any.Type = Any.self, destination = "", inverseName: String?, inverseKeyPath: AnyKeyPath?, keypath: AnyKeyPath?
        public var deleteRule: DeleteRule, minimumModelCount: Int?, maximumModelCount: Int?, hashModifier: String?
        private var isMany = false, mayBeNothing = false
        public init(_ options: Option..., deleteRule: DeleteRule = .nullify, minimumModelCount: Int? = 0, maximumModelCount: Int? = 0, originalName: String? = nil, inverse: AnyKeyPath? = nil, hashModifier: String? = nil) {
            (self.options, self.deleteRule, self.minimumModelCount, self.maximumModelCount, self.originalName, inverseKeyPath, self.hashModifier) = (options, deleteRule, minimumModelCount, maximumModelCount, originalName ?? "", inverse, hashModifier)
        }
        fileprivate init(_ f: _Field) {
            let s = f.said.first as? Relationship
            (name, options, valueType, destination, keypath, inverseKeyPath) = (f.name, s?.options ?? [], f.type, f.target!._$model.name, f.path, s?.inverseKeyPath)
            originalName = s?.originalName ?? f.name
            (deleteRule, hashModifier, isMany, mayBeNothing) = (s?.deleteRule ?? .nullify, s?.hashModifier, f.isMany, f.isOptional)
            (minimumModelCount, maximumModelCount) = (s?.minimumModelCount, s?.maximumModelCount)
        }
        public var isRelationship: Bool { true }
        public var isOptional: Bool { mayBeNothing }
        public var isUnique: Bool { options.contains(.unique) }
        public var isTransient: Bool { false }
        public var isToOneRelationship: Bool { !isMany }
        public var debugDescription: String { "Relationship - name: \(name), options: \(options), valueType: \(valueType), destination: \(destination), inverseName: \(inverseName ?? " nil"), inverseKeypath: \(inverseKeyPath as Any)" }
        private enum Keys: CodingKey { case name, originalName, options, destination, inverseName, deleteRule, minimumModelCount, maximumModelCount, hashModifier, isToOne, isOptional }
        public init(from d: any Decoder) throws {
            let c = try d.container(keyedBy: Keys.self)
            (name, originalName, options, destination) = (try c.decode(String.self, forKey: .name), try c.decode(String.self, forKey: .originalName), try c.decode([Option].self, forKey: .options), try c.decode(String.self, forKey: .destination))
            (inverseName, deleteRule, hashModifier) = (try c.decodeIfPresent(String.self, forKey: .inverseName), try c.decode(DeleteRule.self, forKey: .deleteRule), try c.decodeIfPresent(String.self, forKey: .hashModifier))
            (minimumModelCount, maximumModelCount) = (try c.decodeIfPresent(Int.self, forKey: .minimumModelCount), try c.decodeIfPresent(Int.self, forKey: .maximumModelCount))
            (isMany, mayBeNothing) = (!(try c.decode(Bool.self, forKey: .isToOne)), try c.decode(Bool.self, forKey: .isOptional))
        }
        public func encode(to e: any Encoder) throws {
            var c = e.container(keyedBy: Keys.self)
            try c.encode(name, forKey: .name); try c.encode(originalName, forKey: .originalName); try c.encode(options, forKey: .options); try c.encode(destination, forKey: .destination); try c.encodeIfPresent(inverseName, forKey: .inverseName); try c.encode(deleteRule, forKey: .deleteRule)
            try c.encodeIfPresent(minimumModelCount, forKey: .minimumModelCount); try c.encodeIfPresent(maximumModelCount, forKey: .maximumModelCount); try c.encodeIfPresent(hashModifier, forKey: .hashModifier); try c.encode(!isMany, forKey: .isToOne); try c.encode(isOptional, forKey: .isOptional)
        }
    }

    /// What `#Index` and `#Unique` say, as values
    public final class Unique<T: PersistentModel>: SchemaProperty, CustomDebugStringConvertible, @unchecked Sendable {
        public enum CodingKeys: CodingKey { case constraints }
        public let constraints: [[PartialKeyPath<T>]]
        public init(_ constraints: [PartialKeyPath<T>]...) { self.constraints = constraints }
        init(all: [[PartialKeyPath<T>]]) { constraints = all }
        public init(from d: any Decoder) throws { constraints = try Self.paths(d.container(keyedBy: CodingKeys.self).decode([[String]].self, forKey: .constraints)) }
        public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(names, forKey: .constraints) }
        private var names: [[String]] { constraints.map { $0.map { _named($0) } } }
        public var name = "Schema.Unique", originalName = "Schema.Unique", valueType: any Any.Type = [[PartialKeyPath<T>]].self
        public var isUnique: Bool { true }
        public var debugDescription: String { "Unique - constraints: \(constraints)" }
        public static func == (a: Unique, b: Unique) -> Bool { a.constraints == b.constraints }
        public func hash(into h: inout Hasher) { h.combine(constraints) }
        fileprivate static func paths(_ all: [[String]]) throws -> [[PartialKeyPath<T>]] {
            try all.map { try $0.map { n in
                guard let p = T._$model.all.first(where: { $0.name == n })?.path as? PartialKeyPath<T> else { throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "\(T.self) has no variable \(n)")) }
                return p
            } }
        }
    }
    public final class Index<T: PersistentModel>: SchemaProperty, CustomDebugStringConvertible, @unchecked Sendable {
        public enum CodingKeys: CodingKey { case indices }
        public init(from d: any Decoder) throws {
            indices = try d.container(keyedBy: CodingKeys.self).decode([[String]].self, forKey: .indices).map { all in
                let p = try Unique<T>.paths([Array(all.dropFirst())])[0]
                return all.first == "r-tree" ? .rtree(p) : .binary(p)
            }
        }
        public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(names, forKey: .indices) }
        private var names: [[String]] { indices.map { [$0.parts.kind] + $0.parts.paths.map { _named($0) } } }
        public var name = "Schema.Index", originalName = "Schema.Index", valueType: any Any.Type = [Types<T>].self
        public var isUnique: Bool { false }
        public var debugDescription: String { "Index - indices: \(indices)" }
        public static func == (a: Index, b: Index) -> Bool { a.names == b.names }
        public func hash(into h: inout Hasher) { h.combine(names) }
        public let indices: [Types<T>]
        public init(_ indices: [PartialKeyPath<T>]...) { self.indices = indices.map { .binary($0) } }
        public init(_ indices: Types<T>...) { self.indices = indices }
        init(all: [Types<T>]) { indices = all }
        public enum Types<Model: PersistentModel>: ExpressibleByArrayLiteral, @unchecked Sendable {
            case binary([PartialKeyPath<Model>]), rtree([PartialKeyPath<Model>])
            public init(arrayLiteral all: PartialKeyPath<Model>...) { self = .binary(all) }
            var parts: (kind: String, paths: [AnyKeyPath]) { switch self { case .binary(let p): ("binary", p); case .rtree(let p): ("r-tree", p) } }
        }
    }

    public final class Entity: Hashable, Codable, CustomDebugStringConvertible, @unchecked Sendable {
        public var name: String
        /// Those of the class itself, as it has them
        var own: [any SchemaProperty]
        /// By their names, and what the classes above have is there twice: as Apple's has it.
        public var properties: [any SchemaProperty] { get { (own + inheritedProperties + inheritedProperties).sorted { $0.name < $1.name } } set { own = newValue } }
        public var uniquenessConstraints: [[String]] = [], indices: [[String]] = []
        public weak var superentity: Entity?
        public var superentityName: String?, subentities: Set<Entity> = []
        let model: _Model?
        public init(_ name: String) { (self.name, own, model) = (name, [], nil) }
        public init(_ name: String, properties: any SchemaProperty...) { (self.name, own, model) = (name, properties, nil) }
        public init(_ name: String, subentities: Entity..., properties: any SchemaProperty...) { (self.name, own, model) = (name, properties, nil); self.subentities = Set(subentities); for e in subentities { (e.superentity, e.superentityName) = (self, name) } }
        init(_ m: _Model) {
            (model, name) = (m, m.name)
            _Model.named[m.name] = m
            own = m.written.map { $0.target == nil ? Attribute.of($0) : Relationship($0) }
            uniquenessConstraints = own.filter(\.isUnique).map { [$0.name] } + m.unique.map { $0.map(_named) }
            indices = m.index.map { [$0.kind] + $0.paths.map(_named) }
        }
        /// What the store is made by, as text: an entity that came from a class, and was changed since, is another one.
        private var plan: [String] {
            [name, superentityName ?? ""] + own.map { ($0 as? Relationship).map { "\($0.name) \($0.originalName) \($0.options) \($0.destination) \($0.deleteRule) \($0.minimumModelCount ?? -1) \($0.maximumModelCount ?? -1) \($0.hashModifier ?? "")" } ?? ($0 as? Attribute).map { "\($0.name) \($0.originalName) \($0.options) \($0.hashModifier ?? "")" } ?? $0.name }.sorted()
        }
        var isAsWritten: Bool { model.map { m in let e = Entity(m); e.superentityName = m.above?.name; return e.plan == plan } ?? true }
        public var storedProperties: [any SchemaProperty] {
            get { (own + inheritedProperties).filter { !$0.isTransient } }
            set { let up = Set(inheritedProperties.map(\.name)); own = own.filter(\.isTransient) + newValue.filter { !up.contains($0.name) } }
        }
        public var attributes: Set<Attribute> { get { Set(own.compactMap { $0 as? Attribute }) } set { own = own.filter { !($0 is Attribute) } + newValue.map { $0 } } }
        public var relationships: Set<Relationship> { get { Set(own.compactMap { $0 as? Relationship }) } set { own = own.filter { !($0 is Relationship) } + newValue.map { $0 } } }
        public var inheritedProperties: [any SchemaProperty] { get { superentity.map { $0.inheritedProperties + $0.own } ?? inherited } set { inherited = newValue } }
        /// For who keeps an entity and lets its schema go
        fileprivate var inherited: [any SchemaProperty] = []
        private func table<P: SchemaProperty>(_ all: some Sequence<P>) -> [String: P] { Dictionary(all.map { ($0.name, $0) }) { $1 } }
        public var attributesByName: [String: Attribute] { get { table(attributes) } set { attributes = Set(newValue.values) } }
        public var relationshipsByName: [String: Relationship] { get { table(relationships) } set { relationships = Set(newValue.values) } }
        public var storedPropertiesByName: [String: any SchemaProperty] { get { Dictionary(storedProperties.map { ($0.name, $0) }) { $1 } } set { storedProperties = Array(newValue.values) } }
        public var inheritedPropertiesByName: [String: any SchemaProperty] { get { Dictionary(inheritedProperties.map { ($0.name, $0) }) { $1 } } set { inheritedProperties = Array(newValue.values) } }
        public static func == (a: Entity, b: Entity) -> Bool { a === b || a.name == b.name && a.debugDescription == b.debugDescription }
        public func hash(into h: inout Hasher) { h.combine(name) }
        public var debugDescription: String {
            func list(_ all: [String]) -> String { all.map { "\n    \($0)" }.joined() }
            return "Entity - name: \(name)\n  superentity: \(superentityName ?? "")\n  subentities:\(list(subentities.map(\.name).sorted()))\n  storedProperties:\(list(storedProperties.map { String(reflecting: $0) }))\n  inheritedProperties:\(list(inheritedProperties.map { String(reflecting: $0) }))\n  uniquenessConstraints:\(list(uniquenessConstraints.map { "\($0)" }))\n  indices:\(list(indices.map { "\($0)" }))"
        }
        private enum Keys: CodingKey { case name, attributes, relationships, superentityName, uniquenessConstraints, indices }
        public init(from d: any Decoder) throws {
            let c = try d.container(keyedBy: Keys.self)
            (name, model, superentityName) = (try c.decode(String.self, forKey: .name), nil, try c.decodeIfPresent(String.self, forKey: .superentityName))
            own = try c.decode([Attribute].self, forKey: .attributes)
            own += try c.decode([Relationship].self, forKey: .relationships) as [any SchemaProperty]
            (uniquenessConstraints, indices) = (try c.decode([[String]].self, forKey: .uniquenessConstraints), try c.decode([[String]].self, forKey: .indices))
        }
        public func encode(to e: any Encoder) throws {
            var c = e.container(keyedBy: Keys.self)
            try c.encode(name, forKey: .name); try c.encode(own.compactMap { $0 as? Attribute }, forKey: .attributes); try c.encode(own.compactMap { $0 as? Relationship }, forKey: .relationships)
            try c.encodeIfPresent(superentityName, forKey: .superentityName); try c.encode(uniquenessConstraints, forKey: .uniquenessConstraints); try c.encode(indices, forKey: .indices)
        }
    }

    public static let schemaEncodingVersion = Version(1, 0, 0)
    public var encodingVersion = Version(1, 0, 0)
    public let version: Version
    public private(set) var entities: [Entity] = []
    public init() { version = Version(1, 0, 0) }
    public init(_ all: Entity..., version: Version = Version(1, 0, 0)) { (self.version, entities) = (version, all) }
    public convenience init(_ types: any PersistentModel.Type..., version: Version = Version(1, 0, 0)) { self.init(types, version: version) }
    public init(_ types: [any PersistentModel.Type], version: Version = Version(1, 0, 0)) {
        self.version = version
        // Whoever one of them belongs together with comes too, and the classes above.
        var left = types.map { $0._$model }[...], all: [_Model] = []
        while let m = left.popFirst() {
            if all.contains(where: { $0 === m }) { continue }
            all.append(m)
            if let up = m.above { left.append(up) }
            left.append(contentsOf: m.fields.compactMap { $0.target?._$model })
        }
        entities = all.map { Entity($0) }.sorted { $0.name < $1.name }
        for e in entities { if let up = e.model?.above { e.superentityName = up.name; e.superentity = entitiesByName[up.name]; e.superentity?.subentities.insert(e) } }
        for e in entities { e.inherited = e.inheritedProperties }
        pair()
    }
    public convenience init(versionedSchema v: any VersionedSchema.Type) { self.init(v.models, version: v.versionIdentifier) }
    /// Finds the other side of each relationship: the one that says it, or the only one that leads back.
    private func pair() {
        let names = entitiesByName
        func back(_ r: Relationship) -> [Relationship] { names[r.destination]?.own.compactMap { $0 as? Relationship } ?? [] }
        for e in entities { for case let r as Relationship in e.own {
            guard let p = r.inverseKeyPath, let o = back(r).first(where: { $0.name == _named(p) }) else { continue }
            r.inverseName = o.name
            (o.inverseName, o.inverseKeyPath) = (r.name, o.inverseKeyPath ?? r.keypath)
        } }
        for e in entities { for case let r as Relationship in e.own where r.inverseName == nil {
            // Many on both sides have to be told that they are one relationship.
            let others = back(r).filter { $0.destination == e.name && $0.inverseName == nil && $0 !== r && ($0.isToOneRelationship || r.isToOneRelationship) }, same = e.own.compactMap { $0 as? Relationship }.filter { $0.destination == r.destination && $0.inverseName == nil && $0 !== r }
            guard others.count == 1, same.isEmpty, let o = others.first else { continue }
            (r.inverseName, r.inverseKeyPath, o.inverseName, o.inverseKeyPath) = (o.name, o.keypath, r.name, r.keypath)
        } }
    }
    public var entitiesByName: [String: Entity] { Dictionary(entities.map { ($0.name, $0) }) { $1 } }
    public static func entityName(for t: any PersistentModel.Type) -> String { t._$model.name }
    public func entity<T: PersistentModel>(for t: T.Type) -> Entity? { entitiesByName[t._$model.name] }
    public static func == (a: Schema, b: Schema) -> Bool { a === b || a.version == b.version && a.entities == b.entities }
    public func hash(into h: inout Hasher) { h.combine(version); h.combine(entities.count) }
    public var debugDescription: String { "Schema\nversion: \(version)\nschemaEncodingVersion: \(Version(1, 0, 0))\nencodingVersion: \(encodingVersion)\nentities:\(entities.map { "\n \($0.debugDescription)" }.joined())" }
    private enum Keys: CodingKey { case encodingVersion, version, entities }
    public init(from d: any Decoder) throws { let c = try d.container(keyedBy: Keys.self); (encodingVersion, version, entities) = (try c.decode(Version.self, forKey: .encodingVersion), try c.decode(Version.self, forKey: .version), try c.decode([Entity].self, forKey: .entities)) }
    public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: Keys.self); try c.encode(encodingVersion, forKey: .encodingVersion); try c.encode(version, forKey: .version); try c.encode(entities, forKey: .entities) }
    public func save(to u: URL) throws { try JSONEncoder().encode(self).write(to: u) }
    public static func load(from u: URL) throws -> Schema { try JSONDecoder().decode(Schema.self, from: Data(contentsOf: u)) }

    /// The same as Core Data says it
    func made() -> NSManagedObjectModel {
        let m = NSManagedObjectModel()
        m._isSwiftData = true
        var all: [String: NSEntityDescription] = [:]
        for e in entities {
            guard let k = e.model else { unready("a store for an entity that was made by hand: '\(e.name)' has no @Model class") }
            if !e.isAsWritten { unready("a store for an entity that isn't as its class says it any more: '\(k.name)'") }
            all[e.name] = k.made()
        }
        for e in entities { guard let k = e.model, let d = all[e.name] else { continue }; d.properties = k.fields.map(k.property) }
        for e in entities { if let up = e.superentityName.flatMap({ all[$0] }), let d = all[e.name] { up.subentities.append(d) } }
        for e in entities {
            guard let k = e.model, let d = all[e.name] else { continue }
            let own = d.relationshipsByName
            for f in k.fields {
                guard let r = own[f.name] else { continue }
                r.destinationEntity = all[f.target!._$model.name]
                if let back = e.own.first(where: { $0.name == f.name }).flatMap({ ($0 as? Relationship)?.inverseName }) { r.inverseRelationship = r.destinationEntity?.relationshipsByName[back] }
            }
            d.uniquenessConstraints = e.uniquenessConstraints
            d.indexes = e.indices.enumerated().map { i, names in NSFetchIndexDescription(name: "Z_\(e.name)_\(i)", elements: names.dropFirst(names.count > 1 && ["binary", "r-tree"].contains(names[0]) ? 1 : 0).compactMap { n in d.propertiesByName[n].map { NSFetchIndexElementDescription(property: $0, collationType: .binary) } }) }
        }
        m.entities = entities.compactMap { all[$0.name] }
        m.versionIdentifiers = ["\(version)"]
        return m
    }
}
extension Schema {
    /// A model that isn't in a context yet is heard of on the other side of its relationships as well.
    func join() {
        for e in entities { e.model?.isJoined = true }
        for e in entities {
            guard let k = e.model else { continue }
            let own = k.own.relationshipsByName
            for p in e.own { if let r = p as? Relationship, let back = r.inverseName, let t = k.fields.first(where: { $0.name == r.name })?.target { own[r.name]?.inverseRelationship = t._$model.own.relationshipsByName[back] } }
        }
    }
}
/// The names of a path, as Core Data has them
func _named(_ p: AnyKeyPath) -> String { p._path }

public protocol VersionedSchema {
    static var models: [any PersistentModel.Type] { get }
    static var versionIdentifier: Schema.Version { get }
}
public protocol SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { get }
    static var stages: [MigrationStage] { get }
}
public enum MigrationStage {
    case lightweight(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type)
    case custom(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type, willMigrate: ((ModelContext) throws -> Void)?, didMigrate: ((ModelContext) throws -> Void)?)
    var ends: (from: any VersionedSchema.Type, to: any VersionedSchema.Type) { switch self { case .lightweight(let a, let b), .custom(let a, let b, _, _): (a, b) } }
}

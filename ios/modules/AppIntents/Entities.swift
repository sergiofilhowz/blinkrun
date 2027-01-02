import Foundation
@_spi(Modules) import CoreSpotlight

// The things of an app that an intent is about, and how somebody finds them.

public protocol EntityIdentifierConvertible { var entityIdentifierString: String { get }; static func entityIdentifier(for: String) -> Self? }
extension String: EntityIdentifierConvertible { public var entityIdentifierString: String { self }; public static func entityIdentifier(for s: String) -> String? { s } }
extension Int: EntityIdentifierConvertible { public var entityIdentifierString: String { "\(self)" }; public static func entityIdentifier(for s: String) -> Int? { Int(s) } }
extension UUID: EntityIdentifierConvertible { public var entityIdentifierString: String { uuidString }; public static func entityIdentifier(for s: String) -> UUID? { UUID(uuidString: s) } }
public protocol AppValue: TypeDisplayRepresentable, InstanceDisplayRepresentable, _IntentValue, PersistentlyIdentifiable, Sendable {}
public protocol TransientAppEntity: AppValue { init() }
public protocol AppEntity: AppValue, Identifiable { associatedtype DefaultQuery: EntityQuery; static var defaultQuery: DefaultQuery { get } }
extension AppValue { public typealias Property = EntityProperty; public typealias ComputedProperty = EntityProperty; public typealias DeferredProperty = EntityProperty }
public protocol UniqueAppEntity: AppEntity {}
public protocol FileEntity: AppEntity {}
public protocol URLRepresentableEntity: AppEntity {}
public protocol URLRepresentableEnum: AppEnum {}
public protocol SyncableEntity: AppEntity {}
public protocol IndexedEntity: AppEntity { var attributeSet: CSSearchableItemAttributeSet { get }; var hideInSpotlight: Bool { get } }
extension IndexedEntity { public var attributeSet: CSSearchableItemAttributeSet { defaultAttributeSet }; public var defaultAttributeSet: CSSearchableItemAttributeSet { let s = CSSearchableItemAttributeSet(contentType: .item); s.title = String(localized: displayRepresentation.title); return s }; public var hideInSpotlight: Bool { false } }
// A thing of an app's that the phone's search knows of: it is found by what its words are, as what an app puts there itself.
extension CSSearchableIndex {
    public func indexAppEntities<E: IndexedEntity>(_ e: [E], priority: Int = 0) async throws { try await indexSearchableItems(e.filter { !$0.hideInSpotlight }.map { CSSearchableItem(appEntity: $0, priority: priority) }) }
    public func deleteAppEntities<E: IndexedEntity>(identifiedBy i: [E.ID], ofType: E.Type) async throws { try await deleteSearchableItems(withIdentifiers: i.map { EntityIdentifier(for: E.self, identifier: $0).identifier }) }
    public func deleteAppEntities<E: IndexedEntity>(ofType: E.Type) async throws { try await deleteSearchableItems(withDomainIdentifiers: ["\(E.self)"]) }
}
extension CSSearchableItem {
    public convenience init(appEntity e: some IndexedEntity) { self.init(appEntity: e, priority: 0) }
    public convenience init<E: IndexedEntity>(appEntity e: E, priority: Int) {
        self.init(uniqueIdentifier: EntityIdentifier(for: e).identifier, domainIdentifier: "\(E.self)", attributeSet: e.attributeSet.copy() as! CSSearchableItemAttributeSet)
        attributeSet.associateAppEntity(e, priority: priority)
    }
    public func associateAppEntity(_ e: some AppEntity, priority: Int = 0) { attributeSet.relate(EntityIdentifier(for: e), priority) }
    public var relatedAppEntityIdentifier: EntityIdentifier? { get { attributeSet.relatedAppEntityIdentifier } set { attributeSet.relatedAppEntityIdentifier = newValue } }
}
extension CSSearchableItemAttributeSet {
    public func associateAppEntity<E: IndexedEntity>(_ e: E, priority: Int = 0) { relate(EntityIdentifier(for: e), priority) }
    public var relatedAppEntityIdentifier: EntityIdentifier? { get { self[own: "relatedAppEntityIdentifier"] as? EntityIdentifier } set { self[own: "relatedAppEntityIdentifier"] = newValue } }
    fileprivate func relate(_ i: EntityIdentifier, _ priority: Int) { relatedAppEntityIdentifier = i; if rankingHint == nil { rankingHint = NSNumber(value: priority) } }
}
public struct EntityIdentifier: Hashable, Sendable { public let identifier: String; public init<E: AppEntity>(for e: E) { identifier = "\(E.self)/\(e.id)" }; public init<E: AppEntity>(for: E.Type, identifier i: E.ID) { identifier = "\(E.self)/\(i)" } }

@propertyWrapper public struct EntityProperty<Value>: @unchecked Sendable {
    private var held: Value?
    public let title: LocalizedStringResource?
    public init(title: LocalizedStringResource) { self.title = title }
    public init(wrappedValue v: Value, title: LocalizedStringResource) { (held, self.title) = (v, title) }
    public init() { title = nil }
    public init(wrappedValue v: Value) { (held, title) = (v, nil) }
    public init(title: LocalizedStringResource? = nil, indexingKey: Any) { self.title = title }
    public var wrappedValue: Value {
        get { guard let v = held ?? (Value.self as? any ExpressibleByNilLiteral.Type).flatMap({ $0.init(nilLiteral: ()) as? Value }) else { fatalError("The property “\(title.map { String(localized: $0) } ?? "")” of this entity was read and has no value") }; return v }
        set { held = newValue }
    }
    public var projectedValue: EntityProperty<Value> { get { self } set { self = newValue } }
}

public protocol DynamicOptionsProvider: Sendable { associatedtype Result; associatedtype DefaultValue = Never; func results() async throws -> Result; func defaultResult() async -> DefaultValue? }
extension DynamicOptionsProvider { public func defaultResult() async -> DefaultValue? { nil } }
public protocol EntityQuery: PersistentlyIdentifiable, DynamicOptionsProvider { associatedtype Entity: AppEntity; associatedtype Result = [Entity]; func entities(for identifiers: [Entity.ID]) async throws -> [Entity]; func suggestedEntities() async throws -> Result; init() }
extension EntityQuery { public typealias Dependency = AppDependency; public func results() async throws -> Result { try await suggestedEntities() } }
extension EntityQuery where Result == [Entity] { public func suggestedEntities() async throws -> [Entity] { [] } }
public protocol EntityStringQuery: EntityQuery { func entities(matching string: String) async throws -> Result }
public protocol EnumerableEntityQuery: EntityQuery { func allEntities() async throws -> [Entity] }
extension EnumerableEntityQuery where Result == [Entity] { public func suggestedEntities() async throws -> [Entity] { try await allEntities() } }
public protocol UniqueAppEntityQuery: EntityQuery {}
public struct IntentItem<V>: @unchecked Sendable { public let value: V, title: LocalizedStringResource?; public init(_ v: V, title: LocalizedStringResource? = nil, subtitle: LocalizedStringResource? = nil, image: DisplayRepresentation.Image? = nil) { (value, self.title) = (v, title) } }
public struct IntentItemSection<V>: @unchecked Sendable { public let title: LocalizedStringResource?, items: [IntentItem<V>]; public init(_ t: LocalizedStringResource? = nil, items: [IntentItem<V>]) { (title, self.items) = (t, items) }; public init(_ t: LocalizedStringResource? = nil, items: [V]) { (title, self.items) = (t, items.map { IntentItem($0) }) } }
public struct IntentItemCollection<V>: @unchecked Sendable { public let sections: [IntentItemSection<V>]; public init(items: [V]) { sections = [IntentItemSection(items: items)] }; public init(sections: [IntentItemSection<V>]) { self.sections = sections }; public init(promptLabel: LocalizedStringResource? = nil, usesIndexedCollation: Bool = false, sections: [IntentItemSection<V>]) { self.sections = sections }; public static var empty: Self { Self(sections: []) } }
extension DynamicOptionsProvider { public typealias ItemCollection = IntentItemCollection; public typealias ItemSection = IntentItemSection; public typealias Item = IntentItem }

// MARK: By what they are

public protocol EntityPropertyQuery: EntityQuery { associatedtype ComparatorMappingType; typealias QueryProperties = EntityQueryProperties<Entity, ComparatorMappingType>; typealias SortingOptions = EntityQuerySortingOptions<Entity>; typealias ComparatorMode = EntityQueryComparatorMode; typealias Sort = EntityQuerySort<Entity>; static var properties: EntityQueryProperties<Entity, ComparatorMappingType> { get }; static var sortingOptions: EntityQuerySortingOptions<Entity> { get }; func entities(matching: [ComparatorMappingType], mode: EntityQueryComparatorMode, sortedBy: [EntityQuerySort<Entity>], limit: Int?) async throws -> [Entity] }
extension EntityPropertyQuery { public typealias Property = EntityQueryProperty; public typealias SortableBy = EntityQuerySortableByProperty; public typealias EqualTo = EqualToComparator; public typealias NotEqualTo = NotEqualToComparator; public typealias Contains = ContainsComparator; public typealias LessThan = LessThanComparator; public typealias LessThanOrEqualTo = LessThanOrEqualToComparator; public typealias GreaterThan = GreaterThanComparator; public typealias GreaterThanOrEqualTo = GreaterThanOrEqualToComparator; public typealias HasPrefix = HasPrefixComparator; public typealias HasSuffix = HasSuffixComparator; public typealias IsBetween = IsBetweenComparator }
public enum EntityQueryComparatorMode: Sendable { case and, or }
public struct EntityQuerySort<Entity: AppEntity>: @unchecked Sendable { public enum Ordering: Sendable { case ascending, descending }; public let by: PartialKeyPath<Entity>, order: Ordering }
public struct EntityQueryProperties<Entity: AppEntity, M> { public init(@EntityQueryPropertiesBuilder _ p: () -> [Any]) {} }
@resultBuilder public struct EntityQueryPropertiesBuilder { public static func buildBlock(_ p: Any...) -> [Any] { p } }
public struct EntityQuerySortingOptions<Entity: AppEntity> { public init(@EntityQueryPropertiesBuilder _ p: () -> [Any]) {} }
public struct EntityQuerySortableByProperty<Entity: AppEntity, V> { public init(_ p: KeyPath<Entity, EntityProperty<V>>) {} }
public struct EntityQueryProperty<Entity: AppEntity, V, M> { public init(_ p: KeyPath<Entity, EntityProperty<V>>, entityProvider: (([Entity.ID]) async throws -> [Entity])? = nil, @EntityQueryPropertiesBuilder _ c: () -> [Any]) {} }
public struct EqualToComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct NotEqualToComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct ContainsComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct HasPrefixComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct HasSuffixComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct LessThanComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct LessThanOrEqualToComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct GreaterThanComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct GreaterThanOrEqualToComparator<V, M> { public init(_ f: @escaping (V) -> M) {} }
public struct IsBetweenComparator<V, M> { public init(_ f: @escaping (V, V) -> M) {} }

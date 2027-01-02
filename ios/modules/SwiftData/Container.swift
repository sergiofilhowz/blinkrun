import CoreData

public struct SwiftDataError: Error, Hashable, Sendable {
    enum _Error: Hashable { case backwardMigration, configurationFileNameContainsInvalidCharacters, configurationFileNameTooLong, configurationSchemaNotFoundInContainerSchema, duplicateConfiguration, historyTokenExpired, includePendingChangesWithBatchSize, invalidTransactionFetchRequest, loadIssueModelContainer, missingModelContext, modelValidationFailure, sortingPendingChangesWithIdentifiers, unknownSchema, unknownDataStoreSchema, unsupportedKeyPath, unsupportedPredicate, unsupportedSortDescriptor }
    let _error: _Error
    var _explanation: String?, _underlyingCocoaError: CocoaError?
    public static func _refusing(_ e: _Unsupported) -> Self { Self(_error: .unsupportedPredicate, _explanation: e.why.map { "Unsupported Predicate: \($0)" }) }
    public static let backwardMigration = Self(_error: .backwardMigration), configurationFileNameContainsInvalidCharacters = Self(_error: .configurationFileNameContainsInvalidCharacters), configurationFileNameTooLong = Self(_error: .configurationFileNameTooLong)
    public static let configurationSchemaNotFoundInContainerSchema = Self(_error: .configurationSchemaNotFoundInContainerSchema), duplicateConfiguration = Self(_error: .duplicateConfiguration), historyTokenExpired = Self(_error: .historyTokenExpired)
    public static let includePendingChangesWithBatchSize = Self(_error: .includePendingChangesWithBatchSize), invalidTransactionFetchRequest = Self(_error: .invalidTransactionFetchRequest), loadIssueModelContainer = Self(_error: .loadIssueModelContainer)
    public static let missingModelContext = Self(_error: .missingModelContext), modelValidationFailure = Self(_error: .modelValidationFailure), sortingPendingChangesWithIdentifiers = Self(_error: .sortingPendingChangesWithIdentifiers), unknownSchema = Self(_error: .unknownSchema)
    public static let unknownDataStoreSchema = Self(_error: .unknownDataStoreSchema)
    public static func ~= (a: Self, b: any Error) -> Bool { (b as? Self)?._error == a._error }
    public static let unsupportedKeyPath = Self(_error: .unsupportedKeyPath), unsupportedPredicate = Self(_error: .unsupportedPredicate), unsupportedSortDescriptor = Self(_error: .unsupportedSortDescriptor)
}

public protocol DataStoreConfiguration: Hashable {
    associatedtype Store: DataStore
    func validate() throws
    var name: String { get }
    var schema: Schema? { get set }
}
extension DataStoreConfiguration { public func validate() throws {} }
/// Where a container keeps what, and whether it may be changed
public struct ModelConfiguration: DataStoreConfiguration, Identifiable, CustomDebugStringConvertible {
    public typealias Store = DefaultStore
    public struct CloudKitDatabase: Hashable, Sendable {
        let _automatic: Bool, _none: Bool, _privateDBName: String?
        public static let automatic = Self(_automatic: true, _none: false, _privateDBName: nil), none = Self(_automatic: false, _none: true, _privateDBName: nil)
        public static func `private`(_ name: String) -> Self { Self(_automatic: false, _none: false, _privateDBName: name) }
    }
    public struct GroupContainer: Hashable, Sendable {
        let _automatic: Bool, _none: Bool, _identifier: String?
        public static let automatic = Self(_automatic: true, _none: false, _identifier: nil), none = Self(_automatic: false, _none: true, _identifier: nil)
        public static func identifier(_ name: String) -> Self { Self(_automatic: false, _none: false, _identifier: name) }
    }
    public let name: String, url: URL, isStoredInMemoryOnly: Bool, allowsSave: Bool, groupContainer: GroupContainer, cloudKitDatabase: CloudKitDatabase
    public var schema: Schema?
    public var groupAppContainerIdentifier: String? { groupContainer._identifier }
    public var cloudKitContainerIdentifier: String? { cloudKitDatabase._privateDBName }
    public var id: String { url.absoluteString + name }
    public init(_ name: String? = nil, schema: Schema? = nil, isStoredInMemoryOnly: Bool = false, allowsSave: Bool = true, groupContainer: GroupContainer = .automatic, cloudKitDatabase: CloudKitDatabase = .automatic) {
        let n = name ?? "default"
        let folder = groupContainer._identifier.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }.map { $0.appendingPathComponent("Library/Application Support", isDirectory: true) } ?? URL.applicationSupportDirectory
        (self.name, self.schema, self.isStoredInMemoryOnly, self.allowsSave, self.groupContainer, self.cloudKitDatabase) = (n, schema, isStoredInMemoryOnly, allowsSave, groupContainer, cloudKitDatabase)
        url = isStoredInMemoryOnly ? URL(fileURLWithPath: "/dev/null") : folder.appendingPathComponent("\(n).store")
    }
    public init(_ name: String? = nil, schema: Schema? = nil, url: URL, allowsSave: Bool = true, cloudKitDatabase: CloudKitDatabase = .automatic) {
        (self.name, self.schema, self.url, isStoredInMemoryOnly, self.allowsSave, groupContainer, self.cloudKitDatabase) = (name ?? url.deletingPathExtension().lastPathComponent, schema, url, url.path == "/dev/null", allowsSave, .none, cloudKitDatabase)
    }
    public init(for types: any PersistentModel.Type..., isStoredInMemoryOnly: Bool = false) { self.init(schema: Schema(types), isStoredInMemoryOnly: isStoredInMemoryOnly) }
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.allowsSave == b.allowsSave }
    public func hash(into h: inout Hasher) { h.combine(id) }
    public var debugDescription: String {
        ["ModelConfiguration", "name: \(name)", "url: \(url)", "allowsSave: \(allowsSave)", "isStoredInMemoryOnly: \(isStoredInMemoryOnly)", "cloudKitDatabase: \(cloudKitDatabase)", "cloudKitContainerIdentifier: \(cloudKitContainerIdentifier ?? "nil")",
         "groupContainer: \(groupContainer)", "groupAppContainerIdentifier: \(groupAppContainerIdentifier ?? "nil")", "overrideOptions: nil"].joined(separator: "\n")
    }
}

public final class ModelContainer: Equatable, CustomDebugStringConvertible, @unchecked Sendable {
    public let schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)?
    public var configurations: Set<ModelConfiguration>
    let coordinator: NSPersistentStoreCoordinator
    private var main: ModelContext?
    private var names: [String: String] = [:]
    /// Of a store the name that its configuration has, and back
    public func configurationName(forStoreIdentifier i: String) -> String? { names[i] }
    public func storeIdentifier(forConfigurationNamed n: String) -> String? { names.first { $0.value == n }?.key }
    /// The stores that are an app's own
    var bridges: [Bridge] { coordinator.persistentStores.compactMap { $0 as? Bridge } }
    nonisolated(unsafe) static var all: [() -> ModelContainer?] = []

    public convenience init(for types: any PersistentModel.Type..., migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws { try self.init(for: Schema(types), migrationPlan: migrationPlan, configurations: configurations) }
    public convenience init(for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws { try self.init(for: schema, migrationPlan: migrationPlan, configurations: configurations) }
    public convenience init(for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations given: [ModelConfiguration]) throws { try self.init(schema, migrationPlan, given.isEmpty ? [ModelConfiguration()] : given) }
    public convenience init(for types: any PersistentModel.Type..., configurations: any DataStoreConfiguration...) throws { try self.init(Schema(types), nil, configurations) }
    public convenience init(for schema: Schema, configurations: [any DataStoreConfiguration]) throws { try self.init(schema, nil, configurations) }
    private init(_ schema: Schema, _ migrationPlan: (any SchemaMigrationPlan.Type)?, _ all: [any DataStoreConfiguration]) throws {
        let model = schema.made()
        (self.schema, self.migrationPlan, configurations) = (schema, migrationPlan, Set(all.compactMap { $0 as? ModelConfiguration }))
        if Set(all.map(\.name)).count < all.count { throw SwiftDataError.duplicateConfiguration }
        for (i, c) in all.enumerated() { if let s = c.schema, all.count > 1 { model.setEntities(model.entities.filter { s.entitiesByName[$0.name ?? ""] != nil }, forConfigurationName: "\(i)") } }
        schema.join()
        coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        _keyOf = { ($0 as? any PersistentModel)?._$o.objectID }
        for (i, any) in all.enumerated() {
            guard let c = any as? ModelConfiguration else {
                let s = try Bridge.open(any, schema, migrationPlan, coordinator, any.schema != nil && all.count > 1 ? "\(i)" : nil)
                names[s.identifier] = any.name
                continue
            }
            if c.cloudKitDatabase._privateDBName != nil { NSLog("SwiftData: there is no CloudKit here: %@ stays on this phone", c.name) }
            if !c.isStoredInMemoryOnly { try? FileManager.default.createDirectory(at: c.url.deletingLastPathComponent(), withIntermediateDirectories: true) }
            do {
                if let migrationPlan, !c.isStoredInMemoryOnly { try Moving.run(migrationPlan, c.url, to: model) }
                try Self.open(coordinator, c.url, memory: c.isStoredInMemoryOnly, readOnly: !c.allowsSave, name: c.schema != nil && all.count > 1 ? "\(i)" : nil)
                names[coordinator.persistentStores.last!.identifier] = c.name
            } catch let e as SwiftDataError { throw e } catch {
                print("SwiftData: \(error)")
                throw SwiftDataError(_error: .loadIssueModelContainer, _explanation: "Unresolved Cocoa Error loading container", _underlyingCocoaError: CocoaError(_nsError: error as NSError))
            }
        }
        Self.all.removeAll { $0() == nil }
        Self.all.append { [weak self] in self }
    }
    deinit { main?.end() }
    static func open(_ c: NSPersistentStoreCoordinator, _ u: URL, memory: Bool = false, readOnly: Bool = false, name: String? = nil) throws {
        try c.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: name, at: memory ? URL(fileURLWithPath: "/dev/null") : u, options: [NSMigratePersistentStoresAutomaticallyOption: true, NSInferMappingModelAutomaticallyOption: true, NSPersistentHistoryTrackingKey: true, NSPersistentStoreRemoteChangeNotificationPostOptionKey: true].merging(readOnly ? [NSReadOnlyPersistentStoreOption: true] : [:]) { $1 })
    }
    /// The one that views work with. What is done in it is saved by itself.
    @MainActor public var mainContext: ModelContext {
        if let main { return main }
        let c = ModelContext(self, main: true)
        main = c
        return c
    }
    @available(*, deprecated) public func deleteAllData() { try? erase() }
    public func erase() throws {
        for s in coordinator.persistentStores {
            if let b = s as? Bridge { try b.store.erase(); continue }
            let u = s.url
            try coordinator.remove(s)
            if let u { try coordinator.destroyPersistentStore(at: u, ofType: NSSQLiteStoreType) }
        }
    }
    public static func == (a: ModelContainer, b: ModelContainer) -> Bool { a === b }
    public var debugDescription: String { "SwiftData.ModelContainer" }
}

/// Takes a file from the version that it is of to the one that is wanted, one stage after the other.
enum Moving {
    static func run(_ plan: any SchemaMigrationPlan.Type, _ u: URL, to last: NSManagedObjectModel) throws {
        guard FileManager.default.fileExists(atPath: u.path) else { return }
        let about = try NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: NSSQLiteStoreType, at: u)
        func fits(_ m: NSManagedObjectModel) -> Bool { m.isConfiguration(withName: nil, compatibleWithStoreMetadata: about) }
        if fits(last) { return }
        guard var now = plan.schemas.last(where: { fits(Schema(versionedSchema: $0).made()) }) else { return }
        for s in plan.stages.drop(while: { $0.ends.from != now }) {
            guard s.ends.from == now else { continue }
            let next = Schema(versionedSchema: s.ends.to)
            if case .custom(_, _, let will, let did) = s {
                if let will { let c = try ModelContainer(for: Schema(versionedSchema: now), configurations: ModelConfiguration(url: u)); try will(ModelContext(c)) }
                let c = try ModelContainer(for: next, configurations: ModelConfiguration(url: u))
                if let did { try did(ModelContext(c)) }
            } else { _ = try ModelContainer(for: next, configurations: ModelConfiguration(url: u)) }
            now = s.ends.to
        }
    }
}

/// Who a model is, wherever it is: in another context, or in a text that was kept
public struct PersistentIdentifier: Hashable, Comparable, Identifiable, Codable, Sendable, _Keyed, CustomStringConvertible {
    public struct ID: Hashable, Comparable, Sendable, CustomStringConvertible {
        let url: URL, said: String
        public static func == (a: ID, b: ID) -> Bool { a.url == b.url }
        public func hash(into h: inout Hasher) { h.combine(url) }
        public static func < (a: ID, b: ID) -> Bool { a.url.absoluteString < b.url.absoluteString }
        public var description: String { "ID(backing: SwiftData.PersistentIdentifier.PersistentIdentifierBacking.\(said))" }
    }
    /// The object's, or what was read from a text. Apple's has it in parts of these names, and apps go through a `Mirror` of it to Core Data.
    private struct Implementation: Sendable, CustomReflectable {
        let own: NSManagedObjectID?
        var customMirror: Mirror { Mirror(self, children: ["managedObjectID": own as Any, "isTemporary": own?.isTemporaryID ?? false], displayStyle: .struct) }
    }
    private let implementation: Implementation, read: String, number: Int64, store: String?
    private var own: NSManagedObjectID? { implementation.own }
    public let entityName: String
    init(_ i: NSManagedObjectID) { (implementation, read, number, store, entityName) = (Implementation(own: i), "", i._number, nil, i.entity.name ?? "") }
    private var text: String { own?._text ?? read }
    private var address: URL { URL(string: text) ?? URL(fileURLWithPath: "/") }
    public var id: ID { ID(url: address, said: own?.isTemporaryID == true ? "temporaryIdentifier(SwiftData.TemporaryPersistentIdentifierImplementation)" : "managedObjectID(\(own?.description ?? "<\(read)>"))") }
    public var isTemporary: Bool { own?.isTemporaryID ?? read.hasPrefix("x-coredata:///") }
    public var storeIdentifier: String? { store ?? own?.persistentStore?.identifier ?? (own?.isTemporaryID == false ? address.host : nil) }
    public var _keptKey: NSManagedObjectID? { own ?? found }
    /// The same in a container that may be another one than that which it came from
    func key(in c: NSPersistentStoreCoordinator) -> NSManagedObjectID? { if let own, own.isTemporaryID || own.persistentStore?.persistentStoreCoordinator === c { return own }; return c.managedObjectID(forURIRepresentation: address) }
    private var found: NSManagedObjectID? { ModelContainer.all.lazy.compactMap { $0()?.coordinator.managedObjectID(forURIRepresentation: address) }.first }
    public static func == (a: Self, b: Self) -> Bool { if a.number != b.number { return false }; if let x = a.own, let y = b.own { return x._is(y) }; return a.text == b.text }
    public func hash(into h: inout Hasher) { h.combine(number) }
    public static func < (a: Self, b: Self) -> Bool { a.id < b.id }
    public var description: String { "PersistentIdentifier(id: SwiftData.PersistentIdentifier.\(id))" }
    private enum Keys: CodingKey { case implementation }
    private struct Written: Codable { let primaryKey: String, uriRepresentation: URL, isTemporary: Bool, storeIdentifier: String?, entityName: String }
    public init(from d: any Decoder) throws {
        let w = try d.container(keyedBy: Keys.self).decode(Written.self, forKey: .implementation)
        let t = w.uriRepresentation.absoluteString
        (implementation, read, number, store, entityName) = (Implementation(own: nil), t, NSManagedObjectID._number(t), w.storeIdentifier, w.entityName)
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: Keys.self)
        try c.encode(Written(primaryKey: address.lastPathComponent, uriRepresentation: address, isTemporary: own?.isTemporaryID ?? false, storeIdentifier: storeIdentifier, entityName: entityName), forKey: .implementation)
    }
    public static func identifier(for storeIdentifier: String, entityName: String, primaryKey: some Hashable & Sendable & Codable) throws -> PersistentIdentifier {
        let t = "x-coredata://\(NSManagedObjectID._safe(storeIdentifier))/\(entityName)/p\(NSManagedObjectID._safe("\(primaryKey)"))"
        return Self(own: nil, read: t, number: NSManagedObjectID._number(t), store: storeIdentifier, entityName: entityName)
    }
    private init(own: NSManagedObjectID?, read: String, number: Int64, store: String?, entityName: String) { (self.implementation, self.read, self.number, self.store, self.entityName) = (Implementation(own: own), read, number, store, entityName) }
    /// What its store calls it: a number or a text
    var key: Any { let t = address.lastPathComponent.dropFirst(); return Int64(t).map { NSNumber(value: $0) } ?? String(t) }
}

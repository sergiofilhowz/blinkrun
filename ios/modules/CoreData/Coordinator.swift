import Dispatch

// Between a model and the files that keep its objects

public let NSSQLiteStoreType = "SQLite", NSBinaryStoreType = "Binary", NSInMemoryStoreType = "InMemory"
public let NSReadOnlyPersistentStoreOption = "NSReadOnlyPersistentStoreOption", NSPersistentStoreTimeoutOption = "NSPersistentStoreTimeoutOption", NSSQLitePragmasOption = "NSSQLitePragmasOption", NSSQLiteAnalyzeOption = "NSSQLiteAnalyzeOption", NSSQLiteManualVacuumOption = "NSSQLiteManualVacuumOption"
public let NSIgnorePersistentStoreVersioningOption = "NSIgnorePersistentStoreVersioningOption", NSMigratePersistentStoresAutomaticallyOption = "NSMigratePersistentStoresAutomaticallyOption", NSInferMappingModelAutomaticallyOption = "NSInferMappingModelAutomaticallyOption"
public let NSPersistentStoreFileProtectionKey = "NSPersistentStoreFileProtectionKey", NSPersistentHistoryTrackingKey = "NSPersistentHistoryTrackingKey", NSPersistentStoreRemoteChangeNotificationPostOptionKey = "NSPersistentStoreRemoteChangeNotificationOptionKey", NSBinaryStoreSecureDecodingClasses = "NSBinaryStoreSecureDecodingClasses", NSBinaryStoreInsecureDecodingCompatibilityOption = "NSBinaryStoreInsecureDecodingCompatibilityOption", NSPersistentStoreForceDestroyOption = "NSPersistentStoreForceDestroyOption", NSPersistentStoreDeferredLightweightMigrationOptionKey = "NSPersistentStoreDeferredLightweightMigrationOptionKey", NSPersistentStoreStagedMigrationManagerOptionKey = "NSPersistentStoreStagedMigrationManagerOptionKey"
public let NSPersistentStoreURLKey = "storeURL", NSPersistentHistoryTokenKey = "historyToken", NSAddedPersistentStoresKey = "added", NSRemovedPersistentStoresKey = "removed", NSUUIDChangedPersistentStoresKey = "changed"
extension NSNotification.Name {
    public static let NSPersistentStoreCoordinatorStoresWillChange = Self("NSPersistentStoreCoordinatorStoresWillChange"), NSPersistentStoreCoordinatorStoresDidChange = Self("NSPersistentStoreCoordinatorStoresDidChangeNotification"), NSPersistentStoreCoordinatorWillRemoveStore = Self("_NSPersistentStoreCoordinatorWillRemoveStore"), NSPersistentStoreRemoteChange = Self("NSPersistentStoreRemoteChangeNotification")
}

open class NSPersistentStore: NSObject, @unchecked Sendable {
    public struct StoreType: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let sqlite = Self(rawValue: "SQLite"), binary = Self(rawValue: "Binary"), inMemory = Self(rawValue: "InMemory")
    }
    open private(set) weak var persistentStoreCoordinator: NSPersistentStoreCoordinator?
    public final let configurationName: String
    public final let options: [AnyHashable: Any]?
    open var url: URL?
    open var identifier: String! { didSet { if let _shelf { _shelf.identifier = identifier; try? _shelf.writeMeta() } } }
    public final let type: String
    open var isReadOnly: Bool
    open var metadata: [String: Any]! { get { _shelf.map { _about($0) } ?? [:] } set { if let _shelf { _shelf.metadata = (newValue ?? [:]).filter { ![NSStoreTypeKey, NSStoreUUIDKey].contains($0.key) }; if let id = newValue?[NSStoreUUIDKey] as? String, id != identifier { identifier = id } else { try? _shelf.writeMeta() } } } }
    final var _shelf: _Shelf?
    final let _base: Int32
    /// The entities of the model by their numbers in the store
    final let _entities: [NSEntityDescription?]
    final var _isMemory: Bool { type == NSInMemoryStoreType }
    final let _tells: Bool

    public init(persistentStoreCoordinator root: NSPersistentStoreCoordinator?, configurationName name: String?, at url: URL, options: [AnyHashable: Any]? = nil) { unready("a persistent store of an app's own class") }
    required init(_ c: NSPersistentStoreCoordinator, _ t: String, _ name: String?, _ u: URL?, _ o: [AnyHashable: Any]?, _ s: _Shelf, readOnly: Bool) {
        (persistentStoreCoordinator, type, configurationName, url, options, _shelf, isReadOnly) = (c, t, name ?? "PF_DEFAULT_CONFIGURATION_NAME", u, o, s, readOnly)
        _base = s.number << 12
        _entities = s.sorts.map { c.managedObjectModel.entitiesByName[$0.name] }
        _tells = _isOn(o?[NSPersistentStoreRemoteChangeNotificationPostOptionKey])
        identifier = s.identifier
        super.init()
        if url == nil, _isMemory { url = URL(string: "memory://\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))") }
        if _isOn(o?[NSPersistentHistoryTrackingKey]) { s.tracks = true }
    }
    final func _about(_ s: _Shelf) -> [String: Any] { Self._about(s, type) }
    /// Inside of what is Objective-C's all of it is so.
    static func _about(_ s: _Shelf, _ type: String) -> [String: Any] {
        var all = s.metadata
        (all[NSStoreTypeKey], all[NSStoreUUIDKey]) = (type, s.identifier)
        if let h = all[NSStoreModelVersionHashesKey] as? [String: Data] { all[NSStoreModelVersionHashesKey] = NSDictionary(dictionary: h.mapValues { NSData(data: $0) }) }
        return all
    }
    open func loadMetadata() throws {}
    open func didAdd(to c: NSPersistentStoreCoordinator) {}
    open func willRemove(from c: NSPersistentStoreCoordinator?) {}
    open override var description: String { "<\(Swift.type(of: self)): 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))> (URL: \(url.map { "\($0.absoluteString)" } ?? "(null)"))" }
}
/// What Apple's are called, which apps print
final class NSSQLCore: NSPersistentStore, @unchecked Sendable {}
final class NSBinaryObjectStore: NSPersistentStore, @unchecked Sendable {}
final class NSMemoryObjectStore: NSPersistentStore, @unchecked Sendable {}
func _isOn(_ v: Any?) -> Bool { (v as? NSNumber)?.boolValue ?? (v as? Bool) ?? (v is NSDictionary || v is [AnyHashable: Any]) }

open class NSPersistentStoreCoordinator: NSObject, @unchecked Sendable {
    /// The models that are in use, the latest last, for classes that are asked for their entity
    nonisolated(unsafe) static var _models: [() -> NSManagedObjectModel?] = []
    public final let managedObjectModel: NSManagedObjectModel
    open private(set) var persistentStores: [NSPersistentStore] = []
    open var name: String?
    private let queue = DispatchQueue(label: "NSPersistentStoreCoordinator")
    final var _unopened = " (unknown)"
    public init(managedObjectModel m: NSManagedObjectModel) {
        managedObjectModel = m
        super.init()
        m._use()
    }

    open func perform(_ f: @escaping () -> Void) { queue.async(execute: f) }
    open func performAndWait(_ f: () -> Void) { queue.sync(execute: f) }
    public final func performAndWait<T>(_ f: () throws -> T) rethrows -> T { try queue.sync(execute: f) }
    public final func perform<T>(_ f: @escaping () throws -> T) async rethrows -> T { try await later(f) { throw $0 } }
    private final func later<T>(_ f: @escaping () throws -> T, _ failed: (any Error) throws -> T) async rethrows -> T {
        let r: Result<T, any Error> = await withCheckedContinuation { c in queue.async { c.resume(returning: Result { try f() }) } }
        switch r { case .success(let v): return v; case .failure(let e): return try failed(e) }
    }

    // MARK: Stores

    @discardableResult public final func addPersistentStore(type: NSPersistentStore.StoreType, configuration: String? = nil, at url: URL, options: [AnyHashable: Any]? = nil) throws -> NSPersistentStore { try addPersistentStore(ofType: type.rawValue, configurationName: configuration, at: url, options: options) }
    @discardableResult open func addPersistentStore(ofType type: String, configurationName: String?, at url: URL?, options: [AnyHashable: Any]? = nil) throws -> NSPersistentStore {
        guard [NSSQLiteStoreType, NSBinaryStoreType, NSInMemoryStoreType].contains(type) else {
            if Self.registeredStoreTypes[type] != nil { unready("a persistent store of an app's own class: \(type)") }
            throw _wrong(NSPersistentStoreInvalidTypeError, ["reason": "Unknown store type: \(type)"])
        }
        guard let entities = managedObjectModel.entities(forConfigurationName: configurationName) else { fatalError("Unsupported feature in this configuration: the model has no configuration named '\(configurationName ?? "")'") }
        let s = try open(type, url, options, entities, configurationName)
        persistentStores.append(s)
        s.didAdd(to: self)
        NotificationCenter.default.post(name: .NSPersistentStoreCoordinatorStoresDidChange, object: self, userInfo: [NSAddedPersistentStoresKey: [s]])
        return s
    }
    private static func kind(_ type: String) -> NSPersistentStore.Type { type == NSInMemoryStoreType ? NSMemoryObjectStore.self : type == NSBinaryStoreType ? NSBinaryObjectStore.self : NSSQLCore.self }
    private func open(_ type: String, _ url: URL?, _ options: [AnyHashable: Any]?, _ entities: [NSEntityDescription], _ name: String?) throws -> NSPersistentStore {
        let hashes = Dictionary(entities.map { ($0.name ?? "", $0.versionHash) }) { $1 }
        let about: [String: Any] = [NSStoreModelVersionHashesKey: hashes, NSStoreModelVersionIdentifiersKey: managedObjectModel.versionIdentifiers.compactMap { $0.base as? String }].merging(_Migration.marks(managedObjectModel, hashes)) { $1 }
        // Apple's too keeps nothing at /dev/null.
        guard type != NSInMemoryStoreType, let url, url.path != "/dev/null" else {
            if type != NSInMemoryStoreType, url == nil { throw _wrong(NSPersistentStoreOpenError, ["reason": "No URL was given for the store"]) }
            let s = _Shelf(file: nil, readOnly: false)
            s.isMemory = type == NSInMemoryStoreType
            try s.begin(entities, about)
            return Self.kind(type).init(self, type, name, url, options, s, readOnly: false)
        }
        guard url.isFileURL else { throw _wrong(NSPersistentStoreOpenError, ["reason": "CoreData can only open file URLs"]) }
        let readOnly = _isOn(options?[NSReadOnlyPersistentStoreOption]), path = url.standardizedFileURL.path
        func failed(_ code: Int, _ why: String, _ sql: Int? = nil) -> NSError {
            _unopened = " (could not open).  The persistent store coordinator failed to open: \(why)"
            return _wrong(code, sql.map { [NSFilePathErrorKey: path, NSSQLiteErrorDomain: $0] } ?? ["reason": why])
        }
        let shelf: _Shelf
        do {
            guard let found = try _Shelf.at(path, readOnly: readOnly) else {
                if let f = FileHandle(forReadingAtPath: path), (try? f.read(upToCount: 15)) == Data("SQLite format 3".utf8) { NSLog("CoreData: not ready: %@ is a database of SQLite. Stores made by Apple's Core Data aren't read yet", path) }
                throw failed(NSFileReadCorruptFileError, "file is not a database", 26)
            }
            shelf = found
        } catch let e as POSIXError {
            throw failed(e.code == .ENOENT && !readOnly || e.code == .EACCES || e.code == .EROFS ? 512 : 256, "Failed to create file; code = \(e.code.rawValue)")
        }
        // Ours is one file, but apps copy, count and delete the three that Apple's stores have: the other two lie there with nothing in them.
        if type == NSSQLiteStoreType, !readOnly, ((options?[NSSQLitePragmasOption] as? [String: Any])?["journal_mode"] as? String)?.uppercased() ?? "WAL" == "WAL" {
            for end in _Shelf.besides where !FileManager.default.fileExists(atPath: path + end) { FileManager.default.createFile(atPath: path + end, contents: nil) }
        }
        if shelf.isNew { if readOnly { throw failed(NSFileReadNoSuchFileError, "the store doesn't exist") }; try shelf.begin(entities, about) }
        else {
            let there = shelf.metadata[NSStoreModelVersionHashesKey] as? [String: Data] ?? [:]
            if there != hashes, !_isOn(options?[NSIgnorePersistentStoreVersioningOption]) {
                guard _isOn(options?[NSMigratePersistentStoresAutomaticallyOption]) || options?[NSPersistentStoreStagedMigrationManagerOptionKey] != nil else {
                    throw _wrong(NSPersistentStoreIncompatibleVersionHashError, ["reason": "The model used to open the store is incompatible with the one used to create the store", "metadata": NSPersistentStore._about(shelf, type)])
                }
                let new = try _Migration.run(shelf, path, managedObjectModel, entities, about, options ?? [:])
                return Self.kind(type).init(self, type, name, url, options, new, readOnly: readOnly)
            }
        }
        return Self.kind(type).init(self, type, name, url, options, shelf, readOnly: readOnly)
    }
    open func addPersistentStore(with d: NSPersistentStoreDescription, completionHandler: @escaping (NSPersistentStoreDescription, (any Error)?) -> Void) {
        func run() -> (any Error)? { do { try addPersistentStore(ofType: d.type, configurationName: d.configuration, at: d.url, options: d.options); return nil } catch { return error } }
        if d.shouldAddStoreAsynchronously { DispatchQueue.global().async { completionHandler(d, run()) } } else { completionHandler(d, run()) }
    }
    open func remove(_ s: NSPersistentStore) throws {
        guard let i = persistentStores.firstIndex(where: { $0 === s }) else { fatalError("The store isn't one of this coordinator: \(s)") }
        NotificationCenter.default.post(name: .NSPersistentStoreCoordinatorWillRemoveStore, object: s)
        s.willRemove(from: self)
        persistentStores.remove(at: i)
        s._shelf = nil
        NotificationCenter.default.post(name: .NSPersistentStoreCoordinatorStoresDidChange, object: self, userInfo: [NSRemovedPersistentStoresKey: [s]])
    }
    open func persistentStore(for u: URL) -> NSPersistentStore? { persistentStores.first { $0.url?.standardizedFileURL == u.standardizedFileURL } }
    open func url(for s: NSPersistentStore) -> URL { s.url ?? URL(string: "memory://\(s.identifier!)")! }
    open func setURL(_ u: URL, for s: NSPersistentStore) -> Bool { s.url = u; return true }
    open func metadata(for s: NSPersistentStore) -> [String: Any] { s.metadata }
    open func setMetadata(_ m: [String: Any]?, for s: NSPersistentStore) { s.metadata = m ?? [:] }
    nonisolated(unsafe) public private(set) static var registeredStoreTypes: [String: NSValue] = [:]
    open class func registerStoreClass(_ c: AnyClass?, forStoreType t: String) { unready("a persistent store of an app's own class: \(t)") }
    public final class func metadataForPersistentStore(type: NSPersistentStore.StoreType, at url: URL, options: [AnyHashable: Any]? = nil) throws -> [String: Any] { try metadataForPersistentStore(ofType: type.rawValue, at: url, options: options) }
    open class func metadataForPersistentStore(ofType type: String, at url: URL, options: [AnyHashable: Any]? = nil) throws -> [String: Any] {
        let path = url.standardizedFileURL.path
        guard FileManager.default.fileExists(atPath: path) else { throw _wrong(NSFileReadNoSuchFileError, [NSFilePathErrorKey: path]) }
        guard let s = try? _Shelf.at(path, readOnly: true) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: path, NSSQLiteErrorDomain: 26]) }
        return NSPersistentStore._about(s, type)
    }
    open class func setMetadata(_ m: [String: Any]?, forPersistentStoreOfType type: String, at url: URL, options: [AnyHashable: Any]? = nil) throws {
        guard let s = try _Shelf.at(url.standardizedFileURL.path, readOnly: false) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: url.path]) }
        s.metadata = (m ?? [:]).filter { ![NSStoreTypeKey, NSStoreUUIDKey].contains($0.key) }
        try s.writeMeta()
    }
    @discardableResult public final func migratePersistentStore(_ s: NSPersistentStore, to url: URL, options: [AnyHashable: Any]? = nil, type: NSPersistentStore.StoreType) throws -> NSPersistentStore { try migratePersistentStore(s, to: url, options: options, withType: type.rawValue) }
    @discardableResult open func migratePersistentStore(_ s: NSPersistentStore, to url: URL, options: [AnyHashable: Any]? = nil, withType type: String) throws -> NSPersistentStore {
        guard let old = s._shelf else { throw _wrong(NSPersistentStoreOperationError, [:]) }
        if type != NSInMemoryStoreType { try old.written(to: url.standardizedFileURL.path) }
        let name = s.configurationName == "PF_DEFAULT_CONFIGURATION_NAME" ? nil : s.configurationName
        try remove(s)
        let new = try addPersistentStore(ofType: type, configurationName: name, at: url, options: options)
        if type == NSInMemoryStoreType { try new._shelf?.take(old) }
        return new
    }
    public final func destroyPersistentStore(at url: URL, type: NSPersistentStore.StoreType, options: [AnyHashable: Any]? = nil) throws { try destroyPersistentStore(at: url, ofType: type.rawValue, options: options) }
    open func destroyPersistentStore(at url: URL, ofType type: String, options: [AnyHashable: Any]? = nil) throws {
        let path = url.standardizedFileURL.path
        _Shelf.forget(path)
        // The files stay where they are, with nothing in them.
        if type != NSInMemoryStoreType, path != "/dev/null" { for end in [""] + _Shelf.besides where FileManager.default.fileExists(atPath: path + end) { try Data().write(to: URL(fileURLWithPath: path + end)) } }
    }
    public final func replacePersistentStore(at to: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom from: URL, sourceOptions: [AnyHashable: Any]? = nil, type: NSPersistentStore.StoreType) throws { try replacePersistentStore(at: to, destinationOptions: destinationOptions, withPersistentStoreFrom: from, sourceOptions: sourceOptions, ofType: type.rawValue) }
    open func replacePersistentStore(at to: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom from: URL, sourceOptions: [AnyHashable: Any]? = nil, ofType type: String) throws {
        guard let s = try _Shelf.at(from.standardizedFileURL.path, readOnly: true) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: from.path]) }
        _Shelf.forget(to.standardizedFileURL.path)
        try s.written(to: to.standardizedFileURL.path)
    }

    // MARK: Names of objects

    open func managedObjectID(forURIRepresentation u: URL) -> NSManagedObjectID? {
        guard u.scheme == "x-coredata", let host = u.host, let s = persistentStores.first(where: { $0.identifier == host }), let shelf = s._shelf, u.pathComponents.count == 3, let pk = Int64(u.pathComponents[2].dropFirst()), let n = shelf.entity(u.pathComponents[1]), let e = s._entities[Int(n)] else { return nil }
        return NSManagedObjectID(e, s, _Key(table: s._base + shelf.sorts[Int(n)].root, pk: pk))
    }
    final func _identify(_ k: _Key) -> NSManagedObjectID? {
        guard let s = persistentStores.first(where: { $0._base == k.table & ~4095 }), let r = s._shelf?.row(k.table & 4095, k.pk), let e = s._entities[Int(r.entity)] else { return nil }
        return NSManagedObjectID(e, s, k)
    }
    /// Where a new object goes: the first store that may be written and has its entity
    final func _home(of o: NSManagedObject) -> NSPersistentStore? { persistentStores.first { !$0.isReadOnly && $0._shelf?.entity(o.entity.name ?? "") != nil } ?? persistentStores.first { $0._shelf?.entity(o.entity.name ?? "") != nil } }
    /// Tells who wants to hear of each change of a store.
    final func _saved(by c: NSManagedObjectContext?) {
        for s in persistentStores where s._tells {
            var about: [AnyHashable: Any] = [NSStoreUUIDKey: s.identifier!]
            if let u = s.url { about[NSPersistentStoreURLKey] = u }
            if let f = s._shelf, f.tracks { about[NSPersistentHistoryTokenKey] = NSPersistentHistoryToken([s.identifier: f.lastDeed]) }
            DispatchQueue.global().async { NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: self, userInfo: about) }
        }
    }
    open func currentPersistentHistoryToken(fromStores all: [Any]?) -> NSPersistentHistoryToken? {
        let of = (all as? [NSPersistentStore] ?? persistentStores).filter { $0._shelf?.tracks ?? false }
        return of.isEmpty ? nil : NSPersistentHistoryToken(Dictionary(of.map { ($0.identifier, $0._shelf!.lastDeed) }) { $1 })
    }
    open func finishDeferredLightweightMigration() throws {}
    open func finishDeferredLightweightMigrationTask() throws {}
}

extension NSManagedObjectModel {
    /// The entity that a class of an app stands for
    public final func _entity(of t: NSManagedObject.Type) -> NSEntityDescription? {
        if let known = _byClass[ObjectIdentifier(t)] { return known }
        let found = entities.first { $0._type == t }
        if let found { _byClass[ObjectIdentifier(t)] = found }
        return found
    }
    final func _use() {
        _isUsed = true
        NSPersistentStoreCoordinator._models.removeAll { $0() == nil || $0() === self }
        NSPersistentStoreCoordinator._models.append({ [weak self] in self })
    }
}

// MARK: All of it together

open class NSPersistentStoreDescription: NSObject, NSCopying, @unchecked Sendable {
    open var type = NSSQLiteStoreType, configuration: String?, url: URL?, timeout: TimeInterval = 240
    open private(set) var options: [String: NSObject] = [NSMigratePersistentStoresAutomaticallyOption: NSNumber(value: true), NSInferMappingModelAutomaticallyOption: NSNumber(value: true)]
    open private(set) var sqlitePragmas: [String: NSObject] = [:]
    open var shouldAddStoreAsynchronously = false
    open var cloudKitContainerOptions: NSPersistentCloudKitContainerOptions?
    public init(url: URL) { self.url = url }
    public override convenience init() { self.init(url: URL(fileURLWithPath: "/dev/null")) }
    open func setOption(_ v: NSObject?, forKey k: String) { options[k] = v }
    open func setValue(_ v: NSObject?, forPragmaNamed n: String) { sqlitePragmas[n] = v }
    private func flag(_ k: String) -> Bool { (options[k] as? NSNumber)?.boolValue ?? false }
    open var isReadOnly: Bool { get { flag(NSReadOnlyPersistentStoreOption) } set { options[NSReadOnlyPersistentStoreOption] = NSNumber(value: newValue) } }
    open var shouldMigrateStoreAutomatically: Bool { get { flag(NSMigratePersistentStoresAutomaticallyOption) } set { options[NSMigratePersistentStoresAutomaticallyOption] = NSNumber(value: newValue) } }
    open var shouldInferMappingModelAutomatically: Bool { get { flag(NSInferMappingModelAutomaticallyOption) } set { options[NSInferMappingModelAutomaticallyOption] = NSNumber(value: newValue) } }
    public func copy(with zone: NSZone? = nil) -> Any { let c = NSPersistentStoreDescription(url: url ?? URL(fileURLWithPath: "/dev/null")); (c.type, c.configuration, c.url, c.timeout, c.options, c.sqlitePragmas, c.shouldAddStoreAsynchronously, c.cloudKitContainerOptions) = (type, configuration, url, timeout, options, sqlitePragmas, shouldAddStoreAsynchronously, cloudKitContainerOptions); return c }
    open override var description: String { "<NSPersistentStoreDescription: 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))> (type: \(type), url: \(url?.absoluteString ?? "(null)"))" }
}

open class NSPersistentContainer: NSObject, @unchecked Sendable {
    public final let name: String, managedObjectModel: NSManagedObjectModel, persistentStoreCoordinator: NSPersistentStoreCoordinator
    open var persistentStoreDescriptions: [NSPersistentStoreDescription]
    public final let viewContext = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
    open class func defaultDirectoryURL() -> URL {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    public convenience init(name: String) { self.init(name: name, bundle: nil) }
    public convenience init(name: String, bundle: Bundle?) {
        let found = (bundle.map { [$0] } ?? [Bundle.main] + Bundle.allBundles).lazy.compactMap { b in (b.url(forResource: name, withExtension: "momd") ?? b.url(forResource: name, withExtension: "mom")).flatMap { NSManagedObjectModel(contentsOf: $0) } }.first
        if found == nil { NSLog("CoreData: error:  Failed to load model named %@", name) }
        self.init(name: name, managedObjectModel: found ?? NSManagedObjectModel())
    }
    public init(name: String, managedObjectModel m: NSManagedObjectModel) {
        (self.name, managedObjectModel, persistentStoreCoordinator) = (name, m, NSPersistentStoreCoordinator(managedObjectModel: m))
        persistentStoreDescriptions = [NSPersistentStoreDescription(url: type(of: self).defaultDirectoryURL().appendingPathComponent("\(name).sqlite"))]
        super.init()
        viewContext.persistentStoreCoordinator = persistentStoreCoordinator
    }
    open func loadPersistentStores(completionHandler f: @escaping (NSPersistentStoreDescription, (any Error)?) -> Void) {
        for d in persistentStoreDescriptions where d.url.map({ persistentStoreCoordinator.persistentStore(for: $0) == nil || $0.path == "/dev/null" }) ?? true { _ready(d); persistentStoreCoordinator.addPersistentStore(with: d, completionHandler: f) }
    }
    func _ready(_ d: NSPersistentStoreDescription) {}
    open func newBackgroundContext() -> NSManagedObjectContext { let c = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType); c.persistentStoreCoordinator = persistentStoreCoordinator; return c }
    open func performBackgroundTask(_ f: @escaping (NSManagedObjectContext) -> Void) { let c = newBackgroundContext(); c.perform { f(c) } }
    public final func performBackgroundTask<T>(_ f: @escaping (NSManagedObjectContext) throws -> T) async rethrows -> T { let c = newBackgroundContext(); return try await c.perform { try f(c) } }
}

/// On a phone without an iCloud account it keeps everything here, and tells nobody. What needs the cloud says that it isn't there.
open class NSPersistentCloudKitContainer: NSPersistentContainer, @unchecked Sendable {
    public static let eventChangedNotification = Notification.Name("NSPersistentCloudKitContainerEventChangedNotification"), eventNotificationUserInfoKey = "event"
    public enum EventType: Int, Sendable { case setup, `import`, export }
    public struct SchemaInitializationOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let dryRun = Self(rawValue: 2), printSchema = Self(rawValue: 4) }
    open class Event: NSObject, @unchecked Sendable { public let identifier = UUID(), storeIdentifier = "", type = EventType.setup, startDate = Date(), endDate: Date? = nil, succeeded = false, error: (any Error)? = nil }
    override func _ready(_ d: NSPersistentStoreDescription) { d.setOption(NSNumber(value: true), forKey: NSPersistentHistoryTrackingKey) }
    open func initializeCloudKitSchema(options: SchemaInitializationOptions = []) throws { unready("CloudKit: initializeCloudKitSchema") }
    open func canUpdateRecord(forManagedObjectWith id: NSManagedObjectID) -> Bool { true }
    open func canDeleteRecord(forManagedObjectWith id: NSManagedObjectID) -> Bool { true }
    open func canModifyManagedObjects(in s: NSPersistentStore) -> Bool { true }
}
open class NSPersistentCloudKitContainerOptions: NSObject, @unchecked Sendable {
    public let containerIdentifier: String
    public init(containerIdentifier s: String) { containerIdentifier = s }
}

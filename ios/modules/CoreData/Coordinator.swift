import Dispatch

// Between a model and the files that keep its objects

public let NSSQLiteStoreType = "SQLite", NSBinaryStoreType = "Binary", NSInMemoryStoreType = "InMemory"
public let NSReadOnlyPersistentStoreOption = "NSReadOnlyPersistentStoreOption", NSPersistentStoreTimeoutOption = "NSPersistentStoreTimeoutOption", NSSQLitePragmasOption = "NSSQLitePragmasOption", NSSQLiteAnalyzeOption = "NSSQLiteAnalyzeOption", NSSQLiteManualVacuumOption = "NSSQLiteManualVacuumOption"
public let NSIgnorePersistentStoreVersioningOption = "NSIgnorePersistentStoreVersioningOption", NSMigratePersistentStoresAutomaticallyOption = "NSMigratePersistentStoresAutomaticallyOption", NSInferMappingModelAutomaticallyOption = "NSInferMappingModelAutomaticallyOption"
public let NSPersistentStoreFileProtectionKey = "NSPersistentStoreFileProtectionKey", NSPersistentHistoryTrackingKey = "NSPersistentHistoryTrackingKey", NSPersistentStoreRemoteChangeNotificationPostOptionKey = "NSPersistentStoreRemoteChangeNotificationOptionKey", NSBinaryStoreSecureDecodingClasses = "NSBinaryStoreSecureDecodingClasses", NSBinaryStoreInsecureDecodingCompatibilityOption = "_NSBinaryStoreInsecureDecodingCompatibilityOption", NSPersistentStoreForceDestroyOption = "NSPersistentStoreForceDestroyOption", NSPersistentStoreConnectionPoolMaxSizeKey = "NSPersistentStoreConnectionPoolMaxSize", NSPersistentStoreModelVersionChecksumKey = "NSStoreModelVersionChecksumKey", NSCoreDataCoreSpotlightExporter = "NSCoreDataCoreSpotlightExporter", NSPersistentStoreDeferredLightweightMigrationOptionKey = "NSPersistentStoreDeferredLightweightMigrationOptionKey", NSPersistentStoreStagedMigrationManagerOptionKey = "NSPersistentStoreStagedMigrationManagerOptionKey"
public let NSPersistentStoreURLKey = "storeURL", NSPersistentHistoryTokenKey = "historyToken", NSAddedPersistentStoresKey = "added", NSRemovedPersistentStoresKey = "removed", NSUUIDChangedPersistentStoresKey = "changedUUID"
extension NSNotification.Name {
    public static let NSPersistentStoreCoordinatorStoresWillChange = Self("NSPersistentStoreCoordinatorStoresWillChangeNotification"), NSPersistentStoreCoordinatorStoresDidChange = Self("NSPersistentStoreCoordinatorStoresDidChangeNotification"), NSPersistentStoreCoordinatorWillRemoveStore = Self("NSPersistentStoreCoordinatorWillRemoveStoreNotification"), NSPersistentStoreRemoteChange = Self("NSPersistentStoreRemoteChangeNotification")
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
    open var type: String { _type }
    final var _type: String
    open var isReadOnly: Bool
    /// What an app says of a file is in it after the next save that writes something, and with that.
    open var metadata: [String: Any]! {
        get { _shelf.map { _about($0) } ?? [:] }
        set {
            guard let _shelf else { return }
            let new = (newValue ?? [:]).filter { ![NSStoreTypeKey, NSStoreUUIDKey].contains($0.key) }
            if _shelf.isMemory { _shelf.metadata = new } else { _untold = new }
            if let id = newValue?[NSStoreUUIDKey] as? String, id != identifier { identifier = id }
        }
    }
    final var _untold: [String: Any]?
    final var _shelf: _Shelf?
    final let _older = _Older()
    private(set) final var _bit: UInt32 = 0
    final let _base: Int32
    /// The entities of the model by their numbers in the store
    final let _entities: [NSEntityDescription?]
    final var _isMemory: Bool { _type == NSInMemoryStoreType }
    final let _tells: Bool
    /// What the objects are called in a store of an app's own class, and whether there is such a store at all
    final var _said: _Said?
    nonisolated(unsafe) static var _hasOwn = false, _coming: String?
    public static var _isOwn: Bool { _hasOwn }

    public init(persistentStoreCoordinator root: NSPersistentStoreCoordinator?, configurationName name: String?, at url: URL, options: [AnyHashable: Any]? = nil) {
        guard let c = root, let t = NSPersistentStore._coming else { unready("a persistent store of an app's own class that no coordinator makes") }
        let s = _Shelf(file: nil, readOnly: false), all = c.managedObjectModel.entities(forConfigurationName: name) ?? []
        s.isMemory = true
        try! s.begin(all, c._marks(all))
        (persistentStoreCoordinator, _type, configurationName, self.url, self.options, _shelf, isReadOnly, _said) = (c, t, name ?? "PF_DEFAULT_CONFIGURATION_NAME", url, options, s, _isOn(options?[NSReadOnlyPersistentStoreOption]), _Said())
        _base = s.number << 12
        _entities = s.sorts.map { c.managedObjectModel.entitiesByName[$0.name] }
        _tells = false
        super.init()
        if let i = Swift.type(of: self) as? NSIncrementalStore.Type { s.identifier = "\(i.identifierForNewStore(at: url))" }
        identifier = s.identifier
    }
    // What a store of an app's own class is asked for
    open func _begins() throws {}
    open func _ids(_ all: [NSManagedObject]) throws -> [NSManagedObjectID] { [] }
    open func _hands(_ c: NSManagedObjectContext, _ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject]) throws {}
    /// Whether it is asked for each thing, and what for
    open var _asks: Bool { false }
    open func _find(_ r: NSFetchRequest<any NSFetchRequestResult>, _ c: NSManagedObjectContext) throws -> [Any] { [] }
    open func _rowNow(_ i: NSManagedObjectID, _ c: NSManagedObjectContext) -> _Row? { nil }
    open func _links(_ i: NSManagedObjectID, _ r: NSRelationshipDescription, _ c: NSManagedObjectContext) -> [NSManagedObjectID] { [] }
    open func _knows(_ i: NSManagedObjectID, _ now: Bool) {}

    init(_ c: NSPersistentStoreCoordinator, _ t: String, _ name: String?, _ u: URL?, _ o: [AnyHashable: Any]?, _ s: _Shelf, readOnly: Bool) {
        (persistentStoreCoordinator, _type, configurationName, url, options, _shelf, isReadOnly) = (c, t, name ?? "PF_DEFAULT_CONFIGURATION_NAME", u, o, s, readOnly)
        _base = s.number << 12
        _entities = s.sorts.map { c.managedObjectModel.entitiesByName[$0.name] }
        _tells = _isOn(o?[NSPersistentStoreRemoteChangeNotificationPostOptionKey])
        identifier = s.identifier
        super.init()
        if url == nil, _isMemory { url = URL(string: "memory://\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))") }
        if _isOn(o?[NSPersistentHistoryTrackingKey]) { s.tracks = true }
        _bit = s.joins(self)
    }
    final func _about(_ s: _Shelf) -> [String: Any] { Self._about(s, type, _untold) }
    /// Inside of what is Objective-C's all of it is so.
    static func _about(_ s: _Shelf, _ type: String, _ untold: [String: Any]? = nil) -> [String: Any] {
        var all = untold ?? s.metadata
        (all[NSStoreTypeKey], all[NSStoreUUIDKey]) = (type, s.identifier)
        if let h = all[NSStoreModelVersionHashesKey] as? [String: Data] { all[NSStoreModelVersionHashesKey] = NSDictionary(dictionary: h.mapValues { NSData(data: $0) }) }
        return all
    }
    open func loadMetadata() throws { _untold = nil }
    /// For one of an app's own class: where that keeps what it says of itself is its own affair.
    open class func metadataForPersistentStore(with u: URL) throws -> [String: Any] { _raise(.invalidArgumentException, "*** +metadataForPersistentStoreWithURL:error: only defined for abstract class.  Define +[\(NSStringFromClass(self)) metadataForPersistentStoreWithURL:error:]!") }
    open class func setMetadata(_ m: [String: Any]?, forPersistentStoreAt u: URL) throws { _raise(.invalidArgumentException, "*** +setMetadata:forPersistentStoreWithURL:error: only defined for abstract class.  Define +[\(NSStringFromClass(self)) setMetadata:forPersistentStoreWithURL:error:]!") }
    open class func migrationManagerClass() -> AnyClass { NSMigrationManager.self }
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
    final lazy var _lock = NSRecursiveLock()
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
            guard let c = Self.classes[type] else { throw _wrong(NSPersistentStoreInvalidTypeError, ["reason": "Unknown store type: \(type)"]) }
            let s = try own(c, type, url, options, configurationName)
            added(s)
            return s
        }
        guard let entities = managedObjectModel.entities(forConfigurationName: configurationName) else { fatalError("Unsupported feature in this configuration: the model has no configuration named '\(configurationName ?? "")'") }
        let s = try open(type, url, options, entities, configurationName)
        added(s)
        return s
    }
    private func added(_ s: NSPersistentStore) {
        persistentStores.append(s)
        s.didAdd(to: self)
        NotificationCenter.default.post(name: .NSPersistentStoreCoordinatorStoresDidChange, object: self, userInfo: [NSAddedPersistentStoresKey: [s]])
    }
    private func store(_ type: String, _ name: String?, _ u: URL?, _ o: [AnyHashable: Any]?, _ s: _Shelf, readOnly r: Bool) -> NSPersistentStore {
        switch type {
        case NSInMemoryStoreType: NSMemoryObjectStore(self, type, name, u, o, s, readOnly: r)
        case NSBinaryStoreType: NSBinaryObjectStore(self, type, name, u, o, s, readOnly: r)
        default: NSSQLCore(self, type, name, u, o, s, readOnly: r)
        }
    }
    /// One of an app's own class says itself what it is, and what its objects are after.
    private func own(_ c: NSPersistentStore.Type, _ type: String, _ url: URL?, _ options: [AnyHashable: Any]?, _ name: String?) throws -> NSPersistentStore {
        guard let url else { throw _wrong(NSPersistentStoreOpenError, ["reason": "No URL was given for the store"]) }
        guard c is NSAtomicStore.Type || c is NSIncrementalStore.Type else { unready("a persistent store that is neither an NSAtomicStore nor an NSIncrementalStore: \(type)") }
        (NSPersistentStore._hasOwn, NSPersistentStore._coming) = (true, type)
        let s = c.init(persistentStoreCoordinator: self, configurationName: name, at: url, options: options)
        // Who is made while it loads is called by its name already.
        func named() { if let id = s.metadata?[NSStoreUUIDKey] as? String, id != s.identifier { s.identifier = id } }
        named()
        try s._begins()
        named()
        let about = s.metadata ?? [:]
        if let there = about[NSStoreModelVersionHashesKey] as? [String: Data], !_isOn(options?[NSIgnorePersistentStoreVersioningOption]), let all = managedObjectModel.entities(forConfigurationName: name), there != Dictionary(all.map { ($0.name ?? "", $0.versionHash) }) { $1 } {
            if _isOn(options?[NSMigratePersistentStoresAutomaticallyOption]) { unready("taking a persistent store of an app's own class to another model") }
            throw _wrong(NSPersistentStoreIncompatibleVersionHashError, ["reason": "The model used to open the store is incompatible with the one used to create the store", "metadata": about])
        }
        return s
    }
    final func _marks(_ entities: [NSEntityDescription]) -> [String: Any] {
        let hashes = Dictionary(entities.map { ($0.name ?? "", $0.versionHash) }) { $1 }
        return [NSStoreModelVersionHashesKey: hashes, NSStoreModelVersionIdentifiersKey: managedObjectModel.versionIdentifiers.compactMap { $0.base as? String }].merging(_Migration.marks(managedObjectModel, hashes)) { $1 }
    }
    private func open(_ type: String, _ url: URL?, _ options: [AnyHashable: Any]?, _ entities: [NSEntityDescription], _ name: String?) throws -> NSPersistentStore {
        let about = _marks(entities), hashes = about[NSStoreModelVersionHashesKey] as! [String: Data]
        // Apple's too keeps nothing at /dev/null.
        guard type != NSInMemoryStoreType, let url, url.path != "/dev/null" else {
            if type != NSInMemoryStoreType, url == nil { throw _wrong(NSPersistentStoreOpenError, ["reason": "No URL was given for the store"]) }
            let s = _Shelf(file: nil, readOnly: false)
            s.isMemory = type == NSInMemoryStoreType
            try s.begin(entities, about)
            return store(type, name, url, options, s, readOnly: false)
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
            if e.code == .ENOENT, readOnly { throw failed(NSFileReadNoSuchFileError, "the store doesn't exist") }
            throw failed(e.code == .ENOENT || e.code == .EACCES || e.code == .EROFS ? 512 : 256, "Failed to create file; code = \(e.code.rawValue)")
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
                return store(type, name, url, options, new, readOnly: readOnly)
            }
        }
        return store(type, name, url, options, shelf, readOnly: readOnly)
    }
    open func addPersistentStore(with d: NSPersistentStoreDescription, completionHandler: @escaping (NSPersistentStoreDescription, (any Error)?) -> Void) {
        func run() -> (any Error)? { do { try addPersistentStore(ofType: d.type, configurationName: d.configuration, at: d.url, options: d.options); return nil } catch { return error } }
        if d.shouldAddStoreAsynchronously { DispatchQueue.global().async { completionHandler(d, run()) } } else { completionHandler(d, run()) }
    }
    open func remove(_ s: NSPersistentStore) throws {
        guard let i = persistentStores.firstIndex(where: { $0 === s }) else { throw _wrong(NSCoreDataError, ["reason": "The store isn't one of this coordinator: \(s)"]) }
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
    nonisolated(unsafe) private static var classes: [String: NSPersistentStore.Type] = [:]
    open class var registeredStoreTypes: [String: NSValue] { classes.merging([NSSQLiteStoreType: NSSQLCore.self, NSBinaryStoreType: NSBinaryObjectStore.self, NSInMemoryStoreType: NSMemoryObjectStore.self] as [String: NSPersistentStore.Type]) { $1 }.mapValues { NSValue(nonretainedObject: $0) } }
    public final class func registerStoreClass(_ c: AnyClass?, type: NSPersistentStore.StoreType) { registerStoreClass(c, forStoreType: type.rawValue) }
    open class func registerStoreClass(_ c: AnyClass?, forStoreType t: String) {
        guard let c else { classes[t] = nil; return }
        guard let kind = c as? NSPersistentStore.Type else { _raise(.invalidArgumentException, "\(NSStringFromClass(c)) isn't a class of persistent stores") }
        classes[t] = kind
    }
    public final class func metadataForPersistentStore(type: NSPersistentStore.StoreType, at url: URL, options: [AnyHashable: Any]? = nil) throws -> [String: Any] { try metadataForPersistentStore(ofType: type.rawValue, at: url, options: options) }
    open class func metadataForPersistentStore(ofType type: String, at url: URL, options: [AnyHashable: Any]? = nil) throws -> [String: Any] {
        if let c = classes[type] { return try c.metadataForPersistentStore(with: url) }
        let path = url.standardizedFileURL.path
        guard FileManager.default.fileExists(atPath: path) else { throw _wrong(NSFileReadNoSuchFileError, [NSFilePathErrorKey: path]) }
        guard let s = try? _Shelf.at(path, readOnly: true) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: path, NSSQLiteErrorDomain: 26]) }
        return NSPersistentStore._about(s, type)
    }
    open class func setMetadata(_ m: [String: Any]?, forPersistentStoreOfType type: String, at url: URL, options: [AnyHashable: Any]? = nil) throws {
        if let c = classes[type] { return try c.setMetadata(m, forPersistentStoreAt: url) }
        guard let s = try _Shelf.at(url.standardizedFileURL.path, readOnly: false) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: url.path]) }
        s.metadata = (m ?? [:]).filter { ![NSStoreTypeKey, NSStoreUUIDKey].contains($0.key) }
        try s.writeMeta()
    }
    public final class func setMetadata(_ m: [String: Any]?, type: NSPersistentStore.StoreType, at url: URL, options: [AnyHashable: Any]? = nil) throws { try setMetadata(m, forPersistentStoreOfType: type.rawValue, at: url, options: options) }
    @discardableResult public final func migratePersistentStore(_ s: NSPersistentStore, to url: URL, options: [AnyHashable: Any]? = nil, type: NSPersistentStore.StoreType) throws -> NSPersistentStore { try migratePersistentStore(s, to: url, options: options, withType: type.rawValue) }
    @discardableResult open func migratePersistentStore(_ s: NSPersistentStore, to url: URL, options: [AnyHashable: Any]? = nil, withType type: String) throws -> NSPersistentStore {
        guard let old = s._shelf else { throw _wrong(NSPersistentStoreOperationError, [:]) }
        if s._asks || Self.classes[type] != nil { unready("moving what there is out of or into a persistent store of an app's own class") }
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
        for s in persistentStores where s.url?.standardizedFileURL.path == path && path != "/dev/null" { try remove(s) }
        _Shelf.forget(path)
        // The files stay where they are, with nothing in them, and there is one even if there was none.
        if type != NSInMemoryStoreType, path != "/dev/null" { for end in [""] + _Shelf.besides where end.isEmpty || FileManager.default.fileExists(atPath: path + end) { try Data().write(to: URL(fileURLWithPath: path + end)) } }
    }
    public final func replacePersistentStore(at to: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom from: URL, sourceOptions: [AnyHashable: Any]? = nil, type: NSPersistentStore.StoreType) throws { try replacePersistentStore(at: to, destinationOptions: destinationOptions, withPersistentStoreFrom: from, sourceOptions: sourceOptions, ofType: type.rawValue) }
    open func replacePersistentStore(at to: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom from: URL, sourceOptions: [AnyHashable: Any]? = nil, ofType type: String) throws {
        guard let s = try _Shelf.at(from.standardizedFileURL.path, readOnly: true) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: from.path]) }
        _Shelf.forget(to.standardizedFileURL.path)
        try s.written(to: to.standardizedFileURL.path)
    }

    // MARK: Names of objects

    open func managedObjectID(forURIRepresentation u: URL) -> NSManagedObjectID? {
        guard u.scheme == "x-coredata", let host = u.host, let s = persistentStores.first(where: { $0.identifier == host }), let shelf = s._shelf, u.pathComponents.count == 3 else { return nil }
        if s._said != nil { let t = String(u.pathComponents[2].dropFirst()); return shelf.entity(u.pathComponents[1]).flatMap { s._entities[Int($0)] }.map { s._id($0, Int64(t).map { NSNumber(value: $0) } ?? t) } }
        guard let pk = Int64(u.pathComponents[2].dropFirst()), let n = shelf.entity(u.pathComponents[1]), let e = s._entities[Int(n)] else { return nil }
        return NSManagedObjectID(e, s, _Key(table: s._base + shelf.sorts[Int(n)].root, pk: pk))
    }
    open func managedObjectID(for s: String) -> NSManagedObjectID? { URL(string: s).flatMap { managedObjectID(forURIRepresentation: $0) } }
    final func _identify(_ k: _Key) -> NSManagedObjectID? {
        guard let s = persistentStores.first(where: { $0._base == k.table & ~4095 }) else { return nil }
        if let x = s._said?.all[k], let e = s._entities[Int(x.entity)] { return NSManagedObjectID(e, s, k) }
        guard let r = s._shelf?.row(k.table & 4095, k.pk), let e = s._entities[Int(r.entity)] else { return nil }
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
    /// Hands a request to each store: what they find is together in one list, and what an app's own stores make of a request of its own is a list each.
    open func execute(_ r: NSPersistentStoreRequest, with c: NSManagedObjectContext) throws -> Any {
        if let f = r as? NSFetchRequest<any NSFetchRequestResult> { return try c._fetch(f) }
        if r is NSSaveChangesRequest { try c.save(); return [Any]() }
        let own = persistentStores.compactMap { $0 as? NSIncrementalStore }
        return own.isEmpty ? try c.execute(r) : try own.map { try $0.execute(r, with: c) }
    }
    /// The model that a store was made with, which lies in it
    open class func cachedModelForPersistentStore(at u: URL, options: [AnyHashable: Any]? = nil) throws -> NSManagedObjectModel {
        guard let s = try? _Shelf.at(u.standardizedFileURL.path, readOnly: true) else { throw _wrong(NSFileReadCorruptFileError, [NSFilePathErrorKey: u.path, NSSQLiteErrorDomain: 26]) }
        return Written.model(s.model)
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
    @_foreign("NSPersistentCloudKitContainerEventType") public enum EventType: Int, Sendable { case setup, `import`, export }
    public typealias SchemaInitializationOptions = NSPersistentCloudKitContainerSchemaInitializationOptions
    open class Event: NSObject, NSCopying, @unchecked Sendable { open func copy(with zone: NSZone? = nil) -> Any { self }; public let identifier = UUID(), storeIdentifier = "", type = EventType.setup, startDate = Date(), endDate: Date? = nil, succeeded = false, error: (any Error)? = nil }
    override func _ready(_ d: NSPersistentStoreDescription) { d.setOption(NSNumber(value: true), forKey: NSPersistentHistoryTrackingKey) }
    open func initializeCloudKitSchema(options: SchemaInitializationOptions = []) throws { unready("CloudKit: initializeCloudKitSchema") }
    open func canUpdateRecord(forManagedObjectWith id: NSManagedObjectID) -> Bool { true }
    open func canDeleteRecord(forManagedObjectWith id: NSManagedObjectID) -> Bool { true }
    open func canModifyManagedObjects(in s: NSPersistentStore) -> Bool { true }
}
open class NSPersistentCloudKitContainerOptions: NSObject, @unchecked Sendable {
    public let containerIdentifier: String
    /// A `CKDatabase.Scope`, which who imports CloudKit sees
    public final var _scope = 2
    public init(containerIdentifier s: String) { containerIdentifier = s }
}
@_foreign public struct NSPersistentCloudKitContainerSchemaInitializationOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let dryRun = Self(rawValue: 2), printSchema = Self(rawValue: 4) }
/// What was set up, brought in and sent out. Without an account nothing ever is.
open class NSPersistentCloudKitContainerEventRequest: NSPersistentStoreRequest, @unchecked Sendable {
    open var resultType = NSPersistentCloudKitContainerEventResult.ResultType.events
    private static let entity: NSEntityDescription = { let e = NSEntityDescription(); e.name = "Event"; e.properties = [("identifier", .UUIDAttributeType), ("storeIdentifier", .stringAttributeType), ("type", .integer64AttributeType), ("startDate", .dateAttributeType), ("endDate", .dateAttributeType), ("succeeded", .booleanAttributeType)].map { n, t in let a = NSAttributeDescription(); (a.name, a.attributeType) = (n, t as NSAttributeType); return a }; return e }()
    public required override init() { super.init() }
    open class func fetchEvents(after d: Date) -> Self { self.init() }
    open class func fetchEvents(after e: NSPersistentCloudKitContainer.Event?) -> Self { self.init() }
    open class func fetchEvents(matchingFetch r: NSFetchRequest<any NSFetchRequestResult>) -> Self { self.init() }
    open class func fetchForEvents() -> NSFetchRequest<any NSFetchRequestResult> { let r = NSFetchRequest<any NSFetchRequestResult>(entityName: "Event"); r.entity = entity; return r }
}
open class NSPersistentCloudKitContainerEventResult: NSPersistentStoreResult, @unchecked Sendable {
    @_foreign("NSPersistentCloudKitContainerEventResultType") public enum ResultType: Int, Sendable { case events = 0, countEvents }
    public let result: Any?, resultType: ResultType
    init(_ t: ResultType) { (result, resultType) = (t == .countEvents ? NSNumber(value: 0) : [NSPersistentCloudKitContainer.Event](), t) }
}

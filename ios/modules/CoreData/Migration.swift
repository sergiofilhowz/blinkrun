// A store that was made for another model becomes one of this model. What became of each entity and property is told by their names,
// and by what they were called before.

open class NSManagedObjectModelReference: NSObject, @unchecked Sendable {
    public let resolvedModel: NSManagedObjectModel, versionChecksum: String
    public init(model: NSManagedObjectModel, versionChecksum: String) { (resolvedModel, self.versionChecksum) = (model, versionChecksum) }
    public convenience init(name: String, in b: Bundle?, versionChecksum s: String) { self.init(model: NSManagedObjectModel._models(in: [b ?? .main], versions: true).first { $0.versionIdentifiers.contains(name) } ?? NSManagedObjectModel(), versionChecksum: s) }
    /// The one of a bundle that has just these entities
    public convenience init(entityVersionHashes h: [AnyHashable: Any], in b: Bundle?, versionChecksum s: String) { self.init(model: NSManagedObjectModel._models(in: [b ?? .main], versions: true).first { m in let own = m.entityVersionHashesByName; return own.count == h.count && own.allSatisfy { h[$0.key] as? Data == $0.value } } ?? NSManagedObjectModel(), versionChecksum: s) }
    public convenience init(fileURL u: URL, versionChecksum s: String) { self.init(model: NSManagedObjectModel(contentsOf: u) ?? NSManagedObjectModel(), versionChecksum: s) }
}
open class NSMigrationStage: NSObject, @unchecked Sendable { open var label: String? }
open class NSLightweightMigrationStage: NSMigrationStage, @unchecked Sendable {
    public let versionChecksums: [String]
    public init(_ all: [String]) { versionChecksums = all }
}
open class NSCustomMigrationStage: NSMigrationStage, @unchecked Sendable {
    public let currentModel: NSManagedObjectModelReference, nextModel: NSManagedObjectModelReference
    open var willMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)?, didMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)?
    public init(migratingFrom a: NSManagedObjectModelReference, to b: NSManagedObjectModelReference) { (currentModel, nextModel) = (a, b) }
}
open class NSStagedMigrationManager: NSObject, @unchecked Sendable {
    public let stages: [NSMigrationStage]
    open internal(set) var container: NSPersistentContainer?
    public init(_ all: [NSMigrationStage]) { stages = all }
}

public enum _Migration {
    /// For each entity of the new model the one it was, and where each of its properties was
    struct Was { let entity: NSEntityDescription, old: NSEntityDescription?, from: [Int?] }

    static func about(_ m: NSManagedObjectModel) -> [String: Any] { [NSStoreModelVersionHashesKey: m.entityVersionHashesByName, NSStoreModelVersionIdentifiersKey: m.versionIdentifiers.compactMap { $0.base as? String }].merging(marks(m, m.entityVersionHashesByName)) { $1 } }
    /// What else a store says of who made it. How Apple's count the digest isn't known: ours is another one.
    static func marks(_ m: NSManagedObjectModel, _ hashes: [String: Data]) -> [String: Any] {
        let all = hashes.sorted { $0.key < $1.key }.reduce(into: Data()) { $0 += $1.key.utf8; $0 += $1.value }
        return ["NSPersistenceFrameworkVersion": 1634, "NSPersistenceMaximumFrameworkVersion": 1634, "NSStoreModelVersionChecksumKey": m.versionChecksum, "NSStoreModelVersionHashesDigest": Data(_digest(5, [UInt8](all))).base64EncodedString(), "NSStoreModelVersionHashesVersion": 3, "_NSAutoVacuumLevel": "2"]
    }
    private static func failed(_ why: String, _ a: NSManagedObjectModel, _ b: [NSEntityDescription], by cause: NSError? = nil) -> NSError {
        var info: [String: Any] = ["reason": why, "sourceModel": a]
        info[NSUnderlyingErrorKey] = cause
        if let b = b.first?.managedObjectModel { info["destinationModel"] = b }
        return _wrong(NSMigrationMissingMappingModelError, info)
    }
    /// `path`: of the file that is to be taken along, which an error names
    static func plan(_ a: NSManagedObjectModel, _ b: [NSEntityDescription], at path: String? = nil) throws -> [Was] {
        try b.map { e in
            // Both say who they are: by what they were called before, if that is said, and else by their names.
            let old = a.entities.first { $0.renamingIdentifier == e.renamingIdentifier }
            let from = try e._all.map { p -> Int? in
                guard let old else { return nil }
                guard let was = old._all.first(where: { $0.renamingIdentifier == p.renamingIdentifier }), !was.isTransient, !p.isTransient else {
                    if let d = p as? NSAttributeDescription, !p.isOptional, !p.isTransient, d._first.isNone {
                        let why = "Validation error missing attribute values on mandatory destination attribute"
                        var info: [String: Any] = ["reason": "Cannot migrate store in-place: \(why)", NSUnderlyingErrorKey: _wrong(NSMigrationError, ["reason": why, "entity": e.name ?? "", "attribute": p.name])]
                        if let path { (info["sourceURL"], info["destinationURL"]) = (URL(fileURLWithPath: path), URL(fileURLWithPath: path)) }
                        throw _wrong(NSMigrationError, info)
                    }
                    return nil
                }
                if let x = was as? NSAttributeDescription, let y = p as? NSAttributeDescription, x.attributeType != y.attributeType {
                    throw failed("Can't find or automatically infer mapping model for migration", a, b, by: _wrong(NSInferredMappingModelError, ["entity": e.name ?? "", "property": p.name, "reason": "Source and destination attribute types are incompatible"]))
                }
                if was is NSAttributeDescription != (p is NSAttributeDescription) { throw failed("Can't find or automatically infer mapping model for migration", a, b) }
                if let x = was as? NSRelationshipDescription, let y = p as? NSRelationshipDescription, x.isToMany, !y.isToMany { throw failed("Can't find or automatically infer mapping model for migration", a, b) }
                return was._at
            }
            return Was(entity: e, old: old, from: from)
        }
    }
    /// The same rows in a new file, which takes the place of this name when it is whole
    static func made(_ old: _Shelf, _ path: String, _ entities: [NSEntityDescription], _ about: [String: Any]) throws -> _Shelf {
        let a = Written.model(old.model), plan = try plan(a, entities, at: path), aside = path + ".new"
        try? FileManager.default.removeItem(atPath: aside)
        let new = _Shelf(file: try _File(aside, new: true, readOnly: false), readOnly: false)
        new.identifier = old.identifier
        try new.begin(entities, old.metadata.merging(about) { $1 })
        var to: [Int32: (Int32, Was)] = [:]
        for w in plan { if let o = w.old, let n = old.entity(o.name ?? ""), let m = new.entity(w.entity.name ?? "") { to[n] = (m, w) } }
        func moved(_ l: _Link) -> _Link? { to[l.entity].map { _Link(entity: $0.0, pk: l.pk) } }
        var acts: [_Act] = []
        for t in old.tables {
            t.each { r in
                guard let (n, w) = to[r.entity] else { return }
                let values = w.entity._all.enumerated().map { i, p -> _Kept in
                    guard let d = p as? NSRelationshipDescription else {
                        if let at = w.from[i] { let v = r.values[at]; if !v.isNone || p.isOptional { return v } }
                        let first = (p as? NSAttributeDescription)?._first ?? .none
                        if p.isTransient { return .none }
                        if case .any(let x) = first, let d = p as? NSAttributeDescription { return _Turning.out(x, d) }
                        return first
                    }
                    guard let at = w.from[i] else { return .none }
                    var there: [_Link] = []
                    switch r.values[at] {
                    case .link(let l): there = [l]
                    case .links(let all): there = all
                    default: if let m = old.sorts[Int(r.entity)].many.first(where: { $0.place == at }) { there = old.back(m, to: r.pk) }
                    }
                    let now = there.compactMap(moved)
                    return now.isEmpty || d._isDerived ? .none : d.isToMany ? .links(now) : .link(now[0])
                }
                acts.append(_Act(kind: .insert, entity: n, pk: r.pk, row: _Row(n, r.pk, r.version, values)))
            }
        }
        for (n, s) in new.sorts.enumerated() {
            for (k, places) in s.unique.enumerated() {
                var seen = Set<[_Kept]>()
                for a in acts where Int(a.entity) == n { let v = places.map { a.row!.values[$0] }; if !v.contains(where: \.isNone), !seen.insert(v).inserted { _ = k; try? FileManager.default.removeItem(atPath: aside); throw _wrong(NSMigrationConstraintViolationError, ["reason": "Constraint violation during attempted migration"]) } }
            }
        }
        try new.commit(acts, author: nil, context: nil)
        guard rename(aside, path) == 0 else { throw POSIXError(.EIO) }
        _Shelf.forget(path)
        return try _Shelf.at(path, readOnly: false)!
    }
    /// By a mapping that the app has, into a file beside it, which takes its place in the end
    static func mapped(_ old: _Shelf, _ path: String, _ m: NSManagedObjectModel, _ by: NSMappingModel) throws -> _Shelf {
        let aside = path + ".new"
        func clean() { _Shelf.forget(aside); for end in [""] + _Shelf.besides { try? FileManager.default.removeItem(atPath: aside + end) } }
        clean()
        defer { clean() }
        try NSMigrationManager(sourceModel: Written.model(old.model), destinationModel: m).migrateStore(from: URL(fileURLWithPath: path), sourceType: NSSQLiteStoreType, with: by, toDestinationURL: URL(fileURLWithPath: aside), destinationType: NSSQLiteStoreType)
        guard let new = try _Shelf.at(aside, readOnly: false) else { throw _wrong(NSMigrationManagerDestinationStoreError, [:]) }
        new.identifier = old.identifier
        new.metadata = old.metadata.merging(new.metadata) { $1 }
        try new.writeMeta()
        guard rename(aside, path) == 0 else { throw POSIXError(.EIO) }
        _Shelf.forget(path)
        return try _Shelf.at(path, readOnly: false)!
    }
    static func run(_ old: _Shelf, _ path: String, _ m: NSManagedObjectModel, _ entities: [NSEntityDescription], _ about: [String: Any], _ options: [AnyHashable: Any]) throws -> _Shelf {
        var old = old
        if let staged = options[NSPersistentStoreStagedMigrationManagerOptionKey] as? NSStagedMigrationManager {
            for case let s as NSCustomMigrationStage in staged.stages {
                let hashes = old.metadata[NSStoreModelVersionHashesKey] as? [String: Data] ?? [:]
                let (a, b) = (s.currentModel.resolvedModel, s.nextModel.resolvedModel)
                // Simple steps before it are made on the way.
                if hashes == b.entityVersionHashesByName { continue }
                if hashes != a.entityVersionHashesByName { guard (try? plan(Written.model(old.model), a.entities)) != nil, staged.stages.contains(where: { $0 is NSLightweightMigrationStage }) else { continue }; old = try made(old, path, a.entities, Self.about(a)) }
                func at(_ m: NSManagedObjectModel, _ f: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)?) throws {
                    guard let f else { return }
                    let c = NSPersistentContainer(name: "migration", managedObjectModel: m)
                    c.persistentStoreDescriptions = [NSPersistentStoreDescription(url: URL(fileURLWithPath: path))]
                    var wrong: (any Error)?
                    c.loadPersistentStores { wrong = $1 }
                    if let wrong { throw wrong }
                    staged.container = c
                    defer { staged.container = nil }
                    try f(staged, s)
                }
                try at(a, s.willMigrateHandler)
                old = try made(try _Shelf.at(path, readOnly: false)!, path, b.entities, Self.about(b))
                try at(b, s.didMigrateHandler)
                old = try _Shelf.at(path, readOnly: false)!
            }
            if old.metadata[NSStoreModelVersionHashesKey] as? [String: Data] == about[NSStoreModelVersionHashesKey] as? [String: Data] { return old }
        } else if let found = NSMappingModel(from: Bundle.allBundles + Bundle.allFrameworks, forSourceModel: Written.model(old.model), destinationModel: m) {
            return try mapped(old, path, m, found)
        } else if !_isOn(options[NSInferMappingModelAutomaticallyOption]) {
            throw failed("Can't find mapping model for migration", Written.model(old.model), entities)
        }
        return try made(old, path, entities, about)
    }
}

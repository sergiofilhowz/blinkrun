// Migration by a mapping: what each entity becomes is said by expressions, and by policies of an app's own. Both stores are open for
// it, and all goes three times over the mappings: new objects are made, then they are joined, then looked at.

public let NSMigrationManagerKey = "manager", NSMigrationSourceObjectKey = "source", NSMigrationDestinationObjectKey = "destination"
public let NSMigrationEntityMappingKey = "entityMapping", NSMigrationPropertyMappingKey = "propertyMapping", NSMigrationEntityPolicyKey = "entityPolicy"

@_foreign public enum NSEntityMappingType: UInt, Sendable { case undefinedEntityMappingType = 0, customEntityMappingType, addEntityMappingType, removeEntityMappingType, copyEntityMappingType, transformEntityMappingType }
open class NSPropertyMapping: NSObject, @unchecked Sendable { open var name: String?, valueExpression: NSExpression?, userInfo: [AnyHashable: Any]?
    open override var description: String { "(NSPropertyMapping), name \(name ?? "(null)"), valueExpression \(_or(valueExpression)), userInfo \(_or(userInfo.map { $0 as NSDictionary }))" }
}
private func _or(_ x: Any?) -> String { x.map { "\($0)" } ?? "(null)" }
open class NSEntityMapping: NSObject, @unchecked Sendable {
    /// Without one it is called by what it makes of what.
    open var name: String! { get { said ?? "\(sourceEntityName ?? "(null)")->\(destinationEntityName ?? "(null)")" } set { said = newValue } }
    private final var said: String?
    open var mappingType = NSEntityMappingType.undefinedEntityMappingType, sourceEntityName: String?, sourceEntityVersionHash: Data?, destinationEntityName: String?, destinationEntityVersionHash: Data?
    open var attributeMappings: [NSPropertyMapping]?, relationshipMappings: [NSPropertyMapping]?, sourceExpression: NSExpression?, userInfo: [AnyHashable: Any]?, entityMigrationPolicyClassName: String?

    open override var description: String { "(NSEntityMapping), name \(name!), mappingType \(mappingType.rawValue), sourceEntityName \(_or(sourceEntityName)), sourceEntityVersionHash \(_or(sourceEntityVersionHash.map { $0 as NSData })), destinationEntityName \(_or(destinationEntityName)), destinationEntityVersionHash \(_or(destinationEntityVersionHash.map { $0 as NSData })), attributeMappings \((attributeMappings ?? []) as NSArray), relationshipMappings \((relationshipMappings ?? []) as NSArray), sourceExpression \(_or(sourceExpression)), entityMigrationPolicyClassName \(_or(entityMigrationPolicyClassName)), userInfo \(_or(userInfo.map { $0 as NSDictionary }))" }

    /// What a mapping asks for its objects when nobody says it
    static func fetching(_ entity: String) -> NSExpression { NSExpression(format: "FETCH(FUNCTION($manager, \"fetchRequestForSourceEntityNamed:predicateString:\", \"\(entity)\", \"TRUEPREDICATE\"), FUNCTION($manager, \"sourceContext\"), NO)") }
}

open class NSEntityMigrationPolicy: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    open func begin(_ m: NSEntityMapping, with manager: NSMigrationManager) throws {}
    open func createDestinationInstances(forSource s: NSManagedObject, in m: NSEntityMapping, manager: NSMigrationManager) throws {
        // Apple's too says only that it can't, and not why: who wants something removed asks for none of it.
        guard let name = m.destinationEntityName else { throw _convertNSErrorToError(nil) }
        let new = NSEntityDescription.insertNewObject(forEntityName: name, into: manager.destinationContext)
        manager.associate(sourceInstance: s, withDestinationInstance: new, for: m)
        for p in m.attributeMappings ?? [] {
            guard let name = p.name, let e = p.valueExpression else { continue }
            new.setValue(e._value(s, manager._names(m, self, p, s, new)), forKey: name)
        }
    }
    open func endInstanceCreation(forMapping m: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func createRelationships(forDestination d: NSManagedObject, in m: NSEntityMapping, manager: NSMigrationManager) throws {
        let s = manager.sourceInstances(forEntityMappingName: m.name ?? "", destinationInstances: [d]).first
        for p in m.relationshipMappings ?? [] {
            guard let name = p.name, let e = p.valueExpression, let r = d.entity.relationshipsByName[name] else { continue }
            let found = NSMigrationManager._objects(e._value(s, manager._names(m, self, p, s, d)))
            d.setValue(!r.isToMany ? found.first : r.isOrdered ? NSOrderedSet(array: found) : NSSet(array: found), forKey: name)
        }
    }
    open func endRelationshipCreation(forMapping m: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func performCustomValidation(forMapping m: NSEntityMapping, manager: NSMigrationManager) throws {}
    open func end(_ m: NSEntityMapping, manager: NSMigrationManager) throws {}
}

open class NSMappingModel: NSObject, @unchecked Sendable {
    /// Made from both models alone and as it was made, it says nothing that the rows can't be taken along by.
    final var _isPlain = false
    open var entityMappings: [NSEntityMapping]! = [] { didSet { _isPlain = false } }
    public override init() { super.init() }
    open override var description: String { "(NSMappingModel), entityMappings \(entityMappings as NSArray)" }
    open var entityMappingsByName: [String: NSEntityMapping] { Dictionary(entityMappings.map { ($0.name ?? "", $0) }) { $1 } }
    public init?(contentsOf u: URL?) {
        super.init()
        guard let u, let data = try? Data(contentsOf: u) else { return nil }
        let r = MappingReader(), p = XMLParser(data: data)
        p.delegate = r
        guard p.parse(), r.isMapping else { return nil }
        entityMappings = r.mappings(u)
    }
    public convenience init?(from bundles: [Bundle]?, forSourceModel a: NSManagedObjectModel?, destinationModel b: NSManagedObjectModel?) {
        guard let a, let b else { return nil }
        for u in (bundles ?? [.main]).flatMap({ $0.urls(forResourcesWithExtension: "cdm", subdirectory: nil) ?? [] }).sorted(by: { $0.path < $1.path }) {
            self.init(contentsOf: u)
            if _fits(a, b) { return }
        }
        return nil
    }
    /// Whether each entity that it speaks of is the one that it was made for
    private func _fits(_ a: NSManagedObjectModel, _ b: NSManagedObjectModel) -> Bool {
        entityMappings.allSatisfy { m in
            func same(_ name: String?, _ hash: Data?, _ m: NSManagedObjectModel) -> Bool { name.map { n in m.entitiesByName[n].map { hash == nil || $0.versionHash == hash } ?? false } ?? true }
            return same(m.sourceEntityName, m.sourceEntityVersionHash, a) && same(m.destinationEntityName, m.destinationEntityVersionHash, b)
        } && Set(entityMappings.compactMap(\.sourceEntityName)) == Set(a.entities.filter { !$0.isAbstract }.compactMap(\.name))
    }
    open class func inferredMappingModel(forSourceModel a: NSManagedObjectModel, destinationModel b: NSManagedObjectModel) throws -> NSMappingModel {
        let plan = try _Migration.plan(a, b.entities), all = NSMappingModel()
        all.entityMappings = plan.map { w in
            let m = NSEntityMapping(), same = w.old?.versionHash == w.entity.versionHash
            (m.sourceEntityName, m.sourceEntityVersionHash, m.destinationEntityName, m.destinationEntityVersionHash) = (w.old?.name, w.old?.versionHash, w.entity.name, w.entity.versionHash)
            m.mappingType = w.old == nil ? .addEntityMappingType : same ? .copyEntityMappingType : .transformEntityMappingType
            m.name = w.old.map { "IEM_\(same ? "Copy" : "Transform")_\($0.name ?? "")" } ?? "IEM_Add_\(w.entity.name ?? "")"
            func each(_ relationships: Bool) -> [NSPropertyMapping] {
                zip(w.entity._all, w.from).compactMap { p, from in
                    guard p is NSRelationshipDescription == relationships, !p.isTransient, !(p is NSFetchedPropertyDescription) else { return nil }
                    let o = NSPropertyMapping()
                    o.name = p.name
                    guard let was = from.map({ w.old!._all[$0].name }) else { return o }
                    o.valueExpression = NSExpression(format: relationships ? "FUNCTION($manager, \"destinationInstancesForSourceRelationshipNamed:sourceInstances:\", %@, FUNCTION($source, \"valueForKey:\", %@))" : "FUNCTION($source, \"valueForKey:\", %@)", argumentArray: relationships ? [was, was] : [was])
                    return o
                }
            }
            (m.attributeMappings, m.relationshipMappings) = (each(false), each(true))
            m.sourceExpression = w.old?.name.map(NSEntityMapping.fetching)
            return m
        }.sorted { $0.destinationEntityName ?? "" < $1.destinationEntityName ?? "" } + a.entities.filter { e in !plan.contains { $0.old === e } }.map { e in
            let m = NSEntityMapping()
            (m.name, m.mappingType, m.sourceEntityName, m.sourceEntityVersionHash) = ("IEM_Remove_\(e.name ?? "")", .removeEntityMappingType, e.name, e.versionHash)
            return m
        }
        all._isPlain = true
        return all
    }
}

open class NSMigrationManager: NSObject, @unchecked Sendable {
    public let sourceModel: NSManagedObjectModel, destinationModel: NSManagedObjectModel
    open var usesStoreSpecificMigrationManager = true, userInfo: [AnyHashable: Any]?
    open private(set) var mappingModel: NSMappingModel!, migrationProgress: Float = 0
    /// Both are there while a store is migrated, and so is the mapping that it is at.
    private var _source: NSManagedObjectContext?, _destination: NSManagedObjectContext?, _current: NSEntityMapping?, _stopped: (any Error)?
    private var _made: [ObjectIdentifier: _Made] = [:]
    private struct _Made { var pairs: [(NSManagedObject, NSManagedObject)] = [], from: [ObjectIdentifier: [Int]] = [:], to: [ObjectIdentifier: [Int]] = [:] }

    public init(sourceModel a: NSManagedObjectModel, destinationModel b: NSManagedObjectModel) { (sourceModel, destinationModel) = (a, b) }
    open var sourceContext: NSManagedObjectContext { _source ?? NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType) }
    open var destinationContext: NSManagedObjectContext { _destination ?? NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType) }
    open var currentEntityMapping: NSEntityMapping { _current ?? NSEntityMapping() }
    open func sourceEntity(for m: NSEntityMapping) -> NSEntityDescription? { m.sourceEntityName.flatMap { _source?.persistentStoreCoordinator?.managedObjectModel.entitiesByName[$0] ?? sourceModel.entitiesByName[$0] } }
    open func destinationEntity(for m: NSEntityMapping) -> NSEntityDescription? { m.destinationEntityName.flatMap { _destination?.persistentStoreCoordinator?.managedObjectModel.entitiesByName[$0] ?? destinationModel.entitiesByName[$0] } }

    // MARK: Which object became which

    open func associate(sourceInstance s: NSManagedObject, withDestinationInstance d: NSManagedObject, for m: NSEntityMapping) {
        var all = _made.removeValue(forKey: ObjectIdentifier(m)) ?? _Made()
        all.from[ObjectIdentifier(s), default: []].append(all.pairs.count)
        all.to[ObjectIdentifier(d), default: []].append(all.pairs.count)
        all.pairs.append((s, d))
        _made[ObjectIdentifier(m)] = all
    }
    private func _named(_ n: String) -> [_Made] { mappingModel?.entityMappings.filter { ($0.name ?? "") == n }.compactMap { _made[ObjectIdentifier($0)] } ?? [] }
    open func destinationInstances(forEntityMappingName n: String, sourceInstances s: [NSManagedObject]?) -> [NSManagedObject] {
        _named(n).flatMap { m in (s ?? []).flatMap { m.from[ObjectIdentifier($0)] ?? [] }.map { m.pairs[$0].1 } }
    }
    open func sourceInstances(forEntityMappingName n: String, destinationInstances d: [NSManagedObject]?) -> [NSManagedObject] {
        _named(n).flatMap { m in (d ?? []).flatMap { m.to[ObjectIdentifier($0)] ?? [] }.map { m.pairs[$0].0 } }
    }
    static func _objects(_ v: Any?) -> [NSManagedObject] {
        switch v {
        case let o as NSManagedObject: [o]
        case let s as NSSet: s.allObjects.compactMap { $0 as? NSManagedObject }
        case let s as NSOrderedSet: s.array.compactMap { $0 as? NSManagedObject }
        case let a as [Any]: a.compactMap { $0 as? NSManagedObject }
        default: []
        }
    }
    // What the expressions of mappings call, by the names that it has there
    @objc(destinationInstancesForEntityMappingNamed:sourceInstances:) func _there(_ name: Any?, _ from: Any?) -> Any? { destinationInstances(forEntityMappingName: name as? String ?? "", sourceInstances: Self._objects(from)) }
    @objc(sourceInstancesForEntityMappingNamed:destinationInstances:) func _back(_ name: Any?, _ to: Any?) -> Any? { sourceInstances(forEntityMappingName: name as? String ?? "", destinationInstances: Self._objects(to)) }
    /// Whatever became of them, by any mapping
    @objc(destinationInstancesForSourceRelationshipNamed:sourceInstances:) func _anywhere(_ name: Any?, _ from: Any?) -> Any? {
        let all = (mappingModel?.entityMappings ?? []).compactMap { _made[ObjectIdentifier($0)] }
        return Self._objects(from).flatMap { o in all.flatMap { m in (m.from[ObjectIdentifier(o)] ?? []).map { m.pairs[$0].1 } } }
    }
    @objc(fetchRequestForSourceEntityNamed:predicateString:) func _asking(_ name: Any?, _ text: Any?) -> Any? {
        let r = NSFetchRequest<any NSFetchRequestResult>(entityName: name as? String ?? "")
        r.predicate = NSPredicate(format: text as? String ?? "TRUEPREDICATE", argumentArray: nil)
        r.includesSubentities = false
        return r
    }
    final func _names(_ m: NSEntityMapping, _ policy: NSEntityMigrationPolicy, _ p: NSPropertyMapping? = nil, _ s: NSManagedObject? = nil, _ d: NSManagedObject? = nil) -> [String: Any] {
        var all: [String: Any] = [NSMigrationManagerKey: self, NSMigrationEntityMappingKey: m, NSMigrationEntityPolicyKey: policy]
        (all[NSMigrationPropertyMappingKey], all[NSMigrationSourceObjectKey], all[NSMigrationDestinationObjectKey]) = (p, s, d)
        return all
    }

    // MARK: The way

    public final func migrateStore(from a: URL, type: NSPersistentStore.StoreType, options: [AnyHashable: Any]? = nil, mapping m: NSMappingModel, to b: URL, type to: NSPersistentStore.StoreType, options o: [AnyHashable: Any]? = nil) throws { try migrateStore(from: a, sourceType: type.rawValue, options: options, with: m, toDestinationURL: b, destinationType: to.rawValue, destinationOptions: o) }
    open func migrateStore(from a: URL, sourceType: String, options: [AnyHashable: Any]? = nil, with m: NSMappingModel?, toDestinationURL b: URL, destinationType: String, destinationOptions: [AnyHashable: Any]? = nil) throws {
        guard let old = try _Shelf.at(a.standardizedFileURL.path, readOnly: true) else { throw _wrong(NSMigrationManagerSourceStoreError, [:]) }
        (_stopped, mappingModel, migrationProgress) = (nil, m, 0)
        guard let m, !m._isPlain || !usesStoreSpecificMigrationManager else {
            _ = try _Migration.made(old, b.standardizedFileURL.path, destinationModel.entities, _Migration.about(destinationModel))
            return _is(at: 1)
        }
        // Objects are plain ones on both sides, whatever classes the app has now.
        func opened(_ m: NSManagedObjectModel, _ type: String, _ u: URL, _ options: [AnyHashable: Any]) throws -> NSManagedObjectContext {
            let m = m._copied()
            for e in m.entities { e.managedObjectClassName = "NSManagedObject" }
            let c = NSPersistentStoreCoordinator(managedObjectModel: m), context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
            try c.addPersistentStore(ofType: type, configurationName: nil, at: u, options: options)
            context.persistentStoreCoordinator = c
            context.undoManager = nil
            return context
        }
        var (from, to) = (options ?? [:], destinationOptions ?? [:])
        from[NSReadOnlyPersistentStoreOption] = true
        for k in [NSMigratePersistentStoresAutomaticallyOption, NSInferMappingModelAutomaticallyOption] { (from[k], to[k]) = (nil, nil) }
        _source = try opened(sourceModel, sourceType, a, from)
        var isDone = false
        defer { _forget(); if !isDone { (mappingModel, migrationProgress) = (nil, 0) } }
        _destination = try opened(destinationModel, destinationType, b, to)
        // It is the same store afterwards, with all that an app wrote beside the objects.
        if let old = _source!.persistentStoreCoordinator!.persistentStores.first, let root = _destination!.persistentStoreCoordinator, let new = root.persistentStores.first {
            new.identifier = old.identifier
            root.setMetadata((old.metadata ?? [:]).merging(new.metadata ?? [:]) { $1 }, for: new)
        }
        try _run(m.entityMappings)
        try _destination!.save()
        // Also where there was nothing to write
        if let new = _destination!.persistentStoreCoordinator?.persistentStores.first, let m = new._untold { new._shelf!.metadata = m; try new._shelf!.writeMeta(); new._untold = nil }
        isDone = true
        _is(at: 1)
    }
    private func _run(_ all: [NSEntityMapping]) throws {
        let policies = try all.map { m -> NSEntityMigrationPolicy in
            guard let n = m.entityMigrationPolicyClassName, !n.isEmpty else { return NSEntityMigrationPolicy() }
            guard let c = (NSClassFromString(n) ?? _classNamed("." + (n.split(separator: ".").last.map(String.init) ?? n))) as? NSEntityMigrationPolicy.Type else { throw _wrong(NSMigrationError, ["NSUnderlyingException": NSException(name: .invalidArgumentException, reason: "Unable to load migration policy class named '\(n)'")]) }
            return c.init()
        }
        let steps = Float(max(1, all.count * 3))
        var done: Float = 0
        func step() { done += 1; if done < steps { _is(at: done / steps) } }
        func each(_ body: (NSEntityMapping, NSEntityMigrationPolicy) throws -> Void) throws {
            for (m, p) in zip(all, policies) {
                _current = m
                try body(m, p)
                try _goesOn()
            }
        }
        try each { m, p in
            try p.begin(m, with: self)
            step()
            try _goesOn()
            if let e = m.sourceExpression {
                for s in Self._objects(e._value(nil, _names(m, p))) { try autoreleasepool { try p.createDestinationInstances(forSource: s, in: m, manager: self); try _goesOn() } }
            }
            try p.endInstanceCreation(forMapping: m, manager: self)
        }
        try each { m, p in
            var seen = Set<ObjectIdentifier>()
            for (_, d) in _made[ObjectIdentifier(m)]?.pairs ?? [] where seen.insert(ObjectIdentifier(d)).inserted { try p.createRelationships(forDestination: d, in: m, manager: self); try _goesOn() }
            try p.endRelationshipCreation(forMapping: m, manager: self)
            step()
        }
        try each { m, p in
            try p.performCustomValidation(forMapping: m, manager: self)
            try p.end(m, manager: self)
            step()
        }
        _current = nil
    }
    private func _goesOn() throws { if let _stopped { throw _stopped } }
    private func _is(at p: Float) {
        willChangeValue(forKey: "migrationProgress")
        migrationProgress = p
        didChangeValue(forKey: "migrationProgress")
    }
    private func _forget() {
        for c in [_source, _destination] { c?.reset(); for s in c?.persistentStoreCoordinator?.persistentStores ?? [] { try? c?.persistentStoreCoordinator?.remove(s) } }
        (_source, _destination, _current, _made) = (nil, nil, nil, [:])
    }
    open func cancelMigrationWithError(_ e: any Error) { _stopped = e }
    open func reset() { _made = [:]; (_current, _stopped) = (nil, nil); _is(at: 0) }
}

public let NSFetchRequestExpressionType = NSExpression.ExpressionType._fetch
/// A fetch as an expression: `FETCH(request, context, countOnly)`
open class NSFetchRequestExpression: NSExpression, @unchecked Sendable {
    open override var expressionType: ExpressionType { ._fetch }
    open override func copy(with zone: NSZone? = nil) -> Any { NSFetchRequestExpression(_own) }
    open class func expression(forFetch r: NSExpression, context c: NSExpression, countOnly: Bool) -> NSExpression { NSFetchRequestExpression(.called("FETCH", [r, c, NSExpression(forConstantValue: countOnly)])) }
    private var with: [NSExpression] { if case .called(_, let all) = _own { return all }; return [] }
    open var requestExpression: NSExpression { with[0] }
    open var contextExpression: NSExpression { with[1] }
    open var isCountOnlyRequest: Bool { with[2].constantValue as? Bool ?? false }
}
extension NSManagedObjectContext {
    /// What `FETCH(…)` in the text of an expression comes to
    @objc(_fetched:countOnly:) final func _fetched(_ r: Any?, _ counts: Any?) -> Any? {
        guard let r = r as? NSFetchRequest<any NSFetchRequestResult> else { return nil }
        return counts as? Bool == true ? try? count(for: r) : try? _fetch(r)
    }
}

// MARK: The file that Xcode's editor makes

/// It lies in the app's bundle as `Name.cdm`, where Apple's compiled form does, and is the text that the editor wrote.
private final class MappingReader: NSObject, XMLParserDelegate {
    struct Thing { var kind = "", values: [String: String] = [:], leads: [String: [String]] = [:] }
    var isMapping = false
    private var all: [String: Thing] = [:], order: [String] = [], now = Thing(), id = "", name = "", text = ""

    func parser(_ parser: XMLParser, didStartElement e: String, namespaceURI: String?, qualifiedName: String?, attributes a: [String: String]) {
        switch e {
        case "object": (now, id) = (Thing(kind: a["type"] ?? ""), a["id"] ?? ""); if now.kind == "XDDEVMAPPINGMODEL" { isMapping = true }
        case "attribute": (name, text) = (a["name"] ?? "", "")
        case "relationship": now.leads[a["name"] ?? ""] = (a["idrefs"] ?? "").split(separator: " ").map(String.init)
        default: break
        }
    }
    func parser(_ parser: XMLParser, foundCharacters s: String) { text += s }
    func parser(_ parser: XMLParser, didEndElement e: String, namespaceURI: String?, qualifiedName: String?) {
        if e == "attribute", !name.isEmpty { now.values[name] = text; name = "" }
        if e == "object" { all[id] = now; order.append(id) }
    }

    func mappings(_ file: URL) -> [NSEntityMapping] {
        let model = order.compactMap { all[$0] }.first { $0.kind == "XDDEVMAPPINGMODEL" }
        let (from, to) = (version(model?.values["sourcemodelpath"], file), version(model?.values["destinationmodelpath"], file))
        return order.compactMap { all[$0] }.filter { $0.kind == "XDDEVENTITYMAPPING" }.sorted { (Int($0.values["mappingnumber"] ?? "") ?? 0) < (Int($1.values["mappingnumber"] ?? "") ?? 0) }.map { o in
            let m = NSEntityMapping(), v = o.values
            (m.sourceEntityName, m.destinationEntityName) = (v["sourcename"], v["destinationname"])
            (m.sourceEntityVersionHash, m.destinationEntityVersionHash) = (v["sourcename"].flatMap { from?.entitiesByName[$0]?.versionHash }, v["destinationname"].flatMap { to?.entitiesByName[$0]?.versionHash })
            m.name = v["name"] ?? v["mappingname"] ?? [v["sourcename"], v["destinationname"]].compactMap { $0 }.joined(separator: "To")
            m.entityMigrationPolicyClassName = v["migrationpolicyclassname"]
            m.mappingType = m.sourceEntityName == nil ? .addEntityMappingType : m.destinationEntityName == nil ? .removeEntityMappingType : .customEntityMappingType
            m.sourceExpression = expression(v["sourceexpressiondata"]) ?? m.sourceEntityName.map(NSEntityMapping.fetching)
            func each(_ kind: String) -> [NSPropertyMapping] {
                (o.leads[kind] ?? []).compactMap { all[$0] }.map { p in
                    let one = NSPropertyMapping()
                    (one.name, one.valueExpression) = (p.values["name"], expression(p.values["valueexpressiondata"]))
                    return one
                }
            }
            (m.attributeMappings, m.relationshipMappings) = (each("attributemappings"), each("relationshipmappings"))
            return m
        }
    }
    /// The model that was named in the editor: a version of one that lies beside the mapping
    private func version(_ path: String?, _ file: URL) -> NSManagedObjectModel? {
        let parts = (path ?? "").split(separator: "/").suffix(2).map { $0.replacingOccurrences(of: ".xcdatamodel", with: ".mom") }
        guard let name = parts.last else { return nil }
        // Two models may each have a version of this name.
        let folder = file.deletingLastPathComponent(), all = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "momd" }.sorted { $0.path < $1.path }
        return (all.filter { $0.lastPathComponent == parts[0] } + [folder] + all).map { $0.appendingPathComponent(name) }.first { FileManager.default.fileExists(atPath: $0.path) }.flatMap { NSManagedObjectModel(contentsOf: $0) }
    }
    private func expression(_ text: String?) -> NSExpression? {
        guard let text, let data = Data(base64Encoded: text, options: .ignoreUnknownCharacters) else { return nil }
        guard let r = try? NSKeyedUnarchiver(forReadingFrom: data) else { unready("an expression of a mapping model that isn't archived as Xcode's are") }
        r.requiresSecureCoding = false
        for n in ["NSConstantValueExpression", "NSVariableExpression", "NSKeyPathExpression", "NSFunctionExpression", "NSKeyPathSpecifierExpression", "NSSelfExpression", "NSAggregateExpression"] { r.setClass(Kept.self, forClassName: n) }
        guard let found = r.decodeObject(forKey: "root") as? Kept else { unready("an expression of a mapping model of another kind") }
        return found.expression
    }
    /// An expression as it is archived
    private final class Kept: NSObject, NSCoding {
        let expression: NSExpression
        init?(coder c: NSCoder) {
            func part(_ k: String) -> NSExpression { (c.decodeObject(forKey: k) as? Kept)?.expression ?? NSExpression(forConstantValue: nil) }
            switch c.decodeInteger(forKey: "NSExpressionType") {
            case 0: expression = NSExpression(forConstantValue: c.decodeObject(forKey: "NSConstantValue"))
            case 1: expression = NSExpression.expressionForEvaluatedObject()
            case 2: expression = NSExpression(forVariable: c.decodeObject(forKey: "NSVariable") as? String ?? "")
            case 3, 4:
                let with = (c.decodeObject(forKey: "NSArguments") as? [Any] ?? []).compactMap { ($0 as? Kept)?.expression }, name = c.decodeObject(forKey: "NSSelectorName") as? String ?? "", of = part("NSOperand")
                // `$source.name`
                if name == "valueForKeyPath:", let path = with.first?.keyPath, !path.isEmpty { if case .object = of._own { expression = NSExpression(forKeyPath: path) } else { expression = NSExpression(.path(of, path)) } }
                // A function of NSPredicate's own is asked of a class, which has no other name here.
                else if case .constant = of._own { expression = NSExpression(forFunction: name, arguments: with) }
                else { expression = NSExpression(forFunction: of, selectorName: name, arguments: with) }
            case 10: expression = NSExpression(forKeyPath: c.decodeObject(forKey: "NSKeyPath") as? String ?? "")
            case 14: expression = NSExpression(forAggregate: (c.decodeObject(forKey: "NSCollection") as? [Any] ?? []).map { ($0 as? Kept)?.expression ?? $0 })
            case let other: unready("an expression of kind \(other) in a mapping model")
            }
        }
        func encode(with c: NSCoder) {}
    }
}

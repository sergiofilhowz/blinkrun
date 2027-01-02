import CoreData
import XCTest

/// Migration by a mapping: one made in code, with a policy that says what it hears, and one as Xcode's editor writes it
final class MappingTests: XCTestCase {
    private var folder: URL!
    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        Policy.told = []
    }
    override func tearDownWithError() throws { try FileManager.default.removeItem(at: folder) }

    private func stack(_ m: NSManagedObjectModel, _ url: URL, _ options: [AnyHashable: Any]? = nil) throws -> NSManagedObjectContext {
        let c = NSPersistentStoreCoordinator(managedObjectModel: m), x = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        try c.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: url, options: options)
        x.persistentStoreCoordinator = c
        return x
    }
    private func filled(_ m: NSManagedObjectModel) throws -> URL {
        let url = folder.appendingPathComponent("a.sqlite"), x = try stack(m, url)
        for (n, age, dogs) in [("Ada Byron", 36, ["Rex", "Bo"]), ("Alan Turing", 41, []), ("Grace Hopper", 85, ["Io"])] {
            let p = NSEntityDescription.insertNewObject(forEntityName: "Person", into: x)
            p.setValue(n, forKey: "name"); p.setValue(age, forKey: "age")
            for d in dogs { let o = NSEntityDescription.insertNewObject(forEntityName: "Dog", into: x); o.setValue(d, forKey: "call"); o.setValue(p, forKey: "owner") }
        }
        try x.save()
        let c = x.persistentStoreCoordinator!
        try c.remove(c.persistentStores[0])
        return url
    }
    private func rows(_ x: NSManagedObjectContext) throws -> [String] {
        let r = NSFetchRequest<NSManagedObject>(entityName: "Human")
        r.sortDescriptors = [NSSortDescriptor(key: "years", ascending: true)]
        func text(_ h: NSManagedObject, _ k: String) -> String { h.value(forKey: k).map { "\($0)" } ?? "-" }
        return try x.fetch(r).map { h in "\(text(h, "first")) \(text(h, "last")) \(text(h, "years")) \(text(h, "note")) \((h.value(forKey: "pets") as! Set<NSManagedObject>).map { text($0, "call") }.sorted())" }
    }

    func testAMappingMadeInCode() throws {
        let (a, b) = (Model.first(), Model.second()), from = try filled(a), to = folder.appendingPathComponent("b.sqlite"), all = NSMappingModel()
        func property(_ n: String, _ e: String?) -> NSPropertyMapping { let p = NSPropertyMapping(); p.name = n; p.valueExpression = e.map { NSExpression(format: $0) }; return p }
        func mapping(_ s: String, _ d: String, _ x: [NSPropertyMapping], _ y: [NSPropertyMapping]) -> NSEntityMapping {
            let m = NSEntityMapping()
            (m.name, m.mappingType, m.sourceEntityName, m.sourceEntityVersionHash, m.destinationEntityName, m.destinationEntityVersionHash) = ("\(s)To\(d)", .customEntityMappingType, s, a.entitiesByName[s]!.versionHash, d, b.entitiesByName[d]!.versionHash)
            (m.attributeMappings, m.relationshipMappings, m.entityMigrationPolicyClassName) = (x, y, NSStringFromClass(Policy.self))
            m.sourceExpression = NSExpression(format: "FETCH(FUNCTION($manager, \"fetchRequestForSourceEntityNamed:predicateString:\", \"\(s)\", \"TRUEPREDICATE\"), FUNCTION($manager, \"sourceContext\"), NO)")
            return m
        }
        func there(_ m: String, _ k: String) -> String { "FUNCTION($manager, \"destinationInstancesForEntityMappingNamed:sourceInstances:\", \"\(m)\", $source.\(k))" }
        all.entityMappings = [
            mapping("Person", "Human", [property("first", nil), property("last", nil), property("years", "FUNCTION($source.age, \"stringValue\")")], [property("pets", there("DogToPet", "dogs"))]),
            mapping("Dog", "Pet", [property("call", "$source.call")], [property("owner", there("PersonToHuman", "owner"))]),
        ]
        let w = NSMigrationManager(sourceModel: a, destinationModel: b)
        try w.migrateStore(from: from, sourceType: NSSQLiteStoreType, options: nil, with: all, toDestinationURL: to, destinationType: NSSQLiteStoreType, destinationOptions: nil)
        XCTAssertEqual(w.migrationProgress, 1)
        func identifier(_ u: URL) throws -> String? { try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: u)[NSStoreUUIDKey] as? String }
        XCTAssertEqual(try identifier(to), try identifier(from), "it is the same store afterwards")
        XCTAssertEqual(Policy.told, ["begin PersonToHuman", "make Person", "make Person", "make Person", "made 0", "begin DogToPet", "make Dog", "make Dog", "make Dog", "made 0", "join Human 1", "join Human 1", "join Human 1", "joined PersonToHuman", "join Pet 1", "join Pet 1", "join Pet 1", "joined DogToPet", "look PersonToHuman", "end PersonToHuman", "look DogToPet", "end DogToPet"])
        XCTAssertEqual(try rows(stack(b, to)), ["Ada Byron 36 new [\"Bo\", \"Rex\"]", "Alan Turing 41 new []", "Grace Hopper 85 new [\"Io\"]"])
        // What an app stops says why, and the old store is as it was.
        let v = NSMigrationManager(sourceModel: a, destinationModel: b)
        v.userInfo = ["stop": true]
        XCTAssertThrowsError(try v.migrateStore(from: from, sourceType: NSSQLiteStoreType, options: nil, with: all, toDestinationURL: folder.appendingPathComponent("c.sqlite"), destinationType: NSSQLiteStoreType, destinationOptions: nil)) { XCTAssertEqual(($0 as NSError).code, 7) }
        XCTAssertEqual(try stack(a, from).count(for: NSFetchRequest<NSManagedObject>(entityName: "Dog")), 3)
    }

    /// The store is opened with the new model, and the mapping is found beside the models.
    func testAMappingOfXcodesEditor() throws {
        func model(_ name: String, _ text: String) throws {
            try Data("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><model type=\"com.apple.IDECoreDataModeler.DataModel\" documentVersion=\"1.0\" userDefinedModelVersionIdentifier=\"\">\(text)</model>".utf8).write(to: folder.appendingPathComponent(name + ".mom"))
        }
        try model("First", """
            <entity name="Person" representedClassName="Person" syncable="YES"><attribute name="age" attributeType="Integer 64" defaultValueString="0"/><attribute name="name" optional="YES" attributeType="String"/><relationship name="dogs" optional="YES" toMany="YES" deletionRule="Nullify" destinationEntity="Dog" inverseName="owner" inverseEntity="Dog"/></entity>
            <entity name="Dog" representedClassName="Dog" syncable="YES"><attribute name="call" optional="YES" attributeType="String"/><relationship name="owner" optional="YES" maxCount="1" deletionRule="Nullify" destinationEntity="Person" inverseName="dogs" inverseEntity="Person"/></entity>
            """)
        try model("Second", """
            <entity name="Human" representedClassName="Human" syncable="YES"><attribute name="first" optional="YES" attributeType="String"/><attribute name="last" optional="YES" attributeType="String"/><attribute name="note" optional="YES" attributeType="String" defaultValueString="new"/><attribute name="years" optional="YES" attributeType="String"/><relationship name="pets" optional="YES" toMany="YES" deletionRule="Nullify" destinationEntity="Pet" inverseName="owner" inverseEntity="Pet"/></entity>
            <entity name="Pet" representedClassName="Pet" syncable="YES"><attribute name="call" optional="YES" attributeType="String"/><relationship name="owner" optional="YES" maxCount="1" deletionRule="Nullify" destinationEntity="Human" inverseName="pets" inverseEntity="Human"/></entity>
            """)
        try Data("""
            <?xml version="1.0" standalone="yes"?>
            <database>
                <object type="XDDEVMAPPINGMODEL" id="z1">
                    <attribute name="sourcemodelpath" type="string">App/Zoo.xcdatamodeld/First.xcdatamodel</attribute>
                    <attribute name="destinationmodelpath" type="string">App/Zoo.xcdatamodeld/Second.xcdatamodel</attribute>
                </object>
                <object type="XDDEVENTITYMAPPING" id="z2">
                    <attribute name="migrationpolicyclassname" type="string">\(NSStringFromClass(Policy.self))</attribute>
                    <attribute name="sourcename" type="string">Person</attribute>
                    <attribute name="mappingnumber" type="int16">2</attribute>
                    <attribute name="destinationname" type="string">Human</attribute>
                    <attribute name="autogenerateexpression" type="bool">1</attribute>
                    <relationship name="relationshipmappings" type="0/0" destination="XDDEVRELATIONSHIPMAPPING" idrefs="z4"></relationship>
                </object>
                <object type="XDDEVENTITYMAPPING" id="z3">
                    <attribute name="sourcename" type="string">Dog</attribute>
                    <attribute name="mappingnumber" type="int16">1</attribute>
                    <attribute name="destinationname" type="string">Pet</attribute>
                    <attribute name="autogenerateexpression" type="bool">1</attribute>
                    <relationship name="attributemappings" type="0/0" destination="XDDEVATTRIBUTEMAPPING" idrefs="z5"></relationship>
                </object>
                <object type="XDDEVRELATIONSHIPMAPPING" id="z4"><attribute name="name" type="string">pets</attribute><attribute name="valueexpressiondata" type="binary">YnBsaXN0MDDUAQIDBAUGT1JZJGFyY2hpdmVyWCRvYmplY3RzVCR0b3BYJHZlcnNpb25fEA9OU0tleWVkQXJjaGl2ZXKvEBUHCAkQFxgbICEjJCcsLTE2OkNESEpVJG51bGxXbWFuYWdlctIKCwwNWCRjbGFzc2VzWiRjbGFzc25hbWWjDQ4PXxAUTlNWYXJpYWJsZUV4cHJlc3Npb25cTlNFeHByZXNzaW9uWE5TT2JqZWN00xESExQVFlYkY2xhc3NfEBBOU0V4cHJlc3Npb25UeXBlWk5TVmFyaWFibGWAAhACgAFYRG9nVG9QZXTSCgsZGqMaDg9fEBlOU0NvbnN0YW50VmFsdWVFeHByZXNzaW9u0xEcEh0eH18QD05TQ29uc3RhbnRWYWx1ZYAFgAQQAFZzb3VyY2XTERITFBUigAdUZG9nc9IKCyUmoyYOD18QHE5TS2V5UGF0aFNwZWNpZmllckV4cHJlc3Npb27TERIoKSorWU5TS2V5UGF0aIAKEAqACV8QEHZhbHVlRm9yS2V5UGF0aDrSCgsuL6MvMA9eTlNNdXRhYmxlQXJyYXlXTlNBcnJhedIRMjM0Wk5TLm9iamVjdHOADaE1gAvSCgs3OKQ4OQ4PXxATTlNLZXlQYXRoRXhwcmVzc2lvbl8QFE5TRnVuY3Rpb25FeHByZXNzaW9u1RE7Ejw9Pj9AQUJbTlNBcmd1bWVudHNZTlNPcGVyYW5kXk5TU2VsZWN0b3JOYW1lgA+ADhAEgAiADF8QOmRlc3RpbmF0aW9uSW5zdGFuY2VzRm9yRW50aXR5TWFwcGluZ05hbWVkOnNvdXJjZUluc3RhbmNlczrSETIzRaJGR4AGgBDSCgtJOaM5Dg/VETsSPD1LTEBNToATgBKAA4AR0VBRVHJvb3SAFBIAAYagAAgAEQAbACQAKQAyAEQAXABiAGoAbwB4AIMAhwCeAKsAtAC7AMIA1QDgAOIA5ADmAO8A9AD4ARQBGwEtAS8BMQEzAToBQQFDAUgBTQFRAXABdwGBAYMBhQGHAZoBnwGjAbIBugG/AcoBzAHOAdAB1QHaAfACBwISAh4CKAI3AjkCOwI9Aj8CQQJ+AoMChgKIAooCjwKTAp4CoAKiAqQCpgKpAq4CsAAAAAAAAAIBAAAAAAAAAFMAAAAAAAAAAAAAAAAAAAK1</attribute></object>
                <object type="XDDEVATTRIBUTEMAPPING" id="z5"><attribute name="name" type="string">call</attribute><attribute name="valueexpressiondata" type="binary">YnBsaXN0MDDUAQIDBAUGNzpZJGFyY2hpdmVyWCRvYmplY3RzVCR0b3BYJHZlcnNpb25fEA9OU0tleWVkQXJjaGl2ZXKsBwgJEBcYGyAhJSouVSRudWxsVnNvdXJjZdIKCwwNWCRjbGFzc2VzWiRjbGFzc25hbWWjDQ4PXxAUTlNWYXJpYWJsZUV4cHJlc3Npb25cTlNFeHByZXNzaW9uWE5TT2JqZWN00xESExQVFlYkY2xhc3NfEBBOU0V4cHJlc3Npb25UeXBlWk5TVmFyaWFibGWAAhACgAFUY2FsbNIKCxkaoxoOD18QHE5TS2V5UGF0aFNwZWNpZmllckV4cHJlc3Npb27TERIcHR4fWU5TS2V5UGF0aIAFEAqABF8QEHZhbHVlRm9yS2V5UGF0aDrSCgsiI6MjJA9eTlNNdXRhYmxlQXJyYXlXTlNBcnJhedIRJicoWk5TLm9iamVjdHOACKEpgAbSCgsrLKQsLQ4PXxATTlNLZXlQYXRoRXhwcmVzc2lvbl8QFE5TRnVuY3Rpb25FeHByZXNzaW9u1REvEjAxMjM0NTZbTlNBcmd1bWVudHNZTlNPcGVyYW5kXk5TU2VsZWN0b3JOYW1lgAqACRAEgAOAB9E4OVRyb290gAsSAAGGoAAIABEAGwAkACkAMgBEAFEAVwBeAGMAbAB3AHsAkgCfAKgArwC2AMkA1ADWANgA2gDfAOQA6AEHAQ4BGAEaARwBHgExATYBOgFJAVEBVgFhAWMBZQFnAWwBcQGHAZ4BqQG1Ab8BzgHQAdIB1AHWAdgB2wHgAeIAAAAAAAACAQAAAAAAAAA7AAAAAAAAAAAAAAAAAAAB5w==</attribute></object>
            </database>
            """.utf8).write(to: folder.appendingPathComponent("Zoo.cdm"))
        guard let a = NSManagedObjectModel(contentsOf: folder.appendingPathComponent("First.mom")), let b = NSManagedObjectModel(contentsOf: folder.appendingPathComponent("Second.mom")) else { throw XCTSkip("Apple's wants its own compiled form") }
        let bundle = try XCTUnwrap(Bundle(url: folder)), found = try XCTUnwrap(NSMappingModel(from: [bundle], forSourceModel: a, destinationModel: b))
        XCTAssertEqual(found.entityMappings.map(\.name), ["DogToPet", "PersonToHuman"])
        XCTAssertNil(NSMappingModel(from: [bundle], forSourceModel: b, destinationModel: a))
        let from = try filled(a)
        XCTAssertEqual(try rows(stack(b, from, [NSMigratePersistentStoresAutomaticallyOption: true])), ["Ada Byron - new [\"Bo\", \"Rex\"]", "Alan Turing - new []", "Grace Hopper - new [\"Io\"]"])
        XCTAssertEqual(Policy.told.first, "begin PersonToHuman")
    }
}

private enum Model {
    private static func attribute(_ n: String, _ t: NSAttributeType, _ first: Any? = nil) -> NSAttributeDescription { let a = NSAttributeDescription(); (a.name, a.attributeType, a.isOptional, a.defaultValue) = (n, t, true, first); return a }
    private static func entity(_ n: String, _ p: [NSPropertyDescription]) -> NSEntityDescription { let e = NSEntityDescription(); (e.name, e.managedObjectClassName, e.properties) = (n, "NSManagedObject", p); return e }
    private static func join(_ a: NSEntityDescription, _ n: String, _ b: NSEntityDescription) {
        let r = NSRelationshipDescription(), s = NSRelationshipDescription()
        (r.name, r.destinationEntity, r.maxCount, r.isOptional, s.name, s.destinationEntity, s.maxCount, s.isOptional) = (n, b, 0, true, "owner", a, 1, true)
        (r.inverseRelationship, s.inverseRelationship) = (s, r)
        a.properties.append(r); b.properties.append(s)
    }
    static func first() -> NSManagedObjectModel {
        let m = NSManagedObjectModel(), p = entity("Person", [attribute("name", .stringAttributeType), attribute("age", .integer64AttributeType)]), d = entity("Dog", [attribute("call", .stringAttributeType)])
        join(p, "dogs", d)
        m.entities = [p, d]
        return m
    }
    static func second() -> NSManagedObjectModel {
        let m = NSManagedObjectModel(), p = entity("Human", [attribute("first", .stringAttributeType), attribute("last", .stringAttributeType), attribute("years", .stringAttributeType), attribute("note", .stringAttributeType, "new")]), d = entity("Pet", [attribute("call", .stringAttributeType)])
        join(p, "pets", d)
        m.entities = [p, d]
        return m
    }
}

@objc(MappingTestsPolicy) final class Policy: NSEntityMigrationPolicy {
    nonisolated(unsafe) static var told: [String] = []
    override func begin(_ m: NSEntityMapping, with manager: NSMigrationManager) throws { Self.told.append("begin \(m.name!)") }
    override func createDestinationInstances(forSource s: NSManagedObject, in m: NSEntityMapping, manager: NSMigrationManager) throws {
        Self.told.append("make \(s.entity.name!)")
        try super.createDestinationInstances(forSource: s, in: m, manager: manager)
        for d in manager.destinationInstances(forEntityMappingName: m.name, sourceInstances: [s]) where d.entity.name == "Human" {
            let all = (s.value(forKey: "name") as? String ?? "").split(separator: " ").map(String.init)
            d.setValue(all.first, forKey: "first"); d.setValue(all.last, forKey: "last")
        }
    }
    override func endInstanceCreation(forMapping m: NSEntityMapping, manager: NSMigrationManager) throws { Self.told.append("made \(manager.destinationInstances(forEntityMappingName: m.name, sourceInstances: nil).count)") }
    override func createRelationships(forDestination d: NSManagedObject, in m: NSEntityMapping, manager: NSMigrationManager) throws {
        Self.told.append("join \(d.entity.name!) \(manager.sourceInstances(forEntityMappingName: m.name, destinationInstances: [d]).count)")
        try super.createRelationships(forDestination: d, in: m, manager: manager)
    }
    override func endRelationshipCreation(forMapping m: NSEntityMapping, manager: NSMigrationManager) throws { Self.told.append("joined \(m.name!)") }
    override func performCustomValidation(forMapping m: NSEntityMapping, manager: NSMigrationManager) throws { Self.told.append("look \(m.name!)") }
    override func end(_ m: NSEntityMapping, manager: NSMigrationManager) throws { Self.told.append("end \(m.name!)"); if manager.userInfo?["stop"] != nil { manager.cancelMigrationWithError(NSError(domain: "mine", code: 7)) } }
}

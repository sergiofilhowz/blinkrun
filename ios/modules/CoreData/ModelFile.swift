// A model that Xcode's editor made. Its text lies in the app's bundle where Apple's compiled form does: `Name.momd/Version.mom`, or `Name.mom`.

extension NSManagedObjectModel {
    /// The models that bundles have, of each its current version or all of them
    static func _models(in bundles: [Bundle]?, versions: Bool = false) -> [NSManagedObjectModel] {
        (bundles ?? [.main]).flatMap { b -> [NSManagedObjectModel] in
            var all: [URL] = []
            for one in b.urls(forResourcesWithExtension: "momd", subdirectory: nil) ?? [] {
                if versions { all += ((try? FileManager.default.contentsOfDirectory(at: one, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "mom" } } else { all.append(one) }
            }
            return (all + (b.urls(forResourcesWithExtension: "mom", subdirectory: nil) ?? [])).sorted { $0.path < $1.path }.compactMap { NSManagedObjectModel(contentsOf: $0) }
        }
    }
    func _read(_ url: URL) -> Bool {
        var at = url
        if url.pathExtension == "momd" {
            guard let about = NSDictionary(contentsOf: url.appendingPathComponent("VersionInfo.plist")), let now = about["NSManagedObjectModel_CurrentVersionName"] as? String ?? (about["NSManagedObjectModel_VersionHashes"] as? [String: Any])?.keys.min() else { return false }
            at = url.appendingPathComponent(now + ".mom")
        }
        guard let data = try? Data(contentsOf: at) else { return false }
        let reader = ModelReader(), p = XMLParser(data: data)
        p.delegate = reader
        guard p.parse(), reader.isModel else { return false }
        reader.end(self)
        return true
    }
}

private final class ModelReader: NSObject, XMLParserDelegate {
    var isModel = false
    private var entities: [NSEntityDescription] = [], above: [(NSEntityDescription, String)] = [], identifier = "", sets: [(String, [String])] = [], requests: [(String, [String: String])] = []
    private var entity: NSEntityDescription?, properties: [NSPropertyDescription] = [], constraints: [[Any]] = [], infoOf: ((String, String) -> Void)?, indexes: [(String, [(String, String, Bool)])] = [], fetched: NSFetchedPropertyDescription?
    private func yes(_ s: String?) -> Bool { s == "YES" }

    func parser(_ parser: XMLParser, didStartElement element: String, namespaceURI: String?, qualifiedName: String?, attributes a: [String: String]) {
        switch element {
        case "model": isModel = true; identifier = a["userDefinedModelVersionIdentifier"] ?? ""
        case "entity":
            let e = NSEntityDescription()
            e.name = a["name"]
            e.managedObjectClassName = a["representedClassName"].map { $0.hasPrefix(".") ? String($0.dropFirst()) : $0 } ?? "NSManagedObject"
            (e.isAbstract, e.versionHashModifier, e.renamingIdentifier) = (yes(a["isAbstract"]), a["versionHashModifier"], a["elementID"])
            if let up = a["parentEntity"] { above.append((e, up)) }
            infoOf = { k, v in e.userInfo?[k] = v }
            (entity, properties, constraints, indexes) = (e, [], [], [])
            entities.append(e)
        case "attribute": if entity != nil, a["name"] != nil { properties.append(attribute(a)) }
        case "relationship":
            let r = NSRelationshipDescription()
            common(r, a)
            (r._toward, r._back, r.isOrdered) = (a["destinationEntity"], a["inverseName"], yes(a["ordered"]))
            r.maxCount = a["maxCount"].flatMap { Int($0) } ?? (yes(a["toMany"]) ? 0 : 1)
            r.minCount = a["minCount"].flatMap { Int($0) } ?? (r.isOptional || r.isToMany ? 0 : 1)
            r.deleteRule = ["Cascade": .cascadeDeleteRule, "Deny": .denyDeleteRule, "No Action": .noActionDeleteRule][a["deletionRule"] ?? ""] ?? .nullifyDeleteRule
            properties.append(r)
        case "fetchedProperty":
            let f = NSFetchedPropertyDescription()
            common(f, a)
            fetched = f
            properties.append(f)
        case "entry": if let k = a["key"] { infoOf?(k, a["value"] ?? "") }
        case "uniquenessConstraint": constraints.append([])
        case "constraint": if let v = a["value"], !constraints.isEmpty { constraints[constraints.count - 1].append(v) }
        case "fetchIndex": indexes.append((a["name"] ?? "", []))
        case "fetchIndexElement": if !indexes.isEmpty, let p = a["property"] { indexes[indexes.count - 1].1.append((p, a["type"] ?? "", a["order"] != "descending")) }
        case "configuration": sets.append((a["name"] ?? "", []))
        case "memberEntity": if !sets.isEmpty { sets[sets.count - 1].1.append(a["name"] ?? "") }
        case "fetchRequest": if let fetched { fetched.fetchRequest = request(a) } else { requests.append((a["name"] ?? "", a)) }
        default: break
        }
    }
    func parser(_ parser: XMLParser, didEndElement element: String, namespaceURI: String?, qualifiedName: String?) {
        switch element {
        case "entity":
            guard let e = entity else { return }
            e.properties = properties
            if !constraints.isEmpty { e.uniquenessConstraints = constraints }
            e.indexes = indexes.map { i in NSFetchIndexDescription(name: i.0, elements: i.1.compactMap { x in properties.first { $0.name == x.0 }.map { let d = NSFetchIndexElementDescription(property: $0, collationType: x.1 == "RTree" ? .rTree : .binary); d.isAscending = x.2; return d } }) }
            (entity, infoOf) = (nil, nil)
        case "attribute", "relationship": infoOf = entity.map { e in { k, v in e.userInfo?[k] = v } }
        case "fetchedProperty": fetched = nil
        default: break
        }
    }
    private func common(_ p: NSPropertyDescription, _ a: [String: String]) {
        (p.name, p.isOptional, p.isTransient, p.versionHashModifier, p.renamingIdentifier) = (a["name"] ?? "", yes(a["optional"]), yes(a["transient"]), a["versionHashModifier"], a["elementID"])
        p.isIndexedBySpotlight = yes(a["spotlightIndexingEnabled"])
        infoOf = { k, v in p.userInfo?[k] = v }
    }
    private func attribute(_ a: [String: String]) -> NSAttributeDescription {
        let d = yes(a["derived"]) ? NSDerivedAttributeDescription() : NSAttributeDescription()
        common(d, a)
        let types: [String: NSAttributeType] = ["Integer 16": .integer16AttributeType, "Integer 32": .integer32AttributeType, "Integer 64": .integer64AttributeType, "Decimal": .decimalAttributeType, "Double": .doubleAttributeType, "Float": .floatAttributeType, "String": .stringAttributeType, "Boolean": .booleanAttributeType, "Date": .dateAttributeType, "Binary": .binaryDataAttributeType, "UUID": .UUIDAttributeType, "URI": .URIAttributeType, "Transformable": .transformableAttributeType, "Object ID": .objectIDAttributeType, "Composite": .compositeAttributeType]
        d.attributeType = types[a["attributeType"] ?? ""] ?? .undefinedAttributeType
        if d.attributeType == .compositeAttributeType { unready("a composite attribute of a data model: \(d.name)") }
        (d.allowsExternalBinaryDataStorage, d.preservesValueInHistoryOnDeletion, d.valueTransformerName) = (yes(a["allowsExternalBinaryDataStorage"]), yes(a["preserveAfterDeletion"]), a["valueTransformerName"])
        if let c = a["customClassName"] { d.attributeValueClassName = c }
        (d as? NSDerivedAttributeDescription)?.derivationExpression = a["derivationExpression"].map { NSExpression(format: $0) }
        func value(_ s: String?, _ date: String?) -> Any? {
            switch d.attributeType {
            case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType: s.flatMap { Int64($0) ?? Double($0).map { Int64($0) } }.map { NSNumber(value: $0) }
            case .doubleAttributeType: s.flatMap { Double($0) }.map { NSNumber(value: $0) }
            case .floatAttributeType: s.flatMap { Float($0) }.map { NSNumber(value: $0) }
            case .decimalAttributeType: s.map { NSDecimalNumber(string: $0) }
            case .booleanAttributeType: s.map { NSNumber(value: $0 == "YES" || $0 == "1" || $0 == "true") }
            case .stringAttributeType: s
            case .dateAttributeType: date.flatMap { Double($0) }.map { Date(timeIntervalSinceReferenceDate: $0) }
            case .URIAttributeType: s.flatMap { URL(string: $0) }
            case .UUIDAttributeType: s.flatMap { UUID(uuidString: $0) }
            default: nil
            }
        }
        d.defaultValue = value(a["defaultValueString"], a["defaultDateTimeInterval"])
        var rules: [NSPredicate] = [], codes: [Int] = []
        if d.attributeType == .stringAttributeType {
            if let s = a["minValueString"], let n = Int(s) { rules.append(NSPredicate(format: "length >= \(n)")); codes.append(NSValidationStringTooShortError) }
            if let s = a["maxValueString"], let n = Int(s) { rules.append(NSPredicate(format: "length <= \(n)")); codes.append(NSValidationStringTooLongError) }
            if let s = a["regularExpressionString"] { rules.append(NSPredicate(format: "SELF MATCHES %@", s)); codes.append(NSValidationStringPatternMatchingError) }
        } else {
            let isDate = d.attributeType == .dateAttributeType
            if let v = value(a["minValueString"], a["minDateTimeInterval"]) as? CVarArg { rules.append(NSPredicate(format: "SELF >= %@", argumentArray: [v])); codes.append(isDate ? NSValidationDateTooSoonError : NSValidationNumberTooSmallError) }
            if let v = value(a["maxValueString"], a["maxDateTimeInterval"]) as? CVarArg { rules.append(NSPredicate(format: "SELF <= %@", argumentArray: [v])); codes.append(isDate ? NSValidationDateTooLateError : NSValidationNumberTooLargeError) }
        }
        if !rules.isEmpty { d._rule(rules, codes) }
        return d
    }
    private func request(_ a: [String: String]) -> NSFetchRequest<any NSFetchRequestResult> {
        let r = NSFetchRequest<any NSFetchRequestResult>(entityName: a["entity"] ?? "")
        r.predicate = a["predicateString"].map { NSPredicate(format: $0) }
        r.fetchLimit = a["fetchLimit"].flatMap { Int($0) } ?? 0
        r.resultType = a["resultType"] == "1" ? .managedObjectIDResultType : a["resultType"] == "2" ? .dictionaryResultType : .managedObjectResultType
        if let s = a["includesSubentities"] { r.includesSubentities = yes(s) }
        return r
    }
    func end(_ m: NSManagedObjectModel) {
        let all = Dictionary(entities.map { ($0.name ?? "", $0) }) { $1 }
        for (_, up) in Dictionary(grouping: above, by: { $0.1 }) { all[up[0].1]?.subentities = up.map { $0.0 } }
        m.entities = entities
        m.versionIdentifiers = [identifier]
        m._join()
        for (n, members) in sets { m.setEntities(members.compactMap { all[$0] }, forConfigurationName: n) }
        for (n, a) in requests { m.setFetchRequestTemplate(request(a), forName: n) }
    }
}
extension NSPropertyDescription {
    func _rule(_ all: [NSPredicate], _ codes: [Int]) { setValidationPredicates(all, withValidationWarnings: nil); _codes = codes }
}

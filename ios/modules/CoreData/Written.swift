// A model as a store keeps it beside its rows: what it takes to know them again when the app has another model.

enum Written {
    static func entities(_ all: [NSEntityDescription]) -> [[String: Any]] {
        all.map { e in
            var d: [String: Any] = ["name": e.name ?? "", "hash": e.versionHash, "abstract": e.isAbstract]
            d["super"] = e.superentity?.name
            d["was"] = e._was
            d["properties"] = e._all.map { p -> [String: Any] in
                var o: [String: Any] = ["name": p.name, "optional": p.isOptional, "transient": p.isTransient]
                (o["mark"], o["was"]) = (p.versionHashModifier, p._was)
                if let a = p as? NSAttributeDescription { o["type"] = Int(a.attributeType.rawValue); o["by"] = a.valueTransformerName; if let v = a.defaultValue, v is NSNumber || v is String || v is Date || v is Data { o["first"] = v } }
                if let r = p as? NSRelationshipDescription {
                    (o["to"], o["max"], o["min"], o["ordered"], o["rule"]) = (r.destinationEntity?.name ?? "", r.maxCount, r.minCount, r.isOrdered, Int(r.deleteRule.rawValue))
                    if let i = r.inverseRelationship { o["inverse"] = i.name; if r._isDerived { o["derived"] = i._at } }
                }
                return o
            }
            d["unique"] = e._unique.map { $0.map(\._at) }
            return d
        }
    }
    static func model(_ all: [[String: Any]]) -> NSManagedObjectModel {
        let m = NSManagedObjectModel()
        m.entities = all.map { d in
            let e = NSEntityDescription()
            (e.name, e.isAbstract, e._was) = (d["name"] as? String, d["abstract"] as? Bool ?? false, d["was"] as? String)
            return e
        }
        for (d, e) in zip(all, m.entities) { if let up = d["super"] as? String { m.entitiesByName[up]?.subentities.append(e) } }
        for (d, e) in zip(all, m.entities) {
            let had = Set((d["super"] as? String).flatMap { up in all.first { $0["name"] as? String == up } }.map { ($0["properties"] as! [[String: Any]]).map { $0["name"] as! String } } ?? [])
            e.properties = (d["properties"] as! [[String: Any]]).filter { !had.contains($0["name"] as! String) }.map { o in
                let p: NSPropertyDescription
                if let t = o["type"] as? Int { let a = NSAttributeDescription(); a.attributeType = NSAttributeType(rawValue: UInt(t)) ?? .undefinedAttributeType; a.valueTransformerName = o["by"] as? String; a.defaultValue = o["first"]; p = a }
                else if let to = o["to"] as? String {
                    let r = NSRelationshipDescription()
                    (r._toward, r._back, r.maxCount, r.minCount, r.isOrdered, r.deleteRule) = (to, o["inverse"] as? String, o["max"] as? Int ?? 0, o["min"] as? Int ?? 0, o["ordered"] as? Bool ?? false, NSDeleteRule(rawValue: UInt(o["rule"] as? Int ?? 1)) ?? .nullifyDeleteRule)
                    p = r
                } else { p = NSPropertyDescription() }
                (p.name, p.isOptional, p.isTransient, p.versionHashModifier, p._was) = (o["name"] as! String, o["optional"] as? Bool ?? true, o["transient"] as? Bool ?? false, o["mark"] as? String, o["was"] as? String)
                return p
            }
        }
        m._join()
        m._isUsed = true
        return m
    }
}
extension NSRelationshipDescription {
    /// Whether who it leads to is known by their rows alone, each of which says whose it is
    final var _isDerived: Bool { isToMany && !isOrdered && inverseRelationship.map { !$0.isToMany } ?? false }
}
extension NSEntityDescription {
    /// What there may be only one of, as properties
    final var _unique: [[NSPropertyDescription]] { uniquenessConstraints.map { $0.compactMap { x in _place((x as? NSPropertyDescription)?.name ?? x as? String ?? "").map { _all[$0] } } } }
}

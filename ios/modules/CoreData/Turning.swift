// What a transformer makes bytes of, and back

enum _Turning {
    private static func transformer(_ a: NSAttributeDescription) -> ValueTransformer? {
        guard let n = a.valueTransformerName, !n.isEmpty else { return nil }
        guard let t = ValueTransformer(forName: NSValueTransformerName(rawValue: n)) else {
            NSLog("CoreData: fault: One or more models in this application are using transformable properties with transformer names that are either unset, or set to NSKeyedUnarchiveFromDataTransformerName: no value transformer with name '%@' found for attribute '%@'", n, a.name)
            return nil
        }
        return t
    }
    static func out(_ t: _Thing, _ a: NSAttributeDescription) -> _Kept {
        guard a.attributeType == .transformableAttributeType else { return .any(t) }
        if let b = t.bytes { return .blob(_Blob(b)) }
        let made: Any? = if let by = a._code { by.out(t.value) } else if let by = transformer(a) { by._isUnarchiver ? by.reverseTransformedValue(t.value) : by.transformedValue(t.value) } else { try? NSKeyedArchiver.archivedData(withRootObject: t.value, requiringSecureCoding: false) }
        guard let d = made as? Data else {
            if made != nil { fatalError("Unacceptable type of value for attribute: the transformer of \"\(a.name)\" gave \(type(of: made!)) instead of data") }
            return .none
        }
        t.bytes = d
        return .blob(_Blob(d))
    }
    static func back(_ d: Data, _ a: NSAttributeDescription) -> _Kept {
        let v: Any? = if let by = a._code { by.back(d) } else if let by = transformer(a) { by._isUnarchiver ? by.transformedValue(d) : by.reverseTransformedValue(d) } else { try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(d) }
        return v.map { .any(_Thing($0, bytes: d)) } ?? .none
    }
}

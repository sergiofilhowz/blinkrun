// Members that types of Foundation have and that few ask for, each beside what it is made of.

extension URL {
    public static var applicationDirectory: URL { place(.applicationDirectory) }
    public static var trashDirectory: URL { place(.trashDirectory) }
    public static var userDirectory: URL { place(.userDirectory) }
    private static func place(_ d: FileManager.SearchPathDirectory) -> URL { FileManager.default.urls(for: d, in: .userDomainMask).first ?? URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true) }
}
extension NSURL {
    public var dataRepresentation: Data { Data(relativeString.utf8) }
    /// It lives as long as the process: who asks for it keeps it at times longer than the address.
    public var fileSystemRepresentation: UnsafePointer<CChar> { lasting((path ?? "").utf8CString) }
}
private func lasting(_ s: ContiguousArray<CChar>) -> UnsafePointer<CChar> {
    let out = UnsafeMutablePointer<CChar>.allocate(capacity: s.count)
    for (i, c) in s.enumerated() { out[i] = c }
    return UnsafePointer(out)
}
extension URLResourceValues {
    public var documentIdentifier: Int? { (allValues[.documentIdentifierKey] as? NSNumber)?.intValue }
    public var fileIdentifier: UInt64? { (allValues[.fileIdentifierKey] as? NSNumber)?.uint64Value }
}

// MARK: Texts

extension NSString {
    public func cString(using e: UInt) -> UnsafePointer<CChar>? { String(self).cString(using: String.Encoding(rawValue: e)).map { lasting(ContiguousArray($0)) } }
    public func getCString(_ to: UnsafeMutablePointer<CChar>, maxLength n: Int, encoding e: UInt) -> Bool {
        guard let all = String(self).cString(using: String.Encoding(rawValue: e)), all.count <= n else { return false }
        for (i, c) in all.enumerated() { to[i] = c }
        return true
    }
    public class func localizedName(of e: UInt) -> String { String.localizedName(of: String.Encoding(rawValue: e)) }
    public class var defaultCStringEncoding: UInt { String.defaultCStringEncoding.rawValue }
    /// Ended by a 0
    public class var availableStringEncodings: UnsafePointer<UInt> { encodings.at }
    private struct Listed: @unchecked Sendable { let at: UnsafePointer<UInt> }
    private static let encodings: Listed = {
        let all = String.availableStringEncodings.map(\.rawValue) + [0], at = UnsafeMutablePointer<UInt>.allocate(capacity: all.count)
        for (i, e) in all.enumerated() { at[i] = e }
        return Listed(at: UnsafePointer(at))
    }()
}
extension NSAttributedString {
    /// Whether something stands in it that only a folder of files can keep
    public func prefersRTFD(in r: NSRange) -> Bool {
        var has = false
        enumerateAttributes(in: r) { all, _, stop in if all.keys.contains(where: { $0.rawValue == "NSAttachment" || $0.rawValue == "CTAdaptiveImageProvider" }) { has = true; stop.pointee = true } }
        return has
    }
}
extension NSAttributedString.Key {
    public static let agreeWithArgument = Self(AttributeScopes.FoundationAttributes.AgreementArgumentAttribute.name), agreeWithConcept = Self(AttributeScopes.FoundationAttributes.AgreementConceptAttribute.name)
    public static let referentConcept = Self(AttributeScopes.FoundationAttributes.ReferentConceptAttribute.name), localizedNumberFormat = Self(AttributeScopes.FoundationAttributes.LocalizedNumberFormatAttribute.name), listItemDelimiter = Self(AttributeScopes.FoundationAttributes.ListItemDelimiterAttribute.name)
}
extension AttributeScopes.FoundationAttributes.LinkAttribute: ObjectiveCConvertibleAttributedStringKey {
    public static func objectiveCValue(for v: URL) throws -> NSObject { v as NSURL }
    /// An address, or a text that is one
    public static func value(for o: NSObject) throws -> URL {
        if let u = o as? NSURL { return u as URL }
        if let s = o as? NSString, let u = URL(string: String(s)) { return u }
        throw CocoaError(.coderInvalidValue)
    }
}
extension AttributeScopes.FoundationAttributes.ListItemDelimiterAttribute: ObjectiveCConvertibleAttributedStringKey {
    public static func objectiveCValue(for v: Character) throws -> NSObject { String(v) as NSString }
    public static func value(for o: NSObject) throws -> Character { guard let s = o as? NSString, let c = String(s).first else { throw CocoaError(.coderInvalidValue) }; return c }
}
extension NSCharacterSet { public func isSuperset(of o: CharacterSet) -> Bool { held.isSuperset(of: o) } }

// MARK: Times

extension NSDateInterval {
    public func compare(_ o: DateInterval) -> ComparisonResult { held.compare(o) }
    public func intersects(_ o: DateInterval) -> Bool { held.intersects(o) }
    public func intersection(with o: DateInterval) -> DateInterval? { held.intersection(with: o) }
}
extension NSDateComponents { public var isRepeatedDay: Bool { get { held.isRepeatedDay ?? false } set { held.isRepeatedDay = newValue } } }
extension DateComponents { public func formatted<F: FormatStyle>(_ style: F) -> F.FormatOutput where F.FormatInput == DateComponents { style.format(self) } }
extension NSTimeZone {
    public class var abbreviationDictionary: [String: String] { get { TimeZone.abbreviationDictionary } set { TimeZone.abbreviationDictionary = newValue } }
    public class var timeZoneDataVersion: String { TimeZone.timeZoneDataVersion }
}

// MARK: Collections

extension NSIndexSet: Sequence {
    public func makeIterator() -> NSIndexSetIterator { NSIndexSetIterator(held) }
    public var underestimatedCount: Int { held.underestimatedCount }
}
extension NSHashTable {
    public func union(_ o: NSHashTable) { for x in o.allObjects { add(x) } }
    public func intersect(_ o: NSHashTable) { for x in allObjects where !o.contains(x) { remove(x) } }
    public func minus(_ o: NSHashTable) { for x in o.allObjects { remove(x) } }
    public func intersects(_ o: NSHashTable) -> Bool { allObjects.contains { o.contains($0) } }
    public func isSubset(of o: NSHashTable) -> Bool { allObjects.allSatisfy { o.contains($0) } }
}
extension NSData {
    /// All of it at once: it lies in one piece here.
    public func enumerateBytes(_ f: (UnsafeRawPointer, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); if length > 0 { f(bytes, NSRange(location: 0, length: length), &stop) } }
}
extension UUID {
    /// The fourth version of them, of what `g` gives
    public static func random(using g: inout some RandomNumberGenerator) -> UUID {
        let a = g.next(), b = g.next()
        func byte(_ n: UInt64, _ i: Int) -> UInt8 { UInt8(truncatingIfNeeded: n >> (UInt64(i) * 8)) }
        return UUID(uuid: (byte(a, 0), byte(a, 1), byte(a, 2), byte(a, 3), byte(a, 4), byte(a, 5), byte(a, 6) & 15 | 0x40, byte(a, 7), byte(b, 0) & 63 | 0x80, byte(b, 1), byte(b, 2), byte(b, 3), byte(b, 4), byte(b, 5), byte(b, 6), byte(b, 7)))
    }
}

// MARK: Styles

extension MeasurementFormatUnitUsage where UnitType == UnitLength { public static var visibility: Self { Self("visiblty") } }
extension MeasurementFormatUnitUsage where UnitType == UnitSpeed { public static var wind: Self { Self("wind") } }

// MARK: Errors

extension CocoaError { public var affectedStores: [AnyObject]? { userInfo["NSAffectedStoresErrorKey"] as? [AnyObject] } }
extension MachError { public static var success: Code { Code(rawValue: 0) } }

// MARK: Regions by what they are

extension Locale.Region {
    /// A country, or one of the kinds of areas that are made of countries
    public struct Category: Hashable, Codable, Sendable, CustomDebugStringConvertible {
        private enum Kind: String, Codable { case world, continent, subcontinent, territory, grouping }
        private let kind: Kind
        private init(_ k: Kind) { kind = k }
        public static let world = Self(.world), continent = Self(.continent), subcontinent = Self(.subcontinent), territory = Self(.territory), grouping = Self(.grouping)
        public init(from d: any Decoder) throws { kind = try d.singleValueContainer().decode(Kind.self) }
        public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(kind) }
        public var debugDescription: String { kind.rawValue }
    }
    public var category: Category? {
        if identifier == "001" { return .world }
        if ["002", "009", "019", "142", "150"].contains(identifier) { return .continent }
        if identifier.utf8.first.map({ $0 < 58 }) == true || identifier == "QO" { return subRegions.isEmpty ? nil : containingRegion == nil ? .grouping : .subcontinent }
        return !subRegions.isEmpty ? .grouping : isISORegion ? .territory : nil
    }
    /// All that are of one kind
    public static func isoRegions(ofCategory c: Category) -> [Locale.Region] { isoRegions.filter { $0.category == c } }
    /// What of one kind lies in it, at any depth
    public func subRegions(ofCategory c: Category) -> [Locale.Region] {
        var out: [Locale.Region] = [], next = subRegions, seen: Set<String> = []
        while !next.isEmpty {
            let now = next.filter { seen.insert($0.identifier).inserted }
            out += now.filter { $0.category == c }
            next = now.flatMap(\.subRegions)
        }
        return out
    }
}

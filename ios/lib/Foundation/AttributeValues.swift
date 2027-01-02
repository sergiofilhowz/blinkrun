// The values of attributes between an AttributedString, where each key has a type of Swift's, and an NSAttributedString, where all are objects:
// which keys go over, and as what.

/// A module's own scope, which is known without being named: `UIKit._Looks` and `SwiftUI._Looks`, where the program has them
open class _LooksOfModule { open class var scope: any AttributeScope.Type { AttributeScopes.FoundationAttributes.self } }

extension AttributeScopes {
    /// What goes over when nobody says with which scope: the system's keys, and none of an app's own
    static let system: [String: any AttributedStringKey.Type] = {
        var all = FoundationAttributes.keys
        for more in [AccessibilityAttributes.keys, TranslationAttributes.keys] + ["UIKit._Looks", "SwiftUI._Looks"].compactMap({ (_classNamed($0) as? _LooksOfModule.Type)?.scope.keys }) { all.merge(more) { a, _ in a } }
        return all
    }()
}

/// An object of an NSAttributedString as the value that a key has in Swift, or nil if it's of another kind
private func taken<K: AttributedStringKey>(_: K.Type, _ v: Any) -> AnyHashable? {
    func made<O: ObjectiveCConvertibleAttributedStringKey>(_: O.Type) -> AnyHashable? { (v as? O.ObjectiveCValue).flatMap { try? O.value(for: $0) }.map { AnyHashable($0) } }
    if let own = K.self as? any ObjectiveCConvertibleAttributedStringKey.Type, let h = made(own) { return h }
    let object = v as? NSObject ?? boxed(v)
    if let h = object.map(unboxed) as? K.Value ?? v as? K.Value ?? object as? K.Value { return AnyHashable(h) }
    /// One that is a number or a word for Objective-C
    func raw<R: RawRepresentable>(_: R.Type) -> Any? { (object.map(unboxed) as? R.RawValue ?? v as? R.RawValue ?? object as? R.RawValue).flatMap { R(rawValue: $0) } }
    if let type = K.Value.self as? any RawRepresentable.Type, let h = raw(type) as? K.Value { return AnyHashable(h) }
    if K.Value.self == URL.self, let s = v as? String, let u = URL(string: s) { return AnyHashable(u) }
    return nil
}
/// The object that stands for a value
private func given(_ v: AnyHashable, _ key: (any AttributedStringKey.Type)?) -> Any {
    func made<O: ObjectiveCConvertibleAttributedStringKey>(_: O.Type) -> Any? { (v.base as? O.Value).flatMap { try? O.objectiveCValue(for: $0) } }
    if let own = key as? any ObjectiveCConvertibleAttributedStringKey.Type, let o = made(own) { return o }
    if let s = v.base as? any OptionSet { func raw<R: RawRepresentable>(_ r: R) -> Any { r.rawValue }; return boxed(raw(s)) ?? v.base }
    return boxed(v.base) ?? v.base
}

extension AttributeContainer {
    /// With what the keys have names for. What one of them has of another kind is left out, or an error where `strict` says so.
    init(_ d: [NSAttributedString.Key: Any], keys: [String: any AttributedStringKey.Type], strict: Bool) throws {
        for (k, v) in d {
            guard let key = keys[k.rawValue] else { continue }
            if let h = taken(key, v) { all[k.rawValue] = h; Bound.know(key) } else if strict { throw NSError(domain: NSCocoaErrorDomain, code: NSCoderInvalidValueError) }
        }
    }
    public init(_ d: [NSAttributedString.Key: Any]) { try! self.init(d, keys: AttributeScopes.system, strict: false) }
    public init<S: AttributeScope>(_ d: [NSAttributedString.Key: Any], including scope: S.Type) throws { try self.init(d, keys: S.keys, strict: true) }
    public init<S: AttributeScope>(_ d: [NSAttributedString.Key: Any], including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(d, including: S.self) }
}
extension Dictionary where Key == NSAttributedString.Key, Value == Any {
    init(_ c: AttributeContainer, keys: [String: any AttributedStringKey.Type]) {
        self.init()
        for (k, v) in c.all { if let key = keys[k] { self[NSAttributedString.Key(k)] = given(v, key) } }
    }
    public init(_ c: AttributeContainer) { self.init(c, keys: AttributeScopes.system) }
    public init<S: AttributeScope>(_ c: AttributeContainer, including scope: S.Type) throws { self.init(c, keys: S.keys) }
    public init<S: AttributeScope>(_ c: AttributeContainer, including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(c, including: S.self) }
}

extension AttributedString {
    public init(_ t: NSAttributedString) { try! self.init(t, keys: AttributeScopes.system, strict: false) }
    /// With only what a scope has names for.
    public init<S: AttributeScope>(_ t: NSAttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(t, including: S.self) }
    public init<S: AttributeScope>(_ t: NSAttributedString, including scope: S.Type) throws { try self.init(t, keys: S.keys, strict: true) }
    private init(_ t: NSAttributedString, keys: [String: any AttributedStringKey.Type], strict: Bool) throws {
        self.init()
        let s = t.string
        text = s
        text.makeContiguousUTF8()
        var i = s.startIndex, wrong: (any Error)?
        t.enumerateAttributes(in: NSRange(location: 0, length: t.length)) { a, r, _ in
            do {
                let look = try AttributeContainer(a, keys: keys, strict: strict)
                if parts.last?.look != look { parts.append(Part(start: s.utf8.distance(from: s.startIndex, to: i), look: look)) }
            } catch { wrong = wrong ?? error }
            i = s.utf16.index(i, offsetBy: r.length)
        }
        if let wrong { throw wrong }
        if !Bound.all.isEmpty { fit(0..<text.utf8.count) }
    }
}
extension NSAttributedString {
    convenience init(_ s: AttributedString, keys: [String: any AttributedStringKey.Type]) {
        let t = NSMutableAttributedString(string: s.text), u = s.utf16
        var at = 0
        for r in s.runs { let n = u.distance(from: r.range.lowerBound, to: r.range.upperBound); t.look([Key: Any](r.attributes, keys: keys), NSRange(location: at, length: n)); at += n }
        self.init(attributedString: t)
    }
    public convenience init(_ s: AttributedString) { self.init(s, keys: AttributeScopes.system) }
    public convenience init<S: AttributeScope>(_ s: AttributedString, including scope: S.Type) throws { self.init(s, keys: S.keys) }
    public convenience init<S: AttributeScope>(_ s: AttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(s, including: S.self) }
}

// MARK: Coding

/// Which attributes go with a text when it is written.
public struct AttributeScopeCodableConfiguration: Sendable { let keys: [String: any AttributedStringKey.Type] }
extension AttributeScope {
    public static var encodingConfiguration: AttributeScopeCodableConfiguration { AttributeScopeCodableConfiguration(keys: keys) }
    public static var decodingConfiguration: AttributeScopeCodableConfiguration { AttributeScopeCodableConfiguration(keys: keys) }
}
extension AttributeScopeCodableConfiguration { static var system: Self { Self(keys: AttributeScopes.system) } }

extension AttributeContainer: Codable, CodableWithConfiguration {
    public func encode(to e: any Encoder) throws { try encode(to: e, configuration: .system) }
    public init(from d: any Decoder) throws { try self.init(from: d, configuration: .system) }
    public func encode(to e: any Encoder, configuration g: AttributeScopeCodableConfiguration) throws {
        var c = e.container(keyedBy: LookName.self)
        func put<K: EncodableAttributedStringKey>(_: K.Type, _ v: AnyHashable) throws { if let v = v.base as? K.Value { try K.encode(v, to: c.superEncoder(forKey: LookName(stringValue: K.name))) } }
        for (k, v) in all { if let key = g.keys[k] as? any EncodableAttributedStringKey.Type { try put(key, v) } }
    }
    public init(from d: any Decoder, configuration g: AttributeScopeCodableConfiguration) throws {
        let c = try d.container(keyedBy: LookName.self)
        func take<K: DecodableAttributedStringKey>(_: K.Type, _ k: LookName) throws -> AnyHashable { AnyHashable(try K.decode(from: c.superDecoder(forKey: k))) }
        for k in c.allKeys { if let key = g.keys[k.stringValue] as? any DecodableAttributedStringKey.Type { all[k.stringValue] = try take(key, k); Bound.know(key) } }
    }
}
/// A text alone when it has no looks; else each stretch and its looks, one after the other, also where what makes two of them isn't written.
extension AttributedString: Codable, CodableWithConfiguration {
    private enum CodingKeys: String, CodingKey { case runs, attributeTable }
    public func encode(to e: any Encoder) throws { try encode(to: e, configuration: .system) }
    public init(from d: any Decoder) throws { try self.init(from: d, configuration: .system) }
    public func encode(to e: any Encoder, configuration g: AttributeScopeCodableConfiguration) throws {
        if parts.isEmpty || parts.count == 1 && parts[0].look.all.isEmpty { var c = e.singleValueContainer(); try c.encode(text); return }
        var c = e.unkeyedContainer()
        for (i, p) in parts.enumerated() { try c.encode(words(p.start, end(i))); try p.look.encode(to: c.superEncoder(), configuration: g) }
    }
    public init(from d: any Decoder, configuration g: AttributeScopeCodableConfiguration) throws {
        self.init()
        if let c = try? d.singleValueContainer(), let s = try? c.decode(String.self) { self.init(s); return }
        if var c = try? d.unkeyedContainer() {
            while !c.isAtEnd { let s = try c.decode(String.self); append(AttributedString(s, attributes: try AttributeContainer(from: try c.superDecoder(), configuration: g))) }
            return
        }
        let c = try d.container(keyedBy: CodingKeys.self)
        var r = try c.nestedUnkeyedContainer(forKey: .runs), t = try c.nestedUnkeyedContainer(forKey: .attributeTable), table: [AttributeContainer] = []
        while !t.isAtEnd { table.append(try AttributeContainer(from: t.superDecoder(), configuration: g)) }
        while !r.isAtEnd {
            let s = try r.decode(String.self), n = try r.decode(Int.self)
            guard table.indices.contains(n) else { throw DecodingError.dataCorruptedError(in: r, debugDescription: "Attribute table index \(n) is not within the bounds of the attribute table [0...\(table.count - 1)]") }
            append(AttributedString(s, attributes: table[n]))
        }
    }
}
extension CodableConfiguration where ConfigurationProvider: AttributeScope {
    public init(wrappedValue: T, from configurationProvider: KeyPath<AttributeScopes, ConfigurationProvider.Type>) { self.init(wrappedValue: wrappedValue) }
}

open class JSONDecoder: @unchecked Sendable {
    public enum DateDecodingStrategy: Sendable { case deferredToDate, secondsSince1970, millisecondsSince1970, iso8601, formatted(DateFormatter), custom(@Sendable (any Decoder) throws -> Date) }
    public enum DataDecodingStrategy: Sendable { case deferredToData, base64, custom(@Sendable (any Decoder) throws -> Data) }
    public enum NonConformingFloatDecodingStrategy: Sendable { case `throw`, convertFromString(positiveInfinity: String, negativeInfinity: String, nan: String) }
    public enum KeyDecodingStrategy: Sendable { case useDefaultKeys, convertFromSnakeCase, custom(@Sendable ([any CodingKey]) -> any CodingKey) }
    open var dateDecodingStrategy = DateDecodingStrategy.deferredToDate
    open var dataDecodingStrategy = DataDecodingStrategy.base64
    open var nonConformingFloatDecodingStrategy = NonConformingFloatDecodingStrategy.throw
    open var keyDecodingStrategy = KeyDecodingStrategy.useDefaultKeys
    open var userInfo: [CodingUserInfoKey: any Sendable] = [:]
    open var allowsJSON5 = false
    open var assumesTopLevelDictionary = false
    public init() {}

    open func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T { try decode(type, data, nil) }
    open func decode<T: DecodableWithConfiguration>(_ type: T.Type, from data: Data, configuration: T.DecodingConfiguration) throws -> T {
        let r = JSONReading(try text(data), self)
        return try type.init(from: r, configuration: configuration)
    }
    open func decode<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, from data: Data, configuration: C.Type) throws -> T where T.DecodingConfiguration == C.DecodingConfiguration { try decode(type, from: data, configuration: C.decodingConfiguration) }
    private func text(_ data: Data) throws -> JSONText {
        do { return try JSONText(data, old: false, five: allowsJSON5, top: assumesTopLevelDictionary) } catch { throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "The given data was not valid JSON.", underlyingError: error)) }
    }
    private func decode<T: Decodable>(_ type: T.Type, _ data: Data, _ nothing: Void?) throws -> T {
        let t = try text(data)
        do { return try JSONReading(t, self).decode(type, 0, nil, nil) } catch let e as NSError where e.domain == NSCocoaErrorDomain && e.code == 3840 && !(e.origin is DecodingError) { throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "The given data was not valid JSON.", underlyingError: e)) }
    }
    /// `first_name` is `firstName`; what is at the ends stays.
    static func fromSnake(_ s: String) -> String {
        let u = Array(s.utf8)
        guard let a = u.firstIndex(where: { $0 != 95 }), let b = u.lastIndex(where: { $0 != 95 }) else { return s }
        let words = u[a...b].split(separator: 95)
        guard words.count > 1 else { return s }
        var out = String(decoding: u[..<a], as: UTF8.self)
        for (i, w) in words.enumerated() { let w = String(decoding: w, as: UTF8.self); out += i == 0 ? w.lowercased() : w.capitalized }
        return out + String(decoding: u[(b + 1)...], as: UTF8.self)
    }
}

/// Where in the text one is: the keys from the top, the last one first.
final class CodingTrail {
    let key: any CodingKey, before: CodingTrail?
    init(_ key: any CodingKey, _ before: CodingTrail?) { (self.key, self.before) = (key, before) }
    static func path(_ t: CodingTrail?, _ last: (any CodingKey)? = nil) -> [any CodingKey] {
        var out: [any CodingKey] = last.map { [$0] } ?? [], t = t
        while let one = t { out.append(one.key); t = one.before }
        return out.reversed()
    }
}
struct IndexKey: CodingKey {
    let intValue: Int?, stringValue: String
    init(_ i: Int) { (intValue, stringValue) = (i, "Index \(i)") }
    init(name: String) { (intValue, stringValue) = (nil, name) }
    init?(intValue: Int) { self.init(intValue) }
    init?(stringValue: String) { self.init(name: stringValue) }
}

final class JSONReading: Decoder {
    let text: JSONText, options: JSONDecoder
    var at = 0, trail: CodingTrail?
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    var userInfo: [CodingUserInfoKey: Any] { options.userInfo }
    init(_ text: JSONText, _ options: JSONDecoder, at: Int = 0, _ trail: CodingTrail? = nil) { (self.text, self.options, self.at, self.trail) = (text, options, at, trail) }

    func found(_ i: Int) -> String {
        switch text.kind(i) {
        case JSONText.null: return "null"
        case JSONText.no, JSONText.yes: return "bool"
        case JSONText.text, JSONText.escaped: return "a string"
        case JSONText.whole, JSONText.real: return "number"
        case JSONText.list: return "an array"
        default: return "a dictionary"
        }
    }
    func mismatch<T>(_ type: T.Type, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) -> DecodingError {
        let path = CodingTrail.path(trail, key)
        // Apple's says nothing more of a decimal, and calls null another type for a Bool alone.
        if text.kind(i) != JSONText.null, type == Decimal.self { return .typeMismatch(type, .init(codingPath: path, debugDescription: "")) }
        if text.kind(i) == JSONText.null, type != Bool.self { return .valueNotFound(type, .init(codingPath: path, debugDescription: "Cannot get value of type \(type) -- found null value instead")) }
        return .typeMismatch(type, .init(codingPath: path, debugDescription: "Expected to decode \(type) but found \(found(i)) instead."))
    }
    private func bad(_ i: Int, whole: Bool = false) -> any Error {
        let said = text.written[i].map { String(decoding: text.bytes[$0], as: UTF8.self) } ?? text.digits(i)
        return text.bytes.withUnsafeBufferPointer { (text.wrong[i].flatMap { $0.forWhole && !whole ? nil : $0 } ?? JSONFault(text: "Number \(said) is not representable in Swift.", at: nil)).error($0) }
    }

    func int<T: FixedWidthInteger>(_ type: T.Type, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> T {
        let kind = text.kind(i)
        guard kind == JSONText.whole || kind == JSONText.real else { throw mismatch(type, i, trail, key) }
        if let v = text.int(i) { guard let r = T(exactly: v) else { throw bad(i, whole: true) }; return r }
        let said = text.digits(i)
        // JSON5's `0x1p3`, which is an 8 for who wants a whole number, and no number for everybody else
        if text.wrong[i] != nil, let r = text.written[i], text.bytes[r].contains(where: { $0 | 32 == 120 }), let v = Double(String(decoding: text.bytes[r], as: UTF8.self)), let whole = T(exactly: v) { return whole }
        if let v = T(said) { return v }
        if text.odd(i) != nil { throw bad(i, whole: true) }
        // `1.0` and `1e2` are whole numbers too.
        if kind == JSONText.real, let v = text.double(i) ?? Double(said), abs(v) < 9007199254740992, let r = T(exactly: v) { return r }
        if kind == JSONText.real, let d = Decimal(string: said, locale: nil), let r = T(d.description) { return r }
        throw bad(i, whole: true)
    }
    func double(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Double {
        switch text.kind(i) {
        case JSONText.whole, JSONText.real: guard let v = text.double(i), !text.isBetween(i) else { throw bad(i) }; return v
        case JSONText.text, JSONText.escaped: if case let .convertFromString(up, down, nan) = options.nonConformingFloatDecodingStrategy { let s = try text.string(i); if s == up { return .infinity }; if s == down { return -.infinity }; if s == nan { return .nan } }
        default: break
        }
        throw mismatch(Double.self, i, trail, key)
    }
    func float(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Float {
        switch text.kind(i) {
        case JSONText.whole, JSONText.real: if let v = text.odd(i) { return Float(v) }; guard let v = Float(text.digits(i)), v.isFinite, !text.isBetween(i), v != 0 || text.double(i) == 0 else { throw bad(i) }; return v
        case JSONText.text, JSONText.escaped: if case .convertFromString = options.nonConformingFloatDecodingStrategy, let v = try? double(i, trail, key) { return Float(v) }
        default: break
        }
        throw mismatch(Float.self, i, trail, key)
    }
    func bool(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Bool { let k = text.kind(i); guard k == JSONText.yes || k == JSONText.no else { throw mismatch(Bool.self, i, trail, key) }; return k == JSONText.yes }
    func string(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> String { let k = text.kind(i); guard k == JSONText.text || k == JSONText.escaped else { throw mismatch(String.self, i, trail, key) }; return try text.string(i) }

    func decode<T: Decodable>(_ type: T.Type, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> T {
        if type == Date.self { return try date(i, trail, key) as! T }
        if type == Data.self { return try data(i, trail, key) as! T }
        if type == URL.self {
            guard let u = URL(string: try string(i, trail, key)) else { throw DecodingError.dataCorrupted(.init(codingPath: CodingTrail.path(trail, key), debugDescription: "Invalid URL string.")) }
            return u as! T
        }
        if type == Decimal.self {
            guard text.kind(i) == JSONText.whole || text.kind(i) == JSONText.real else { throw mismatch(Decimal.self, i, trail, key) }
            if text.odd(i) != nil { return Decimal.nan as! T }
            guard let d = Decimal(string: text.digits(i), locale: nil), !d.isNaN, d != 0 || text.double(i) == 0 else { throw bad(i) }
            return d as! T
        }
        // The keys of a dictionary are what the text says, whatever happens to those of a type.
        if text.kind(i) == JSONText.object, let t = T.self as? any NamedDictionary.Type { return try t.read(self, i, trail, key) as! T }
        return try inside(i, trail, key) { try type.init(from: self) }
    }
    func inside<R>(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?, _ f: () throws -> R) rethrows -> R {
        let was = (at, self.trail)
        (at, self.trail) = (i, key.map { CodingTrail($0, trail) } ?? trail)
        defer { (at, self.trail) = was }
        return try f()
    }
    private func date(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Date {
        switch options.dateDecodingStrategy {
        case .deferredToDate: return Date(timeIntervalSinceReferenceDate: try double(i, trail, key))
        case .secondsSince1970: return Date(timeIntervalSince1970: try double(i, trail, key))
        case .millisecondsSince1970: return Date(timeIntervalSince1970: try double(i, trail, key) / 1000)
        case .iso8601:
            guard let d = ISODate.read(try string(i, trail, key)) else { throw DecodingError.dataCorrupted(.init(codingPath: self.codingPath, debugDescription: "Expected date string to be ISO8601-formatted.")) }
            return d
        case let .formatted(f):
            guard let d = f.date(from: try string(i, trail, key)) else { throw DecodingError.dataCorrupted(.init(codingPath: CodingTrail.path(trail, key), debugDescription: "Date string does not match format expected by formatter.")) }
            return d
        case let .custom(f): return try inside(i, trail, key) { try f(self) }
        }
    }
    private func data(_ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Data {
        switch options.dataDecodingStrategy {
        case .deferredToData: return try inside(i, trail, key) { try Data(from: self) }
        case .base64:
            guard let d = Data(base64Encoded: try string(i, trail, key)) else { throw DecodingError.dataCorrupted(.init(codingPath: CodingTrail.path(trail, key), debugDescription: "Encountered Data is not valid Base64.")) }
            return d
        case let .custom(f): return try inside(i, trail, key) { try f(self) }
        }
    }

    func container<K: CodingKey>(keyedBy: K.Type) throws -> KeyedDecodingContainer<K> { KeyedDecodingContainer(try JSONKeyed<K>(self, at, trail)) }
    func unkeyedContainer() throws -> any UnkeyedDecodingContainer { try JSONUnkeyed(self, at, trail) }
    func singleValueContainer() throws -> any SingleValueDecodingContainer { JSONSingle(r: self, i: at, trail: trail) }
}

/// `[String: Decodable]` and the same with values that are such.
protocol NamedDictionary { static func read(_ r: JSONReading, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Any }
extension Dictionary: NamedDictionary where Key == String, Value: Decodable {
    static func read(_ r: JSONReading, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Any {
        let t = r.text, n = t.count(i), trail = key.map { CodingTrail($0, trail) } ?? trail
        var out = [String: Value](minimumCapacity: n), at = i + 2
        for _ in 0..<n {
            let name = try t.string(at)
            at = t.after(at)
            if out[name] == nil { out[name] = try r.decode(Value.self, at, trail, IndexKey(name: name)) }
            at = t.after(at)
        }
        return out
    }
}

struct JSONSingle: SingleValueDecodingContainer {
    let r: JSONReading, i: Int, trail: CodingTrail?
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    func decodeNil() -> Bool { r.text.kind(i) == JSONText.null }
    func decode(_ t: Bool.Type) throws -> Bool { try r.bool(i, trail, nil) }
    func decode(_ t: String.Type) throws -> String { try r.string(i, trail, nil) }
    func decode(_ t: Double.Type) throws -> Double { try r.double(i, trail, nil) }
    func decode(_ t: Float.Type) throws -> Float { try r.float(i, trail, nil) }
    func decode(_ t: Int.Type) throws -> Int { try r.int(t, i, trail, nil) }
    func decode(_ t: Int8.Type) throws -> Int8 { try r.int(t, i, trail, nil) }
    func decode(_ t: Int16.Type) throws -> Int16 { try r.int(t, i, trail, nil) }
    func decode(_ t: Int32.Type) throws -> Int32 { try r.int(t, i, trail, nil) }
    func decode(_ t: Int64.Type) throws -> Int64 { try r.int(t, i, trail, nil) }
    func decode(_ t: UInt.Type) throws -> UInt { try r.int(t, i, trail, nil) }
    func decode(_ t: UInt8.Type) throws -> UInt8 { try r.int(t, i, trail, nil) }
    func decode(_ t: UInt16.Type) throws -> UInt16 { try r.int(t, i, trail, nil) }
    func decode(_ t: UInt32.Type) throws -> UInt32 { try r.int(t, i, trail, nil) }
    func decode(_ t: UInt64.Type) throws -> UInt64 { try r.int(t, i, trail, nil) }
    func decode<T: Decodable>(_ t: T.Type) throws -> T { try r.decode(t, i, trail, nil) }
}
extension JSONSingle: DecimalDecoder { func decimal() throws -> Decimal { try r.decode(Decimal.self, i, trail, nil) } }

struct JSONUnkeyed: UnkeyedDecodingContainer {
    let r: JSONReading, trail: CodingTrail?, all: Int
    private(set) var currentIndex = 0
    private var at: Int
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    var count: Int? { all }
    var isAtEnd: Bool { currentIndex >= all }
    init(_ r: JSONReading, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)? = nil) throws {
        guard r.text.kind(i) == JSONText.list else {
            if r.text.kind(i) == JSONText.null { throw DecodingError.valueNotFound([Any].self, .init(codingPath: CodingTrail.path(trail, key), debugDescription: "Cannot get unkeyed decoding container -- found null value instead")) }
            throw r.mismatch([Any].self, i, trail, key)
        }
        (self.r, self.trail, all, at) = (r, key.map { CodingTrail($0, trail) } ?? trail, r.text.count(i), i + 2)
    }
    private func here<T>(_ type: T.Type) throws -> Int {
        if currentIndex >= all { throw DecodingError.valueNotFound(type, .init(codingPath: CodingTrail.path(trail, IndexKey(currentIndex)), debugDescription: "Unkeyed container is at end.")) }
        return at
    }
    private mutating func step() { at = r.text.after(at); currentIndex += 1 }
    private var key: any CodingKey { IndexKey(currentIndex) }
    mutating func decodeNil() throws -> Bool { if r.text.kind(try here(Never.self)) == JSONText.null { step(); return true }; return false }
    // The key is only made for who fails: a list of numbers has no use for one each.
    private mutating func one<T>(_ t: T.Type, _ f: (Int, (any CodingKey)?) throws -> T) throws -> T {
        let i = try here(t)
        do { let v = try f(i, nil); step(); return v } catch is DecodingError { let v = try f(i, key); step(); return v }
    }
    mutating func decode(_ t: Bool.Type) throws -> Bool { let r = r, trail = trail; return try one(t) { try r.bool($0, trail, $1) } }
    mutating func decode(_ t: String.Type) throws -> String { let r = r, trail = trail; return try one(t) { try r.string($0, trail, $1) } }
    mutating func decode(_ t: Double.Type) throws -> Double { let r = r, trail = trail; return try one(t) { try r.double($0, trail, $1) } }
    mutating func decode(_ t: Float.Type) throws -> Float { let r = r, trail = trail; return try one(t) { try r.float($0, trail, $1) } }
    private mutating func int<T: FixedWidthInteger>(_ t: T.Type) throws -> T { let r = r, trail = trail; return try one(t) { try r.int(t, $0, trail, $1) } }
    mutating func decode(_ t: Int.Type) throws -> Int { try int(t) }
    mutating func decode(_ t: Int8.Type) throws -> Int8 { try int(t) }
    mutating func decode(_ t: Int16.Type) throws -> Int16 { try int(t) }
    mutating func decode(_ t: Int32.Type) throws -> Int32 { try int(t) }
    mutating func decode(_ t: Int64.Type) throws -> Int64 { try int(t) }
    mutating func decode(_ t: UInt.Type) throws -> UInt { try int(t) }
    mutating func decode(_ t: UInt8.Type) throws -> UInt8 { try int(t) }
    mutating func decode(_ t: UInt16.Type) throws -> UInt16 { try int(t) }
    mutating func decode(_ t: UInt32.Type) throws -> UInt32 { try int(t) }
    mutating func decode(_ t: UInt64.Type) throws -> UInt64 { try int(t) }
    mutating func decode<T: Decodable>(_ t: T.Type) throws -> T { let v = try r.decode(t, try here(t), trail, key); step(); return v }
    mutating func nestedContainer<K: CodingKey>(keyedBy: K.Type) throws -> KeyedDecodingContainer<K> { let c = try JSONKeyed<K>(r, try here(KeyedDecodingContainer<K>.self), trail, key); step(); return KeyedDecodingContainer(c) }
    mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer { let c = try JSONUnkeyed(r, try here((any UnkeyedDecodingContainer).self), trail, key); step(); return c }
    mutating func superDecoder() throws -> any Decoder { let d = JSONReading(r.text, r.options, at: try here((any Decoder).self), CodingTrail(key, trail)); step(); return d }
}

/// What an object has, found by name. Keys mostly are asked for in the order they are written in, and so the search goes on from the last one.
final class JSONFields {
    let text: JSONText, first: Int, all: Int
    private var next: Int, left: Int
    private var named: [String: Int]?
    init(_ text: JSONText, _ i: Int, _ names: [String: Int]?) { (self.text, first, all, next, left, named) = (text, i + 2, text.count(i), i + 2, text.count(i), names) }
    func find(_ name: String) -> Int? {
        if let named { return named[name] }
        if all > 24 {
            var made = [String: Int](minimumCapacity: all), at = first
            for _ in 0..<all { let v = text.after(at); if let s = try? text.string(at), made[s] == nil { made[s] = v }; at = text.after(v) }
            named = made
            return made[name]
        }
        // Of a name that comes twice the first is meant. It is only looked for from the start when the search went past it.
        var at = next, n = left
        for turn in 0..<2 {
            while n > 0 {
                let v = text.after(at)
                if text.isSaid(at, name) { if turn == 0 { let found = v; next = text.after(v); left = n - 1; return earlier(name, at) ?? found }; return v }
                at = text.after(v); n -= 1
            }
            at = first; n = all - left
        }
        return nil
    }
    private func earlier(_ name: String, _ end: Int) -> Int? {
        var at = first
        while at < end { let v = text.after(at); if text.count(at) == name.utf8.count, text.isSaid(at, name) { return v }; at = text.after(v) }
        return nil
    }
    var names: [String] {
        if let named { return Array(named.keys) }
        var out: [String] = [], at = first
        for _ in 0..<all { if let s = try? text.string(at) { out.append(s) }; at = text.after(text.after(at)) }
        return out
    }
}

struct JSONKeyed<Key: CodingKey>: KeyedDecodingContainerProtocol {
    let r: JSONReading, trail: CodingTrail?, fields: JSONFields
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    init(_ r: JSONReading, _ i: Int, _ trail: CodingTrail?, _ key: (any CodingKey)? = nil) throws {
        guard r.text.kind(i) == JSONText.object else {
            if r.text.kind(i) == JSONText.null { throw DecodingError.valueNotFound([String: Any].self, .init(codingPath: CodingTrail.path(trail, key), debugDescription: "Cannot get keyed decoding container -- found null value instead")) }
            throw r.mismatch([String: Any].self, i, trail, key)
        }
        let trail = key.map { CodingTrail($0, trail) } ?? trail
        (self.r, self.trail) = (r, trail)
        var change: ((String) -> String)?
        switch r.options.keyDecodingStrategy {
        case .useDefaultKeys: break
        case .convertFromSnakeCase: change = JSONDecoder.fromSnake
        case let .custom(f): change = { f(CodingTrail.path(trail, IndexKey(name: $0))).stringValue }
        }
        guard let change else { fields = JSONFields(r.text, i, nil); return }
        var made = [String: Int](minimumCapacity: r.text.count(i)), at = i + 2
        for _ in 0..<r.text.count(i) { let v = r.text.after(at), s = change(try r.text.string(at)); if made[s] == nil { made[s] = v }; at = r.text.after(v) }
        fields = JSONFields(r.text, i, made)
    }
    var allKeys: [Key] { fields.names.compactMap { Key(stringValue: $0) } }
    func contains(_ k: Key) -> Bool { fields.find(k.stringValue) != nil }
    private func at(_ k: any CodingKey) throws -> Int {
        guard let i = fields.find(k.stringValue) else { throw DecodingError.keyNotFound(k, .init(codingPath: codingPath, debugDescription: "No value associated with key \(k) (\"\(k.stringValue)\").")) }
        return i
    }
    func decodeNil(forKey k: Key) throws -> Bool { r.text.kind(try at(k)) == JSONText.null }
    func decode(_ t: Bool.Type, forKey k: Key) throws -> Bool { try r.bool(try at(k), trail, k) }
    func decode(_ t: String.Type, forKey k: Key) throws -> String { try r.string(try at(k), trail, k) }
    func decode(_ t: Double.Type, forKey k: Key) throws -> Double { try r.double(try at(k), trail, k) }
    func decode(_ t: Float.Type, forKey k: Key) throws -> Float { try r.float(try at(k), trail, k) }
    func decode(_ t: Int.Type, forKey k: Key) throws -> Int { try r.int(t, try at(k), trail, k) }
    func decode(_ t: Int8.Type, forKey k: Key) throws -> Int8 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: Int16.Type, forKey k: Key) throws -> Int16 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: Int32.Type, forKey k: Key) throws -> Int32 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: Int64.Type, forKey k: Key) throws -> Int64 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: UInt.Type, forKey k: Key) throws -> UInt { try r.int(t, try at(k), trail, k) }
    func decode(_ t: UInt8.Type, forKey k: Key) throws -> UInt8 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: UInt16.Type, forKey k: Key) throws -> UInt16 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: UInt32.Type, forKey k: Key) throws -> UInt32 { try r.int(t, try at(k), trail, k) }
    func decode(_ t: UInt64.Type, forKey k: Key) throws -> UInt64 { try r.int(t, try at(k), trail, k) }
    func decode<T: Decodable>(_ t: T.Type, forKey k: Key) throws -> T { try r.decode(t, try at(k), trail, k) }
    func decodeIfPresent<T: Decodable>(_ t: T.Type, forKey k: Key) throws -> T? {
        guard let i = fields.find(k.stringValue), r.text.kind(i) != JSONText.null else { return nil }
        return try r.decode(t, i, trail, k)
    }
    func nestedContainer<K: CodingKey>(keyedBy: K.Type, forKey k: Key) throws -> KeyedDecodingContainer<K> { KeyedDecodingContainer(try JSONKeyed<K>(r, try at(k), trail, k)) }
    func nestedUnkeyedContainer(forKey k: Key) throws -> any UnkeyedDecodingContainer { try JSONUnkeyed(r, try at(k), trail, k) }
    /// One that isn't there reads as null.
    private func above(_ k: any CodingKey) -> any Decoder {
        guard let i = fields.find(k.stringValue) else { return JSONReading(try! JSONText(Data("null".utf8), old: false), r.options, at: 0, CodingTrail(k, trail)) }
        return JSONReading(r.text, r.options, at: i, CodingTrail(k, trail))
    }
    func superDecoder() throws -> any Decoder { above(IndexKey(name: "super")) }
    func superDecoder(forKey k: Key) throws -> any Decoder { above(k) }
}

// MARK: Encoding

open class JSONEncoder: @unchecked Sendable {
    public struct OutputFormatting: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let prettyPrinted = Self(rawValue: 1), sortedKeys = Self(rawValue: 2), withoutEscapingSlashes = Self(rawValue: 8)
    }
    public enum DateEncodingStrategy: Sendable { case deferredToDate, secondsSince1970, millisecondsSince1970, iso8601, formatted(DateFormatter), custom(@Sendable (Date, any Encoder) throws -> Void) }
    public enum DataEncodingStrategy: Sendable { case deferredToData, base64, custom(@Sendable (Data, any Encoder) throws -> Void) }
    public enum NonConformingFloatEncodingStrategy: Sendable { case `throw`, convertToString(positiveInfinity: String, negativeInfinity: String, nan: String) }
    public enum KeyEncodingStrategy: Sendable { case useDefaultKeys, convertToSnakeCase, custom(@Sendable ([any CodingKey]) -> any CodingKey) }
    open var outputFormatting: OutputFormatting = []
    open var dateEncodingStrategy = DateEncodingStrategy.deferredToDate
    open var dataEncodingStrategy = DataEncodingStrategy.base64
    open var nonConformingFloatEncodingStrategy = NonConformingFloatEncodingStrategy.throw
    open var keyEncodingStrategy = KeyEncodingStrategy.useDefaultKeys
    open var userInfo: [CodingUserInfoKey: any Sendable] = [:]
    public init() {}

    open func encode<T: Encodable>(_ value: T) throws -> Data {
        let w = JSONWriting(self, nil)
        guard let part = try w.part(value, nil, nil) else { throw EncodingError.invalidValue(value, .init(codingPath: [], debugDescription: "Top-level \(T.self) did not encode any values.")) }
        return finished(part)
    }
    open func encode<T: EncodableWithConfiguration>(_ value: T, configuration: T.EncodingConfiguration) throws -> Data {
        let w = JSONWriting(self, nil)
        try value.encode(to: w, configuration: configuration)
        guard let part = w.made else { throw EncodingError.invalidValue(value, .init(codingPath: [], debugDescription: "Top-level \(T.self) did not encode any values.")) }
        return finished(part)
    }
    open func encode<T: EncodableWithConfiguration, C: EncodingConfigurationProviding>(_ value: T, configuration: C.Type) throws -> Data where T.EncodingConfiguration == C.EncodingConfiguration { try encode(value, configuration: C.encodingConfiguration) }
    private func finished(_ part: JSONPart) -> Data {
        var o = JSONOutput(outputFormatting)
        part.write(&o, outputFormatting.contains(.sortedKeys))
        return Data(o.bytes)
    }
    /// `myURLValue` is `my_url_value`.
    static func toSnake(_ s: String) -> String {
        let u = Array(s.unicodeScalars)
        var out = String.UnicodeScalarView()
        for (i, c) in u.enumerated() {
            let up = c.properties.isUppercase
            if up, i > 0 {
                let after = u[i - 1].properties.isUppercase
                if !after || i + 1 < u.count && !u[i + 1].properties.isUppercase && u[i + 1].properties.isLowercase { out.append("_") }
            }
            if up { out += c.properties.lowercaseMapping.unicodeScalars } else { out.append(c) }
        }
        return String(out)
    }
}

enum JSONPart {
    case null, bool(Bool), int(Int64), raw(String), text(String), list(JSONList), object(JSONObject)
    func write(_ o: inout JSONOutput, _ sorted: Bool) {
        switch self {
        case .null: o.raw("null")
        case let .bool(b): o.raw(b ? "true" : "false")
        case let .int(v): o.int(v)
        case let .raw(s): o.raw(s)
        case let .text(s): o.string(s)
        case let .list(l):
            o.open(91)
            var first = true
            for v in l.all { o.next(first: first); first = false; v.write(&o, sorted) }
            o.close(93)
        case let .object(d):
            o.open(123)
            var first = true
            for i in sorted ? d.keys.indices.sorted(by: { d.keys[$0] < d.keys[$1] }) : Array(d.keys.indices) { o.next(first: first); first = false; o.string(d.keys[i]); o.colon(); d.values[i].write(&o, sorted) }
            o.close(125)
        }
    }
}
final class JSONList { var all: [JSONPart] = [] }
final class JSONObject {
    private(set) var keys: [String] = [], values: [JSONPart] = []
    private var index: [String: Int]?
    subscript(_ k: String) -> JSONPart? {
        get { place(k).map { values[$0] } }
        set {
            guard let v = newValue else { return }
            if let i = place(k) { values[i] = v; return }
            keys.append(k); values.append(v)
            if index != nil { index![k] = keys.count - 1 } else if keys.count == 24 { index = Dictionary(uniqueKeysWithValues: keys.enumerated().map { ($1, $0) }) }
        }
    }
    private func place(_ k: String) -> Int? { if let index { return index[k] }; return keys.firstIndex(of: k) }
}

final class JSONWriting: Encoder {
    let options: JSONEncoder
    var trail: CodingTrail?, made: JSONPart?
    /// Where what is made goes at once, for one that was given away; what is made for a part of it, `within` it, goes there with the whole.
    let place: ((JSONPart) -> Void)?
    private var within = 0
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    var userInfo: [CodingUserInfoKey: Any] { options.userInfo }
    init(_ options: JSONEncoder, _ trail: CodingTrail?, _ place: ((JSONPart) -> Void)? = nil) { (self.options, self.trail, self.place) = (options, trail, place) }
    func put(_ p: JSONPart) { made = p; if within == 0 { place?(p) } }

    func container<K: CodingKey>(keyedBy: K.Type) -> KeyedEncodingContainer<K> {
        let o: JSONObject
        if case let .object(had)? = made { o = had } else { precondition(made == nil, "Attempt to push new keyed encoding container when already previously encoded at this path."); o = JSONObject(); put(.object(o)) }
        return KeyedEncodingContainer(JSONKeyedOut<K>(w: self, trail: trail, own: trail, o: o))
    }
    func unkeyedContainer() -> any UnkeyedEncodingContainer {
        let l: JSONList
        if case let .list(had)? = made { l = had } else { precondition(made == nil, "Attempt to push new unkeyed encoding container when already previously encoded at this path."); l = JSONList(); put(.list(l)) }
        return JSONUnkeyedOut(w: self, trail: trail, own: trail, l: l)
    }
    func singleValueContainer() -> any SingleValueEncodingContainer { JSONSingleOut(w: self, trail: trail) }

    func number(_ v: Double, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> JSONPart {
        guard v.isFinite else { return try odd(v, v, trail, key) }
        if v == v.rounded(), abs(v) < 1e15, v != 0 || v.sign == .plus { return .int(Int64(v)) }
        return .raw(JSONWriting.short("\(v)"))
    }
    func number(_ v: Float, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> JSONPart { v.isFinite ? .raw(JSONWriting.short("\(v)")) : try odd(Double(v), v, trail, key) }
    private static func short(_ s: String) -> String { s.hasSuffix(".0") ? String(s.dropLast(2)) : s }
    private func odd<T: BinaryFloatingPoint>(_ v: Double, _ own: T, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> JSONPart {
        if case let .convertToString(up, down, nan) = options.nonConformingFloatEncodingStrategy { return .text(v.isNaN ? nan : v > 0 ? up : down) }
        throw EncodingError.invalidValue(own, .init(codingPath: CodingTrail.path(trail, key), debugDescription: "Unable to encode \(T.self).\(v.isNaN ? "nan" : v > 0 ? "inf" : "-inf") directly in JSON."))
    }
    func name(_ k: any CodingKey, _ trail: CodingTrail?) -> String {
        switch options.keyEncodingStrategy {
        case .useDefaultKeys: return k.stringValue
        case .convertToSnakeCase: return JSONEncoder.toSnake(k.stringValue)
        case let .custom(f): return f(CodingTrail.path(trail, k)).stringValue
        }
    }

    /// nil when a value said nothing.
    func part<T: Encodable>(_ v: T, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> JSONPart? {
        if let d = v as? Date { return try date(d, trail, key) }
        if let d = v as? Data {
            switch options.dataEncodingStrategy {
            case .deferredToData: break
            case .base64: return .text(d.base64EncodedString())
            case let .custom(f): return try inside(trail, key) { try f(d, self) } ?? .object(JSONObject())
            }
        }
        if let u = v as? URL { return .text(u.absoluteString) }
        if let d = v as? Decimal { return .raw(d.description) }
        if let all = v as? any PlainNumbers { let l = JSONList(); l.all = try all.parts(self, key.map { CodingTrail($0, trail) } ?? trail); return .list(l) }
        if let all = v as? any NamedEncodables { return .object(try all.object(self, key.map { CodingTrail($0, trail) } ?? trail)) }
        return try inside(trail, key) { try v.encode(to: self) }
    }
    private func inside(_ trail: CodingTrail?, _ key: (any CodingKey)?, _ f: () throws -> Void) throws -> JSONPart? {
        let was = (self.trail, made)
        (self.trail, made) = (key.map { CodingTrail($0, trail) } ?? trail, nil)
        within += 1
        defer { (self.trail, made) = was; within -= 1 }
        try f()
        return made
    }
    private func date(_ d: Date, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> JSONPart? {
        switch options.dateEncodingStrategy {
        case .deferredToDate: return try number(d.timeIntervalSinceReferenceDate, trail, key)
        case .secondsSince1970: return try number(d.timeIntervalSince1970, trail, key)
        case .millisecondsSince1970: return try number(1000 * d.timeIntervalSince1970, trail, key)
        case .iso8601: return .text(ISODate.text(d))
        case let .formatted(f): return .text(f.string(from: d))
        case let .custom(f): return try inside(trail, key) { try f(d, self) } ?? .object(JSONObject())
        }
    }
}
/// Lists of numbers and the like, which need no container; and dictionaries by name, whose keys stay as they are.
protocol PlainNumbers { func parts(_ w: JSONWriting, _ trail: CodingTrail?) throws -> [JSONPart] }
extension Array: PlainNumbers where Element: PlainPart { func parts(_ w: JSONWriting, _ trail: CodingTrail?) throws -> [JSONPart] { try map { try $0.part(w, trail) } } }
protocol PlainPart: Encodable { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart }
extension Double: PlainPart { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart { try w.number(self, trail, nil) } }
extension Float: PlainPart { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart { try w.number(self, trail, nil) } }
extension Int: PlainPart { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart { .int(Int64(self)) } }
extension UInt8: PlainPart { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart { .int(Int64(self)) } }
extension String: PlainPart { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart { .text(self) } }
extension Bool: PlainPart { func part(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONPart { .bool(self) } }
protocol NamedEncodables { func object(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONObject }
extension Dictionary: NamedEncodables where Key == String, Value: Encodable {
    func object(_ w: JSONWriting, _ trail: CodingTrail?) throws -> JSONObject {
        let o = JSONObject()
        for (k, v) in self { o[k] = try w.part(v, trail, IndexKey(name: k)) ?? .object(JSONObject()) }
        return o
    }
}

struct JSONSingleOut: SingleValueEncodingContainer {
    let w: JSONWriting, trail: CodingTrail?
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    func encodeNil() throws { w.put(.null) }
    func encode(_ v: Bool) throws { w.put(.bool(v)) }
    func encode(_ v: String) throws { w.put(.text(v)) }
    func encode(_ v: Double) throws { w.put(try w.number(v, trail, nil)) }
    func encode(_ v: Float) throws { w.put(try w.number(v, trail, nil)) }
    func encode(_ v: Int) throws { w.put(.int(Int64(v))) }
    func encode(_ v: Int8) throws { w.put(.int(Int64(v))) }
    func encode(_ v: Int16) throws { w.put(.int(Int64(v))) }
    func encode(_ v: Int32) throws { w.put(.int(Int64(v))) }
    func encode(_ v: Int64) throws { w.put(.int(v)) }
    func encode(_ v: UInt) throws { w.put(.raw(v.description)) }
    func encode(_ v: UInt8) throws { w.put(.int(Int64(v))) }
    func encode(_ v: UInt16) throws { w.put(.int(Int64(v))) }
    func encode(_ v: UInt32) throws { w.put(.int(Int64(v))) }
    func encode(_ v: UInt64) throws { w.put(.raw(v.description)) }
    func encode<T: Encodable>(_ v: T) throws { if let p = try w.part(v, trail, nil) { w.put(p) } }
}
extension JSONSingleOut: DecimalEncoder { func write(_ d: Decimal) throws { w.put(.raw(d.description)) } }

/// `own` is where a container is. What it is given is where the encoder is: a container within another isn't in that, and so does Apple's.
struct JSONUnkeyedOut: UnkeyedEncodingContainer {
    let w: JSONWriting, trail: CodingTrail?, own: CodingTrail?, l: JSONList
    var codingPath: [any CodingKey] { CodingTrail.path(own) }
    var count: Int { l.all.count }
    private var key: any CodingKey { IndexKey(l.all.count) }
    func encodeNil() throws { l.all.append(.null) }
    func encode(_ v: Bool) throws { l.all.append(.bool(v)) }
    func encode(_ v: String) throws { l.all.append(.text(v)) }
    func encode(_ v: Double) throws { l.all.append(v.isFinite ? try w.number(v, trail, nil) : try w.number(v, trail, key)) }
    func encode(_ v: Float) throws { l.all.append(v.isFinite ? try w.number(v, trail, nil) : try w.number(v, trail, key)) }
    func encode(_ v: Int) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: Int8) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: Int16) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: Int32) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: Int64) throws { l.all.append(.int(v)) }
    func encode(_ v: UInt) throws { l.all.append(.raw(v.description)) }
    func encode(_ v: UInt8) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: UInt16) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: UInt32) throws { l.all.append(.int(Int64(v))) }
    func encode(_ v: UInt64) throws { l.all.append(.raw(v.description)) }
    func encode<T: Encodable>(_ v: T) throws { l.all.append(try w.part(v, trail, key) ?? .object(JSONObject())) }
    func nestedContainer<K: CodingKey>(keyedBy: K.Type) -> KeyedEncodingContainer<K> { let o = JSONObject(), t = CodingTrail(key, own); l.all.append(.object(o)); return KeyedEncodingContainer(JSONKeyedOut<K>(w: w, trail: trail, own: t, o: o)) }
    func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer { let n = JSONList(), t = CodingTrail(key, own); l.all.append(.list(n)); return JSONUnkeyedOut(w: w, trail: trail, own: t, l: n) }
    func superEncoder() -> any Encoder { let i = l.all.count, t = CodingTrail(key, trail), l = l; l.all.append(.object(JSONObject())); return JSONWriting(w.options, t) { l.all[i] = $0 } }
}

struct JSONKeyedOut<Key: CodingKey>: KeyedEncodingContainerProtocol {
    let w: JSONWriting, trail: CodingTrail?, own: CodingTrail?, o: JSONObject
    var codingPath: [any CodingKey] { CodingTrail.path(own) }
    private func put(_ p: JSONPart, _ k: Key) { o[w.name(k, own)] = p }
    func encodeNil(forKey k: Key) throws { put(.null, k) }
    func encode(_ v: Bool, forKey k: Key) throws { put(.bool(v), k) }
    func encode(_ v: String, forKey k: Key) throws { put(.text(v), k) }
    func encode(_ v: Double, forKey k: Key) throws { put(try w.number(v, trail, k), k) }
    func encode(_ v: Float, forKey k: Key) throws { put(try w.number(v, trail, k), k) }
    func encode(_ v: Int, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: Int8, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: Int16, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: Int32, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: Int64, forKey k: Key) throws { put(.int(v), k) }
    func encode(_ v: UInt, forKey k: Key) throws { put(.raw(v.description), k) }
    func encode(_ v: UInt8, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: UInt16, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: UInt32, forKey k: Key) throws { put(.int(Int64(v)), k) }
    func encode(_ v: UInt64, forKey k: Key) throws { put(.raw(v.description), k) }
    func encode<T: Encodable>(_ v: T, forKey k: Key) throws { put(try w.part(v, trail, k) ?? .object(JSONObject()), k) }
    func nestedContainer<K: CodingKey>(keyedBy: K.Type, forKey k: Key) -> KeyedEncodingContainer<K> {
        let name = w.name(k, own), n: JSONObject
        if case let .object(had)? = o[name] { n = had } else { n = JSONObject(); o[name] = .object(n) }
        return KeyedEncodingContainer(JSONKeyedOut<K>(w: w, trail: trail, own: CodingTrail(k, own), o: n))
    }
    func nestedUnkeyedContainer(forKey k: Key) -> any UnkeyedEncodingContainer {
        let name = w.name(k, own), n: JSONList
        if case let .list(had)? = o[name] { n = had } else { n = JSONList(); o[name] = .list(n) }
        return JSONUnkeyedOut(w: w, trail: trail, own: CodingTrail(k, own), l: n)
    }
    private func above(_ k: any CodingKey, _ name: String) -> any Encoder { let o = o; o[name] = .object(JSONObject()); return JSONWriting(w.options, CodingTrail(k, trail)) { o[name] = $0 } }
    func superEncoder() -> any Encoder { above(IndexKey(name: "super"), "super") }
    func superEncoder(forKey k: Key) -> any Encoder { above(k, w.name(k, own)) }
}

/// The one that JSON has, `2024-01-02T03:04:05Z`, without a formatter.
enum ISODate {
    static func text(_ d: Date) -> String {
        let s = d.seconds, day = Civil.floor(s, 86400), left = s - day * 86400, (y, m, dd) = Civil.date(day, julian: true)
        var o: [UInt8] = []
        o.reserveCapacity(20)
        Civil.put(y, 4, &o); o.append(45); Civil.put(m, 2, &o); o.append(45); Civil.put(dd, 2, &o); o.append(84)
        Civil.put(left / 3600, 2, &o); o.append(58); Civil.put(left / 60 % 60, 2, &o); o.append(58); Civil.put(left % 60, 2, &o); o.append(90)
        return String(decoding: o, as: UTF8.self)
    }
    /// `2024-03-05T14:07:09Z` at once, and whatever else would do in the long way.
    static func read(_ s: String) -> Date? {
        let b = Array(s.utf8)
        func two(_ i: Int) -> Int { let x = b[i] &- 48, y = b[i + 1] &- 48; return x < 10 && y < 10 ? Int(x) * 10 + Int(y) : 10000 }
        if b.count == 20, b[4] == 45, b[7] == 45, b[10] == 84, b[13] == 58, b[16] == 58, b[19] == 90 {
            let y = two(0) * 100 + two(2), m = two(5), d = two(8), h = two(11), min = two(14), sec = two(17)
            if y > 1582, y < 10000, m >= 1, m <= 12, d >= 1, d <= 28, h < 24, min < 60, sec < 60 { return Date(timeIntervalSinceReferenceDate: Double(Civil.day(y, m, d, julian: false) * 86400 + h * 3600 + min * 60 + sec)) }
        }
        var r = ISOReader(b, [.withInternetDateTime], .gmt, strict: true)
        return r.date()
    }
}

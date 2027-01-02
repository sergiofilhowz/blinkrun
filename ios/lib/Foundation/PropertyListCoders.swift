open class PropertyListEncoder: @unchecked Sendable {
    open var outputFormat = PropertyListSerialization.PropertyListFormat.binary
    open var userInfo: [CodingUserInfoKey: any Sendable] = [:]
    public init() {}
    open func encode<T: Encodable>(_ value: T) throws -> Data { try data(value) { try $0.part(value, nil, nil) } }
    open func encode<T: EncodableWithConfiguration>(_ value: T, configuration: T.EncodingConfiguration) throws -> Data { try data(value) { try value.encode(to: $0, configuration: configuration); return $0.made } }
    open func encode<T: EncodableWithConfiguration, C: EncodingConfigurationProviding>(_ value: T, configuration: C.Type) throws -> Data where T.EncodingConfiguration == C.EncodingConfiguration { try encode(value, configuration: C.encodingConfiguration) }
    private func data(_ value: Any, _ write: (PlistWriting) throws -> Any?) throws -> Data {
        func no(_ why: String) -> EncodingError {
            .invalidValue(value, .init(codingPath: [], debugDescription: "Unable to encode the given top-level value as a property list", underlyingError: EncodingError.invalidValue(value, .init(codingPath: [], debugDescription: "Top-level \(type(of: value)) \(why)"))))
        }
        guard let v = try write(PlistWriting(self, nil)) else { throw no("did not encode any values.") }
        guard v is PlistList || v is PlistDict else {
            throw no("encoded as \(v is String ? "string" : v is Date ? "date" : (v as? NSNumber)?.isBool ?? false ? "boolean" : v is Data ? "data" : "number") property list fragment.")
        }
        return try PropertyListSerialization.data(fromPropertyList: PlistWriting.plain(v), format: outputFormat, options: 0)
    }
}
final class PlistList { var all: [Any] = [] }
final class PlistDict { var all: [String: Any] = [:] }

final class PlistWriting: Encoder {
    let options: PropertyListEncoder
    /// What is made isn't a file but a dictionary in memory, with what such a one may hold.
    fileprivate var inMemory = false
    var trail: CodingTrail?, made: Any?
    let place: ((Any) -> Void)?
    private var within = 0
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    var userInfo: [CodingUserInfoKey: Any] { options.userInfo }
    init(_ o: PropertyListEncoder, _ t: CodingTrail?, _ p: ((Any) -> Void)? = nil) { (options, trail, place) = (o, t, p) }
    func put(_ v: Any) { made = v; if within == 0 { place?(v) } }
    static func plain(_ v: Any) -> Any {
        if let l = v as? PlistList { return l.all.map(plain) }
        if let d = v as? PlistDict { return d.all.mapValues(plain) }
        return v
    }
    func container<K: CodingKey>(keyedBy: K.Type) -> KeyedEncodingContainer<K> { let o = made as? PlistDict ?? PlistDict(); put(o); return KeyedEncodingContainer(PlistKeyedOut<K>(w: self, trail: trail, own: trail, o: o)) }
    func unkeyedContainer() -> any UnkeyedEncodingContainer { let l = made as? PlistList ?? PlistList(); put(l); return PlistUnkeyedOut(w: self, trail: trail, own: trail, l: l) }
    func singleValueContainer() -> any SingleValueEncodingContainer { PlistSingleOut(w: self, trail: trail) }
    func part<T: Encodable>(_ v: T, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> Any? {
        if v is Date || v is Data || v is String { return v }
        if inMemory {
            if v is URL { return v }
            if let d = v as? Decimal { return NSDecimalNumber(decimal: d) }
            if let x = v as? Double ?? (v as? Float).map(Double.init), !x.isFinite {
                throw EncodingError.invalidValue(v, .init(codingPath: CodingTrail.path(trail, key), debugDescription: "Unable to encode \(type(of: v)).\(x.isNaN ? "nan" : x > 0 ? "infinity" : "-infinity") directly in JSON. Use DictionaryEncoder.NonConformingFloatEncodingStrategy.convertToString to specify how the value should be encoded."))
            }
        }
        if let n = boxed(v) as? NSNumber, !(v is CGFloat), !n.isDecimal { return n }
        let was = (self.trail, made)
        (self.trail, made) = (key.map { CodingTrail($0, trail) } ?? trail, nil)
        within += 1
        defer { (self.trail, made) = was; within -= 1 }
        try v.encode(to: self)
        return made
    }
}
struct PlistSingleOut: SingleValueEncodingContainer {
    let w: PlistWriting, trail: CodingTrail?
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    mutating func encodeNil() throws { w.put("$null") }
    mutating func encode<T: Encodable>(_ v: T) throws { if let p = try w.part(v, trail, nil) { w.put(p) } }
}
/// `own` is where a container is. What it is given is where the encoder is: a container within another isn't in that, and so does Apple's.
struct PlistUnkeyedOut: UnkeyedEncodingContainer {
    let w: PlistWriting, trail: CodingTrail?, own: CodingTrail?, l: PlistList
    var codingPath: [any CodingKey] { CodingTrail.path(own) }
    var count: Int { l.all.count }
    mutating func encodeNil() throws { l.all.append("$null") }
    mutating func encode<T: Encodable>(_ v: T) throws { l.all.append(try w.part(v, trail, IndexKey(l.all.count)) ?? PlistDict()) }
    mutating func nestedContainer<K: CodingKey>(keyedBy: K.Type) -> KeyedEncodingContainer<K> { let o = PlistDict(), t = CodingTrail(IndexKey(l.all.count), own); l.all.append(o); return KeyedEncodingContainer(PlistKeyedOut<K>(w: w, trail: trail, own: t, o: o)) }
    mutating func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer { let n = PlistList(), t = CodingTrail(IndexKey(l.all.count), own); l.all.append(n); return PlistUnkeyedOut(w: w, trail: trail, own: t, l: n) }
    mutating func superEncoder() -> any Encoder { let i = l.all.count, l = l; l.all.append(PlistDict()); return PlistWriting(w.options, CodingTrail(IndexKey(i), trail)) { l.all[i] = $0 } }
}
struct PlistKeyedOut<Key: CodingKey>: KeyedEncodingContainerProtocol {
    let w: PlistWriting, trail: CodingTrail?, own: CodingTrail?, o: PlistDict
    var codingPath: [any CodingKey] { CodingTrail.path(own) }
    mutating func encodeNil(forKey k: Key) throws { o.all[k.stringValue] = "$null" }
    mutating func encode<T: Encodable>(_ v: T, forKey k: Key) throws { o.all[k.stringValue] = try w.part(v, trail, k) ?? PlistDict() }
    mutating func nestedContainer<K: CodingKey>(keyedBy: K.Type, forKey k: Key) -> KeyedEncodingContainer<K> { let n = o.all[k.stringValue] as? PlistDict ?? PlistDict(); o.all[k.stringValue] = n; return KeyedEncodingContainer(PlistKeyedOut<K>(w: w, trail: trail, own: CodingTrail(k, own), o: n)) }
    mutating func nestedUnkeyedContainer(forKey k: Key) -> any UnkeyedEncodingContainer { let n = o.all[k.stringValue] as? PlistList ?? PlistList(); o.all[k.stringValue] = n; return PlistUnkeyedOut(w: w, trail: trail, own: CodingTrail(k, own), l: n) }
    private func above(_ k: any CodingKey) -> any Encoder { let o = o, name = k.stringValue; o.all[name] = PlistDict(); return PlistWriting(w.options, CodingTrail(k, trail)) { o.all[name] = $0 } }
    mutating func superEncoder() -> any Encoder { above(IndexKey(name: "super")) }
    mutating func superEncoder(forKey k: Key) -> any Encoder { above(k) }
}

open class PropertyListDecoder: @unchecked Sendable {
    open var userInfo: [CodingUserInfoKey: any Sendable] = [:]
    public init() {}
    open func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T { var f = PropertyListSerialization.PropertyListFormat.xml; return try decode(type, from: data, format: &f) }
    open func decode<T: Decodable>(_ type: T.Type, from data: Data, format: inout PropertyListSerialization.PropertyListFormat) throws -> T { let r = try reading(data, &format); return try r.decode(type, r.at, nil, nil) }
    open func decode<T: DecodableWithConfiguration>(_ type: T.Type, from data: Data, format: inout PropertyListSerialization.PropertyListFormat, configuration: T.DecodingConfiguration) throws -> T { try type.init(from: reading(data, &format), configuration: configuration) }
    open func decode<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, from data: Data, format: inout PropertyListSerialization.PropertyListFormat, configuration: C.Type) throws -> T where T.DecodingConfiguration == C.DecodingConfiguration { try decode(type, from: data, format: &format, configuration: C.decodingConfiguration) }
    open func decode<T: DecodableWithConfiguration>(_ type: T.Type, from data: Data, configuration: T.DecodingConfiguration) throws -> T { var f = PropertyListSerialization.PropertyListFormat.xml; return try decode(type, from: data, format: &f, configuration: configuration) }
    open func decode<T: DecodableWithConfiguration, C: DecodingConfigurationProviding>(_ type: T.Type, from data: Data, configuration: C.Type) throws -> T where T.DecodingConfiguration == C.DecodingConfiguration { try decode(type, from: data, configuration: C.decodingConfiguration) }
    public typealias PropertyListFormat = PropertyListSerialization.PropertyListFormat
    private func reading(_ data: Data, _ format: inout PropertyListSerialization.PropertyListFormat) throws -> PlistReading {
        let v: Any
        do { (v, format) = try PlistText.read(data, coder: true) } catch { throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "The given data was not a valid property list.", underlyingError: error)) }
        let r = PlistReading(self, v, nil)
        r.xml = format != .binary
        return r
    }
}
final class PlistReading: Decoder {
    let options: PropertyListDecoder
    var at: Any, trail: CodingTrail?, xml = true
    fileprivate var inMemory = false
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    var userInfo: [CodingUserInfoKey: Any] { options.userInfo }
    init(_ o: PropertyListDecoder, _ v: Any, _ t: CodingTrail?) { (options, at, trail) = (o, v, t) }
    func like(_ v: Any, _ t: CodingTrail?) -> PlistReading { let n = PlistReading(options, v, t); n.xml = xml; n.inMemory = inMemory; return n }
    static func isNull(_ v: Any) -> Bool { v as? String == "$null" }

    func mismatch(_ type: Any.Type, _ v: Any, _ trail: CodingTrail?, _ key: (any CodingKey)?) -> DecodingError {
        let path = CodingTrail.path(trail, key)
        if inMemory { return .typeMismatch(NSNumber.self, .init(codingPath: path, debugDescription: "Bad Thing")) }
        if PlistReading.isNull(v) { return .valueNotFound(type, .init(codingPath: path, debugDescription: "Cannot get value of \(type) -- found null value instead")) }
        let found = v is String ? "a string" : v is Date ? "a date" : v is Data ? "a data value" : v is [Any] ? "an array" : v is [String: Any] ? "a dictionary" : (v as? NSNumber)?.isBool ?? false ? "a boolean" : (v as? NSNumber)?.isReal ?? false ? "a real number" : "an integer"
        return .typeMismatch(type, .init(codingPath: path, debugDescription: "Expected to decode \(type) but found \(found) instead."))
    }
    func decode<T: Decodable>(_ type: T.Type, _ v: Any, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws -> T {
        if inMemory, type == Decimal.self, let n = v as? NSNumber { return n.decimalValue as! T }
        if type == Date.self || type == Data.self || inMemory && type == URL.self { guard let d = v as? T else { throw mismatch(type, v, trail, key) }; return d }
        let was = (at, self.trail)
        (at, self.trail) = (v, key.map { CodingTrail($0, trail) } ?? trail)
        defer { (at, self.trail) = was }
        return try type.init(from: self)
    }
    func container<K: CodingKey>(keyedBy: K.Type) throws -> KeyedDecodingContainer<K> { KeyedDecodingContainer(try PlistKeyed<K>(self, at, trail, nil)) }
    func unkeyedContainer() throws -> any UnkeyedDecodingContainer { try PlistUnkeyed(self, at, trail, nil) }
    func singleValueContainer() throws -> any SingleValueDecodingContainer { PlistSingle(r: self, v: at, trail: trail) }
}
struct PlistSingle: SingleValueDecodingContainer {
    let r: PlistReading, v: Any, trail: CodingTrail?
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    func decodeNil() -> Bool { PlistReading.isNull(v) }
    private func number<T>(_ t: T.Type, _ f: (NSNumber) -> T?) throws -> T {
        guard let n = v as? NSNumber, !n.isBool else { throw r.mismatch(t, v, trail, nil) }
        guard let x = f(n) else { throw DecodingError.dataCorrupted(.init(codingPath: codingPath, debugDescription: r.xml && !n.isReal ? "Invalid <integer> value on line 1" : "\(r.inMemory ? "Parsed JSON" : r.xml || !n.isReal ? "Parsed property list" : "Property list") number <\(n)> does not fit in \(t).")) }
        return x
    }
    func decode(_ t: Bool.Type) throws -> Bool { guard let n = v as? NSNumber, n.isBool else { throw r.mismatch(t, v, trail, nil) }; return n.boolValue }
    func decode(_ t: String.Type) throws -> String { guard let s = v as? String, s != "$null" else { throw r.mismatch(t, v, trail, nil) }; return s }
    func decode(_ t: Double.Type) throws -> Double { try number(t) { $0.doubleValue } }
    func decode(_ t: Float.Type) throws -> Float { try number(t) { r.xml || !$0.isReal ? Float($0.doubleValue) : Float(exactly: $0.doubleValue) } }
    func decode(_ t: Int.Type) throws -> Int { try number(t, Int.from) }
    func decode(_ t: Int8.Type) throws -> Int8 { try number(t, Int8.from) }
    func decode(_ t: Int16.Type) throws -> Int16 { try number(t, Int16.from) }
    func decode(_ t: Int32.Type) throws -> Int32 { try number(t, Int32.from) }
    func decode(_ t: Int64.Type) throws -> Int64 { try number(t, Int64.from) }
    func decode(_ t: UInt.Type) throws -> UInt { try number(t, UInt.from) }
    func decode(_ t: UInt8.Type) throws -> UInt8 { try number(t, UInt8.from) }
    func decode(_ t: UInt16.Type) throws -> UInt16 { try number(t, UInt16.from) }
    func decode(_ t: UInt32.Type) throws -> UInt32 { try number(t, UInt32.from) }
    func decode(_ t: UInt64.Type) throws -> UInt64 { try number(t, UInt64.from) }
    func decode<T: Decodable>(_ t: T.Type) throws -> T { try r.decode(t, v, trail, nil) }
}
struct PlistUnkeyed: UnkeyedDecodingContainer {
    let r: PlistReading, trail: CodingTrail?, all: [Any]
    private(set) var currentIndex = 0
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    var count: Int? { all.count }
    var isAtEnd: Bool { currentIndex >= all.count }
    init(_ r: PlistReading, _ v: Any, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws {
        guard let a = v as? [Any] else { throw r.mismatch([Any].self, v, trail, key) }
        (self.r, self.trail, all) = (r, key.map { CodingTrail($0, trail) } ?? trail, a)
    }
    private func here(_ t: Any.Type) throws -> Any { if isAtEnd { throw DecodingError.valueNotFound(t, .init(codingPath: CodingTrail.path(trail, IndexKey(currentIndex)), debugDescription: "Unkeyed container is at end.")) }; return all[currentIndex] }
    mutating func decodeNil() throws -> Bool { if PlistReading.isNull(try here(Never.self)) { currentIndex += 1; return true }; return false }
    mutating func decode<T: Decodable>(_ t: T.Type) throws -> T { let v = try r.decode(t, try here(t), trail, IndexKey(currentIndex)); currentIndex += 1; return v }
    mutating func nestedContainer<K: CodingKey>(keyedBy: K.Type) throws -> KeyedDecodingContainer<K> { let c = try PlistKeyed<K>(r, try here(KeyedDecodingContainer<K>.self), trail, IndexKey(currentIndex)); currentIndex += 1; return KeyedDecodingContainer(c) }
    mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer { let c = try PlistUnkeyed(r, try here((any UnkeyedDecodingContainer).self), trail, IndexKey(currentIndex)); currentIndex += 1; return c }
    mutating func superDecoder() throws -> any Decoder { let d = r.like(try here((any Decoder).self), CodingTrail(IndexKey(currentIndex), trail)); currentIndex += 1; return d }
}
struct PlistKeyed<Key: CodingKey>: KeyedDecodingContainerProtocol {
    let r: PlistReading, trail: CodingTrail?, all: [String: Any]
    var codingPath: [any CodingKey] { CodingTrail.path(trail) }
    init(_ r: PlistReading, _ v: Any, _ trail: CodingTrail?, _ key: (any CodingKey)?) throws {
        guard let d = v as? [String: Any] else { throw r.mismatch([String: Any].self, v, trail, key) }
        (self.r, self.trail, all) = (r, key.map { CodingTrail($0, trail) } ?? trail, d)
    }
    var allKeys: [Key] { all.keys.compactMap { Key(stringValue: $0) } }
    func contains(_ k: Key) -> Bool { all[k.stringValue] != nil }
    private func at(_ k: any CodingKey) throws -> Any { guard let v = all[k.stringValue] else { throw DecodingError.keyNotFound(k, .init(codingPath: codingPath, debugDescription: "No value associated with key \(k) (\"\(k.stringValue)\").")) }; return v }
    func decodeNil(forKey k: Key) throws -> Bool { PlistReading.isNull(try at(k)) }
    func decode<T: Decodable>(_ t: T.Type, forKey k: Key) throws -> T { try r.decode(t, try at(k), trail, k) }
    func nestedContainer<K: CodingKey>(keyedBy: K.Type, forKey k: Key) throws -> KeyedDecodingContainer<K> { KeyedDecodingContainer(try PlistKeyed<K>(r, try at(k), trail, k)) }
    func nestedUnkeyedContainer(forKey k: Key) throws -> any UnkeyedDecodingContainer { try PlistUnkeyed(r, try at(k), trail, k) }
    func superDecoder() throws -> any Decoder { r.like(all["super"] ?? "$null", CodingTrail(IndexKey(name: "super"), trail)) }
    func superDecoder(forKey k: Key) throws -> any Decoder { r.like(all[k.stringValue] ?? "$null", CodingTrail(k, trail)) }
}

/// An app's own value as the dictionary that an NSUserActivity carries, and back. What nothing was written of stands there as an NSNull.
@_spi(Modules) public func _dictionary(of v: some Encodable) throws -> [String: Any]? {
    let w = PlistWriting(PropertyListEncoder(), nil)
    w.inMemory = true
    func told(_ v: Any) -> Any {
        if let l = v as? PlistList { return l.all.map(told) }
        if let d = v as? PlistDict { return d.all.mapValues(told) }
        return PlistReading.isNull(v) ? NSNull() : v
    }
    return (try w.part(v, nil, nil)).map(told) as? [String: Any]
}
@_spi(Modules) public func _value<T: Decodable>(_ type: T.Type, in d: [AnyHashable: Any]) throws -> T {
    func told(_ v: Any) -> Any {
        if let d = v as? [String: Any] { return d.mapValues(told) }
        if let l = v as? [Any] { return l.map(told) }
        return v is NSNull ? "$null" : v
    }
    let all: Any = (d as? [String: Any]).map(told) ?? d, r = PlistReading(PropertyListDecoder(), all, nil)
    r.inMemory = true; r.xml = false
    return try r.decode(type, all, nil, nil)
}

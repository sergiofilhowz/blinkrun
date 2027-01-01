// A container that hears of what is nil too, as SQLite.swift's: a row has all columns or none.
final class Enc: Encoder {
    final class Box<MyKey: CodingKey>: KeyedEncodingContainerProtocol {
        typealias Key = MyKey
        let e: Enc; var codingPath: [CodingKey] = []; let forcing: Bool
        init(_ e: Enc, forcing: Bool) { self.e = e; self.forcing = forcing }
        func superEncoder() -> Swift.Encoder { fatalError() }
        func superEncoder(forKey key: Key) -> Swift.Encoder { fatalError() }
        func encodeNil(forKey key: MyKey) throws { e.out.append("\(key.stringValue)=nil") }
        func encode(_ value: Int, forKey key: MyKey) throws { e.out.append("\(key.stringValue)=\(value)") }
        func encode(_ value: String, forKey key: MyKey) throws { e.out.append("\(key.stringValue)='\(value)'") }
        func encodeIfPresent(_ value: String?, forKey key: MyKey) throws {
            if let value { try encode(value, forKey: key) } else if forcing { e.out.append("\(key.stringValue)=NULL") }
        }
        func encodeIfPresent(_ value: Int?, forKey key: MyKey) throws {
            if let value { try encode(value, forKey: key) } else if forcing { e.out.append("\(key.stringValue)=NULL int") }
        }
        func encode<T>(_ value: T, forKey key: Key) throws where T: Swift.Encodable { e.out.append("\(key.stringValue)=<\(value)>") }
        func encodeIfPresent<T>(_ value: T?, forKey key: Key) throws where T: Swift.Encodable {
            guard let value else {
                guard forcing else { return }
                e.out.append("\(key.stringValue)=NULL any"); return
            }
            try encode(value, forKey: key)
        }
        func nestedContainer<N>(keyedBy k: N.Type, forKey key: Key) -> KeyedEncodingContainer<N> where N: CodingKey { fatalError() }
        func nestedUnkeyedContainer(forKey key: Key) -> UnkeyedEncodingContainer { fatalError() }
    }
    var out: [String] = []; let codingPath: [CodingKey] = []; let userInfo: [CodingUserInfoKey: Any] = [:]
    let forcing: Bool
    init(forcing: Bool = false) { self.forcing = forcing }
    func singleValueContainer() -> SingleValueEncodingContainer { fatalError() }
    func unkeyedContainer() -> UnkeyedEncodingContainer { fatalError() }
    func container<Key>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> where Key: CodingKey { KeyedEncodingContainer(Box(self, forcing: forcing)) }
}
class Mine: Codable {
    let n: Int, s: String?, i: Int?, sub: Mine?
    init(_ n: Int, _ s: String?, _ i: Int?, _ sub: Mine?) { (self.n, self.s, self.i, self.sub) = (n, s, i, sub) }
}
for f in [false, true] {
    let all: [any Encodable] = [Mine(1, nil, nil, nil), Mine(2, "x", 3, nil)]
    let lists = try all.map { one -> [String] in let e = Enc(forcing: f); try one.encode(to: e); return e.out }
    print(lists, Set(lists.map(\.count)).count)
}

import Foundation
struct How: Sendable { var by: Int }
enum Tens: DecodingConfigurationProviding, EncodingConfigurationProviding { static var decodingConfiguration: How { How(by: 10) }; static var encodingConfiguration: How { How(by: 10) } }
struct N: CodableWithConfiguration, Hashable {
    var v: Int
    init(_ v: Int) { self.v = v }
    init(from d: any Decoder, configuration c: How) throws { v = try d.singleValueContainer().decode(Int.self) / c.by; path.append(d.codingPath.map { $0.stringValue }.joined(separator: ".")) }
    func encode(to e: any Encoder, configuration c: How) throws { var s = e.singleValueContainer(); try s.encode(v * c.by); path.append(e.codingPath.map { $0.stringValue }.joined(separator: ".")) }
}
nonisolated(unsafe) var path: [String] = []
func say(_ x: Any) { print(x, path); path = [] }
func text(_ d: Data) -> String { String(decoding: d, as: UTF8.self) }
func t(_ f: () throws -> Any) { do { say(try f()) } catch let e as DecodingError {
    switch e {
    case .keyNotFound(let k, let c): say("no key \(k.stringValue) \(c.codingPath.map(\.stringValue)) \(c.debugDescription)")
    case .typeMismatch(let t, let c): say("not \(t) \(c.codingPath.map(\.stringValue)) \(c.debugDescription)")
    case .valueNotFound(let t, let c): say("null \(t) \(c.codingPath.map(\.stringValue)) \(c.debugDescription)")
    default: say("\(e)") }
} catch { say("\(error)") } }
let e = JSONEncoder(), d = JSONDecoder(); e.outputFormatting = .sortedKeys
t { text(try e.encode(N(3), configuration: How(by: 2))) }
t { text(try e.encode([N(3), N(4)], configuration: Tens.self)) }
t { text(try e.encode([N(3), nil], configuration: Tens.self)) }
t { try d.decode(N.self, from: Data("60".utf8), configuration: How(by: 2)) }
t { try d.decode([N?].self, from: Data("[60, null, 20]".utf8), configuration: Tens.self) }
t { try d.decode([N].self, from: Data("[60, null, 20]".utf8), configuration: Tens.self) }
struct W: Codable, Hashable {
    @CodableConfiguration(from: Tens.self) var a = N(1)
    @CodableConfiguration(from: Tens.self) var b: N? = nil
    @CodableConfiguration<[N], Tens> var c = [N(2), N(3)]
}
t { text(try e.encode(W())) }
t { var w = W(); w.b = N(7); return text(try e.encode(w)) }
t { try d.decode(W.self, from: Data(#"{"a": 50, "c": [10]}"#.utf8)) }
t { try d.decode(W.self, from: Data(#"{"a": 50, "b": null, "c": [10]}"#.utf8)) }
t { try d.decode(W.self, from: Data(#"{"a": 50, "b": 20, "c": []}"#.utf8)) }
t { try d.decode(W.self, from: Data(#"{"b": 20, "c": []}"#.utf8)) }
t { try d.decode(W.self, from: Data(#"{"a": null, "c": []}"#.utf8)) }
t { try d.decode(W.self, from: Data(#"{"a": "x", "c": []}"#.utf8)) }
struct H: Codable, Equatable {
    var a: N, b: N?, c: [N], more: [N]
    enum Keys: String, CodingKey { case a, b, c, more }
    init(_ b: N?) { (a, self.b, c, more) = (N(1), b, [N(2)], [N(5), N(6)]) }
    init(from d: any Decoder) throws {
        let k = try d.container(keyedBy: Keys.self)
        a = try k.decode(N.self, forKey: .a, configuration: Tens.self)
        b = try k.decodeIfPresent(N.self, forKey: .b, configuration: How(by: 10))
        c = try k.decode([N].self, forKey: .c, configuration: How(by: 10))
        var l = try k.nestedUnkeyedContainer(forKey: .more); more = []
        while !l.isAtEnd { if let n = try l.decodeIfPresent(N.self, configuration: Tens.self) { more.append(n) } }
    }
    func encode(to e: any Encoder) throws {
        var k = e.container(keyedBy: Keys.self)
        try k.encode(a, forKey: .a, configuration: How(by: 10)); try k.encodeIfPresent(b, forKey: .b, configuration: Tens.self); try k.encode(c, forKey: .c, configuration: Tens.self)
        var l = k.nestedUnkeyedContainer(forKey: .more); for n in more { try l.encode(n, configuration: How(by: 10)) }
    }
}
t { text(try e.encode(H(nil))) }
t { text(try e.encode(H(N(9)))) }
t { try d.decode(H.self, from: e.encode(H(N(9)))) == H(N(9)) }
t { try d.decode(H.self, from: Data(#"{"a": 50, "b": null, "c": [10], "more": [10, null]}"#.utf8)) }
t { try d.decode(H.self, from: Data(#"{"a": 50, "c": [10], "more": [10, null, 20]}"#.utf8)) }

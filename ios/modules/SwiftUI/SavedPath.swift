import Foundation

// A path of values of any kind that an app keeps for the next time: each value as JSON beside the name of its type, the last one first.

extension NavigationPath {
    public struct CodableRepresentation: Codable, Equatable {
        fileprivate let all: [AnyHashable]
        fileprivate init(_ a: [AnyHashable]) { all = a }
        public func encode(to e: any Encoder) throws {
            var c = e.unkeyedContainer()
            for one in all.reversed() {
                guard let v = one.base as? any Encodable else { continue }
                let t = type(of: one.base)
                guard let name = symbolName(t) else { throw EncodingError.invalidValue(one.base, .init(codingPath: c.codingPath, debugDescription: "\(String(reflecting: t)) has no name that it can be found by again.")) }
                try c.encode(name)
                try c.encode(String(decoding: JSONEncoder().encode(v), as: UTF8.self))
            }
        }
        public init(from d: any Decoder) throws {
            var c = try d.unkeyedContainer(), out: [AnyHashable] = []
            while !c.isAtEnd {
                let name = try c.decode(String.self)
                guard let t = typeCalled(name) as? any (Hashable & Decodable).Type else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "\(name) is not decodable.") }
                out.append(try Self.one(t, try c.decode(String.self)))
            }
            all = out.reversed()
        }
        private static func one<V: Hashable & Decodable>(_ t: V.Type, _ text: String) throws -> AnyHashable { AnyHashable(try JSONDecoder().decode(t, from: Data(text.utf8))) }
    }
    /// Nothing if one of its values can't be written down.
    public var codable: CodableRepresentation? { all.allSatisfy { $0.base is any Codable } ? CodableRepresentation(all) : nil }
    public init(_ c: CodableRepresentation) { all = c.all }
}
/// Swift's own are called what an app calls them, which doesn't find them.
private let plainTypes: [String: any (Hashable & Codable).Type] = ["Swift.Int": Int.self, "Swift.String": String.self, "Swift.UInt": UInt.self, "Swift.Double": Double.self, "Swift.Float": Float.self, "Swift.Bool": Bool.self]
private func typeCalled(_ name: String) -> Any.Type? { plainTypes[name] ?? _typeByName(name) }
/// What symbols call a type, if one can be found by that again
private func symbolName(_ t: Any.Type) -> String? {
    let said = _typeName(t, true)
    if typeCalled(said) == t { return said }
    let plain = ["Si", "SS", "Su", "Sd", "Sf", "Sb", "SJ", "Ss"], full = String(reflecting: t)
    if full.hasPrefix("Swift.") { return (plain + plain.map { "Say\($0)G" } + plain.map { "\($0)Sg" }).first { _typeByName($0) == t } }
    // What is inside of another type says of each what it is.
    var names = full.split(separator: ".").map { "\($0.utf8.count)\($0)" }[...]
    guard names.count > 1 else { return nil }
    var all = [names.removeFirst()]
    for n in names { all = all.flatMap { a in ["V", "O", "C"].map { a + n + $0 } } }
    return all.first { _typeByName($0) == t }
}

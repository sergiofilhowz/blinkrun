import Foundation
protocol Coding: Codable { var mark: String? { get set } }
protocol Other { var mark: String? { get } }
protocol Both: Other { var mark: String? { get set } }
private struct A: RawRepresentable, Codable, Hashable { let rawValue: Int; var mark: String?; init(rawValue: Int) { self.rawValue = rawValue }; static func == (a: A, b: A) -> Bool { true } }
private struct B: RawRepresentable, Codable, Both { let rawValue: Int; var mark: String?; init(rawValue: Int) { self.rawValue = rawValue } }
private struct C: RawRepresentable, Coding { let rawValue: Int; var mark: String?; init(rawValue v: Int) { self.rawValue = v } }
struct E: RawRepresentable { let rawValue: Int; var mark: String? = nil; init(rawValue: Int) { self.rawValue = rawValue } }
extension E: Codable {}
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
func t<X: Codable>(_ x: X) throws { let d = try e.encode([x]); print(String(decoding: d, as: UTF8.self), try JSONDecoder().decode([X].self, from: d)) }
try t(A(rawValue: 1)); try t(B(rawValue: 1)); try t(C(rawValue: 1)); try t(E(rawValue: 1))
private struct F: RawRepresentable, Codable, Hashable, ExpressibleByIntegerLiteral, Both {
    init(integerLiteral value: Int) { self.rawValue = value }
    init(rawValue value: Int) { self.rawValue = value }
    let rawValue: Int
    var mark: String?
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.rawValue == rhs.rawValue && lhs.mark == rhs.mark }
}
try t(F(rawValue: 1))
private protocol Simple: Codable, Hashable { associatedtype V: RawRepresentable where V.RawValue == Int; var v: V { get } }
private struct G: Simple { let v: F }
private struct H: Simple { let v: Int; var x: String? }
try t(G(v: 3)); try t(H(v: 3))
extension Int: @retroactive RawRepresentable {}
extension Int { public var rawValue: Int { self }; public init(rawValue: Int) { self = rawValue } }

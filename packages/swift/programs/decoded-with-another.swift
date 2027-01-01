// An `init?(from:using:)` of its own isn't the `init(from:)` that `Decodable` asks for.
import Foundation

extension Decodable {
    init?(from data: Data, using decoder: JSONDecoder = .init()) {
        guard let parsed = try? decoder.decode(Self.self, from: data) else { return nil }
        self = parsed
    }
}
struct City: Decodable { var id: Int; var name: String }
struct Town: Decodable {
    var id: Int
    init?(from data: Data, more: Int) { id = more }
}
print(City(from: Data(#"{"id": 1, "name": "Oslo"}"#.utf8))!, City(from: Data("{}".utf8)) == nil)
print(try JSONDecoder().decode(Town.self, from: Data(#"{"id": 7}"#.utf8)).id)

extension Measurement {
    static func += (l: inout Measurement, r: Measurement) { l = l + r }
}
var length = Measurement(value: 2, unit: UnitLength.meters)
length += Measurement(value: 1, unit: .meters)
print(length.value)

protocol Near { static var step: Double { get } }
extension Double: Near { static var step: Double { 1 } }
func near<T: Near>(_ a: T, _ b: T) -> Bool { true }
func check(_ a: Double, _ b: CGFloat) { print(near(a, b), near(b, a), near(a, b / 2 + 1)) }
check(1, 2)

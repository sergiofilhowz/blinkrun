import Foundation
private protocol Simple: Codable, Hashable { associatedtype V: RawRepresentable where V.RawValue == Int; var v: V { get } }
private struct H: Simple { let v: Int }
private struct G: Simple { let v: F }
extension Int: @retroactive RawRepresentable {}
extension Int { public var rawValue: Int { self }; public init(rawValue: Int) { self = rawValue } }
private struct F: RawRepresentable, Codable, Hashable {
    init(rawValue value: Int) { self.rawValue = value }
    let rawValue: Int
    var mark: String?
}
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
print(String(decoding: try e.encode(["a": F(rawValue: 3)]), as: UTF8.self))

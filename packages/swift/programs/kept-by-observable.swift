// What `@Observable` keeps is under `_x`: an `init` may set it, nobody is told, and its keys are called so.
import Foundation
import Observation

@Observable class Plain: Codable { var name = "x"; var n = 1; let fixed = 2; var some: Int?; @ObservationIgnored var out = 3 }
@Observable final class Keyed: Codable {
    enum CodingKeys: String, CodingKey { case _type = "type", _quantity = "quantity", _extra = "extra" }
    var type = 0
    var quantity = 3
    var extra = false { didSet { if extra == false { quantity = 0 } } }
    var away = "not kept"
}
@Observable final class ByHand: Codable {
    var list: [Int]
    var count: Int { _list.count }
    enum CodingKeys: CodingKey { case list }
    init(_ l: [Int]) { _list = l }
    init(from d: any Decoder) throws { _list = try d.container(keyedBy: CodingKeys.self).decode([Int].self, forKey: .list) }
    func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(_list, forKey: .list) }
    func quietly() { _list.append(9) }
    func loudly() { list.append(8) }
}
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
func text<T: Encodable>(_ v: T) -> String { String(decoding: try! e.encode(v), as: UTF8.self) }
func read<T: Decodable>(_ t: T.Type, _ s: String) -> T? { do { return try JSONDecoder().decode(t, from: Data(s.utf8)) } catch { print("\(error)".prefix(60)); return nil } }

let p = Plain(); p.some = 4; p.name = "y"
print(text(p))
let q = read(Plain.self, text(p)); print(q?.name ?? "-", q?.some ?? 0, q?.out ?? 0)
_ = read(Plain.self, #"{"name":"z","n":2}"#)
let k = Keyed(); k.type = 2; k.extra = true
print(text(k))
let l = read(Keyed.self, #"{"type":5,"quantity":6,"extra":false}"#); print(l?.type ?? -1, l?.quantity ?? -1, l?.away ?? "-")
let b = ByHand([1, 2])
func watch(_ s: String) { withObservationTracking { _ = b.list } onChange: { print("told of \(s)") } }
watch("quietly"); b.quietly(); print(b.count)
b.loudly(); print(text(b), read(ByHand.self, text(b))?.count ?? 0)

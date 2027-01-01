import Foundation
protocol Made { init(n: Int); var n: Int { get } }
extension Made { init(twice n: Int) { self = Self(n: n * 2) }; init(thrice n: Int) { self.init(n: n * 3) }; init?(maybe n: Int) { if n < 0 { return nil }; self = Self(n: n) }; init(throwing n: Int) throws { if n < 0 { throw CancellationError() }; let x = Self(n: n); self = x } }
final class C: Made { let n: Int; init(n: Int) { self.n = n; print("made", n) }; deinit { print("gone", n) } }
class D: Made { let n: Int; required init(n: Int) { self.n = n }; deinit { print("gone d", n) } }
final class E: D {}
func one() throws { let c = C(twice: 4); print(c.n); print(C(thrice: 1).n, C(maybe: -1) as Any, C(maybe: 3)!.n); print(try C(throwing: 7).n); do { _ = try C(throwing: -1) } catch { print("threw") } 
  let d = E(twice: 5); print(type(of: d), d.n) }
try one()
final class Anchor: RawRepresentable, Codable, Hashable { let rawValue: String; init(rawValue: String) { self.rawValue = rawValue } }
struct H: Codable, Equatable { var a: Anchor; var b: Anchor? }
let h = try JSONDecoder().decode(H.self, from: Data(#"{"a": "x"}"#.utf8)); print(h.a.rawValue, h.b as Any, h == H(a: Anchor(rawValue: "x"), b: nil))
let e = JSONEncoder(); e.outputFormatting = .sortedKeys
print(String(decoding: try e.encode(H(a: Anchor(rawValue: "q"), b: Anchor(rawValue: "r"))), as: UTF8.self))
class F: Made {
    let n: Int, name: String
    var more = [1, 2]
    required init(n: Int) { self.n = n; name = "f\(n)" }
    convenience init(half n: Int) { self.init(twice: n / 4); more.append(n) }
    convenience init(text: String) throws { try self.init(throwing: Int(text) ?? -1); print("read", self.n) }
    convenience init?(some n: Int) { self.init(maybe: n); more = [] }
    deinit { print("gone", name) }
}
final class G: F { var own = "own"; deinit { print("gone g", own) } }
extension Made { static func two() -> Self { Self(twice: 1) }; init(again n: Int) { self.init(n: n); self = Self(n: n + 1) }; init(late n: Int) throws { self = Self(n: n); if n > 1 { throw CancellationError() } } }
struct V: Made { var n: Int }
func two() throws {
    let a = F(half: 8); print(a.n, a.name, a.more)
    let b = G(half: 12); print(type(of: b), b.n, b.own, b.more)
    print(try F(text: "5").name); do { _ = try G(text: "x") } catch { print("no") }
    print(F(some: -3) as Any, G(some: 3)!.more)
    let t: F.Type = G.self; let c = t.init(twice: 21); print(type(of: c), c.name)
    print(G.two().name, F.two().name, V.two().n, V(again: 4).n)
    print(F(again: 4).n, try G(late: 1).n); do { _ = try G(late: 2) } catch { print("late") }
}
try two()

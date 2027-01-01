struct X: RawRepresentable, Hashable { var rawValue: Int; var more = 0; init(rawValue: Int) { self.rawValue = rawValue }; init(_ a: Int, _ b: Int) { (rawValue, more) = (a, b) } }
func same<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }
print(X(1, 2) == X(1, 3), same(X(1, 2), X(1, 3)), Set([X(1, 2), X(1, 3)]).count, X(1, 2).hashValue == X(1, 3).hashValue, X(1, 2) != X(1, 3))
struct Y: RawRepresentable, Comparable { var rawValue: Int; static func < (a: Y, b: Y) -> Bool { a.rawValue < b.rawValue } }
print(Y(rawValue: 1) <= Y(rawValue: 1), max(Y(rawValue: 1), Y(rawValue: 2)))
struct Box<T>: RawRepresentable { var rawValue: T; var n = 0; init(rawValue: T) { self.rawValue = rawValue }; init(_ v: T, _ n: Int) { (rawValue, self.n) = (v, n) } }
extension Box: Equatable where T: Equatable {}
extension Box: Hashable where T: Hashable {}
print(Box(1, 2) == Box(1, 3), same(Box("a", 2), Box("a", 3)), Set([Box(1, 2), Box(1, 3)]).count)
class C: RawRepresentable, Hashable { let rawValue: String; var n = 0; required init(rawValue: String) { self.rawValue = rawValue } }
print(same(C(rawValue: "a"), C(rawValue: "a")), Set([C(rawValue: "a"), C(rawValue: "a")]).count)
enum E: RawRepresentable, Hashable { case a(Int), b; var rawValue: Int { 1 }; init?(rawValue: Int) { self = .b } }
print(E.a(1) == E.a(2), same(E.a(1), E.b), Set([E.a(1), .b]).count)
final class Anchor: RawRepresentable, Hashable, Codable, ExpressibleByStringLiteral {
    let rawValue: String
    init(rawValue: String) { self.rawValue = rawValue }
    convenience init(stringLiteral s: String) { self.init(rawValue: s) }
}
final class Plain: RawRepresentable { let rawValue: Int; init(rawValue: Int) { self.rawValue = rawValue } }
struct Odd: RawRepresentable { struct No {}; var rawValue: No }
class Open: RawRepresentable, Equatable { let rawValue: Int; required init(rawValue: Int) { self.rawValue = rawValue } }
class Under: Open {}
let a: Anchor = "x", b: Anchor = "x", c: Anchor = "y"
print(a == b, a == c, a != c, Set([a, b, c]).count, a.hashValue == b.hashValue)
print(Plain(rawValue: 1) == Plain(rawValue: 1), Plain(rawValue: 1) != Plain(rawValue: 1))
print(Open(rawValue: 2) == Open(rawValue: 2), Under(rawValue: 3) == Open(rawValue: 3), [Under(rawValue: 1)].contains(Under(rawValue: 1)))
print(same(a, b), same(a, c), same(Open(rawValue: 1), Open(rawValue: 1)))
struct Len: RawRepresentable, Equatable { var rawValue: Int; static func == (a: Len, b: Len) -> Bool { a.rawValue % 10 == b.rawValue % 10 } }
print(Len(rawValue: 1) == Len(rawValue: 11), Len(rawValue: 1) != Len(rawValue: 11))
enum I: Int { case a, b }
print(I.a == .a, I.a != I.a, same(I.a, .b))

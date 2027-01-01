protocol V { static func name() -> String }
enum One: V { static func name() -> String { "one" } }
enum Two: V { static func name() -> String { "two" } }
let less: [any V.Type] = [One.self, Two.self].filter { $0.name() != "one" }
print(less.map { $0.name() })
extension BidirectionalCollection where Element == V.Type { func names() -> [String] { map { $0.name() } } }
print([One.self].names(), [One.self, Two.self].names())
struct S: P {}; struct R: P {}
protocol P {}
extension Collection where Element == any P { func howMany() -> Int { count } }
print([S()].howMany(), [S(), R()].howMany())
extension Array where Element == Double { func sum() -> Double { reduce(0, +) } }
print([1, 2].sum())
extension Array where Element == String? { func known() -> Int { compactMap { $0 }.count } }
print(["a", nil].known(), ["a"].known())
extension Dictionary where Value == any P { func all() -> Int { count } }
print(["a": S()].all())

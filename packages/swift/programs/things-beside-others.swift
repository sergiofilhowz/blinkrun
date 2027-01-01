// What has nothing in common, in lists and given by closures
import Foundation
struct S { let h: Int?; let f: Float }
protocol Fruit {}
protocol Tomato: Fruit {}
struct Chicken: Tomato {}
protocol Pear: Fruit {}
struct Beef: Pear {}
func told(_ x: [String: Any]) -> String { x.keys.sorted().map { "\($0): \(x[$0]!)" }.joined(separator: ", ") }
let s = S(h: nil, f: 1.5), t = S(h: 3, f: 2)
print(Array([1, "hello"]))
print(told(["a": 1, "b": "x", "h": s.h ?? "", "f": s.f]), told(["a": 1, "h": t.h ?? ""]))
print([{ () -> Tomato.Type in _ = (); return Chicken.self }, { () -> Pear.Type in _ = (); return Beef.self }].count)
struct Two<T> { init(_ a: () -> T, _ b: () -> T) { _ = a(); _ = b(); print(T.self) } }
var heard = [String]()
@discardableResult func count(_ s: String) -> Int { heard.append(s); return heard.count }
func log(_ s: String) { heard.append(s) }
func same<T>(_ x: T) -> T { x }
_ = Two({ count("a") }, { log("b") })
_ = Two({ log("c") }, { count("d") })
_ = Two({ same(("e", 1)) }, { log("f") })
_ = Two({ count("g") }, { count("h") })
final class Later<Value> {
    let value: Value
    init(_ v: Value) { value = v }
    func map<New>(_ f: @escaping (Value) -> (New)) -> Later<New> { Later<New>(f(value)) }
    func map<New>(file: String = #fileID, line: Int = #line, _ f: @escaping (Value) -> (New)) -> Later<New> { print("with a line"); return Later<New>(f(value)) }
}
print(type(of: Later(1).map { _ in count("i") }.map { count("j") }), heard.joined())

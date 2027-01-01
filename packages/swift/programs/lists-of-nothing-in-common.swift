// What a list is of when what is in it, or beside it, has nothing in common.
import Foundation

func oneType<V>(_ a: V, _ b: V) { print(V.self) }
func equals<V: Equatable>(_ a: V, _ b: V) { print(V.self) }
func ofList<V>(_ a: [V]) { print(V.self) }
func given<V: Equatable>(_ f: (Int) throws -> V, _ a: V) { print(V.self) }
func anything(_ a: Any) { print(type(of: a)) }
class A {}
class B: A {}
class C: A {}
func foundSet() -> Set<Int> { [] }

func nothingInCommon() {
    let set: Set<Int> = [], list: [Int] = [], yes = list.isEmpty, n: Int? = 1
    let f = [[1], ["a"]], g: Any = [1, "a"]
    print(type(of: f), type(of: g))
    anything([1, "a"])
    anything(["a": 1, "b": "c"])
    ofList([1, "a"])
    oneType(B(), C())
    oneType(list, ["b"])
    oneType(list, [1.5])
    oneType(list, [nil])
    oneType(set, [nil, 1])
    oneType([B()], [C()])
    oneType(["a": 1], ["a": "b"])
    equals(list, [n])
    equals(set, [n])
    given({ _ in foundSet() }, [1])
    let j = yes ? [1] : ["a"], k = [yes ? 1 : nil, 2.5], l = ["a": [1], "b": ["c"]]
    print(type(of: j), type(of: k), type(of: l))
}
nothingInCommon()

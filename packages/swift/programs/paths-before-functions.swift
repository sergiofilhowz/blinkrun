// A key path may stand for a function, but where one of the name takes a key path that one is called.
struct One<T> {
    let v: T
    func map<U>(_ f: (T) -> U) -> String { "function \(f(v))" }
}
protocol Mapped { associatedtype V; var v: V { get } }
extension One: Mapped {}
extension Mapped {
    func map<U>(_ p: KeyPath<V, U>) -> String { "path \(v[keyPath: p])" }
    func each<U>(_ f: (V) -> U) -> String { "function \(f(v))" }
}
print(One(v: "abc").map(\.count))
print(One(v: "abc").map { $0.count })
print(One(v: "abc").each(\.count))
func pick<U>(_ f: (String) -> U) -> String { "function \(f("ab"))" }
func pick<U>(_ p: KeyPath<String, U>) -> String { "path" }
print(pick(\.count), pick(\String.count), [1, 2].map(\.description))

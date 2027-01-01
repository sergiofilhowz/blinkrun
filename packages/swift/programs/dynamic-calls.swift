// `@dynamicCallable`: what is written in the brackets goes into a list, or a table of names
@dynamicCallable struct Sum { var from = 0; func dynamicallyCall(withArguments all: [Int]) -> Int { all.reduce(from, +) } }
@dynamicCallable struct Named {
    func dynamicallyCall(withKeywordArguments all: KeyValuePairs<String, Any>) -> String { all.map { "\($0.key.isEmpty ? "-" : $0.key)=\($0.value)" }.joined(separator: " ") }
}
@dynamicCallable struct Both {
    func dynamicallyCall(withArguments all: [String]) -> String { "list " + all.joined(separator: ",") }
    func dynamicallyCall(withKeywordArguments all: KeyValuePairs<String, String>) -> String { "table " + all.map { $0 + ":" + $1 }.joined(separator: ",") }
}
@dynamicCallable @dynamicMemberLookup class Python {
    let path: String; init(_ path: String) { self.path = path }
    subscript(dynamicMember name: String) -> Python { Python(path + "." + name) }
    func dynamicallyCall(withKeywordArguments all: [String: Double]) -> Python { Python(path + "(" + all.sorted { $0.key < $1.key }.map { "\($0.key)\($0.value)" }.joined(separator: " ") + ")") }
}
final class Deeper: Python {}
@dynamicCallable struct Failing { struct Bad: Error { let n: Int }; func dynamicallyCall(withArguments all: [Int]) throws -> Int { guard let x = all.first else { throw Bad(n: 0) }; return x } }
@dynamicCallable struct Maker<T> { var one: T; func dynamicallyCall(withArguments all: [T]) -> [T] { all + [one] } }
@dynamicCallable struct Runs { func dynamicallyCall(withArguments all: [() -> Int]) -> Int { all.map { $0() }.reduce(0, +) } }
func go() {
    let sum = Sum(from: 10); let k = 7
    print(sum(), sum(1), sum(1, 2, k), Sum()(4, 5), [1, 2].map { sum($0, k) })
    print(Named()(1, a: "x", 2.5, `in`: true, b: nil as Int? as Any), Named()(), separator: "|")
    let both = Both(); print(both("a", "b"), both("a", key: "b"), both(), both(x: "\(k)"), separator: "|")
    let np = Python("np"); print(np.array(1, step: 2).sum().path, Deeper("d")(x: 1).path)
    print((try? Failing()()) as Any, (try? Failing()(3, 4)) as Any); do { _ = try Failing()() } catch { print(error) }
    print(Maker(one: "z")("a", "b"), Maker(one: 1.5)(2, 3), Maker<Int?>(one: nil)(1, nil))
    var n = 0; print(Runs()({ n += 1; return n }, { k }), n)
    print(sum.dynamicallyCall(withArguments: [1, 1]), ["s": sum]["s"]?(3) as Any)
}
go()

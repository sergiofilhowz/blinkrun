// A class that only watches a variable of a class above, which has type arguments of its own.
class Job<Value, Problem> {
    var priority = 0 { didSet { print("job", oldValue, priority, Value.self) } }
    var last: Value? { didSet { print("last", oldValue as Any) } }
    var plain: [Value] = []
}
final class Load: Job<(String, Int?), Error> {
    override var priority: Int { didSet { print("load", oldValue, priority) } }
    override var last: (String, Int?)? { willSet { print("will", newValue?.0 ?? "-") } }
    override var plain: [(String, Int?)] { didSet { print("plain", oldValue.count, plain.count) } }
}
class Pair<A, B>: Job<[B], Never> { override var priority: Int { willSet { print("pair", newValue, A.self, B.self) } } }
final class Mine: Pair<Int, String> { override var priority: Int { didSet { print("mine", oldValue) } } }
let l = Load(); l.priority = 3; l.last = ("a", 1); l.plain.append(("b", nil)); l.priority += 1
let j: Job<(String, Int?), Error> = l; j.priority = 9; j.last = nil; print(j.priority, l.plain.count)
let m = Mine(); m.priority = 5; (m as Pair).priority += 2; m.last = ["x"]; print(m.priority)

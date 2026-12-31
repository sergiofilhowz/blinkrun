class Q {
    func sync(execute block: () -> Void) { print("void"); block() }
    func sync<T>(execute work: () throws -> T) rethrows -> T { print("T"); return try work() }
}
let q = Q()
print(q.sync { 42 })
q.sync { print("a") }
let k: Int = q.sync { 1 }
var l: [Int] = []
q.sync { l.append(1) }
q.sync { l.count }
print(k, l)

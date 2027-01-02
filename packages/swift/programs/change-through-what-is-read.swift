// What can only be read says an object, and what is in that can be changed all the same.
struct Mean: Equatable { var told: Double?, n = 0; mutating func add(_ i: Int) { n += i } }
protocol Averaging: AnyObject { var mean: Mean { get set }; subscript(i: Int) -> Int { get set } }
final class Node: Averaging {
    var all = [1, 2, 3]
    var mean = Mean() { didSet { print("mean", mean.told ?? -1, mean.n) } }
    subscript(i: Int) -> Int { get { all[i] } set { all[i] = newValue } }
}
protocol Holding { var held: (any Averaging)? { get }; var some: any Averaging { get } }
struct Holder: Holding {
    let node: AnyObject?
    var asked: () -> Void = {}
    var held: (any Averaging)? { asked(); return node as? any Averaging }
    var some: any Averaging { node as! any Averaging }
    var same: Node? { node as? Node }
    subscript(_ name: String) -> (any Averaging)? { name == "it" ? held : nil }
    func set() {
        held?.mean.told = 5
        held?.mean.add(3)
        held!.mean.n += 1
        some.mean.n *= 2
        same?.mean.told = nil
        self["it"]?.mean.n += 100
        self["other"]?.mean.n += 100
        held?[1] += 40
        swap(&some[0], &same![2])
    }
}
@propertyWrapper struct Twice { var wrappedValue: Int { get { kept * 2 } set { kept = newValue } }; var kept = 0; init(wrappedValue: Int) { kept = wrappedValue } }
struct Wrapped { @Twice var n = 4; var half: Int { get { n / 2 } set { n = newValue } } }

let node = Node(), none = Holder(node: nil)
Holder(node: node).set()
print(node.mean, node.all)
none.held?.mean.n = 1
func any(_ h: some Holding) { h.held?.mean.n = 7; h.some.mean.told = 0.5 }
any(Holder(node: node))
let boxed: any Holding = Holder(node: node)
boxed.held?.mean.add(-7)
boxed.some[0] = 9
print(node.mean, node.all)
var w = Wrapped()
w.n += 1; w.half += 1
print(w.n, w.half)

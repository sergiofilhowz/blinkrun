final class Node { let id: Int; var next: Node?; weak var back: Node?; init(_ id: Int) { self.id = id; print("init \(id)") }; deinit { print("deinit \(id)") } }
func chain() { let a = Node(1); let b = Node(2); a.next = b; b.back = a; print(b.back?.id ?? -1) }
chain()
var x: Node? = Node(3)
weak var w = x
print(w != nil)
x = nil
print(w == nil)
struct Holder { var n: Node; var items: [Node] = [] }
do { var h = Holder(n: Node(4)); let k = h; h.n = Node(5); h.items.append(Node(6)); print(k.n.id, h.n.id, h.items.count, k.items.count) }
print("after")
class Owner { unowned let n: Node; init(_ n: Node) { self.n = n } }
do { let n = Node(7); let o = Owner(n); print(o.n.id) }
func make(_ n: Int) -> Node { return Node(n) }
_ = make(8)
print(make(9).id)
let arr = [Node(10), Node(11)]
for n in arr where n.id > 10 { print("has", n.id) }
var closures: [() -> Int] = []
do { let n = Node(12); closures.append { n.id } ; closures.append { [weak n] in n?.id ?? 0 } ; closures.append { [unowned n] in n.id + 1 } }
print(closures.map { $0() })
closures.removeFirst()
print(closures[0]())
class Base { func hi() { print("base") }; deinit { print("~Base") } }
class Derived: Base { let n = Node(13); override func hi() { super.hi(); print("derived") }; deinit { print("~Derived") } }
do { let d: Base = Derived(); d.hi() }
var opt: Node? = Node(14)
if let o = opt { print("got", o.id); opt = nil; print("still", o.id) }
print("end")

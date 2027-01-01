struct Tree<Element> {
    final class Storage<Value> { var all: [Value] = []; init(_ v: Value) { all = [v] } }
    struct Node {
        typealias Storage = Tree.Storage
        var leaf: Storage<Element>
        init(_ x: Element) { leaf = Storage(x) }
        func inner() -> Storage<Node> { Storage<Node>(self) }
    }
    struct Maker { var sum: Element; var some: [Element] { [sum, sum] } }
}
typealias Names = Dictionary
typealias IntTree = Tree<Int>
extension Tree<String>.Maker { func all() -> String { some.joined(separator: "-") + String(sum.count) } }
extension IntTree.Maker { func twice() -> Int { sum * 2 } }
let n: Names<String, Int> = ["a": 1]
print(n, Tree.Node(3).leaf.all, Tree.Node("x").inner().all.count, Tree.Maker(sum: "ab").all(), Tree.Maker(sum: 4).twice())
extension Names where Key == String { var joined: String { keys.sorted().joined() } }
print(n.joined, Names(uniqueKeysWithValues: [(1, 2)]))
class A { class func setUp() { print("A class") }; func setUp() { print("A one") }; func setUp() async throws {} ; required init() {} }
class B: A { override func setUp() { super.setUp(); print("B one") } }
class C: B {
    override class func setUp() { super.setUp(); print("C class") }
    override func setUp() { super.setUp(); print("C one") }
}
C.setUp()
C().setUp()
B.setUp()

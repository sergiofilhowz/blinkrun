// A class under one that is a collection is that collection: what it is gone through by is of the class above.
class Row: MutableCollection, RandomAccessCollection, ExpressibleByArrayLiteral {
    var all: [Int] = []
    init() {}
    required init(arrayLiteral all: Int...) { self.all = all }
    var startIndex: Int { all.startIndex }
    var endIndex: Int { all.endIndex }
    func index(after i: Int) -> Int { i + 1 }
    func makeIterator() -> IndexingIterator<[Int]> { all.makeIterator() }
    subscript(i: Int) -> Int { get { all[i] } set { all[i] = newValue } }
}
final class Long: Row { var name = "long" }
func classesUnderCollections() {
    var l = Long(); l.all = [3, 1, 2]
    for n in l { print(n, terminator: ";") }
    print(zip(["a", "b"], l).map { $0 + "\($1)" }, zip(l, l.dropFirst()).map(-), type(of: l.makeIterator()))
    print(l.map { $0 * 2 }, l.sorted(), l.max() as Any, l.contains(2), Array(l), l.reversed().first as Any, l.firstIndex(of: 2) as Any)
    l.sort(); l[0] = 9
    print(l.all, l.enumerated().map { $0 * $1 }, l.lazy.filter { $0 > 2 }.count, type(of: l[0...]), l.prefix(2).map { $0 })
    let same: any Collection<Int> = l
    print(same.count, same.reduce(0, +), (l as Row).elementsEqual(l))
}
classesUnderCollections()

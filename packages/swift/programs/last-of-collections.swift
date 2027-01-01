struct Mine<E>: RangeReplaceableCollection, BidirectionalCollection {
    var all: [E] = []
    init() {}
    var startIndex: Int { 0 }
    var endIndex: Int { all.count }
    subscript(i: Int) -> E { all[i] }
    func index(after i: Int) -> Int { i + 1 }
    func index(before i: Int) -> Int { i - 1 }
    mutating func replaceSubrange<C: Collection>(_ r: Range<Int>, with c: C) where C.Element == E { print("replace", r, c.count); all.replaceSubrange(r, with: c) }
    mutating func _customRemoveLast() -> E? { print("last"); return all.popLast() }
    mutating func _customRemoveLast(_ n: Int) -> Bool { print("last", n); all.removeLast(n); return true }
}
struct Plain: RangeReplaceableCollection, BidirectionalCollection {
    var all: [Int] = []
    init() {}
    var startIndex: Int { 0 }
    var endIndex: Int { all.count }
    subscript(i: Int) -> Int { all[i] }
    func index(after i: Int) -> Int { i + 1 }
    func index(before i: Int) -> Int { i - 1 }
    mutating func replaceSubrange<C: Collection>(_ r: Range<Int>, with c: C) where C.Element == Int { print("replace", r, c.count); all.replaceSubrange(r, with: c) }
}
var m = Mine([1, 2, 3, 4, 5, 6])
print(m.popLast() as Any, m.removeLast()); m.removeLast(2); print(m.all)
var p = Plain([1, 2, 3, 4, 5, 6])
print(p.popLast() as Any, p.removeLast()); p.removeLast(2); print(p.all)
p.removeFirst(); p.removeFirst(1); p.removeLast(0); print(p.all, p.popLast() as Any)
var a = [1, 2, 3]; print(a._customRemoveLast() as Any, a, a._customRemoveLast(1), a)
var s = "abc"; print(s._customRemoveLast() as Any, s)
var c: ContiguousArray = [1, 2]; print(c._customRemoveLast() as Any, c)
var l = [1, 2, 3][1...]; print(l._customRemoveLast() as Any, l, l._customRemoveLast(1), l)
p.removeAll(); print(p.all, p.popLast() as Any); m.removeAll(keepingCapacity: true)

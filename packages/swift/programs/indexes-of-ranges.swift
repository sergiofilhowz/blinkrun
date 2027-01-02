// What the indexes, iterators and filtered parts of collections are called
import Foundation
struct OwnList: RangeReplaceableCollection { var all: [Int] = []; var startIndex: Int { 0 }; var endIndex: Int { all.count }; subscript(i: Int) -> Int { all[i] }; func index(after i: Int) -> Int { i + 1 }; mutating func replaceSubrange(_ r: Range<Int>, with new: some Collection<Int>) { all.replaceSubrange(r, with: new) } }
func indexesOfRanges() {
    let r = 1...3, i = r.startIndex, e = r.endIndex
    print(i, e, type(of: i), type(of: r.makeIterator()), r.index(after: i), r.index(before: e), i < e, r.distance(from: i, to: e))
    print(Mirror(reflecting: i).displayStyle as Any, Mirror(reflecting: e).children.count, Set([i, e, i]).count)
    dump(r.index(after: i))
    let c: ContiguousArray = [1, 2, 3], s = [1, 2, 3][...], d = Data([1, 2, 3]), o = OwnList(all: [1, 2, 3])
    print(type(of: c.filter { $0 > 1 }), type(of: s.filter { $0 > 1 }), type(of: d.filter { $0 > 1 }), type(of: o.filter { $0 > 1 }), type(of: "abc".filter { $0 > "a" }), type(of: "abc"[...].filter { $0 > "a" }))
    let x = c.filter { $0 > 1 }, y = s.filter { $0 > 1 }, z = o.filter { $0 > 1 }
    print(type(of: x), type(of: y), type(of: z), c.filter { $0 > 1 }.count, c.filter { $0 > 1 })
    print(type(of: CollectionOfOne(1).filter { $0 > 1 }), type(of: (1...3).filter { $0 > 1 }), type(of: [1: 2].filter { $0.key > 1 }), type(of: Set([1]).filter { $0 > 1 }), type(of: c.dropFirst()), type(of: c.lazy.filter { $0 > 1 }))
}
indexesOfRanges()

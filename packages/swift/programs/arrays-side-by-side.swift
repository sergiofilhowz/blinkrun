// `ContiguousArray` is a type of its own beside `Array`.
import Foundation

protocol Named { static var called: String { get } }
extension Array: Named { static var called: String { "Array" } }
extension ContiguousArray: Named { static var called: String { "Contiguous of " + [Element].called } }
extension ArraySlice: Named { static var called: String { "Slice of " + [Element].called } }

func which(_ a: [Int]) -> String { "array" }
func which(_ a: ContiguousArray<Int>) -> String { "contiguous" }

struct Stack<Element> {
    var all: ContiguousArray<Element> = []
    mutating func push(_ e: Element) { all.append(e) }
    mutating func pop() -> Element? { all.popLast() }
}
final class Thing { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }

func run() {
    print(ContiguousArray<Int>.called, [Int].called, ArraySlice<Int>.called)
    var a: ContiguousArray = [3, 1, 2]
    print(a, type(of: a), String(reflecting: a), which(a), which([1]), which(Array(a)))
    a.sort()
    a[0] += 10
    a.swapAt(0, 2)
    a += [7, 8]
    print(a, a.count, a.first!, a.last!, a.contains(7), a.firstIndex(of: 8)!)
    print(type(of: a[1...2]), a[1...2], a[1...2].startIndex, type(of: a.map { $0 }), type(of: a.reversed()), type(of: a.prefix(2)))
    print(type(of: a + [1]), type(of: [1] + a), type(of: a + a), a.sorted(by: >))
    let b = a
    a.removeAll { $0 > 7 }
    a.insert(0, at: 0)
    a.replaceSubrange(0..<1, with: [5, 5])
    print(a, b, a == b, a == [5, 5, 2, 3, 7], a.hashValue == ContiguousArray([5, 5, 2, 3, 7]).hashValue)
    print(a.withUnsafeBufferPointer { $0.reduce(0, +) }, a.withContiguousStorageIfAvailable { $0.count } ?? -1)
    a.withUnsafeMutableBufferPointer { $0[0] = 100 }
    print(a, ContiguousArray(repeating: "x", count: 2), ContiguousArray("ab"), ContiguousArray(1...3), Array(a))
    var s = Stack<Thing>()
    s.push(Thing(1)); s.push(Thing(2))
    print(s.pop()!.n, s.all.count)
    s.all = []
    print("empty", s.pop() == nil)
    let any: Any = b
    print(any is [Int], any is ContiguousArray<Int>, (any as? ContiguousArray<Int>)?.count as Any, any as? [Int] as Any)
    dump(ContiguousArray([1, 2]))
    print(Mirror(reflecting: a).displayStyle!, Mirror(reflecting: a).children.count)
    print(String(data: try! JSONEncoder().encode(["k": a]), encoding: .utf8)!, try! JSONDecoder().decode(ContiguousArray<Int>.self, from: Data("[4,5]".utf8)))
    print(Data([1, 2, 3] as ContiguousArray<UInt8>) as NSData, [ContiguousArray([1]), [2, 3]].joined().map { $0 }, zip(a, b).map { $0 + $1 })
    var nested: ContiguousArray<ContiguousArray<Int>> = [[1], [2]]
    nested[1].append(3)
    nested[0][0] = 9
    print(nested, nested.flatMap { $0 }, a.min()!, a.max()!, a.dropFirst(2), a.split(separator: 2))
}
run()

// What `lazy` gives of a collection is a collection, and nothing of it is worked out before it is asked for.
func isLazy<S: LazySequenceProtocol>(_ s: S) -> String { "sequence" }
func isLazy<C: LazyCollectionProtocol>(_ c: C) -> String { "collection" }
var asked = 0
func seen(_ n: Int) -> Int { asked += 1; return n * 10 }

let all = [1, 2, 3, 4, 5, 6]
let tens = all.lazy.map(seen)
print(asked, tens.count, tens.last!, asked)
print(tens[2], tens.index(after: 2), Array(tens[1..<3]), tens.reversed().first!)
print(isLazy(all.lazy), isLazy(tens), isLazy(tens.filter { $0 > 20 }), isLazy(tens.reversed()), isLazy(tens[1...]), isLazy((1...).lazy.map { $0 }))

let even = all.lazy.filter { $0 % 2 == 0 }
print(Array(even), even.count, even.first!, even.last!, even.startIndex, even.index(before: even.endIndex))
print(even.contains(3), even.contains(4), even.filter { $0 > 2 }.map { -$0 } as [Int])
print(all.lazy.compactMap { $0 > 3 ? "\($0)" : nil }.joined(separator: "-"))
print(Array(all.lazy.flatMap { [$0, $0] }.dropFirst(9)), all.lazy.flatMap { Array(repeating: $0, count: $0 % 3) }.count)

let low = all.lazy.prefix { $0 < 4 }
print(Array(low), low.count, low.last!, Array(low.reversed()), isLazy(low))
let high = all.lazy.drop { $0 < 4 }
print(Array(high), high.first!, high.startIndex, high.count, isLazy(high))

let parts = [[1, 2], [], [3], [], []]
let joined = parts.joined()
print(Array(joined), joined.count, joined.last!, Array(joined.reversed()), joined[joined.index(joined.startIndex, offsetBy: 2)])
print(Array(parts.lazy.joined().map { $0 + 1 }), isLazy(parts.lazy.joined()))
print(Array(parts.joined(separator: [0, 0])), type(of: parts.joined(separator: [0])))
print(Array([[1], [2]].joined(separator: [])), Array([[Int]]().joined(separator: [9])), Array([[7]].joined(separator: [9])))

print(type(of: all.lazy), type(of: tens), type(of: all.lazy.lazy), type(of: tens.map { "\($0)" }))
print(Array((1...9).dropFirst(2).dropFirst(3)), Array(sequence(first: 1) { $0 * 2 }.dropFirst(2).dropFirst(1).prefix(5).prefix(2)))

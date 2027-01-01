// Lazy sequences of what is no collection, and members of what is only partly known
let x = sequence(first: 1, next: { $0 < 100 ? $0 * 2 : nil }).lazy.compactMap { $0 > 20 ? "v\($0)" : nil }.first
let y = sequence(first: 1) { $0 < 9 ? $0 + 1 : nil }.lazy.map { $0 * 2 }.filter { $0 > 5 }.first { $0 % 4 == 0 }
let z = sequence(first: 3, next: { $0 > 0 ? $0 - 1 : nil }).lazy.filter { $0 < 2 }.first(where: { _ in true })
print(x as Any, y as Any, z as Any, Array(sequence(first: 1, next: { $0 < 4 ? $0 + 1 : nil }).lazy.flatMap { [$0, $0] }))
let s = sequence(first: 1, next: { $0 < 100 ? $0 * 2 : nil })
let a = s.lazy.map { $0 + 1 }.first; print(a as Any)
let b = s.lazy.filter { $0 > 1 }.first; print(b as Any)
let c = s.lazy.compactMap { $0 > 20 ? "v\($0)" : nil }.first; print(c as Any)
let t = sequence(first: 1, next: { $0 < 4 ? $0 + 1 : nil })
print(t.lazy.flatMap { [$0, $0] }.underestimatedCount)
for x in t.lazy.flatMap({ [$0] }) { print(x) }
let u = sequence(first: 1, next: { $0 < 100 ? $0 * 2 : nil })
print(u.lazy.map { $0 + 1 }.first as Any)
print(u.lazy.map { $0 + 1 }.min as Any)
print([1, 2, 3].lazy.map { $0 + 1 }.first as Any, [1, 2, 3].lazy.filter { $0 > 1 }.count)
print(type(of: [1, 2, 3].lazy.map { $0 + 1 }.first))

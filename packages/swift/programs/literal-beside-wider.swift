// What a literal is of goes by what it is put together with, where that is wider.
class Face {}
func takes(_ d: [String: Any]) -> Int { d.count }
let more: [String: Any] = ["b": 1], f = Face()

extension Array { func plus(_ o: [Element]) -> [Element] { self + o } }
func both<K, V>(_ a: [K: V], _ b: [K: V]) -> [K: V] { a }
let all: [Any] = [1], text: [String: String] = ["c": "d"]
print(takes(["a": f].merging(more) { $1 }), both(["a": f], more).count, [f].plus(all).count, [2].plus(all).count)
let wide = ["a": f].merging(more) { $1 }, plain = ["a": "b"].merging(text) { $1 }, same = ["a": f].merging(["b": f]) { $1 }
print(type(of: wide), type(of: plain), type(of: same), type(of: [1].plus([2.5])))

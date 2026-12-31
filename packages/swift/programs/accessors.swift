struct Box {
    var log: [String] = []
    var _x = [1, 2]
    var x: [Int] {
        get { return _x }
        _modify {
            print("begin")
            defer { print("end", _x.count) }
            yield &_x
            print("after")
        }
    }
    var y: Int {
        _read { yield _x[0] }
        _modify { yield &_x[0] }
    }
}
var b = Box()
b.x.append(3)
b.y += 40
print(b.x, b.y)
b.y = 7
print(b.y)
var d = ["a": [1], "b": [2, 3]]
d["a"]!.append(5)
d["b"]?.append(9)
d["c"]?.append(9)
d["z", default: []].append(1)
d["a"]?.removeFirst()
print(d["a"]!, d["b"]!, d["c"] as Any, d["z"]!, d.count)
d["b"] = nil
print(d.count, d.keys.sorted())
var big: [Int: [Int]] = [1: []]
for i in 0..<200_000 { big[1]!.append(i) }
print(big[1]!.count, big[1]!.reduce(0, +))
var nested: [String: [String: Int]] = [:]
nested["a", default: [:]]["b", default: 0] += 1
nested["a"]?["b"]? += 1
nested["a"]?["c"] = 5
print(nested["a"]!.sorted { $0.key < $1.key }.map { "\($0.key)\($0.value)" })
func f(_ x: inout Int) throws { x += 1; if x > 100 { throw E.a } }
enum E: Error { case a }
var m = ["k": 99]
do { try f(&m["k"]!); print(m["k"]!); try f(&m["k"]!) } catch { print("thrown", m["k"]!) }

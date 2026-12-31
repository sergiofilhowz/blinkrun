struct Point { var x: Int; var y: Int
    func length() -> Double { return Double(x * x + y * y).squareRoot() }
    static let zero = Point(x: 0, y: 0)
}
let p = Point(x: 3, y: 4)
print(p)
print(p.length())
print("point: \(p.x), \(p.y)")
var total = 0
for i in 1...10 { total += i }
print(total)
let names = ["b", "c", "a"]
print(names.sorted())
print(names.map { $0 + "!" })

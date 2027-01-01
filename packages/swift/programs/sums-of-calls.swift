// Sums of what calls and elements give: each `+` may be another one until its parts are known, and what was found out on one way holds for that way only
let rows = [["a", "bb"], ["c"]], table = ["k": [1, 2]]
func twice<T>(_ x: T) -> [T] { [x, x] }
func twice(_ x: String) -> String { x + x }
func cell(_ n: Int) -> String { String(repeating: "x", count: n) }
func cell(_ n: Double) -> [Double] { [n] }
let wide = "|" + (1...12).map(String.init).joined(separator: "|") + "|\n" + String(repeating: "x", count: 10)
let line = "n," + (1...3).map(String.init).joined(separator: ",") + "\n" + cell(3)
let more = cell(2) + twice(rows[0][1]) + rows[1][0]
let list = [0] + (1...3).map { $0 * 2 } + twice(table["k"]![0])
let some = "<" + rows.map { $0.map(twice).joined(separator: "-") }.joined(separator: "/") + ">" + String(rows[0].count) + String(describing: table["z"])
let real = 1 + (1...3).map(Double.init).reduce(0, +) + cell(2.5)[0] + Double(rows[0].count)
print(wide, line, more, list, some, real, separator: "\n")

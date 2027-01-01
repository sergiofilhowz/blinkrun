// What a closure gives is known before the operator beside its call is chosen.
struct Place { var x = 1.0; static let zero = Place(x: 0) }
func + (a: Place, b: Place) -> Place { Place(x: a.x + b.x) }
func / (a: Place, b: Double) -> Place { Place(x: a.x / b) }
struct Corner { var place = Place() }

let corners = [Corner(), Corner(place: Place(x: 4))]
let middle = corners.reduce(.zero) { $0 + $1.place } / Double(corners.count)
print(middle.x)
let bytes: [UInt8] = [1, 2], reals = [1.5, 2.5], n = 3
print(bytes.reduce(0) { $0 | $1 } == 3, bytes.reduce(0) { $0 + Int($1) } / 2)
print(reals.reduce(0) { $0 + $1 } / Double(reals.count), reals.map { $0 * 2 }.reduce(0) { max($0, $1) } - reals[0])
print([1, 2].reduce(0) { $0 + $1 } + n, [1, 2].reduce(0) { $0 + Double($1) } + Double(n))
print(Double(n) * [1, 2].reduce(0) { $0 + Double($1) }, ["a"].reduce("") { $0 + $1 } + String(n))

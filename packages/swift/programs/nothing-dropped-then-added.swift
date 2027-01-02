// What drops the nils of a list before one is put at its end: the result's type comes from both, and the nils are dropped all the same.
func kind<T>(_ x: T) -> String { "\(T.self) \(x)" }
let order: [String?] = ["a", nil, "b"]
let yes = order.count > 2
let one = order.compactMap { $0 } + (yes ? [nil] : [])
print(kind(one))
let two = order.compactMap { $0 } + [nil]
print(kind(two))
let three: [String?] = order.compactMap { $0 }
print(kind(three))
let four: [String?] = order.compactMap { $0 } + [nil]
print(kind(four))
let five = order.compactMap { $0 } + ["c"]
print(kind(five))
let six = order.compactMap { x in x } + [nil, "d"]
print(kind(six))
let seven = [nil] + order.compactMap { $0 }
print(kind(seven))
let numbers: [Int?] = [1, nil, 3]
let eight = numbers.compactMap { $0.map { $0 * 2 } } + [nil]
print(kind(eight))
let nine = numbers.map { $0 } + [nil]
print(kind(nine))
func takes(_ a: [Int?]) -> Int { a.count }
print(takes(numbers.compactMap { $0 }), takes(numbers.compactMap { $0 } + [nil]))
let ten = [[1, nil], [nil, 4]].flatMap { $0 } + [nil]
print(kind(ten))
let eleven = ["5", "x"].compactMap { Int($0) } + [nil]
print(kind(eleven))
// The size of what is less than nothing by its sign alone
print(abs(-0.0), (-0.0).magnitude, abs(Float(-0.0)), abs(-2.5), abs(-3), abs(-Double.infinity), abs(-Double.nan).sign == .plus)

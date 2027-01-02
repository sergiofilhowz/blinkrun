// What a function gives for a `some P` may be another type for a newer system: the one that runs here counts.
protocol P { var told: String { get } }
extension Int: P { var told: String { "int \(self)" } }
extension String: P { var told: String { "string \(self)" } }
func f() -> some P {
    if #available(iOS 16, *) {
        return 5
    }
    return "old"
}
func g() -> some P {
    if #available(iOS 99, *) {
        return 5
    }
    if #available(iOS 17, *), #available(iOS 15, *) {
        return [1].map { $0 + 1 }[0] == 2 ? "mid" : "odd"
    }
    return 3.5.rounded() == 4 ? 3 : 4
}
var h: some P {
    if #available(iOS 99, *) { return 1 } else { return "h" }
}
print(f().told, g().told, h.told)
struct Shape { let corners: Int }
struct Glass: P { let told = "glass" }
extension Shape: P { var told: String { "shape of \(corners)" } }
func back(_ n: Int) -> some P {
    let all = n * 2
    if #available(iOS 26, *) {
        let twice = all
        _ = twice
        return Glass()
    } else {
        return Shape(corners: all)
    }
}
func ahead(_ n: Int) -> [some P] {
    if #unavailable(iOS 26) {
        return [Glass()]
    }
    if n > 2 { return [Shape(corners: n)] }
    return [Shape(corners: 0), Shape(corners: n)]
}
func dark() -> some P {
    if #available(iOS 99, *) { return Glass() } else { fatalError("no") }
}
print(back(2).told, type(of: back(2)), ahead(3).map(\.told), ahead(1).map(\.told))

// A `fallthrough` belongs to the `switch` around it, whatever loop stands between
func falls(_ n: Int, _ all: [Int]) -> [String] {
    var out: [String] = []
    switch n {
    case 0:
        out.append("zero")
        for x in all { if x == 2 { fallthrough }; out.append("\(x)") }
        out.append("end")
    case 1:
        var k = 0
        while true { k += 1; if k == 3 { out.append("k"); fallthrough } }
    case 2:
        outer: repeat { for x in all where x > 1 { out.append("r\(x)"); continue outer } } while out.count < 3
        out.append("two")
    default:
        out.append("other")
    }
    return out
}
func falling() { print(falls(0, [1, 2, 3]), falls(0, [1, 3]), falls(1, [5]), falls(2, [2]), falls(3, [])) }
falling()

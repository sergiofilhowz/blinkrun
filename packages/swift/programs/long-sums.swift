// Sums of many parts, each of which may be several things by itself: how long they take to check grows with their length, and not with all the ways there are to put them together.
import Foundation
struct K { let key: String }
struct S { let declared: [K] }
let n: Int? = 1, none: Int? = nil, m: String? = "m", d: Double? = 1, t = "t", on = true
let snap: S? = S(declared: [K(key: "k"), K(key: "l")]), gone: S? = nil
enum Side { case up, down }
let side: Side? = .down

func texts() {
    let s: String = "a" + (n.map { c in "a" + "\(c)" } ?? "-") + "a" + "b" + "c" + "d" + (snap?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-")
    print(s)
    let one = (n.map { "<" + "\($0)" } ?? "-") + (none.map { "<" + "\($0)" } ?? "-") + (snap?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (gone?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (m ?? "z")
        + (n.map { "<" + "\($0)" } ?? "-") + (none.map { "<" + "\($0)" } ?? "-") + (snap?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (gone?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (m ?? "z")
        + (n.map { "<" + "\($0)" } ?? "-") + (none.map { "<" + "\($0)" } ?? "-") + (snap?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (gone?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (m ?? "z")
        + (n.map { "<" + "\($0)" } ?? "-") + (none.map { "<" + "\($0)" } ?? "-") + (snap?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (gone?.declared.map { "\($0.key)" }.joined(separator: ",") ?? "-") + (m ?? "z")
    print(one)
    let two: String = t + "a" + String(3 + 4 * 2) + "b" + String(3 + 4 * 2) + "c" + String(1 + 1) + (on ? "x" : "a" + "\(n!)") + [1, 2].map { "\($0)" }.joined(separator: "-") + String(3 * 3) + "d" + String((n ?? 2) * 2 + 1) + "e"
    print(two)
    let three = (n.map { c in let e = c + 1; return "a" + "\(e)" } ?? "-") + (n.map { c in "a" + (m.map { "b" + $0 } ?? "x") + "\(c)" } ?? "-") + (n.map { c in let e = c + 2; return "a" + "\(e)" } ?? "-")
        + (none.map { c in let e = c + 1; return "a" + "\(e)" } ?? "-") + (n.map { c in "a" + (m.map { "b" + $0 } ?? "x") + "\(c)" } ?? "-") + (n.map(String.init) ?? "") + (m.flatMap { $0.isEmpty ? nil : $0 } ?? "y")
    print(three)
}
func numbers() {
    print((n ?? 0) + (none ?? 1) * 2 - (n ?? 3) / (none ?? 4) + (n.map { $0 + 1 } ?? 0) + (none.map { $0 + 1 } ?? 7) * 2 - (n ?? 3) / (none ?? 4) + (none ?? 10) - -(n ?? 1) + max(none ?? 1, 2))
    print((d ?? 0) + (d ?? 1) * 2 - (d ?? 3) / 4 + (d.map { $0 * 0.5 } ?? 0) + Double(n ?? 2) * 2 + Double((none ?? 2) * 3) / 4 + Double(1 + 2) + (d ?? 1) * 2)
    print((n ?? 0) == 1 && (m ?? "") != "x" && (m?.count ?? 0) > 0 && (snap?.declared.isEmpty ?? true) == false && (d ?? 1) >= 0.5 && n ?? 1 == 1 && (side ?? .up) == .down && (side ?? .up) != .up)
}
func lists() {
    let all = (n.map { [$0] + [$0 + 1] } ?? []) + (none.map { [$0] + [$0 + 1] } ?? []) + (n.map { [$0] + [$0 + 2] } ?? []) + (none.map { [$0] + [$0 + 1] } ?? []) + (n.map { [$0] + [$0 + 3] } ?? []) + [4] + (n.map { [$0] + [$0 + 4] } ?? [])
        + (n.map { [$0] + [$0 + 1] } ?? []) + (none.map { [$0] + [$0 + 1] } ?? []) + (n.map { [$0] + [$0 + 2] } ?? []) + (none.map { [$0] + [$0 + 1] } ?? []) + (n.map { [$0] + [$0 + 3] } ?? []) + [4] + (n.map { [$0] + [$0 + 4] } ?? [])
    print(all)
    print((on ? ["x"] : []) + (on ? [] : ["y"]) + (m.map { [$0] } ?? []) + ["z"] + (snap?.declared ?? []).map { $0.key } + (gone?.declared ?? []).map { $0.key } + [m ?? "a", m ?? "b"])
    print([1] + [2.5] + [3] + [4.5] + [5] + [6.5])
}
func n2(_ x: CGFloat) -> String { "\(x)" }
/// Lists of closures that have sums in them: what one closure's sum is has nothing to do with the next one's.
func closures() {
    let c: [String] = [6].map { k in "s" + n2(k) + "x" } + [7].map { k in "b" + n2(k) + "x" } + ["none " + ["a"].joined() + "x"]
    print(c)
    let d = [6, 7].map { k in "a" + n2(k) + "b" + (on ? "c" + n2(k) : "d") + "e" } + [8].flatMap { k in ["f" + n2(k) + "g", "h" + (m ?? "i" + "j") + "k"] } + [1, 2].map { i in "l" + [3].map { k in "m" + n2(k) + "n" + "\(i)" }.joined(separator: "o" + "p") + "q" }
        + ["r" + (n.map { "s" + "\($0)" + "t" } ?? "u" + "v") + "w"] + (on ? [1].map { k in "x" + n2(k) + "y" } : ["z" + "z"]) + [2].map { k in "a" + n2(k) + "b" }
    print(d)
    let e: [String] = (snap?.declared ?? []).map { k in "a" + k.key + "b" + (none.map { "c" + "\($0)" } ?? "d") } + [[1], [2, 3]].map { r in "e" + r.map { k in "f" + n2(k) + "g" }.joined(separator: "-") + "h" } + [4].map { k in "i" + n2(k) + "j" + "k" } + [5].map { k in "l" + n2(k) + "m" + "n" }
        + [6].map { k in "o" + n2(k) + "p" + "q" } + [7].map { k in "r" + n2(k) + "s" + "t" } + [8].map { k in "u" + n2(k) + "v" + "w" } + [9].map { k in "x" + n2(k) + "y" + "z" }
    print(e)
    let f = [1, 2].map { k in k * 2 + 1 } + [3].map { k in k - 1 + 2 * k } + [[4, 5]].flatMap { l in l.map { i in i + l.count * 2 } + [l.reduce(0) { $0 + $1 * 2 }] } + [6].map { k in Int(CGFloat(k) * 1.5 + 2) + 1 }
    print(f, f.reduce(0) { $0 + $1 } + f.map { $0 * 2 + 1 }.reduce(0, +) * 2 + (f.first.map { $0 + 1 + 2 } ?? 0) + f.count)
}
/// Where the optional itself is wanted, `??` gives one.
func optionals() {
    let twice: Int?? = .some(nil), deep: Int?? = 5
    print((none ?? n) as Any, (none ?? nil) as Any, (twice ?? 1) as Any, (deep ?? nil) as Any, twice ?? n ?? 3, (none ?? none ?? n)!)
    print((none ?? n).map { $0 + 1 } as Any, (twice ?? n).map { $0 + 1 } as Any, (none ?? 4 as Int?).map { $0 + 1 } as Any)
    if let x = none ?? n { print("is", x) }
    if let x = m ?? t as String? { print("is", x) }
    let wide: Int? = none ?? 3, any: Any = none ?? "a" as Any, kept: Any? = m ?? t
    print(wide as Any, any, kept as Any, type(of: none ?? 3), type(of: none ?? n), type(of: twice ?? 1), type(of: m ?? "a"))
    let real: Double = d ?? 1, list: [Int?] = [none ?? 1, n ?? none, none ?? nil], table = ["a": none ?? 1, "b": n ?? 2]
    print(real, list, table.values.sorted(), [none ?? 1, n ?? 2], [none ?? n, n ?? none])
    print(m ?? m ?? m ?? m ?? m ?? m ?? m ?? m ?? "a", none ?? none ?? none ?? none ?? none ?? none ?? none ?? 9)
}
texts(); numbers(); lists(); closures(); optionals()

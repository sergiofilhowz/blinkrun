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
/// Of a type of one's own with several `init`s, and of functions of one name that all give the same.
struct Key: ExpressibleByStringLiteral, ExpressibleByStringInterpolation { init(stringLiteral v: String) {} }
struct W {
    var s: String
    init(_ k: Key, a: Int? = nil) { s = "k" }; init<S: StringProtocol>(_ s: S) { self.s = "s" }; init(_ n: Int) { s = "i" }; init(_ d: Double) { s = "d" }
    static func + (a: W, b: W) -> W { var c = a; c.s += b.s; return c }
    func bold() -> W { var c = self; c.s += "!"; return c }
}
func g(_ k: Key, a: Int? = nil) -> String { "k" }
func g<S: StringProtocol>(_ s: S) -> String { "s" }
func g(_ n: Int) -> String { "i" }
func g(_ d: Double) -> String { "d" }
struct Q {
    static func h(_ k: Key) -> String { "k" }; static func h(_ n: Int) -> String { "i" }; static func h(_ d: Double) -> String { "d" }
    func h<S: StringProtocol>(_ s: S) -> String { "s" }; func h(_ d: Double) -> String { "d" }
}
func own() {
    let i = 1, q = Q()
    let w = W("a") + W("a \(i)") + W(3 + 4) + W("t").bold() + W(i * 2) + W(1 / 2.0) + W("a" + "b") + W("a") + W("a \(i)") + W(3 + 4) + W("t").bold() + W(i * 2) + W(1 / 2.0) + W("a" + "b") + W("a") + W("a \(i)") + W(3 + 4) + W("t").bold() + W(i * 2) + W(1 / 2.0) + W("a" + "b")
    print(w.s)
    let f = g("a") + g("a \(i)") + g(3 + 4) + q.h("a") + Q.h(i * 2) + g(1 / 2.0) + g("a" + "b") + Q.h(1 / 2.0) + q.h(1 + 2) + g("a") + g("a \(i)") + g(3 + 4) + q.h("a") + Q.h(i * 2) + g(1 / 2.0) + g("a" + "b") + Q.h(1 / 2.0) + q.h(1 + 2) + g("a") + g("a \(i)") + g(3 + 4) + q.h("a") + Q.h(i * 2) + g(1 / 2.0) + g("a" + "b") + Q.h(1 / 2.0) + q.h(1 + 2)
    print(f)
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
texts(); numbers(); lists(); closures(); own(); optionals()

// A list of pairs at the end of a sum: what is in one has nothing to do with the others.
protocol Shown { var told: String { get } }
enum Ink { case red, blue }
struct Name: ExpressibleByStringInterpolation { let text: String; init(stringLiteral text: String) { self.text = text } }
struct Word: Shown {
    var told: String
    init(_ key: Name) { told = "key " + key.text }
    init<S: StringProtocol>(_ text: S) { told = "text " + text }
    init(verbatim text: String) { told = "as is " + text }
    func ink(_ ink: Ink?) -> Word { var w = self; w.told += ink.map { " in \($0)" } ?? ""; return w }
}
struct Padded<S: Shown>: Shown { let of: S, by: Double; var told: String { "(\(of.told)) by \(by)" } }
extension Shown {
    func pad(_ by: Double) -> some Shown { Padded(of: self, by: by) }
    func pad(_ side: Ink, _ by: Double? = nil) -> some Shown { Padded(of: self, by: by ?? 1) }
}
struct Box: Shown { let told: String; init<S: Shown>(_ of: S) { told = "[" + of.told + "]" }; init<S: Shown>(erasing of: S) { told = of.told } }
struct Count: Shown { let told: String; init<F: BinaryFloatingPoint>(of: F) { told = "\(Double(of))" }; init<I: BinaryInteger>(whole: I) { told = "\(whole)" } }
struct Held<S: Shown>: Shown { let make: () -> S; init(_ make: @escaping () -> S) { self.make = make }; var told: String { make().told } }
@resultBuilder enum Rows {
    static func buildBlock() -> [any Shown] { [] }
    static func buildBlock<each S: Shown>(_ s: repeat each S) -> [any Shown] { var out: [any Shown] = []; repeat out.append(each s); return out }
}
struct Row: Shown { let all: [any Shown]; init(@Rows _ all: () -> [any Shown]) { self.all = all() }; var told: String { all.map(\.told).joined(separator: " + ") } }
let inks: [(String, Ink)] = [("red", .red), ("blue", .blue)], sizes: [Double] = [8, 10.5]
var pairs: [(String, Box)] {
    inks.map { ($0.0, Box(Word("Hop").ink($0.1))) } + sizes.map { ("size \(Int($0))", Box(Word("Hop").pad($0))) } + sizes.map { ("side \(Int($0))", Box(Word("Hop").pad(.red, $0))) } + [
        ("plain 0", Box(Word("Hop"))), ("inked 0", Box(Word("Hop").ink(.red))), ("padded 0", Box(Word("Hop").pad(4))), ("both 0", Box(Word("Hop").ink(.red).pad(0.5))), ("boxed 0", Box(Box(Word("Hop")))), ("row 0", Box(Row { Word("Hop"); Word("hop").ink(.blue) })), ("ink by name 0", Box(Word("Hop").ink(Ink.red))), ("key 0", Box(Word("Hop \(1)"))), ("text 0", Box(Word(String("Hop")))), ("empty 0", Box(Row {})), ("made 0", Box(Held { let w = Word("Hop"); return w }.pad(2))), ("number 0", Box(Count(of: 0.5))),
        ("plain 1", Box(Word("Hop"))), ("inked 1", Box(Word("Hop").ink(.red))), ("padded 1", Box(Word("Hop").pad(4))), ("both 1", Box(Word("Hop").ink(.red).pad(0.5))), ("boxed 1", Box(Box(Word("Hop")))), ("row 1", Box(Row { Word("Hop"); Word("hop").ink(.blue) })), ("ink by name 1", Box(Word("Hop").ink(Ink.red))), ("key 1", Box(Word("Hop \(1)"))), ("text 1", Box(Word(String("Hop")))), ("empty 1", Box(Row {})), ("made 1", Box(Held { let w = Word("Hop"); return w }.pad(2))), ("number 1", Box(Count(of: 0.5))),
        ("plain 2", Box(Word("Hop"))), ("inked 2", Box(Word("Hop").ink(.red))), ("padded 2", Box(Word("Hop").pad(4))), ("both 2", Box(Word("Hop").ink(.red).pad(0.5))), ("boxed 2", Box(Box(Word("Hop")))), ("row 2", Box(Row { Word("Hop"); Word("hop").ink(.blue) })), ("ink by name 2", Box(Word("Hop").ink(Ink.red))), ("key 2", Box(Word("Hop \(1)"))), ("text 2", Box(Word(String("Hop")))), ("empty 2", Box(Row {})), ("made 2", Box(Held { let w = Word("Hop"); return w }.pad(2))), ("number 2", Box(Count(of: 0.5))),
    ]
}
for (name, box) in pairs { print(name, box.told) }

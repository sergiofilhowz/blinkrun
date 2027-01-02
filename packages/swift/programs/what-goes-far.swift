// What says of which type something is may stand far from it, or come after it
import Foundation
enum Tree: ExpressibleByStringLiteral, ExpressibleByDictionaryLiteral, ExpressibleByArrayLiteral, ExpressibleByIntegerLiteral, CustomStringConvertible {
    case text(String), number(Int), list([Tree]), table([String: Tree])
    init(stringLiteral s: String) { self = .text(s) }
    init(integerLiteral i: Int) { self = .number(i) }
    init(arrayLiteral all: Tree...) { self = .list(all) }
    init(dictionaryLiteral all: (String, Tree)...) { self = .table(Dictionary(uniqueKeysWithValues: all)) }
    var list: [Tree]? { if case .list(let all) = self { return all }; return nil }
    var description: String {
        switch self {
        case .text(let s): return "\"\(s)\""
        case .number(let i): return "\(i)"
        case .list(let all): return "[" + all.map(\.description).joined(separator: ", ") + "]"
        case .table(let all): return "{" + all.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: ", ") + "}"
        }
    }
}
// Two literals of a list or a table, whose type the `.list` says that all of it goes to
func found(_ names: [String], _ known: [String: Int]) -> Tree {
    ["found": .list(names.map { known[$0] != nil ? ["name": .text($0)] : ["name": .text($0), "error": "none"] })]
}
func halves(_ all: [Int]) -> Tree { .list(all.map { $0 > 1 ? [1] : [1, "a"] }) }
func wide(_ all: [Int]) -> [[Double]] { all.map { $0 > 1 ? [1] : [1, 2] } }
// Several statements that give a `.x`, where a `??` says what that is of
func told(_ answer: Tree?, _ all: [(key: String, more: Tree)], _ stands: [String: [String: Tree]]) -> Tree? {
    answer ?? ["all": .list(all.map { key, more in
        let parts = key.split(separator: "/").map(String.init)
        let own: [String: Tree] = ["name": .text(parts[0]), "more": more]
        return .table(own.merging(stands[key] ?? ["line": .text("of \(key)")]) { _, b in b })
    })]
}
print(found(["a", "b"], ["a": 1]), halves([1, 2]), wide([1, 2]))
print(told(nil, [("x/y", 1), ("z/w", [2])], ["x/y": ["line": "own"]]) as Any, told("is there", [], [:]) as Any)

// A `nil` in more than one of some tuples
for (version, says, count) in [("1.0", nil, 1), ("1.1", nil, 2), ("1.2", "{}", 3)] { print(version, says.map { $0 + "!" } ?? "nothing", count) }
let pairs = [("a", nil), ("b", nil), ("c", 4)]
print(pairs.compactMap { $0.1.map { $0 + 1 } })

// The closure of a sum says what the numbers beside it are
func near<T: FloatingPoint>(_ a: T, _ b: T, by: T) -> Bool { abs(a - b) <= by }
let sizes = [CGSize(width: 2, height: 3), CGSize(width: 4, height: 5)]
print(near(sizes.reduce(0) { $0 + $1.width * $1.height }, 13 * 2, by: 1), near(sizes.reduce(0) { $0 + $1.width }, 7, by: 0.5))

// A choice of texts where a pointer is wanted
func long(_ s: UnsafePointer<CChar>?) -> Int { s.map { strlen($0) } ?? -1 }
for on in [true, false] { setenv("WHAT_GOES_FAR", on ? "1" : "off", 1); print(ProcessInfo.processInfo.environment["WHAT_GOES_FAR"] ?? "none", long(on ? "one" : "three")) }

// Ranges of a `CGFloat` where those of a `Double` are wanted, and the other way around
func span(_ r: ClosedRange<Double>, _ other: ClosedRange<Double>?) -> Double { r.upperBound - r.lowerBound + (other?.upperBound ?? 0) }
func room(_ from: CGFloat, _ to: CGFloat) -> ClosedRange<Double>? { to > 0 ? from...max(from, to) : nil }
let (left, width): (CGFloat, CGFloat) = (1.5, 4)
let real = 2.5
let back: ClosedRange<CGFloat> = real...(real + 1)
print(span(-left...max(width - left, 0), Optional(1).map { _ in (left - 1)...(left + width) }), room(1, 3) as Any, room(1, 0) as Any, back)

// `self` may be left out in a `Task`, whatever else it captures
@MainActor final class Counter {
    var all: [String: Int] = [:], told: Int?
    private func over(_ n: Int?) { told = n }
    func count(_ key: String) -> Task<Void, Never> {
        Task { [left = told == nil ? 2 : 1, key] in
            for _ in 0..<left { all[key, default: 0] += 1 }
            over(all[key])
        }
    }
}
let counter = Counter()
await counter.count("a").value
await counter.count("a").value
print(counter.all, counter.told as Any)

// What a `lazy var` is made of is found out in an `init` that comes before it.
final class Loss { let name: String, then: () -> Void; init(_ name: String, _ then: @escaping () -> Void) { self.name = name; self.then = then }; var isOver: Bool { name.isEmpty } }
final class Keeper {
    let name: String
    private var ask: (() -> Bool)?
    init(name: String) {
        self.name = name
        ask = { [weak self] in
            guard let self else { return true }
            return loss.isOver
        }
    }
    private lazy var loss = Loss(name) { [weak self] in print("lost", self?.name ?? "") }
    func say() { print(ask?() as Any); loss.then() }
}
Keeper(name: "k").say(); Keeper(name: "").say()

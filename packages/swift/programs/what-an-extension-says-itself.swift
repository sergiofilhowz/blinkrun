// What one extension says goes before what `Comparable` brings in another; names between backticks;
// keys that say a part of themselves; a clock's `Duration` is the one of its instants
import Foundation

struct Tagged<Tag, RawValue> { var rawValue: RawValue }
extension Tagged: Comparable where RawValue: Comparable {
    static func < (a: Tagged, b: Tagged) -> Bool { a.rawValue < b.rawValue }
}
extension Tagged: Equatable where RawValue: Equatable {}
enum Tag {}
func same<X: Equatable>(_ a: X, _ b: X) { print(a == b) }
same(Tagged<Tag, Bool>(rawValue: true), Tagged<Tag, Bool>(rawValue: false))
print(Tagged<Tag, Int>(rawValue: 1) < Tagged<Tag, Int>(rawValue: 2))

struct Steps<C: Clock> {
    let interval: C.Instant.Duration
    func next(_ from: C.Instant, _ clock: C) -> C.Instant {
        from.advanced(by: interval * Int((from.duration(to: clock.now) / interval).rounded(.up)))
    }
}
extension Clock where Duration: Hashable {
    func alone(_ of: Self.Duration) -> Set<Self.Duration> { [of] }
}
print(ContinuousClock().alone(.seconds(1)).count)
let start = ContinuousClock.now
print(Steps<ContinuousClock>(interval: .seconds(5)).next(start, ContinuousClock()) == start.advanced(by: .seconds(5)))

enum Word: String, CaseIterable, Codable { case `init`, `deinit`, `subscript`, `self`, other }
print(Word.allCases, Word.`init`, Word.deinit == .deinit, Word(rawValue: "init") as Any)
func number(_ word: Word) -> Int {
    switch word {
    case .`init`: 1
    case .deinit: 2
    case .subscript: 3
    case .`self`: 4
    default: 5
    }
}
print(Word.allCases.map(number))
struct Words: Codable {
    var `init` = 1, `deinit` = 2
    var `subscript` = [3]
    subscript(i: Int) -> Int { self.subscript[i] }
    init() {}
}
extension Words { init(_ x: Int) { self.init(); self.`init` = x } }
print(Words()[0], Mirror(reflecting: Words()).children.map { $0.label! }, [1].map(Words.init).count)
print(Words(4).`init`)

struct Element: Codable {
    let element: String
    private enum CodingKeys: CodingKey {
        case element
        var stringValue: String { "key" }
    }
}
print(String(decoding: try JSONEncoder().encode(Element(element: "a")), as: UTF8.self))

extension Tagged: AdditiveArithmetic where RawValue: AdditiveArithmetic {
    static var zero: Tagged { Tagged(rawValue: .zero) }
    static func + (a: Tagged, b: Tagged) -> Tagged { Tagged(rawValue: a.rawValue + b.rawValue) }
    static func - (a: Tagged, b: Tagged) -> Tagged { Tagged(rawValue: a.rawValue - b.rawValue) }
}
extension Tagged: Strideable where RawValue: Strideable {
    func distance(to other: Tagged) -> RawValue.Stride { rawValue.distance(to: other.rawValue) }
    func advanced(by n: RawValue.Stride) -> Tagged { Tagged(rawValue: rawValue.advanced(by: n)) }
}
print(Tagged<Tag, Int>(rawValue: 1) + Tagged(rawValue: 2) == Tagged(rawValue: 3), (Tagged<Tag, Int>(rawValue: 1)..<Tagged(rawValue: 4)).count)

// A `nil` says that it is an optional, and what is done with it says of what.

struct Signal<Element> {
    let all: [Element]
    func scan<U>(_ first: U, _ next: (U, Element) -> U) -> Signal<U> {
        var out = [U](), last = first
        for one in all { last = next(last, one); out.append(last) }
        return Signal<U>(all: out)
    }
}
protocol Maybe { associatedtype Inside; var inside: Inside? { get } }
extension Optional: Maybe { var inside: Wrapped? { self } }
extension Signal where Element: Maybe {
    func withoutNothing() -> Signal<Element.Inside> { Signal<Element.Inside>(all: all.compactMap { $0.inside }) }
}

// Types whose names begin small, in patterns
enum Fault: Error {
    enum parser: Error { case empty, unexpected(String) }
    enum writer: Error { case full }
}
func say(_ error: any Error) -> String {
    switch error {
    case Fault.parser.empty: return "nothing there"
    case Fault.parser.unexpected(let what): return "unexpected \(what)"
    case Fault.writer.full: return "full"
    default: return "other"
    }
}

// The types written for a closure's names say what a tuple is made of.
struct Box { var made = [String](); mutating func register<A, R>(_ make: @escaping (A) -> R) { made.append("\(A.self) -> \(R.self)") }
    mutating func register<A, B, R>(_ make: @escaping (A, B) -> R) { made.append("\(A.self), \(B.self) -> \(R.self)") } }

func onlyNothing() {
    let sums: Signal<Int> = Signal(all: [1, 2, 3, 4]).scan(nil) { last, one in one == 1 ? nil : (last ?? 0) + one }.withoutNothing()
    print(sums.all)
    print(say(Fault.parser.empty), say(Fault.parser.unexpected("x")), say(Fault.writer.full), separator: "; ")
    var box = Box()
    box.register { (a: Int, b: Int) in "\(a + b)" }
    box.register { (a: String) in a.count }
    print(box.made)
}
onlyNothing()

class Control { var isSelected = false { didSet { print("base", isSelected) } }; var n = 0 }
class Button: Control { override var isSelected: Bool { didSet { print("button", oldValue, isSelected) } } }
class Tab: Button { override var isSelected: Bool { didSet { print("tab", oldValue, isSelected) } }; override var n: Int { willSet { print("n", newValue) } } }
final class Last: Tab {
    override var isSelected: Bool { willSet { print("last will", newValue) } didSet { print("last", oldValue, isSelected) } }
    override var n: Int { get { super.n * 2 } set { super.n = newValue + 1 } }
}
let t = Tab(); t.isSelected = true; t.isSelected.toggle(); t.n += 2
let l = Last(); l.isSelected = true; l.isSelected.toggle(); l.n += 2; print(l.n)
var c: Control? = Last(); c?.isSelected = true; c?.n = 5; print(c!.n, c!.isSelected)
protocol Bytes { func with<R>(_ body: ([UInt8]) throws -> R) rethrows -> R }
struct Typed: Bytes { func with<R, E: Error>(_ body: ([UInt8]) throws(E) -> R) throws(E) -> R { try body([1, 2]) } }
struct Bad: Error {}
func use(_ b: some Bytes) -> Int { b.with { $0.count } }
func use2(_ b: any Bytes) -> String { do { return try b.with { _ in throw Bad() } } catch { return "\(error)" } }
print(use(Typed()), use2(Typed()))

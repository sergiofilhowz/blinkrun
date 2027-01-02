// What a protocol asks for stands beside the extension that says it of another module's type.
import Library
extension Fault: @retroactive Equatable {}
public func ==(a: Fault, b: Fault) -> Bool { "\(a)" == "\(b)" }
extension Plain: Sized {}
public func <(a: Plain, b: Plain) -> Bool { a.a < b.a }
func same<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }
func less<T: Sized>(_ a: T, _ b: T) -> Bool { a < b }
print(same(Fault.one("a"), .one("a")), same(Fault.one("a"), .two("a", 1)), Fault.one("b") == .one("b"), [Fault.one("a")] == [.one("b")], less(Plain(1), Plain(2)))

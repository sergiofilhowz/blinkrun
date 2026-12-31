let all: [Duration] = [.seconds(3599), .seconds(3599.0), .seconds(3599.9999), .seconds(-2.5), .seconds(0.1), .milliseconds(1.5), .milliseconds(1500), .microseconds(2.7), .nanoseconds(7), .nanoseconds(1.5), .seconds(1e-18), .zero, Duration(secondsComponent: 3, attosecondsComponent: -5), .seconds(-3) + .milliseconds(1)]
for d in all { print(d, d.components, d / .seconds(1), d * 3, d * 1.1, d / 7, d / 0.3, d == .zero, d < .seconds(1), d.attoseconds) }
var x = all[0]; x += .seconds(1); x *= 2; x /= 3; x -= .milliseconds(1); print(x, x.hashValue == x.hashValue, Set(all).count)
print(all[1] / all[3], all.max()!, all.min()!)
func f<T>(_ v: T) -> Any? { v }; func g<T>(_ v: T) -> String { let a: Any? = v; return "\(a!)" }; func h<T>(_ v: T) -> Any { v }
print(f(Optional(1)) as Any, f(1) as Any, g(Optional(2)), g("s"), h(Optional(3))); if let v = f(Optional<Int>.none) { print("some", v) } else { print("none") }
struct Box<T> { var t: T; var any: Any? { t }; func all() -> [Any?] { [t, nil] }; func call(_ f: (Any?) -> String) -> String { f(t) } }; print(Box(t: Optional(4)).any as Any, Box(t: Optional(5)).all(), Box<Int?>(t: nil).any == nil, Box(t: Optional(6)).call { "\($0 as Any)" })
func k<T>(_ v: T?) -> Any? { v }; print(k(Optional(7)) as Any, k(Optional(Optional(8))) as Any); func m(_ f: () throws -> Any?) rethrows -> String { "\(try f()!)" }; func n<T>(_ v: T) -> String { m { v } }; print(n(Optional(9)))

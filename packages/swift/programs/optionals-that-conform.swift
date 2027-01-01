// An optional that conforms by itself goes to the protocol as it is, whether there is something in it or not.
protocol Shown { var words: String { get } }
extension Optional: Shown where Wrapped: Shown { var words: String { map { "some " + $0.words } ?? "nothing" } }
extension String: Shown { var words: String { self } }
func look(_ a: Any) { if let v = a as? any Shown { print(v.words, type(of: v)) } else { print("none") } }
let n: String? = nil, s: String? = "x", k: Int? = nil
look(n as Any); look(s as Any); look("z"); look(k as Any)
if case let v as any Shown = n as Any { print(v.words) }
print((n as Any) is any Shown, (k as Any) is any Shown)
struct Keeps<V> { var v: V?; mutating func take(_ x: Any) { v = x as? V; print(v == nil ? "nil" : "there") } }
var one = Keeps<String?>(v: nil); one.take(n as Any); one.take(s as Any); one.take(1)

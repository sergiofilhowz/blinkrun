// What the ways of an `if` give together, members of types that only the other side says, and values
// that are there when none is given.
import Foundation
protocol Field: Equatable {}
enum Kind: Equatable { case new, old }
enum Conn: Field { case password, user }
enum Buck: Field { case password, key }
struct Write<F: Field>: Equatable { let field: F; let name: String; let kind: Kind }
struct Plan<F: Field> { var writes: [Write<F>] }
func same<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ m: @autoclosure () -> String = "") rethrows { print(try a() == b()) }
let plan = Plan(writes: [Write(field: Conn.password, name: "x", kind: .new)])
same([Write(field: .password, name: "x", kind: .new)], plan.writes)
same([Write(field: .user, name: "x", kind: .new)], plan.writes)

func answers() -> [Int: String] { [1: "a", 2: "b"] }
same(["a", "b"], [answers()[1], answers()[2]])

func local() {
    let size = 3.5, other: CGFloat = 8
    func frame(_ y: CGFloat, _ top: CGFloat? = other) -> CGFloat { y + (top ?? 0) }
    print(frame(1), frame(1, 2), frame(1, nil), size)
}
local()

enum Name: String { case a, b, c }
struct Spec { let id: Name }
let specs = [Spec(id: .a), Spec(id: .b), Spec(id: .c)]
for temporary in [nil] + specs.map(\.id).filter({ $0 != .b }) { print(temporary as Any) }

enum Chars {
    static func wide(_ c: Character, wide: Bool = false) -> Bool { c.isASCII || !wide }
}
print(["a", "é"].contains { Chars.wide($0, wide: true) })
enum Part { case line(CGPoint, CGPoint), code(Int, lang: String?, text: String) }
let parts: [Part] = [.line(CGPoint(x: 1, y: 2), CGPoint(x: 0, y: 0)), .code(3, lang: nil, text: "x"), .code(3, lang: "swift", text: "y")]
let sides = parts.compactMap { if case .line(let from, _) = $0 { from } else { nil } }
print(sides[0].x, sides.count)
let code = parts.compactMap { if case .code(_, let lang, _) = $0 { return lang } else { return nil } }
print(code, code.count)
var open: Set<String> = []
let toggle = { if open.contains("x") { open.remove("x") } else { open.insert("x") } }
toggle(); print(open); toggle(); print(open)
enum JSON { case object([String: JSON]), array([JSON]), string(String), number(Double), null
    static func of(_ s: String?) -> JSON { s.map { .string($0) } ?? .null }
    static func of(_ s: Int) -> JSON { .number(Double(s)) }
    static func of(_ s: Int64) -> JSON { .number(Double(s)) }
    static func of(_ s: Bool) -> JSON { .null }
    static func of(_ s: [String]) -> JSON { .array(s.map { .string($0) }) }
}
struct Tab { var id: String, title: String?, last: Int }
func snapshot(_ tabs: [Tab]) -> JSON {
    var o: [String: JSON] = [
        "tabs": .array(tabs.map { t in
            var e: [String: JSON] = ["id": .of(t.id), "last": .of(t.last)]
            if let v = t.title { e["title"] = .of(v) }
            return .object(e)
        }),
        "opened": .of(true),
    ]
    o["n"] = .of(3)
    return .object(o)
}
if case .object(let o) = snapshot([Tab(id: "a", title: "t", last: 3)]) { print(o.keys.sorted()) }
struct E: Equatable { var id: String = UUID().uuidString.lowercased(); var name: String; var host: String; var port: Int = E.standard; var when: Int64 = 0
    static let standard = 4
    init(id: String = UUID().uuidString.lowercased(), name: String, host: String, port: Int = E.standard, secure: Bool = false, space: String = "") { self.id = id; self.name = name; self.host = host; self.port = port }
}
final class Session { init(env: E, identity: Int, transport: String? = nil) { print(env.name) } }
_ = Session(env: E(name: "n", host: "h", port: 1, space: "default"), identity: 3)

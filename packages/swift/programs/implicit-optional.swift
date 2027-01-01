enum Light: Equatable { case red, green, none; static let opt: Light? = .red; static func make(_ x: Int) -> Light { x > 0 ? .green : .red } }
func a(_ s: Light?, _ g: Bool) -> Light? { s ?? (g ? .green : nil) }
func b(_ s: Light?, _ g: Bool) -> Light? { s ?? (g ? .opt : nil) }
func c(_ g: Bool) -> Light? { g ? .make(1) : .none }
func d(_ g: Bool) -> Light?? { g ? .red : .none }
func e(_ x: Int) -> Light? { switch x { case 0: .green; case 1: .none; default: nil } }
func f(_ x: Light?) -> String { switch x { case .green?: "green"; case .some(.red): "red"; case .none: "nil"; default: "other" } }
let arr: [Light?] = [.green, nil, .none, .opt, .make(0)]
let dict: [String: Light?] = ["a": .green, "b": nil]
func g(_ b: Light? = .green, _ c: Light?...) -> [Light?] { [b] + c }
print(a(nil, true) as Any, b(nil, true) as Any, c(true) as Any, c(false) as Any, d(true) as Any, d(false) as Any, e(0) as Any, e(1) as Any, e(2) as Any, arr, dict["a"] as Any, g(.red, .green, nil, .opt), f(.green), f(.red), f(nil), f(Light.none))
var v: Light? = nil; v = true ? .green : nil; print(v == .green, v != .none, v ?? .red)

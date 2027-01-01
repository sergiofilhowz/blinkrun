// An `any` that is given where a type is asked for that conforms, found out early and late, by value, by place and in an optional
protocol P { var n: Int { get } }; extension Int: P { var n: Int { self } }; extension String: P { var n: Int { count } }
func need<T: P>(_ x: T) -> String { "\(T.self) \(x.n)" }
func over(_ x: Int) -> any P { x }
func over(_ x: String) -> any P { x }
var ps: [any P] = [1, "b"], d: [String: any P] = ["a": 1], i = 0, n = 5
func change<T: P>(_ x: inout T) -> String { "\(T.self) \(x.n)" }
func maybe<T: P>(_ x: T?) -> String { "\(T.self) \(x?.n ?? 0)" }
print(need(ps[1]), need(over(1)), need(over("x")), need(d["a"]!), need(d["a", default: "q"]), maybe(ps[1]), change(&ps[1]))
for p in ps { print(need(p), maybe(p)) }

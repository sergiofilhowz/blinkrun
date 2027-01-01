// What `try?` makes of a function that gives an optional itself
struct E: Error {}
func f(_ k: Int) throws -> [String: Int]? { if k == 0 { throw E() }; return k == 1 ? nil : ["a": 1] }
func g(_ k: Int) throws -> Int { if k == 0 { throw E() }; return k }
func want(_ x: [String: Int]??) -> String { switch x { case nil: "outer"; case .some(nil): "inner"; case .some(.some(let d)): "\(d)" } }
func wantG(_ x: Int??) -> String { switch x { case nil: "outer"; case .some(nil): "inner"; case .some(.some(let d)): "\(d)" } }
for k in 0...2 {
    if case .some(.none) = (try? f(k)) { print(k, "gone") } else { print(k, "there") }
    if case .some(.some(let d)) = (try? f(k)) { print(k, d) }
    let x: [String: Int]?? = try? f(k)
    print(want(x), want(try? f(k)), want((try? f(k))))
    let y: Int?? = try? g(k)
    print(wantG(y))
    let z = try? f(k)
    print(want(z), type(of: z))
    let w = [try? f(k), nil] as [[String: Int]??]
    print(want(w[0]))
    if let q = try? f(k) { print("let", q) }
}

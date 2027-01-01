struct User { var id: Int }
print(User?(nil) as Any, Optional<User>(nil) as Any, User?(.init(id: 1)) as Any, Int?(nil) as Any, Int??(nil) as Any, Int?(3) as Any)
let n = String?(nil); print(n ?? "none")
typealias M = Int?
print(M(nil) as Any, M(5) as Any, [Int]?([1]) as Any)
struct N: ExpressibleByNilLiteral { var how: String; init(nilLiteral: ()) { how = "nil" }; init(_ x: Int?) { how = "init" } }
print(N(nil).how, N(3).how)
func wrap<T>(_ t: T.Type) -> T? { T?(nil) }
print(wrap(Int.self) as Any)

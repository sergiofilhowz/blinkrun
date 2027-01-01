// `init()` beside that of the fields
protocol I0 { init() }
struct I6: I0 { var a = 1; private var b = 2 }
struct I7: I0 { var a = 1 }
func mk<T: I0>(_: T.Type) -> T { T() }
print(mk(I6.self), mk(I7.self), I7(), I7(a: 2), I7.init(), ([(), ()] as [()]).map(I7.init))
struct Rec: Codable { var a = 1; var n: String? }
print(Rec(), Rec(n: "x"))

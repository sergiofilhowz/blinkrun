struct Bad: Error {}
func opt<R>(_ body: () throws -> R?) -> R.Type { _ = try? body(); return R.self }
func one<R>(_ body: () throws -> R) -> R.Type { _ = try? body(); return R.self }
print(one { throw Bad() })
print(opt { throw Bad() })
print(opt { print("a") })
print(opt { })
print(opt { print("b"); throw Bad() })
print(opt { while true { throw Bad() } })
func both<R>(_ body: () throws -> R) -> String { _ = try? body(); return "one \(R.self)" }
func both<R>(_ body: () throws -> R?) -> String { _ = try? body(); return "opt \(R.self)" }
print(both { throw Bad() })
print(both { print("c") })
print(both { print("c"); print("d") })
print(both { nil as Int? })
print(both { print("c"); return 3 as Int? })
print(both { print("c"); return 3 })
print(opt { })
print(opt { print("b"); print("c") })
print(opt { for _ in 0..<1 { print("l") } })
let b: () -> Void? = { print("x"); print("y") }
print(b() as Any)
let g: () -> Void? = { if CommandLine.argc > 9 { return }; print("z") }
print(g() as Any != nil)
print(both { 3 })
print(both { return 3 })
print(both { print("c"); return 3 })
print(both { print("c"); return "s" })
print(both { let x = 3; return x })
print(both { let x = 3; if x > 2 { return x }; return 4 })
print(both { let x = 3; return x + 1 })
let h: () -> Void? = { let x = 1; if x == 1 { return }; print("z") }
print(h() as Any)

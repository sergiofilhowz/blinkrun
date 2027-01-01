func no() -> Never { fatalError("no") }
func words() -> String! { no() }
func run(_ on: Bool) -> Int { guard on, let s = words() else { return 0 }; return s.count }
print(run(false))

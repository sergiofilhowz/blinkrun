struct Box { func callAsFunction(_ f: () -> Int) -> Int { f() + 1 } }
func with(_ f: (Box) -> Int) -> Int { f(Box()) }
print(with { $0 { 4 }.advanced(by: 1) })
print(with { b in b { 4 }.advanced(by: 1) })
func apply(_ f: ((Int) -> Int) -> Int) -> Int { f { $0 * 2 } }
print(apply { $0(3).advanced(by: 1) })
func twice(_ f: (() -> Int) -> Int) -> [Int] { [f { 1 }, f { 2 }] }
print(twice { $0() + 1 })
func maps(_ f: (((Int) -> Int) -> [Int])) -> Int { f { $0 }.count }
print(maps { g in [1, 2].map(g) })
func over(_ f: ((Int, Int) -> Bool) -> Void) { f { $0 < $1 } }
over { let less = $0; print([3, 1, 2].sorted { less($0, $1) }) }

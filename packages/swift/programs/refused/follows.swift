// ways: --language=6 --warnings
// What is wrong only because a name isn't there isn't told beside it.
func scaled(_ all: [Float]) -> Float {
    let by = 1.0 / missing.level // refused: cannot find 'missing' in scope
    return min(all[0] * by, 1.0)
}
func opened() -> Int {
    guard case .some(let c) = missing.first else { return 0 } // refused: cannot find 'missing' in scope
    let later: Missing // refused: cannot find type 'Missing' in scope
    later = c
    return c.count
}
extension Missing { func a() {} } // refused: cannot find type 'Missing' in scope
extension String.Missing { func b() {} } // refused: 'Missing' is not a member type of struct 'Swift.String'

enum Found { case one(Int), none }
func told(_ f: Found) -> Int {
    if case .two(let n) = f { return n } // refused: type 'Found' has no member 'two'
    if case .none(let n) = f { return n } // refused: pattern with associated values does not match enum case 'none'
    return 0
}
func each<N: Sequence>(_ n: N) where N.Element: Missing { for x in n { x.go() } } // refused: cannot find type 'Missing' in scope
func any<N: Missing>(_ n: N) -> Int { n.count } // refused: cannot find type 'Missing' in scope
enum Trouble: Missing { case a } // refused: cannot find type 'Missing' in scope
func fails() throws { throw Trouble.a }
struct Maker { init(from m: Missing = .usual) {} // refused: cannot find type 'Missing' in scope
    func get() -> Missing { .usual } } // refused: cannot find type 'Missing' in scope
func made(_ m: Missing) { _ = Maker(from: m); _ = Maker(from: .other); if let n = m.next { print(n) } } // refused: cannot find type 'Missing' in scope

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

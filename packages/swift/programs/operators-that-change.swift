// Operators of one's own that change what they are given
prefix operator ++
postfix operator ++
prefix operator +++
infix operator <+>
prefix func ++(a: inout Int) -> Int { a += 1; return a }
prefix func +++(a: inout Int) -> Int { a += 10; return a }
postfix func ++(a: inout Int) -> Int { defer { a += 1 }; return a }
func <+>(a: inout Int, b: Int) -> Int { a += b; return a }
func sameOnes<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T) { print((try? a()) as Any, (try? b()) as Any) }
func changing() {
    var n = 0
    let m = ++n
    print(m, n, +++n, n++, n, n <+> 2, n)
    sameOnes(++n, 15)
    [1].forEach { _ in sameOnes(++n, 16) }
    [1].forEach { _ in var k = 1; k += 1; sameOnes(++k, 1) }
    [1].forEach { sameOnes($0, 1); sameOnes(++n, 1) }
}
changing()

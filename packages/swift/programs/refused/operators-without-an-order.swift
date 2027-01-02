infix operator |+|
precedencegroup Mine { associativity: left higherThan: AdditionPrecedence lowerThan: MultiplicationPrecedence }
precedencegroup Chained { associativity: right higherThan: Mine }
infix operator <*> : Mine
infix operator >>> : Chained
func |+| (a: Int, b: Int) -> Int { a + b }
func <*> (a: Int, b: Int) -> Int { a * 10 + b }
func >>> (a: Int, b: Int) -> Int { a - b }
func inOrder(_ a: Int, _ b: Int, _ o: Int?, _ y: Any) {
    var x = 1 |+| 2
    x += 1 + 2 <*> 3 * 4 <*> 5
    print(x, a == b && b < a || a != 2, a > 3 ? 1 : 2, a >>> b >>> 2 <*> 3 + 1)
    print(o ?? a == b ? a : b, o ?? y as? Int ?? 1, 1...a + b, a << 1 + 2)
    print(1.5 as Double as Any is Double == true, a as Int |+| b, a as Any is Int && b > 2)
    let t = a |+| b > 3 // refused
    print(t, (a |+| b) > 3)
    print(a == b == true) // refused
    print(1 << 2 << 3) // refused
    print(a |+| b + a) // refused
    print(a |+| b |+| a) // refused
    print(a |+| b as Int) // refused
    print(a >>> b * 2) // refused
    print((a >>> b) * 2, a |+| b == 1 ? 1 : 2) // refused
    print(y as? Int ?? 3 |+| 4) // refused
    print(a < b && b < a < 3) // refused
}

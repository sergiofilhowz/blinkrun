// What is called without a name throws what it is given, and a function that isn't called throws nothing.
struct Gen {
    func callAsFunction<R>(_ work: (inout Int) throws -> R) rethrows -> R { var n = 3; return try work(&n) }
}
struct Bad: Error {}
func maybe<T>(_ a: @autoclosure () throws -> T) { print((try? a()) as Any) }
func lent(_ body: () throws -> Int) throws -> Int {
    func all() throws -> Int { try body() + 1 }
    var r: Result<Int, any Error>?
    withoutActuallyEscaping(all) { all in
        r = Result(catching: all)
    }
    return try r!.get()
}
func timed<T>(_ body: () -> T) -> T { body() }
func once<T>(_ body: () -> T) -> T {
    let again = { (timed(body), 1).0 }
    return timed(again)
}
func calls() {
    let gen = Gen()
    gen { n -> Void in
        for i in [1, 2] { n += i; maybe(n) }
    }
    print((try? gen { _ -> Int in throw Bad() }) as Any)
    print((try? lent { 3 }) as Any, (try? lent { throw Bad() }) as Any)
    print(once { "once" })
}
calls()

// The same where one kind of error is asked for.
enum Bad: Error { case one }
func both<T, E: Error>(_ f: () throws(E) -> T, _ other: Result<T, E>) -> String { "\(T.self) \(E.self)" }
func three() -> Int { 3 }
func whole() {
    let a: Result<Int, Bad> = Result { 5 }, b: Result<Int, Bad> = Result(catching: three)
    print(a, b, both({ 1 }, Result<Int, Bad>.failure(.one)), both(three, Result<Int, Bad>.failure(.one)))
}
whole()

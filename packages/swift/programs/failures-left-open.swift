// What a `Result` is made of may fail in the way that it is asked for, though nothing is thrown.
struct Edit { var new: Int? }
func give(_ r: Result<Int?, any Error>) { print(r) }
func kind<F: Error>(_ r: Result<Int, F>) -> String { "\(F.self)" }
func run<T, E: Error>(_ f: () throws(E) -> T) -> String { "\(T.self) \(E.self)" }
func both<T, E: Error>(_ f: () throws(E) -> T, _ other: Result<T, E>) -> String { "\(T.self) \(E.self)" }
func three() -> Int { 3 }
func whole() {
    let c = Edit(new: 3)
    give(Result { c.new })
    give(.init { c.new })
    let r: Result<Int, any Error> = Result { 4 }
    print(r, kind(Result { 4 }), kind(Result(catching: three)), run { 1 }, run(three))
    print(both({ 1 }, Result<Int, any Error>.success(2)), both(three, Result<Int, any Error>.success(2)))
}
whole()

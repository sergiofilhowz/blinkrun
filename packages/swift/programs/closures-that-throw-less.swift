// What a closure throws that says nothing of it: `Never`, or what is wanted where it goes
enum E: Error { case a }
func take(_ r: Result<Int?, any Error>) { print(r) }
class K { var n: Int? = 3; func may() throws -> Int { throw E.a } }
let k = K()
take(Result { k.n })
take(.init { k.n })
take(Result { 4 })
take(Result { try k.may() })
let r = Result { k.n }
print(type(of: r))
let t: Result<Int, E> = Result { 1 }
print(t)
func lend() -> Result<Int, any Error> { Result { 7 } }
print(lend())

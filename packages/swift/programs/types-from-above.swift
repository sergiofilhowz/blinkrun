// Types of a class with parameters, by the name of one below it
class B<T> { typealias Arr = [T]; struct In { var t: T? = nil }; typealias Gen<U> = (T, U) }
class S: B<Int> { func f() -> Arr { [1] }; func g(_ i: In) -> Gen<String> { (1, "a") } }
print(S.Arr.self, S.In.self, S.Gen<Bool>.self, S.In(t: 1), S().f(), S().g(S.In()))
let a: S.Arr = [2]; let i: S.In = .init(); print(a, i)
class R<U>: B<[U]> { func h(_ a: Arr) -> Arr { a } }
print(R<Bool>.Arr.self, R<Bool>().h([[true]]))

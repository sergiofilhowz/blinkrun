// What is looked up by a `WritableKeyPath` has to be one that can be written to, also when it is only read.
struct Point { var a = 1; let b = 2; var c: Int { 3 }; subscript(i: Int) -> Int { i } }
@dynamicMemberLookup struct Lens<T> { var v: T; subscript<U>(dynamicMember k: WritableKeyPath<T, U>) -> U { get { v[keyPath: k] } set { v[keyPath: k] = newValue } } }
let lens = Lens(v: Point())
_ = lens.a
_ = lens.b // refused
_ = lens.c // refused
_ = lens[1] // refused

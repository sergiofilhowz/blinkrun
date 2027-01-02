// A list that is written goes to what is in an optional whose type isn't known yet
struct Matcher<T> { let kind: T.Type }
struct Asked<T> { func to(_ m: Matcher<T>) { print(T.self) } }
func asked<T>(_ x: @autoclosure () -> T?) -> Asked<T> { Asked() }
func begin<A: Sequence, B: Sequence>(prefix: B?, by same: @escaping (A.Element, B.Element) -> Bool) -> Matcher<A> { print(prefix as Any); return Matcher(kind: A.self) }
func pair<A, B>(_ a: A?, _ b: B?, _ f: (A, B) -> Bool) { print(A.self, B.self, a as Any, b as Any) }
func listsForOptionals() {
    asked([]).to(begin(prefix: [1], by: { $0 == $1 }))
    asked([1, 2]).to(begin(prefix: [], by: { $0 == $1 }))
    asked([1, 2]).to(begin(prefix: nil as [Int]?, by: { $0 == $1 }))
    pair([1], ["a": 2], { $0.count == $1.count })
}
listsForOptionals()

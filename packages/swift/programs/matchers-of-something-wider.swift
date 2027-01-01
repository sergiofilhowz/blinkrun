// What is expected of a value, written with functions that take more than it is: as Nimble's are.
struct Matcher<T> { var name: String }
struct Expectation<T> {
    func to(_ matcher: Matcher<T>) { print(matcher.name, T.self) }
}
func expect<T>(_ value: @autoclosure () throws -> T?) -> Expectation<T> { Expectation() }

protocol Counted { var n: Int { get } }
final class Ids: Counted { var n = 3 }
class Animal {}
final class Dog: Animal {}
enum Wrong: Error { case one }

func beEmpty<S: Sequence>() -> Matcher<S> { Matcher(name: "sequence") }
func beEmpty() -> Matcher<String> { Matcher(name: "text") }
func beEmpty() -> Matcher<any Counted> { Matcher(name: "counted") }
func breathe() -> Matcher<Animal> { Matcher(name: "animal") }
func fail<E: Error>(_ error: E) -> Matcher<any Error> { Matcher(name: "\(error)") }

func equal<T: Equatable>(_ value: T?) -> Matcher<T> { Matcher(name: "one") }
func equal<T: Equatable>(_ value: [T?]) -> Matcher<[T?]> { Matcher(name: "maybe") }
func equal<K, V: Equatable>(_ value: [K: V?]) -> Matcher<[K: V]> { Matcher(name: "values") }
func == <T: Equatable>(left: Expectation<T>, right: T?) { print("==", T.self) }

func begin<A: Sequence, B: Sequence>(prefix: B, by: (A.Element, B.Element) -> Bool) -> Matcher<A> { Matcher(name: "begins") }

func matchers() {
    expect(Ids()).to(beEmpty())
    expect("a").to(beEmpty())
    expect(Dog()).to(breathe())
    expect(Wrong.one).to(fail(Wrong.one))
    let names = ["a"], found: () -> String? = { "a" }, one = found(), table = ["a": "b"]
    expect(names).to(equal([found()]))
    expect(names) == ["a"]
    expect(names) == [found()]
    expect(names) == [one]
    expect(table).to(equal(["a": found()]))
    expect(table) == ["a": found()]
    expect(table) == ["a": "b"]
    expect([1, 2]).to(begin(prefix: [1], by: { $0 == $1 }))
    expect([]).to(begin(prefix: [1], by: { $0 == $1 }))
}
matchers()

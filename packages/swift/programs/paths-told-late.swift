// Key paths that don't say where they begin, between which an operator stands that is there for two kinds of classes: where all of it goes says which,
// also through a method that two extensions have
class Model { required init() {} }
class Record { required init() {} }
protocol Plain {}
protocol Many {}
struct Pets: Many { var all = ["Rex"] }
extension Int: Plain {}
final class Owner: Record { var friend: Owner? = nil; var pets = Pets(); var age = 41 }
final class House: Model { var rooms = 3; var next: House? = nil }
protocol Width {}
struct Question<O> {
    let said: String
    struct Walk<W: Width, V> { let said: String }
    enum One: Width {}
    enum All: Width {}
}
extension Question.Walk where O: Record, W == Question<O>.All, V: Many { func count() -> Question<O>.Walk<W, Int> { .init(said: said + ".count") } }
extension Question.Walk where O: Model, W == Question<O>.All { func count() -> Question<O>.Walk<W, Int> { .init(said: said + ".count of models") } }
infix operator ~: AdditionPrecedence
func ~ <O: Record, D: Record, V: Plain>(l: KeyPath<O, D>, r: KeyPath<D, V>) -> Question<O>.Walk<Question<O>.One, V> { .init(said: "one to one") }
func ~ <O: Record, D: Record, V: Plain>(l: KeyPath<O, D?>, r: KeyPath<D, V>) -> Question<O>.Walk<Question<O>.One, V> { .init(said: "maybe to one") }
func ~ <O: Record, D: Record, V: Many>(l: KeyPath<O, D>, r: KeyPath<D, V>) -> Question<O>.Walk<Question<O>.All, V> { .init(said: "one to many") }
func ~ <O: Record, D: Record, V: Many>(l: KeyPath<O, D?>, r: KeyPath<D, V>) -> Question<O>.Walk<Question<O>.All, V> { .init(said: "maybe to many") }
func ~ <O: Model, D: Model, V>(l: KeyPath<O, D?>, r: KeyPath<D, V>) -> Question<O>.Walk<Question<O>.All, V> { .init(said: "models") }
func == <O: Record, W, V: Plain & Equatable>(l: Question<O>.Walk<W, V>, r: V) -> Question<O> { Question(said: l.said + " == \(r)") }
func == <O: Model, W, V: Plain & Equatable>(l: Question<O>.Walk<W, V>, r: V) -> Question<O> { Question(said: l.said + " == \(r) of models") }
func ask<O: Record>(_ q: Question<O>) { print("asked", O.self, q.said) }

let three = 3
let a: Question<Owner> = (\.friend ~ \.age) == three; print(a.said)
let b: Question<Owner> = (\.friend ~ \.pets).count() == three; print(b.said)
let c: Question<Owner>.Walk<Question<Owner>.All, Int> = (\.friend ~ \.pets).count(); print(c.said)
let d: Question<House> = (\.next ~ \.rooms).count() == three; print(d.said)
let e = (\Owner.friend ~ \.pets).count() == 4; print(e.said)
let f: Question<Owner> = (\.friend ~ \Owner.pets).count() == 5; print(f.said)
func all() -> [Question<Owner>] { [(\.friend ~ \.pets).count() == 1, (\.friend ~ \.age) == 2] }
print(all().map(\.said))
ask((\Owner.friend ~ \.pets).count() == 6)

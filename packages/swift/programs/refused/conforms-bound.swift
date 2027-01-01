// What a protocol gives to all that conform to it is there for a type of which only some do, as well.
struct Box<V: Att> { let v: V }
protocol Att {
    func name(for a: borrowing Box<Self>) -> String
    func bytes() -> Int
}
extension Att { func name(for a: borrowing Box<Self>) -> String { "some" } }
struct Bound<T> {}
extension Bound<UInt8>: Att { func bytes() -> Int { 1 } }
struct Whole<T> {}
extension Whole: Att { func bytes() -> Int { 1 } }
struct Some<T> {}
extension Some: Att where T: Equatable { func bytes() -> Int { 1 } }
struct Same<T> {}
extension Same: Att where T == [Int] { func name(for a: borrowing Box<Same<[Int]>>) -> String { "own" }; func bytes() -> Int { 1 } }
struct None<T> {}
extension None<UInt8>: Att {} // refused
struct Other<T> {}
extension Other<UInt8>: Att { func bytes() -> String { "" } } // refused

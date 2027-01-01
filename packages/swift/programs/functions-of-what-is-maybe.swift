// Of two that take as much, one that takes a `T?` and one that takes a `T`, the `T` being open
import Foundation

struct Told<T> {
    func resolve(_ value: T?, _ error: Error?) { print("maybe", T.self) }
    func resolve(_ value: T, _ error: Error?) { print("plain", T.self) }
    func resolve(_ error: Error?, _ value: T?) { print("turned", T.self) }
}
final class Kept<T> {
    init(_ body: (Told<T>) throws -> Void) { try! body(Told()) }
    func end(_ body: (T) -> Void) {}
}
func fetchMaybe(block: (Int?, Error?) -> Void) { block(nil, nil) }
func fetchOne(block: (Int, Error?) -> Void) { block(1, nil) }
func fetchTurned(block: (Error?, Int?) -> Void) { block(nil, nil) }
func twoWays() {
    _ = Kept { t in fetchMaybe(block: t.resolve) }
    Kept { t in fetchMaybe(block: t.resolve) }.end { print($0) }
    _ = Kept { t in fetchOne(block: t.resolve) }
    _ = Kept { t in fetchTurned(block: t.resolve) }
    _ = Kept<Int> { t in fetchMaybe(block: t.resolve) }
}
twoWays()

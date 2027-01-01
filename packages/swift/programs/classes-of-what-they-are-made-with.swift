// What a generic class is of comes from what it is made with, not from what it asks for
class Base { required init() {} }
class Sub: Base { var n = 4 }
class E { }
final class X<T: Base, V>: E {
    typealias F = @Sendable (T, V) -> Bool
    typealias G = @Sendable (T, V) async -> Bool
    let k: KeyPath<T, V>, o: T
    private init(_ k: KeyPath<T, V>, _ o: T, _ f: @escaping (X) -> Void) { (self.k, self.o) = (k, o) }
    convenience init(keyPath: KeyPath<T, V>, o: T, expected: V) where V: Equatable { self.init(keyPath, o) { _ in } }
    convenience init(keyPath: KeyPath<T, V>, o: T, filter: F? = nil) { self.init(keyPath, o) { _ in } }
    @_disfavoredOverload convenience init(keyPath: KeyPath<T, V>, o: T, filter: G?) { self.init(keyPath, o) { _ in } }
}
func opened<A: E>(_ e: A) -> A { e }
func b<T: Base, V: Equatable>(_ k: KeyPath<T, V>, _ o: T, _ v: V) -> X<T, V> { opened(X(keyPath: k, o: o, expected: v)) }
func c<T: Base, V>(_ k: KeyPath<T, V>, _ o: T, _ f: X<T, V>.F?) -> X<T, V> { opened(X(keyPath: k, o: o, filter: f)) }
print(b(\Sub.n, Sub(), 4).o.n, c(\Sub.n, Sub(), { _, _ in true }).o.n)


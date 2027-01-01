@propertyWrapper struct A<V> { var wrappedValue: V }
@propertyWrapper struct B<V> { var wrappedValue: V; init(wrappedValue: V) { self.wrappedValue = wrappedValue; print("B") }; init() where V: ExpressibleByNilLiteral { wrappedValue = nil; print("B()") } }
@propertyWrapper struct C<V> { var wrappedValue: V; init(wrappedValue: V, _ n: Int = 3) { self.wrappedValue = wrappedValue; print("C", n) } }
struct S { @A var x: Int?; @B var y: String?; @C var z: Int?; var k = 1 }
let s = S(); print(s.x as Any, s.y as Any, s.z as Any)
final class K { @A var x: Int?; @C var z: String?; init() { print(x as Any); x = 4; z = "k"; print(x!, z!) } }
_ = K()
final class D { @A var x: Int?; @B var y: Int? }
print(D().x as Any)

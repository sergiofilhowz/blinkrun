// What a struct is given for a wrapped value: the value where the wrapper itself says how it is made of it alone, which an extension of it doesn't
@propertyWrapper struct Own<T> {
    var wrappedValue: T
    init(wrappedValue: T) { self.wrappedValue = wrappedValue }
}
@propertyWrapper struct Reached<T> {
    let make: () -> T
    var wrappedValue: T { make() }
}
@propertyWrapper struct Later<T> {
    let make: () -> T
    var wrappedValue: T { make() }
}
extension Later { init(wrappedValue: T) { self.init(make: { wrappedValue }) } }
@propertyWrapper struct Hidden<T> {
    let make: () -> T
    var wrappedValue: T { make() }
    init(make: @escaping () -> T) { self.make = make }
    init(_ x: Int, wrappedValue: T) { self.init(make: { wrappedValue }) }
}
struct A { @Own var x: Int }
struct B { @Reached var x: Int }
struct C { @Later var x: Int }
struct D { @Hidden var x: Int }
print(type(of: A.init), type(of: B.init), type(of: C.init), type(of: D.init))

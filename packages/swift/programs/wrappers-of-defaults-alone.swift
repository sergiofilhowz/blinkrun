@propertyWrapper struct A<V> {
    var kept: V?
    var wrappedValue: V { get { kept! } set { kept = newValue } }
    init(title: String = "", level: Int = 1) { print("A(title:level:)") }
}
protocol Made { init() }
struct X: Made { @A var a: Int }
struct Y<P>: Made { @A var a: P; @A(title: "x") var b: P; var c = 1 }
final class O { @A var a: Int }
print(X(), Y<Int>(), O() is Any)
print(X(a: A(title: "t")))
print(Y<Int>(a: .init(), c: 2).c)


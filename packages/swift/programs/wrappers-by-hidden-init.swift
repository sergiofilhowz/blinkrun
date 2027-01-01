@propertyWrapper struct Group<V> {
    var kept: V?
    var wrappedValue: V { get { kept! } set { kept = newValue } }
    init(title: String = "", level: Int = 1) { print("made", V.self) }
    init(_hidden: Bool) { print("hidden") }
    @_disfavoredOverload init() { print("plain") }
}
@propertyWrapper struct Arg<V> {
    var kept: V?
    var wrappedValue: V { get { kept! } set { kept = newValue } }
    init() {}
    init(wrappedValue: V, name: String = "") { kept = wrappedValue }
}
protocol Made { init() }
struct Foo: Made { @Arg(name: "x") var verbose: Bool = false }
struct Build: Made { @Group() var foo: Foo; @Arg() var input: String }
struct Wrap<P: Made>: Made { @Group var options: P }
struct Both: Made { @Group(title: "x") var a: Foo; @Arg var b: Int = 3 }
var b = Build(); b.input = "x"; b.foo = Foo(); print(b.input, b.foo.verbose)
print(Wrap<Foo>()); print(Both().b)

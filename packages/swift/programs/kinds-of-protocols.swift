// The metatype of a protocol as a value, beside that of one above it; a method for any type beside one that is replaced
protocol Base { var n: Int { get } }
protocol Missing: Base { var gone: Int { get } }
extension Base {
    func asProtocol(_: Missing.Protocol) -> Missing? { self as? Missing }
    func asProtocol(_: Base.Protocol) -> Base { self }
}
struct A: Missing { var n = 1; var gone = 2 }
struct B: Base { var n = 3 }
struct Own: Base { var n = 5; func asProtocol(_: Base.Protocol) -> Base { self } }
func see(_ x: any Base, _ s: Own) {
    if let m = x.asProtocol(Missing.self) { print("missing", m.gone) } else { print("none", x.asProtocol(Base.self).n) }
    if let m = s.asProtocol(Missing.self) { print("missing", m.gone) } else { print("none", s.asProtocol(Base.self).n) }
}

enum E: Base { case a; var n: Int { 2 } }
class Above {
    func visit<T: Base>(_ x: T) -> T { print("any"); return x }
    func visit(_ x: B) -> B { print("above"); return x }
}
class Below: Above {
    override func visit(_ x: B) -> B { print("below"); return x }
    func all(_ x: E) { _ = visit(x); _ = visit(B()); print([x].map { visit($0) }) }
}

// Of two ways to take a closure, one gives it a place.
func change(_ k: WritableKeyPath<B, Int>) -> (@escaping (inout Int) -> Void) -> (inout B) -> Void { { f in { f(&$0[keyPath: k]) } } }
func change(_ k: ReferenceWritableKeyPath<Above, Int>) -> (@escaping (Int) -> Void) -> (Above) -> Void { { f in { f($0[keyPath: k]) } } }

// What a value behind a protocol is, as a key
struct Ids { var all: [ObjectIdentifier]; init(_ of: any Base...) { all = of.map { ObjectIdentifier(type(of: $0)) } } }
func kindsOfProtocols() {
    see(A(), Own())
    see(B(), Own())
    Below().all(.a)
    var b = B()
    change(\.n)({ $0 += 1 })(&b)
    print(b.n)
    print(Ids(A(), B(), A()).all == [ObjectIdentifier(A.self), ObjectIdentifier(B.self), ObjectIdentifier(A.self)])
}
kindsOfProtocols()

@propertyWrapper struct W<V> { var wrappedValue: V; var projectedValue: Int { 1 } }
struct S { @W var a = 1; var b = 2; lazy var c = 3; @W var _d = "x" }
final class C { @W var a = 1; lazy var l = [1]; var z: Int { 4 } }
var s = S(); print(s); _ = s.c; print(s); dump(s)
print(Mirror(reflecting: s).children.map { $0.label ?? "nil" }, Mirror(reflecting: C()).children.map { $0.label ?? "nil" })
struct G<T> { @W var t: T }
print(G(t: 4), Mirror(reflecting: G(t: W(wrappedValue: 1))).children.first!)
dump(C())
import Observation
@Observable final class Model { var name = "n"; @ObservationIgnored var k = 2; let fixed = 3; var both: Int { 1 } }
for c in Mirror(reflecting: Model()).children { print(c.label ?? "nil", type(of: c.value)) }

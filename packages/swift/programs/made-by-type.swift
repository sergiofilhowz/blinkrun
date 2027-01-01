// Which `init` runs is that of the class that is given, however much of it is known where it is called.
class A { var n = ""; init(a: Int) { n = "A" }; required init(b: Int) { n = "A\(b)" } }
class B: A { override init(a: Int) { super.init(a: a); n += "B" }; required init(b: Int) { super.init(b: b); n += "B" } }
class C: B {}

func short(_ t: A.Type) -> A { t.init(b: 1) }
func long(_ t: A.Type) -> A { let x = t.init(b: 2); return x }
func whose<V: A>(_ t: V.Type) -> V { V.init(b: 3) }
func given<V: A>(_ t: V.Type) -> V { t.init(b: 4) }
func inside<V: A>(_ t: V.Type) -> V { func make(_ f: (Int) -> V) -> V { f(5) }; return make { V(b: $0) } }

print(short(B.self).n, short(C.self).n, long(B.self).n, whose(B.self).n, whose(C.self).n, given(C.self).n, inside(C.self).n)
print(short(A.self).n, whose(A.self).n, type(of: short(C.self)), type(of: whose(C.self)))
let all: [A.Type] = [A.self, B.self, C.self]
print(all.map { $0.init(b: 6).n })

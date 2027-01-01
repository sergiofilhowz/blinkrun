// Variables of a global actor of one's own, which isn't a wrapper
@globalActor actor G { static let shared = G() }
@G final class C { var y = 1; @G var z = 2 }
struct S { @G var b: Int { 3 }; @G static var c = 4 }
final class D: Sendable { @G var w = 5 }
@G func f() async -> Int { let c = C(), d = D(); d.w += 1; return c.y + c.z + d.w + S.c }
print(await f())

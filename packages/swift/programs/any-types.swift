let a = (any Error).self
let b = (any Hashable).self
print(a, b)
let c: Any.Type = (any Error).self
print(c)
print((Int).self, (Int, String).self, [Int].self, [any Error].self)
for u in "é\u{1F600}a\u{7f}\u{1}ç\u{200B}\u{85}" .unicodeScalars { print(u.debugDescription, u.escaped(asASCII: true), u.escaped(asASCII: false), "\(u)".debugDescription) }
debugPrint("e\u{301}", "a\u{200B}b", "\u{1F468}\u{200D}\u{1F469}", "\u{85}", "\u{ad}", "\r\n", "\u{301}x", "x\\\"'")
class B { var a = 1; let b = "z" }; class C: B { var c = [1.5] ; var me: C? }
let k = C(); k.me = k
print(Mirror(reflecting: k).children.count, Mirror(reflecting: k).superclassMirror!.children.map { "\($0.label!)=\($0.value)" }, Mirror(reflecting: k).superclassMirror!.subjectType)
dump(k)
enum E { case a, b(Int), c(x: Int, y: String), d(z: Int) }
dump([E.a, .b(1), .c(x: 1, y: "q"), .d(z: 4)])
dump((1, b: "x")); dump(["a": 1]); dump(Optional(3)); dump(Optional<Int>.none); dump(Set([1])); dump(1...3); dump([1,2,3,4], name: "nome", maxItems: 3); dump([[1],[2]], maxDepth: 1)
dump(Int.self); dump({ 1 }); dump("t"); dump(1.5)
print(1e15, 1e16, 9007199254740992.0, 9007199254740994.0, 123456789012345680.0, Float(16777216), Float(16777218), Float(33554432), Float(1e7), 0.0001, 0.00001, Float(0.0001))

// What `+` gives between texts, pieces of texts and lists, one of them being written down
func name<T>(_ x: T) -> String { "\(T.self)" }
let parts: [Substring] = "a.b.c".split(separator: ".")
print(name("." + parts[0]), name(parts.map { "." + $0 }), name(parts[0] + "."), name("." + parts[0] + "."), name("a" + "b"))
let s: String = "x", sub = parts[1], c: Character = "c"
print(name(s + sub), name(sub + s), name("." + s), name(sub + sub), name("\(1)" + sub), name(sub + "\(1)"))
let v = "-" + sub; print(name(v), v)
let w = sub + "-"; print(name(w), w)
let want: Substring = "." + sub; print(name(want), want)
let a = [1, 2], b = a[0...0]
print(name(a + b), name(b + a), name([0] + b), name(b + [0]))
print(name([0] + a.lazy.map { $0 }), name(a + (1...2)), name((1...2) + a), name([5] + (1...2)), name("x" + [c]), name([c] + "x"))
var t = "q"; t += sub; t += [c]; print(t, name(t))
print(name(parts.reduce("") { $0 + "." + $1 }), name(parts.reduce("") { $0 + $1 }), name(parts.map { $0 + "." }), name(parts.map { "<" + $0 + ">" }))
print(name(["a", "b"].map { "." + $0 }), name("." + parts.joined(separator: "/")), name(sub + "." + sub), name("a" + "." + sub), name(("a" + ".") + s))

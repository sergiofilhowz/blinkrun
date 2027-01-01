// What is found of a key path on a way that isn't the one in the end says nothing on the others.
class Ink { }
class Face { }
class Base { var tint: Ink? }
class Label: Base { var face: Face! = Face(); var ink: Ink! = Ink(); var lines = 0 }
typealias Look = (Base, Base) -> Void

func plain<W: Base, T>(_ path: ReferenceWritableKeyPath<W, T>) -> Look {
    made(W.self, { (v: W) -> T in v[keyPath: path] }, { (v: W, x: T) -> Void in v[keyPath: path] = x })
}
func made<W: Base, T>(_ kind: W.Type, _ get: @escaping (W) -> T, _ set: @escaping (W, T) -> Void) -> Look {
    { from, to in
        guard let from = from as? W, let to = to as? W else { return }
        let new = get(from)
        set(to, new)
        print(W.self, type(of: new))
    }
}

let looks: [Look] = [
    made(Base.self, { (v: Base) -> Ink? in v.tint }, { (v: Base, c: Ink?) -> Void in v.tint = c }),
    plain(\Label.face), plain(\Label.ink), plain(\Label.lines),
] + [1, 2].flatMap { n -> [Look] in [
    made(Base.self, { (v: Base) -> Int in n }, { (v: Base, x: Int) -> Void in print(x + n) }),
] }
let a = Label(), b = Label()
a.lines = 3
for look in looks { look(a, b); look(Base(), b) }
print(b.lines, a.ink === b.ink, a.face === b.face)

func name<W: Base, T>(_ path: ReferenceWritableKeyPath<W, T>) -> String { "\(T.self)" }
let names: [String] = [name(\Label.ink), name(\Label.ink), name(\Label.lines)] + [1].flatMap { n -> [String] in ["x\(n)"] }
print(names)

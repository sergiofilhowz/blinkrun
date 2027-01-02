// `Self` in a class as what something generic is made with: there too it is the class of whoever was called.
func name<T>(_ t: T.Type) -> String { "\(t) \(T.self)" }
func made<T: A>() -> T { T.init() }
struct Box<T> { var word: String { "\(T.self)" }; static var own: String { "box of \(T.self)" } }
final class Shelf<T: A> { var all: [T] = []; func add() -> Shelf { all.append(T.init()); return self }; var words: String { all.map { "\(type(of: $0))" }.joined(separator: " ") + " in \(type(of: self))" } }
protocol P { init() }
extension P {
    static var own: String { "\(Self.self)" }
    static func make() -> Self { Self() }
    func another() -> String { "\(Self.self) \(type(of: self)) \(type(of: Self()))" }
    static func box() -> String { Box<Self>().word }
}
class A: P {
    let words: String
    var kept = 0
    required init() { words = "\(Box<Self>().word) \([Self].self)" }
    init(more: Int) { words = "\(more) \(name(Self.self)) \(type(of: self))" }
    convenience init(text: String) { self.init(more: text.count); kept = Self.count([self as! Self]) }
    static func count(_ all: [A]) -> Int { all.compactMap { $0 as? Self }.count }
    // A function inside, one beside, one that says more
    class func first() -> Self { func f<T: A>() -> T { T.init() }; return f() }
    static func second() -> Self { made() }
    static func third() -> Self { let x: Self = made(); return x }
    class func list() -> [A] { let all: [Self] = [Self(), made()]; return all }
    class func table() -> [String: A] { let all: [String: Self] = ["x": made()]; return all }
    class func shelf() -> String { Shelf<Self>().add().add().words }
    class var box: String { Box<Self>().word + ", " + Box<Self>.own + ", " + Box<[Self]>().word }
    // `self` is one of the class around it, but where a `Self` is given.
    class func names() -> String { "\(name(self)), \(name(Self.self)), \(name(type(of: Self())))" }
    func again() -> Self { func f<T>(_ x: T) -> T { print("  given", T.self); return x }; return f(self) }
    func types() -> String { "\(type(of: self)) \(Self.self) \(Box<Self>().word)" }
    // Closures that outlive the call
    class func later() -> () -> String { { Box<Self>().word + " " + "\(type(of: made() as Self))" } }
    func laterStill() -> () -> String { { [weak self] in "\(Box<Self>().word) \(self == nil)" } }
    class func deep() -> () -> [String] { { [1, 2].map { "\($0) \(Box<Self>().word)" } } }
    // Everything else that a member can be
    var mine: String { get { "\(kept) \(Box<Self>().word)" } set { kept = newValue.count + Self.count([Self()]) * 10 } }
    var watched = 0 { didSet { print("  did set", Box<Self>().word, oldValue, watched) } }
    lazy var slow = Box<Self>().word
    subscript(i: Int, more: inout Int) -> String { more += i; return "\(more) \(Box<Self>().word)" }
    subscript(i: Int) -> String { get { "\(i) \(Box<Self>().word)" } set { kept = i + newValue.count; print("  set", Box<Self>().word) } }
    class func swap(_ a: inout Int, _ b: inout String) { a += 1; b += Box<Self>().word }
    class func fails(_ yes: Bool) throws -> Self { if yes { throw Wrong(word: Box<Self>().word) }; return made() }
    class func waits() async -> [A] { await Task.yield(); let all: [Self] = [await other()]; return all }
    private class func other<T: A>() async -> T { await Task.yield(); return T.init() }
    func maybe(_ x: Any) -> Self? { Box<Self>().word.isEmpty ? nil : x as? Self }
    class func nested() -> String { func f() -> String { func g() -> String { Box<Self>().word }; var h: String { Box<Self>().word }; return g() + h }; return f() }
    class func protocols() -> String { "\(own) \(Self.own) \(type(of: make())) \(type(of: Self.make())) \(Self.box())" }
    func open() -> String { "open " + Box<Self>().word }
    deinit { if kept < 0 { print("  gone", Box<Self>().word) } }
}
struct Wrong: Error { let word: String }
class B: A { override func open() -> String { "over " + super.open() }; required init() { super.init() }; override init(more: Int) { super.init(more: more) } }
class C<T>: B { func own() -> String { "\(T.self) \(Box<Self>().word) \(name(Self.self))" } }
final class D: C<Int> {}

func test() async throws {
    print(D().words, "|", B().words, "|", A(more: 1).words, "|", B(more: 2).words, "|", B(text: "abc").words, B(text: "abc").kept)
    print(type(of: D.first()), type(of: D.second()), type(of: D.third()), type(of: A.first()), type(of: (B.self as A.Type).second()))
    print(D.list().map { "\(type(of: $0))" }, D.table().mapValues { "\(type(of: $0))" })
    print(D.shelf(), "|", A.shelf())
    print(D.box, "|", B.box, "|", A.box)
    print(D.names(), "|", A.names())
    let d = D(), b: A = B()
    print(type(of: d.again()), type(of: b.again()))
    print(d.types(), "|", b.types())
    print(D.later()(), "|", B.later()(), "|", B.deep()())
    var gone: B? = B()
    let f = gone!.laterStill()
    print(f()); gone = nil; print(f())
    b.mine = "four"; print(b.mine, "|", d.mine)
    d.watched = 3; b.watched = 4
    print(d.slow, b.slow)
    var n = 1, s = ""
    print(d[2, &n], n, "|", b[3]); d[4] = "x"; print(d.kept)
    D.swap(&n, &s); B.swap(&n, &s); print(n, s)
    do { print(type(of: try D.fails(false))); _ = try B.fails(true) } catch { print(error) }
    print(await D.waits().map { "\(type(of: $0))" }, await A.waits().count)
    print(d.maybe(b) == nil, d.maybe(d) === d, b.maybe(d) == nil, b.maybe(B()) == nil)
    print(D.nested(), B.nested(), "|", D.protocols(), "|", B.protocols(), "|", A.protocols())
    print(b.another(), "|", d.another(), "|", D.own, D.box(), type(of: D.make()))
    print(d.open(), "|", b.open(), "|", d.own(), "|", C<String>().own())
    let g = D.names, h = b.types, all = [d, b].map { $0.types() }
    print(g(), "|", h(), "|", all)
    do { let x = B(); x.kept = -1 }
}
try await test()

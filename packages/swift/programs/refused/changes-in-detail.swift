// The same in patterns, in values that are in others, by protocols, key paths and pointers
enum E { case a(Int, [Int]), b(x: Int), c }
func f(_ e: E, _ o: Int?) {
    switch e { case .a(var n, let l): n += 1; l.append(1) // refused
    case let .b(x): x = 2 // refused
    case .c: break }
    if var x = o { x += 1 }
    if case .a(var n, _) = e { n = 2 }
    if case var .a(n, l) = e { n = 2; l.append(n) }
    guard var y = o else { return }
    y += 1
    while let z = o { z = 1 } // refused
    for var i in 0..<2 { i += 1 }
    for (i, var j) in [(1, 2)] { j = i; i = j } // refused
    do {} catch { error = E1() } // refused
    let (a, b) = (1, 2); a = b // refused
    var (c, d) = (1, 2); c = d; d = c
    let late: Int; late = 1; late += 1 // refused
}
struct E1: Error {}
func g(_ x: consuming [Int], _ y: borrowing E1, _ z: inout Int, _ w: [Int]...) { x.append(1); z = 2; w.append([]) } // refused
struct S { var a = [1]; let b = [1]; var c: [Int] { a }; var d: [Int] { get { a } nonmutating set { a = newValue } }; var e: Int { mutating get { a.append(1); return 1 } }; lazy var l = 1 // refused
    consuming func eat() { a = [] }
    mutating func m() { self = S(); a[0] = 1; b[0] = 1; c[0] = 1 } // refused
    func n() { self = S(); a[0] = 1; m(); d = [1]; _ = l; _ = e; let c = { a = [] }; c() } // refused
    init(x: Int) { self.init(); self.a = [x]; b = [1] } // refused
    static func o(_ s: S) { s.a = []; S.m(s); var t = s; t.a = []; t.m() } } // refused
let s = S(); s.d = [1]; _ = s.l; _ = s.e; s.m(); s.a.append(1); s.b.append(2); s.a[0] += 1; (s.a[0], s.a[1]) = (1, 2); s.eat() // refused
func give() -> S { S() } // refused
give().a = []; give().m(); give().d = [1]; S().a[0] = 1; [1, 2].append(3); "a".append("b"); [1, 2][0] = 3; (1, 2).0 = 1 // refused
class C { var a = [1]; let b = [1]; var s = S(); let t = S(); unowned let u: C; weak var w: C?; init(u: C) { self.u = u }; func f() { a = []; s.m(); t.m(); w?.a = []; w!.s.a = []; self = self } } // refused
func h(_ c: C, _ cs: [C], _ d: [String: C]) { c.a = []; c.b = []; c.s.a[0] = 1; c.t.a[0] = 1; cs[0].a = []; cs[0] = c; d["a"]?.a = []; d["a"] = c; c.w?.s.m(); c.u = c } // refused
protocol P { var v: Int { get set }; var r: Int { get }; mutating func m() }
extension P { func x() { v = 1; r = 2; m() }; mutating func y() { v = 1; m() } } // refused
protocol Q: AnyObject { var v: Int { get set }; func m() }
extension Q { func x() { v = 1 } }
func p(_ a: any P, _ b: any Q, _ c: some P, _ d: some Q) { a.v = 1; a.m(); b.v = 1; c.v = 1; d.v = 2 } // refused
func q<T: P, U: Q, V: C, W: P & AnyObject>(_ a: T, _ b: U, _ c: V, _ d: W) { a.v = 1; b.v = 1; c.a = []; d.v = 1; d.m() } // refused
func kp(_ s: S, _ c: C, _ a: WritableKeyPath<S, [Int]>, _ b: KeyPath<S, [Int]>, _ r: ReferenceWritableKeyPath<C, [Int]>, _ w: WritableKeyPath<C, [Int]>) { s[keyPath: a] = []; var t = s; t[keyPath: a] = []; t[keyPath: b] = []; c[keyPath: r] = []; c[keyPath: w] = []; c[keyPath: \.a] = []; s[keyPath: \.a].append(1) } // refused
func ptr(_ a: UnsafeMutablePointer<Int>, _ b: UnsafePointer<Int>, _ c: UnsafeMutableBufferPointer<Int>, _ d: UnsafeMutableRawPointer) { a.pointee = 1; a[0] = 2; b.pointee = 1; b[0] = 1; c[0] = 1; c.swapAt(0, 1); c.sort(); a = b } // refused
func sw(_ a: [Int], _ b: Set<Int>, _ c: inout [Int]) { a.sort(); _ = a.sorted(); b.insert(1); c.sort(); swap(&a, &c); c.removeAll(); a.swapAt(0, 1); _ = a.popLast(); withUnsafePointer(to: a) { _ in }; withUnsafeMutablePointer(to: &a) { _ in } } // refused
func cl(_ f: (inout Int) -> Void, _ v: [Int]) { f(&v[0]); [1].forEach { $0 = 2 }; let g: (inout Int) -> Void = { $0 = 2 }; g(&v[0]); [1].reduce(into: 0) { $0 += $1; $1 += 1 }; v.withUnsafeMutableBufferPointer { _ in } } // refused

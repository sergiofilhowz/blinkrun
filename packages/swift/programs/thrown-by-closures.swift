struct Out<E>: ~Copyable { var all: [E] = []; mutating func append(_ x: E) { all.append(x) } }
struct Rigid<Element> {
    var all: [Element] = []
    init(capacity: Int) {}
    init<E: Error>(capacity: Int, initializingWith f: (inout Out<Element>) throws(E) -> Void) throws(E) {
        var out = Out<Element>()
        do { try f(&out) } catch { print("caught", type(of: error)); throw error }
        all = out.all
    }
    init(capacity: Int, copying: some Sequence<Element>) { all = Array(copying) }
    init(capacity: Int? = nil, copying: some Collection<Element>) { all = Array(copying) }
}
struct Oops: Error, Equatable { let value: Int; init(_ v: Int) { value = v } }
func expectThrows<T>(_ expression: @autoclosure () throws -> T, _ errorHandler: (Error) -> Void = { _ in }) { do { _ = try expression(); print("no throw") } catch { errorHandler(error) } }
func expectThrows<E: Error, T>(_ message: @autoclosure () -> String = "", body: () throws(E) -> T, errorHandler: (E) -> Void = { _ in }) {
    do { _ = try body(); print("none") } catch { errorHandler(error) }
}
let a = Rigid(capacity: 3) { out in
    for i in 0..<3 { out.append(i) }
}
print(a.all)
func make(_ i: Int) -> String { "\(i)" }
let b = Rigid(capacity: 3) { out in out.append(make(4)) }
print(b.all)
expectThrows { () throws(Oops) -> Void in
    let r = try Rigid<Int>(capacity: 2) { out throws(Oops) -> Void in
        out.append(1)
        throw Oops(42)
    }
    print(r.all)
}
errorHandler: { error in print(error.value) }
func guarded<E: Error>(_ f: (Int) throws(E) -> Void) throws(E) {
    return try with(3) { n throws(E) in
        do throws(E) { try f(n) } catch { print("cleaned"); throw error }
        print("went", n)
    }
}
func with<R, E: Error>(_ n: Int, _ f: (Int) throws(E) -> R) throws(E) -> R { try f(n) }
guarded { _ in }
do { try guarded { n throws(Oops) in throw Oops(n) } } catch { print(error.value) }
do throws(Oops) { try guarded { n throws(Oops) in throw Oops(n + 1) } } catch { print(error == Oops(4)) }

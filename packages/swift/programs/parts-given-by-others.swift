// Properties that are computed and yet give others their first value, by an `init` of their own
import Foundation
struct Angle {
    var degrees: Double
    var radians: Double {
        @storageRestrictions(initializes: degrees)
        init(initialValue) { degrees = initialValue * 2 }
        get { degrees / 2 }
        set { degrees = newValue * 2 }
    }
    init(given: Double) { self.radians = given }
    init(twice: Double) { self.radians = twice; self.radians = self.radians + twice }
    init(degrees: Double) { self.degrees = degrees }
}
struct Spot {
    private var _x: Int
    var x: Int {
        @storageRestrictions(initializes: _x)
        init { _x = newValue }
        get { _x }
        set { _x = newValue }
    }
    var y: Int
}
final class Case {
    var a: Int
    var b: Int {
        @storageRestrictions(initializes: a, accesses: c)
        init(v) { a = v + c }
        get { a }
    }
    let c: Int
    init() { c = 3; b = 4 }
}
struct Differing<Value> {
    var diff: (Value, Value) -> String? {
        @storageRestrictions(initializes: two)
        init(diff) { self.two = { guard let m = diff($0, $1) else { return nil }; return (m, 1) } }
        get { { guard let (m, _) = two($0, $1) else { return nil }; return m } }
        set { two = { guard let m = newValue($0, $1) else { return nil }; return (m, 2) } }
    }
    var two: (Value, Value) -> (String, Int)?
    var n: Int
    init(n: Int, diff: @escaping (Value, Value) -> String?) { self.n = n; self.diff = diff }
}
func partsGivenByOthers() {
    print(Angle(given: 2).degrees, Angle(twice: 2).degrees, Angle(degrees: 2).radians)
    var s = Spot(x: 1, y: 2)
    s.x += 4
    print(s.x, s.y, Case().b)
    var d = Differing<Int>(n: 1) { $0 == $1 ? nil : "\($0) \($1)" }
    print(d.diff(1, 2) ?? "-", d.diff(1, 1) ?? "-", d.two(1, 2)?.1 ?? 0)
    d.diff = { _, _ in "x" }
    print(d.two(1, 1)?.0 ?? "-", d.two(1, 1)?.1 ?? 0)
}
partsGivenByOthers()

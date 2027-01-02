// A `_modify` that returns after its `yield`, and one that is opened for what isn't there: it goes on to its end.
private struct S {
    var w: Int?
    var late: Int? { _read { yield w } _modify { var v = w; yield &v; guard v != nil else { print("nil"); return }; w = v } }
    var around: Int? { _read { yield late } _modify { defer { print("around") }; yield &late } }
    var plain: Int? { _read { yield w } _modify { print("in"); yield &w; print("out") } }
    var gs: Int? { get { print("get"); return w } set { print("set"); w = newValue } }
    subscript(_ n: Int) -> Int? {
        _read { yield w }
        _modify {
            var v = w
            let was = v != nil
            yield &v
            if !was { if v == nil { print("still nothing", n) } else { print("lost", n) }; return }
            w = v.map { $0 * n }
        }
    }
}
func modifiesThatEndEarly() {
    var s = S(w: 1)
    s.late? += 1; print(s.w as Any)
    s.late = nil; print(s.w as Any)
    s.around = 5; s.around! += 1; print(s.w as Any)
    s[2]? += 1; print(s.w as Any)
    s.plain?.negate(); print(s.w as Any)
    s.w = nil
    s.late? += 1; s.around?.negate(); s.plain? += 1; s.plain? = 3; s.gs? += 1; s[2]? += 1; s[3] = 4
    print(s.w as Any)
}
modifiesThatEndEarly()

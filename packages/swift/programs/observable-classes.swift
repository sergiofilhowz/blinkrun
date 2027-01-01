import Observation
@Observable final class M {
    var a = 1
    var list: [Int] = []
    var name: String = "x" { didSet { print("name", oldValue, name) } }
    @ObservationIgnored var quiet = 0
    var twice: Int { a * 2 }
    weak var other: M?
    private(set) var f: () -> Void = {}
    let fixed = 3
    init(a: Int = 1) { self.a = a }
    func bump() { a += 1; list.append(a) }
    var manual: Int { get { access(keyPath: \.manual); return quiet } set { withMutation(keyPath: \.manual) { quiet = newValue } } }
    func setF() { f = {} }
}
let m = M(a: 5)
func see(_ what: String, _ read: () -> Void, _ change: () -> Void) {
    nonisolated(unsafe) var n = 0
    withObservationTracking(read, onChange: { n += 1; print("  will change:", m.a, m.list.count) })
    change(); change()
    print(what, n)
}
see("a", { _ = m.a }, { m.a += 1 })
see("same", { _ = m.a }, { m.a = m.a })
see("list", { _ = m.list.count }, { m.list.append(1) })
see("other prop", { _ = m.list }, { m.a = 9 })
see("twice", { _ = m.twice }, { m.bump() })
see("quiet", { _ = m.quiet }, { m.quiet += 1 })
see("manual", { _ = m.manual }, { m.manual += 1 })
see("name", { _ = m.name }, { m.name = "y" })
see("name in place", { _ = m.name }, { m.name += "z" })
see("weak", { _ = m.other }, { m.other = m })
see("weak same", { _ = m.other }, { m.other = m })
see("closure", { _ = m.f }, { m.setF() })
see("by path", { _ = m[keyPath: \.a] }, { m[keyPath: \.a] = 77 })
see("nested", { withObservationTracking({ _ = m.a }, onChange: { print("  inner") }) }, { m.a += 1 })
see("two", { _ = m.a; _ = m.list }, { m.a += 1; m.list = [] })
func inout_(_ x: inout Int) { x += 1 }
see("inout", { _ = m.a }, { inout_(&m.a) })
print((m as Any) is any Observable)
@Observable class Base { var x = 1 }
@Observable final class Sub: Base { var y = 2; override init() { super.init(); x = 5 } }
let s = Sub(); nonisolated(unsafe) var k = 0
withObservationTracking({ _ = s.x + s.y }, onChange: { k += 1 }); s.x = 2; s.y = 3; print(k, s.x, s.y)
withObservationTracking({ _ = s.x + s.y }, onChange: { k += 1 }); s.y = 4; print(k)
@Observable final class G<T: Equatable> { var v: T; init(_ v: T) { self.v = v } }
let g = G([1]); withObservationTracking({ _ = g.v }, onChange: { k += 1 }); g.v = [1]; print(k); g.v.append(2); print(k)

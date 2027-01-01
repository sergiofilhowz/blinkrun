// `@Entry` with all kinds of types, with and without a type of its own, and read by a view
import SwiftUI
extension EnvironmentValues {
    @Entry var f = 1 { didSet { print("did", f) } }
    @Entry var g: Int = 1 { willSet { print("will", newValue) } }
    @Entry var op: Optional<Int> = nil
    @Entry var im: Int!
    @Entry var clo: @Sendable (Int) -> Int = { $0 + 1 }
    @Entry var t: (a: Int, b: String) = (1, "x")
    @Entry var s = [1, 2].map { $0 * 2 }
    @Entry var u: Set = [1, 1]
    @Entry var `default` = 4
    @Entry var c: CGFloat = 3
    @Entry var d: Double = .pi
    @Entry fileprivate(set) var fp = 1
    @available(macOS 12, *) @Entry var av = 1
}
@MainActor func main() {
var e = EnvironmentValues(); e.f = 2; e.g = 3; print(e.f, e.g, e.op as Any, e.im as Any, e.clo(1), e.t, e.s, e.u, e.default, e.c, e.d)
e.fp = 3; e.t.a = 5; e.s.append(1); print(e.fp, e.av, e.t, e.s)
}
MainActor.assumeIsolated { main() }
struct V: View { @Environment(\.fp) var x; @Environment(\.t) var t; var body: some View { Text("\(x)") } }
print(V().x, V().t)

// ways: --language=6
// What only Swift 6 refuses: what goes from one actor to another has to be made for that.
final class Loose { var n = 0; init() {} }
final class Tight: Sendable { let n = 0; init() {} }
struct Plain { var n = 0; var words = [String]() }
struct Holds { var loose = Loose() }
func away(_ f: @escaping @Sendable () -> Void) {}
func here(_ f: () -> Void) {}

func captures(_ call: @escaping () -> Void, _ safe: @escaping @Sendable () -> Void) {
    let loose = Loose(), tight = Tight(), plain = Plain(), holds = Holds()
    var n = 0
    away { _ = tight; _ = plain; safe() }
    away { _ = loose } // refused: capture of 'loose' with non-Sendable type 'Loose' in a '@Sendable' closure
    away { _ = holds } // refused: capture of 'holds' with non-Sendable type 'Holds' in a '@Sendable' closure
    away { call() } // refused: capture of 'call' with non-Sendable type '() -> ()' in a '@Sendable' closure
    away { n += 1 } // refused: mutation of captured var 'n' in concurrently-executing code
    away { var m = 0; defer { let last = m; away { print(last) } }; m += 1 }
    away { var m = 0; defer { away { print(m) } }; m += 1 } // refused: reference to captured var 'm' in concurrently-executing code
    here { n += 1; _ = loose; call() }
    away { [n] in _ = n }
    let marked = { @Sendable in _ = tight }
    away { marked() }
    nonisolated(unsafe) let trusted = Loose()
    away { _ = trusted }
}
func inout_(_ x: inout Int) {
    away { x = 1 } // refused: mutable capture of 'inout' parameter 'x' is not allowed in concurrently-executing code
    here { x = 1 }
}
@MainActor func onMain() -> Int { 1 }
@MainActor class View {
    var size = onMain()
    nonisolated let id: Int
    nonisolated init() { id = 1 }
    func show(_ n: Int = onMain()) {}
}
func takes(_ n: Int = onMain()) {} // refused: main actor-isolated default value in a nonisolated context
struct Row { @MainActor var n = onMain(); var m = 0 }

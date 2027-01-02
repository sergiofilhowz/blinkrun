import Foundation
final class A: NSObject {
    @objc func ends(_ id: String?, finished: NSNumber?) {}
    func one(_ s: Selector? = #selector(ends(_:finished:))) { print(s.map { "\($0)" } ?? "nil") }
    func two() {
        func go(_ n: String, stop: Selector? = #selector(ends(_:finished:)), _ more: () -> Void = {}, _ body: () -> Void) { print(n, stop.map { "\($0)" } ?? "nil"); more(); body() }
        go("first") { print("body") }
        go("late", { print("more") }) { print("body") }
    }
}
A().one()
A().two()

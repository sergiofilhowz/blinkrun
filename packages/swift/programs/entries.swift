// `@Entry`: a variable of the environment and the like with a key of its own, that is worked out anew each time it is asked
import SwiftUI
nonisolated(unsafe) var made = 0
func make() -> Int { made += 1; return made }
final class Box { let n: Int; init(_ n: Int) { self.n = n } }
extension EnvironmentValues {
    @Entry var size = 3
    @Entry var name: String = "a"
    @Entry var maybe: Int?
    @Entry var counted = make()
    @Entry var counted2: Int = make()
    @Entry var box = Box(make())
    @Entry var act: () -> Int = { 7 }
    @Entry var list: [String] = []
    @Entry public var some: (any Error)? = nil
}
extension Transaction { @Entry var fast = false; @Entry var who: String? }
extension ContainerValues { @Entry var place = 0; @Entry var tag: String? = nil }
struct Who: Equatable { var n = 1 }
extension FocusedValues { @Entry var who: Who?; @Entry var word: String? }
var e = EnvironmentValues(); print(e.size, e.name, e.maybe as Any, e.list, e.act(), e.some as Any)
e.size = 5; e.maybe = 1; e.name += "b"; e.list.append("x"); e.act = { 8 }
print(e.size, e.maybe as Any, e.name, e.list, e.act())
print(made, e.counted, e.counted, e.counted2, e.counted2, made)
print(e.box === e.box, e.box.n, made)
let f = e; e.size = 6; print(f.size, e.size, EnvironmentValues().size)
var t = Transaction(); t.fast = true; print(t.fast, Transaction().fast, t.who as Any); t.who = "z"; print(t.who as Any)
let k: WritableKeyPath<EnvironmentValues, Int> = \.size; e[keyPath: k] = 9; print(e.size, e[keyPath: \.name])
var v = FocusedValues.self; print(v)

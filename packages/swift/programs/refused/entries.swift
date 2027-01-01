// Where `@Entry` can't stand, and what it asks for
import SwiftUI
struct S { @Entry var a = 1 } // refused
@Entry var top = 2 // refused
extension S { @Entry var b: Int = 3 } // refused
extension EnvironmentValues {
    @Entry let c = 1 // refused
    @Entry var d: Int // refused
    @Entry var e: Int { 1 } // refused
    @Entry var f = 1 { didSet { print(1) } }
    @Entry static var g = 2 // refused
    @Entry var h = 1, i = 2 // refused
    @Entry var (j, k) = (1, 2) // refused
    @Entry var l: Int = "a" // refused
    @Entry private var m = 1
    @Entry public var n = [1, 2.5]
    @Entry var o = nil // refused
    @Entry var p: Int!
    @Entry var q: String? = "q"
    func x() { @Entry var z = 1; print(z) } // refused
    struct In { @Entry var r = 1 } // refused
}
extension FocusedValues { @Entry var s: Int; @Entry var t: Int? = 1; @Entry var u = 1; @Entry var v: Optional<Int>; @Entry var w: Binding<Int>? } // refused

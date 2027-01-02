// ways: --language=6
// A function inside of a closure belongs to nobody, whatever the closure does
@MainActor func onMain() {}
func take(_ f: () -> Void) { f() }
func mains(_ f: @escaping @MainActor () -> Void) {}
@MainActor func a() { func k() { onMain() }; k() }
@MainActor func b() { let h = { func k() { onMain() }; k() }; h() } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
@MainActor func c() { take { func k() { onMain() }; k() } } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
@MainActor func d() { take { @MainActor func k() { onMain() }; k(); onMain() } }
@MainActor func e() { mains { func k() { onMain() }; k() } } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
@MainActor func f() { take { func j() { func k() { onMain() }; k() }; j() } } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
@MainActor func g() { func j() { take { onMain() } }; j() }
@MainActor func h() { take { defer { func k() { onMain() }; k() }; take {} } } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
@MainActor func i() { defer { func k() { onMain() }; k() }; take {} }
@MainActor func j() { func k() { onMain() }; take { k() }; mains { onMain() } }
@MainActor final class Kept {
    var x = 0
    func a() { take { func k() { x += 1 }; k() } } // refused: main actor-isolated property 'x' can not be mutated from a nonisolated context
    func b() { func k() { x += 1 }; take { k() } }
    lazy var c: Int = { func k() -> Int { x }; return k() }() // refused: main actor-isolated property 'x' can not be referenced from a nonisolated context
}
actor Own {
    var x = 0
    func a() { func k() { x += 1 }; k() }
    func b() { take { x += 1 } }
    func c() { take { func k() { x += 1 }; k() } } // refused: actor-isolated property 'x' can not be mutated from a nonisolated context
}

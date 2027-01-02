// ways: --language=6
// A function inside of a closure is an actor's if it uses that actor, and nobody's for the main one's;
// what works out a variable is where its function is. All as Apple's compiler says.
@MainActor func onMain() {}
func take(_ f: () -> Void) { f() }
actor Own {
    var x = 0
    func f() {}
    func a() { func k() { x += 1; f() }; k() }
    func b() { take { func k() { x += 1 }; k() } }
    func c() { take { func k() { f() }; k() } }
    func d() { Task { func k() { x += 1 }; k() } }
    func e() { Task { func k() async { x += 1 }; await k() } }
}
@MainActor func f() { var v: Int { onMain(); return 1 }; take { _ = v }; _ = v }
@MainActor func g() { take { var v: Int { onMain(); return 1 }; _ = v } }
@MainActor func h() {
    take {
        func k() { onMain() } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
        k()
    }
}
@MainActor final class Kept {
    var x = 0
    func a() {
        take {
            func k() { x += 1 } // refused: main actor-isolated property 'x' can not be mutated from a nonisolated context
            k()
        }
    }
}

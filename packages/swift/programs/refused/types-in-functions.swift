// ways: --language=6
// What is in a type that a function declares is checked whether the function uses it or not.

@MainActor func onMain() {}

func a() {
    struct S {
        func b() -> Int { "x" } // refused: cannot convert return expression of type 'String' to return type 'Int'
        var c: Int { nope } // refused: cannot find 'nope' in scope
    }
}
func d() {
    struct S { func e() -> Int { "x" } } // refused: cannot convert return expression of type 'String' to return type 'Int'
    _ = S().e()
}
func f() {
    enum E {
        case g
        struct S {
            func h() -> Int { "x" } // refused: cannot convert return expression of type 'String' to return type 'Int'
            enum V { static func i() -> Int { "x" } } // refused: cannot convert return expression of type 'String' to return type 'Int'
        }
    }
    _ = E.g
}
@MainActor func j() {
    struct S { func k() { onMain() } } // refused: call to main actor-isolated global function 'onMain()' in a synchronous nonisolated context
    S().k()
}

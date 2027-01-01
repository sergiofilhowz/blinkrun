// ways: --language=6
// Of functions of one name that all fail, what is told is what is wrong with the one that fits
struct Box { var n = 0
    func on(_ n: Int, do f: () -> Void) -> Box { self }
    func on(_ n: Int, do f: (Int) -> Void) -> Box { self }
    func on(_ n: Int, do f: (Int, Int) -> Void) -> Box { self }
    func with(_ f: () -> Box) -> Box { self }
    func with(_ f: @autoclosure () -> Int) -> Box { self }
    func done() {}
}
func use(_ b: Box) {
    _ = b.on(1) { _, new in if new > 1 { b.done() } }.with { Box().on(2) { b.missing(1) } } // refused: value of type 'Box' has no member 'missing'
    _ = b.on(1) { _, new in b.nothing() }.with { b } // refused: value of type 'Box' has no member 'nothing'
}
@resultBuilder enum Texts { static func buildBlock(_ n: String...) -> Int { n.count } }
@resultBuilder enum Ints { static func buildExpression(_ n: Int) -> Int { n }; static func buildBlock(_ n: Int...) -> Int { n.count } }
func all(@Texts _ f: () -> Int) -> Int { f() }
func all(@Ints _ f: () -> Int, n: Int = 1) -> Int { f() }
let many = all {
    1
    Box().on(1) { }.n
    Box().missing(2) // refused: value of type 'Box' has no member 'missing'
}
protocol Style {}
struct Plain: Style { init() {} }
extension Style where Self == Plain { static var plain: Plain { Plain() } }
func look<S: Style>(_ s: S, of n: Int = 0) {}
func look<S: Style>(_ s: S?, in b: Box) {}
func looks() {
    look(.plain)
    look(.rough) // refused: type 'Style' has no member 'rough'
}
func nowhere() {
    _ = [.rough] // refused: cannot infer contextual base in reference to member 'rough'
}

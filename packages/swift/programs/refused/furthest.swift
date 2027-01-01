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

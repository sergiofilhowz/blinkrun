// ways: --language=6
// What isn't for where something may wait: a synchronous function or closure inside of it may use it
@available(*, noasync) func hold() {}
@available(*, noasync, message: "use the other one") func grab() {}
struct Lock {
    @available(*, noasync) init(held: Bool) {}
    init() {}
    @available(*, noasync) func lock() {}
    @available(*, noasync) var isHeld: Bool { false }
    func with(_ f: () -> Void) { lock(); f() }
}
func still() { hold(); grab(); Lock(held: true).lock() }
func waits(_ l: Lock) async {
    hold() // refused: global function 'hold' is unavailable from asynchronous contexts
    grab() // refused: global function 'grab' is unavailable from asynchronous contexts; use the other one
    _ = Lock(held: true) // refused: initializer 'init' is unavailable from asynchronous contexts
    _ = l.isHeld // refused: property 'isHeld' is unavailable from asynchronous contexts
    defer { l.lock() } // refused: instance method 'lock' is unavailable from asynchronous contexts
    l.with { hold() }
    func inner() { hold() }
    inner()
    let f = { () async -> Void in hold() } // refused: global function 'hold' is unavailable from asynchronous contexts
    await f()
}
@available(*, noasync) func never() async {} // refused: asynchronous global function 'never()' must be available from asynchronous contexts

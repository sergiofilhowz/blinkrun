// Where a call is written is what it gives for an autoclosure that is left out.
func said(_ name: @autoclosure () -> String = #function, line: @autoclosure () -> Int = #line, _ body: () -> Void) { body(); print(name(), line()) }
func said(_ name: @autoclosure () -> String = #function, _ body: (inout (() -> Void)?) -> Void) {
    var after: (() -> Void)?
    said(name()) { body(&after) }
    after?()
}
struct Box<T> {
    enum State { case one(T), none }
    var state: State
    func open() {
        said { after in
            switch state {
            case let .one(x): after = { print("after", x) }
            case .none: break
            }
        }
    }
    var wide: Int { said { }; return 1 }
}
func outer() {
    said { print("in") }
    said("own", line: 7) { }
    let f = { said { } }
    f()
}
outer()
Box(state: .one(5)).open()
_ = Box<Int>(state: .none).wide
said { }

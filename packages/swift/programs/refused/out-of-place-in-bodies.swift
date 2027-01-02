// What a function reads by itself, and a mistake in one leaves the others
func first() {
    init() {} // refused: initializers may only be declared within a type
}
func second() {
    subscript(i: Int) -> Int { i } // refused: 'subscript' functions may only be declared within a type
}
func third() {
    case a // refused: 'case' label can only appear inside a 'switch' statement
}
func fourth() {
    associatedtype T // refused: associated types can only be defined in a protocol
    deinit {} // refused: deinitializers may only be declared within a class, actor, or noncopyable type
    static var x = 1 // refused: static properties may only be declared on a type
}

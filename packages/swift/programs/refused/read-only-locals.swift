// A variable of a body that is only worked out can't be written to
func f() {
    var x: Int { 3 }
    x = 4 // refused: cannot assign to value: 'x' is a get-only property
    x += 1 // refused: left side of mutating operator isn't mutable: 'x' is a get-only property
    print(x)
}
f()

// A closure that is called as a condition, and `let`s of closures in loops
func each(_ body: (Int) -> Void) { body(1); body(2) }
func look(_ maybe: Int?) {
    if let maybe, { maybe > 2 }() { print("more than two") }
    if let maybe, var next = Optional(maybe), { next += 1; return next == 4 }() { print("then", next) }
    guard let maybe, [1, 3].contains(where: { $0 == maybe }) else { return print("no") }
    print("yes")
}
look(3)
look(2)

func turns(_ n: Int) {
    let most: Int
    most = n
    for a in [1, 2] {
        each { i in
            let given: Int
            if i == n { given = most } else { guard i > 1 else { return }; given = -1 }
            each { _ in
                let inner: Int
                inner = given
                print(a, inner)
            }
        }
    }
}
turns(1)

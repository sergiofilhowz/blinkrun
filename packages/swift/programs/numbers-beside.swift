// Whole numbers that go where a real one goes are real too, however far apart the two are written.
func show<T>(_ x: T) { print(T.self, x) }
struct P { var w = 2.5 }
for n in 1...3 {
    let p = P(), up = n == 1, down = n == 2
    let angle = up ? 90.0 : down ? -90 : 0
    let sum = up ? 90.5 : 1 + 2
    let deep = up ? 1 : down ? 1 + 1 : 2.5
    let wide = up ? p.w : 2 * 3
    let list = [1.5, up ? 1 + 1 : 0]
    let first = up ? (down ? 1 : 2 + 3) : 0.5
    let whole = up ? 1 : down ? 2 + 2 : 3
    let maybe = up ? 1.5 : down ? 2 * 2 : nil
    show(angle); show(sum); show(deep); show(wide); show(list); show(first); show(whole); show(maybe)
    show(up ? 1.5 : 3 * 2 + 1)
    print(max(1.5, up ? 1 + 1 : 0), angle * 2 == 0 ? "flat" : "turned")
    let mixed: [Any] = [1.5, up ? 1 + 1 : 0]
    print(mixed)
}
print(max(1.5, 1 + 1), max(0.5, 2 * 3), min(0.5, 1 - 2))

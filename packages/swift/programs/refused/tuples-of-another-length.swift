let (a, b, c) = (1, 2) // refused
let (d, e) = 5 // refused
let (f, g): (Int, Int, Int) = (1, 2, 3) // refused
var (h, (i, j)) = (1, (2, 3, 4)) // refused
let (k, (l, _)) = (1, (2, "a"))
struct Pair {
    let (x, y) = (1, 2, 3) // refused
    var (z, w): (Int, String) = (1, "a")
}
func take() {
    let (p, q) = (1, 2, 3) // refused
    let (r, s) = (k, l)
    print(p, q, r, s, a, b, c, d, e, f, g, h, i, j)
}
take()

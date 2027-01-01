// A loop over an optional that unwraps itself goes through what is in it, and so does one over what a function gives so.
final class Box {
    var all: [String]!
    func numbers() -> [Int]! { [7, 8] }
    func go() {
        for a in all where a != "b" { print(a) }
        let later = { for a in self.all { print(a) } }
        later()
        for n in numbers() { print(n) }
        for (i, a) in all.enumerated() { print(i, a) }
    }
}
let box = Box()
box.all = ["a", "b"]
box.go()
func pairs() {
    var d: [String: Int]! = ["k": 1]
    for (k, v) in d { print(k, v) }
    d = nil
}
pairs()

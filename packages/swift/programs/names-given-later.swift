// What a function in a body sees of the names that come after it
let word = "file"
struct Sees {
    let name = "member"
    func later() -> String {
        func f() -> String { return name }
        let name = "later"
        return f() + " " + name
    }
}
func fileOrLater() -> String {
    func f() -> String { return word }
    let word = "later"
    return f() + " " + word
}
func guarded(_ x: Int?) -> String {
    func f() -> String { return "\(x as Any)" }
    guard let x else { return f() }
    return f() + " \(x)"
}
func sums() -> Int {
    func add(_ n: Int) { all.append(n); sum += n }
    var all = [Int](), sum = 0
    add(1); add(2)
    return sum * 10 + all.count
}
func eachOther(_ n: Int) -> Bool {
    func even(_ n: Int) -> Bool { n == 0 ? true : odd(n - 1) }
    func odd(_ n: Int) -> Bool { n == 0 ? false : even(n - 1) }
    return even(n)
}
func namesGivenLater() {
    print(Sees().later(), "|", fileOrLater(), "|", guarded(nil), guarded(1), "|", sums(), eachOther(4))
}
namesGivenLater()

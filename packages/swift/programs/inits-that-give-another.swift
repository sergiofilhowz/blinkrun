// An `init` in an extension of a protocol may take an object that is there for the one that it makes.
protocol Kept: AnyObject {}
enum Wrong: Error { case no(String) }
class Pic: Kept, CustomStringConvertible {
    let n: String
    required init(n: String) { self.n = n; print("made \(n)") }
    convenience init(both a: String, _ b: String) { self.init(n: a + b) }
    deinit { print("gone \(n)") }
    var description: String { "\(type(of: self)) \(n)" }
}
final class Small: Pic { var more = [1, 2] }
var all: [String: Pic] = [:]
extension Kept where Self: Pic {
    init?(named n: String) {
        if n.isEmpty { return nil }
        if let p = all[n] as? Self { self = p; return }
        let p = Self(n: n)
        all[n] = p
        self = p
    }
    init(sure n: String) throws { guard let p = all[n] as? Self else { throw Wrong.no(n) }; self = p }
    init(again n: String) { if n.count > 2 { self.init(n: n) } else { self = Self(both: n, n) }; print("then \(self)") }
    init(twice n: String) { self = Self(n: n + "1"); self = Self(n: n + "2") }
}
func go() {
    let a = Pic(named: "a"), b = Pic(named: "a")
    print(a === b, a!, Pic(named: "") as Any? == nil)
    let f: (String) -> Pic? = Pic.init(named:)
    print(f("a") === a, ["a", "", "c"].compactMap(Pic.init(named:)).count)
    print(Pic(again: "xyz"), Pic(again: "q"))
    print(Pic(twice: "t"))
    let s = Small(named: "s")
    print(s!.more, s === Small(named: "s"), s === Pic(named: "s"), Small(named: "a")!)
    do { print(try Pic(sure: "c") === all["c"]); print(try Small(sure: "c")) } catch { print(error) }
}
go()
print(all.count)
all = [:]
print("over")

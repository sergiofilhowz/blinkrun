// A class that hands on what it is asked and hasn't: `forwardingTarget(for:)`, and `responds(to:)`, which says so
import Foundation

@objc protocol Hears: NSObjectProtocol {
    func must() -> String
    @objc optional func heard(_ n: Int) -> Bool
    @objc optional func quiet()
    @objc optional func named(_ s: String, by: Int) -> String
    @objc optional var loud: Int { get }
}
final class Real: NSObject, Hears {
    func must() -> String { "real" }
    func heard(_ n: Int) -> Bool { print("heard", n); return n > 1 }
    func named(_ s: String, by n: Int) -> String { String(repeating: s, count: n) }
    var loud: Int { 11 }
}
class Router: NSObject, Hears {
    var to: NSObject?
    init(_ to: NSObject?) { self.to = to }
    func must() -> String { "router" }
    override func responds(to s: Selector!) -> Bool { super.responds(to: s) || to?.responds(to: s) == true }
    override func forwardingTarget(for s: Selector!) -> Any? { print("who for", s!); return to?.responds(to: s) == true ? to : super.forwardingTarget(for: s) }
}
final class Under: Router { func quiet() { print("quiet") } }
func ask(_ one: any Hears) {
    print(type(of: one), one.must(), one.heard?(3) ?? "nobody", one.quiet?() as Any, one.named?("ab", by: 2) ?? "no name", one.loud ?? -1)
}
ask(Real())
ask(Router(Real()))
ask(Under(Real()))
ask(Router(nil))
let router = Router(Real())
print(router.responds(to: #selector(Hears.heard(_:))), router.responds(to: #selector(Hears.quiet)), Router(nil).responds(to: #selector(Hears.heard(_:))))
print(router.perform(#selector(Real.named(_:by:)), with: "xy", with: 1) != nil)
final class Shut: NSObject, Hears { func must() -> String { "shut" }; func heard(_ n: Int) -> Bool { true }; override func responds(to s: Selector!) -> Bool { s != #selector(Hears.heard(_:)) && super.responds(to: s) } }
ask(Shut())

class Kind: NSObject {
    @objc class var one: String { "the one" }
    @objc class func two(_ s: String) -> String { s + s }
    @objc func three() {}
}
final class Sort: Kind { override class var one: String { "another" } }
print(Kind.responds(to: #selector(getter: Kind.one)), Kind.responds(to: NSSelectorFromString("two:")), Kind.responds(to: NSSelectorFromString("three")), Kind.instancesRespond(to: #selector(Kind.three)), Kind.instancesRespond(to: NSSelectorFromString("two:")))
print(Sort.perform(NSSelectorFromString("one"))?.takeUnretainedValue() as? String ?? "none", Kind.perform(NSSelectorFromString("two:"), with: "ab")?.takeUnretainedValue() as? String ?? "none")
let maker: Kind.Type = Sort.self
print(maker.responds(to: NSSelectorFromString("two:")), maker.perform(NSSelectorFromString("one")).takeUnretainedValue() as! String)

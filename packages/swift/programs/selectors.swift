import Foundation
setvbuf(stdout, nil, _IOLBF, 0)
class Base: NSObject {
    @objc func plain() { print("plain", type(of: self)) }
    @objc func one(_ s: String) -> String { return "<\(s)>" }
    @objc func two(_ a: NSNumber, with b: String) { print("two", a, b) }
    @objc func move(to place: String, animated: Bool) { print("move", place, animated) }
    @objc func load(data: Data?) { print("load", data?.count as Any) }
    @objc(special:) func renamed(_ x: Int) { print("special", x) }
    @objc func tapped(_ t: Timer) { print("timer", t.userInfo as? String ?? "nil") }
    @objc var title = "t"
    @objc var count: Int = 3
    @objc var child: Base?
    @objc func noted(_ n: Notification) { print("noted", n.name.rawValue, n.object as? String ?? "nil") }
}
final class Derived: Base {
    override func plain() { print("derived"); super.plain() }
}
let d = Derived()
d.perform(#selector(Base.plain))
d.perform(#selector(Derived.plain))
print(d.perform(#selector(Base.one(_:)), with: "x")?.takeUnretainedValue() ?? "nil")
d.perform(#selector(Base.two(_:with:)), with: 5, with: "b")
print(#selector(Base.plain), #selector(Base.one(_:)), #selector(Base.two), #selector(Base.move(to:animated:)), #selector(Base.load(data:)), #selector(Base.renamed))
d.perform(NSSelectorFromString("loadWithData:"), with: Data([1, 2]))
d.perform(#selector(Base.load(data:)), with: nil)
print(d.responds(to: #selector(Base.plain)), d.responds(to: NSSelectorFromString("nothing")), d.responds(to: Selector(("moveTo:animated:"))))
print(d.value(forKey: "title") as? String ?? "nil", d.value(forKey: "count") as? Int ?? -1)
d.setValue("new", forKey: "title"); d.setValue(9, forKey: "count")
print(d.title, d.count)
d.child = Base(); d.setValue("deep", forKeyPath: "child.title")
print(d.child!.title, d.value(forKeyPath: "child.title") as? String ?? "nil")
print(NSStringFromSelector(#selector(getter: Base.title)), Selector("abc:") == NSSelectorFromString("abc:"))
Timer.scheduledTimer(timeInterval: 0.005, target: d, selector: #selector(Base.tapped(_:)), userInfo: "info", repeats: false)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.03))
NotificationCenter.default.addObserver(d, selector: #selector(Base.noted(_:)), name: Notification.Name("hey"), object: nil)
NotificationCenter.default.post(name: Notification.Name("hey"), object: "obj")
NotificationCenter.default.removeObserver(d)
NotificationCenter.default.post(name: Notification.Name("hey"), object: "obj")
d.perform(#selector(Base.two(_:with:)), with: 1, afterDelay: 10)
NSObject.cancelPreviousPerformRequests(withTarget: d)
// watching
class Seen: NSObject {
    @objc dynamic var level = 1
    @objc dynamic var name: String? = nil
    var plain = 0 { didSet { print("plain", plain) } }
}
let s = Seen()
var tokens: [NSKeyValueObservation] = []
tokens.append(s.observe(\.level, options: [.old, .new]) { o, c in print("level", c.oldValue as Any, c.newValue as Any, o.level) })
tokens.append(s.observe(\.name, options: [.initial, .new]) { o, c in print("name", o.name ?? "nil", c.newValue as Any) })
s.level = 2
s.level += 3
s.name = "x"
tokens[0].invalidate()
s.level = 7
tokens = []
s.name = "y"
class Watcher: NSObject {
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        print("watch", keyPath ?? "nil", change?[.newKey] ?? "nil", change?[.oldKey] ?? "nil")
    }
}
let w = Watcher()
s.addObserver(w, forKeyPath: "level", options: [.new, .old], context: nil)
s.level = 8
s.removeObserver(w, forKeyPath: "level")
s.level = 9
print("end")

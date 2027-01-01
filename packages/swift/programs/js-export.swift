// What a class shows to scripts by its protocols under `JSExport`.
import JavaScriptCore
@objc protocol PointExports: JSExport {
  var x: Double { get set }
  var label: String { get }
  var next: Point? { get set }
  init(x: Double, y: Double)
  func moved(by dx: Double) -> Point
  func add(_ a: Int, to b: Int) -> Int
  func plain()
  func take(_ f: JSValue) -> String
  func optional(_ s: String?) -> String
  static func origin() -> Point
  static func make(x: Double, y: Double) -> Point
}
class Point: NSObject, PointExports {
  var x: Double; var y: Double
  var label: String { "p\(x),\(y)" }
  var next: Point?
  var hidden = 5
  required init(x: Double, y: Double) { self.x = x; self.y = y }
  func moved(by dx: Double) -> Point { Point(x: x + dx, y: y) }
  func add(_ a: Int, to b: Int) -> Int { a + b }
  func plain() { say("  plain \(x)", JSContext.currentThis()!.toString()!, JSContext.currentArguments()!.count, JSContext.currentCallee()!.toString()!) }
  func take(_ f: JSValue) -> String { f.call(withArguments: [self])!.toString() }
  func optional(_ s: String?) -> String { s ?? "nil" }
  func notExported() {}
  static func origin() -> Point { Point(x: 0, y: 0) }
  static func make(x: Double, y: Double) -> Point { Point(x: x, y: y) }
}
@objc protocol SubExports: JSExport { var z: Int { get set }; func sub() -> String }
class Sub: Point, SubExports { var z = 7; func sub() -> String { "sub \(z)" } ; override var label: String { "sub-label" } }
let c = JSContext()!
/// The module of a program has another name on a Mac.
let module = String(NSStringFromClass(Point.self).dropLast(5))
func say(_ all: Any...) { print(all.map { "\($0)".replacingOccurrences(of: module, with: "") }.joined(separator: " ")) }
func t(_ s: String) { let v = c.evaluateScript(s)!; say(s, "->", v, c.exception.map { "EXC \($0) line \($0.forProperty("line")!) stack \($0.forProperty("stack")!)" } ?? ""); c.exception = nil }
c.setObject(Point.self, forKeyedSubscript: "Point" as NSString)
c.setObject(Sub.self, forKeyedSubscript: "Sub" as NSString)
c.setObject(Point(x: 1, y: 2), forKeyedSubscript: "p" as NSString)
c.setObject(Sub(x: 3, y: 4), forKeyedSubscript: "s" as NSString)
for s in ["typeof p", "p.x", "p.x = 5; p.x", "p.label", "p.label = 3; p.label", "'use strict'; p.label = 3", "p.hidden", "p.y", "p.notExported", "p.next", "p.next = p; p.next === p", "p.next = null; p.next", 
  "p.movedBy(1).x", "p.movedBy", "typeof p.movedBy", "p.movedBy.name", "p.movedBy.length", "p.movedBy('2').label", "p.addTo(1, 2)", "p.add(1,2)", "p.plain()", "p.plain(1, 2)", "p.take(q => q === p)", "p.optional(null)", "p.optional(undefined)", "p.optional()", "p.optional('a')", "p.optional(5)",
  "Point", "typeof Point", "new Point(7, 8).label", "new Point().label", "Point(1, 2)", "Point.origin().label", "Point.makeY(1,2)", "Point.makeWithXY(1,2).label", "new Point(1,2) instanceof Point", "p instanceof Point", "s instanceof Point", "s instanceof Sub",
  "p.movedBy.call(s, 1).x",
  "JSON.stringify(Object.getOwnPropertyNames(p))", "JSON.stringify(Object.getOwnPropertyNames(Object.getPrototypeOf(p)).sort())", "JSON.stringify(Object.getOwnPropertyNames(Object.getPrototypeOf(s)).sort())", "JSON.stringify(Object.getOwnPropertyNames(Point).sort())", "JSON.stringify(Object.getOwnPropertyDescriptor(Object.getPrototypeOf(p), 'x'))", "JSON.stringify(Object.getOwnPropertyDescriptor(Object.getPrototypeOf(p), 'movedBy'))",
  "var k = []; for (var i in p) k.push(i); k.join()", "JSON.stringify(p)", "s.x", "s.z", "s.z = 9; s.sub()", "s.label", "s.movedBy(1).label", "new Sub(1, 2).z", "s.extra = 1; s.extra", "Object.prototype.toString.call(p)", "p.constructor === Point", "Object.getPrototypeOf(Object.getPrototypeOf(s)) === Object.getPrototypeOf(p)", "try { p.movedBy.call({}, 1) } catch (e) { e.message }", "try { p.next = 5 } catch (e) { e.message }"] { t(s) }

// One class has an `init` that scripts can't tell from another: then there is no `new`.
@objc protocol TwoExports: JSExport { init(a: Int); init(b: Int) }
class Two: NSObject, TwoExports { required init(a: Int) {}; required init(b: Int) {} }
c.setObject(Two.self, forKeyedSubscript: "Two" as NSString); t("typeof Two"); t("new Two(1)"); t("String(Two)")
// What a class has of these protocols, and what of others
@objc protocol Plain { func quiet() }
@objc protocol Loud: Plain, JSExport { func loud() -> String; @objc optional func maybe() -> Int; @objc(called:with:) func odd(_ a: String, _ b: [String: Any]) -> String }
class Both: NSObject, Loud { func quiet() {}; func loud() -> String { "loud" }; func maybe() -> Int { 5 }; func odd(_ a: String, _ b: [String: Any]) -> String { a + "\(b.count)" } }
c.setObject(Both(), forKeyedSubscript: "both" as NSString)
t("typeof both.quiet"); t("both.loud()"); t("typeof both.maybe"); t("both.calledWith('n', {a: 1, b: 2})"); t("JSON.stringify(Object.getOwnPropertyNames(Object.getPrototypeOf(both)).sort())")
// The same in another context of the machine, and in scripts that extend it
let d = JSContext(virtualMachine: c.virtualMachine)!
d.setObject(c.objectForKeyedSubscript("p"), forKeyedSubscript: "p" as NSString); d.setObject(Point.self, forKeyedSubscript: "Point" as NSString)
print(d.evaluateScript("[p.label, p instanceof Point, new Point(1, 1).label]")!)
t("class P3 extends Point { get three() { return 3 + this.x } }; [new P3(4, 5) instanceof Point]")
t("var n = 0; for (var i = 0; i < 1000; i++) n += p.addTo(i, 1); n")

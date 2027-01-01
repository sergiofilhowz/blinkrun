// What a value of JavaScript is to a program, and what the program hears of when something throws.
import JavaScriptCore
let c = JSContext()!
func p(_ s: String, _ v: Any?) { print(s, v.map { "\($0)" } ?? "nil", c.exception.map { "EXC \($0)" } ?? ""); c.exception = nil }
for s in ["null", "undefined", "Symbol('a')", "10n", "12345678901234567890n", "-5n", "'12'", "''", "true", "NaN", "Infinity", "-1.5", "4294967297", "1e300", "new Date(5)", "[1,[2]]", "({a:null,b:undefined,c:[]})", "(function f(){})", "/a/g", "new Map([[1,2]])", "new Uint8Array([1,2])", "new Number(5)", "new String('s')", "new Boolean(false)", "Object(1n)", "new Error('e')", "Promise.resolve(1)", "({valueOf(){return 7}, toString(){return 'ts'}})", "({toString(){throw 1}})", "Object.create(null)", "new Proxy([1], {})", "globalThis.Math"] {
  let v = c.evaluateScript("(" + s + ")")!
  print("#", s)
  print("  is", v.isUndefined, v.isNull, v.isBoolean, v.isNumber, v.isString, v.isObject, v.isArray, v.isDate, v.isSymbol, v.isBigInt)
  p("  object", v.toObject().map { o in let d = "\(o)"; return d.hasPrefix("<") ? String(d.prefix(12)) : d })
  p("  string", v.toString())
  p("  double", v.toDouble()); p("  int32", v.toInt32()); p("  uint32", v.toUInt32()); p("  int64", v.toInt64()); p("  uint64", v.toUInt64()); p("  bool", v.toBool())
  p("  number", v.toNumber()); p("  date", v.toDate().map { $0.timeIntervalSince1970 })
  p("  array", v.toArray()?.count); p("  dict", v.toDictionary()?.count)
}
// managed values
class Owner: NSObject { var m: JSManagedValue? }
var m: JSManagedValue!
autoreleasepool { let v = c.evaluateScript("({deep: 1})")!; m = JSManagedValue(value: v) }
p("managed", m.value?.forProperty("deep"))
p("managed number", JSManagedValue(value: JSValue(double: 2, in: c))!.value)
p("managed undefined", JSManagedValue(value: JSValue(undefinedIn: c)!)!.value)
p("managed nil", JSManagedValue(value: nil)!.value)
let o = Owner(); o.m = JSManagedValue(value: c.evaluateScript("({a: 2})"), andOwner: o)
p("owned", o.m!.value.forProperty("a"))
c.virtualMachine.addManagedReference(o.m, withOwner: o); c.virtualMachine.removeManagedReference(o.m, withOwner: o)
var d: JSContext? = JSContext(); var gone: JSManagedValue!
autoreleasepool { gone = JSManagedValue(value: d!.evaluateScript("({})")); d = nil }
p("gone", gone.value)
// recursion over the boundary
let depth: @convention(block) (Int) -> Int = { n in n == 0 ? 0 : Int(JSContext.current()!.evaluateScript("down(\(n - 1))")!.toInt32()) + 1 }
c.setObject(depth, forKeyedSubscript: "deeper" as NSString); c.evaluateScript("function down(n) { return deeper(n) }")
p("depth 200", c.evaluateScript("down(200)"))
// compare
if #available(iOS 18, macOS 15, *) {
  let b = c.evaluateScript("10n")!
  for x in ["9n", "10n", "11", "10.5", "'10'", "NaN", "undefined", "'x'", "Symbol()"] { let r = b.compare(c.evaluateScript(x)!); p("compare \(x)", r.rawValue) }
  p("compare int", b.compare(Int64(3)).rawValue); p("compare uint", b.compare(UInt64(30)).rawValue); p("compare double", b.compare(10.0).rawValue)
  p("big from text", JSValue(newBigIntFrom: "0x10", in: c)); p("big from bad", JSValue(newBigIntFrom: "x", in: c)); p("big from int", JSValue(newBigIntFrom: Int64.min, in: c)); p("big from uint", JSValue(newBigIntFrom: UInt64.max, in: c)); p("big from double", JSValue(newBigIntFrom: 1e20, in: c)); p("big from 1.5", JSValue(newBigIntFrom: 1.5, in: c))
}
p("symbol", JSValue(newSymbolFromDescription: "sym", in: c)!.isSymbol)
p("symbol key", { () -> Any? in let s = JSValue(newSymbolFromDescription: "k", in: c)!; let ob = JSValue(newObjectIn: c)!; ob.setObject(3, forKeyedSubscript: s); return ob.objectForKeyedSubscript(s) }())
p("regexp", JSValue(newRegularExpressionFromPattern: "a+", flags: "gi", in: c)); p("bad regexp", JSValue(newRegularExpressionFromPattern: "(", flags: "", in: c)); 
p("point", JSValue(point: CGPoint(x: 1, y: 2), in: c)!.toPoint()); p("range", JSValue(range: NSRange(location: 1, length: 2), in: c)!.toRange()); p("rect", JSValue(rect: CGRect(x: 1, y: 2, width: 3, height: 4), in: c)!.toRect()); p("size", JSValue(size: CGSize(width: 3, height: 4), in: c)!.toObject())
let ob = c.evaluateScript("({a: 1, f(x) { return this.a + x }, get g() { throw new Error('g') }})")!
p("invoke", ob.invokeMethod("f", withArguments: [2])); p("invoke none", ob.invokeMethod("nope", withArguments: [])); p("get throws", ob.forProperty("g")); p("has", ob.hasProperty("a")); p("delete", ob.deleteProperty("a")); p("has", ob.hasProperty("a"))
ob.defineProperty("z", descriptor: [JSPropertyDescriptorValueKey: 5, JSPropertyDescriptorWritableKey: false]); p("defined", ob.forProperty("z")); ob.setValue(6, forProperty: "z"); p("still", ob.forProperty("z"))
p("at", c.evaluateScript("[5,6]")!.atIndex(1)); p("at none", c.evaluateScript("[5,6]")!.atIndex(9)); let ar = JSValue(newArrayIn: c)!; ar.setValue("q", at: 2); p("array", ar)
p("instance", c.evaluateScript("[]")!.isInstance(of: c.objectForKeyedSubscript("Array"))); p("instance bad", c.evaluateScript("[]")!.isInstance(of: 5))
p("equal", c.evaluateScript("5")!.isEqual(to: 5)); p("equal text", c.evaluateScript("5")!.isEqual(to: "5")); p("coerced", c.evaluateScript("5")!.isEqualWithTypeCoercion(to: "5"))
p("construct", c.evaluateScript("Date")!.construct(withArguments: [5])?.toDouble()); p("construct none", c.evaluateScript("5")!.construct(withArguments: []))
p("promise", JSValue(newPromiseIn: c, fromExecutor: { r, _ in r!.call(withArguments: [4]) })); c.evaluateScript("var got"); c.setObject(JSValue(newPromiseResolvedWithResult: 7, in: c), forKeyedSubscript: "pr" as NSString); c.evaluateScript("pr.then(v => got = v)"); p("resolved", c.objectForKeyedSubscript("got"))
c.setObject(JSValue(newPromiseRejectedWithReason: "no", in: c), forKeyedSubscript: "rj" as NSString); c.evaluateScript("rj.catch(v => got = v)"); p("rejected", c.objectForKeyedSubscript("got"))
p("name", c.name); c.name = "N"; p("name", c.name); p("inspectable", c.isInspectable)
let big: @convention(block) (Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int, Int) -> Int = { $0 + $1 + $2 + $3 + $4 + $5 + $6 + $7 + $8 + $9 + $10 + $11 + $12 + $13 + $14 + $15 }
c.setObject(big, forKeyedSubscript: "big" as NSString); p("16", c.evaluateScript("big(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16)"))
let ex = c.evaluateScript("({get g() { throw new Error('g') }, set g(x) { throw new Error('s' + x) }, n: null, f() { throw 5 }})")!
p("forProperty", ex.forProperty("g"))
p("keyed", ex.objectForKeyedSubscript("g"))
p("set", ex.setValue(1, forProperty: "g"))
p("set keyed", ex.setObject(1, forKeyedSubscript: "g" as NSString))
p("invoke", ex.invokeMethod("f", withArguments: []))
p("invoke g", ex.invokeMethod("g", withArguments: []))
p("call", ex.forProperty("f").call(withArguments: []))
let px = c.evaluateScript("new Proxy({}, {has() { throw 1 }, deleteProperty() { throw 2 }, get() { throw 3 }, getPrototypeOf() { throw 4 }, defineProperty() { throw 6 }})")!
p("index", px.atIndex(1)); p("set index", px.setValue(1, at: 2))
let n = JSValue(nullIn: c)!, u = JSValue(undefinedIn: c)!, five = JSValue(int32: 5, in: c)!, s = JSValue(object: "abc", in: c)!
for (w, v) in [("null", n), ("undefined", u), ("5", five), ("abc", s)] {
  p(w + " get", v.forProperty("length")); p(w + " has", v.hasProperty("length")); p(w + " set", v.setValue(1, forProperty: "length")); p(w + " delete", v.deleteProperty("length")); p(w + " at", v.atIndex(1)); p(w + " call", v.call(withArguments: [])); p(w + " invoke", v.invokeMethod("toString", withArguments: [])); p(w + " define", v.defineProperty("q", descriptor: ["value": 1])); p(w + " instance", v.isInstance(of: c.objectForKeyedSubscript("Object"))); p(w + " instance of", ex.isInstance(of: v)); p(w + " construct", v.construct(withArguments: []))
}
p("equal throws", ex.isEqualWithTypeCoercion(to: c.evaluateScript("({[Symbol.toPrimitive]() { throw 1 }})"))); p("equal throws", c.evaluateScript("({[Symbol.toPrimitive]() { throw 1 }})")!.isEqualWithTypeCoercion(to: 5))
p("regexp", JSValue(newRegularExpressionFromPattern: "(", flags: "", in: c)); p("regexp flags", JSValue(newRegularExpressionFromPattern: "a", flags: "zz", in: c))
p("frozen set", c.evaluateScript("Object.freeze({a: 1})")!.setValue(2, forProperty: "a"))
p("frozen delete", c.evaluateScript("Object.freeze({a: 1})")!.deleteProperty("a"))
p("key number", c.evaluateScript("({5: 'five'})")!.forProperty(5)); p("key double", c.evaluateScript("({'1.5': 'x'})")!.forProperty(1.5)); p("key object", c.evaluateScript("({'[object Object]': 'ob'})")!.forProperty(ex)); p("key throws", ex.forProperty(c.evaluateScript("({toString() { throw 9 }})")))
p("undefined var", c.objectForKeyedSubscript("nope")); p("toArray of throws", c.evaluateScript("({get length() { throw 1 }})")!.toArray()); p("toObject throws", ex.toObject())
let cy = c.evaluateScript("var q = {a: 1}; q.q = q; q")!.toDictionary()!; p("cyclic", (cy["q"] as? NSDictionary)?.count)
c.exceptionHandler = { _, e in print("  handler", e!) }
ex.forProperty("g"); ex.invokeMethod("f", withArguments: []); _ = ex.isInstance(of: 5); _ = JSValue(newRegularExpressionFromPattern: "(", flags: "", in: c)
c.evaluateScript("throw 1", withSourceURL: nil); _ = c.evaluateScript("({toString() { throw 2 }})")!.toString(); _ = ex.toDictionary()

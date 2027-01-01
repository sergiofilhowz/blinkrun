// Functions and objects that a program gives to scripts.
import JavaScriptCore
/// The module of a program has another name on a Mac.
let module = String(NSStringFromClass(Foo.self).dropLast(3))
func say(_ all: Any...) { print(all.map { "\($0)".replacingOccurrences(of: module, with: "") }.joined(separator: " ")) }
let c = JSContext()!
func S(_ v: JSValue?) -> String { v.map { $0.toString() ?? "nilstr" } ?? "nil" }
// blocks
let add: @convention(block) (Int, Int) -> Int = { $0 + $1 }
c.setObject(add, forKeyedSubscript: "add" as NSString)
c.setObject(unsafeBitCast(add, to: AnyObject.self), forKeyedSubscript: "add2" as NSString)
func e(_ s: String) { let v = c.evaluateScript(s); say(s, "->", S(v), c.exception.map { "EXC \($0) line \($0.objectForKeyedSubscript("line")!) stack \(String(reflecting: $0.objectForKeyedSubscript("stack")!.toString()!))" } ?? ""); c.exception = nil }
e("add(1,2)"); e("add2(1,2)"); e("add.name + '/' + add.length + '/' + String(add)"); e("add(1)"); e("add('3', 4.9)"); e("add({}, 1)"); e("typeof add"); e("add instanceof Function"); e("Object.getOwnPropertyNames(add).join()"); e("new add(1,2)")
let str: @convention(block) (String) -> String = { "<\($0)>" }
c.setObject(str, forKeyedSubscript: "str" as NSString)
e("str('a')"); e("str()"); e("str(null)"); e("str(12)"); e("str({})"); e("str([1,2])")
let ostr: @convention(block) (String?) -> String? = { $0.map { "<\($0)>" } }
c.setObject(ostr, forKeyedSubscript: "ostr" as NSString)
e("ostr('a')"); e("ostr()"); e("ostr(null)")
let val: @convention(block) (JSValue) -> JSValue = { v in print("  val ctx same", v.context === c, "args", JSContext.currentArguments()!.count, "this", JSContext.currentThis()!, "callee", JSContext.currentCallee()!.isObject, "cur", JSContext.current() === c); return v }
c.setObject(val, forKeyedSubscript: "val" as NSString)
e("val({a:1}).a"); e("val(1,2,3)"); e("val()"); e("({m: val, toString(){return 'me'}}).m('q')")
let any: @convention(block) (Any) -> Any = { a in print("  any", a is NSNumber, a is String, a); return a }
c.setObject(any, forKeyedSubscript: "any" as NSString)
e("any(1)"); e("any('s')"); e("any([1,{a:2}]).length"); e("any({a:1}).a"); e("any(null)"); e("any(true)")
let oany: @convention(block) (Any?) -> Any? = { a in print("  oany", a as Any); return a }
c.setObject(oany, forKeyedSubscript: "oany" as NSString)
e("oany()"); e("oany(null)"); e("oany(undefined)")
let arr: @convention(block) ([Any]) -> [Any] = { a in print("  arr", a); return a.reversed() }
c.setObject(arr, forKeyedSubscript: "arr" as NSString)
e("arr([1,2,3])"); e("arr(5)")
let dict: @convention(block) ([String: Any]) -> [String: Any] = { a in print("  dict", a.count); return a }
c.setObject(dict, forKeyedSubscript: "dict" as NSString)
e("dict({a:1}).a"); e("JSON.stringify(dict({a:[1,'x',null]}))")
let kinds: @convention(block) (Bool, Int32, UInt8, Float, Double, NSNumber, Date, Int64, UInt64) -> Void = { print("  kinds", $0, $1, $2, $3, $4, $5, $6.timeIntervalSince1970, $7, $8) }
c.setObject(kinds, forKeyedSubscript: "kinds" as NSString)
e("kinds(1, 2.9, 258, 0.1, 0.1, '7', new Date(5000), -9007199254740993, 1e19)"); e("kinds('', NaN, -1, 'x', undefined, 'z', 77, Infinity, -1)"); e("kinds()")
let thrower: @convention(block) () -> Int = { JSContext.current()!.exception = JSValue(newErrorFromMessage: "from swift", in: JSContext.current()!); return 5 }
c.setObject(thrower, forKeyedSubscript: "thrower" as NSString)
e("try { thrower() } catch (e) { 'caught ' + e + e.line + ':' + e.column + e.stack }"); e("thrower()")
let nested: @convention(block) (String) -> JSValue? = { s in let r = JSContext.current()!.evaluateScript(s); print("  nested", S(r), S(JSContext.current()!.exception)); return r }
c.setObject(nested, forKeyedSubscript: "nested" as NSString)
e("nested('1+1')"); e("nested('nope')"); e("try { nested('nope2') } catch (e) { 'caught ' + e }"); e("nested('nested(\"val(4)\")')")
// call on values
let f = c.evaluateScript("(function f(a,b){ return [typeof a, typeof b, a instanceof Date, this === globalThis, String(a)].join() })")!
print(f.call(withArguments: [1, "x"])!, f.call(withArguments: [Date(timeIntervalSince1970: 1), NSNull()])!, f.call(withArguments: [])!, f.call(withArguments: [[1,2],["k":1]])!, f.call(withArguments: [true, 1.5])!)
print(f.construct(withArguments: [1])!.isObject, c.evaluateScript("Date")!.construct(withArguments: [0])!.isDate)
print(S(c.evaluateScript("1")!.call(withArguments: [])), S(c.exception)); c.exception = nil
print(S(c.evaluateScript("({})")!.call(withArguments: [])), S(c.exception)); c.exception = nil
print(S(c.evaluateScript("({})")!.construct(withArguments: [])), S(c.exception)); c.exception = nil
print(S(c.evaluateScript("({})")!.invokeMethod("nope", withArguments: [])), S(c.exception)); c.exception = nil
print(S(c.evaluateScript("[3,1,2]")!.invokeMethod("sort", withArguments: [])), S(c.evaluateScript("'abc'")!.invokeMethod("toUpperCase", withArguments: [])), S(c.evaluateScript("undefined")!.invokeMethod("x", withArguments: [])), S(c.exception)); c.exception = nil
// objects
class Foo: NSObject { var x = 1; deinit { print("Foo deinit") } }
struct Bar { var y = 2 }
enum Baz { case q }
c.setObject(Foo(), forKeyedSubscript: "foo" as NSString)
e("String(foo)"); e("typeof foo"); e("foo.x"); e("Object.prototype.toString.call(foo)"); e("foo.constructor"); e("Object.getOwnPropertyNames(Object.getPrototypeOf(foo)).join()")
print(type(of: c.objectForKeyedSubscript("foo")!.toObject()!), c.objectForKeyedSubscript("foo")!.toObjectOf(Foo.self) as? Foo != nil, c.objectForKeyedSubscript("foo")!.toObjectOf(NSString.self) as Any)
c.setObject(Bar(), forKeyedSubscript: "bar" as NSString); e("String(bar)"); say(c.objectForKeyedSubscript("bar")!.toObject()!)
c.setObject(Baz.q, forKeyedSubscript: "baz" as NSString); e("String(baz)")
c.setObject(nil, forKeyedSubscript: "nn" as NSString); e("String(nn)"); c.setObject(NSNull(), forKeyedSubscript: "nn" as NSString); e("String(nn)")
c.setObject(Foo.self, forKeyedSubscript: "FooC" as NSString); e("String(FooC)"); e("typeof FooC"); e("new FooC")
c.setObject(URL(string: "a://b")!, forKeyedSubscript: "u" as NSString); e("String(u)"); c.setObject(Data([1,2]), forKeyedSubscript: "u" as NSString); e("String(u)")
c.setObject(Optional<Int>.some(3) as Any, forKeyedSubscript: "u" as NSString); e("String(u)")
c.setObject(Decimal(1.5), forKeyedSubscript: "u" as NSString); e("typeof u + u"); c.setObject(NSNumber(value: true), forKeyedSubscript: "u" as NSString); e("typeof u + u"); c.setObject(Int64.max, forKeyedSubscript: "u" as NSString); e("typeof u + u"); c.setObject(Character("x"), forKeyedSubscript: "u" as NSString); e("typeof u + u"); c.setObject((1,2), forKeyedSubscript: "u" as NSString); e("typeof u + u"); c.setObject([1:2], forKeyedSubscript: "u" as NSString); e("typeof u + JSON.stringify(u)"); c.setObject(["a":["b":NSNull()], "c": [Date(timeIntervalSince1970: 0)]] as [String:Any], forKeyedSubscript: "u" as NSString); e("JSON.stringify(u, ['a', 'b', 'c'])")

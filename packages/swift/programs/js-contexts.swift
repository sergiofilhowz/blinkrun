// Contexts of one machine, their values, properties, promises and errors.
import JavaScriptCore
func S(_ v: JSValue?) -> String { v.map { $0.toString() ?? "nilstr" } ?? "nil" }
let vm = JSVirtualMachine()!
let a = JSContext(virtualMachine: vm)!, b = JSContext(virtualMachine: vm)!
func e(_ c: JSContext, _ s: String) { let v = c.evaluateScript(s); print(s, "->", S(v), c.exception.map { "EXC \($0)" } ?? ""); c.exception = nil }
print(a.virtualMachine === vm, a.globalObject.isEqual(to: b.globalObject))
e(a, "var x = 1; var o = {n: 5, arr:[1,2], get me(){ return x }, f(y){ return x + y }}; function F(){}; var made = new F")
let o = a.objectForKeyedSubscript("o")!
b.setObject(o, forKeyedSubscript: "o" as NSString)
e(b, "typeof x"); e(b, "o.n"); e(b, "o.me"); e(b, "o.f(10)"); e(b, "o.arr instanceof Array"); e(b, "Array.isArray(o.arr)"); e(b, "o.n = 6; JSON.stringify(o)"); e(a, "o.n")
e(b, "var fn = o.f; fn(1)"); e(b, "try { o.f.call(null, missing) } catch (e) { e instanceof ReferenceError }")
a.evaluateScript("function bad(){ return nope }; function mk(){ return [] }; function mkE(){ null.x }; function glob(){ return this === globalThis }")
b.setObject(a.objectForKeyedSubscript("bad"), forKeyedSubscript: "bad" as NSString)
b.setObject(a.objectForKeyedSubscript("mk"), forKeyedSubscript: "mk" as NSString); b.setObject(a.objectForKeyedSubscript("mkE"), forKeyedSubscript: "mkE" as NSString); b.setObject(a.objectForKeyedSubscript("glob"), forKeyedSubscript: "glob" as NSString)
e(b, "bad()"); e(b, "mk() instanceof Array"); e(b, "try { mkE() } catch (e) { e instanceof TypeError }"); e(b, "glob()")
e(b, "Object.getPrototypeOf(mk()).tag = 1; typeof [].tag"); e(a, "typeof [].tag")
let fromA = a.evaluateScript("({k:1})")!
print("call across", S(b.evaluateScript("(function(z){ z.k = 2; return z })")!.call(withArguments: [fromA])), fromA.objectForKeyedSubscript("k")!)
let r = b.evaluateScript("(function(z){ return z })")!.call(withArguments: [fromA])!
print("same", r.isEqual(to: fromA), r.context === b, fromA.context === a)
let other = JSContext()!
// other.setObject(fromA, ...) raises an exception
// equality
let one = a.evaluateScript("1")!, ones = a.evaluateScript("'1'")!
print("eq", one.isEqual(to: ones), one.isEqualWithTypeCoercion(to: ones), one.isEqual(to: 1), one.isEqual(to: "1"), one.isEqualWithTypeCoercion(to: "1"), one.isEqual(one))
print("inst", a.objectForKeyedSubscript("made")!.isInstance(of: a.objectForKeyedSubscript("F")), a.evaluateScript("[]")!.isInstance(of: a.objectForKeyedSubscript("Array")), one.isInstance(of: a.objectForKeyedSubscript("F")))
// constructors
print(JSValue(bool: true, in: a)!, JSValue(double: 1.5, in: a)!, JSValue(int32: -3, in: a)!, JSValue(uInt32: 4000000000, in: a)!, JSValue(undefinedIn: a)!, JSValue(nullIn: a)!, JSValue(newObjectIn: a)!, JSValue(newArrayIn: a)!.isArray, JSValue(newRegularExpressionFromPattern: "a+", flags: "gi", in: a)!, JSValue(newErrorFromMessage: "m", in: a)!, JSValue(object: ["a": 1], in: a)!, JSValue(point: CGPoint(x: 1, y: 2), in: a)!.objectForKeyedSubscript("y")!, JSValue(range: NSRange(location: 1, length: 2), in: a)!.objectForKeyedSubscript("length")!, JSValue(rect: CGRect(x: 1, y: 2, width: 3, height: 4), in: a)!.objectForKeyedSubscript("width")!, JSValue(size: CGSize(width: 1, height: 2), in: a)!.objectForKeyedSubscript("height")!)
print(JSValue(newSymbolFromDescription: "d", in: a)!.isSymbol, S(JSValue(newSymbolFromDescription: "d", in: a)), S(a.exception)); a.exception = nil
// properties
let p = JSValue(newObjectIn: a)!
p.setValue(3, forProperty: "q"); p.setObject("v", forKeyedSubscript: "w" as NSString); p.setValue(9, at: 2)
print(p.forProperty("q")!, p.hasProperty("q"), p.hasProperty("zz"), S(p.forProperty("zz")), p.deleteProperty("q"), p.hasProperty("q"), p.atIndex(2)!, S(p.objectAtIndexedSubscript(7)), S(p.objectForKeyedSubscript("w")))
p.defineProperty("ro", descriptor: [JSPropertyDescriptorValueKey: 7, JSPropertyDescriptorWritableKey: false, JSPropertyDescriptorEnumerableKey: true])
p.setValue(8, forProperty: "ro"); print(p.forProperty("ro")!, S(a.exception))
let getter: @convention(block) () -> Int = { JSContext.currentThis()!.forProperty("w")!.toString()!.count }
p.defineProperty("g", descriptor: [JSPropertyDescriptorGetKey: getter, JSPropertyDescriptorConfigurableKey: true])
print(p.forProperty("g")!)
print("undefined props", S(JSValue(undefinedIn: a)!.forProperty("x")), S(a.exception)); a.exception = nil
JSValue(undefinedIn: a)!.setValue(1, forProperty: "x"); print(S(a.exception)); a.exception = nil
print(S(one.forProperty("toFixed")), JSValue(nullIn: a)!.hasProperty("x"), S(a.exception)); a.exception = nil
let sym = a.evaluateScript("Symbol.iterator")!
print(S(a.evaluateScript("[1]")!.objectForKeyedSubscript(sym)), S(a.evaluateScript("({5:'five'})")!.objectForKeyedSubscript(5)), S(a.evaluateScript("({5:'five'})")!.objectForKeyedSubscript(NSNumber(value: 5))))
print(a.evaluateScript("[1]")!.forProperty("length")!.toInt32())
// promises and microtasks
let log: @convention(block) (JSValue) -> Void = { print("  log", $0) }
a.setObject(log, forKeyedSubscript: "log" as NSString)
print("micro 1"); a.evaluateScript("Promise.resolve(1).then(v => log('then ' + v)); log('sync')"); print("micro 2")
let run: @convention(block) (JSValue) -> Void = { f in print("  in"); f.call(withArguments: []); print("  out") }
a.setObject(run, forKeyedSubscript: "run" as NSString)
a.evaluateScript("run(() => { Promise.resolve().then(() => log('inner then')); log('inner sync') }); log('after run')"); print("micro 3")
var res: JSValue?, rej: JSValue?
let pr = JSValue(newPromiseIn: a) { res = $0; rej = $1 }!
pr.invokeMethod("then", withArguments: [log]); print("before"); res!.call(withArguments: ["done"]); print("after"); print(S(pr))
let pr2 = JSValue(newPromiseResolvedWithResult: 5, in: a)!; pr2.invokeMethod("then", withArguments: [log]); print("x")
let pr3 = JSValue(newPromiseRejectedWithReason: "why", in: a)!; pr3.invokeMethod("catch", withArguments: [log]); print("y")
a.evaluateScript("(async () => { log('a1'); await null; log('a2'); throw new Error('unhandled') })()"); print("z", S(a.exception))
a.evaluateScript("function thenable(){ return {then(r){ log('then called'); r(3) }} }"); a.evaluateScript("(async()=>{ log(await thenable()) })()")
// exceptions
a.exceptionHandler = { c, e in print("handler", c === a, e!, S(c!.exception)) }
let rr = a.evaluateScript("throw 5"); print(S(rr), S(a.exception))
a.evaluateScript("run(() => { throw 6 }); log('not stopped')"); print(S(a.exception))
print(a.evaluateScript("({toString(){ throw 7 }})")!.toString() as Any, a.evaluateScript("({valueOf(){ throw 8 }})")!.toInt32(), a.evaluateScript("({valueOf(){ throw 8 }})")!.toDouble())
print(a.evaluateScript("({get a(){ throw 9 }})")!.toObject() as Any, a.evaluateScript("({get a(){ throw 9 }})")!.toDictionary() as Any)

// What a key gives of a list, and the operators of a key path
import Foundation
class A: NSObject { @objc var n: Int; @objc var s: String?; @objc var kids: [A] = []; @objc var d = 1.5; init(_ n: Int, _ s: String?) { self.n = n; self.s = s } }
let a = A(1, "x"), b = A(2, nil), c = A(2, "z"); a.kids = [b, c]; b.kids = [c]
let l = [a, b, c] as NSArray
print(l.value(forKey: "n") as Any, (l.value(forKey: "s") as! NSArray).count, (l.value(forKey: "s") as! NSArray)[1] is NSNull)
for p in ["@count", "@sum.n", "@avg.n", "@min.n", "@max.n", "@sum.d", "@distinctUnionOfObjects.n", "@unionOfObjects.n", "kids.@count", "kids.n", "@unionOfArrays.kids.n", "@distinctUnionOfArrays.kids.n", "@max.kids.@count"] {
    let v = l.value(forKeyPath: p)!; print(p, type(of: v) == NSNull.self, (v as? NSNumber)?.stringValue ?? "\((v as! NSArray).count)", (v as? [Int])?.sorted() ?? [])
}
print(a.value(forKeyPath: "kids.@sum.n") as Any, a.value(forKeyPath: "kids.@count") as Any)
let d = ["x": a, "count": b] as NSDictionary
print((d.value(forKey: "x") as! A) === a, d.value(forKey: "zz") as Any, (d.value(forKey: "count") as! A) === b, d.value(forKey: "@count") as Any, d.value(forKeyPath: "x.n") as Any)
let st = NSSet(array: [a, b, c]); print((st.value(forKey: "n") as! NSSet).count, st.value(forKeyPath: "@count") as Any, st.value(forKeyPath: "@sum.n") as Any)
let os = NSOrderedSet(array: [a, b, c]); print(os.value(forKey: "n") as Any, os.value(forKeyPath: "@max.n") as Any)
print(([1, 2, 3] as NSArray).value(forKeyPath: "@sum.self") as Any, ([1, 2, 3] as NSArray).value(forKeyPath: "@max.self") as Any, (["b", "a"] as NSArray).value(forKeyPath: "@min.self") as Any, (["ab", "c"] as NSArray).value(forKey: "length") as Any, (["ab", "c"] as NSArray).value(forKeyPath: "@sum.length") as Any)
print((NSArray()).value(forKeyPath: "@sum.n") as Any, (NSArray()).value(forKeyPath: "@max.n") as Any, NSArray().value(forKeyPath: "@avg.n") as Any)
l.setValue(7, forKey: "n"); print(a.n, b.n, c.n); let m = NSMutableDictionary(); m.setValue(3, forKey: "q"); m.setValue(nil, forKey: "q"); m.setValue(5, forKeyPath: "r"); print(m)
print(("abc" as NSString).value(forKey: "length") as Any, ("abc" as NSString).value(forKey: "uppercaseString") as Any, NSNumber(5).value(forKey: "intValue") as Any)

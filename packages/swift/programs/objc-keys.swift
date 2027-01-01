import Foundation
struct Mine: RawRepresentable, Hashable { var rawValue: String }
let d = ["NSUnderline": 1, "NSColor": "x"] as NSDictionary
print((d as? [NSAttributedString.Key: Any])?.count as Any, (d as? [NSString: Any])?.count as Any)
print((d as? [String: Any])?.count as Any, (d as? [Mine: Any])?.count as Any)
let plain: Any = ["a": 1]
print((plain as? [NSAttributedString.Key: Any])?.count as Any, (plain as? [NSAttributedString.Key: Int])?[NSAttributedString.Key("a")] as Any)
let k: Any = "NSColor"
print(k as? NSAttributedString.Key as Any)
let o: Any = "NSColor" as NSString
print(o as? NSAttributedString.Key as Any, o is NSAttributedString.Key)
let list = ["a", "b"] as NSArray
print((list as? [NSAttributedString.Key]) as Any, (list as? [Notification.Name]) as Any)
let back = [NSAttributedString.Key("q"): 1] as NSDictionary
print(back.allKeys, back["q"] as Any)
let s = NSSet(array: ["a"])
print((s as? Set<NSAttributedString.Key>) as Any)
let key = NSAttributedString.Key("zz") as AnyObject
print(key is NSString, key as? String as Any)
let n: Any = NSAttributedString.Key("zz")
print(n as? String as Any, n as? NSString as Any)

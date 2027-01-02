// Lists, sets and dictionaries of values as those of objects, and back; overrides in extensions; modules that are in Foundation
import Foundation
class E0: NSObject { @objc dynamic func ob() -> Int { 0 }; @objc dynamic var v: Int { 1 } }
extension E0 { @objc func ex() -> Int { 10 } }
class E1: E0 { override func ex() -> Int { 11 }; override func ob() -> Int { 1 } }
class E2: E1 {}
extension E2 { override func ob() -> Int { super.ob() + 2 }; override var v: Int { super.v + 5 }; override func ex() -> Int { super.ex() * 2 }; open override var description: String { "E2!" } }
func listsAsObjects() {
    let v = [1, 2], t: [String] = ["a"], d = ["a": 1.5], n: [Int]? = nil, s: Set<Int> = [7]
    print(v as [AnyObject], v as [NSNumber], t as [NSString], d as [NSString: NSNumber], n as [NSNumber]? as Any, s as Set<NSNumber>)
    print([1, 2] as [AnyObject], (["k": "v"] as [String: AnyObject])["k"] as? String ?? "-")
    let o: [NSString] = ["x", "y"], p: [NSString: NSString] = ["q": "4"]
    print((o as [String]).joined(), (p as [String: String])["q"]!, (o as [Any]).count)
    let nested = [[1], [2, 3]]
    print((nested as [NSArray])[1].count, (nested as [[AnyObject]])[1][0] as! Int, (v as AnyObject as! NSArray).count)
    let all: [E0] = [E0(), E1(), E2()]
    print(all.map { $0.ob() }, all.map { $0.ex() }, all.map(\.v), all[2])
    let x: ObjectiveC.NSObject = ObjectiveC.NSObject()
    print(ObjectiveC.autoreleasepool { 3 }, type(of: x), CoreFoundation.CFAbsoluteTimeGetCurrent() > 0, Darwin.sqrt(4.0))
}
listsAsObjects()

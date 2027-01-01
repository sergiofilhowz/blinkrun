// What is tied to an object ends after it, unless nobody kept it.
import Foundation

private var nameKey: UInt8 = 0
private var partKey: Void?
enum Keys { static var count = "count", other = "other" }

class Part { let name: String; init(_ name: String) { self.name = name }; deinit { print("ends:", name) } }
final class Plain { deinit { print("plain ends") } }
class Thing: NSObject { let own = Part("own"); deinit { print("thing ends") } }

extension Thing {
    var title: String? {
        get { objc_getAssociatedObject(self, &nameKey) as? String }
        set { objc_setAssociatedObject(self, &nameKey, newValue, .OBJC_ASSOCIATION_COPY_NONATOMIC) }
    }
    var part: Part? {
        get { objc_getAssociatedObject(self, &partKey) as? Part }
        set { objc_setAssociatedObject(self, &partKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }
}
func tie(_ object: AnyObject) {
    objc_setAssociatedObject(object, &Keys.count, 3, .OBJC_ASSOCIATION_RETAIN)
    objc_setAssociatedObject(object, &Keys.other, [1, 2], .OBJC_ASSOCIATION_RETAIN)
    print(objc_getAssociatedObject(object, &Keys.count) as? Int as Any, objc_getAssociatedObject(object, &Keys.other) as Any)
}
func go() {
    let thing = Thing()
    print(thing.title as Any, thing.part as Any)
    thing.title = "a"
    thing.part = Part("first")
    print("another")
    thing.part = Part("second")
    print(thing.title!, thing.part!.name)
    weak var known: Thing? = thing
    tie(thing)
    thing.title = nil
    print(thing.title as Any, known === thing)
}
go()
func plain() {
    let one = Plain()
    objc_setAssociatedObject(one, &nameKey, Part("of a plain one"), .OBJC_ASSOCIATION_RETAIN)
    tie(one)
}
plain()
func lent() {
    let one = Plain(), part = Part("lent")
    objc_setAssociatedObject(one, &nameKey, part, .OBJC_ASSOCIATION_ASSIGN)
    print((objc_getAssociatedObject(one, &nameKey) as! Part) === part)
    withExtendedLifetime(part) {}
}
lent()
func removed() {
    let one = Thing()
    one.part = Part("removed")
    objc_removeAssociatedObjects(one)
    print(one.part as Any)
}
removed()
var all: [Thing] = []
for i in 0..<3 { let one = Thing(); one.part = Part("\(i)"); all.append(one) }
weak var last = all[2]
all = []
print(last as Any, objc_AssociationPolicy.OBJC_ASSOCIATION_COPY.rawValue)

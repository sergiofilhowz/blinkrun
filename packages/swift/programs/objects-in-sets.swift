// What is put into sets of objects comes back as it was; what hangs onto what is in an optional
import UIKit
@MainActor func objectsInSets() {
    final class Plain { let n: Int; init(_ n: Int) { self.n = n } }
    struct Value { var n: Int }
    let set = NSMutableSet()
    print((set.allObjects as! [Plain]).count)
    let first = Plain(1)
    for x in [first, Plain(2), first] { set.add(x) }
    print(set.count, (set.allObjects as! [Plain]).map(\.n).sorted(), set.contains(first), set.contains(Plain(1)))
    print((set.objectEnumerator().allObjects as! [Plain]).map(\.n).sorted(), set.anyObject() is Plain, set.member(first) is Plain)
    set.enumerateObjects { x, _ in print(x is Plain) }
    set.remove(first)
    print(set.count, (set.allObjects as? [Plain])?.first?.n ?? 0)
    set.add(Value(n: 7))
    print(set.allObjects.compactMap { ($0 as? Value)?.n })
    let list = NSMutableArray(array: [Plain(3), first, Plain(4), first])
    print(list.index(of: first), list.contains(first), list.contains(Plain(3)), list.indexOfObjectIdentical(to: first))
    list.remove(first)
    print(list.count, (list as! [Plain]).map(\.n))
    let ordered = NSMutableOrderedSet(array: [first, Plain(5), first])
    print(ordered.count, ordered.index(of: first))
    let view = UIView()
    let bound = view.widthAnchor.constraint(equalToConstant: 2)
    bound.priority = .defaultLow
    let all: [AnyObject] = [bound]
    print(all.first?.priority == Float(250))
    var key: UInt8 = 0
    let some: AnyObject? = view
    objc_setAssociatedObject(some as Any, &key, "x", .OBJC_ASSOCIATION_COPY_NONATOMIC)
    print(objc_getAssociatedObject(view, &key) as? String ?? "-")
    let path = NSTemporaryDirectory() + "mask-\(getpid())"
    _ = FileManager.default.createFile(atPath: path, contents: Data())
    print(String((try! FileManager.default.attributesOfItem(atPath: path)[.posixPermissions] as! Int), radix: 8))
    try! FileManager.default.removeItem(atPath: path)
    withUnsafePointer(to: 3) { print($0.successor().predecessor() == $0, $0.successor() - $0) }
}
MainActor.assumeIsolated { objectsInSets() }

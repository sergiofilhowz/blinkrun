// The names that Objective-C has for the properties of a path
import Foundation
class Animal: NSObject {
    @objc var name = "a"
    @objc var next: Animal?
    @objc(other) var another = 1
    @objc var kids: [Animal] = []
    @objc var set: Set<NSString> = []
    @objc var dict: [String: NSString] = [:]
    @objc var url: URL = URL(fileURLWithPath: "/a")
    @objc dynamic var flag = false
    func inside() -> String { #keyPath(name) + #keyPath(next.name) + #keyPath(Animal.name) }
    static func at() -> String { #keyPath(name) }
}
final class Dog: Animal { @objc var bark = "w"; func own() -> String { #keyPath(bark) + "," + #keyPath(name) + "," + #keyPath(Dog.next.another) } }
extension Animal { @objc var more: Int { 4 } }
print(#keyPath(Animal.name), #keyPath(Animal.next.name), #keyPath(Animal.another), #keyPath(Animal.next.next.kids))
print(#keyPath(Animal.kids.name), #keyPath(Animal.dict), #keyPath(Animal.more), #keyPath(Dog.name), #keyPath(Dog.bark), #keyPath(Animal.flag))
print(Animal().inside(), Animal.at(), Dog().own())
let k: String = #keyPath(Animal.next); print(type(of: #keyPath(Animal.next)), k.count)
let a = Animal(); a.next = Animal(); a.next!.name = "deep"; a.setValue("new", forKeyPath: #keyPath(Animal.next.name)); print(a.value(forKeyPath: #keyPath(Animal.next.name)) as Any, a.value(forKey: #keyPath(Animal.more)) as Any)
print(#keyPath(UserDefaults.description), #keyPath(NSObject.description), #keyPath(Operation.isFinished), #keyPath(OperationQueue.operations))
let d = NSSortDescriptor(key: #keyPath(Animal.name), ascending: true), b = Animal(); b.name = "aa"; a.name = "b"
print((([a, b] as NSArray).sortedArray(using: [d]) as! [Animal]).map(\.name), (([a, b] as NSArray).value(forKeyPath: #keyPath(Animal.name)) as! [String]))

// What is asked of an `AnyObject` is looked up in every class that Objective-C sees
import Foundation
@objc protocol Counted { @objc optional func count(of name: String) -> Int }
class Animal: NSObject {
    @objc var legs: Int { 4 }
    @objc let petName: String = "animal"
    @objc var nick: String?
    @objc func speak(_ times: Int) -> String { String(repeating: "x", count: times) }
    @objc(walkWithSteps:) func walk(_ steps: Int) -> Int { steps * legs }
    @objc class func family() -> String { "animals" }
}
final class Bird: Animal {
    override var legs: Int { 2 }
    @objc var wings = 2
    @objc func fly() { print("flies") }
    override class func family() -> String { "birds" }
}
final class Stone: NSObject {}
func membersOfAnyObject() {
    let bird: AnyObject = Bird(), stone: AnyObject = Stone()
    print(bird.legs as Any, stone.legs as Any, bird.petName as Any, bird.wings as Any)
    print(bird.speak(3), bird.walk(3), bird.speak?(2) as Any, stone.speak?(2) as Any)
    bird.fly()
    stone.fly?()
    let walks = stone.walk, flies: (() -> Void)? = bird.fly
    print(walks == nil, flies == nil)
    if let legs = bird.legs { print("legs", legs) }
    if let legs = stone.legs { print("legs", legs) } else { print("none") }
    print(bird.nick as Any, stone.nick as Any)
    (bird as! Bird).nick = "b"
    print(bird.nick as Any, (bird.nick ?? nil) ?? "-")
    print(bird.value(forKey: "wings") as Any, type(of: bird).family(), type(of: stone).family?() as Any)
    bird.setValue(5, forKey: "wings")
    print(bird.wings!, bird.isEqual(bird), bird.isEqual(stone), bird.hash == stone.hash)
    let texts: AnyObject = "text" as NSString
    print(texts.length as Any, texts.uppercased as Any, (texts as AnyObject).integerValue as Any)
}
membersOfAnyObject()

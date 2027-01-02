import Foundation

// What Objective-C has for an object: a class is one, and so is a protocol.
final class Center: NSObject {
    @objc(sharedOne) static let shared = Center()
    @objc func add(_ o: AnyObject) { print("added", o) }
}
@objc(AskedForYes) protocol Asked { func asked() }
final class Yes: NSObject, Asked { func asked() {} }
final class No: NSObject {}

func objects() {
    guard let found = NSClassFromString(NSStringFromClass(Center.self)) as Any as? any NSObjectProtocol else { print("none"); return }
    let one = found.perform(Selector(("sharedOne")))?.takeUnretainedValue()
    print(one === Center.shared, found.responds(to: Selector(("sharedOne"))), found.responds(to: Selector(("other"))))
    _ = one!.perform(Selector(("add:")), with: NSNumber(value: 1))

    let asked = NSProtocolFromString("AskedForYes")!
    print(NSStringFromProtocol(asked), objc_getProtocol("NSObject") != nil, objc_getProtocol("Nobody") == nil)
    print(class_conformsToProtocol(Yes.self, asked), class_conformsToProtocol(No.self, asked))
    print(class_addProtocol(Yes.self, asked), class_addProtocol(No.self, asked), class_addProtocol(No.self, asked))
    print(class_conformsToProtocol(No.self, asked))
}
objects()

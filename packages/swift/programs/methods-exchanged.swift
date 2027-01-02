// Methods that are put in the place of others while a program runs, as libraries do with Apple's classes
import Foundation

class Page: NSObject {
    @objc dynamic func show(_ name: String, animated: Bool) -> Int { print("page shows \(name) \(animated)"); return 1 }
    @objc dynamic func layout() { print("page lays out") }
    @objc dynamic var title: String? = "first"
    @objc dynamic var isOpen = false
    func plain() { print("page is plain") }
}
class Letter: Page {
    override func layout() { print("letter, then"); super.layout() }
}
final class Card: Page {}
extension Page {
    @objc func my_show(_ name: String, animated: Bool) -> Int { print("mine before"); return my_show(name + "!", animated: !animated) + 10 }
    @objc func my_layout() { print("my layout"); my_layout() }
    @objc func my_title() -> String? { "«\(my_title() ?? "none")»" }
}
func exchange(_ c: AnyClass, _ a: Selector, _ b: Selector) {
    guard let x = class_getInstanceMethod(c, a), let y = class_getInstanceMethod(c, b) else { return print("no method") }
    method_exchangeImplementations(x, y)
}
let page = Page(), letter = Letter(), card = Card()

print("-- two methods change places")
print(page.show("a", animated: true))
exchange(Page.self, #selector(Page.show(_:animated:)), #selector(Page.my_show(_:animated:)))
print(page.show("a", animated: true), card.show("b", animated: false))
exchange(Page.self, #selector(Page.show(_:animated:)), #selector(Page.my_show(_:animated:)))
print(page.show("a", animated: true))

print("-- a class below calls the one above")
exchange(Page.self, #selector(Page.layout), #selector(Page.my_layout))
letter.layout()
card.perform(#selector(Page.layout))

print("-- a variable is read")
print(page.title ?? "nil")
exchange(Page.self, #selector(getter: Page.title), #selector(Page.my_title))
print(page.title ?? "nil", page.value(forKey: "title") ?? "nil")
page.title = nil
print(page.title ?? "nil")

print("-- an implementation as a function in C")
typealias Show = @convention(c) (AnyObject, Selector, NSString, Bool) -> Int
let method = class_getInstanceMethod(Page.self, #selector(Page.show(_:animated:)))!
let was = method_getImplementation(method)
print(unsafeBitCast(was, to: Show.self)(page, #selector(Page.show(_:animated:)), "from C", false))
print(method_getName(method), String(cString: method_getTypeEncoding(method)!))

print("-- a closure in its place")
let block: @convention(block) (Page, NSString, Bool) -> Int = { o, s, b in
    print("block", o === page, s, b)
    return unsafeBitCast(was, to: Show.self)(o, #selector(Page.show(_:animated:)), s.uppercased as NSString, b) * 100
}
let old = method_setImplementation(method, imp_implementationWithBlock(block))
print(old == was, page.show("x", animated: true))
print(method_setImplementation(method, old) == old, page.show("y", animated: true))

print("-- a class below gets its own")
let only: @convention(block) (AnyObject) -> Void = { _ in print("only for cards") }
print(class_addMethod(Card.self, #selector(Page.layout), imp_implementationWithBlock(only), "v@:"))
print(class_addMethod(Card.self, #selector(Page.layout), imp_implementationWithBlock(only), "v@:"))
card.layout(); page.layout()
print(class_replaceMethod(Letter.self, #selector(Page.show(_:animated:)), was, nil) == nil)
print(letter.show("z", animated: true))

print("-- a new name")
let hello: @convention(block) (AnyObject, AnyObject?) -> AnyObject? = { _, a in print("hello \(a ?? "nobody" as NSString)"); return "bye" as NSString }
print(page.responds(to: Selector(("hello:"))))
print(class_addMethod(Page.self, Selector(("hello:")), imp_implementationWithBlock(hello), "@@:@"))
print(page.responds(to: Selector(("hello:"))), card.responds(to: Selector(("hello:"))))
print(card.perform(Selector(("hello:")), with: "you")!.takeUnretainedValue())

print("-- what isn't there")
print(class_getInstanceMethod(Page.self, Selector(("nothing"))) == nil, class_getInstanceMethod(Page.self, Selector(("plain"))) == nil, class_getInstanceMethod(nil, #selector(Page.layout)) == nil)
print(class_getInstanceMethod(Card.self, #selector(Page.show(_:animated:))) == method, class_getInstanceMethod(NSObject.self, #selector(Page.layout)) == nil)

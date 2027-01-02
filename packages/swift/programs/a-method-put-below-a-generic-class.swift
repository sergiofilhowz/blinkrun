import Foundation
class Root: NSObject { @objc dynamic func lays() { print("root") } }
class Host<C>: Root { var c: C; init(_ c: C) { self.c = c }; override func lays() { super.lays(); print("host", c) } }
final class Controller<C: Equatable>: Host<C> { var n = 0; override func lays() { n += 1; super.lays() } }
let h: Root = Controller("x")
h.lays()
let m = class_getInstanceMethod(Root.self, #selector(Root.lays))!
typealias Call = @convention(c) (Root, Selector) -> Void
let was = method_getImplementation(m), call = unsafeBitCast(was, to: Call.self)
let counted: @convention(block) (Root) -> Void = { o in print("counted"); call(o, #selector(Root.lays)) }
method_setImplementation(m, imp_implementationWithBlock(counted))
h.lays()
Root().lays()
method_setImplementation(m, was)
h.lays()
